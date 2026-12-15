#!/bin/bash
set -u
REV=$1; BASE=${2:-4d910aa}; R=$HOME/receipts/chk-$REV; rm -rf $R; mkdir -p $R
C=$(mktemp -d $HOME/clean-chk.XXXX); echo $C > $R/clone
git clone -q $HOME/r2ps-ietf-draft $C/r && cd $C/r && git checkout -q $REV || { echo clone-fail >> $R/meta; exit 1; }
find proofs/acl2 -type f \( -name "*.cert" -o -name "*.cert.out" -o -name "*.port" -o -name "*.fasl" -o -name "*.lx64fsl" -o -name "*.acl2x" -o -name "*.cert.time" -o -name "*.out" \) -delete
export ACL2=/home/peter/acl2/saved_acl2 ACL2_SYSTEM_BOOKS=/home/peter/acl2/books SBCL_USER_ARGS="--dynamic-space-size 7000"
git diff --name-only $BASE $REV -- 'proofs/acl2/*.lisp' > $R/changed-books.txt
echo "changed-books $(wc -l < $R/changed-books.txt) forbidden $(cat $R/changed-books.txt | xargs grep -lE '\((skip-proofs|defaxiom|defttag)' 2>/dev/null | wc -l)" >> $R/meta
s=$(date +%s); nice -n 19 ~/.local/bin/capped 64 $ACL2_SYSTEM_BOOKS/build/cert.pl -j 16 --acl2 $ACL2 $(sed 's/\.lisp$/.cert/' $R/changed-books.txt) > $R/acl2.log 2>&1
echo "acl2 $? $(( $(date +%s)-s ))s" >> $R/meta
m=0; while read f; do [ -f "${f%.lisp}.cert" ] || m=$((m+1)); done < $R/changed-books.txt; echo "missing $m" >> $R/meta
grep -oE "Built [^ ]+\.cert \([0-9.]+s\)" $R/acl2.log | sed -E "s/Built (.*) \(([0-9.]+)s\)/\2 \1/" | sort -rn > $R/times.txt
echo "slowest $(head -1 $R/times.txt) over60 $(awk '$1>60' $R/times.txt | wc -l)" >> $R/meta
cd proofs/lean/statements && mkdir -p .lake && cp -a $HOME/r2ps-ietf-draft/proofs/lean/statements/.lake/packages .lake/ && export PATH=$HOME/.elan/bin:$PATH
nice -n 19 ~/.local/bin/capped 8 lake build > $R/build.log 2>&1; echo "build $?" >> $R/meta
nice -n 19 ~/.local/bin/capped 8 lake env lean Audit.lean > $R/audit.log 2>&1; echo "audit $?" >> $R/meta
nice -n 19 ~/.local/bin/capped 16 python3 check_w19.py > $R/check.log 2>&1; echo "check_w19 $?" >> $R/meta
nice -n 19 ~/.local/bin/capped 16 bash replay11/run.sh > $R/r11.log 2>&1; echo "replay11 $?" >> $R/meta
nice -n 19 ~/.local/bin/capped 16 bash replay/run.sh > $R/r.log 2>&1; echo "replay $?" >> $R/meta
echo DONE >> $R/meta
cd $HOME && rm -rf "$C"
