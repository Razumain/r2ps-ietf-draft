#!/bin/bash
# Reproduce an agent's documented checks in a clean clone. Usage: repro.sh REV KIND (c2|c1)
REV=$1; KIND=$2; R=$HOME/receipts/repro-$KIND-$REV; rm -rf $R; mkdir -p $R
C=$(mktemp -d $HOME/clean-rp.XXXX); echo $C > $R/clone
git clone -q $HOME/r2ps-ietf-draft $C/r && cd $C/r && git checkout -q $REV || { echo clone-fail >> $R/meta; exit 1; }
find proofs/acl2 -type f \( -name "*.cert" -o -name "*.cert.out" -o -name "*.port" -o -name "*.fasl" -o -name "*.lx64fsl" -o -name "*.acl2x" -o -name "*.cert.time" -o -name "*.out" \) -delete
export PATH="$HOME/.elan/bin:$HOME/acl2/books/build:$PATH" ACL2="$HOME/acl2/saved_acl2" ACL2_SYSTEM_BOOKS="$HOME/acl2/books"
export SBCL_USER_ARGS="--dynamic-space-size 7000" LEAN_NUM_THREADS=3
out=$(mktemp -d $R/x.XXXX)
run() { local n=$1; shift; nice -n 19 ~/.local/bin/capped 16 "$@" > $R/$n.log 2>&1; echo "$n $?" >> $R/meta; }
if [ $KIND = c2 -o $KIND = c2p ]; then T="model/ec/*.lisp model/ec12/*.lisp model/w510b/*.lisp model/w510c2/*.lisp"; else T="model/ec/*.lisp model/ec12/*.lisp model/w510b/*.lisp model/w510c/links.lisp"; fi
(cd proofs/acl2 && run cert cert.pl -j 8 $T)
run export-old bash proofs/acl2/model/ec/export.sh "$out/old"
run export-new bash proofs/acl2/model/ec12/export-1.2.sh "$out/new"
run export-base bash proofs/acl2/model/w510b/export.sh "$out/base"
[ $KIND = c2 -o $KIND = c2p ] && run export-c2 bash proofs/acl2/model/w510c2/export.sh "$out/c2"
diff -qr "$out/old" proofs/report/event-coverage/traces > /dev/null && echo old-same >> $R/meta || echo old-DIFF >> $R/meta
diff -qr "$out/new" proofs/report/event-coverage-1.2/traces > /dev/null && echo new-same >> $R/meta || echo new-DIFF >> $R/meta
(cd proofs && run validate python3 acl2/model/ec12/validate.py)
mkdir -p proofs/lean/statements/.lake && cp -a $HOME/r2ps-ietf-draft/proofs/lean/statements/.lake/packages proofs/lean/statements/.lake/
cd proofs/lean/statements
run build lake build; run check_w19 python3 check_w19.py; run replay11 bash replay11/run.sh; run replay bash replay/run.sh; run replay12 bash replay12/run.sh
run replay510 bash replay510/run.sh "$out/base"
if [ $KIND = c2 -o $KIND = c2p ]; then run replay510c2 bash replay510c2/run.sh "$out/c2"; else run c1 bash replay510/c1.sh "$out/base"; fi
echo DONE >> $R/meta
cd $HOME && rm -rf "$C"
