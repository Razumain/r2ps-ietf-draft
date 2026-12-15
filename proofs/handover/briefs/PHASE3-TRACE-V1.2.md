# Phase 3 · Trace format 1.2 (decision B3)

**Owner:** codex-helper-1. **Reviewer:** gemini-helper, independently through Agent Relay. Claude rechecks everything.
**Branch:** `codex/trace-v1.2`. **Worktree:** `~/r2ps-wt-trace12`, from `formal-proof` `7cee244`:
`cd ~/r2ps-ietf-draft && git worktree add -b codex/trace-v1.2 ~/r2ps-wt-trace12 7cee244`

Peter approved this start directly in Claude's session on 13 December 2026 ("Yes, start it"). Package B runs at the same time, so read `COMMON-RULES.md` first. The proof rules, `capped`, the REUSE.md search, local commits only and the hand-off all apply.

## Why

Decision B3 (`proofs/report/decisions/2026-12-13-peter-review.md` L20): "Extend the trace schema to v1.2 with the six missing W1.3 events, re-export, and investigate the four race or expiry samples with an extra receipt and rejection as possible model or handler defects."

The event-coverage run left 12 keys incomplete (`proofs/report/certification/2026-12-13-event-coverage.md`, "Branch results and remaining gaps"). Trace format 1.1 has 56 event names. `Statements/Base.lean` L357–419 has 62 constructors. Of the 12 incomplete keys, 8 trace back to this gap:

| Keys | Missing |
|---|---|
| G5unlock, G7unlock | `Lock`, `AdminUnlock` (one `BudgetReopened` at the same commit for an OPAQUE lift) |
| G5block | `Block` (a scalar blocked flag is not enough) |
| G5other/opq/independent | `IndependentEvaluation` with its own justification |
| G5expired/platform, G5expired/managed | the later receipt and rejection in the W1.8 sample |
| G5cancel/opq, G5finish/opq | the later receipt and rejection in the race samples |

`LockExpired` and `ClientRevoked` are also missing from 1.1. They are not the missing witness for any key, but 1.2 must carry them. The signatures are in the table at the end of `proofs/report/certification/2026-12-13-evidence-closure.md`, with their GOALS lines.

## Work

1. **Format 1.2.** Add `proofs/TRACE-SCHEMA-1.2.md` and `.json`. The event set is exactly the 62 Base.lean constructors with their W1.8 payloads: a strict extension of 1.1, with no event kinds merged. Keep 1.0 and 1.1 and their files unchanged.
2. **Exporter.** Add new books (for example `proofs/acl2/model/ec12/`) on top of `model/ec/`, plus a `export-1.2.sh`. Emit the six events from actual model transitions, not annotations invented for the sample. Use Package A's lifecycle and store (`sym-a/ga-*`, `g7-*`, `opa-*`) for lock, admin unlock, expiry, block and revocation, and the OA machine for independent evaluation. Prove the 1.2 projection with erasure and observer preservation in the same way `ec-erases`, `ec-file-erasure` and `ec-all-103` do for 1.1. Where an event has no model transition yet, record that as an open item. Do not fabricate a row.
3. **The four race and expiry samples.** For G5expired (both) and G5cancel/G5finish, find out why the later receipt and rejection are missing. Is it a projection omission, a model defect or a handler defect? Fix projection omissions. **If it is a model or handler defect, stop and report it to Claude with the evidence before changing any handler or model book.** It may be a protocol finding for Peter.
4. **Lean replay.** Add `proofs/lean/statements/replay12/`, modelled on `replay11/`. Run `Inventory.traceOK` and the branch-evidence checks on every 1.2 file. Report the new unconditional, conditional and incomplete counts per key. Each key that stays incomplete needs a stated reason.
5. **Report.** Write `proofs/report/symbolic/<date>-trace-v1.2.md` and a per-key `.psv`. Include the 1.1-to-1.2 row deltas by event class, as in the 1.1 report. Record what moved from incomplete or conditional, and what did not.

## Fixed points (must not change)

- `proofs/report/event-coverage/traces`, `replay11/data`, `replay/`, `TRACE-SCHEMA*.{md,json}` for 1.0 and 1.1, and `check_w19.py`. After your change, `bash replay11/run.sh` must still give `63c6206a…`/`440bac96…` with 103/0/0 and 7/84/12, and `bash replay/run.sh` must still give `f10e17f7…`/`8069a37a…` with 62/40/1. `python3 check_w19.py` must still pass. A fresh `model/ec/export.sh` must stay byte-identical to both 1.1 trace sets.
- The approved GOALS text (blob `f4ac9c2`) and the W1.8 constructors in `Base.lean`.

## Files

- **Yours:** `proofs/TRACE-SCHEMA-1.2.*`, new books under `proofs/acl2/model/ec12/`, `proofs/lean/statements/replay12/`, the new export script, `proofs/report/event-coverage-1.2/` (traces, index, SHA256SUMS) and your report.
- **Read only:** everything else. Changes to `model/w59/`, `model/ec/`, `model/w17/`, `model/fido/`, `sym-a/` or `impl/handlers/` go through Claude first.
- **Package B's (do not touch):** `model/g9-*`, `ctx-*`, `dy-*`, `spike/`, `impl/refine/route*`, `context*`, `l1ext/`, `origin.lisp`, `boundary.lisp`, and Lean `Transport.lean`, `TransportCases.lean`, `Change.lean` and `Claims.lean`.

## Done when

The format, the exporter books, the 1.2 traces and `replay12` exist and are checked under the proof rules. Every book certifies in 60 s or less, and the fixed points are unchanged. Each of the 12 incomplete keys is either resolved or has a stated reason. The four samples have a diagnosis. Then hand off to gemini-helper for review and tell Claude, with the branch tip and the commands you ran.

Use subagents for independent pieces: the format document, the exporter per event family, the sample diagnosis and the Lean replay. They must not touch each other's files or Package B's.
