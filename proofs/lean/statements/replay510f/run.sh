#!/usr/bin/env bash
# From proofs/lean/statements after replay12 and replay510d on the same exports.
set -euo pipefail
export LC_ALL=C LEAN_NUM_THREADS=2
[[ $# == 1 ]] || { echo "usage: $0 FRESH_W510B_EXPORT" >&2; exit 2; }
data=$(cd "$1" && pwd -P)
diff -qr replay510/data "$data"
test -s .lake/ec12/lib/replay12/Evidence.olean
cmp .lake/replay510d/comparison.psv replay510d/comparison.psv
cmp .lake/replay510d/cases.psv ../../report/symbolic/2026-12-13-w510d.psv
lake build Statements.W510f
w="$PWD/.lake/replay510f"
mkdir -p "$w"
export LEAN_PATH="$PWD/.lake/ec12/lib:$PWD/.lake/build/lib/lean"
lean -j2 -s 128000 replay510f/Transport.lean > "$w/axioms.log" 2>&1 || { cat "$w/axioms.log"; exit 1; }
python3 replay510f/classify.py "$data" "$w"
cmp "$w/transport.psv" ../../report/symbolic/2026-12-13-w510f.psv
(cd "$w" && sha256sum cases.psv transport.psv axioms.log)
