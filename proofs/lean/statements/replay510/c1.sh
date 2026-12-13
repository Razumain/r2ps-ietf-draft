#!/usr/bin/env bash
# Run after replay510/run.sh with the same fresh ACL2 export.
set -euo pipefail
export LC_ALL=C
diff -qr "$1" replay510/data
export LEAN_PATH="$PWD/.lake/c1/lib:$PWD/.lake/replay510/lib:$PWD/.lake/ec12/lib:$PWD/.lake/build/lib/lean"
work="$PWD/.lake/c1"
mkdir -p "$work/lib/replay510"
lean -j2 -o "$work/lib/replay510/Evidence.olean" replay510/Evidence.lean
lean -j2 -o "$work/lib/replay510/C1.olean" replay510/C1.lean
lean -j2 -o "$work/lib/replay510/Isolation.olean" replay510/Isolation.lean > "$work/isolation.audit"
grep -Fx "'Paired.lookup' depends on axioms: [propext, Quot.sound]" "$work/isolation.audit"
grep -Fx "'Paired.separation' depends on axioms: [propext, Quot.sound]" "$work/isolation.audit"
test "$(wc -l < "$work/isolation.audit")" -eq 2
lean -j2 --run replay510/GenerateC1.lean > "$work/targets" || { head -n16 "$work/targets"; exit 1; }
cd "$work"
tr / _ < targets > modules
xargs -P 3 -n1 bash -c 'lean -j1 -s 128000 "$PWD/$1.lean" > "$1.log" 2>&1 || { head -n10 "$1.log"; exit 1; }' _ < modules
test "$(sort -u modules | wc -l)" -eq 27
test "$(wc -l < modules)" -eq 27
: > axioms.log
while read -r m; do
  test "$(wc -l < "$m.log")" -eq 2
  for d in exactInput evidence; do
    test "$(grep -Ec "^'C1_$m\\.$d' (depends on axioms: |does not depend on any axioms$)" "$m.log")" -eq 1
  done
  cat "$m.log" >> axioms.log
done <modules
awk -F 'depends on axioms: ' '
  / does not depend on any axioms$/ {next}
  NF!=2 || ($2!="[propext]" && $2!="[propext, Classical.choice, Quot.sound]") {print; bad=1}
  END {if (bad || NR!=54) exit 1; print NR " audited declarations"}' axioms.log
cd ../..
sha256sum "$work/axioms.log"
python3 replay510/c1.py "$work/cases.psv"
cmp "$work/cases.psv" ../../report/symbolic/2026-12-13-w510c-1.psv
sha256sum "$work/cases.psv"
