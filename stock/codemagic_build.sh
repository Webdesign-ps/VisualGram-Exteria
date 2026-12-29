#!/bin/bash
# This file is sourced into the single trusted provider script shell.
# Codemagic imports its secure group at job scope. Keep the two inputs shell-local
# before ANY child process; the provider itself is trusted throughout the job.
set +x
set +a
unset vg_app_id vg_app_hash
vg_app_id="${EXTERIA_API_ID-}"
vg_app_hash="${EXTERIA_API_HASH-}"
unset EXTERIA_API_ID EXTERIA_API_HASH
set -euo pipefail
umask 077
export PYTHONDONTWRITEBYTECODE=1
export DEVELOPER_DIR=/Applications/Xcode-26.6.app/Contents/Developer
export PATH="$HOME/.cargo/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"

# No dynamic provider IDs enter a shell path or command. Enforce the immutable
# parent and exactly the ten reviewed LarpGram V7 files, with no other repository changes.
[[ "${CM_BRANCH-}" == main && "${CM_PULL_REQUEST-}" == false && "${CM_TRIGGER_SOURCE-}" == api ]]
[[ -n "${CM_BUILD_STARTED_BY-}" ]]
case "${CM_WORKFLOW_NAME-}" in
    visualgram-exteria-arm64|'VisualGram Exteria - private IPA') ;;
    *) exit 2 ;;
esac
shopt -s nocasematch
[[ "${CM_REPO_SLUG-}" == Webdesign-ps/VisualGram-Exteria ]]
shopt -u nocasematch
[[ "${CM_COMMIT-}" =~ ^[a-f0-9]{40}$ ]]
cd "${CM_BUILD_DIR:?Codemagic checkout directory missing}"
root="$(pwd -P)"
PYTHONPATH="$root/stock" python3 -B -c 'from codemagic_receipt import metadata; metadata()'
[[ "$(git rev-parse HEAD)" == "$CM_COMMIT" ]]
parent=34b434fa124314e16cfa6fb813e7cceb0d34822c
[[ "$(git rev-list --parents -n 1 HEAD)" == "$CM_COMMIT $parent" ]]
[[ "$(git diff --name-status --no-renames "$parent" HEAD)" == $'M\tstock/age-recipient.sha256\nM\tstock/age-recipient.txt\nM\tstock/bootstrap_source.sh\nM\tstock/codemagic_build.sh\nM\tstock/codemagic_receipt.py\nM\tstock/ipa.py\nA\tstock/larpgram-run7.patch\nM\tstock/native_preflight.py\nM\tstock/source-lock.json\nM\tstock/test_stock.py' ]]
[[ -z "$(git status --porcelain --untracked-files=no)" ]]
printf '%s  %s\n' '614ace012c1a0a01fd572223361bbbb13747c964273377718a9190de61d1c7a4' stock/source-lock.json | shasum -a 256 -c >/dev/null
python3 -B - <<'PY'
import json,os,re,subprocess
from urllib.parse import urlparse
from pathlib import Path
v=json.loads(Path('stock/source-lock.json').read_bytes())
assert v["fork_commit"]=="5e563a01e2fb12bf83dc076ff9c74158976765c2"
assert v["source_tree"]=="f9c9aa620935ce656688f8a6be79591292f3137b"
# Validate remote ownership without printing any clone authentication URL.
remote=subprocess.check_output(["git","remote","get-url","origin"],text=True).strip()
if remote.startswith("git@github.com:"):
    path=remote.removeprefix("git@github.com:")
else:
    u=urlparse(remote)
    assert u.scheme in {"https","ssh"} and u.hostname=="github.com"
    path=u.path.lstrip("/")
assert path.removesuffix(".git").casefold()=="webdesign-ps/visualgram-exteria"
PY
[[ "$(uname -s)/$(uname -m)" == Darwin/arm64 ]]
test -d "$DEVELOPER_DIR/Platforms/iPhoneOS.platform"
test "$(xcodebuild -version)" = $'Xcode 26.6\nBuild version 17F113'
test "$(xcrun --sdk iphoneos --show-sdk-version)" = 26.5
[[ ! -e "$root/visualgram-encrypted" ]]
work="$(mktemp -d "${TMPDIR:-/tmp}/vg-codemagic.XXXXXXXX")"
trap 'set +x; unset vg_app_id vg_app_hash EXTERIA_API_ID EXTERIA_API_HASH; rm -rf -- "$work"' EXIT
log="$work/full-private-build.log"
: > "$log"
if ! bash stock/install_age.sh "$work" stock/age-recipient.txt stock/age-recipient.sha256 >>"$log" 2>&1; then
    echo 'Encryption preflight failed; no plaintext output or application credentials used.' >&2
    exit 2
fi
echo 'Reviewed repository, Xcode 26.6, iOS 26.5 SDK, and encrypted delivery verified.'

