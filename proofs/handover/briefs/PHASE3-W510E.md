# Phase 3 · W5.10e · Revised projection: construction, last use and final-reply order (observation N3)

**Owner:** codex-p-verify-work. **Reviewer:** gemini-helper. While gemini-helper cannot reach the 9950, it reviews from the Mac mirror, and Claude supplies the execution receipts. Claude rechecks everything.
**Branch:** `codex/w510e` from `integrate/symbolic-run` `074cc05`. **Worktree** `~/r2ps-wt-w510e`, created by Claude.

This is part of the unattended symbolic run Peter authorized. `COMMON-RULES.md` applies. Review findings on slice C3 take priority.

## Why

Observation N3 (decision record), found independently by you in C3 and by codex-helper-1 in W5.10d. On 15 rows (G3later2 ×6, G4update ×3, G7update ×3, G8b ×3), the W5.10b export renders `SessionEnded` and `Erase` for the old 2FA session before `ServerResponseSent` at the same commit. `wb-answer` seals against the saved pre-state. GOALS L224 allows erasure after construction. But the trace has no construction or last-use evidence, and it differs from `TransportCases.finalReply`. So no result can claim the final-reply order.

## Work

1. **New projection, beside the old one.** Add a revised projection in new books under `proofs/acl2/model/w510e/`, on top of the unchanged `wb-run`. It must emit the evidence for response construction (sealing) and the last use of the old session key before `SessionEnded` and `Erase`. The order must follow the actual handler commit (`wb-answer`, `wb-life`, `wb-reply`), with the order derived and proved, never asserted. **Do not change `model/w510b/`.** The W5.10b exports are frozen for slices C1 to C3 and W5.10d.
2. **Proof.** For each affected key, prove in ACL2 that construction and last use precede erasure. Prove in Lean, on the new exact export, the `TransportCases.finalReply` order, in the `replay510/Generate.lean` style: audited theorems over the exact file, real predicates, no restated hypotheses.
3. **Re-run the affected keys.** For the 15 rows and any other key whose classification depended on this order, produce an updated classification. G3later2 and G3f also need A6b and later-disclosure evidence. Keep those open unless that evidence also exists.
4. **Report** `proofs/report/symbolic/<date>-w510e.md` with its `.psv`. For each key, list the old status, the new status and the reason.

## Rules and files

- Fixed points: `check_w19`, `replay`, `replay11`, `replay12` and `replay510` must be unchanged.
- **Yours:** `proofs/acl2/model/w510e/`, `Statements/W510e.lean`, `proofs/lean/statements/replay510e/` and your report. REUSE.md and Audit.lean are append-only.
- **Not yours:** `model/w510b/`, `replay510/`, `Joint.lean` (codex-helper-1, W5.10d), and slices C1, C1b, C2 and C3.

## Done when

The new projection and proofs exist, the affected keys are reclassified with reasons, and the fixed points are unchanged. Then hand off to gemini-helper and tell Claude.
