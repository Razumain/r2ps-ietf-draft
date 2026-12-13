#!/usr/bin/env bash
# From proofs/lean/statements after replay12/run.sh. Supply the fresh
# w510e export. Keep the 1.2 reader and the original WB data frozen.
set -euo pipefail
export LC_ALL=C
test -f .lake/ec12/lib/replay12/Evidence.olean
w="$PWD/.lake/replay510e"
mkdir -p "$w/data"
test "$(find "$1" -maxdepth 1 -type f | wc -l)" = 30
cp "$1"/*.jsonl "$1"/*.use "$w/data/"
diff -qr "$1" "$w/data"
export LEAN_PATH="$PWD/.lake/ec12/lib:$PWD/.lake/build/lib/lean"
lean -j2 --run replay510e/Generate.lean > "$w/modules" || { head "$w/modules"; exit 1; }
(
  cd "$w"
  test "$(sort -u modules | wc -l)" = 15
  test "$(wc -l < modules)" = 15
  xargs -P 4 -n1 bash -c 'lean -j1 -s 128000 "$PWD/$1.lean" > "$1.log" 2>&1 || { head -12 "$1.log"; exit 1; }' _ < modules
  : > axioms.log
  while read -r m; do
    names=(exactInput exactUse evidence localAnte)
    [[ $m == G3later2_* ]] || names+=(changed)
    test "$(wc -l < "$m.log")" = "${#names[@]}"
    for d in "${names[@]}"; do
      test "$(grep -Ec "^'WE_$m\\.$d' (depends on axioms: |does not depend on any axioms$)" "$m.log")" = 1
    done
    cat "$m.log" >> axioms.log
  done <modules
  awk -F 'depends on axioms: ' '
    / does not depend on any axioms$/ {next}
    NF!=2 || ($2!="[propext]" && $2!="[propext, Classical.choice, Quot.sound]") {print; bad=1}
    END {if (bad || NR!=69) exit 1; print NR " audited declarations"}' axioms.log
)
python3 replay510e/compare.py "$w/data" > "$w/cases.psv"
cmp "$w/cases.psv" ../../report/symbolic/2026-12-13-w510e.psv
sha256sum "$w"/{cases.psv,axioms.log}
echo "W5.10e exact replay and classifications matched"