# Supply only missing build tools from exact official releases, before any
# application credential is exported to a child process.
ensure_tools() {
    export PATH="$work/tools/bin:$PATH"
    mkdir -p "$work/tools/bin" || return 1
    if ! cargo --version >/dev/null 2>&1 || ! rustc --version >/dev/null 2>&1; then
        curl --proto '=https' --tlsv1.2 -fsSL --max-time 120 \
           https://static.rust-lang.org/rustup/archive/1.29.4/aarch64-apple-darwin/rustup-init -o "$work/tools/rustup-init" || return 1
        printf '%s  %s\n' '217d1f3386b158fa54c14e234bf59b060abfb955d511e2603e94ace0467796f8' "$work/tools/rustup-init" | shasum -a 256 -c || return 1
        chmod 0700 "$work/tools/rustup-init" || return 1
        export CARGO_HOME="$work/tools/cargo" RUSTUP_HOME="$work/tools/rustup"
        "$work/tools/rustup-init" -y --no-modify-path --profile minimal --default-toolchain 1.100.1 || return 1
        export PATH="$CARGO_HOME/bin:$PATH"
    fi
    if ! pkg-config --version >/dev/null 2>&1; then
        if pkgconf --version >/dev/null 2>&1; then
            ln -s "$(command -v pkgconf)" "$work/tools/bin/pkg-config" || return 1
        else
            curl --proto '=https' --tlsv1.2 -fsSL --max-time 120 \
              https://github.com/pkgconf/pkgconf/releases/download/pkgconf-3.0.11/pkgconf-3.0.11.tar.xz -o "$work/tools/pkgconf-3.0.11.tar.xz" || return 1
            printf '%s  %s\n' 'd0cd841bc8e55b9da888106c00dc256d05b7d1d8e5a46f4be4eb4c5125bd2dc4' "$work/tools/pkgconf-3.0.11.tar.xz" | shasum -a 256 -c || return 1
            tar -xf "$work/tools/pkgconf-3.0.11.tar.xz" -C "$work/tools" || return 1
            (cd "$work/tools/pkgconf-3.0.11" && ./configure --prefix="$work/tools" --disable-shared && make -j4 && make install) || return 1
            test -x "$work/tools/bin/pkgconf" || return 1
            if [[ ! -e "$work/tools/bin/pkg-config" ]]; then
                ln -s "$work/tools/bin/pkgconf" "$work/tools/bin/pkg-config" || return 1
            fi
        fi
    fi
    cargo --version && rustc --version && pkg-config --version
}
# Keep all native stdout/stderr private. Report only the completed stage.
result=failure
stage=bootstrap
if bash stock/bootstrap_source.sh "$work/source" >>"$log" 2>&1; then
    stage=tools
    if VISUALGRAM_SOURCE_FIXTURE="$work/source" python3 -B stock/test_stock.py >>"$log" 2>&1 &&
       python3 -B -m unittest discover -s "$work/source/tests/python" -p test_localization.py >>"$log" 2>&1 &&
       plutil -lint "$work/source/resources/localization/uk.lproj/Localizable.strings" >>"$log" 2>&1 &&
       ensure_tools >>"$log" 2>&1; then
        stage=preflight
        if bash stock/build_macos.sh deps "$work/source" "$work/cache" >>"$log" 2>&1; then
            echo 'All public dependencies and 857-unit native syntax preflight passed.'
            stage=smoke
            # Compile AND link the complete app with a synthetic non-login ID.
            # Reuse this same private VM's incremental objects for the real build.
            if bash stock/build_macos.sh smoke "$work/source" "$work/cache" >>"$log" 2>&1; then
                if [[ -s "$work/cache/stock-private-build.log" ]]; then
                    cat "$work/cache/stock-private-build.log" >>"$log"
                fi
                rm -f -- "$work/cache/stock-private-build.log"
                echo 'Complete dummy native arm64 app compiled and linked; app not run.'
                stage=credentials
                # Validate and actually expose the two shell-local values only here.
                if [[ "$vg_app_id" =~ ^[1-9][0-9]{0,9}$ && "$vg_app_hash" =~ ^[a-f0-9]{32}$ &&
                      "$vg_app_hash" != 00000000000000000000000000000000 ]]; then
                    stage=package
                    if EXTERIA_API_ID="$vg_app_id" EXTERIA_API_HASH="$vg_app_hash" \
                        VISUALGRAM_AUDITED_SOURCE_SHA=5e563a01e2fb12bf83dc076ff9c74158976765c2 \
                        bash stock/build_macos.sh package "$work/source" "$work/cache" >>"$log" 2>&1; then
                        result=success
                    fi
                else
                    printf 'Required secure application credentials missing or malformed; no package started.\n' >>"$log"
                fi
            fi
        fi
    fi
fi
unset vg_app_id vg_app_hash EXTERIA_API_ID EXTERIA_API_HASH
if [[ -s "$work/cache/stock-private-build.log" ]]; then
    cat "$work/cache/stock-private-build.log" >>"$log"
fi
# An invalid SDK or corrupt package is not deliverable; encrypt diagnostic instead.
if [[ "$result" == success ]] && ! PYTHONPATH="$root/stock" python3 -B - \
    "$work/cache/VisualGram-Exteria.ipa" >>"$log" 2>&1 <<'PY'
from pathlib import Path
import sys
from codemagic_receipt import require_sdk
require_sdk(Path(sys.argv[1]))
PY
then
    result=failure
    stage=package
fi
if ! python3 -B stock/codemagic_receipt.py "$work/age" "$work" "$root/visualgram-encrypted" "$result" "$stage" >>"$log" 2>&1; then
    # Never upload a partial envelope or raw intermediate.
    rm -rf -- "$root/visualgram-encrypted"
    echo 'Encrypted delivery failed; no unencrypted artifacts exported.' >&2
    exit 2
fi
echo "Encrypted result ready; stage=$stage, result=$result."
[[ "$result" == success ]]
