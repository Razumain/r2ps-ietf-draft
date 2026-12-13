#!/usr/bin/env bash
# Comparator controls. Arguments in the same order as the historical replay.
set -euo pipefail
[[ $# == 4 ]] || { echo "usage: $0 BASE_EXPORT BASE_WB FIXED_EXPORT FIXED_WB" >&2; exit 2; }
dir=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d)
trap 'rm -rf -- "$t"' EXIT
reject() {
  local name=$1
  shift
  if "$@" > "$t/output" 2> "$t/error"; then
    echo "unexpected acceptance: $name" >&2
    exit 1
  fi
  test ! -s "$t/output"
  echo "rejected $name"
}
python3 "$dir/compare.py" "$3" "$4" > "$t/current"
python3 "$dir/compare.py" --historical "$@" > "$t/full"
cmp "$t/full" "$dir/../../../report/symbolic/2026-12-13-w510c-3b.psv"
cut -d'|' -f1-14,17-18,20-21 "$t/full" | cmp - "$t/current"
reject historical-as-current python3 "$dir/compare.py" "$1" "$2"
reject corrected-twice python3 "$dir/compare.py" --historical "$3" "$4" "$3" "$4"
reject historical-twice python3 "$dir/compare.py" --historical "$1" "$2" "$1" "$2"
reject mixed-traces python3 "$dir/compare.py" "$3" "$2"
reject ambiguous-arguments python3 "$dir/compare.py" "$@"
reject disabled-assertions python3 -O "$dir/compare.py" "$3" "$4"
mkdir "$t/pairs" "$t/traces"
cp "$3"/pair*.{txt,sexp} "$t/pairs/"
cp "$4"/*.jsonl "$t/traces/"
python3 "$dir/compare.py" "$t/pairs" "$t/traces" | cmp - "$t/current"
for file in pairs/pair1.txt pairs/pair1.sexp traces/G3p_opq_request_left.jsonl; do
  cp "$t/$file" "$t/saved"
  printf '\n' >> "$t/$file"
  reject "$file" python3 "$dir/compare.py" "$t/pairs" "$t/traces"
  mv "$t/saved" "$t/$file"
done
mv "$t/pairs/pair1.txt" "$t/saved"
reject missing-input python3 "$dir/compare.py" "$t/pairs" "$t/traces"
