#!/usr/bin/env python3
"""Attest and encrypt a single runner result without publishing build material."""
from __future__ import annotations
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tarfile

def digest(path: Path) -> str:
    with path.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()

def main() -> None:
    age = Path(sys.argv[1]).resolve(strict=True)
    work = Path(sys.argv[2]).resolve(strict=True)
    mode = sys.argv[3]
    result = sys.argv[4]
    if mode not in {"smoke", "package"} or result not in {"success", "failure"}:
        raise ValueError("invalid build result")
    source = os.environ["GITHUB_SHA"]
    run = os.environ["GITHUB_RUN_ID"]
    attempt = os.environ["GITHUB_RUN_ATTEMPT"]
    if not re.fullmatch(r"[0-9a-f]{40}", source) or not run.isdigit() or attempt != "1":
        raise ValueError("invalid launch identity")
    recipient_file = work / "recipient.txt"
    expected = (work / "expected-recipient.sha256").read_text().strip()
    recipient = recipient_file.read_bytes().rstrip(b"\n")
    if not re.fullmatch(b"age1[a-z0-9]{30,4090}", recipient) or hashlib.sha256(recipient).hexdigest() != expected:
        raise ValueError("recipient preflight mismatch")

    dest = work / "encrypted"
    dest.mkdir(mode=0o700, exist_ok=False)
    tar_path = work / "delivery.tar"
    log_path = work / "full-private-build.log"
    ipa = work / "cache/VisualGram-Exteria.ipa"
    private = {"source_commit": source, "run_id": run, "attempt": attempt, "mode": mode, "result": result}
    if result == "success" and mode == "package":
        if not (0 < ipa.stat().st_size <= 128 * 1024 * 1024):
            raise ValueError("invalid IPA size")
        private["ipa_sha256"] = digest(ipa)
    private_path = work / "BUILD-RECEIPT.json"
    private_path.write_text(json.dumps(private, sort_keys=True) + "\n")

    with tarfile.open(tar_path, "x") as t:
        t.add(private_path, arcname="BUILD-RECEIPT.json", recursive=False)
        if result == "success" and mode == "package":
            t.add(ipa, arcname="VisualGram-Exteria.ipa", recursive=False)
        else:
            # Only encrypted; still bound the volume and preserve the beginning + end.
            log_size = log_path.stat().st_size
            kept_path = work / "NATIVE-DIAGNOSTIC.log"
            if log_size > 32 * 1024 * 1024:
                with log_path.open("rb") as f:
                    head = f.read(4 * 1024 * 1024)
                    f.seek(-28 * 1024 * 1024, os.SEEK_END)
                    kept_path.write_bytes(head + b"\n[Log middle omitted for size]\n" + f.read())
            else:
                kept_path.write_bytes(log_path.read_bytes())
            t.add(kept_path, arcname="NATIVE-DIAGNOSTIC.log", recursive=False)
    cipher = dest / "result.tar.age"
    try:
        subprocess.run([str(age), "-R", str(recipient_file), "-o", str(cipher), str(tar_path)],
                       check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        if not cipher.is_file() or not 0 < cipher.stat().st_size < 390 * 1024 * 1024:
            raise ValueError("encrypted payload missing or too large")
        public = {"commit": source, "run_id": run, "run_attempt": attempt,
                  "recipient_sha256": expected, "ciphertext_sha256": digest(cipher)}
        (dest / "CIPHERTEXT-RECEIPT.json").write_text(json.dumps(public, sort_keys=True) + "\n")
    finally:
        tar_path.unlink(missing_ok=True)
    print("Encrypted runner result verified.")

if __name__ == "__main__":
    main()
