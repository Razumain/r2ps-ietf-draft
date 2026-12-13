#!/usr/bin/env bash
# From proofs/lean/statements after the fixed replay12 library has been built.
# Supply the fresh W5.10b ACL2 export directory.
set -euo pipefail
export LC_ALL=C
export LEAN_NUM_THREADS=2
test "$#" -eq 1
test -f .lake/ec12/lib/replay12/Evidence.olean
data="$(cd "$1" && pwd -P)"
diff -qr "$data" replay510/data
python3 replay510d/gaps.py "$data"

lake build Statements.W510d
base="$PWD"
work="$base/.lake/replay510d"
export LEAN_PATH="$work/lib:$base/.lake/ec12/lib:$base/.lake/build/lib/lean"
mkdir -p "$work/lib/replay510"
lean -j2 -o "$work/lib/replay510/Evidence.olean" replay510/Evidence.lean

# Give the immutable generator its expected paths in an isolated directory.
fixed="$(mktemp -d "$work/fixed-generator.XXXXXX")"
trap 'rm -rf "$fixed"' EXIT
(
  cd "$fixed"
  mkdir .lake replay510
  ln -s "$work" .lake/replay510
  ln -s "$base/replay510/data" replay510/data
  lean -j2 --run "$base/replay510/Generate.lean"
) >"$work/targets" || { cat "$work/targets"; exit 1; }
lean -j2 --run replay510d/Generate.lean >>"$work/targets" || { cat "$work/targets"; exit 1; }
tr / _ <"$work/targets" >"$work/modules"
test "$(sort -u "$work/modules" | wc -l)" -eq 12
test "$(wc -l <"$work/modules")" -eq 12
(
  cd "$work"
  xargs -P 2 -n 1 bash -c 'lean -j1 -s 128000 "$PWD/$1.lean" >"$1.log" 2>&1 || { cat "$1.log"; exit 1; }' _ <modules
  : >axioms.log
  while read -r module; do
    cat "$module.log" >>axioms.log
  done <modules
)

lean -j2 --run replay510d/Check.lean "$data" >"$work/comparison.psv"
python3 replay510d/classify.py "$data" "$work/comparison.psv" "$work/axioms.log" "$work/cases.psv"
sha256sum "$work"/{comparison.psv,cases.psv,axioms.log}
cmp "$work/comparison.psv" replay510d/comparison.psv
cmp "$work/cases.psv" ../../report/symbolic/2026-12-13-w510d.psv
