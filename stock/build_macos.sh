#!/usr/bin/env bash
# Independent stock iPhone candidate. No writes to the canonical upstream checkout.
set -euo pipefail
umask 077

mode="${1:?usage: build_macos.sh preflight|deps|smoke|package SOURCE BUILD_CACHE}"
source_dir="${2:?pass the separate fork checkout}"
cache="${3:?pass a private build cache directory}"
[[ "$(uname -s)" == Darwin ]] || { echo 'Native stock build requires macOS and the official Xcode iphoneos SDK.' >&2; exit 2; }
case "$mode" in preflight|deps|smoke|package) ;; *) echo "unsupported build stage" >&2; exit 2;; esac
# Native dependencies never inherit application secrets, even on a cold private package run.
if [[ "$mode" == package ]]; then
    app_id="${EXTERIA_API_ID:-}"
    app_hash="${EXTERIA_API_HASH:-}"
fi
unset EXTERIA_API_ID EXTERIA_API_HASH
here="$(cd "$(dirname "$0")" && pwd -P)"
source_dir="$(cd "$source_dir" && pwd -P)"
mkdir -p "$cache"
cache="$(cd "$cache" && pwd -P)"
case "$source_dir" in */upstream) echo 'Guard: use a disposable fork checkout, not canonical upstream.' >&2; exit 2;; esac
case "$cache" in "$source_dir"|"$source_dir/"*) echo 'Use a cache outside the source tree.' >&2; exit 2;; esac

for cmd in xcodebuild xcrun python3 perl make git curl shasum; do command -v "$cmd" >/dev/null; done
python3 -c 'import tomllib'
export LC_ALL=C
unset SDKROOT MACOSX_DEPLOYMENT_TARGET IPHONEOS_DEPLOYMENT_TARGET
export EXTERIA_SDK_V64="$(xcrun --sdk iphoneos --show-sdk-path)"
[[ -d "$EXTERIA_SDK_V64/System/Library/Frameworks/UIKit.framework" ]] || exit 2
cc="$(xcrun --sdk iphoneos --find clang)"
tc="$cache/toolchain"
mkdir -p "$tc"
for cmd in clang clang++ ar ranlib lipo nm otool; do
    tool="$(xcrun --sdk iphoneos --find "$cmd")"
    ln -sfn "$tool" "$tc/$cmd"
done
ln -sfn "$tc/ar" "$tc/llvm-ar"
ln -sfn "$tc/ranlib" "$tc/llvm-ranlib"
export EXTERIA_TC="$tc"
export MEOW_TC="$tc"
export MEOW_SDK_ARM64="$EXTERIA_SDK_V64"
export EXTERIA_JOBS="${EXTERIA_JOBS:-$(/usr/sbin/sysctl -n hw.ncpu)}"
[[ "$EXTERIA_JOBS" =~ ^[1-9][0-9]*$ ]] || exit 2

sdk_fingerprint="$(
   { xcodebuild -version; xcrun --sdk iphoneos --show-sdk-version; "$cc" --version; } | shasum -a 256 | cut -d' ' -f1
)"
archflags=(-target arm64-apple-ios15.0 -isysroot "$EXTERIA_SDK_V64")
stage_start="$(date +%s)"
python3 "$here/prepare.py" "$source_dir" --check
printf '#import <UIKit/UIKit.h>\nint main(void) { return 0; }\n' |
    "$cc" "${archflags[@]}" -x objective-c - -framework UIKit -o "$cache/native-device-probe"
xcrun lipo "$cache/native-device-probe" -verify_arch arm64
xcrun vtool -show-build "$cache/native-device-probe" | grep -E 'platform +IOS$'
printf 'Native Apple arm64 linker preflight: %ds\n' "$(( $(date +%s) - stage_start ))"
[[ "$mode" != preflight ]] || exit 0

