#!/usr/bin/env bash
# From the certified stage root, pass the path to the checkout and a
# new output directory. Both renderers must keep the original WB rows.
set -euo pipefail
repo=$(realpath "$1")
out=$(realpath -m "$2")
test -f proofs/acl2/model/w510c3/export.cert
here="$repo/proofs/lean/statements/replay510c3"
bash "$here/export.sh" "$out/raw"
bash proofs/acl2/model/w510b/export.sh "$out/traces" > "$out/trace.log"
python3 "$here/compare.py" "$out/raw" "$out/traces"
cd "$repo/proofs/lean/statements"
lake build
python3 check_w19.py
