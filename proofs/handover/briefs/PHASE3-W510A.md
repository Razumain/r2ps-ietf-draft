# Phase 3 · W5.10a · Joint policy conformance of one candidate instance

**Owner:** codex-p-verify-work. **Reviewer:** gemini-helper, independently through Agent Relay. Claude rechecks everything.
**Branch:** `codex/w510a`. **Worktree:** `~/r2ps-wt-w510a`, from `formal-proof` `4d910aa`:
`cd ~/r2ps-ietf-draft && git worktree add -b codex/w510a ~/r2ps-wt-w510a 4d910aa`

Peter told Claude directly on 13 December 2026 to keep doing symbolic proof work until it is all done, using the three Codex agents with gemini-helper as reviewer, and to run unattended. Read `COMMON-RULES.md` first: the proof rules, `capped`, the REUSE.md search, local commits only and the hand-off all apply. Package B (codex-sec-will-be) and trace format 1.2 (codex-helper-1) run at the same time.

## Why

W5.10 is the remaining joint obligation (WORKPLAN L134; GOALS L1246 and L1368). Every goal so far was proved under its own policy layers. Nothing yet shows that **one** policy instance satisfies all twelve clauses (PI-1 to PI-8, PI-F1, PI-O1 to PI-O3) on every applicable transition at once, including where decisions share records. The W5.10 audit (`proofs/report/certification/2026-12-13-w5.10-layers.md`) found that the accounting and challenge projections at `b26f0d5` do not certify the full combination. It also found that G7 was specialized to N=2, K=4. Package A has since lifted G7 through run-checked execution.

W5.10 is split in two:
- **W5.10a (this brief):** the candidate instance, joint conformance and the controls.
- **W5.10b (later, after Package B and trace 1.2):** the generated histories for the 178 case keys, reachability, all-prefix checks and the goal theorems composed over this instance.

## Work

1. **One candidate instance.** Define it once in ACL2 (new books under `proofs/acl2/model/w510/`) and mirror it in Lean. Use the GOALS baseline (L1266 item 3): the documented WSCA recommendations, test parameters `N=2, K=4, H=1`, `B(h)=min(4,2(h+1))`, one pending run per slot, explicit administrator authority, P1 and P4, and P2 and P3 as the provisional example choices. Include A8's separate three-attempts-per-window example. Instantiate both mechanisms (OPAQUE and FIDO2), the three optional features (O1 unlock, O2 revocation, O3 displacement) and the G3 fixed-shape service. Follow the witness matrix in `proofs/WSCA-POLICY.md` ("Candidate witness for the layered contract"). Use the per-run OPRF identifiers (18a) and per-slot serialization (30A) that are already in the model.
2. **Joint conformance.** Prove that this one instance satisfies each of the twelve clauses on every applicable transition of the combined model, including steps where decisions share a record or a commit. Reuse the existing per-layer discharges where they apply: `w510-interface-check` for constraints a to g, `policy/pkg9`, `policy/pkg10`, and Package A's `ga-step`/`ga-exec`. Add the missing ones. Report any clause that cannot be discharged as a separate missing obligation, with the reason. Never discharge a missing premise by implication alone.
3. **Lean.** Strengthen `Statements/Policy.lean` so that `Conforms` for this instance has no flag-guarded layers. `revocationLayer` and `displacementLayer` are still guarded by feature flags, which gemini-helper rated Low. Then prove `recommended_conformance` for the joint instance. Put any new definitions in a new `Statements/Joint.lean`. State the correspondence with the ACL2 instance explicitly.
4. **Controls (GOALS L1370).** Cover three cases:
   - the G2 positive mode case with an independently absent map entry;
   - G5 accounting with an ordinary closure that frees scheduling capacity at a fixed budget;
   - the G4 local case with an expired pending entry.
   
   Each must show an actual recorded rejection or unchanged accounting, as appropriate. Keep these separate from the 178 keys. Record the two redundancy candidates (A2 against PI-1, and PI-5 against PI-O1) with your finding. Distinguish a hypothesis one proof doesn't use from an interface requirement that still applies.
5. **Report.** Write `proofs/report/symbolic/<date>-w510a.md`, with a per-clause table: clause, transitions covered, theorem names in both provers, and the remaining obligation. State exactly what W5.10b still has to do.

## Rules for this task

- Do not change the approved GOALS text (blob `f4ac9c2`), `WSCA-POLICY.md` or the W1.8 constructors. If the twelve clauses cannot be met jointly as written, or the witness matrix is ambiguous, stop and report to Claude with the evidence. Claude records a provisional decision for Peter, and you continue on it.
- Fixed points: `check_w19.py`, `bash replay11/run.sh` (`63c6206a…`/`440bac96…`, 103/0/0, 7/84/12) and `bash replay/run.sh` (`f10e17f7…`/`8069a37a…`, 62/40/1) must be unchanged.
- Every new or changed ACL2 book certifies in 60 s or less.

## Files

- **Yours:** new books under `proofs/acl2/model/w510/`; `proofs/acl2/model/w510-layers.lisp` (only to extend the interface check); `Statements/Policy.lean`; the new `Statements/Joint.lean`; the `Statements.lean` import line; your report. Two append-only exceptions: a new W5.10a section in `proofs/REUSE.md`, and new `#print axioms` lines in `Statements/Audit.lean`.
- **Read only:** everything else. Changes to `policy/pkg9`, `policy/pkg10`, `sym-a/`, `g7*`, `opa-*` or `impl/handlers/` go through Claude first.
- **Not yours:**
  - Package B: `model/g9-*`, `ctx-*`, `dy-*`, `spike/`, `impl/refine/route*`, `context*`, `l1ext/`, `origin.lisp`, `boundary.lisp`, and Lean `Transport.lean`, `TransportCases.lean`, `Change.lean`, `Claims.lean`.
  - Trace 1.2: `TRACE-SCHEMA-1.2.*`, `model/ec12/`, `replay12/`, `report/event-coverage-1.2/`.

## Done when

The instance and joint conformance are proved under the proof rules, or each clause that cannot be discharged is recorded as a missing obligation with its reason. The controls pass, the fixed points are unchanged, and the report is written. Then hand off to gemini-helper for review and tell Claude, with the branch tip and the commands you ran.

Use subagents for independent pieces: the instance definition, clause families (accounting, challenge, sessions and services, optional features), the Lean mirror and the controls. They must not touch each other's files.
