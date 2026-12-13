#!/usr/bin/env bash
# Run from proofs/lean/statements after lake build.
set -euo pipefail
export LC_ALL=C
w=$PWD/.lake/replay510c3b
if [[ $# == 2 && $1 != --historical ]]; then
  fixed=$1
  mode=current
elif [[ $# == 5 && $1 == --historical ]]; then
  fixed=$4
  mode=historical
  w=$w-history
else
  echo "usage: $0 [--historical BASE_EXPORT BASE_WB] FIXED_EXPORT FIXED_WB" >&2
  exit 2
fi
mkdir -p "$w/data"
python3 replay510c3b/compare.py "$@" > "$w/cases.psv"
for i in {1..14}; do
  cp "$fixed/pair$i.txt" "$w/data/"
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
echo '7c26f35915b1f0f4b09779cc4aa5083c9666a981d98d50b3e8deac57550edc73  axioms.log' | sha256sum --check
sha256sum cases.psv axioms.log
echo "C3b $mode replay matched all 28 classifications"
