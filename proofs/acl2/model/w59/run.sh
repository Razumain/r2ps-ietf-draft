#!/usr/bin/env bash
# Run from a clean certified project stage. Each file is ASCII JSONL.
# Usage: bash proofs/acl2/model/w59/run.sh export|check DIRECTORY
set -euo pipefail
test -n "${ACL2:-}" || { echo "Set ACL2 to the saved prover" >&2; exit 2; }
case "${1:-}" in
  export) mkdir -p "$2"; test -z "$(ls -A "$2")" || { echo "Use an empty export directory" >&2; exit 2; };;
  check) test -d "$2";;
  *) exit 2;;
esac
out=$(cd "$2" && pwd)
[[ "$out" =~ ^/[a-zA-Z0-9_./-]+$ ]] || exit 2
tmp=$(mktemp -d)
trap 'rm -f "$tmp/run.in" "$tmp/run.log"; rmdir "$tmp"' EXIT
if test "$1" = export; then
  echo '(include-book "proofs/acl2/model/w59/export")' > "$tmp/run.in"
else
  echo '(include-book "proofs/acl2/model/w59/check")' > "$tmp/run.in"
fi
cat >> "$tmp/run.in" <<'ACL'
(defun tx-stem (xs)
  (if (atom xs) nil
    (cons (if (equal (car xs) #\/) #\_ (car xs)) (tx-stem (cdr xs)))))
(defun tx-path (dir key)
  (str::cat dir "/" (coerce (tx-stem (coerce key 'list)) 'string) ".jsonl"))
(defun tx-print-lines (lines chan state)
  (declare (xargs :stobjs state :mode :program))
  (if (atom lines) state
    (let* ((state (princ$ (car lines) chan state))
           (state (newline chan state)))
      (tx-print-lines (cdr lines) chan state))))
ACL
if test "$1" = export; then
cat >> "$tmp/run.in" <<'ACL'
(defun tx-one-file (file key state)
  (declare (xargs :stobjs state :mode :program))
  (let ((lines (tx-file key)))
    (if (not lines) (mv nil state)
      (mv-let (chan state) (open-output-channel file :character state)
        (if (not chan) (mv nil state)
          (let* ((state (tx-print-lines lines chan state))
                 (state (close-output-channel chan state)))
            (mv t state)))))))
ACL
else
cat >> "$tmp/run.in" <<'ACL'
(defun tx-one-file (file key state)
  (declare (xargs :stobjs state :mode :program))
  (let* ((text (read-file-into-string file))
         (result (and text (tx-check key (tx-split (coerce text 'list) nil nil)))))
    (mv result state)))
ACL
fi
cat >> "$tmp/run.in" <<'ACL'
(defun tx-batch (dir todo state)
  (declare (xargs :stobjs state :mode :program))
  (if (atom todo) (mv nil :done state)
    (let ((key (caar todo)))
      (mv-let (result state) (tx-one-file (tx-path dir key) key state)
        (prog2$ (cw "TRACE|~s0|~x1~%" key result)
                (tx-batch dir (cdr todo) state))))))
ACL
printf '(tx-batch "%s" *tx-cases* state)\n(good-bye)\n' "$out" >> "$tmp/run.in"
"$ACL2" < "$tmp/run.in" > "$tmp/run.log" 2>&1 || { tail -60 "$tmp/run.log"; exit 1; }
grep 'TRACE|' "$tmp/run.log" || true
if grep -Eq 'ACL2 Error|FAILED|TRACE\|[^|]*\|NIL' "$tmp/run.log" || test "$(grep -c 'TRACE|' "$tmp/run.log")" != 103; then
  grep -m1 -A10 'ACL2 Error' "$tmp/run.log" || true; tail -7 "$tmp/run.log"; exit 1
fi
test "$(find "$out" -maxdepth 1 -name '*.jsonl' -type f |wc -l)" = 103
echo "$1 PASS 103"
