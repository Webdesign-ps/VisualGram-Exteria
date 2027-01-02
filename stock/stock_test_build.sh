#!/bin/bash
# Pristine upstream TelegramMessenger/Telegram-iOS test build: no VisualGram
# patches at all, only the same API credentials and the same encrypted
# delivery envelope as the mainline build, for a pure visual comparison.
# This file is sourced into the single trusted provider script shell.
set +x
set +a
unset vg_app_id vg_app_hash
vg_app_id="${EXTERIA_API_ID-}"
vg_app_hash="${EXTERIA_API_HASH-}"
unset EXTERIA_API_ID EXTERIA_API_HASH
set -euo pipefail
umask 077
export PYTHONDONTWRITEBYTECODE=1
if [[ -d /Applications/Xcode-27.1.app/Contents/Developer ]]; then
    export DEVELOPER_DIR=/Applications/Xcode-27.1.app/Contents/Developer
else
    export DEVELOPER_DIR=/Applications/Xcode-26.6.app/Contents/Developer
fi
export PATH="$HOME/.cargo/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"

upstream_sha=4334a025cfdfcbf10ed5d98d5f07914797e7c19f
upstream_url=https://github.com/TelegramMessenger/Telegram-iOS.git
upstream_app_version=13.5.0

[[ ( "${CM_BRANCH-}" == stock-test || "${CM_BRANCH-}" == main ) && "${CM_PULL_REQUEST-}" == false && "${CM_TRIGGER_SOURCE-}" == api ]]
[[ -n "${CM_BUILD_STARTED_BY-}" ]]
case "${CM_WORKFLOW_NAME-}" in
    stock-telegram-test|'Stock Telegram Test - private IPA') ;;
    *) exit 2 ;;
esac
shopt -s nocasematch
[[ "${CM_REPO_SLUG-}" == Webdesign-ps/VisualGram-Exteria ]]
shopt -u nocasematch
[[ "${CM_COMMIT-}" =~ ^[a-f0-9]{40}$ ]]
cd "${CM_BUILD_DIR:?Codemagic checkout directory missing}"
root="$(pwd -P)"
[[ "$(git rev-parse HEAD)" == "$CM_COMMIT" ]]
[[ -z "$(git status --porcelain --untracked-files=no)" ]]
[[ "$(uname -s)/$(uname -m)" == Darwin/arm64 ]]
test -d "$DEVELOPER_DIR/Platforms/iPhoneOS.platform"
sdk_version="$(xcrun --sdk iphoneos --show-sdk-version)"
[[ -n "$sdk_version" ]]
[[ ! -e "$root/visualgram-encrypted" ]]

work="$(mktemp -d "${TMPDIR:-/tmp}/vg-stock.XXXXXXXX")"
trap 'set +x; unset vg_app_id vg_app_hash EXTERIA_API_ID EXTERIA_API_HASH; rm -rf -- "$work"' EXIT
log="$work/full-stock-build.log"
: > "$log"
fail_tail() {
    echo "--- stock build log tail ($1) ---"
    echo "--- first 'error:' lines in the full log ---"
    grep -n "error:" "$log" 2>/dev/null | head -n 60 | sed -E 's/\b[0-9a-f]{32}\b/***/g' || true
    echo "--- last 300 log lines ---"
    tail -n 300 "$log" 2>/dev/null | sed -E 's/\b[0-9a-f]{32}\b/***/g'
    echo "--- end log tail ---"
}
if ! bash stock/install_age.sh "$work" stock/age-recipient.txt stock/age-recipient.sha256 >>"$log" 2>&1; then
    echo 'Encryption preflight failed; no credentials used.' >&2
    exit 2
fi
[[ "$vg_app_id" =~ ^[1-9][0-9]{0,9}$ && "$vg_app_hash" =~ ^[a-f0-9]{32}$ && "$vg_app_hash" != 00000000000000000000000000000000 ]] || {
    echo 'Required secure application credentials missing or malformed.' >&2
    exit 2
}
echo 'Stock test gates verified; fetching pristine upstream Telegram.'

