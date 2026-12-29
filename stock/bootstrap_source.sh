#!/usr/bin/env bash
# Clone exact reviewed upstream and apply the reproducible downstream delta.
set -euo pipefail
umask 077
base="$(cd "$(dirname "$0")" && pwd -P)"
dest="${1:?pass a new, empty destination}"
test ! -e "$dest"
read -r upstream tree fork patchhash < <(python3 - "$base" <<'PY'
import hashlib,json,re,sys
from pathlib import Path
s=Path(sys.argv[1])
lock=json.loads((s/"source-lock.json").read_bytes())
assert lock["upstream"]=="https://github.com/sqmrak/exteria.git"
assert lock["upstream_commit"]=="1b6dd2565ca322dbe0174851c464d706d092eb86"
for k in ("source_tree","fork_commit"):
    assert re.fullmatch("[a-f0-9]{40}",lock[k])
assert hashlib.sha256((s/"exteria-visualgram.patch").read_bytes()).hexdigest()==lock["patch_sha256"]
print(lock["upstream_commit"],lock["source_tree"],lock["fork_commit"],lock["patch_sha256"])
PY
)
test -n "$patchhash"
git -c core.hooksPath=/dev/null init -q "$dest"
git -C "$dest" remote add origin https://github.com/sqmrak/exteria.git
git -C "$dest" -c core.hooksPath=/dev/null fetch --no-tags --depth 1 origin "$upstream"
git -C "$dest" -c core.hooksPath=/dev/null checkout --detach "$upstream"
git -C "$dest" apply --index --check "$base/exteria-visualgram.patch"
git -C "$dest" apply --index "$base/exteria-visualgram.patch"
test "$(git -C "$dest" write-tree)" = "$tree"
export GIT_AUTHOR_NAME='VisualGram Build' GIT_COMMITTER_NAME='VisualGram Build'
export GIT_AUTHOR_EMAIL='build@visualgram.invalid' GIT_COMMITTER_EMAIL='build@visualgram.invalid'
export GIT_AUTHOR_DATE='2026-12-29T00:00:00+00:00' GIT_COMMITTER_DATE='2026-12-29T00:00:00+00:00'
actual="$(printf 'visualgram stock arm64 fork\n' | git -C "$dest" -c commit.gpgSign=false commit-tree "$tree" -p "$upstream")"
test "$actual" = "$fork"
git -C "$dest" update-ref --no-deref HEAD "$actual" "$upstream"
test -z "$(git -C "$dest" status --porcelain)"
echo "Verified fork source $actual"
