#!/usr/bin/env bash
# From proofs/lean/statements after lake build. Arguments are the base
# pair export, base WB directory, corrected pair export and corrected WB.
set -euo pipefail
export LC_ALL=C
w=$PWD/.lake/replay510c3b
mkdir -p "$w/data"
python3 replay510c3b/compare.py "$@" > "$w/cases.psv"
cmp "$w/cases.psv" ../../report/symbolic/2026-12-13-w510c-3b.psv
for i in {1..14}; do
  cmp "$1/pair$i.txt" "$3/pair$i.txt"
  cp "$1/pair$i.txt" "$w/data/"
done
python3 replay510c3b/generate.py "$w"
export LEAN_PATH=$PWD/.lake/build/lib/lean
cd "$w"
printf '%s\n' pair{1..14} > modules
xargs -P 2 -n1 bash -c 'lean -j1 -s 128000 "$PWD/$1.lean" > "$1.log" 2>&1 || { head -10 "$1.log"; exit 1; }' _ < modules
: > axioms.log
while read -r m; do
  test "$(wc -l < "$m.log")" = 5
  for d in exactInput observer cuts outcomes legal; do
    test "$(grep -Ec "^'CB_$m\\.$d' (depends on axioms: |does not depend on any axioms$)" "$m.log")" = 1
  done
  cat "$m.log" >> axioms.log
done <modules
awk -F 'depends on axioms: ' '
  / does not depend on any axioms$/ {next}
  NF!=2 || ($2!="[propext]" && $2!="[propext, Classical.choice, Quot.sound]") {print; bad=1}
  END {if (bad || NR!=70) exit 1; print NR " audited declarations"}' axioms.log
sha256sum cases.psv axioms.log
echo "C3b exact replay matched both projections and all 28 classifications"
