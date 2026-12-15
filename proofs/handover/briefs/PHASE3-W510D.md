# Phase 3 · W5.10d · Lean joint model: the missing operations and native event alignment

**Owner:** codex-helper-1. **Reviewer:** gemini-helper. Claude rechecks.
**Branch:** `codex/w510d` from `integrate/symbolic-run` `074cc05`. That commit is the full trial integration: everything so far, including DyLean and the reviewed W5.10b fix (`c86b511`), and it passed full certification. **Worktree** `~/r2ps-wt-w510d`, created by Claude.

This is part of the unattended symbolic run Peter authorized. `COMMON-RULES.md` applies. Review findings on slice C2 take priority. Fix them on `codex/w510c-2` first.

## Why

In the fixed W5.10b table, about 34 keys stay open because of a **continuity barrier**. `Statements/Joint.lean` has no `begin`, `cancel`, `timeout` or `block` operation, so the Lean comparison stops at the first such step and ignores the rest of the history. Separately, 84 keys have a **native sequence gap**, where `Joint.At.events` and the ACL2 W5.10b events differ in order or content. Slice C2 added the matching handler transitions on the ACL2 side (terminal block, optional displacement, standalone end).

## Work

1. **Joint operations.** Add `begin`, `cancel`, `timeout` and `block` to `Joint.Input` and `Joint.At` with their state effects on `busy`, `blocked`, `generation`, `interval`, `epoch`, charges and sessions. Match the W5.10a ACL2 transitions (`j-next` and its cases) and slice C2's handler transitions. Extend `recommended_conformance` so that all twelve clauses still hold with the new operations. Do not weaken it.
2. **Native event alignment.** For each of the 84 gap keys, find whether the difference comes from Joint's event projection or from the W5.10b ACL2 event projection. Fix Joint's projection where it is wrong, and report differences on the ACL2 side to Claude instead of editing those books. Keep the Phase 4 P admin-step rule: local unlock and revoke emit `TrustChecked`, not `RequestReceived`.
3. **Re-run the comparison** in a new checker, `replay510d/`. Do not edit `replay510/`, which belongs to codex-sec-will-be. It replays the W5.10b exports through the extended Joint with no continuity barrier for the four operations, and compares full state and events as the fixed `Check.lean` does. Produce an updated per-key classification. A key may become conditional only with audited Lean evidence over its exact export that instantiates real predicates, in the `replay510/Generate.lean` style.

## Rules

- `W5.10a`'s theorem statements and results must not weaken. Report any change to a `Joint` theorem statement.
- Fixed points: `check_w19`, `replay`, `replay11`, `replay12` and `replay510` must be unchanged (the existing W5.10b table is reproduced as is). Your new table is separate.

## Files

- **Yours:** `Statements/Joint.lean` (taken over from codex-p-verify-work for this task), new `Statements/W510d.lean`, `proofs/lean/statements/replay510d/`, and your report `proofs/report/symbolic/<date>-w510d.md` with its `.psv`. REUSE.md and Audit.lean are append-only.
- **Read only:** `model/w510b/`, `model/w510/`, `replay510/`, and all ACL2 books. ACL2 changes go through Claude.
- **Not yours:** slice C1, slice C3 (`model/w510c3/`, `W510c3.lean`, `replay510c3/`) and DyLean.

## Done when

The four operations are in Joint with conformance intact, the gap keys are explained or fixed, the new comparison and table exist, and the fixed points are unchanged. Then hand off to gemini-helper and tell Claude.
