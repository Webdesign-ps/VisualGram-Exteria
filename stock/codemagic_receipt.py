#!/usr/bin/env python3
"""Codemagic result envelope with genuine provider identifiers, no raw public output."""
from __future__ import annotations

import hashlib
import json
import os
from pathlib import Path
import re
import struct
import subprocess
import sys
import tarfile
import zipfile

from ipa import PREFIX, EXECUTABLE, STOCK_MARKETING_VERSION, STOCK_BUILD_VERSION, verify

REPO = "Webdesign-ps/VisualGram-Exteria"
FORK = "176272188292c7862cf7655b13fc74c4de360927"
RECIPIENT = "d956f8eb985bf6346ec95d00522e5800ce3ab1acd096ee3212cc1da02fc1928e"
SDK = 0x001A0500

def sha(p: Path) -> str:
    with p.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()

def provider_id(value: str) -> str:
    # Codemagic documents a UUID; older API identifiers are opaque 24-hex IDs.
    if not re.fullmatch(r"(?:[a-fA-F0-9]{8}(?:-[a-fA-F0-9]{4}){3}-[a-fA-F0-9]{12}|[a-fA-F0-9]{24}|[a-fA-F0-9]{32})", value):
        raise ValueError("invalid Codemagic build identity")
    return value

def metadata() -> dict:
    commit = os.environ["CM_COMMIT"]
    if not re.fullmatch(r"[0-9a-f]{40}", commit):
        raise ValueError("invalid source commit")
    if os.environ["CM_REPO_SLUG"].casefold() != REPO.casefold():
        raise ValueError("invalid Codemagic repository")
    return {"provider":"codemagic", "build_id":provider_id(os.environ["CM_BUILD_ID"]),
            "project_id":provider_id(os.environ["CM_PROJECT_ID"]), "commit":commit, "repository":REPO}

def require_sdk(ipa: Path) -> str:
    digest = verify(ipa, quiet=True)
    with zipfile.ZipFile(ipa) as z:
        b = z.read(PREFIX + EXECUTABLE)
    _, _, _, _, ncmds, _, _, _ = struct.unpack_from("<8I", b)
    offset = 32
    seen = 0
    for _ in range(ncmds):  # ipa.verify already validated all bounds and commands
        cmd, size = struct.unpack_from("<2I", b, offset)
        if cmd == 0x32:
            _, _, sdk, _ = struct.unpack_from("<4I", b, offset + 8)
            if sdk != SDK:
                raise ValueError("native app was not linked against the pinned iOS 26.5 SDK")
            seen += 1
        offset += size
    if seen != 1:
        raise ValueError("missing unique native SDK metadata")
    return digest

def envelope(age: Path, work: Path, dest: Path, result: str, stage: str, ident: dict,
             expected_recipient: str = RECIPIENT) -> None:
    if result not in {"success", "failure"} or stage not in {"bootstrap", "tools", "preflight", "smoke", "credentials", "package"}:
        raise ValueError("invalid result stage")
    if result == "success" and stage != "package":
        raise ValueError("only complete package may succeed")
    rfile = work / "recipient.txt"
    recip = rfile.read_bytes().rstrip(b"\n")
    if not re.fullmatch(b"age1[a-z0-9]{30,4090}", recip) or hashlib.sha256(recip).hexdigest() != expected_recipient:
        raise ValueError("recipient mismatch")
    # Nothing is drawn from an arbitrary path or provider-controlled build ID.
    ipa = work / "cache" / "VisualGram-Exteria.ipa"
    diagnostic = work / "full-private-build.log"
    private = dict(ident, fork_commit=FORK, expected_sdk="26.5", expected_marketing_version=STOCK_MARKETING_VERSION,
                   expected_build_version=STOCK_BUILD_VERSION, result=result, stage=stage)
    if result == "success":
        private.update(ipa_sha256=require_sdk(ipa))
    tfile = work / "delivery.tar"
    try:
        with tarfile.open(tfile, "x") as t:
            receipt = work / "BUILD-RECEIPT.json"
            receipt.write_text(json.dumps(private, sort_keys=True) + "\n")
            t.add(receipt, arcname="BUILD-RECEIPT.json", recursive=False)
            if result == "success":
                t.add(ipa, arcname="VisualGram-Exteria.ipa", recursive=False)
            else:
                kept = work / "NATIVE-DIAGNOSTIC.log"
                size = diagnostic.stat().st_size
                if size > 32 * 1024 * 1024:
                    with diagnostic.open("rb") as f:
                        head = f.read(4 * 1024 * 1024)
                        f.seek(-28 * 1024 * 1024, os.SEEK_END)
                        kept.write_bytes(head + b"\n[Log middle omitted for size]\n" + f.read())
                else:
                    kept.write_bytes(diagnostic.read_bytes())
                t.add(kept, arcname="NATIVE-DIAGNOSTIC.log", recursive=False)
        out = work / "verified-encrypted"
        out.mkdir(mode=0o700)
        cipher = out / "result.tar.age"
        subprocess.run([str(age), "-R", str(rfile), "-o", str(cipher), str(tfile)],
                       check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        if not cipher.is_file() or not 0 < cipher.stat().st_size <= 390 * 1024 * 1024:
            raise ValueError("encrypted payload invalid")
        public = dict(ident, recipient_sha256=expected_recipient, ciphertext_sha256=sha(cipher))
        (out / "CIPHERTEXT-RECEIPT.json").write_text(json.dumps(public, sort_keys=True) + "\n")
        # One transport ZIP, whose contents are exactly the authenticated ciphertext and its receipt.
        archive = work / "VisualGram-Exteria-Encrypted.zip"
        names = ["CIPHERTEXT-RECEIPT.json", "result.tar.age"]
        with zipfile.ZipFile(archive, "x", compression=zipfile.ZIP_STORED) as z:
            for name in names:
                z.write(out / name, name)
        with zipfile.ZipFile(archive) as z:
            if z.namelist() != names or z.testzip() is not None:
                raise ValueError("artifact ZIP structure")
            with z.open("result.tar.age") as f:
                if hashlib.file_digest(f, "sha256").hexdigest() != public["ciphertext_sha256"]:
                    raise ValueError("artifact export mismatch")
        dest.mkdir(mode=0o700, exist_ok=False)
        target = dest / archive.name
        with archive.open("rb") as src, target.open("xb") as dst:
            import shutil
            shutil.copyfileobj(src, dst)
        if sha(target) != sha(archive):
            raise ValueError("artifact transfer mismatch")
    finally:
        tfile.unlink(missing_ok=True)

def main() -> None:
    age,work,dest = (Path(x).resolve() for x in sys.argv[1:4])
    result,stage=sys.argv[4:6]
    if any(k in os.environ for k in ("EXTERIA_API_ID", "EXTERIA_API_HASH")):
        raise RuntimeError("application credentials must be absent from receipt process")
    root=Path(os.environ["CM_BUILD_DIR"]).resolve(strict=True)
    if dest != root / "visualgram-encrypted" or dest.exists() or work.parent == root:
        raise ValueError("unexpected delivery paths")
    envelope(age,work,dest,result,stage,metadata())
    print("Encrypted result verified.")

if __name__=="__main__":
    main()
