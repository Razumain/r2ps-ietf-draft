#!/usr/bin/env bash
# Run in a certified stage, supplying an empty destination directory.
set -euo pipefail
test -n "$ACL2"
mkdir -p "$1"
test -z "$(ls -A "$1")"
out=$(cd "$1" && pwd)
[[ "$out" =~ ^/[a-zA-Z0-9_./-]+$ ]] || exit 2
tmp=$(mktemp -d)
trap 'rm -f "$tmp/run.in" "$tmp/run.log"; rmdir "$tmp"' EXIT
printf '(include-book "proofs/acl2/model/w510e/order")\n(set-guard-checking :none)\n' > "$tmp/run.in"
cat >> "$tmp/run.in" <<'ACL'
(defun tx-stem (xs)
  (if (atom xs) nil
    (cons (if (equal (car xs) #\/) #\_ (car xs)) (tx-stem (cdr xs)))))
(defun tx-path (dir key ext)
  (str::cat dir "/" (coerce (tx-stem (coerce key 'list)) 'string) ext))
(defun tx-print-lines (lines chan state)
  (declare (xargs :stobjs state :mode :program))
  (if (atom lines) state
    (let* ((state (princ$ (car lines) chan state))
           (state (newline chan state)))
      (tx-print-lines (cdr lines) chan state))))
ACL
cat >> "$tmp/run.in" <<'ACL'
(defun tx-one-file (file lines state)
  (declare (xargs :stobjs state :mode :program))
    (if (not lines) (mv nil state)
      (mv-let (chan state) (open-output-channel file :character state)
        (if (not chan) (mv nil state)
          (let* ((state (tx-print-lines lines chan state))
                 (state (close-output-channel chan state)))
            (mv t state))))))
ACL
cat >> "$tmp/run.in" <<'ACL'
(defun tx-batch (dir todo state)
  (declare (xargs :stobjs state :mode :program))
  (cond ((atom todo) (mv nil :done state))
        (t (let* ((key (car todo)) (s (assoc-equal key *wb-cases*)))
             (mv-let (json state)
               (tx-one-file (tx-path dir key ".jsonl") (we-file s) state)
               (mv-let (use state)
                 (tx-one-file (tx-path dir key ".use") (we-side s) state)
                 (prog2$ (cw "TRACE|~s0|~x1~%" key (and json use))
                         (tx-batch dir (cdr todo) state))))))))
ACL
printf '(tx-batch "%s" (we-keys *wb-cases*) state)\n(good-bye)\n' "$out" >> "$tmp/run.in"
"$ACL2" < "$tmp/run.in" > "$tmp/run.log" 2>&1 || { tail -60 "$tmp/run.log"; exit 1; }
grep 'TRACE|' "$tmp/run.log" || true
if grep -Eq 'ACL2 Error|FAILED|TRACE\|[^|]*\|NIL' "$tmp/run.log" || test "$(grep -c 'TRACE|' "$tmp/run.log")" != 15; then
  grep -m1 -A10 'ACL2 Error' "$tmp/run.log" || true; tail -7 "$tmp/run.log"; exit 1
fi
test "$(find "$out" -maxdepth 1 -name '*.jsonl' -type f |wc -l)" = 15
test "$(find "$out" -maxdepth 1 -name '*.use' -type f |wc -l)" = 15
echo "export PASS 15"
