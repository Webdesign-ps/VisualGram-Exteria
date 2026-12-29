from pathlib import Path
import os
import plistlib
from struct import pack
from tempfile import TemporaryDirectory
import tomllib
import unittest
from zipfile import ZipFile, ZipInfo

from ipa import EXECUTABLE, IOS_TARGET, MIN_IOS, PREFIX, STOCK_BUNDLE_ID, STOCK_MARKETING_VERSION, STOCK_BUILD_VERSION, InvalidIPA, check_macho, stock_plist, verify
from prepare import profile, codec_script

UPSTREAM = Path(os.environ.get("VISUALGRAM_SOURCE_FIXTURE", Path(__file__).resolve().parents[2] / "upstream"))

def test_header(*, platform=2, min_os=MIN_IOS, cpu=0x0100000C, with_sign=True):
    size = 40 if with_sign else 24
    result = pack("<8I", 0xFEEDFACF, cpu, 0, 2, 2 if with_sign else 1, size, 0, 0)
    result += pack("<6I", 0x32, 24, platform, min_os, min_os, 0)
    if with_sign:
        result += pack("<4I", 0x1D, 16, len(result) + 16, 20)
        result += pack(">5I", 0xFADE0CC0, 20, 1, 0, 20)
    return result

class StockBuildTests(unittest.TestCase):
    def test_local_preview_boundary(self):
        visual = (UPSTREAM / "app/features/settings/exteria_visual_gram.m").read_text(encoding="utf-8")
        start = visual.index("BOOL ExteriaFakeRecordSentGift(")
        end = visual.index("BOOL ExteriaFakeBuyCollectible", start)
        local = visual[start:end]
        self.assertIn('record[@"peer"] = @(dialog.peerId);', local)
        self.assertIn('gift.local) return NO; // owned NFTs go through ExteriaFakeSendOwnedNFT', local)
        self.assertIn("VGWrite(session, account, state)", local)
        for call in ("sendMessage:", "sendGift:", "payments.", "openRealGiftCatalog",
                     "loadGramWallet:", "NSURLSession", "performSelector:", "insertMessage:"):
            self.assertNotIn(call, local)
        self.assertIn('state[@"localEvents"]', visual)
        self.assertIn("VGModeEnabled", visual)
        profile = (UPSTREAM / "app/features/profile/exteria_profile_details.m").read_text(encoding="utf-8")
        self.assertNotIn("LarpLocalBalance(", profile)
        real_profile = (UPSTREAM / "app/features/chats/exteria_profile_controller.m").read_text(encoding="utf-8")
        self.assertNotIn("LarpGiftStrip(", real_profile)
        chat = (UPSTREAM / "app/features/chats/exteria_chat_controller.m").read_text(encoding="utf-8")
        self.assertIn("case ExteriaAttachGift: [self openRealGiftCatalog]", chat)
        self.assertNotIn("ExteriaAttachDemo", chat)
        self.assertNotIn("LarpOffersChatDemo", chat)
        settings = (UPSTREAM / "app/features/chats/exteria_settings_controller.m").read_text(encoding="utf-8")
        self.assertIn("LarpShowRealWallet", settings)

    def test_ukrainian_strings(self):
        import re
        folder = UPSTREAM / "resources/localization"
        def strings(lang):
            text = (folder / (lang + ".lproj") / "Localizable.strings").read_text(encoding="utf-8")
            return dict(re.findall(r'^"([^"]+)"\s*=\s*"(.*)";', text, re.M))
        en, uk = strings("en"), strings("uk")
        self.assertTrue(len(en) > 2900 and en.keys() <= uk.keys())
        for key in en:
            fmt = r"%[0-9.$+luz-]*[@difgus%]"
            self.assertEqual(re.findall(fmt, en[key]), re.findall(fmt, uk[key]), key)
        self.assertEqual(uk["tab.calls"], "Виклики")
        self.assertEqual(uk["settings.myprofile"], "Мій профіль")
        self.assertEqual(uk["larp.local"], "Локально")

    def test_exact_graph(self):
        text = profile((UPSTREAM / "meow.toml").read_text())
        graph = tomllib.loads(text)
        self.assertEqual(graph["default"], ["app", "stage"])
        self.assertEqual(list(graph["slice"]), ["arm64"])
        self.assertEqual(graph["target"]["app"]["src"][1]["files"], ["core/pyhost/exteria_surface.c"])
        self.assertNotIn("libpython", text)
        self.assertNotIn("ldid", text)
        self.assertNotIn("EXTERIA_SDK_V7", text)

    def test_changed_anchor_fails_closed(self):
        text = (UPSTREAM / "meow.toml").read_text().replace("arm64-apple-ios7.0", "arm64-apple-ios16.0")
        with self.assertRaises(ValueError):
            profile(text)

    def test_codec_dependencies_arm64_only(self):
        script = codec_script((UPSTREAM / "scripts/build_sticker_codecs.sh").read_text())
        self.assertIn("minimum=15.0", script)
        self.assertIn("libvpx_vp9,flac", script)
        self.assertIn("--disable-network", script)
        self.assertNotIn("EXTERIA_SDK_V7", script)

    def test_stock_manifest_never_claims_permission(self):
        p = stock_plist((UPSTREAM / "packaging/Info.plist").read_bytes())
        self.assertEqual(p["CFBundleIdentifier"], STOCK_BUNDLE_ID)
        self.assertEqual(p["CFBundleShortVersionString"], STOCK_MARKETING_VERSION)
        self.assertEqual(p["CFBundleVersion"], STOCK_BUILD_VERSION)
        self.assertEqual(STOCK_MARKETING_VERSION, "3.9.0")
        self.assertEqual(STOCK_BUILD_VERSION, "3.9.9")
        self.assertEqual(p["MinimumOSVersion"], IOS_TARGET)
        self.assertEqual(p["UIBackgroundModes"], ["audio"])
        self.assertEqual(p["UIRequiredDeviceCapabilities"], ["arm64"])
        self.assertFalse(p["UIFileSharingEnabled"])
        self.assertNotIn("CFBundleDocumentTypes", p)

    def test_arm64_device_structure(self):
        check_macho(test_header())

    def test_no_simulator_or_macos(self):
        for platform in (1, 7):
            with self.assertRaises(InvalidIPA):
                check_macho(test_header(platform=platform))

    def test_no_wrong_target(self):
        with self.assertRaises(InvalidIPA):
            check_macho(test_header(min_os=14 << 16))

    def test_no_armv7_or_o32(self):
        with self.assertRaises(InvalidIPA):
            check_macho(test_header(cpu=12))

    def test_no_missing_signature_command(self):
        with self.assertRaises(InvalidIPA):
            check_macho(test_header(with_sign=False))

    def fixture(self, path, extra=None, *, manifest=None):
        info = stock_plist((UPSTREAM / "packaging/Info.plist").read_bytes())
        if manifest:
            info.update(manifest)
        with ZipFile(path, "w") as z:
            z.writestr(PREFIX + "Info.plist", plistlib.dumps(info))
            z.writestr(PREFIX + "LICENSE-Exteria.txt", "license fixture; not a deliverable")
            z.writestr(PREFIX + "LICENSE-OpenSSL.txt", "license fixture; not a deliverable")
            z.writestr(PREFIX + "ABOUT-Exteria-Fork.txt", "about fixture; not a deliverable")
            z.writestr(PREFIX + "_CodeSignature/CodeResources", "structure fixture")
            executable = ZipInfo(PREFIX + EXECUTABLE)
            executable.external_attr = 0o100755 << 16
            z.writestr(executable, test_header())
            if extra is not None:
                z.writestr(PREFIX + extra, "must reject")

    def test_pass_stock_archive_metadata_fixture(self):
        with TemporaryDirectory() as tmp:
            path = Path(tmp) / "structural-fixture.zip"
            self.fixture(path)
            self.assertEqual(len(verify(path, quiet=True)), 64)

    def test_deny_provision_and_plugins(self):
        with TemporaryDirectory() as tmp:
            for extra in ("embedded.mobileprovision", "PlugIns/Share.appex/Info.plist", "attacker.plugin",
                          "Frameworks/Unknown.dylib", "python/stdlib.py", "credentials.env", "exteria_credentials.h"):
                path = Path(tmp) / "structural-fixture.zip"
                self.fixture(path, extra)
                with self.assertRaises(InvalidIPA):
                    verify(path, quiet=True)

    def test_deny_stale_build_or_changed_service_version(self):
        with TemporaryDirectory() as tmp:
            for field, value in (("CFBundleVersion", "3.9.0"), ("CFBundleShortVersionString", "3.9.9")):
                path = Path(tmp) / (field + ".ipa")
                self.fixture(path, manifest={field:value})
                with self.assertRaises(InvalidIPA):
                    verify(path, quiet=True)

    def test_deny_apptransport_security_bypass(self):
        with TemporaryDirectory() as tmp:
            path = Path(tmp) / "structural-fixture.zip"
            self.fixture(path, manifest={"NSAppTransportSecurity":{"NSAllowsArbitraryLoads":True}})
            with self.assertRaises(InvalidIPA):
                verify(path, quiet=True)

if __name__ == "__main__":
    unittest.main(verbosity=2)
