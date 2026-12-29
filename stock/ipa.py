#!/usr/bin/env python3
"""Prepare and verify a stock-iOS arm64 IPA for legitimate user re-signing."""
from __future__ import annotations

import argparse
import hashlib
import os
from pathlib import Path, PurePosixPath
import plistlib
import shutil
import stat
import struct
import subprocess
import sys
import tempfile
import zipfile

from prepare import IOS_TARGET, SOURCE_COMMIT, STOCK_BUNDLE_ID

PREFIX = "Payload/VisualGram.app/"
EXECUTABLE = "Exteria"
MIN_IOS = int(IOS_TARGET.split(".")[0]) << 16
MAX_IPA = 128 * 1024 * 1024
URL_SCHEME = "visualgramexteria"
# Keep the original Telegram-service-facing app version. LarpGram uses its
# own unique installed build number for UI and legitimate signer updates.
STOCK_MARKETING_VERSION = "3.9.0"
STOCK_BUILD_VERSION = "3.9.7"

class InvalidIPA(ValueError):
    pass

def require(test: bool, reason: str) -> None:
    if not test:
        raise InvalidIPA(reason)

def stock_plist(raw: bytes) -> dict:
    result = plistlib.loads(raw)
    require(result.get("CFBundleExecutable") == EXECUTABLE, "unexpected upstream executable")
    result["CFBundleIdentifier"] = STOCK_BUNDLE_ID
    result["CFBundleDisplayName"] = "LarpGram"
    result["CFBundleName"] = "LarpGram"
    result["MinimumOSVersion"] = IOS_TARGET
    result["UIRequiredDeviceCapabilities"] = ["arm64"]
    result["UIBackgroundModes"] = ["audio"]
    result["UIFileSharingEnabled"] = False
    result["LSSupportsOpeningDocumentsInPlace"] = False
    result["CFBundleURLTypes"] = [
        {"CFBundleURLName": STOCK_BUNDLE_ID, "CFBundleURLSchemes": [URL_SCHEME]}
    ]
    for key in ("CFBundleDocumentTypes", "LSApplicationQueriesSchemes", "SBAppTags"):
        result.pop(key, None)
    require(result["CFBundleShortVersionString"].split("-")[0] == STOCK_MARKETING_VERSION, "unexpected upstream marketing version")
    result["CFBundleShortVersionString"] = STOCK_MARKETING_VERSION
    result["CFBundleVersion"] = STOCK_BUILD_VERSION
    return result

def check_macho(data: bytes) -> None:
    require(len(data) > 32, "truncated Mach-O")
    magic, cpu, cpu_sub, filetype, ncmds, sizeofcmds, _, _ = struct.unpack_from("<8I", data)
    require(magic == 0xFEEDFACF and cpu == 0x0100000C and cpu_sub & 0xFFFFFF == 0,
            "not a thin standard iOS arm64 Mach-O")
    require(filetype == 2 and 0 < ncmds < 4096 and 32 + sizeofcmds <= len(data), "bad executable header")
    offset, end = 32, 32 + sizeofcmds
    native = 0
    signature = 0
    for _ in range(ncmds):
        require(offset + 8 <= end, "missing load command")
        cmd, size = struct.unpack_from("<II", data, offset)
        require(size >= 8 and size % 8 == 0 and offset + size <= end, "invalid load command")
        if cmd == 0x32:  # LC_BUILD_VERSION
            require(size >= 24, "truncated LC_BUILD_VERSION")
            platform, minos, _sdk, ntools = struct.unpack_from("<4I", data, offset + 8)
            require(platform == 2 and minos == MIN_IOS and size == 24 + ntools * 8,
                    "wrong Mach-O target; expected device iOS 15.0")
            native += 1
        elif cmd == 0x1D:  # LC_CODE_SIGNATURE, embedded ad-hoc; Xcode codesign verifies it before pack
            require(size == 16, "bad signature command")
            sig_offset, sig_size = struct.unpack_from("<II", data, offset + 8)
            require(sig_offset >= end and sig_size >= 12 and sig_offset + sig_size <= len(data),
                    "missing embedded signature")
            sig_magic, sig_length, entries = struct.unpack_from(">3I", data, sig_offset)
            require(sig_magic == 0xFADE0CC0 and 1 <= entries <= 64 and
                    12 + entries * 8 <= sig_length <= sig_size, "malformed signature superblob")
            signature += 1
        elif cmd in {0xC, 0x80000018, 0x8000001F, 0x80000023, 0x20, 0x8000001C}:
            require(cmd != 0x8000001C, "unexpected runtime search path")
            require(size >= 24, "truncated dylib load command")
            loc, = struct.unpack_from("<I", data, offset + 8)
            require(24 <= loc < size, "bad dylib load path")
            payload = data[offset + loc:offset + size]
            require(b"\x00" in payload, "unterminated dylib load path")
            dylib = payload.split(b"\x00", 1)[0]
            require(dylib.startswith((b"/usr/lib/", b"/System/Library/Frameworks/")),
                    "unexpected non-system linked library")
        offset += size
    require(offset == end and native == 1 and signature == 1, "missing unique native build/signature commands")

