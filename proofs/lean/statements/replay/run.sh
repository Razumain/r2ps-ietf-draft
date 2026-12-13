#!/usr/bin/env bash
# From proofs/lean/statements. A passing run means the classified outcomes
# were verified. Read results.psv before interpreting any case as closed.
set -euo pipefail
export LC_ALL=C
test -f Statements.lean
test -f replay/Generate.lean
lean --version
echo '47c33c3d7e7f2a05714c6c7e808d696b942f9cca6d34552b462d8181040bc673  replay/TRACE-SCHEMA.json
6cb9f41d56040fd409b9f1691d900267ea0a303fb98c51de84d2e02ab9aa565e  replay/data/index.psv
19a041020f4dbaa316a881561051fa26a8b9ff67f73eb6b73ad3d1b034d74f93  replay/data/SHA256SUMS
92f352c40470d0c3128e2c95e34d01bc9d2c0a801f48a4d7888f915f88db7c44  ../../report/w1.8/witness-index.psv' | sha256sum --strict -c -
(cd replay/data && sha256sum --strict --quiet -c SHA256SUMS &&
  test "$(wc -l < SHA256SUMS)" -eq 103 &&
  test "$(find traces -type f | wc -l)" -eq 103)
echo '103 digests verified'
lake build
export LEAN_PATH="$PWD/.lake/build/lib/lean"
mkdir -p "$LEAN_PATH/replay" .lake/ln4
for m in Types Reader Project Link Branches; do
  lean -o "$LEAN_PATH/replay/$m.olean" "replay/$m.lean"
done
lean --run replay/ReaderTests.lean
lean --run replay/Generate.lean >.lake/ln4/results.psv
cd .lake/ln4
awk -F'|' 'NR>1 {gsub("/", "_", $1); print $1 ".lean"}' results.psv > modules
test "$(sort -u modules | wc -l)" -eq 103
xargs -P 5 -n1 bash -c 'lean -j1 -s 128000 "$PWD/$1" >"$1.log" 2>&1 || { cat "$1.log"; exit 1; }' _ < modules
: > axioms.log
while read -r module; do
  test "$(wc -l < "$module.log")" -eq 7
  for decl in exactInput typed missing projection evidence links manifest; do
    name="$(basename "$module" .lean).$decl"
    test "$(grep -Fc "'$name' depends on axioms: " "$module.log")" -eq 1
  done
  cat "$module.log" >>axioms.log
done <modules
awk -F 'depends on axioms: ' '
  NF!=2 || ($2!="[propext]" && $2!="[propext, Classical.choice, Quot.sound]") {print; bad=1}
  END {if (bad || NR!=721) exit 1; print NR " audited declarations"}' axioms.log
awk -F'|' 'NR>1 {rows+=$2; typed[$3]++; refs[$4]++; matches+=($8=="match")}
  END {print NR-1 " files, " rows " events, " matches " finite projection matches"
       print typed["closed"] " closed histories, " typed["parametric"] " parametric"
       print refs["pass"] " unconditional reference passes, " refs["needs Pending.sent"] " conditional, " refs["fail"] " failed"
       if (rows!=1313 || matches!=103 || typed["closed"]!=2 || refs["fail"]!=1) exit 1}' results.psv
sha256sum results.psv axioms.log
