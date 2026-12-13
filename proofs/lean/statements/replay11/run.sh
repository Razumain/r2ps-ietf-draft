#!/usr/bin/env bash
# From proofs/lean/statements. A passing run means the classified outcomes
# were verified. Read results.psv before interpreting any case as closed.
set -euo pipefail
export LC_ALL=C
test -f Statements.lean
test -f replay11/Generate.lean
lean --version
echo '0cf7742cb280b74369a92412ae6b4eee3772ed2aa06381ee7033f43fc6915dff  replay11/TRACE-SCHEMA-1.1.json
3bd529dc5487b6365d3c88f4f8748c2f864c6ced985e2554bd5bd6267a4bea7a  replay11/data/index.psv
d11f3ca8447aad895fa9ff416dcee4cf96b95e2a5d783f196055b1a097df7e09  replay11/data/SHA256SUMS
92f352c40470d0c3128e2c95e34d01bc9d2c0a801f48a4d7888f915f88db7c44  ../../report/w1.8/witness-index.psv' | sha256sum --strict -c -
(cd replay11/data && sha256sum --strict --quiet -c SHA256SUMS &&
  test "$(wc -l < SHA256SUMS)" -eq 103 &&
  test "$(find traces -type f | wc -l)" -eq 103)
echo '103 digests verified'
lake build
export LEAN_PATH="$PWD/.lake/build/lib/lean"
mkdir -p "$LEAN_PATH/replay" "$LEAN_PATH/replay11" .lake/ec
for m in Types Reader Project Link Branches; do
  lean -o "$LEAN_PATH/replay/$m.olean" "replay/$m.lean"
done
lean --run replay/ReaderTests.lean
for m in Coverage Evidence; do
  lean -o "$LEAN_PATH/replay11/$m.olean" "replay11/$m.lean"
done
lean --run replay11/Tests.lean
lean --run replay11/Generate.lean >.lake/ec/results.psv
cd .lake/ec
awk -F'|' 'NR>1 {gsub("/", "_", $1); print $1 ".lean"}' results.psv > modules
test "$(sort -u modules | wc -l)" -eq 103
xargs -P 5 -n1 bash -c 'lean -j1 -s 128000 "$PWD/$1" >"$1.log" 2>&1 || { cat "$1.log"; exit 1; }' _ < modules
: > axioms.log
while read -r module; do
  decls=(exactInput typed missing projection evidence links manifest)
  case "$module" in
    G8b_*) decls+=(paired) ;;
    G9envelope_*) decls+=(request) ;;
    G3cek_*|G3term_*) decls+=(eligible) ;;
  esac
  test "$(wc -l < "$module.log")" -eq "${#decls[@]}"
  for decl in "${decls[@]}"; do
    name="$(basename "$module" .lean).$decl"
    test "$(grep -Fc "'$name' depends on axioms: " "$module.log")" -eq 1
  done
  cat "$module.log" >>axioms.log
done <modules
awk -F 'depends on axioms: ' '
  NF!=2 || ($2!="[propext]" && $2!="[propext, Classical.choice, Quot.sound]") {print; bad=1}
  END {if (bad || NR!=752) exit 1; print NR " audited declarations"}' axioms.log
awk -F'|' 'NR>1 {rows+=$2; typed[$3]++; status[$11]++; refs[$4]++; matches+=($8=="match")}
  END {print NR-1 " files, " rows " events, " matches " finite projection matches"
       print typed["closed"] " closed histories, " typed["parametric"] " parametric"
       print refs["pass"] " unconditional reference passes, " (refs["needs Pending.sent"]+0) " conditional, " (refs["fail"]+0) " failed"
       print status["unconditional"] " unconditional branch checks, " status["conditional"] " conditional, " status["incomplete"] " incomplete"
       if (rows!=1590 || matches!=103 || typed["closed"]!=2 || refs["pass"]!=103 || status["unconditional"]!=7 || status["conditional"]!=84 || status["incomplete"]!=12) exit 1}' results.psv
sha256sum results.psv axioms.log