def verify(ipa: Path, quiet: bool = False) -> str:
    require(ipa.is_file() and ipa.stat().st_size <= MAX_IPA, "missing or excessive archive")
    with zipfile.ZipFile(ipa) as z:
        infos = z.infolist()
        names = [entry.filename for entry in infos]
        require(0 < len(names) <= 4096 and len(set(names)) == len(names)
                and len({name.casefold() for name in names}) == len(names), "duplicate or excessive entries")
        require(sum(e.file_size for e in infos) <= 400 * 1024 * 1024, "excessive uncompressed size")
        for entry in infos:
            name = entry.filename
            require(name.startswith(PREFIX) and not name.endswith("/") and
                    all(p not in ("", ".", "..") for p in name.split("/")) and "\\" not in name,
                    "unexpected IPA path")
            rel = PurePosixPath(name).parts[2:]
            require(all(p.lower() not in {"embedded.mobileprovision", "plugins", "frameworks", "python",
                        "credentials.env", "exteria_credentials.h"} and not p.lower().endswith(
                        (".appex", ".dylib", ".py", ".pyc", ".plugin")) for p in rel),
                    "private, executable-extension, or plugin content in stock package")
            require(stat.S_IFMT(entry.external_attr >> 16) in {0, stat.S_IFREG}
                    and not entry.flag_bits & 1, "special file, symlink or ZIP encryption")
        require(PREFIX + "Info.plist" in names and PREFIX + EXECUTABLE in names, "missing app plist/executable")
        require(PREFIX + "LICENSE-Exteria.txt" in names and PREFIX + "ABOUT-Exteria-Fork.txt" in names
                and PREFIX + "LICENSE-OpenSSL.txt" in names,
                "required license/source provenance missing")
        require(PREFIX + "_CodeSignature/CodeResources" in names, "missing bundle signature resources")
        require(z.testzip() is None, "ZIP CRC mismatch")
        info = plistlib.loads(z.read(PREFIX + "Info.plist"))
        require(info.get("CFBundleIdentifier") == STOCK_BUNDLE_ID and info.get("CFBundleExecutable") == EXECUTABLE
                and info.get("CFBundleDisplayName") == "LarpGram" and info.get("CFBundleName") == "LarpGram"
                and info.get("CFBundleShortVersionString") == STOCK_MARKETING_VERSION and info.get("CFBundleVersion") == STOCK_BUILD_VERSION
                and info.get("MinimumOSVersion") == IOS_TARGET and info.get("UIRequiredDeviceCapabilities") == ["arm64"],
                "bad stock app metadata")
        require(info.get("UIFileSharingEnabled") is False and info.get("UIBackgroundModes") == ["audio"] and
                info.get("LSSupportsOpeningDocumentsInPlace") is False and
                "CFBundleDocumentTypes" not in info and "LSApplicationQueriesSchemes" not in info
                and info.get("CFBundleURLTypes") == [{"CFBundleURLName": STOCK_BUNDLE_ID,
                    "CFBundleURLSchemes": [URL_SCHEME]}],
                "unexpected background, files, or URL permissions")
        require(not info.get("NSAppTransportSecurity", {}).get("NSAllowsArbitraryLoads"), "weak transport defaults")
        require((z.getinfo(PREFIX + EXECUTABLE).external_attr >> 16) & 0o111 != 0, "non-executable binary")
        check_macho(z.read(PREFIX + EXECUTABLE))
    digest = hashlib.sha256(ipa.read_bytes()).hexdigest()
    if not quiet:
        print(f"Native iOS arm64; one app; no extensions, plugins, profile, or bundled frameworks. SHA-256: {digest}")
    return digest

