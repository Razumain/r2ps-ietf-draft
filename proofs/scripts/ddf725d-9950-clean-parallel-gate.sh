#!/usr/bin/env bash
# gate.sh WORKTREE [LABEL]: the established gate (capped 9, LEAN_NUM_THREADS=1) with a full receipt.
set -u
wt=$(cd "$1" && pwd); label=${2:-gate}
pkg=$wt/etsi-ts-1194762/lean/device-binding
sha=$(git -C "$wt" rev-parse HEAD); short=${sha:0:7}
out=~/receipts/$short-9950-$label.log
exec 9>/tmp/proof-gate.lock; flock 9
tmp=$(mktemp -d)
{
  echo "commit $sha"
  echo "tracked changes: $(git -C "$wt" status --porcelain --untracked-files=no | wc -l)"
  echo "machine: $(hostname), $(uname -sm), $(nproc) CPUs, $(free -g | awk "/Mem:/{print \$2}") GiB"
  cd "$pkg"
  lean --version
  echo "build cap: 48 GiB, LEAN_NUM_THREADS=6 | audit cap: 9 GiB, LEAN_NUM_THREADS=1 | proofs.slice: 104 GiB"
  echo "cpu affinity: $(taskset -cp $$ | sed "s/.*: //")"
  echo 0 > "$tmp/peak"
  ( m=0; while :; do c=$(pgrep -xc lean); if [ "$c" -gt "$m" ]; then m=$c; echo $m > "$tmp/peak"; fi; sleep 0.5; done ) & sampler=$!
  t0=$(date +%s)
  ~/.local/bin/capped 48 env LEAN_NUM_THREADS=6 lake build > "$tmp/build" 2>&1; b=$?
  t1=$(date +%s)
  ~/.local/bin/capped 9 env LEAN_NUM_THREADS=1 lake env lean scripts/AxiomAuditDevice.lean > "$tmp/audit" 2>&1; a=$?
  t2=$(date +%s)
  kill $sampler 2>/dev/null
  echo "build: exit $b in $((t1-t0)) s; $(grep -E "Build completed|error" "$tmp/build" | tail -1)"
  echo "audit: exit $a in $((t2-t1)) s"
  echo "peak concurrent lean processes: $(cat "$tmp/peak")"
  axioms=$(tr "\n" " " < "$tmp/audit" | grep -oE "depends on axioms: \[[^]]*\]" | sed "s/depends on axioms: //" | tr -d "[]," | tr " " "\n" | grep -v "^$" | sort -u | tr "\n" " ")
  echo "axiom set: ${axioms:-none}"
  grep -E "device axiom audit" "$tmp/audit"
  bad=$(printf "%s\n" $axioms | grep -vxE "propext|Classical.choice|Quot.sound")
  if [ $b -eq 0 ] && [ $a -eq 0 ] && [ -z "$bad" ] && grep -q "only propext, Classical.choice and Quot.sound" "$tmp/audit" && ! grep -qiE "sorry" "$tmp/audit" "$tmp/build"; then verdict=PASS; else verdict=FAIL; fi
  echo "== audit output"; cat "$tmp/audit"
  echo "$verdict"
} > "$out" 2>&1
rm -rf "$tmp"
tail -1 "$out"; echo "$out"
