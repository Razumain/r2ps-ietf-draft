#!/usr/bin/env bash
# Run after the W5.10b and C1 checks, with the fresh stage root.
set -euo pipefail
export LC_ALL=C
diff -qr "$1/traces" replay510/data
diff -qr "$1/u" replay510c1c/data
diff -qr "$1/lookups" replay510c1c/lookups
work="$PWD/.lake/replay510c1c"
export LEAN_PATH="$work/lib:$PWD/.lake/ec12/lib:$PWD/.lake/build/lib/lean"
mkdir -p "$work/lib/replay510" "$work/lib/replay510c1c"
lean -j2 -o "$work/lib/replay510/C1.olean" replay510/C1.lean
for m in Proof Client Frame; do
  lean -j2 -s 64000 -o "$work/lib/replay510c1c/$m.olean" "replay510c1c/$m.lean"
done
lean -j2 replay510c1c/Audit.lean > "$work/shared.log"
test "$(wc -l < "$work/shared.log")" = 10
grep '^#print axioms ' replay510c1c/Audit.lean | cut -d' ' -f3 > "$work/names"
cut -d"'" -f2 "$work/shared.log" | cmp "$work/names" -
lean -j2 --run replay510c1c/Regression.lean
lean -j2 --run replay510c1c/Generate.lean > "$work/targets" || { head "$work/targets"; exit 1; }
cd "$work"
tr / _ < targets > modules
xargs -P 3 -n1 bash -c 'lean -j1 -s 128000 "$PWD/$1.lean" > "$1.log" 2>&1 || { head -n10 "$1.log"; exit 1; }' _ < modules
test "$(sort -u modules | wc -l)" -eq 36
test "$(wc -l < modules)" -eq 36
cp shared.log axioms.log
while read -r m; do
  test "$(wc -l < "$m.log")" -eq 2
  for d in exactInput evidence; do
    test "$(grep -Ec "^'U_$m\\.$d' (depends on axioms: |does not depend on any axioms$)" "$m.log")" -eq 1
  done
  cat "$m.log" >> axioms.log
done <modules
awk -F 'depends on axioms: ' '
  / does not depend on any axioms$/ {next}
  NF!=2 || ($2!="[propext]" && $2!="[propext, Quot.sound]" && $2!="[propext, Classical.choice, Quot.sound]") {print; bad=1}
  END {if (bad || NR!=82) exit 1; print NR " audited declarations"}' axioms.log
cd ../..
sha256sum "$work/axioms.log"
python3 replay510c1c/table.py "$work/cases.psv"
cmp "$work/cases.psv" ../../report/symbolic/2026-12-13-w510c-1c.psv
sha256sum "$work/cases.psv"
