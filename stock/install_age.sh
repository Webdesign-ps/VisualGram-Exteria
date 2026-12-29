#!/usr/bin/env bash
set -euo pipefail
umask 077
work="${1:?pass the fresh private job folder}"
[[ "$(uname -s)/$(uname -m)" == Darwin/arm64 ]]
mkdir -p "$work"
[[ ! -e "$work/recipient.txt" && ! -e "$work/age" ]]
cp "${2:?pass pinned public recipient}" "$work/recipient.txt"
cp "${3:?pass pinned recipient fingerprint}" "$work/expected-recipient.sha256"
python3 - "$work" <<'PY'
import hashlib, re, sys
from pathlib import Path
rec=(Path(sys.argv[1])/"recipient.txt").read_bytes()
assert re.fullmatch(b"age1[a-z0-9]{30,4090}\n",rec)
expected=(Path(sys.argv[1])/"expected-recipient.sha256").read_text().strip()
assert re.fullmatch("[0-9a-f]{64}", expected)
assert hashlib.sha256(rec[:-1]).hexdigest() == expected
PY
tarball="$work/age.tar.gz"
curl --proto '=https' --tlsv1.2 -fsSL --max-time 90 \
    'https://github.com/FiloSottile/age/releases/download/v1.4.0/age-v1.4.0-darwin-arm64.tar.gz' -o "$tarball"
printf '%s  %s\n' '4df1e454ac5385da12332df159e74c1c834cd59aac80dc084d0dcac3a9ce4876' "$tarball" |
    shasum -a 256 -c
python3 - "$work" <<'PY'
from pathlib import Path
import sys,tarfile
root=Path(sys.argv[1])
with tarfile.open(root/"age.tar.gz", "r:gz") as t:
    member,=(m for m in t.getmembers() if m.isfile() and m.name.split("/")[-1]=="age")
    assert 0<member.size<100*1024*1024
    p=root/"age"
    p.write_bytes(t.extractfile(member).read())
    p.chmod(0o700)
PY
test "$("$work/age" --version)" = v1.4.0
printf 'VisualGram result encryption preflight\n' > "$work/probe.txt"
"$work/age" -R "$work/recipient.txt" -o "$work/probe.age" "$work/probe.txt" >/dev/null 2>&1
test -s "$work/probe.age"
rm -f "$work/probe.txt" "$work/probe.age" "$tarball"
echo 'Native age and private recipient verified.'
