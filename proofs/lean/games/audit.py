#!/usr/bin/env python3
"""Check all named Games statements against Lean's transitive axiom report."""
from pathlib import Path
import re
import subprocess
import sys

root = Path(__file__).resolve().parent
proofs = set()
for file in sorted((root / "Games").glob("*.lean")) + [root / "Games.lean"]:
    ns = ""
    for line in file.read_text().splitlines():
        if line.startswith("namespace "):
            ns = line.split()[1] + "."
        match = re.match(r"(?:theorem|lemma)\s+(\S+)", line)
        if match:
            proofs.add(ns + match[1])
audit = root / "Audit.lean"
checks = re.findall(r"^#print axioms (\S+)", audit.read_text(), re.M)
if not proofs or len(checks) != len(proofs) or set(checks) != proofs:
    sys.exit(f"Audit coverage mismatch: {set(checks) ^ proofs}")
result = subprocess.run(["lake", "env", "lean", "Audit.lean"], cwd=root,
                        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
print(result.stdout, end="")
result.check_returncode()
allowed = {"propext", "Classical.choice", "Quot.sound"}
reports = re.findall(r"'([^']+)' (?:depends on axioms: \[([^\]]*)\]|does not depend on any axioms)",
                     result.stdout)
if set(name for name, _ in reports) != proofs or len(reports) != len(proofs):
    sys.exit("Missing, duplicate or unrecognized axiom report")
for name, raw in reports:
    deps = {a.strip() for a in raw.split(",") if a.strip()}
    if not deps <= allowed:
        sys.exit(f"{name} has unexpected dependencies: {deps - allowed}")
print(f"PASS: {len(proofs)} theorems, all within the axiom allowlist")