def pack(source: Path, out: Path) -> None:
    require(sys.platform == "darwin", "only native macOS packaging is supported")
    require(not out.exists(), "refusing to overwrite a previous IPA")
    build = source / "build"
    staged = build / "stage/Exteria.app"
    binary = build / f"arm64/{EXECUTABLE}"
    require(staged.is_dir() and binary.is_file(), "run the native build and stage first")
    require(not any(p.is_symlink() for p in staged.rglob("*")), "untrusted staged symlink")
    out.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".ipa-", dir=out.parent) as tmp:
        work = Path(tmp)
        app = work / "Payload/VisualGram.app"
        shutil.copytree(staged, app)
        for resource in ("uk.lproj/Localizable.strings", "apple-settings-profile@3x.png", "gram-card@3x.png"):
            require((app / resource).is_file() and (app / resource).stat().st_size > 0, "missing V7 resource")
        for name in ("github-roots.pem", "python.txt"):
            candidate = app / name
            if candidate.is_file():
                candidate.unlink()
        (app / "Info.plist").write_bytes(plistlib.dumps(stock_plist((source/"packaging/Info.plist").read_bytes())))
        shutil.copyfile(binary, app / EXECUTABLE)
        (app / EXECUTABLE).chmod(0o755)
        shutil.copyfile(source / "LICENSE", app / "LICENSE-Exteria.txt")
        shutil.copyfile(source / "LICENSE.gpl-3.0", app / "LICENSE-Exteria-GPL3-Reference.txt")
        openssl_license = Path(os.environ.get("EXTERIA_OPENSSL_LICENSE", "/nonexistent"))
        require(openssl_license.is_file(), "missing OpenSSL license notice")
        shutil.copyfile(openssl_license, app / "LICENSE-OpenSSL.txt")
        (app / "ABOUT-Exteria-Fork.txt").write_text(
            "LarpGram (formerly VisualGram) is an independent local fork of Exteria, not endorsed by its authors.\n"
            "Customization by 4erta; original Exteria credits and license retained.\n"
            f"Upstream: https://github.com/sqmrak/exteria at {SOURCE_COMMIT}.\n"
            "Stock iOS arm64 build configuration, no imported scripts or jailbreak install hooks.\n"
            "See source and changes supplied alongside this private build; full Exteria team credits "
            "are retained in the app's About section.\n",
            encoding="utf-8"
        )
        subprocess.run(["/usr/bin/codesign", "--force", "--sign", "-", "--timestamp=none", str(app)], check=True)
        subprocess.run(["/usr/bin/codesign", "--verify", "--strict", str(app)], check=True)
        ent = subprocess.run(["/usr/bin/codesign", "--display", "--entitlements", "-", str(app)],
                             stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=True).stdout.strip()
        require(not ent or plistlib.loads(ent) == {}, "unexpected embedded entitlements")
        tmpipa = work / out.name
        with zipfile.ZipFile(tmpipa, mode="x", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as z:
            for f in sorted(p for p in app.rglob("*") if p.is_file()):
                z.write(f, f.relative_to(work).as_posix())
        verify(tmpipa, quiet=True)
        # No overwrite if another process publishes this file while verification runs.
        os.link(tmpipa, out)

def main() -> None:
    p = argparse.ArgumentParser(description=__doc__)
    sp = p.add_subparsers(dest="mode", required=True)
    build = sp.add_parser("pack")
    build.add_argument("source", type=Path)
    build.add_argument("ipa", type=Path)
    check = sp.add_parser("verify")
    check.add_argument("ipa", type=Path)
    a = p.parse_args()
    if a.mode == "pack":
        pack(a.source.resolve(strict=True), a.ipa.resolve())
    else:
        verify(a.ipa.resolve(strict=True))

if __name__ == "__main__":
    main()
