#!/usr/bin/env bash
# From proofs/lean/statements. Use after the fixed replay12/run.sh.
# Require the ACL2 stage's newly exported trace directory as argument.
set -euo pipefail
export LC_ALL=C
test -f .lake/ec12/lib/replay12/Reader.olean
test -f replay510/inputs.psv
export LEAN_PATH="$PWD/.lake/ec12/lib:$PWD/.lake/build/lib/lean"
work="$PWD/.lake/replay510"
mkdir -p "$work"
diff -qr "$1" replay510/data
lean -j3 --run replay510/Check.lean "$1" >"$work/comparison.psv"
cmp "$work/comparison.psv" replay510/comparison.psv
python3 replay510/classify.py "$1" "$work/comparison.psv" "$work/cases.psv"
cmp "$work/cases.psv" ../../report/symbolic/2026-12-13-w510b.psv
sha256sum "$work"/{comparison,cases}.psv
echo "W5.10b replay and per-key report matched"
