# Phase 4 · P · Privacy producers and observer refinement

**Owner:** codex-p-verify-work. **Reviewer:** gemini-helper. Claude rechecks.
**Branch:** `codex/p4-privacy`, from your own `codex/w510a` `51a25aa` (it includes `formal-proof` `4d910aa`, Packages A and C). Worktree `~/r2ps-wt-p4p`:
`cd ~/r2ps-ietf-draft && git worktree add -b codex/p4-privacy ~/r2ps-wt-p4p 51a25aa`
Copy the Lean `.lake/packages` from `~/r2ps-ietf-draft/proofs/lean/statements/.lake/` as before. Tell Claude if you need the worktree provisioned instead.

This is part of the unattended symbolic run Peter authorized ("keep doing symbolic proof work until it is all done"). `COMMON-RULES.md` applies. **Review findings on W5.10a take priority.** Fix them on `codex/w510a` first, then merge that branch into this one.

## Goal

Close the symbolic privacy obligations left open by Package C (`proofs/report/symbolic/2026-12-13-package-c.md`, the "Open" paragraphs) and by W5.10a (the PI-8 row and PI-O3).

1. **PI-8 producers.** Show that every real service and PI-8 producer in the model satisfies the publication interface: timing, metadata, absence, retained state and role outputs.
2. **G3 projection.** Prove projection completeness, honest wrapping provenance, and joint ordering and deduction correspondence to `G3s`. Bind erasure tags to actual events, last use and completion.
3. **Observer refinement.** Relate W5.10a's limited policy observer (public outcome and schedule, session-end labels) to the G3 protocol view and actual retention.
4. **G4 client projection.** Project each real client to one continuous history, preserving owner, configuration, local disposition and occurrence identities, including simultaneous send and pending creation.
5. **PI-O3 and G6.** Displacement uses actual independent keys and authority in the symbolic model. Separate what is proved from the A6b erasure and key-independence contracts.

## Out of scope

- The external contracts (A3, A6b, A8), computational secrecy (G3p, G6b) and probability claims. Name the contracts as premises.
- Byte-level correctness.

## Rules for this task

- Fixed points: `check_w19`, `replay11` and `replay` are unchanged, and so are your W5.10a results.
- No change to the approved GOALS text or the W1.8 constructors.
- A model or handler change outside your files needs Claude first. A privacy violation in the model is reported with the evidence before any fix.

## Files

- **Yours:** new books under `proofs/acl2/model/p4p/`; `sym-c/` and `w510/` (your own earlier books, extend only); `Statements/Privacy.lean`, `Joint.lean` and `Policy.lean`; your report `proofs/report/symbolic/<date>-p4-privacy.md`. REUSE.md and Audit.lean are append-only.
- **Read only:** `compromise/`, `response/`, `mi-*`, `w46b/` and the rest. Changes there go through Claude.
- **Not yours:**
  - Package B: `model/g9-*`, `ctx-*`, `dy-*`, `spike/`, `impl/refine/route*`, `context*`, `l1ext/`, `origin.lisp`, `boundary.lisp`, and Lean `Transport.lean`, `TransportCases.lean`, `Change.lean`, `Claims.lean`.
  - Phase 4 H: `model/p4h/`, `impl/refine/p4h/`, `G5.lean`.

## Done when

Each item is proved, or recorded as an explicit open obligation with its reason. Every book certifies in 60 s or less and the fixed points are unchanged. Then hand off to gemini-helper and tell Claude the branch tip and the commands you ran. Use subagents per item.
