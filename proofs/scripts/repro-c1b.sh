#!/bin/bash
# Reproduce C1b's documented checks in a clean clone.
REV=$1; R=$HOME/receipts/repro-c1b-$REV; rm -rf $R; mkdir -p $R
C=$(mktemp -d $HOME/clean-rp.XXXX); echo $C > $R/clone
git clone -q $HOME/r2ps-ietf-draft $C/r && cd $C/r && git checkout -q $REV || { echo clone-fail >> $R/meta; exit 1; }
find proofs/acl2 -type f \( -name "*.cert" -o -name "*.cert.out" -o -name "*.port" -o -name "*.fasl" -o -name "*.lx64fsl" -o -name "*.acl2x" -o -name "*.cert.time" -o -name "*.out" \) -delete
export PATH="$HOME/.elan/bin:$HOME/acl2/books/build:$PATH" ACL2="$HOME/acl2/saved_acl2" ACL2_SYSTEM_BOOKS="$HOME/acl2/books" SBCL_USER_ARGS="--dynamic-space-size 7000" LEAN_NUM_THREADS=3
stage=$PWD
run() { local n=$1; shift; nice -n 19 ~/.local/bin/capped 16 "$@" > $R/$n.log 2>&1; echo "$n $?" >> $R/meta; }
run cert cert.pl -j 8 proofs/acl2/model/w510c1c/{scope,export,success,update,peer,late}.lisp proofs/acl2/model/ec/export.lisp proofs/acl2/model/ec12/export.lisp proofs/acl2/model/w510c/links.lisp
grep -oE "Built [^ ]+\.cert \([0-9.]+s\)" $R/cert.log | sed -E "s/Built (.*) \(([0-9.]+)s\)/\2 \1/" | sort -rn | head -1 >> $R/meta
run export-traces bash proofs/acl2/model/w510b/export.sh "$stage/traces"
run export-u bash proofs/acl2/model/w510c1c/export.sh "$stage/u"
run scope bash proofs/acl2/model/w510c1c/scope.sh "$stage/lookups"
mkdir -p proofs/lean/statements/.lake && cp -a $HOME/r2ps-ietf-draft/proofs/lean/statements/.lake/packages proofs/lean/statements/.lake/
cd proofs/lean/statements
run build lake build; run check_w19 python3 check_w19.py; run replay11 bash replay11/run.sh; run replay bash replay/run.sh; run replay12 bash replay12/run.sh
run replay510 bash replay510/run.sh "$stage/traces"; run c1 bash replay510/c1.sh "$stage/traces"
run replay510c1c bash replay510c1c/run.sh "$stage"
echo DONE >> $R/meta
cd $HOME && rm -rf "$C"
