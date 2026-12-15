#!/bin/bash
R=/home/peter/receipts/symac-canonical-2026-12-13
W=/home/peter/r2ps-ietf-draft
/home/peter/receipts/w19-integration.sh $W $R
cd $W/proofs/lean/statements && export PATH=$HOME/.elan/bin:$PATH
nice -n 19 ~/.local/bin/capped 16 python3 check_w19.py > $R/check_w19.log 2>&1; echo "check_w19 $?" >> $R/meta.log
nice -n 19 ~/.local/bin/capped 16 bash replay11/run.sh > $R/replay11.log 2>&1; echo "replay11 $?" >> $R/meta.log
nice -n 19 ~/.local/bin/capped 16 bash replay/run.sh > $R/replay.log 2>&1; echo "replay $?" >> $R/meta.log
cd $W && export ACL2=/home/peter/acl2/saved_acl2 ACL2_SYSTEM_BOOKS=/home/peter/acl2/books SBCL_USER_ARGS="--dynamic-space-size 7000"
out=$(mktemp -d $R/export.XXXX); nice -n 19 ~/.local/bin/capped 16 bash proofs/acl2/model/ec/export.sh $out > $R/export.log 2>&1; echo "export $?" >> $R/meta.log
diff -r $out proofs/report/event-coverage/traces > /dev/null && echo "export-same-report" >> $R/meta.log || echo "export-DIFF-report" >> $R/meta.log
diff -r $out proofs/lean/statements/replay11/data/traces > /dev/null && echo "export-same-replay11" >> $R/meta.log || echo "export-DIFF-replay11" >> $R/meta.log
echo ALLDONE >> $R/meta.log
