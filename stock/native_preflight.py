#!/usr/bin/env python3
"""Check every changed compile unit with native iPhoneOS headers before secret access."""
from __future__ import annotations
from concurrent.futures import ThreadPoolExecutor
import fnmatch
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import time
import tomllib

from prepare import SOURCE_COMMIT, profile

def run(source: Path) -> int:
    start = time.monotonic()
    if any(k in os.environ for k in ("EXTERIA_API_ID", "EXTERIA_API_HASH")):
        raise RuntimeError("secrets must not be in the native preflight environment")
    graph = tomllib.loads(profile((source / "meow.toml").read_text()))
    sdk = os.environ["EXTERIA_SDK_V64"]
    tc = os.environ["EXTERIA_TC"]
    values = {"TC":tc, "SDK":sdk, "OSSL":os.environ["EXTERIA_OPENSSL_V64"],
              "VIDEO":os.environ["EXTERIA_VIDEO_V64"]}
    def value(s: str) -> str:
        return re.sub(r"\$\{([A-Z_]+)\}", lambda m: values[m.group(1)], s)
    def matches(rel: str, pat: str) -> bool:
        a,b=rel.split("/"),pat.split("/")
        return len(a)==len(b) and all(fnmatch.fnmatchcase(x,y) for x,y in zip(a,b))
    changed = subprocess.check_output(
        ["git", "-C", str(source), "diff", "--name-only", "--diff-filter=ACMR", "-z", SOURCE_COMMIT, "HEAD"],
        text=True,
    ).split("\0")
    app_changes = [x for x in changed if x.startswith(("app/", "core/")) and x.endswith((".m", ".c", ".cpp"))]
    if len(app_changes) < 20:
        raise RuntimeError("reviewed stock source must be bootstrapped as a verified commit first")
    candidates={}
    for path in app_changes:
        for name, target in graph["target"].items():
            for spec in target["src"]:
                if any(matches(path, p) for p in spec["files"]) and not any(
                    matches(path, p) for p in spec.get("exclude", [])
                ):
                    if path in candidates:
                        raise RuntimeError("ambiguous compiled source " + path)
                    candidates[path]=[*target.get("cflags", []), *spec.get("cflags", [])]
        if path not in candidates:
            raise RuntimeError("changed compile unit missing from stock graph: " + path)
    base_flags = graph["slice"]["arm64"]["flags"]
    with tempfile.TemporaryDirectory(prefix="exteria-compile-only-") as tmp:
        tmp_path=Path(tmp)
        (tmp_path/"exteria_credentials.h").write_text(
            '#define EXTERIA_API_ID 1\n#define EXTERIA_API_HASH "00000000000000000000000000000000"\n'
        )
        def checked(item: tuple[str,list[str]]) -> tuple[str, int, str]:
            rel, flags = item
            cmd = [str(Path(tc)/("clang++" if rel.endswith(".cpp") else "clang")),
                   *map(value,base_flags), "-I"+tmp, *map(value,flags), "-fsyntax-only", rel]
            proc = subprocess.run(cmd, cwd=source, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
            return rel,proc.returncode,proc.stdout
        jobs = min(6, max(1, int(os.environ.get("EXTERIA_JOBS", "4"))))
        with ThreadPoolExecutor(max_workers=jobs) as pool:
            checks=list(pool.map(checked, sorted(candidates.items())))
    for path, rc, log in checks:
        if rc:
            print(f"FAILED NATIVE SYNTAX CHECK: {path}\n{log[:12000]}")
    failed=sum(rc!=0 for _,rc,_ in checks)
    print(f"Actual iPhoneOS syntax preflight: {len(checks)-failed}/{len(checks)} C/ObjC units; "
          f"{time.monotonic()-start:.1f}s, dummy application ID only.")
    return min(1,failed)

if __name__ == "__main__":
    sys.exit(run(Path(sys.argv[1]).resolve(strict=True)))
