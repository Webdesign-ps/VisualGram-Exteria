#!/usr/bin/env python3
"""Generate an independent modern arm64 graph from the reviewed Exteria graph."""
from __future__ import annotations

import argparse
import hashlib
import re
import tomllib
from pathlib import Path

SOURCE_COMMIT = "1b6dd2565ca322dbe0174851c464d706d092eb86"
IOS_TARGET = "15.0"
STOCK_BUNDLE_ID = "com.webdesignps.visualgram.exteria"
RETAINED = {
    "vars",
    "slice.arm64",
    "slice.arm64.vars",
    "step.credentials",
    "target.webp",
    "target.webp.src",
    "target.opus",
    "target.opus.src",
    "target.zbar",
    "target.zbar.src",
    "target.rlottie",
    "target.rlottie.src",
    "target.tgvoip",
    "target.tgvoip.src",
    "target.core",
    "target.core.src",
    "target.app",
    "target.app.src",
    "launch.main",
    "step.stage",
}

def replace_exact(s: str, a: str, b: str, n: int = 1) -> str:
    if s.count(a) != n:
        raise ValueError(f"unexpected upstream anchor count for {a!r}")
    return s.replace(a, b)

def profile(source: str) -> str:
    markers = list(re.finditer(r"(?m)^\[+(?P<table>[.\w-]+)\]+\s*$", source))
    counts: dict[str, int] = {}
    records: list[str] = []
    for i, m in enumerate(markers):
        name = m.group("table")
        if name not in RETAINED:
            continue
        counts[name] = counts.get(name, 0) + 1
        body = source[m.start():markers[i + 1].start() if i + 1 < len(markers) else len(source)]
        # The immutable upstream manifest retains its full attribution and comments.
        body = "\n".join(line for line in body.splitlines() if not line.lstrip().startswith("#")) + "\n"
        if name == "vars":
            body = '[vars]\nTC = "${EXTERIA_TC}"\nSDK_V64 = "${EXTERIA_SDK_V64}"'
        if name == "slice.arm64":
            body = replace_exact(body, "arm64-apple-ios7.0", f"arm64-apple-ios{IOS_TARGET}")
        if name == "slice.arm64.vars":
            body = replace_exact(body, 'PY = "${EXTERIA_PYTHON_V64}"', '')
        if name.startswith("target."):
            body = body.replace('slices = ["armv7", "arm64"]', 'slices = ["arm64"]')
        if name == "target.app":
            body = replace_exact(body, ', "-isystem", "${PY}/include/python3.11"', '')
            body = replace_exact(body, '"${PY}/lib/libpython3.11.a", "${PY}/lib/libexteria_pyext.a",\n           ', '')
        if name == "target.app.src" and counts[name] == 2:
            body = replace_exact(body, '"core/pyhost/*.c"', '"core/pyhost/exteria_surface.c"')
        records.append(body.strip())
    if set(counts) != RETAINED or counts["target.app.src"] != 2 or any(
        v != 1 for k, v in counts.items() if k != "target.app.src"
    ):
        raise ValueError("pinned graph shape changed")
    rendered = '# Derived from the Exteria meow.toml. Stock iOS arm64 only.\ndefault = ["app", "stage"]\n\n' + "\n\n".join(records) + "\n"
    graph = tomllib.loads(rendered)
    assert set(graph) == {"default", "vars", "slice", "step", "target", "launch"}
    assert set(graph["slice"]) == {"arm64"}
    assert all(t["slices"] == ["arm64"] for t in graph["target"].values())
    assert set(graph["step"]) == {"credentials", "stage"}
    assert len(graph["target"]["app"]["src"]) == 2
    assert graph["target"]["app"]["src"][1]["files"] == ["core/pyhost/exteria_surface.c"]
    assert not re.search(r"armv7|EXTERIA_PYTHON|libpython|entitlements|\[ipa\.|\[deb\.", rendered, re.I)
    return rendered

def codec_script(source: str) -> str:
    source = replace_exact(source, ': "${EXTERIA_SDK_V7:?set EXTERIA_SDK_V7 to the armv7 sdk}"\n', '')
    source = replace_exact(
        source,
        'for slice in armv7 arm64; do\n'
        '    if [[ "$slice" == armv7 ]]; then sdk="$EXTERIA_SDK_V7"; minimum=5.0; arch=arm; cpu=armv7;\n'
        '    else sdk="$EXTERIA_SDK_V64"; minimum=7.0; arch=aarch64; cpu=generic; fi',
        f'for slice in arm64; do\n    sdk="$EXTERIA_SDK_V64"; minimum={IOS_TARGET}; arch=aarch64; cpu=generic',
    )
    source = replace_exact(source,
        '    # the ios 6 assert.h lacks the C11 spelling, while clang supports the intrinsic\n'
        '    if [[ "$slice" == armv7 ]]; then target_flags="$target_flags -Dstatic_assert=_Static_assert"; fi\n',
        '')
    # The adjustment changes target selection, not the codec configuration.
    assert "EXTERIA_SDK_V7" not in source and "armv7" not in source
    return source

def main() -> None:
    p = argparse.ArgumentParser()
    p.add_argument("source", type=Path)
    p.add_argument("--check", action="store_true", help="validate without writing")
    a = p.parse_args()
    src = a.source.resolve(strict=True)
    graph = profile((src / "meow.toml").read_text())
    codecs = codec_script((src / "scripts/build_sticker_codecs.sh").read_text())
    data = {"meow-stock.toml": graph, "scripts/build_stock_codecs.sh": codecs}
    if not a.check:
        for name, content in data.items():
            output = src / name
            if output.exists() and output.read_text() != content:
                raise RuntimeError(f"refusing to replace {name}")
            output.write_text(content)
    for name, content in data.items():
        print(f"{name}: {hashlib.sha256(content.encode()).hexdigest()}")
    print("Stock graph verified: C/ObjC arm64 only; no Python link or legacy packaging.")

if __name__ == "__main__":
    main()
