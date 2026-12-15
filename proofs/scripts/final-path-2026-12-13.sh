#!/bin/bash
set -u
REPO=/home/peter/r2ps-ietf-draft
R=/home/peter/receipts/final-path-2026-12-13
mkdir -p $R
export ACL2=/home/peter/acl2/saved_acl2 ACL2_SYSTEM_BOOKS=/home/peter/acl2/books
export SBCL_USER_ARGS="--dynamic-space-size 7000"
cd $REPO
{ echo "source $(git rev-parse HEAD) start $(date -Is)"; git status --porcelain | wc -l; sbcl --version; } > $R/meta.log
# clean generated ACL2 artifacts so every book certifies at this path
find proofs/acl2 -type f \( -name "*.cert" -o -name "*.cert.out" -o -name "*.port" -o -name "*.fasl" -o -name "*.lx64fsl" -o -name "*.acl2x" -o -name "*.cert.time" -o -name "*.out" \) -delete
git ls-files "proofs/acl2/*.lisp" > $R/books.txt
grep -lE "\((skip-proofs|defaxiom|defttag)" $(cat $R/books.txt) > $R/forbidden.txt; echo "forbidden-files $(wc -l < $R/forbidden.txt)" >> $R/meta.log
start=$(date +%s)
/home/peter/.local/bin/capped 64 $ACL2_SYSTEM_BOOKS/build/cert.pl -j 16 --acl2 $ACL2 $(sed "s/\.lisp$/.cert/" $R/books.txt) > $R/acl2.log 2>&1
echo "acl2-exit $? seconds $(( $(date +%s) - start ))" >> $R/meta.log
missing=0; while read f; do [ -f "${f%.lisp}.cert" ] || { echo "MISSING ${f%.lisp}.cert"; missing=$((missing+1)); }; done < $R/books.txt > $R/missing.txt
echo "missing-certs $missing" >> $R/meta.log
grep -oE "Built [^ ]+proofs/acl2/[^ ]+\.cert \([0-9.]+s\)" $R/acl2.log | sed -E "s/Built (.*) \(([0-9.]+)s\)/\2 \1/" | sort -rn > $R/times.txt
echo "slowest $(head -1 $R/times.txt)" >> $R/meta.log
awk "\$1>60" $R/times.txt > $R/over60.txt; echo "over-60s $(wc -l < $R/over60.txt)" >> $R/meta.log
while read f; do sha256sum "$f" "${f%.lisp}.cert"; done < $R/books.txt > $R/ACL2-SHA256SUMS 2>/dev/null
# Lean projects
for p in computational spike-dylean statements; do
  d=$REPO/proofs/lean/$p
  case $p in computational) src=/home/peter/r2ps-wt-w8.9;; spike-dylean) src=/home/peter/r2ps-wt-w3.3;; statements) src=/home/peter/r2ps-wt-w1.8;; esac
  [ -d $d/.lake/packages ] || { mkdir -p $d/.lake && cp -a $src/proofs/lean/$p/.lake/packages $d/.lake/; }
  ( cd $d && s=$(date +%s) && /home/peter/.local/bin/capped 8 lake build > $R/lean-$p-build.log 2>&1; echo "lean-$p build-exit $? seconds $(( $(date +%s) - s ))" >> $R/meta.log
    /home/peter/.local/bin/capped 8 lake env lean Audit.lean > $R/lean-$p-audit.log 2>&1; echo "lean-$p audit-exit $?" >> $R/meta.log
    if [ -f audit.py ]; then /home/peter/.local/bin/capped 8 python3 audit.py > $R/lean-$p-auditpy.log 2>&1; echo "lean-$p audit.py-exit $?" >> $R/meta.log; fi
    bad=$(grep -oE "depends on axioms: \[[^]]*\]" $R/lean-$p-audit.log | tr -d "[]" | sed "s/depends on axioms: //" | tr "," "\n" | sed "s/ //g" | grep -vE "^(propext|Classical.choice|Quot.sound)$" | sort -u | tr "\n" " ")
    echo "lean-$p audited $(grep -cE "depends on axioms|does not depend on any axioms" $R/lean-$p-audit.log) disallowed-axioms [${bad}] sorry $(grep -c "declaration uses .sorry." $R/lean-$p-build.log $R/lean-$p-audit.log | awk -F: "{s+=\$2} END{print s}")" >> $R/meta.log )
done
echo "end $(date -Is)" >> $R/meta.log
cd $REPO && git status --porcelain | cut -c4- | awk -F/ "{print \$1\"/\"\$2}" | sort | uniq -c > $R/changed.txt
echo done >> $R/meta.log
