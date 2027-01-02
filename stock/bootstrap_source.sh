#!/usr/bin/env bash
# Reconstruct the exact audited v5 baseline, then the reviewed V6 through V69 deltas.
set -euo pipefail
umask 077
base="$(cd "$(dirname "$0")" && pwd -P)"
dest="${1:?pass a new, empty destination}"
test ! -e "$dest"
read -r upstream base_tree base_fork base_hash delta_hash tree fork < <(python3 - "$base" <<'PY'
import hashlib,json,re,sys
from pathlib import Path
s=Path(sys.argv[1]); lock=json.loads((s/"source-lock.json").read_bytes())
assert lock["upstream"]=="https://github.com/sqmrak/exteria.git"
assert lock["upstream_commit"]=="1b6dd2565ca322dbe0174851c464d706d092eb86"
assert lock["base_fork_commit"]=="1977587f165be4607e8982fc279437b4d83c2791"
assert lock["base_source_tree"]=="720a37cdef5840e1130dedb75a8fd02cee096377"
assert lock["patch_sha256"]==lock["base_patch_sha256"]=="41decf6e9722ba0f355a5129ab66460df8fce8eeb9891d0ad1cf65b16b6053ed"
assert lock["larpgram_marketing_version"]=="3.9.0" and lock["larpgram_build_version"]=="3.9.9"
for k in ("source_tree","fork_commit"):
    assert re.fullmatch("[a-f0-9]{40}",lock[k])
assert re.fullmatch("[a-f0-9]{64}",lock["run6_patch_sha256"])
assert hashlib.sha256((s/"exteria-visualgram.patch").read_bytes()).hexdigest()==lock["base_patch_sha256"]
assert hashlib.sha256((s/"larpgram-run6.patch").read_bytes()).hexdigest()==lock["run6_patch_sha256"]
assert lock["run6_source_tree"]=="9f72dc1beb1fdb2c05a13497950fe3232fb41efa"
assert lock["run6_fork_commit"]=="79f0319884001a4f247e719055194ac2cf569605"
assert hashlib.sha256((s/"larpgram-run7.patch").read_bytes()).hexdigest()==lock["run7_patch_sha256"]
assert lock["run7_fork_commit"]=="5e563a01e2fb12bf83dc076ff9c74158976765c2"
assert lock["run7_source_tree"]=="f9c9aa620935ce656688f8a6be79591292f3137b"
assert hashlib.sha256((s/"larpgram-run8.patch").read_bytes()).hexdigest()==lock["run8_patch_sha256"]
assert lock["run8_fork_commit"]=="0626b38185bf679022f1bf1b1c91f97cf28bcb00"
assert lock["run8_source_tree"]=="b2d676d6536a6639cf963ad95b5cdbfa898a4a4c"
assert hashlib.sha256((s/"larpgram-run9.patch").read_bytes()).hexdigest()==lock["run9_patch_sha256"]
assert lock["run9_source_tree"]=="30252797f556954239c5a9c0213d220525b48250"
assert lock["run9_fork_commit"]=="0d7303c59649b3629c82fb06e21275d43490748b"
assert hashlib.sha256((s/"larpgram-run10.patch").read_bytes()).hexdigest()==lock["run10_patch_sha256"]
assert lock["run10_source_tree"]=="7f4379562e67164d739827765d031e4664c35626"
assert lock["run10_fork_commit"]=="15e96d59d81721b80a92746f8e5d6ca216b179b0"
assert hashlib.sha256((s/"larpgram-run11.patch").read_bytes()).hexdigest()==lock["run11_patch_sha256"]
assert lock["run11_source_tree"]=="40a866400334c7a1eba04b7b7da36cd4769b43e1"
assert lock["run11_fork_commit"]=="845298cd992946b745d7d20ceef094694015e3f1"
assert hashlib.sha256((s/"larpgram-run12.patch").read_bytes()).hexdigest()==lock["run12_patch_sha256"]
assert lock["run12_source_tree"]=="1bdd5065d291c1614ca1b4e4599015e3674c5eac"
assert lock["run12_fork_commit"]=="d77ba4aa70c681b5e11918292bbc9ddee3083a5d"
assert hashlib.sha256((s/"larpgram-run13.patch").read_bytes()).hexdigest()==lock["run13_patch_sha256"]
assert lock["run13_source_tree"]=="16885ad20838bd6717cbf4c88a3e04a435eb59e0"
assert lock["run13_fork_commit"]=="328b7ab7e4e4802502bad9aefe561d603896e7da"
assert hashlib.sha256((s/"larpgram-run14.patch").read_bytes()).hexdigest()==lock["run14_patch_sha256"]
assert lock["run14_source_tree"]=="b812d0e5a2ac4ee3ad2815290c68f86f84da1a29"
assert lock["run14_fork_commit"]=="dd977f2f12c13fa69f524b4d8c243fdfc453a7d6"
assert hashlib.sha256((s/"larpgram-run15.patch").read_bytes()).hexdigest()==lock["run15_patch_sha256"]
assert lock["run15_source_tree"]=="50470272cf5b55cdc39a7b56095df0fde5d48d39"
assert lock["run15_fork_commit"]=="31ba269660654a1e2fc1d56f46a231bece79e888"
assert hashlib.sha256((s/"larpgram-run16.patch").read_bytes()).hexdigest()==lock["run16_patch_sha256"]
assert lock["run16_source_tree"]=="c0ad81237b2abc0e019f9167a2137cb25845cc36"
assert lock["run16_fork_commit"]=="ec9409c32b0c32a4e709032852cd2765d02d1a0a"
assert hashlib.sha256((s/"larpgram-run17.patch").read_bytes()).hexdigest()==lock["run17_patch_sha256"]
assert lock["run17_source_tree"]=="0175ca609810412867768c4c4756b6bfe9299147"
assert lock["run17_fork_commit"]=="f9f98064d9fe8ef28dbcfe162e82a3bb9c79233d"
assert hashlib.sha256((s/"larpgram-run18.patch").read_bytes()).hexdigest()==lock["run18_patch_sha256"]
assert lock["run18_source_tree"]=="c9b7b144bbf15e822c7765c532c2b84a1214d787"
assert lock["run18_fork_commit"]=="63a484a8bf3fa02f4fb52f02139605bc23f7ca3d"
assert hashlib.sha256((s/"larpgram-run19.patch").read_bytes()).hexdigest()==lock["run19_patch_sha256"]
assert lock["run19_source_tree"]=="8228110b03bdd4584508f4ec404829440c7594c3"
assert lock["run19_fork_commit"]=="3cf6560418644dc317dfa92e6714acf7283ead6a"
assert hashlib.sha256((s/"larpgram-run20.patch").read_bytes()).hexdigest()==lock["run20_patch_sha256"]
assert lock["run20_source_tree"]=="148d9a1579684a084a66734d60689beb5fbfc6a8"
assert lock["run20_fork_commit"]=="fff58950b988220ce866ff5aaa0d55cc39626282"
assert hashlib.sha256((s/"larpgram-run21.patch").read_bytes()).hexdigest()==lock["run21_patch_sha256"]
assert lock["run21_source_tree"]=="7306db358ac4960c7a1ac3f10d5d222f8b2bbdab"
assert lock["run21_fork_commit"]=="8d8bb4072fdb3bf0bf105fbddf1f79d4cb93b73c"
assert hashlib.sha256((s/"larpgram-run22.patch").read_bytes()).hexdigest()==lock["run22_patch_sha256"]
assert lock["run22_source_tree"]=="d8eb6adf6c5078575a6817a117baba5c21b9b779"
assert lock["run22_fork_commit"]=="1750a2dc8e230d04379bf2e24c694bd38fed8bdf"
assert hashlib.sha256((s/"larpgram-run23.patch").read_bytes()).hexdigest()==lock["run23_patch_sha256"]
assert lock["run23_source_tree"]=="9f551dfd86a6420b00d5953febe617bce558ad31"
assert lock["run23_fork_commit"]=="9fce72ccd5e7d37322f4c2009015bc25e3703b00"
assert hashlib.sha256((s/"larpgram-run24.patch").read_bytes()).hexdigest()==lock["run24_patch_sha256"]
assert lock["run24_source_tree"]=="33255185e4989b268f8aaaaf1f13d94bbef55f6a"
assert lock["run24_fork_commit"]=="e3d1a311a2bf527050dac08c0972d93f02424dbc"
assert hashlib.sha256((s/"larpgram-run25.patch").read_bytes()).hexdigest()==lock["run25_patch_sha256"]
assert lock["run25_source_tree"]=="b89fc876c134ed23dfb68616f4a2557311ca6276"
assert lock["run25_fork_commit"]=="373b1931952e09f2dc4cf5b4fbe7e542d6b1624c"
assert hashlib.sha256((s/"larpgram-run26.patch").read_bytes()).hexdigest()==lock["run26_patch_sha256"]
assert lock["run26_source_tree"]=="0f3f08447fbe7f5037f668182f61f3f3d79d40e2"
assert lock["run26_fork_commit"]=="68a4f7a029b1cdd8777aab1b02de7e2fa69dea93"
assert hashlib.sha256((s/"larpgram-run27.patch").read_bytes()).hexdigest()==lock["run27_patch_sha256"]
assert lock["run27_source_tree"]=="928fd2964994d654ce5dff4621c4042c751073a2"
assert lock["run27_fork_commit"]=="9fe1f4462f80c07de3e44ea38b826eaf41cb4750"
assert hashlib.sha256((s/"larpgram-run28.patch").read_bytes()).hexdigest()==lock["run28_patch_sha256"]
assert lock["run28_source_tree"]=="ef9fda0ef965eef493455b376a36e06840fc27b2"
assert lock["run28_fork_commit"]=="10102dcd49b1e828a63cb0a482fdf1cd0079efdf"
assert hashlib.sha256((s/"larpgram-run29.patch").read_bytes()).hexdigest()==lock["run29_patch_sha256"]
assert lock["run29_source_tree"]=="b8ddac1284dc24b02bedc57e3592af148e3f5f79"
assert lock["run29_fork_commit"]=="22bcffcd0f6c923a63375f662f0f7d09848229bb"
assert hashlib.sha256((s/"larpgram-run30.patch").read_bytes()).hexdigest()==lock["run30_patch_sha256"]
assert lock["run30_source_tree"]=="40edb56d5b1f3c70fd52a1c2a7b0aa5a6616e5c2"
assert lock["run30_fork_commit"]=="f9a949fbe130eae26c1a02483a9d5ede846e0aca"
assert hashlib.sha256((s/"larpgram-run31.patch").read_bytes()).hexdigest()==lock["run31_patch_sha256"]
assert lock["run31_source_tree"]=="6b1c93a347d0afcd7a9db3ac667b730e26e57c7d"
assert lock["run31_fork_commit"]=="b17a993ead2e511a1bcdce3d2b51211f0a7d313c"
assert hashlib.sha256((s/"larpgram-run32.patch").read_bytes()).hexdigest()==lock["run32_patch_sha256"]
assert lock["run32_source_tree"]=="c000230e52818fc32b41a20fa07cde743be7d1bd"
assert lock["run32_fork_commit"]=="a1d6ad3de6c9cfeaabb6388eca8400713c0d48ff"
assert hashlib.sha256((s/"larpgram-run33.patch").read_bytes()).hexdigest()==lock["run33_patch_sha256"]
assert lock["run33_source_tree"]=="55f39f11c9c0e97166693589d9f40d89f61ee7d2"
assert lock["run33_fork_commit"]=="a6eb16ac31c7e1218b9b4c70a287c44fae7d3c9f"
assert hashlib.sha256((s/"larpgram-run34.patch").read_bytes()).hexdigest()==lock["run34_patch_sha256"]
assert lock["run34_source_tree"]=="38589d043feeae6554ebac3e61dbe9943634347e"
assert lock["run34_fork_commit"]=="e31a62baa7293946e362276136e93b9b2671cc7a"
assert hashlib.sha256((s/"larpgram-run35.patch").read_bytes()).hexdigest()==lock["run35_patch_sha256"]
assert lock["run35_source_tree"]=="bb1eee8a5b6c6010951aa6256ade3e8e684616ac"
assert lock["run35_fork_commit"]=="b1846764daed879cbaf463d83efa9c4fd12e9a41"
assert hashlib.sha256((s/"larpgram-run36.patch").read_bytes()).hexdigest()==lock["run36_patch_sha256"]
assert lock["run36_source_tree"]=="e9c6bc63c7259ef897d694f3de36b96145310b5c"
assert lock["run36_fork_commit"]=="1f28d0b96e2622eb3ccb16e7c267b07c9d36fd5a"
assert hashlib.sha256((s/"larpgram-run37.patch").read_bytes()).hexdigest()==lock["run37_patch_sha256"]
assert lock["run37_source_tree"]=="2eba12136c7b324ba697b7ac8c5e02ecc02f566e"
assert lock["run37_fork_commit"]=="0939ecad334fcb48f720b9074c7f6ef0e2cb555e"
assert hashlib.sha256((s/"larpgram-run38.patch").read_bytes()).hexdigest()==lock["run38_patch_sha256"]
assert lock["run38_source_tree"]=="4124795c1d862d4df83dc83947df92fbfecaa875"
assert lock["run38_fork_commit"]=="7639732c204502bce58cfa73932b5980851581a3"
assert hashlib.sha256((s/"larpgram-run39.patch").read_bytes()).hexdigest()==lock["run39_patch_sha256"]
assert lock["run39_source_tree"]=="1b3ea72bad1c53237eedd88b9bed70cf5128a365"
assert lock["run39_fork_commit"]=="6a8621fd8beb0981b69da3f08567c5ec68540954"
assert hashlib.sha256((s/"larpgram-run40.patch").read_bytes()).hexdigest()==lock["run40_patch_sha256"]
assert lock["run40_source_tree"]=="1ff74be2009ae1bb42de8ef00fcf8e129fd99b15"
assert lock["run40_fork_commit"]=="6c608d8737c3aa0774e65f9424dc81f4097ef64b"
assert hashlib.sha256((s/"larpgram-run41.patch").read_bytes()).hexdigest()==lock["run41_patch_sha256"]
assert lock["run41_source_tree"]=="7489d13b1e90cb43bae0ac393a20ec2645740d94"
assert lock["run41_fork_commit"]=="17e58585bf685003e875c670d66fc639ec973ec2"
assert hashlib.sha256((s/"larpgram-run42.patch").read_bytes()).hexdigest()==lock["run42_patch_sha256"]
assert lock["run42_source_tree"]=="8082b44580fbb4830bff8e4ac9e97d9acbe17af0"
assert lock["run42_fork_commit"]=="9646dfff5d8446396be3ec89af1b9505d663d418"
assert hashlib.sha256((s/"larpgram-run43.patch").read_bytes()).hexdigest()==lock["run43_patch_sha256"]
assert lock["run43_source_tree"]=="5174b649eec83f61e51ca39def48270eac32b92a"
assert lock["run43_fork_commit"]=="f6d069089d3ca7f5c22c1d7e14d4e01c7b842ca0"
assert hashlib.sha256((s/"larpgram-run44.patch").read_bytes()).hexdigest()==lock["run44_patch_sha256"]
assert lock["run44_source_tree"]=="a53a37d41dfd68004f7949b59d97c746a3052dfc"
assert lock["run44_fork_commit"]=="176272188292c7862cf7655b13fc74c4de360927"
assert hashlib.sha256((s/"larpgram-run45.patch").read_bytes()).hexdigest()==lock["run45_patch_sha256"]
assert lock["run45_source_tree"]=="b390a90ec568d1603ceec24528168918378b3fce"
assert lock["run45_fork_commit"]=="57c711376a0a2a83d37c558e3a1d8cf0fe7bc625"
assert hashlib.sha256((s/"larpgram-run46.patch").read_bytes()).hexdigest()==lock["run46_patch_sha256"]
assert lock["run46_source_tree"]=="446b170dce3e6df1e7904fdd9be1ed10d2a46330"
assert lock["run46_fork_commit"]=="2639849f9ca919dcf0515edfbe846daf6713627b"
assert hashlib.sha256((s/"larpgram-run47.patch").read_bytes()).hexdigest()==lock["run47_patch_sha256"]
assert lock["run47_source_tree"]=="2b467ae04109d9017a444ab1b4231a99034b0038"
assert lock["run47_fork_commit"]=="64c2ab513d0154507aa2eb78bc98d57fb56ca691"
assert hashlib.sha256((s/"larpgram-run48.patch").read_bytes()).hexdigest()==lock["run48_patch_sha256"]
assert lock["run48_source_tree"]=="07bf94721387bcbeff8709ef3ec657be6d31a451"
assert lock["run48_fork_commit"]=="cb37481835373db088ef9f9f32f1568943260f65"
assert hashlib.sha256((s/"larpgram-run49.patch").read_bytes()).hexdigest()==lock["run49_patch_sha256"]
assert lock["run49_source_tree"]=="4c2d88a0a75422024dc5892fde83b64d051341c8"
assert lock["run49_fork_commit"]=="0369f4406ecc93e9a239b28b2c031e18ad1cbcc4"
assert hashlib.sha256((s/"larpgram-run50.patch").read_bytes()).hexdigest()==lock["run50_patch_sha256"]
assert lock["run50_source_tree"]=="d8576a02109c3a1885c809be123a44eb58b96615"
assert lock["run50_fork_commit"]=="8130cb54f19b09bd173d6688a4ffe299dbba34f4"
assert hashlib.sha256((s/"larpgram-run51.patch").read_bytes()).hexdigest()==lock["run51_patch_sha256"]
assert lock["run51_source_tree"]=="486e7127142a83ff8b58e3c9bd90ed41edeb56f1"
assert lock["run51_fork_commit"]=="441001bb94b4fbb9091518e78671fc6be9f16d39"
assert hashlib.sha256((s/"larpgram-run52.patch").read_bytes()).hexdigest()==lock["run52_patch_sha256"]
assert lock["run52_source_tree"]=="a0a0c6549a7973324f577e9d1c20867319fa6e17"
assert lock["run52_fork_commit"]=="8d49a3892656dd9eefaa8e168d2dcdf145023497"
assert hashlib.sha256((s/"larpgram-run53.patch").read_bytes()).hexdigest()==lock["run53_patch_sha256"]
assert lock["run53_source_tree"]=="363cab220ec723ac70b8455743487f06fc32dcf5"
assert lock["run53_fork_commit"]=="aebc76ca69839bc70235749d8b5577b98d1c54f8"
assert hashlib.sha256((s/"larpgram-run54.patch").read_bytes()).hexdigest()==lock["run54_patch_sha256"]
assert lock["run54_source_tree"]=="434a08f9cd421dd7ea7370897eaaba887270e1cf"
assert lock["run54_fork_commit"]=="f20eb72187797dc72d017e40b37a5f4b66db4893"
assert hashlib.sha256((s/"larpgram-run55.patch").read_bytes()).hexdigest()==lock["run55_patch_sha256"]
assert lock["run55_source_tree"]=="4fa684339bae26949134c13b2e9dacc3906d835d"
assert lock["run55_fork_commit"]=="47d4228bad8862d6708a2a2f25cf3c16d7417648"
assert hashlib.sha256((s/"larpgram-run56.patch").read_bytes()).hexdigest()==lock["run56_patch_sha256"]
assert lock["run56_source_tree"]=="d19d5f60145069837271a38b7205f67581e89240"
assert lock["run56_fork_commit"]=="84a523e642352bc3dba4a5977a85cecd8846d832"
assert hashlib.sha256((s/"larpgram-run57.patch").read_bytes()).hexdigest()==lock["run57_patch_sha256"]
assert lock["run57_source_tree"]=="c4acba9e7dbe1694cb35ecd14914cf45522f16a4"
assert lock["run57_fork_commit"]=="0bda4f505aac8575c663b91d8b09cf8d45505f83"
assert hashlib.sha256((s/"larpgram-run58.patch").read_bytes()).hexdigest()==lock["run58_patch_sha256"]
assert lock["run58_source_tree"]=="0055706c690803870dd23b6f2a22bb5ec1599b50"
assert lock["run58_fork_commit"]=="fd858b7609bacc3e819bab3e094f35181749abc1"
assert hashlib.sha256((s/"larpgram-run59.patch").read_bytes()).hexdigest()==lock["run59_patch_sha256"]
assert lock["run59_source_tree"]=="f90832bef3be4f0d21ba76629b2e9cf3a9b910c5"
assert lock["run59_fork_commit"]=="48fc68f41083514f750fde9cf3eb8a1122831cf2"
assert hashlib.sha256((s/"larpgram-run60.patch").read_bytes()).hexdigest()==lock["run60_patch_sha256"]
assert lock["run60_source_tree"]=="97a5fa2abdeead81a767733f24caea5fd959dea9"
assert lock["run60_fork_commit"]=="550554b1038e1467c22290fbd19240324e3bf8ef"
assert hashlib.sha256((s/"larpgram-run61.patch").read_bytes()).hexdigest()==lock["run61_patch_sha256"]
assert lock["run61_source_tree"]=="b6332f01c4dee339a02a940ff473e72397e6cea2"
assert lock["run61_fork_commit"]=="cd10b21479457f9b88a3f52999893aa47d6c8ed9"
assert hashlib.sha256((s/"larpgram-run62.patch").read_bytes()).hexdigest()==lock["run62_patch_sha256"]
assert lock["run62_source_tree"]=="1ee0cc775d65631d17598752fb083e17a3eaf274"
assert lock["run62_fork_commit"]=="63b1720a2a370a719fade502987b8ce1d4e0e13f"
assert hashlib.sha256((s/"larpgram-run63.patch").read_bytes()).hexdigest()==lock["run63_patch_sha256"]
assert lock["run63_source_tree"]=="a6d69c1cd12ffb5914305f65aacee36513aea9d8"
assert lock["run63_fork_commit"]=="eed305f55a0772cbcb0fc3059d20132ee5e3ad82"
assert hashlib.sha256((s/"larpgram-run64.patch").read_bytes()).hexdigest()==lock["run64_patch_sha256"]
assert lock["run64_source_tree"]=="f8541cf57f2a81b2eb8183afc8db1f29dfc0513a"
assert lock["run64_fork_commit"]=="72efc067f7cb0bc0dff21f6f2cb6997c89fea85b"
assert hashlib.sha256((s/"larpgram-run65.patch").read_bytes()).hexdigest()==lock["run65_patch_sha256"]
assert lock["run65_source_tree"]=="f5a7474a91c7e08ac8284f5399afb870260143b6"
assert lock["run65_fork_commit"]=="8c4a95cbffe26e64a3ea18fdfbb29ddef8f46355"
assert hashlib.sha256((s/"larpgram-run66.patch").read_bytes()).hexdigest()==lock["run66_patch_sha256"]
assert lock["run66_source_tree"]=="d9a844f17da305b2a9d3d126f475967961180838"
assert lock["run66_fork_commit"]=="7b8abb400b00df4e5671558ea3178b4e3adb371d"
assert hashlib.sha256((s/"larpgram-run67.patch").read_bytes()).hexdigest()==lock["run67_patch_sha256"]
assert lock["run67_source_tree"]=="c0cd3c2d9a04e37132c4cb50a6b7c9bab16566cd"
assert lock["run67_fork_commit"]=="f3829a60e19a1e9b8f5322822c822023fb86fa67"
assert hashlib.sha256((s/"larpgram-run68.patch").read_bytes()).hexdigest()==lock["run68_patch_sha256"]
assert lock["run68_source_tree"]=="d3d8cadb1ed1055a1d50e6fea8bf5dcc72d75cbc"
assert lock["run68_fork_commit"]=="c988b6613749294d88bb74062d36618ac5632a26"
assert hashlib.sha256((s/"larpgram-run69.patch").read_bytes()).hexdigest()==lock["run69_patch_sha256"]
assert lock["run69_source_tree"]==lock["source_tree"]
assert lock["run69_fork_commit"]==lock["fork_commit"]
print(lock["upstream_commit"],lock["base_source_tree"],lock["base_fork_commit"],lock["base_patch_sha256"],lock["run6_patch_sha256"],lock["source_tree"],lock["fork_commit"])
PY
)
test -n "$base_hash" && test -n "$delta_hash"
git -c core.hooksPath=/dev/null init -q "$dest"
git -C "$dest" remote add origin https://github.com/sqmrak/exteria.git
git -C "$dest" -c core.hooksPath=/dev/null fetch --no-tags --depth 1 origin "$upstream"
git -C "$dest" -c core.hooksPath=/dev/null checkout --detach "$upstream"
# Replay v5 exactly and prove its original reproducible tree+commit before any
# incremental change is allowed. Both checked patch blobs are source only.
git -C "$dest" apply --index --check "$base/exteria-visualgram.patch"
git -C "$dest" apply --index "$base/exteria-visualgram.patch"
test "$(git -C "$dest" write-tree)" = "$base_tree"
export GIT_AUTHOR_NAME='VisualGram Build' GIT_COMMITTER_NAME='VisualGram Build'
export GIT_AUTHOR_EMAIL='build@visualgram.invalid' GIT_COMMITTER_EMAIL='build@visualgram.invalid'
export GIT_AUTHOR_DATE='2026-12-29T00:00:00+00:00' GIT_COMMITTER_DATE='2026-12-29T00:00:00+00:00'
actual_base="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$base_tree" -p "$upstream")"
test "$actual_base" = "$base_fork"
git -C "$dest" update-ref --no-deref HEAD "$actual_base" "$upstream"
test -z "$(git -C "$dest" status --porcelain)"
# Delta is applied only against that verified clean baseline. Binary resource
# changes are checked by Git and the final tree/commit, not trusted by filename.
git -C "$dest" apply --index --check "$base/larpgram-run6.patch"
git -C "$dest" apply --index "$base/larpgram-run6.patch"
v6_tree="$(git -C "$dest" write-tree)"
test "$v6_tree" = 9f72dc1beb1fdb2c05a13497950fe3232fb41efa
v6_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v6_tree" -p "$upstream")"
test "$v6_commit" = 79f0319884001a4f247e719055194ac2cf569605
git -C "$dest" apply --index --check "$base/larpgram-run7.patch"
git -C "$dest" apply --index "$base/larpgram-run7.patch"
v7_tree="$(git -C "$dest" write-tree)"
test "$v7_tree" = f9c9aa620935ce656688f8a6be79591292f3137b
v7_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v7_tree" -p "$upstream")"
test "$v7_commit" = 5e563a01e2fb12bf83dc076ff9c74158976765c2
git -C "$dest" apply --index --check "$base/larpgram-run8.patch"
git -C "$dest" apply --index "$base/larpgram-run8.patch"
v8_tree="$(git -C "$dest" write-tree)"
test "$v8_tree" = b2d676d6536a6639cf963ad95b5cdbfa898a4a4c
v8_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v8_tree" -p "$upstream")"
test "$v8_commit" = 0626b38185bf679022f1bf1b1c91f97cf28bcb00
git -C "$dest" apply --index --check "$base/larpgram-run9.patch"
git -C "$dest" apply --index "$base/larpgram-run9.patch"
v9_tree="$(git -C "$dest" write-tree)"
test "$v9_tree" = 30252797f556954239c5a9c0213d220525b48250
v9_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v9_tree" -p "$upstream")"
test "$v9_commit" = 0d7303c59649b3629c82fb06e21275d43490748b
git -C "$dest" apply --index --check "$base/larpgram-run10.patch"
git -C "$dest" apply --index "$base/larpgram-run10.patch"
v10_tree="$(git -C "$dest" write-tree)"
test "$v10_tree" = 7f4379562e67164d739827765d031e4664c35626
v10_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v10_tree" -p "$upstream")"
test "$v10_commit" = 15e96d59d81721b80a92746f8e5d6ca216b179b0
git -C "$dest" apply --index --check "$base/larpgram-run11.patch"
git -C "$dest" apply --index "$base/larpgram-run11.patch"
v11_tree="$(git -C "$dest" write-tree)"
test "$v11_tree" = 40a866400334c7a1eba04b7b7da36cd4769b43e1
v11_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v11_tree" -p "$upstream")"
test "$v11_commit" = 845298cd992946b745d7d20ceef094694015e3f1
git -C "$dest" apply --index --check "$base/larpgram-run12.patch"
git -C "$dest" apply --index "$base/larpgram-run12.patch"
v12_tree="$(git -C "$dest" write-tree)"
test "$v12_tree" = 1bdd5065d291c1614ca1b4e4599015e3674c5eac
v12_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v12_tree" -p "$upstream")"
test "$v12_commit" = d77ba4aa70c681b5e11918292bbc9ddee3083a5d
git -C "$dest" apply --index --check "$base/larpgram-run13.patch"
git -C "$dest" apply --index "$base/larpgram-run13.patch"
v13_tree="$(git -C "$dest" write-tree)"
test "$v13_tree" = 16885ad20838bd6717cbf4c88a3e04a435eb59e0
v13_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v13_tree" -p "$upstream")"
test "$v13_commit" = 328b7ab7e4e4802502bad9aefe561d603896e7da
git -C "$dest" apply --index --check "$base/larpgram-run14.patch"
git -C "$dest" apply --index "$base/larpgram-run14.patch"
v14_tree="$(git -C "$dest" write-tree)"
test "$v14_tree" = b812d0e5a2ac4ee3ad2815290c68f86f84da1a29
v14_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v14_tree" -p "$upstream")"
test "$v14_commit" = dd977f2f12c13fa69f524b4d8c243fdfc453a7d6
git -C "$dest" apply --index --check "$base/larpgram-run15.patch"
git -C "$dest" apply --index "$base/larpgram-run15.patch"
v15_tree="$(git -C "$dest" write-tree)"
test "$v15_tree" = 50470272cf5b55cdc39a7b56095df0fde5d48d39
v15_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v15_tree" -p "$upstream")"
test "$v15_commit" = 31ba269660654a1e2fc1d56f46a231bece79e888
git -C "$dest" apply --index --check "$base/larpgram-run16.patch"
git -C "$dest" apply --index "$base/larpgram-run16.patch"
v16_tree="$(git -C "$dest" write-tree)"
test "$v16_tree" = c0ad81237b2abc0e019f9167a2137cb25845cc36
v16_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v16_tree" -p "$upstream")"
test "$v16_commit" = ec9409c32b0c32a4e709032852cd2765d02d1a0a
git -C "$dest" apply --index --check "$base/larpgram-run17.patch"
git -C "$dest" apply --index "$base/larpgram-run17.patch"
v17_tree="$(git -C "$dest" write-tree)"
test "$v17_tree" = 0175ca609810412867768c4c4756b6bfe9299147
v17_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v17_tree" -p "$upstream")"
test "$v17_commit" = f9f98064d9fe8ef28dbcfe162e82a3bb9c79233d
git -C "$dest" apply --index --check "$base/larpgram-run18.patch"
git -C "$dest" apply --index "$base/larpgram-run18.patch"
v18_tree="$(git -C "$dest" write-tree)"
test "$v18_tree" = c9b7b144bbf15e822c7765c532c2b84a1214d787
v18_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v18_tree" -p "$upstream")"
test "$v18_commit" = 63a484a8bf3fa02f4fb52f02139605bc23f7ca3d
git -C "$dest" apply --index --check "$base/larpgram-run19.patch"
git -C "$dest" apply --index "$base/larpgram-run19.patch"
v19_tree="$(git -C "$dest" write-tree)"
test "$v19_tree" = 8228110b03bdd4584508f4ec404829440c7594c3
v19_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v19_tree" -p "$upstream")"
test "$v19_commit" = 3cf6560418644dc317dfa92e6714acf7283ead6a
git -C "$dest" apply --index --check "$base/larpgram-run20.patch"
git -C "$dest" apply --index "$base/larpgram-run20.patch"
v20_tree="$(git -C "$dest" write-tree)"
test "$v20_tree" = 148d9a1579684a084a66734d60689beb5fbfc6a8
v20_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v20_tree" -p "$upstream")"
test "$v20_commit" = fff58950b988220ce866ff5aaa0d55cc39626282
git -C "$dest" apply --index --check "$base/larpgram-run21.patch"
git -C "$dest" apply --index "$base/larpgram-run21.patch"
v21_tree="$(git -C "$dest" write-tree)"
test "$v21_tree" = 7306db358ac4960c7a1ac3f10d5d222f8b2bbdab
v21_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v21_tree" -p "$upstream")"
test "$v21_commit" = 8d8bb4072fdb3bf0bf105fbddf1f79d4cb93b73c
git -C "$dest" apply --index --check "$base/larpgram-run22.patch"
git -C "$dest" apply --index "$base/larpgram-run22.patch"
v22_tree="$(git -C "$dest" write-tree)"
test "$v22_tree" = d8eb6adf6c5078575a6817a117baba5c21b9b779
v22_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v22_tree" -p "$upstream")"
test "$v22_commit" = 1750a2dc8e230d04379bf2e24c694bd38fed8bdf
git -C "$dest" apply --index --check "$base/larpgram-run23.patch"
git -C "$dest" apply --index "$base/larpgram-run23.patch"
v23_tree="$(git -C "$dest" write-tree)"
test "$v23_tree" = 9f551dfd86a6420b00d5953febe617bce558ad31
v23_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v23_tree" -p "$upstream")"
test "$v23_commit" = 9fce72ccd5e7d37322f4c2009015bc25e3703b00
git -C "$dest" apply --index --check "$base/larpgram-run24.patch"
git -C "$dest" apply --index "$base/larpgram-run24.patch"
v24_tree="$(git -C "$dest" write-tree)"
test "$v24_tree" = 33255185e4989b268f8aaaaf1f13d94bbef55f6a
v24_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v24_tree" -p "$upstream")"
test "$v24_commit" = e3d1a311a2bf527050dac08c0972d93f02424dbc
git -C "$dest" apply --index --check "$base/larpgram-run25.patch"
git -C "$dest" apply --index "$base/larpgram-run25.patch"
v25_tree="$(git -C "$dest" write-tree)"
test "$v25_tree" = b89fc876c134ed23dfb68616f4a2557311ca6276
v25_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v25_tree" -p "$upstream")"
test "$v25_commit" = 373b1931952e09f2dc4cf5b4fbe7e542d6b1624c
git -C "$dest" apply --index --check "$base/larpgram-run26.patch"
git -C "$dest" apply --index "$base/larpgram-run26.patch"
v26_tree="$(git -C "$dest" write-tree)"
test "$v26_tree" = 0f3f08447fbe7f5037f668182f61f3f3d79d40e2
v26_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v26_tree" -p "$upstream")"
test "$v26_commit" = 68a4f7a029b1cdd8777aab1b02de7e2fa69dea93
git -C "$dest" apply --index --check "$base/larpgram-run27.patch"
git -C "$dest" apply --index "$base/larpgram-run27.patch"
v27_tree="$(git -C "$dest" write-tree)"
test "$v27_tree" = 928fd2964994d654ce5dff4621c4042c751073a2
v27_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v27_tree" -p "$upstream")"
test "$v27_commit" = 9fe1f4462f80c07de3e44ea38b826eaf41cb4750
git -C "$dest" apply --index --check "$base/larpgram-run28.patch"
git -C "$dest" apply --index "$base/larpgram-run28.patch"
v28_tree="$(git -C "$dest" write-tree)"
test "$v28_tree" = ef9fda0ef965eef493455b376a36e06840fc27b2
v28_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v28_tree" -p "$upstream")"
test "$v28_commit" = 10102dcd49b1e828a63cb0a482fdf1cd0079efdf
git -C "$dest" apply --index --check "$base/larpgram-run29.patch"
git -C "$dest" apply --index "$base/larpgram-run29.patch"
v29_tree="$(git -C "$dest" write-tree)"
test "$v29_tree" = b8ddac1284dc24b02bedc57e3592af148e3f5f79
v29_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v29_tree" -p "$upstream")"
test "$v29_commit" = 22bcffcd0f6c923a63375f662f0f7d09848229bb
git -C "$dest" apply --index --check "$base/larpgram-run30.patch"
git -C "$dest" apply --index "$base/larpgram-run30.patch"
v30_tree="$(git -C "$dest" write-tree)"
test "$v30_tree" = 40edb56d5b1f3c70fd52a1c2a7b0aa5a6616e5c2
v30_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v30_tree" -p "$upstream")"
test "$v30_commit" = f9a949fbe130eae26c1a02483a9d5ede846e0aca
git -C "$dest" apply --index --check "$base/larpgram-run31.patch"
git -C "$dest" apply --index "$base/larpgram-run31.patch"
v31_tree="$(git -C "$dest" write-tree)"
test "$v31_tree" = 6b1c93a347d0afcd7a9db3ac667b730e26e57c7d
v31_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v31_tree" -p "$upstream")"
test "$v31_commit" = b17a993ead2e511a1bcdce3d2b51211f0a7d313c
git -C "$dest" apply --index --check "$base/larpgram-run32.patch"
git -C "$dest" apply --index "$base/larpgram-run32.patch"
v32_tree="$(git -C "$dest" write-tree)"
test "$v32_tree" = c000230e52818fc32b41a20fa07cde743be7d1bd
v32_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v32_tree" -p "$upstream")"
test "$v32_commit" = a1d6ad3de6c9cfeaabb6388eca8400713c0d48ff
git -C "$dest" apply --index --check "$base/larpgram-run33.patch"
git -C "$dest" apply --index "$base/larpgram-run33.patch"
v33_tree="$(git -C "$dest" write-tree)"
test "$v33_tree" = 55f39f11c9c0e97166693589d9f40d89f61ee7d2
v33_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v33_tree" -p "$upstream")"
test "$v33_commit" = a6eb16ac31c7e1218b9b4c70a287c44fae7d3c9f
git -C "$dest" apply --index --check "$base/larpgram-run34.patch"
git -C "$dest" apply --index "$base/larpgram-run34.patch"
v34_tree="$(git -C "$dest" write-tree)"
test "$v34_tree" = 38589d043feeae6554ebac3e61dbe9943634347e
v34_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v34_tree" -p "$upstream")"
test "$v34_commit" = e31a62baa7293946e362276136e93b9b2671cc7a
git -C "$dest" apply --index --check "$base/larpgram-run35.patch"
git -C "$dest" apply --index "$base/larpgram-run35.patch"
v35_tree="$(git -C "$dest" write-tree)"
test "$v35_tree" = bb1eee8a5b6c6010951aa6256ade3e8e684616ac
v35_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v35_tree" -p "$upstream")"
test "$v35_commit" = b1846764daed879cbaf463d83efa9c4fd12e9a41
git -C "$dest" apply --index --check "$base/larpgram-run36.patch"
git -C "$dest" apply --index "$base/larpgram-run36.patch"
v36_tree="$(git -C "$dest" write-tree)"
test "$v36_tree" = e9c6bc63c7259ef897d694f3de36b96145310b5c
v36_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v36_tree" -p "$upstream")"
test "$v36_commit" = 1f28d0b96e2622eb3ccb16e7c267b07c9d36fd5a
git -C "$dest" apply --index --check "$base/larpgram-run37.patch"
git -C "$dest" apply --index "$base/larpgram-run37.patch"
v37_tree="$(git -C "$dest" write-tree)"
test "$v37_tree" = 2eba12136c7b324ba697b7ac8c5e02ecc02f566e
v37_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v37_tree" -p "$upstream")"
test "$v37_commit" = 0939ecad334fcb48f720b9074c7f6ef0e2cb555e
git -C "$dest" apply --index --check "$base/larpgram-run38.patch"
git -C "$dest" apply --index "$base/larpgram-run38.patch"
v38_tree="$(git -C "$dest" write-tree)"
test "$v38_tree" = 4124795c1d862d4df83dc83947df92fbfecaa875
v38_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v38_tree" -p "$upstream")"
test "$v38_commit" = 7639732c204502bce58cfa73932b5980851581a3
git -C "$dest" apply --index --check "$base/larpgram-run39.patch"
git -C "$dest" apply --index "$base/larpgram-run39.patch"
v39_tree="$(git -C "$dest" write-tree)"
test "$v39_tree" = 1b3ea72bad1c53237eedd88b9bed70cf5128a365
v39_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v39_tree" -p "$upstream")"
test "$v39_commit" = 6a8621fd8beb0981b69da3f08567c5ec68540954
git -C "$dest" apply --index --check "$base/larpgram-run40.patch"
git -C "$dest" apply --index "$base/larpgram-run40.patch"
v40_tree="$(git -C "$dest" write-tree)"
test "$v40_tree" = 1ff74be2009ae1bb42de8ef00fcf8e129fd99b15
v40_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v40_tree" -p "$upstream")"
test "$v40_commit" = 6c608d8737c3aa0774e65f9424dc81f4097ef64b
git -C "$dest" apply --index --check "$base/larpgram-run41.patch"
git -C "$dest" apply --index "$base/larpgram-run41.patch"
v41_tree="$(git -C "$dest" write-tree)"
test "$v41_tree" = 7489d13b1e90cb43bae0ac393a20ec2645740d94
v41_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v41_tree" -p "$upstream")"
test "$v41_commit" = 17e58585bf685003e875c670d66fc639ec973ec2
git -C "$dest" apply --index --check "$base/larpgram-run42.patch"
git -C "$dest" apply --index "$base/larpgram-run42.patch"
v42_tree="$(git -C "$dest" write-tree)"
test "$v42_tree" = 8082b44580fbb4830bff8e4ac9e97d9acbe17af0
v42_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v42_tree" -p "$upstream")"
test "$v42_commit" = 9646dfff5d8446396be3ec89af1b9505d663d418
git -C "$dest" apply --index --check "$base/larpgram-run43.patch"
git -C "$dest" apply --index "$base/larpgram-run43.patch"
v43_tree="$(git -C "$dest" write-tree)"
test "$v43_tree" = 5174b649eec83f61e51ca39def48270eac32b92a
v43_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v43_tree" -p "$upstream")"
test "$v43_commit" = f6d069089d3ca7f5c22c1d7e14d4e01c7b842ca0
git -C "$dest" apply --index --check "$base/larpgram-run44.patch"
git -C "$dest" apply --index "$base/larpgram-run44.patch"
v44_tree="$(git -C "$dest" write-tree)"
test "$v44_tree" = a53a37d41dfd68004f7949b59d97c746a3052dfc
v44_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v44_tree" -p "$upstream")"
test "$v44_commit" = 176272188292c7862cf7655b13fc74c4de360927
git -C "$dest" apply --index --check "$base/larpgram-run45.patch"
git -C "$dest" apply --index "$base/larpgram-run45.patch"
v45_tree="$(git -C "$dest" write-tree)"
test "$v45_tree" = b390a90ec568d1603ceec24528168918378b3fce
v45_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v45_tree" -p "$upstream")"
test "$v45_commit" = 57c711376a0a2a83d37c558e3a1d8cf0fe7bc625
git -C "$dest" apply --index --check "$base/larpgram-run46.patch"
git -C "$dest" apply --index "$base/larpgram-run46.patch"
v46_tree="$(git -C "$dest" write-tree)"
test "$v46_tree" = 446b170dce3e6df1e7904fdd9be1ed10d2a46330
v46_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v46_tree" -p "$upstream")"
test "$v46_commit" = 2639849f9ca919dcf0515edfbe846daf6713627b
git -C "$dest" apply --index --check "$base/larpgram-run47.patch"
git -C "$dest" apply --index "$base/larpgram-run47.patch"
v47_tree="$(git -C "$dest" write-tree)"
test "$v47_tree" = 2b467ae04109d9017a444ab1b4231a99034b0038
v47_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v47_tree" -p "$upstream")"
test "$v47_commit" = 64c2ab513d0154507aa2eb78bc98d57fb56ca691
git -C "$dest" apply --index --check "$base/larpgram-run48.patch"
git -C "$dest" apply --index "$base/larpgram-run48.patch"
v48_tree="$(git -C "$dest" write-tree)"
test "$v48_tree" = 07bf94721387bcbeff8709ef3ec657be6d31a451
v48_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v48_tree" -p "$upstream")"
test "$v48_commit" = cb37481835373db088ef9f9f32f1568943260f65
git -C "$dest" apply --index --check "$base/larpgram-run49.patch"
git -C "$dest" apply --index "$base/larpgram-run49.patch"
v49_tree="$(git -C "$dest" write-tree)"
test "$v49_tree" = 4c2d88a0a75422024dc5892fde83b64d051341c8
v49_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v49_tree" -p "$upstream")"
test "$v49_commit" = 0369f4406ecc93e9a239b28b2c031e18ad1cbcc4
git -C "$dest" apply --index --check "$base/larpgram-run50.patch"
git -C "$dest" apply --index "$base/larpgram-run50.patch"
v50_tree="$(git -C "$dest" write-tree)"
test "$v50_tree" = d8576a02109c3a1885c809be123a44eb58b96615
v50_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v50_tree" -p "$upstream")"
test "$v50_commit" = 8130cb54f19b09bd173d6688a4ffe299dbba34f4
git -C "$dest" apply --index --check "$base/larpgram-run51.patch"
git -C "$dest" apply --index "$base/larpgram-run51.patch"
v51_tree="$(git -C "$dest" write-tree)"
test "$v51_tree" = 486e7127142a83ff8b58e3c9bd90ed41edeb56f1
v51_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v51_tree" -p "$upstream")"
test "$v51_commit" = 441001bb94b4fbb9091518e78671fc6be9f16d39
git -C "$dest" apply --index --check "$base/larpgram-run52.patch"
git -C "$dest" apply --index "$base/larpgram-run52.patch"
v52_tree="$(git -C "$dest" write-tree)"
test "$v52_tree" = a0a0c6549a7973324f577e9d1c20867319fa6e17
v52_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v52_tree" -p "$upstream")"
test "$v52_commit" = 8d49a3892656dd9eefaa8e168d2dcdf145023497
git -C "$dest" apply --index --check "$base/larpgram-run53.patch"
git -C "$dest" apply --index "$base/larpgram-run53.patch"
v53_tree="$(git -C "$dest" write-tree)"
test "$v53_tree" = 363cab220ec723ac70b8455743487f06fc32dcf5
v53_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v53_tree" -p "$upstream")"
test "$v53_commit" = aebc76ca69839bc70235749d8b5577b98d1c54f8
git -C "$dest" apply --index --check "$base/larpgram-run54.patch"
git -C "$dest" apply --index "$base/larpgram-run54.patch"
v54_tree="$(git -C "$dest" write-tree)"
test "$v54_tree" = 434a08f9cd421dd7ea7370897eaaba887270e1cf
v54_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v54_tree" -p "$upstream")"
test "$v54_commit" = f20eb72187797dc72d017e40b37a5f4b66db4893
git -C "$dest" apply --index --check "$base/larpgram-run55.patch"
git -C "$dest" apply --index "$base/larpgram-run55.patch"
v55_tree="$(git -C "$dest" write-tree)"
test "$v55_tree" = 4fa684339bae26949134c13b2e9dacc3906d835d
v55_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v55_tree" -p "$upstream")"
test "$v55_commit" = 47d4228bad8862d6708a2a2f25cf3c16d7417648
git -C "$dest" apply --index --check "$base/larpgram-run56.patch"
git -C "$dest" apply --index "$base/larpgram-run56.patch"
v56_tree="$(git -C "$dest" write-tree)"
test "$v56_tree" = d19d5f60145069837271a38b7205f67581e89240
v56_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v56_tree" -p "$upstream")"
test "$v56_commit" = 84a523e642352bc3dba4a5977a85cecd8846d832
git -C "$dest" apply --index --check "$base/larpgram-run57.patch"
git -C "$dest" apply --index "$base/larpgram-run57.patch"
v57_tree="$(git -C "$dest" write-tree)"
test "$v57_tree" = c4acba9e7dbe1694cb35ecd14914cf45522f16a4
v57_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v57_tree" -p "$upstream")"
test "$v57_commit" = 0bda4f505aac8575c663b91d8b09cf8d45505f83
git -C "$dest" apply --index --check "$base/larpgram-run58.patch"
git -C "$dest" apply --index "$base/larpgram-run58.patch"
v58_tree="$(git -C "$dest" write-tree)"
test "$v58_tree" = 0055706c690803870dd23b6f2a22bb5ec1599b50
v58_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v58_tree" -p "$upstream")"
test "$v58_commit" = fd858b7609bacc3e819bab3e094f35181749abc1
git -C "$dest" apply --index --check "$base/larpgram-run59.patch"
git -C "$dest" apply --index "$base/larpgram-run59.patch"
v59_tree="$(git -C "$dest" write-tree)"
test "$v59_tree" = f90832bef3be4f0d21ba76629b2e9cf3a9b910c5
v59_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v59_tree" -p "$upstream")"
test "$v59_commit" = 48fc68f41083514f750fde9cf3eb8a1122831cf2
git -C "$dest" apply --index --check "$base/larpgram-run60.patch"
git -C "$dest" apply --index "$base/larpgram-run60.patch"
v60_tree="$(git -C "$dest" write-tree)"
test "$v60_tree" = 97a5fa2abdeead81a767733f24caea5fd959dea9
v60_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v60_tree" -p "$upstream")"
test "$v60_commit" = 550554b1038e1467c22290fbd19240324e3bf8ef
git -C "$dest" apply --index --check "$base/larpgram-run61.patch"
git -C "$dest" apply --index "$base/larpgram-run61.patch"
v61_tree="$(git -C "$dest" write-tree)"
test "$v61_tree" = b6332f01c4dee339a02a940ff473e72397e6cea2
v61_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v61_tree" -p "$upstream")"
test "$v61_commit" = cd10b21479457f9b88a3f52999893aa47d6c8ed9
git -C "$dest" apply --index --check "$base/larpgram-run62.patch"
git -C "$dest" apply --index "$base/larpgram-run62.patch"
v62_tree="$(git -C "$dest" write-tree)"
test "$v62_tree" = 1ee0cc775d65631d17598752fb083e17a3eaf274
v62_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v62_tree" -p "$upstream")"
test "$v62_commit" = 63b1720a2a370a719fade502987b8ce1d4e0e13f
git -C "$dest" apply --index --check "$base/larpgram-run63.patch"
git -C "$dest" apply --index "$base/larpgram-run63.patch"
v63_tree="$(git -C "$dest" write-tree)"
test "$v63_tree" = a6d69c1cd12ffb5914305f65aacee36513aea9d8
v63_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v63_tree" -p "$upstream")"
test "$v63_commit" = eed305f55a0772cbcb0fc3059d20132ee5e3ad82
git -C "$dest" apply --index --check "$base/larpgram-run64.patch"
git -C "$dest" apply --index "$base/larpgram-run64.patch"
v64_tree="$(git -C "$dest" write-tree)"
test "$v64_tree" = f8541cf57f2a81b2eb8183afc8db1f29dfc0513a
v64_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v64_tree" -p "$upstream")"
test "$v64_commit" = 72efc067f7cb0bc0dff21f6f2cb6997c89fea85b
git -C "$dest" apply --index --check "$base/larpgram-run65.patch"
git -C "$dest" apply --index "$base/larpgram-run65.patch"
v65_tree="$(git -C "$dest" write-tree)"
test "$v65_tree" = f5a7474a91c7e08ac8284f5399afb870260143b6
v65_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v65_tree" -p "$upstream")"
test "$v65_commit" = 8c4a95cbffe26e64a3ea18fdfbb29ddef8f46355
git -C "$dest" apply --index --check "$base/larpgram-run66.patch"
git -C "$dest" apply --index "$base/larpgram-run66.patch"
v66_tree="$(git -C "$dest" write-tree)"
test "$v66_tree" = d9a844f17da305b2a9d3d126f475967961180838
v66_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v66_tree" -p "$upstream")"
test "$v66_commit" = 7b8abb400b00df4e5671558ea3178b4e3adb371d
git -C "$dest" apply --index --check "$base/larpgram-run67.patch"
git -C "$dest" apply --index "$base/larpgram-run67.patch"
v67_tree="$(git -C "$dest" write-tree)"
test "$v67_tree" = c0cd3c2d9a04e37132c4cb50a6b7c9bab16566cd
v67_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v67_tree" -p "$upstream")"
test "$v67_commit" = f3829a60e19a1e9b8f5322822c822023fb86fa67
git -C "$dest" apply --index --check "$base/larpgram-run68.patch"
git -C "$dest" apply --index "$base/larpgram-run68.patch"
v68_tree="$(git -C "$dest" write-tree)"
test "$v68_tree" = d3d8cadb1ed1055a1d50e6fea8bf5dcc72d75cbc
v68_commit="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$v68_tree" -p "$upstream")"
test "$v68_commit" = c988b6613749294d88bb74062d36618ac5632a26
git -C "$dest" apply --index --check "$base/larpgram-run69.patch"
git -C "$dest" apply --index "$base/larpgram-run69.patch"
test "$(git -C "$dest" write-tree)" = "$tree"
actual="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$tree" -p "$upstream")"
test "$actual" = "$fork"
git -C "$dest" update-ref --no-deref HEAD "$actual" "$actual_base"
test -z "$(git -C "$dest" status --porcelain)"
echo "Verified baseline $actual_base V6 $v6_commit, V7 $v7_commit, V8 $v8_commit, V9 $v9_commit, V10 $v10_commit, V11 $v11_commit, V12 $v12_commit, V13 $v13_commit, V14 $v14_commit, V15 $v15_commit, V16 $v16_commit, V17 $v17_commit, V18 $v18_commit, V19 $v19_commit, V20 $v20_commit, V21 $v21_commit, V22 $v22_commit, V23 $v23_commit, V24 $v24_commit, V25 $v25_commit, V26 $v26_commit, V27 $v27_commit, V28 $v28_commit, V29 $v29_commit, V30 $v30_commit, V31 $v31_commit, V32 $v32_commit, V33 $v33_commit, V34 $v34_commit, V35 $v35_commit, V36 $v36_commit, V37 $v37_commit, V38 $v38_commit, V39 $v39_commit, V40 $v40_commit, V41 $v41_commit, V42 $v42_commit, V43 $v43_commit, V44 $v44_commit, V45 $v45_commit, V46 $v46_commit, V47 $v47_commit, V48 $v48_commit, V49 $v49_commit, V50 $v50_commit, V51 $v51_commit, V52 $v52_commit, V53 $v53_commit, V54 $v54_commit, V55 $v55_commit, V56 $v56_commit, V57 $v57_commit, V58 $v58_commit, V59 $v59_commit, V60 $v60_commit, V61 $v61_commit, V62 $v62_commit, V63 $v63_commit, V64 $v64_commit, V65 $v65_commit, V66 $v66_commit, V67 $v67_commit, V68 $v68_commit, V69 fork source $actual"