# These prefixes contain no Telegram credentials or app objects.
# Preserve the Xcode fingerprint and exact public dependency inputs in cache keys.
dep="$cache/public-deps/$sdk_fingerprint"
mkdir -p "$dep/src"
git_source() {
    local remote="$1" tag="$2" digest="$3" dir="$4"
    if [[ ! -d "$dir/.git" ]]; then
        git -c core.hooksPath=/dev/null init -q "$dir"
        git -C "$dir" remote add origin "$remote"
        git -C "$dir" -c core.hooksPath=/dev/null fetch --no-tags --depth 1 origin "$digest"
        git -C "$dir" -c core.hooksPath=/dev/null checkout --detach "$digest"
    fi
    [[ "$(git -C "$dir" remote get-url origin)" == "$remote" ]]
    [[ "$(git -C "$dir" rev-parse HEAD)" == "$digest" ]]
    [[ -z "$(git -C "$dir" status --porcelain --untracked-files=all)" ]]
}

pygraph_sha="$(shasum -a 256 "$here/prepare.py" | cut -d' ' -f1)"
dep="$dep/$pygraph_sha"
mkdir -p "$dep/src"
export EXTERIA_OPENSSL_V64="$dep/openssl"
export EXTERIA_VIDEO_V64="$dep/video/arm64"
if [[ ! -f "$dep/openssl.checked" ]]; then
    ossl=3.5.9
    tarball="$dep/src/openssl-$ossl.tar.gz"
    if [[ ! -f "$tarball" ]]; then
        curl --proto '=https' --tlsv1.2 -fsSL --max-time 120 -o "$tarball.part" \
            "https://github.com/openssl/openssl/releases/download/openssl-$ossl/openssl-$ossl.tar.gz"
        mv "$tarball.part" "$tarball"
    fi
    printf '%s  %s\n' '603f5602e2eef00d77fbd429d34dcd5822bb301757a1bc9cdb24c670f1eb859a' "$tarball" |
        shasum -a 256 -c
    if [[ ! -d "$dep/src/openssl-$ossl" ]]; then tar -xzf "$tarball" -C "$dep/src"; fi
    cross="$dep/sdk"
    mkdir -p "$cross/SDKs" "$dep/openssl-build"
    ln -sfn "$EXTERIA_SDK_V64" "$cross/SDKs/$(basename "$EXTERIA_SDK_V64")"
    ( cd "$dep/openssl-build"
      CC=clang CROSS_COMPILE="$tc/" CROSS_TOP="$cross" CROSS_SDK="$(basename "$EXTERIA_SDK_V64")" \
          "$dep/src/openssl-$ossl/Configure" ios64-cross no-shared no-tests no-apps \
          --prefix="$EXTERIA_OPENSSL_V64" --libdir=lib -mios-version-min=15.0
      make -j"$EXTERIA_JOBS" build_libs CROSS_TOP="$cross" CROSS_SDK="$(basename "$EXTERIA_SDK_V64")"
      make install_dev CROSS_TOP="$cross" CROSS_SDK="$(basename "$EXTERIA_SDK_V64")" )
    xcrun lipo "$EXTERIA_OPENSSL_V64/lib/libssl.a" -verify_arch arm64
    xcrun lipo "$EXTERIA_OPENSSL_V64/lib/libcrypto.a" -verify_arch arm64
    date -u +%s > "$dep/openssl.checked"
fi
xcrun lipo "$EXTERIA_OPENSSL_V64/lib/libssl.a" -verify_arch arm64
    xcrun lipo "$EXTERIA_OPENSSL_V64/lib/libcrypto.a" -verify_arch arm64

