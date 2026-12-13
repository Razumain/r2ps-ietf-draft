#!/usr/bin/env bash
# From proofs/lean/statements. Use after the fixed replay12/run.sh.
# Require the ACL2 stage's newly exported trace directory as argument.
set -euo pipefail
export LC_ALL=C
test -f .lake/ec12/lib/replay12/Reader.olean
test -f replay510/inputs.psv
diff -qr "$1" replay510/data
export LEAN_PATH="$PWD/.lake/replay510/lib:$PWD/.lake/ec12/lib:$PWD/.lake/build/lib/lean"
work="$PWD/.lake/replay510"
mkdir -p "$work/lib/replay510"
lean -j2 -o "$work/lib/replay510/Evidence.olean" replay510/Evidence.lean
lean -j2 --run replay510/Generate.lean > "$work/targets" || { head -n16 "$work/targets"; exit 1; }
cd "$work"
tr / _ < targets > modules
xargs -P 3 -n1 bash -c 'lean -j1 -s 128000 "$PWD/$1.lean" > "$1.log" 2>&1 || { head -n10 "$1.log"; exit 1; }' _ < modules
test "$(sort -u modules | wc -l)" -eq 11
test "$(wc -l < modules)" -eq 11
: > axioms.log
while read -r m; do
  test "$(wc -l < "$m.log")" -eq 2
  for d in exactInput evidence; do
    test "$(grep -Ec "^'WB_$m\\.$d' (depends on axioms: |does not depend on any axioms$)" "$m.log")" -eq 1
  done
  cat "$m.log" >> axioms.log
done <modules
awk -F 'depends on axioms: ' '
  / does not depend on any axioms$/ {next}
  NF!=2 || ($2!="[propext]" && $2!="[propext, Classical.choice, Quot.sound]") {print; bad=1}
  END {if (bad || NR!=22) exit 1; print NR " audited declarations"}' axioms.log
cd ../..
lean -j3 --run replay510/Check.lean "$1" >"$work/comparison.psv"
cmp "$work/comparison.psv" replay510/comparison.psv
python3 replay510/classify.py "$1" "$work/comparison.psv" "$work/cases.psv"
cmp "$work/cases.psv" ../../report/symbolic/2026-12-13-w510b.psv
sha256sum "$work"/{comparison,cases}.psv "$work/axioms.log"
echo "W5.10b replay and per-key report matched"