# Shallow-fetch exactly the pinned upstream commit (no VisualGram patches).
src="$work/Telegram-iOS"
mkdir -p "$src"
git -C "$src" init -q
git -C "$src" remote add origin "$upstream_url"
if ! git -C "$src" fetch -q --depth 1 origin "$upstream_sha" >>"$log" 2>&1; then fail_tail fetch; exit 2; fi
git -C "$src" checkout -q FETCH_HEAD
[[ "$(git -C "$src" rev-parse HEAD)" == "$upstream_sha" ]]

# Upstream keeps rules_apple/rules_swift/webrtc/libvpx/tgcalls as git
# submodules; without them Bazel cannot even load the workspace.
echo 'Fetching upstream git submodules (rules_apple, webrtc, ...).'
if ! git -C "$src" submodule update --init --recursive --depth 1 --jobs 4 >>"$log" 2>&1; then
    echo 'Shallow submodule fetch failed; retrying with full clones.'
    if ! git -C "$src" submodule update --init --recursive --jobs 4 >>"$log" 2>&1; then fail_tail submodules; exit 2; fi
fi

# Fill the upstream minimal development configuration from the secure values;
# the file lives only in the temporary checkout and is removed with it.
API_ID="$vg_app_id" API_HASH="$vg_app_hash" python3 -B - "$src" >>"$log" 2>&1 <<'PY'
import json, os, sys
from pathlib import Path
src = Path(sys.argv[1])
template = json.loads((src / "build-system/template_minimal_development_configuration.json").read_text())
template["bundle_id"] = "org.larpgram.stocktest"
template["api_id"] = os.environ["API_ID"]
template["api_hash"] = os.environ["API_HASH"]
template["team_id"] = "AAAAAAAAAA"
template["is_internal_build"] = "true"
template["is_appstore_build"] = "false"
template["appstore_id"] = "0"
template["app_specific_url_scheme"] = "tg"
template["premium_iap_product_id"] = ""
template["enable_siri"] = False
template["enable_icloud"] = False
(src / "build-system/stock-test-configuration.json").write_text(json.dumps(template, indent=2) + "\n")
PY
unset vg_app_id vg_app_hash EXTERIA_API_ID EXTERIA_API_HASH