export EXTERIA_FFMPEG_SOURCE="$dep/src/ffmpeg"
export EXTERIA_LIBVPX_SOURCE="$dep/src/libvpx"
if [[ ! -f "$dep/video.checked" ]]; then
    command -v pkg-config >/dev/null
    git_source https://github.com/FFmpeg/FFmpeg.git n7.1.1 db69d06eeeab4f46da15030a80d539efb4503ca8 "$EXTERIA_FFMPEG_SOURCE"
    git_source https://github.com/webmproject/libvpx.git v1.15.0 9f9b7e9ba2eb9d01640a9e69a3d655866265cf7f "$EXTERIA_LIBVPX_SOURCE"
    python3 "$here/prepare.py" "$source_dir"
    EXTERIA_VIDEO_BUILD="$dep/video" bash "$source_dir/scripts/build_stock_codecs.sh"
    for lib in avformat avcodec swresample avutil vpx; do
        xcrun lipo "$EXTERIA_VIDEO_V64/lib/lib${lib}.a" -verify_arch arm64
    done
    date -u +%s > "$dep/video.checked"
fi
for lib in avformat avcodec swresample avutil vpx; do
    xcrun lipo "$EXTERIA_VIDEO_V64/lib/lib${lib}.a" -verify_arch arm64
done

if [[ ! -x "$dep/bin/meow" ]]; then
    command -v cargo >/dev/null
    git_source https://github.com/sqmrak/meow.git main b45e821a9e807abef6941fddb94f40f351390caa "$dep/src/meow"
    CARGO_HOME="$dep/cargo-home" cargo build --manifest-path "$dep/src/meow/Cargo.toml" --target-dir "$dep/meow-build" --release --locked
    mkdir -p "$dep/bin"
    install -m 0755 "$dep/meow-build/release/meow" "$dep/bin/meow"
fi
"$dep/bin/meow" --version
printf 'Public dependencies ready: %ds\n' "$(( $(date +%s) - stage_start ))"
if [[ "$mode" == deps ]]; then
    python3 "$here/prepare.py" "$source_dir"
    python3 "$here/native_preflight.py" "$source_dir" "$dep/bin/meow"
    printf '%s\n' "$(git -C "$source_dir" rev-parse HEAD)/$sdk_fingerprint" > "$cache/native-syntax.checked"
    exit 0
fi

# Only run on the no-Python fork, never on the original clone.
grep -Fq 'VisualGramPluginsDisabled' "$source_dir/app/platform/exteria_plugins.m" ||
    { echo 'Missing the reviewed stock plugin bridge cut.' >&2; exit 2; }
python3 "$here/prepare.py" "$source_dir"
export MEOW_CACHE="$cache/private-meow-objects/$sdk_fingerprint"
source_sha="$(git -C "$source_dir" rev-parse HEAD)"
[[ "$(cat "$cache/native-syntax.checked")" == "$source_sha/$sdk_fingerprint" ]]
[[ -z "$(git -C "$source_dir" status --porcelain --untracked-files=no)" ]]
cred_header="$source_dir/build/generated/exteria_credentials.h"
cred_obj1="$source_dir/build/obj/arm64/app/app/net/exteria_session.m.o"
cred_obj2="$source_dir/build/obj/arm64/app/app/net/exteria_media_link.m.o"
binary="$source_dir/build/arm64/Exteria"
if [[ "$mode" == smoke ]]; then
    # A compile-only input. Deliberately unsuitable for a real Telegram login.
    [[ ! -e "$cred_header" && ! -e "$binary" && ! -e "$cache/native-smoke.checked" ]]
    export EXTERIA_API_ID=1
    export EXTERIA_API_HASH=00000000000000000000000000000000
else
    [[ "$app_id" =~ ^[1-9][0-9]{0,9}$ ]] || { echo 'Missing private API ID' >&2; exit 2; }
    [[ "$app_hash" =~ ^[a-f0-9]{32}$ ]] || { echo 'Missing private API hash' >&2; exit 2; }
    [[ "$app_hash" != 00000000000000000000000000000000 ]] || exit 2
    audited="${VISUALGRAM_AUDITED_SOURCE_SHA:-}"
    [[ "$audited" =~ ^[a-f0-9]{40}$ && "$(git -C "$source_dir" rev-parse HEAD)" == "$audited" ]]
    [[ "$(cat "$cache/native-smoke.checked")" == "$source_sha/$sdk_fingerprint" ]]
    [[ -f "$cred_header" && -f "$cred_obj1" && -f "$cred_obj2" && -f "$binary" ]]
    # Force regeneration of the only two source units which include the API header
    # and the link product; all public dependency objects remain incremental.
    rm -- "$cred_header" "$cred_obj1" "$cred_obj2" "$binary"
    rm -f -- "$cred_obj1.d" "$cred_obj2.d"
    export EXTERIA_API_ID="$app_id" EXTERIA_API_HASH="$app_hash"
    unset app_id app_hash
