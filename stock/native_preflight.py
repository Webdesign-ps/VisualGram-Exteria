#!/usr/bin/env python3
"""Scan the complete pinned iPhoneOS compile graph without live credentials."""
from __future__ import annotations
from concurrent.futures import ThreadPoolExecutor
import fnmatch
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import time
import tomllib

from prepare import SOURCE_COMMIT, profile

EXPECTED_UNITS = 857
EXPECTED_CHANGED = 75
DUMMY = {"EXTERIA_API_ID":"1", "EXTERIA_API_HASH":"0"*32}

def expected_units(source: Path, graph: dict) -> dict[str, tuple[str, list[str]]]:
    def matches(rel: str, pat: str) -> bool:
        a,b=rel.split("/"),pat.split("/")
        return len(a)==len(b) and all(fnmatch.fnmatchcase(x,y) for x,y in zip(a,b))
    result = {}
    base = graph["slice"]["arm64"]["flags"]
    for name, target in graph["target"].items():
        for spec in target["src"]:
            paths = {p.relative_to(source).as_posix() for pattern in spec["files"]
                     for p in source.glob(pattern) if p.is_file()}
            for path in sorted(paths):
                if any(matches(path,p) for p in spec.get("exclude",[])):
                    continue
                if not path.endswith((".m", ".c", ".cpp")) or path in result:
                    raise RuntimeError("unexpected or repeated compile unit: " + path)
                flags = [*base,*target.get("cflags",[]),
                         *target.get("per_slice",{}).get("arm64",{}).get("cflags",[]),*spec.get("cflags",[])]
                result[path] = (name, flags)
    if len(result) != EXPECTED_UNITS:
        raise RuntimeError(f"unexpected compile graph size {len(result)}")
    return result

def run(source: Path, meow: Path) -> int:
    start = time.monotonic()
    if any(k in os.environ for k in DUMMY):
        raise RuntimeError("secrets must not be in native preflight environment")
    graph = tomllib.loads(profile((source / "meow.toml").read_text()))
    sdk, tc = os.environ["EXTERIA_SDK_V64"], os.environ["EXTERIA_TC"]
    values = {"TC":tc, "SDK":sdk, "OSSL":os.environ["EXTERIA_OPENSSL_V64"],
              "VIDEO":os.environ["EXTERIA_VIDEO_V64"]}
    def value(s: str) -> str:
        return re.sub(r"\$\{([A-Z_]+)\}", lambda m: values[m.group(1)], s)
    expected=expected_units(source,graph)
    changed = subprocess.check_output(
        ["git", "-C", str(source), "diff", "--name-only", "--diff-filter=ACMR", "-z", SOURCE_COMMIT, "HEAD"],
        text=True,
    ).split("\0")
    app_changes = {x for x in changed if x.startswith(("app/", "core/")) and x.endswith((".m", ".c", ".cpp"))}
    if len(app_changes) != EXPECTED_CHANGED or not app_changes.issubset(expected):
        raise RuntimeError("reviewed stock source changes not exactly covered by native graph")
    if (source / "build/generated/exteria_credentials.h").exists():
        raise RuntimeError("preflight needs a clean source credential header")

    # Meow's actual compile database is the entry point used by native build.
    # Independently prove its exact flags, files and outputs match our pinned graph.
    db=source / "compile_commands.json"
    if db.exists():
        raise RuntimeError("unexpected existing compile database")
    subprocess.run([str(meow),"-C",str(source),"-f","meow-stock.toml","compdb","app"],
                   check=True,env=dict(os.environ,**DUMMY))
    try:
        rows=json.loads(db.read_bytes())
    finally:
        db.unlink()
    if not isinstance(rows,list) or len(rows)!=EXPECTED_UNITS:
        raise RuntimeError("actual native compile plan has unexpected size")
    candidates={}
    with tempfile.TemporaryDirectory(prefix="exteria-compile-only-") as tmp:
        (Path(tmp)/"exteria_credentials.h").write_text(
            '#define EXTERIA_API_ID 1\n#define EXTERIA_API_HASH "00000000000000000000000000000000"\n'
        )
        for row in rows:
            rel=row["file"]
            if row["directory"]!=str(source) or rel not in expected or rel in candidates:
                raise RuntimeError("unexpected native compile database unit")
            name,flags=expected[rel]
            obj=f"build/obj/arm64/{name}/{rel}.o"
            argv=[str(Path(tc)/"clang"),*map(value,flags),"-MMD","-MF",obj+".d","-c",rel,"-o",obj]
            if row["arguments"]!=argv:
                raise RuntimeError("unexpected native compile flags: "+rel)
            candidates[rel]=[argv[0],"-I"+tmp,*argv[1:-7],"-fsyntax-only",rel]
        if set(candidates)!=set(expected):
            raise RuntimeError("missing native compile source")
        def checked(item: tuple[str,list[str]]) -> tuple[str,int,str]:
            rel,cmd=item
            proc=subprocess.run(cmd,cwd=source,text=True,stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
            return rel,proc.returncode,proc.stdout
        jobs=min(8,max(1,int(os.environ.get("EXTERIA_JOBS","4"))))
        with ThreadPoolExecutor(max_workers=jobs) as pool:
            checks=list(pool.map(checked,sorted(candidates.items())))
    for path,rc,log in checks:
        if rc:
            print(f"FAILED NATIVE SYNTAX CHECK: {path}\n{log[:12000]}")
    failed=sum(rc!=0 for _,rc,_ in checks)
    changed_ok=sum(rc==0 and rel in app_changes for rel,rc,_ in checks)
    print(f"Actual iPhoneOS full graph syntax preflight: {len(checks)-failed}/{len(checks)} C/ObjC/C++ units; "
          f"changed {changed_ok}/{EXPECTED_CHANGED}; {time.monotonic()-start:.1f}s, dummy application ID only.")
    return min(1,failed)

if __name__=="__main__":
    sys.exit(run(Path(sys.argv[1]).resolve(strict=True),Path(sys.argv[2]).resolve(strict=True)))
