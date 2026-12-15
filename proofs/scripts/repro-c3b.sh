#!/bin/bash
# Reproduce C3b's documented recheck in a clean clone.
REV=$1; R=$HOME/receipts/repro-c3b-$REV; rm -rf $R; mkdir -p $R
C=$(mktemp -d $HOME/clean-rp.XXXX); echo $C > $R/clone
git clone -q $HOME/r2ps-ietf-draft $C/r && cd $C/r && git checkout -q $REV || { echo clone-fail >> $R/meta; exit 1; }
export PATH="$HOME/.elan/bin:$HOME/acl2/books/build:$PATH" ACL2="$HOME/acl2/saved_acl2" ACL2_SYSTEM_BOOKS="$HOME/acl2/books" SBCL_USER_ARGS="--dynamic-space-size 7000" LEAN_NUM_THREADS=2
root=$PWD; out=$R/x; mkdir -p $out
run() { local n=$1; shift; nice -n 19 ~/.local/bin/capped 12 "$@" > $R/$n.log 2>&1; echo "$n $?" >> $R/meta; }
for st in clean compat; do
  mkdir "$out/$st"
  git archive HEAD proofs/acl2 | tar --exclude='*.cert' --exclude='*.port' --exclude='*.cert.out' --exclude='*.fasl' -xf - -C "$out/$st"
  [[ $st == compat ]] && git archive 074cc05 proofs/acl2/model/w510b | tar -xf - -C "$out/$st"
  ( cd "$out/$st"
    run cert-$st cert.pl -j 6 proofs/acl2/model/w510c3b/export.lisp
    run wb-$st bash proofs/acl2/model/w510b/export.sh "$out/$st-wb"
    run b-$st bash "$root/proofs/lean/statements/replay510c3b/export.sh" "$out/$st-b" )
done
mkdir -p proofs/lean/statements/.lake && cp -a $HOME/r2ps-ietf-draft/proofs/lean/statements/.lake/packages proofs/lean/statements/.lake/
cd proofs/lean/statements
run build lake build; run check_w19 python3 check_w19.py; run replay11 bash replay11/run.sh; run replay bash replay/run.sh
run replay510c3b bash replay510c3b/run.sh "$out"/{clean-b,clean-wb,compat-b,compat-wb}
echo DONE >> $R/meta
cd $HOME && rm -rf "$C"
