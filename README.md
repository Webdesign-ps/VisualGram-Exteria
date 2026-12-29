# VisualGram · Exteria fork

An independent stock-iOS fork of [Exteria](https://github.com/sqmrak/exteria), not endorsed by the upstream team. It reconstructs the complete source from the pinned Exteria v3.9.0-stable commit and the checked-in downstream patch. The upstream license, developer credits and third-party notices remain in the reconstructed source. See `stock/source-lock.json` for exact source and change receipts.

The fork targets iPhone arm64 on iOS 15 and newer. It removes detachable Python plugins, automatic updates, built-in WARP, external diagnostics and selected non-Telegram network providers. VisualGram gift, balance and Premium previews are local-only, clearly marked and do not create server ownership or spendable balances. Push notifications and share extensions are not promised with a free signing account.

## Review and rebuild

- Source: run `bash stock/bootstrap_source.sh ./exteria-source` on a computer with Git and Python 3.11+. This downloads only the public upstream source at the pinned revision and verifies the patch, tree and reproducible fork commit.
- To build with a supported Mac/Xcode, run `bash stock/build_macos.sh deps ./exteria-source ./private-build-cache`. This builds pinned public dependencies, does an actual device ARM64 link probe, and checks every changed C and Objective-C file with a placeholder header. Then choose `smoke` (no IPA) or `package` (private candidate, requires the two legitimate application parameters and verified checked-out fork commit).
- The owner-only GitHub Actions workflow runs on the standard Apple Silicon runner with Xcode 27.1. It requires the exact current reviewed repository commit in `source_sha`; the default `package` first runs all no-secret preflights. Only `EXTERIA_API_ID` and `EXTERIA_API_HASH` are needed as GitHub Actions repository secrets for a working package. The pinned `age` recipient in this source is a public encryption key, not a private decryption identity.
- Only encrypted results are uploaded. This public repo never posts the IPA or raw logs. An authorized recipient can decrypt off-runner and check its receipts. Never publish the real app credentials, the private key, logs, generated headers, compiled objects, or a raw IPA.
- Native compilation, packaging, re-signing, and runtime verification are separate. An ad-hoc stock IPA must be re-signed with an Apple Development profile by SideStore or AltStore. A physical iPhone is required to validate actual install, login, media and account isolation. Do not test with your primary account until those checks pass.

## License and attribution

This is a modified Exteria fork. Always preserve the upstream `LICENSE`, prior license rights and third-party notices, the full developer credit list, the link above, and the rebuildable complete source for recipients. Exteria developers and testers are credited in the source and About screen. The public patch is not a release binary.
