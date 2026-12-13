#!/usr/bin/env bash
# From proofs/lean/statements after replay12/run.sh. Supply the fresh
# w510c2/export.sh output directory, containing data/ and variants/.
set -euo pipefail
export LC_ALL=C LEAN_NUM_THREADS=3
src=replay510c2
test -f .lake/ec12/lib/replay12/Reader.olean
diff -qr "$1/data" "$src/data"
diff -qr "$1/variants" "$src/variants"
work="$PWD/.lake/replay510c2"
mkdir -p "$work/lib/$src"
export LEAN_PATH="$work/lib:$PWD/.lake/ec12/lib:$PWD/.lake/build/lib/lean"
python3 "$src/generate.py" > "$work/G5Cases.lean"
cmp "$src/G5Cases.lean" "$work/G5Cases.lean"
python3 "$src/audit.py" > "$work/Audit.lean"
cmp "$src/Audit.lean" "$work/Audit.lean"
for m in G5 G5Cases G7 G7Replay G7Focus G7Cases; do
  lean -j2 -s 128000 -o "$work/lib/$src/$m.olean" "$src/$m.lean" >"$work/$m.log" 2>&1 || {
    tail -40 "$work/$m.log"; exit 1; }
done
lean -j2 -s 128000 "$src/Audit.lean" >"$work/axioms.log"
python3 "$src/audit.py" "$work/axioms.log"
lean -j2 --run "$src/Variants.lean" >"$work/variants.psv"
python3 "$src/classify.py" "$work" >"$work/cases.psv"
cmp "$work/cases.psv" ../../report/symbolic/2026-12-13-w510c-2.psv
(cd "$work"; sha256sum axioms.log variants.psv cases.psv)
echo "C2 typed replay and table matched"
