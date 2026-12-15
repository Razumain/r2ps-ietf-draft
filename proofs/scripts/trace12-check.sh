#!/bin/bash
# Clean-clone check of codex/trace-v1.2 at a given commit.
set -u
REV=$1; R=$HOME/receipts/trace12-$REV; rm -rf $R; mkdir -p $R
C=$(mktemp -d $HOME/clean-t12.XXXX); echo $C > $R/clone
git clone -q $HOME/r2ps-ietf-draft $C/r && cd $C/r && git checkout -q $REV || { echo clone-fail >> $R/meta; exit 1; }
find proofs/acl2 -type f \( -name "*.cert" -o -name "*.cert.out" -o -name "*.port" -o -name "*.fasl" -o -name "*.lx64fsl" -o -name "*.acl2x" -o -name "*.cert.time" -o -name "*.out" \) -delete
export ACL2=/home/peter/acl2/saved_acl2 ACL2_SYSTEM_BOOKS=/home/peter/acl2/books SBCL_USER_ARGS="--dynamic-space-size 7000"
echo "forbidden $(grep -lE '\((skip-proofs|defaxiom|defttag)' proofs/acl2/model/ec12/*.lisp | wc -l)" >> $R/meta
s=$(date +%s); nice -n 19 ~/.local/bin/capped 64 $ACL2_SYSTEM_BOOKS/build/cert.pl -j 16 --acl2 $ACL2 $(ls proofs/acl2/model/ec12/*.lisp | sed 's/\.lisp$/.cert/') proofs/acl2/model/ec/export.cert > $R/acl2.log 2>&1
echo "acl2 $? $(( $(date +%s)-s ))s" >> $R/meta
grep -oE "Built [^ ]+\.cert \([0-9.]+s\)" $R/acl2.log | sed -E "s/Built (.*) \(([0-9.]+)s\)/\2 \1/" | sort -rn > $R/times.txt
echo "slowest $(head -1 $R/times.txt) over60 $(awk '$1>60' $R/times.txt | wc -l)" >> $R/meta
o12=$(mktemp -d $R/x12.XXXX); nice -n 19 ~/.local/bin/capped 16 bash proofs/acl2/model/ec12/export-1.2.sh $o12 > $R/export12.log 2>&1; echo "export12 $?" >> $R/meta
diff -r $o12 proofs/report/event-coverage-1.2/traces >/dev/null && echo "export12-same-report" >> $R/meta || echo "export12-DIFF-report" >> $R/meta
diff -r $o12 proofs/lean/statements/replay12/data/traces >/dev/null && echo "export12-same-replay12" >> $R/meta || echo "export12-DIFF-replay12" >> $R/meta
o11=$(mktemp -d $R/x11.XXXX); nice -n 19 ~/.local/bin/capped 16 bash proofs/acl2/model/ec/export.sh $o11 > $R/export11.log 2>&1; echo "export11 $?" >> $R/meta
diff -r $o11 proofs/report/event-coverage/traces >/dev/null && echo "export11-same" >> $R/meta || echo "export11-DIFF" >> $R/meta
( python3 proofs/acl2/model/ec12/validate.py > $R/validate.log 2>&1; echo "validate $?" >> $R/meta )
cd proofs/lean/statements && mkdir -p .lake && cp -a $HOME/r2ps-ietf-draft/proofs/lean/statements/.lake/packages .lake/ && export PATH=$HOME/.elan/bin:$PATH
nice -n 19 ~/.local/bin/capped 8 lake build > $R/build.log 2>&1; echo "build $?" >> $R/meta
nice -n 19 ~/.local/bin/capped 8 lake env lean Audit.lean > $R/audit.log 2>&1; echo "audit $?" >> $R/meta
nice -n 19 ~/.local/bin/capped 16 python3 check_w19.py > $R/check.log 2>&1; echo "check_w19 $?" >> $R/meta
nice -n 19 ~/.local/bin/capped 16 bash replay11/run.sh > $R/r11.log 2>&1; echo "replay11 $?" >> $R/meta
nice -n 19 ~/.local/bin/capped 16 bash replay/run.sh > $R/r.log 2>&1; echo "replay $?" >> $R/meta
nice -n 19 ~/.local/bin/capped 16 bash replay12/run.sh > $R/r12.log 2>&1; echo "replay12 $?" >> $R/meta
echo DONE >> $R/meta
cd $HOME && rm -rf "$C"