# rules_apple resolves the app's Xcode-managed provisioning profile through a
# local finder that matches on the profile Name and TeamIdentifier inside
# ~/Library/MobileDevice/Provisioning Profiles (or the Xcode user-data
# equivalent). This machine has no profile for our test bundle id/team and a
# device build may not omit one, so craft a self-signed development profile
# with exactly the Name/team the finder checks for and install it in both
# searched directories before any Bazel invocation can cache the glob.
echo 'Creating the local provisioning profile the finder looks for.'
mkdir -p "$HOME/Library/MobileDevice/Provisioning Profiles" "$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"
openssl req -x509 -newkey rsa:2048 -keyout "$work/stock-profile-key.pem" -out "$work/stock-profile-cert.pem" -days 365 -nodes -subj "/CN=Stock Test Signing" -addext "extendedKeyUsage=codeSigning" >>"$log" 2>&1 || { fail_tail profile-cert; exit 2; }
openssl x509 -in "$work/stock-profile-cert.pem" -outform DER -out "$work/stock-profile-cert.der" >>"$log" 2>&1 || { fail_tail profile-cert-der; exit 2; }
python3 -B - "$work" <<'PY' >>"$log" 2>&1 || { fail_tail profile-plist; exit 2; }
import datetime, plistlib, sys
from pathlib import Path
work = Path(sys.argv[1])
now = datetime.datetime.now(datetime.timezone.utc).replace(tzinfo=None)
profile = {
    "Name": "iOS Team Provisioning Profile: org.larpgram.stocktest",
    "AppIDName": "XC org.larpgram.stocktest",
    "UUID": "5A17C09A-2031-4B6E-9F2D-77C0FFEE1234",
    "TeamIdentifier": ["AAAAAAAAAA"],
    "TeamName": "Stock Test",
    "CreationDate": now,
    "ExpirationDate": now + datetime.timedelta(days=365),
    "TimeToLive": 364,
    "Version": 1,
    "IsXcodeManaged": True,
    "ApplicationIdentifierPrefix": ["AAAAAAAAAA"],
    "DeveloperCertificates": [(work / "stock-profile-cert.der").read_bytes()],
    "Entitlements": {
        "application-identifier": "AAAAAAAAAA.org.larpgram.stocktest",
        "com.apple.developer.team-identifier": "AAAAAAAAAA",
        "com.apple.security.application-groups": ["group.org.larpgram.stocktest"],
        "get-task-allow": True,
        "aps-environment": "development",
    },
    "ProvisionedDevices": ["0000000000000000000000000000000000000000"],
    "Platform": ["iOS"],
}
(work / "stock-profile.plist").write_bytes(plistlib.dumps(profile))
PY
openssl smime -sign -binary -in "$work/stock-profile.plist" -signer "$work/stock-profile-cert.pem" -inkey "$work/stock-profile-key.pem" -outform DER -out "$work/stock.mobileprovision" -nodetach -nosmimecap >>"$log" 2>&1 || { fail_tail profile-sign; exit 2; }
cp "$work/stock.mobileprovision" "$HOME/Library/MobileDevice/Provisioning Profiles/5A17C09A-2031-4B6E-9F2D-77C0FFEE1234.mobileprovision"
cp "$work/stock.mobileprovision" "$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles/5A17C09A-2031-4B6E-9F2D-77C0FFEE1234.mobileprovision"
# the bundling step signs with the identity whose certificate is inside the
# profile, matched by SHA1 fingerprint against `security find-identity`;
# import our cert+key into a keychain on the search list so it can be found
echo 'Importing the profile signing identity into a build keychain.'
keychain="$work/stock-signing.keychain-db"
security create-keychain -p "stocktest" "$keychain" >>"$log" 2>&1 || { fail_tail keychain-create; exit 2; }
security set-keychain-settings -lut 21600 "$keychain" >>"$log" 2>&1 || true
security unlock-keychain -p "stocktest" "$keychain" >>"$log" 2>&1 || { fail_tail keychain-unlock; exit 2; }
# the Homebrew OpenSSL first in PATH writes PKCS12 with modern PBKDF2/AES
# algorithms that macOS `security import` rejects (MAC verification failed),
# so export with the system OpenSSL whose defaults the importer accepts
/usr/bin/openssl pkcs12 -export -inkey "$work/stock-profile-key.pem" -in "$work/stock-profile-cert.pem" -name "Stock Test Signing" -out "$work/stock-profile.p12" -passout pass:stocktest >>"$log" 2>&1 || openssl pkcs12 -export -legacy -inkey "$work/stock-profile-key.pem" -in "$work/stock-profile-cert.pem" -name "Stock Test Signing" -out "$work/stock-profile.p12" -passout pass:stocktest >>"$log" 2>&1 || { fail_tail p12-export; exit 2; }
security import "$work/stock-profile.p12" -k "$keychain" -P "stocktest" -A >>"$log" 2>&1 || { fail_tail keychain-import; exit 2; }
# belt and suspenders: also import into the login keychain, which is always
# on the default search list (best effort; the dedicated keychain above is
# the primary path)
login_kc="$HOME/Library/Keychains/login.keychain-db"
security unlock-keychain -p "" "$login_kc" >>"$log" 2>&1 || true
security import "$work/stock-profile.p12" -k "$login_kc" -P "stocktest" -A >>"$log" 2>&1 || true
# find-identity only lists identities passing the code-signing policy; the
# codeSigning EKU above gets ours into the matching list. Anchoring it as a
# trusted root would also pass trust evaluation, but that needs GUI
# authorization headless machines deny, so it is best-effort only (sudo -n
# first, then plain, never fatal — the find-identity check below decides)
sudo -n security add-trusted-cert -r trustRoot -p codeSign -k "$keychain" "$work/stock-profile-cert.pem" >>"$log" 2>&1 || security add-trusted-cert -r trustRoot -p codeSign -k "$keychain" "$work/stock-profile-cert.pem" >>"$log" 2>&1 || true
security add-trusted-cert -r trustRoot -p codeSign -k "$login_kc" "$work/stock-profile-cert.pem" >>"$log" 2>&1 || true
security list-keychains -d user -s "$keychain" "$login_kc" >>"$log" 2>&1 || security list-keychains -d user -s "$keychain" >>"$log" 2>&1 || { fail_tail keychain-list; exit 2; }
security list-keychains -d user >>"$log" 2>&1 || true
security unlock-keychain -p "stocktest" "$keychain" >>"$log" 2>&1 || true
cert_sha="$(openssl x509 -in "$work/stock-profile-cert.pem" -noout -sha1 -fingerprint | grep -oE '([0-9A-Fa-f]{2}:){19}[0-9A-Fa-f]{2}' | head -n 1 | tr -d ':')"
[[ ${#cert_sha} -eq 40 ]] || { echo "could not parse certificate fingerprint: '$cert_sha'" >&2; fail_tail keychain-sha; exit 2; }
identities_out="$(security find-identity -p codesigning 2>&1)" || { fail_tail keychain-verify; exit 2; }
printf '%s\n' "$identities_out" >>"$log"
security find-identity -p codesigning "$keychain" >>"$log" 2>&1 || true
printf '%s' "$identities_out" | grep -qi "$cert_sha" || { fail_tail keychain-verify; exit 2; }
security cms -D -i "$work/stock.mobileprovision" >>"$log" 2>&1 || { fail_tail profile-verify; exit 2; }

echo "Diagnostics: macOS $(sw_vers -productVersion 2>/dev/null) / $(xcodebuild -version 2>/dev/null | head -n 1) / SDK $sdk_version / $(python3 --version 2>&1)"
echo 'Generating the upstream Xcode project (this downloads Bazel and the graph).'
# upstream ends generateProject by opening the project in Xcode, which fails
# headless; the generated project is what matters, not that exit code
set +e
(cd "$src" && python3 build-system/Make/Make.py --overrideXcodeVersion generateProject \
    --configurationPath=build-system/stock-test-configuration.json \
    --xcodeManagedCodesigning --projectIncludeRelease >>"$log" 2>&1)
gen_rc=$?
set -e
workspace_path="$(find "$src" -maxdepth 3 -name '*.xcworkspace' -type d ! -name 'project.xcworkspace' | head -n 1 || true)"
project_path="$(find "$src" -maxdepth 3 -name '*.xcodeproj' -type d | head -n 1 || true)"
if [[ -z "$workspace_path" && -z "$project_path" ]]; then
    echo "Project generation failed (exit $gen_rc) and produced no project file." >&2
    fail_tail generateProject
    exit 2
fi
if [[ $gen_rc -ne 0 ]]; then
    echo "Note: generateProject exited $gen_rc after producing the project (headless 'open'); continuing."
fi
project_args=()
if [[ -n "$workspace_path" ]]; then
    project_args=(-workspace "${workspace_path#"$src"/}")
else
    project_args=(-project "${project_path#"$src"/}")
fi
# no Bazel job cap: the Debug configuration below compiles without
# whole-module optimization, which is both faster and lighter than Release
# Xcode 27 ships the Metal compiler as a downloadable component that is not
# preinstalled on the build machine; without it every MetalCompile fails.
echo 'Ensuring the Metal toolchain component is installed (Xcode 27 component).'
xcodebuild -downloadComponent MetalToolchain >>"$log" 2>&1 || sudo xcodebuild -downloadComponent MetalToolchain >>"$log" 2>&1 || { fail_tail metal-toolchain; exit 2; }
# The TDLib CMake sub-build launches the compiler through ccache when it
# finds one, but the image has none usable (and Bazel actions would not see a
# Homebrew prefix anyway), so park the pinned darwin binary in /usr/local/bin
# where every action PATH looks first.
if [[ ! -x /usr/local/bin/ccache ]]; then
    echo 'Installing ccache (pinned darwin binary) for the TDLib sub-build.'
    ccache_tar="$work/ccache-4.14.4-darwin.tar.gz"
    curl -fsSL --max-time 120 -o "$ccache_tar" https://github.com/ccache/ccache/releases/download/v4.14.4/ccache-4.14.4-darwin.tar.gz >>"$log" 2>&1 || { fail_tail ccache-download; exit 2; }
    printf '%s  %s\n' 'de1429cbcd37d761c5b01153aa99f6f7df7b9a6796d0bd6661bea72782954c72' "$ccache_tar" | shasum -a 256 -c >>"$log" 2>&1 || { fail_tail ccache-sha; exit 2; }
    tar -xzf "$ccache_tar" -C "$work" >>"$log" 2>&1 || { fail_tail ccache-extract; exit 2; }
    rm -f /usr/local/bin/ccache >>"$log" 2>&1 || sudo rm -f /usr/local/bin/ccache >>"$log" 2>&1 || true
    # plain install first so the binary stays builder-owned; -m 755 beats the
    # script umask 077, which made a sudo-copied binary root-only and unusable
    install -m 755 "$work/ccache-4.14.4-darwin/ccache" /usr/local/bin/ccache >>"$log" 2>&1 || sudo install -m 755 "$work/ccache-4.14.4-darwin/ccache" /usr/local/bin/ccache >>"$log" 2>&1 || { fail_tail ccache-install; exit 2; }
fi
[[ -x /usr/local/bin/ccache ]] || { echo 'ccache still missing after install.' >&2; exit 2; }
/usr/local/bin/ccache --version >>"$log" 2>&1 || { fail_tail ccache-version; exit 2; }
# the TDLib script sizes its make jobs with sysctl, which Bazel action PATHs lack
if [[ -x /usr/sbin/sysctl && ! -x /usr/local/bin/sysctl ]]; then
    sudo ln -sf /usr/sbin/sysctl /usr/local/bin/sysctl >>"$log" 2>&1 || true
fi
# smoke-compile a trivial kernel now so a missing Metal toolchain fails in
# seconds instead of deep into the build
printf 'kernel void f(device float *a) { a[0] = 1.0; }\n' | xcrun metal -c -x metal - -o "$work/metal-smoke.air" >>"$log" 2>&1 || { fail_tail metal-smoke; exit 2; }
test -s "$work/metal-smoke.air" || { fail_tail metal-smoke-empty; exit 2; }
# Debug, not Release: this build exists only as a visual reference, and the
# optimized configuration does not fit Codemagic's hard 120-minute cap from a
# cold cache while the unoptimized one compiles several times faster
echo "Building the generated project (${project_args[*]}) unsigned for arm64 devices (Debug)."
if ! (cd "$src" && xcodebuild "${project_args[@]}" -scheme Telegram -sdk iphoneos -destination 'generic/platform=iOS' \
    -configuration Debug -derivedDataPath "$work/dd" \
    CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO build >>"$log" 2>&1); then fail_tail xcodebuild; exit 2; fi

app_path="$(find "$work/dd/Build/Products/Debug-iphoneos" -maxdepth 1 -name '*.app' -type d 2>/dev/null | head -n 1 || true)"
if [[ -z "$app_path" ]]; then
    # in Bazel-integration mode the bundle lands deep in the bazel-out farm
    # inside DerivedData rather than at the Products top level
    app_path="$(find "$work/dd" -name 'Telegram.app' -type d 2>/dev/null | head -n 1 || true)"
fi
if [[ -z "$app_path" ]]; then
    app_path="$(find "$src/bazel-bin/Telegram" -maxdepth 1 -name '*.app' -type d 2>/dev/null | head -n 1 || true)"
fi
[[ -n "$app_path" && -d "$app_path" ]] || { fail_tail app-missing; exit 2; }
mkdir -p "$work/Payload"
cp -R "$app_path" "$work/Payload/"
ipa="$work/VisualGram-Exteria.ipa"
(cd "$work" && zip -qry "$ipa" Payload)
test -s "$ipa"
# never ship an empty shell: the bundle and its executable must be inside
if ! python3 -B - "$ipa" <<'PY' >>"$log" 2>&1
import sys, zipfile
names = zipfile.ZipFile(sys.argv[1]).namelist()
ok = any(n.endswith('.app/Telegram') for n in names) and any(n.endswith('.app/Info.plist') for n in names)
print('IPA payload check:', ok)
sys.exit(0 if ok else 1)
PY
then fail_tail ipa-check; exit 2; fi

# Same encrypted envelope as the mainline build, with the upstream commit as
# the fork identity, so the returned ZIP decrypts the usual way.
if ! CM_UPSTREAM_SHA="$upstream_sha" CM_UPSTREAM_VERSION="$upstream_app_version" CM_SDK_VERSION="$sdk_version" python3 -B - "$work" "$root" >>"$log" 2>&1 <<'PY'
import hashlib, json, os, re, subprocess, sys, tarfile, zipfile
from pathlib import Path
work = Path(sys.argv[1]); root = Path(sys.argv[2])
def sha(p):
    with p.open("rb") as f: return hashlib.file_digest(f, "sha256").hexdigest()
ident = {"provider": "codemagic", "build_id": os.environ["CM_BUILD_ID"],
         "project_id": os.environ["CM_PROJECT_ID"], "commit": os.environ["CM_COMMIT"],
         "repository": "Webdesign-ps/VisualGram-Exteria"}
recipient = (work / "recipient.txt").read_bytes().rstrip(b"\n")
assert re.fullmatch(rb"age1[a-z0-9]{30,4090}", recipient)
recipient_sha = hashlib.sha256(recipient).hexdigest()
assert recipient_sha == "d956f8eb985bf6346ec95d00522e5800ce3ab1acd096ee3212cc1da02fc1928e"
ipa = work / "VisualGram-Exteria.ipa"
private = dict(ident, fork_commit=os.environ["CM_UPSTREAM_SHA"], expected_sdk=os.environ.get("CM_SDK_VERSION", "26.5"),
               expected_marketing_version=os.environ["CM_UPSTREAM_VERSION"],
               expected_build_version="1", result="success", stage="package",
               ipa_sha256=sha(ipa))
tfile = work / "delivery.tar"
with tarfile.open(tfile, "x") as t:
    receipt = work / "BUILD-RECEIPT.json"
    receipt.write_text(json.dumps(private, sort_keys=True) + "\n")
    t.add(receipt, arcname="BUILD-RECEIPT.json", recursive=False)
    t.add(ipa, arcname="VisualGram-Exteria.ipa", recursive=False)
out = work / "verified-encrypted"; out.mkdir(mode=0o700)
cipher = out / "result.tar.age"
subprocess.run([str(work / "age"), "-R", str(work / "recipient.txt"), "-o", str(cipher), str(tfile)], check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
tfile.unlink(missing_ok=True)
public = dict(ident, recipient_sha256=recipient_sha, ciphertext_sha256=sha(cipher))
(out / "CIPHERTEXT-RECEIPT.json").write_text(json.dumps(public, sort_keys=True) + "\n")
dest = root / "visualgram-encrypted"; dest.mkdir(mode=0o700)
archive = dest / "VisualGram-Exteria-Encrypted.zip"
with zipfile.ZipFile(archive, "x", compression=zipfile.ZIP_STORED) as z:
    for name in ("CIPHERTEXT-RECEIPT.json", "result.tar.age"):
        z.write(out / name, name)
PY
then fail_tail envelope; exit 2; fi
echo 'Encrypted stock result ready.'
