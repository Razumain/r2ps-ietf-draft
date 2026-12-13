#!/usr/bin/env bash
# Proof observations only. Keep the W1.2 event files unmodified.
set -euo pipefail
mkdir -p "$1"
test -z "$(ls -A "$1")"
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
"$ACL2" > "$tmp" 2>&1 <<'ACL'
(include-book "proofs/acl2/model/w510c1c/scope")
(defun du-digits (xs)
  (if (atom xs) nil
    (cons (code-char (+ 48 (car xs))) (du-digits (cdr xs)))))
(defun du-print (key lines)
  (if (atom lines) nil
    (prog2$ (cw "~%CALLS|~s0|~s1~%" key (coerce (du-digits (car lines)) 'string))
            (du-print key (cdr lines)))))
(defun du-dump (key)
  (du-print key (du-ledger (wb-by-key key))))
(du-dump "G8a/one/success")
(du-dump "G8a/one/error")
(du-dump "G8a/opq/success")
(du-dump "G8a/opq/error")
(good-bye)
ACL
if grep -Eq 'ACL2 Error|FAILED' "$tmp"; then tail -20 "$tmp"; exit 1; fi
for kind in one opq; do
  for cl in success error; do
    file="$1/G8a_$kind"_"$cl.txt"
    grep -F "CALLS|G8a/$kind/$cl|" "$tmp" | cut -d'|' -f3 > "$file"
    n=4
    if test "$kind" = opq; then n=12; fi
    test "$(wc -l < "$file")" -eq "$n"
    test "$(grep -Ec '^([0-9]{22}|[0-9]{27})$' "$file")" -eq "$n"
  done
done
