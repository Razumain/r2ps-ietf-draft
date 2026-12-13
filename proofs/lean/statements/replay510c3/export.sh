#!/usr/bin/env bash
# Run in a certified stage from the repository root.
set -euo pipefail
out=$(realpath -m "$1")
[[ "$out" =~ ^/[a-zA-Z0-9_./-]+$ ]] || exit 2
mkdir -p "$out"
test -z "$(ls -A "$out")"
cat > "$out/export.in" <<'ACL'
(include-book "proofs/acl2/model/w510c3/export")
(set-guard-checking :none)
(defun c3-write (data file state)
  (declare (xargs :stobjs state :mode :program))
  (mv-let (ch state) (open-output-channel file :object state)
    (if (not ch) state
      (let* ((state (print-object$ data ch state)))
        (close-output-channel ch state)))))
(defun c3-dump (ks dir state)
  (declare (xargs :stobjs state :mode :program))
  (if (atom ks) state
    (let* ((key (car ks))
           (stem (coerce (substitute #\_ #\/ (coerce key 'list)) 'string))
           (state (c3-write (c3-raw key) (str::cat dir "/" stem ".sexp") state)))
      (c3-dump (cdr ks) dir state))))
(defun c3-late-rows (ks)
  (if (atom ks) nil
    (cons (c3l-lean (car ks)) (c3-late-rows (cdr ks)))))
ACL
cat >> "$out/export.in" <<ACL
(c3-write (c3-ordinary-rows *c3-targets*) "$out/ordinary.lsp" state)
(c3-write (c3p-lean *c3p-schedules*) "$out/pairs.lsp" state)
(c3-write (c3d-lean) "$out/device.lsp" state)
(c3-write (c3d-export) "$out/inventories.lsp" state)
(c3-write (c3-late-rows '("G3later1/one/request" "G3later1/one/response"
 "G3later2/opq/request" "G3later2/opq/response"
 "G3later2/platform/request" "G3later2/platform/response"
 "G3later2/managed/request" "G3later2/managed/response")) "$out/later.lsp" state)
(c3-dump (append (c3-g3-keys *wb-cases*) '("G6a/opq" "G6b/opq")) "$out" state)
(good-bye)
ACL
"$ACL2" < "$out/export.in" > "$out/export.log" 2>&1
! grep -E 'ACL2 Error|HARD ACL2|FAILED' "$out/export.log"
test "$(find "$out" -name '*.sexp' | wc -l)" -eq 57
test "$(find "$out" -name '*.lsp' | wc -l)" -eq 5
