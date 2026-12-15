#!/bin/bash
# Clean-clone check of the DyLean project at a revision.
REV=$1; R=$HOME/receipts/dylean-$REV; rm -rf $R; mkdir -p $R
C=$(mktemp -d $HOME/clean-dy.XXXX); git clone -q $HOME/r2ps-ietf-draft $C/r && cd $C/r && git checkout -q $REV
cd proofs/lean/spike-dylean && mkdir -p .lake && cp -a $HOME/r2ps-ietf-draft/proofs/lean/spike-dylean/.lake/packages .lake/ && export PATH=$HOME/.elan/bin:$PATH
nice -n 19 ~/.local/bin/capped 8 lake build > $R/build.log 2>&1; echo "build $?" >> $R/meta
nice -n 19 ~/.local/bin/capped 8 lake env lean Audit.lean > $R/audit.log 2>&1; echo "audit $?" >> $R/meta
[ -f check_audit.py ] && { nice -n 19 ~/.local/bin/capped 8 python3 check_audit.py > $R/check_audit.log 2>&1; echo "check_audit $?" >> $R/meta; }
echo "audited $(grep -cE "depends on axioms|does not depend" $R/audit.log) sorry $(grep -c "declaration uses .sorry" $R/build.log $R/audit.log | awk -F: "{s+=\$2} END{print s}")" >> $R/meta
echo "axioms $(grep -oE "depends on axioms: \[[^]]*\]" $R/audit.log | tr -d "[]" | sed "s/depends on axioms: //" | tr "," "\n" | sed "s/ //g" | sort -u | tr "\n" " ")" >> $R/meta
echo DONE >> $R/meta
cd $HOME && rm -rf "$C"
