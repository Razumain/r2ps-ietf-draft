#!/bin/bash
# Full trial certification of integrate/symbolic-run in its worktree.
W=/home/peter/r2ps-wt-symrun; REV=$(git -C $W rev-parse --short HEAD); R=/home/peter/receipts/symrun-$REV
/home/peter/receipts/w19-integration.sh $W $R
cd $W/proofs/lean/statements && export PATH=$HOME/.elan/bin:$PATH
nice -n 19 ~/.local/bin/capped 16 python3 check_w19.py > $R/check_w19.log 2>&1; echo "check_w19 $?" >> $R/meta.log
for r in replay11 replay replay12; do [ -f $r/run.sh ] && { nice -n 19 ~/.local/bin/capped 16 bash $r/run.sh > $R/$r.log 2>&1; echo "$r $?" >> $R/meta.log; }; done
cd $W && export ACL2=/home/peter/acl2/saved_acl2 ACL2_SYSTEM_BOOKS=/home/peter/acl2/books SBCL_USER_ARGS="--dynamic-space-size 7000"
o=$(mktemp -d $R/x11.XXXX); nice -n 19 ~/.local/bin/capped 16 bash proofs/acl2/model/ec/export.sh $o > $R/export.log 2>&1; echo "export11 $?" >> $R/meta.log
diff -r $o proofs/report/event-coverage/traces >/dev/null && echo export11-same >> $R/meta.log || echo export11-DIFF >> $R/meta.log
if [ -f proofs/acl2/model/ec12/export-1.2.sh ]; then o=$(mktemp -d $R/x12.XXXX); nice -n 19 ~/.local/bin/capped 16 bash proofs/acl2/model/ec12/export-1.2.sh $o > $R/export12.log 2>&1; echo "export12 $?" >> $R/meta.log
diff -r $o proofs/report/event-coverage-1.2/traces >/dev/null && echo export12-same >> $R/meta.log || echo export12-DIFF >> $R/meta.log; fi
if [ -f proofs/acl2/model/w510b/export.sh ]; then o=$(mktemp -d $R/x510.XXXX); nice -n 19 ~/.local/bin/capped 16 bash proofs/acl2/model/w510b/export.sh $o > $R/export510.log 2>&1; echo "export510 $?" >> $R/meta.log
(cd proofs/lean/statements && export PATH=$HOME/.elan/bin:$PATH && nice -n 19 ~/.local/bin/capped 16 bash replay510/run.sh $o > $R/replay510.log 2>&1; echo "replay510 $?" >> $R/meta.log
 [ -f replay510/c1.sh ] && { nice -n 19 ~/.local/bin/capped 16 bash replay510/c1.sh $o > $R/c1.log 2>&1; echo "c1 $?" >> $R/meta.log; }
 [ -f replay510d/run.sh ] && { nice -n 19 ~/.local/bin/capped 16 bash replay510d/run.sh $o > $R/replay510d.log 2>&1; echo "replay510d $?" >> $R/meta.log; }); fi
if [ -f proofs/acl2/model/w510e/export.sh ]; then o=$(mktemp -d $R/xe.XXXX); nice -n 19 ~/.local/bin/capped 16 bash proofs/acl2/model/w510e/export.sh $o/final > $R/exporte.log 2>&1; echo "exporte $?" >> $R/meta.log
(cd proofs/lean/statements && export PATH=$HOME/.elan/bin:$PATH && nice -n 19 ~/.local/bin/capped 16 bash replay510e/run.sh $o/final > $R/replay510e.log 2>&1; echo "replay510e $?" >> $R/meta.log); fi
if [ -f proofs/acl2/model/w510c2/export.sh ]; then o=$(mktemp -d $R/xc2.XXXX); nice -n 19 ~/.local/bin/capped 16 bash proofs/acl2/model/w510c2/export.sh $o > $R/exportc2.log 2>&1; echo "exportc2 $?" >> $R/meta.log
(cd proofs/lean/statements && export PATH=$HOME/.elan/bin:$PATH && nice -n 19 ~/.local/bin/capped 16 bash replay510c2/run.sh $o > $R/replay510c2.log 2>&1; echo "replay510c2 $?" >> $R/meta.log); fi
if [ -f proofs/lean/statements/replay510c3/run.sh ]; then o=$(mktemp -u $R/xc3.XXXX); (export PATH=$HOME/.elan/bin:$PATH; nice -n 19 ~/.local/bin/capped 16 bash proofs/lean/statements/replay510c3/run.sh $W $o > $R/replay510c3.log 2>&1; echo "replay510c3 $?" >> $R/meta.log); fi
if [ -d proofs/lean/games ]; then cd proofs/lean/games && nice -n 19 ~/.local/bin/capped 8 lake build > $R/games-build.log 2>&1 && nice -n 19 ~/.local/bin/capped 8 python3 audit.py > $R/games-audit.log 2>&1; echo "games $?" >> $R/meta.log; cd $W; fi
echo ALLDONE >> $R/meta.log
