# Package A · OPAQUE accounting and credential change (G5o, G7)

**Owner:** codex-helper-1. **Branch:** `codex/sym-a`. **Worktree:** `~/r2ps-wt-sym-a`. Read `COMMON-RULES.md` first.

## Exclusive files

- ACL2: `proofs/acl2/model/opa-*`, `g7-*`, `g7gen/`, `w17/`, `proofs/acl2/impl/refine/reopen/`, `impl/refine/lifecycle/`, `impl/refine/ledger*`, `impl/refine/install*`.
- Lean: `proofs/lean/statements/Statements/G5.lean`, `Policy.lean`, `Unlock.lean`.
- New books under `proofs/acl2/model/sym-a/`.

## Work

### G5o (GOALS L757–767; decisions 13A–16A, 18a, 30A, W1.9 fix 1)

1. **Interval correspondence.** Prove that the Lean `G5.activeBefore` / `owned` ownership matches the ACL2 trace-derived counters (`oa-g5o-at` in `model/opa-g5o.lisp`; `wc-correspondence` and `wc-reopened` in `impl/refine/reopen/counters.lisp`) for one subject and generation under 30A. State the correspondence relation explicitly.
2. **J on measured paths.** Show that `G5.Budgeted`'s count (the initial interval plus authorized completions) equals the number of derived intervals in a measured path under 30A, or record the exact gap.
3. **Disclosure classes.** Split the model's single `:db-leak` into the option C classes: records only, OPRF seed or key, and combined. Each class ends G5p but not G5o.
4. **Uncharged evaluation.** Make an uncharged evaluation under the installed key its own G5o violation and cutoff.
5. **Other active slots and resets.** Cover other active slots of the same client and the reset paths (block, recovery and generation change) under 30A.

### G7 (L806–827; decisions 19A, 20A, 18a)

6. **Whole-record preservation.** A pure temporary unlock or displacement must preserve the whole credential record, not just its generation (review M5). Factor out independently authorized concurrent writes. Update `W789.G7optional` in Lean to match, after agreeing the change with Claude, because `Change.lean` belongs to package B. Send the exact edit to Claude, who coordinates it.
7. **Block and recovery.** Recovery requires a permanent block, and a block persists.
8. **Per-run identifiers through G7.** `g7-offer-run-separated` already exists. Carry the run identity from offer to install.

## Done when

The items above are proved, or each is recorded as an explicit open obligation with the reason. The checks pass, and the report is `proofs/report/symbolic/<date>-package-a.md`.
