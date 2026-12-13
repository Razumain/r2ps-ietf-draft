#!/usr/bin/env bash
# From the certified stage. Write observations, never change the trace schema.
set -euo pipefail
export LC_ALL=C
mkdir -p "$1"
test -z "$(ls -A "$1")"
out=$(cd "$1" && pwd)
[[ "$out" =~ ^/[a-zA-Z0-9_./-]+$ ]] || exit 2
tmp=$(mktemp -d)
trap 'rm -f "$tmp/run.in" "$tmp/run.log"; rmdir "$tmp"' EXIT
cat > "$tmp/run.in" <<'ACL'
(include-book "proofs/acl2/model/w510c2/inventory")
(set-guard-checking :none)
(defun c2-pr (xs chan state)
  (declare (xargs :stobjs state :mode :program))
  (if (atom xs) (newline chan state)
    (let* ((state (princ$ (car xs) chan state))
           (state (if (cdr xs) (princ$ "|" chan state) state)))
      (c2-pr (cdr xs) chan state))))
(defun c2-emit (xs chan state)
  (declare (xargs :stobjs state :mode :program))
  (if (atom xs) state
    (let ((state (c2-pr (car xs) chan state)))
      (c2-emit (cdr xs) chan state))))
(defun c2-lines (key mode)
  (cond ((eq mode :events) (v-file key))
        ((member-equal key *c2-alt*) (c2-export-steps (v-by-key key)))
        ((eql (char key 1) #\5) (c2-export-steps (wb-by-key key)))
        (t (c2-observations (c2-log (wb-by-key key))))))
(defun c2-print-events (lines chan state)
  (declare (xargs :stobjs state :mode :program))
  (if (atom lines) state
    (let* ((state (princ$ (car lines) chan state))
           (state (newline chan state)))
      (c2-print-events (cdr lines) chan state))))
(defun c2-dump (dir keys mode state)
  (declare (xargs :stobjs state :mode :program))
  (if (atom keys) (mv nil :done state)
    (let* ((key (car keys)) (stem (substitute #\_ #\/ key))
           (rows (c2-lines key mode)))
      (mv-let (chan state) (open-output-channel (str::cat dir "/" stem (if (eq mode :events) ".jsonl" ".psv")) :character state)
        (if (not chan) (mv t nil state)
          (let* ((state (if (eq mode :events) (c2-print-events rows chan state) (c2-emit rows chan state)))
                 (state (close-output-channel chan state)))
             (c2-dump dir (cdr keys) mode state)))))))
ACL
mkdir "$out/data" "$out/variants"
printf '(c2-dump "%s/data" (append *c2-default* *c2-alt*) :log state)\n(c2-dump "%s/variants" *c2-alt* :events state)\n(good-bye)\n' "$out" "$out" >> "$tmp/run.in"
"$ACL2" < "$tmp/run.in" > "$tmp/run.log" 2>&1 || { tail -50 "$tmp/run.log"; exit 1; }
if grep -Eq 'ACL2 Error|FAILED' "$tmp/run.log"; then tail -42 "$tmp/run.log"; exit 1; fi
test "$(find "$out/data" -type f |wc -l)" = 44
test "$(find "$out/variants" -type f |wc -l)" = 5
for f in "$out"/data/*.psv; do test -s "$f"; tr '[:upper:]' '[:lower:]' <"$f" >"$f.tmp"; mv "$f.tmp" "$f"; done
