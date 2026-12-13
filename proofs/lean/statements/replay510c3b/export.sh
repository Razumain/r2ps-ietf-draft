#!/usr/bin/env bash
# Run from the certified stage. Output directory must be empty.
set -euo pipefail
out=$(realpath -m "$1")
[[ "$out" =~ ^/[a-zA-Z0-9_./-]+$ ]] || exit 2
mkdir -p "$out"
test -z "$(ls -A "$out")"
cat > "$out/export.in" <<'ACL'
(include-book "proofs/acl2/model/w510c3b/export")
(set-guard-checking :none)
(defun c3bx-print (lines ch state)
  (declare (xargs :stobjs state :mode :program))
  (if (atom lines) state
    (let* ((state (princ$ (car lines) ch state))
           (state (newline ch state)))
      (c3bx-print (cdr lines) ch state))))
(defun c3bx-write (s base state)
  (declare (xargs :stobjs state :mode :program))
  (mv-let (ch state) (open-output-channel (str::cat base ".txt") :character state)
    (if (not ch) state
      (let* ((state (c3bx-print (c3bx-file s) ch state))
             (state (close-output-channel ch state)))
        (mv-let (c state) (open-output-channel (str::cat base ".sexp") :object state)
          (if (not c) state
            (let* ((state (print-object$ (list (c3bx-table s)
                                (c3-raw (caar s)) (c3-raw (cadar s))) c state)))
              (close-output-channel c state))))))))
(defun c3bx-dump (ss i dir state)
  (declare (xargs :stobjs state :mode :program))
  (if (atom ss) state
    (let ((state (c3bx-write (car ss) (str::cat dir "/pair" (tx-scalar i)) state)))
      (c3bx-dump (cdr ss) (1+ i) dir state))))
ACL
printf '(c3bx-dump *c3p-schedules* 1 "%s" state)\n(good-bye)\n' "$out" >> "$out/export.in"
"$ACL2" < "$out/export.in" > "$out/export.log" 2>&1 || { tail -20 "$out/export.log"; exit 1; }
if grep -E 'ACL2 Error|HARD ACL2|FAILED' "$out/export.log"; then exit 1; fi
test "$(find "$out" -name '*.txt' | wc -l)" = 14
test "$(find "$out" -name '*.sexp' | wc -l)" = 14
