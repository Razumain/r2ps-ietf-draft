# Phase 4 · H · Handler histories and accounting routing

**Owner:** codex-helper-1. **Reviewer:** gemini-helper. Claude rechecks.
**Branch:** `codex/p4-handlers`, from your own `codex/trace-v1.2` `ae42e4c` (it includes `formal-proof` `7cee244` and Package A). Worktree `~/r2ps-wt-p4h`:
`cd ~/r2ps-ietf-draft && git worktree add -b codex/p4-handlers ~/r2ps-wt-p4h ae42e4c`

This is part of the unattended symbolic run Peter authorized ("keep doing symbolic proof work until it is all done"). `COMMON-RULES.md` applies. **Review findings on trace 1.2 take priority.** Fix them on `codex/trace-v1.2` first, then merge that branch into this one.

## Goal

Close the symbolic obligations that connect the proved accounting and lifecycle results to actual handler histories. They come from the Package A report (§ Remaining obligations) and the W5.10a per-clause table (`proofs/report/symbolic/2026-12-13-w510a.md` on `codex/w510a` `51a25aa`, PI-2 to PI-5 and PI-7).

1. **Arbitrary handler histories (Package A).** Lift the late-pair and interval results from the fixed handler witnesses to every history the handlers in `impl/handlers/` and `impl/refine/reopen/` can produce under 30A. Where a handler transition is not covered, state it.
2. **PI-5.** Relate every handler write to the run table, including freshness of provider IDs across independent scopes (18a).
3. **PI-2 (gap 13).** Every installed-key evaluation is routed through the reserve and release path. Next-generation per-run offers are independent of the installed key.
4. **PI-3.** Preserve the historical charge and release association across retries and redelivery.
5. **PI-4.** Connect all measured events to the accounting stream, so that the H-bounded experiment counts what the handlers actually do. No probability claim.
6. **PI-7.** Final-reply ordering in the handlers, and the session-loss transitions (expiry at the deadline, end, failed update, block, replacement, revocation) as actual handler steps.
7. **Stateless continuation variant.** Decision 18b is undecided between stateless continuation in `p_data` and server-side state. Carry both as a parameter and prove items 1 to 4 for both. Do not pick one. If a result holds for only one profile, say which.

## Out of scope

- The external contracts A3, A5, A6b, A7a and A8. Name them as premises, never prove them.
- A proof that every deployment meets 30A, and concurrency beyond 30A.
- Computational claims and byte-level (L3) correctness.

## Rules for this task

- Fixed points: `check_w19`, `replay11`, `replay`, a fresh `model/ec` export and your `replay12` results are all unchanged.
- No change to the approved GOALS text or the W1.8 constructors.
- A handler change needs Claude first. If a handler violates a clause, stop and report it with the evidence. That may be a protocol finding for Peter.

## Files

- **Yours:** new books under `proofs/acl2/model/p4h/` and `proofs/acl2/impl/refine/p4h/`; `Statements/G5.lean`; your report `proofs/report/symbolic/<date>-p4-handlers.md`. REUSE.md and Audit.lean are append-only.
- **Read only:** `impl/handlers/`, `sym-a/`, `opa-*`, `g7*`, `w17/`, `ec12/`, and the rest.
- **Not yours:**
  - Package B: `model/g9-*`, `ctx-*`, `dy-*`, `spike/`, `impl/refine/route*`, `context*`, `l1ext/`, `origin.lisp`, `boundary.lisp`, and Lean `Transport.lean`, `TransportCases.lean`, `Change.lean`, `Claims.lean`.
  - Phase 4 P: `model/p4p/`, `sym-c/`, `w510/`, `Privacy.lean`, `Joint.lean`, `Policy.lean`.

## Done when

Each item is proved, or recorded as an explicit open obligation with its reason. Every book certifies in 60 s or less and the fixed points are unchanged. Then hand off to gemini-helper and tell Claude the branch tip and the commands you ran. Use subagents per item.