fi
app_start="$(date +%s)"
# Never run/import the app; compile and link only, without touching launch assets.
# Any generated objects, credentials and build logs remain in the private VM.
"$dep/bin/meow" -C "$source_dir" -f meow-stock.toml build app -j "$EXTERIA_JOBS" \
    >"$cache/stock-private-build.log" 2>&1 ||
    { echo 'Stock compile failed; inspect private build log.' >&2; exit 1; }
# Check exact generated header and both rebuilt object strings, then linked binary.
# The guarded process reads env values without printing them or returning them.
python3 - "$cred_header" "$cred_obj1" "$cred_obj2" "$binary" <<'PYCODE'
import os,sys
from pathlib import Path
app_id,app_hash=os.environ["EXTERIA_API_ID"],os.environ["EXTERIA_API_HASH"]
header=f'#define EXTERIA_API_ID {app_id}\n#define EXTERIA_API_HASH "{app_hash}"\n'.encode('ascii')
if Path(sys.argv[1]).read_bytes()!=header: raise SystemExit('generated credential header mismatch')
marker=app_hash.encode('ascii')+b'\0'
for path in sys.argv[2:]:
    data=Path(path).read_bytes()
    if marker not in data or (app_hash!='0'*32 and b'0'*32+b'\0' in data):
        raise SystemExit('credential-bearing object or binary mismatch')
print('Expected credential header, objects and link product verified (values not logged).')
PYCODE
unset EXTERIA_API_ID EXTERIA_API_HASH
xcrun lipo "$binary" -verify_arch arm64
xcrun vtool -show-build "$binary" | grep -E 'platform +IOS$'
[[ -z "$(git -C "$source_dir" status --porcelain --untracked-files=no)" ]]
printf 'Native stock application compiled and linked: %ds\n' "$(( $(date +%s) - app_start ))"
if [[ "$mode" == smoke ]]; then
    printf '%s\n' "$source_sha/$sdk_fingerprint" > "$cache/native-smoke.checked"
    exit 0
fi

# All 35 black launch PNGs are already pinned in the upstream source. Validate
# actual dimensions against the checked-in graph and stage those exact bytes.
# This avoids regenerating tracked assets, and staging gets no application inputs.
python3 - "$source_dir" <<'PYCODE'
from pathlib import Path
import struct,sys,tomllib
src=Path(sys.argv[1]); graph=tomllib.loads((src/'meow-stock.toml').read_text()); images=graph['launch']['main']['images']
expected={im['name']:(im['width']*im['scale'],im['height']*im['scale']) for im in images}
root=src/'resources/launch'
assert len(expected)==35 and {p.name for p in root.glob('*.png')}==set(expected)
for name,dims in expected.items():
    with (root/name).open('rb') as f: header=f.read(24)
    assert header[:16]==b'\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR' and struct.unpack('>II',header[16:24])==dims, 'launch asset mismatch: '+name
print('All 35 reviewed launch PNG dimensions verified.')
PYCODE
bash "$source_dir/scripts/stage_bundle.sh" "$source_dir/build/stage/Exteria.app"
[[ -z "$(git -C "$source_dir" status --porcelain --untracked-files=no)" ]]
# Packaging is not authorization to upload or use live credentials for testing.
EXTERIA_OPENSSL_LICENSE="$dep/src/openssl-3.5.9/LICENSE.txt" python3 "$here/ipa.py" pack "$source_dir" "$cache/VisualGram-Exteria.ipa"
python3 "$here/ipa.py" verify "$cache/VisualGram-Exteria.ipa"
