"""Run after lake build in the pinned spike. Check both the V1 prefix and W1.9."""
from hashlib import sha256
from pathlib import Path
import re
import subprocess

ROOT = Path(__file__).resolve().parent
BASE = "efd31ea6c1fbfa0fa2999d664cdf6487358162cc6615b92689c55832042b6865"


def declarations():
    # W19 files use one named theorem per top-level declaration.
    for path in sorted((ROOT / "Spike").glob("W19*.lean")):
        scope = []
        for line in path.read_text().splitlines():
            if line.startswith("namespace "):
                scope.append(line.split()[1])
            elif line.startswith("end "):
                if scope.pop() != line.split()[1]:
                    raise SystemExit(f"unmatched namespace in {path}")
            elif line.startswith(("theorem ", "lemma ")):
                yield ".".join(scope + [line.split()[1]])
        if scope:
            raise SystemExit(f"unclosed namespace in {path}")


def check():
    targets = re.findall(r"^#print axioms (\S+)$", (ROOT / "Audit.lean").read_text(), re.M)
    if targets[98:] != list(declarations()) or len(set(targets)) != len(targets):
        raise SystemExit("check Audit.lean for a missing, repeated or out-of-order theorem")
    log = subprocess.check_output(["lake", "env", "lean", "Audit.lean"], cwd=ROOT)
    lines = log.splitlines(keepends=True)
    if len(lines) != len(targets) or sha256(b"".join(lines[:98])).hexdigest() != BASE:
        raise SystemExit("audit count or V1 prefix changed")
    allowed = {"propext", "Classical.choice", "Quot.sound"}
    for name, line in zip(targets, lines):
        pattern = rf"'{re.escape(name)}' (?:does not depend on any axioms|depends on axioms: \[(.+)\])"
        match = re.fullmatch(pattern, line.decode().rstrip("\n"))
        if not match or (match[1] and not set(match[1].split(", ")) <= allowed):
            raise SystemExit(f"unexpected audit output for {name}: {line!r}")
    if log != (ROOT / "W19-axioms.expected").read_bytes():
        raise SystemExit("audit differs from W19-axioms.expected")
    print(f"98 V1 entries + {len(lines)-98} W1.9 theorems, SHA-256 {sha256(log).hexdigest()}")


if __name__ == "__main__":
    check()
