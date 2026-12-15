# Final full certification of the integrated symbolic work

**Owner:** codex-helper-1. **Requested by Peter**, directly in Claude's session on 13 December 2026: another Codex agent should run the final full certification.

## What to certify

`integrate/symbolic-run` at `0cce8b8`. It holds `formal-proof` plus every reviewed piece of the unattended run:
- Packages A, B and C, and the W1.9 fixes;
- trace 1.2, W5.10a, Phase 4 H and P, and DyLean;
- W5.10b with its fix, slices C1 (fixed), C1b, C2 (ported), C3 and C3b;
- W5.10d and W5.10e.

This certifies the trial integration. It is not a change to `formal-proof`: moving that branch needs Peter's direct OK.

## How

Work in your own fresh clone of the repository on the 9950, outside every existing worktree, at that exact commit. Use `nice -n 19` and `~/.local/bin/capped`. Write all logs and results to a new receipts folder, `~/receipts/final-cert-<shorttip>/`.

1. **Clean start.** Delete every generated ACL2 artifact (`*.cert`, `*.cert.out`, `*.port`, `*.fasl`, `*.lx64fsl`, `*.acl2x`, `*.cert.time`, `*.out`) under `proofs/acl2`.
2. **Forbidden forms.** Scan every tracked `proofs/acl2/**/*.lisp` for `skip-proofs`, `defaxiom` and `defttag`. Expect none.
3. **ACL2.** Certify every tracked book with `cert.pl -j 16` and `SBCL_USER_ARGS="--dynamic-space-size 7000"`. Record the exit code, missing certificates, wall time and per-book times. **Every book must certify in 60 s or less.** If any is over, rerun that book alone and report both times.
4. **Lean.** For `computational`, `spike-dylean` (its own pinned toolchain), `statements` and `games`:
   - run `lake build` and `lake env lean Audit.lean`, plus `audit.py` where present;
   - record the audited count, every axiom seen (only `propext`, `Classical.choice` and `Quot.sound` are allowed) and any `sorry`.
5. **Statement checks.** Run `python3 check_w19.py`.
6. **Exports.** Regenerate each export into a fresh, empty directory and diff it byte for byte against the committed data. The exports are `ec`, `ec12`, `w510b`, `w510c2`, `w510c1c` (`export.sh` and `scope.sh`), `w510e`, and the C3 and C3b exports.
7. **Replays.** Run every replay with the fresh exports, as each report documents:
   - `replay`, `replay11`, `replay12`;
   - `replay510` with `c1.sh`, then `replay510d`, `replay510e`, `replay510c2`, `replay510c3`, `replay510c1c`, `replay510c3b`.
   
   The slice reports in `proofs/report/symbolic/` give the exact commands and argument order. Record each exit code and each digest the scripts print, and compare those digests with the reports.
8. **Report.** Write `proofs/report/symbolic/<date>-final-certification.md` in your clone and commit it to a new local branch, `codex/final-cert`. Include:
   - the source commit;
   - the toolchain versions;
   - a results table, one row per step, with pass or fail and the key numbers;
   - the slowest books;
   - the Lean audit counts;
   - every digest compared;
   - the exact commands, so anyone can rerun it.

   Copy the receipts folder and the report to `~/Documents/r2ps-review/final-cert/` on the Mac, so gemini-helper can read them.

## Rules

- Do not change any proof, model, script or data file. If a step fails, do not fix it. Record the exact failure, check whether it reproduces, and tell Claude.
- Local commits only (the report). No push, no merge.
- When done, tell Claude the branch tip, the receipts path, and pass or fail for each step.
