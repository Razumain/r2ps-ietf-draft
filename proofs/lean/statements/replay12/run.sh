#!/usr/bin/env bash
# Run from proofs/lean/statements. Case results classify the evidence
# actually checked, including the remaining external premises.
set -euo pipefail
export LC_ALL=C
export LEAN_NUM_THREADS=3
test -f Statements.lean
test -f replay12/Generate.lean
lean --version
echo 'b532097473d8d4ae3a95957f44d4e385be1f2bd6b1e4bde2e58b16f41710236e  replay12/TRACE-SCHEMA-1.2.json
8e728a3a301482914099645e9627e581922d7077ec578525e3f580bdd62b1bb8  replay12/data/index.psv
740d46967e042b8032db86d31e16bd27bacdc56e89780ab6a6de2d6d1a47580d  replay12/data/SHA256SUMS
0b535fa95fb8f232ca6a099f671713cfd8643bf8126e3256ac9ccbbc88f67429  ../../report/w1.8/witness-index.psv' | sha256sum --strict -c -
(cd replay12/data && sha256sum --strict --quiet -c SHA256SUMS &&
  test "$(wc -l < SHA256SUMS)" -eq 103 &&
  test "$(find traces -type f | wc -l)" -eq 103)
echo '103 digests verified'

lake build
work="$PWD/.lake/ec12/lib"
export LEAN_PATH="$work:$PWD/.lake/build/lib/lean"
mkdir -p "$work"/{replay,replay11,replay12}
for m in Types Reader Project Link Branches; do
  lean -o "$work/replay/$m.olean" "replay/$m.lean"
done
for m in Coverage Evidence; do
  lean -o "$work/replay11/$m.olean" "replay11/$m.lean"
done
for m in Reader Evidence; do
  lean -o "$work/replay12/$m.olean" "replay12/$m.lean"
done
lean --run replay12/Tests.lean
lean --run replay12/Generate.lean >.lake/ec12/results.psv
cd .lake/ec12
awk -F'|' 'NR>1 {gsub("/", "_", $1); print $1 ".lean"}' results.psv > modules
test "$(sort -u modules | wc -l)" -eq 103
xargs -P 4 -n1 bash -c 'lean -j1 -s 128000 "$PWD/$1" >"$1.log" 2>&1 || { cat "$1.log"; exit 1; }' _ < modules
: > axioms.log
while read -r module; do
  decls=(exactInput typed missing projection evidence links manifest observer)
  case "$module" in
    G8b_*) decls+=(paired) ;;
    G9envelope_*) decls+=(request) ;;
    G3cek_*|G3term_*) decls+=(eligible) ;;
  esac
  test "$(wc -l < "$module.log")" -eq "${#decls[@]}"
  for decl in "${decls[@]}"; do
    name="$(basename "$module" .lean).$decl"
    test "$(grep -Ec "^'$name' (depends on axioms: |does not depend on any axioms$)" "$module.log")" -eq 1
  done
  cat "$module.log" >>axioms.log
done <modules
awk -F 'depends on axioms: ' '
  / does not depend on any axioms$/ {next}
  NF!=2 || ($2!="[propext]" && $2!="[propext, Classical.choice, Quot.sound]") {print; bad=1}
  END {if (bad || NR!=855) exit 1; print NR " audited declarations"}' axioms.log
awk -F'|' 'NR>1 {rows+=$2; typed[$3]++; status[$11]++; refs[$4]++; matches+=($8=="match")}
  END {print NR-1 " files, " rows " events, " matches " finite projection matches"
       print typed["closed"] " closed histories, " typed["parametric"] " parametric"
       print refs["pass"] " unconditional reference passes, " (refs["needs Pending.sent"]+0) " conditional, " (refs["fail"]+0) " failed"
       print status["unconditional"] " unconditional branch checks, " status["conditional"] " conditional, " status["incomplete"] " incomplete"
       if (rows!=1613 || matches!=103 || typed["closed"]!=2 || refs["pass"]!=103 || status["unconditional"]!=9 || status["conditional"]!=89 || status["incomplete"]!=5) exit 1}' results.psv
sha256sum results.psv axioms.log
