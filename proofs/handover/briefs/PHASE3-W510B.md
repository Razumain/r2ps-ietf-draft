# Phase 3 · W5.10b · Generated histories and composed goals for the 178 cases

**Owner:** codex-sec-will-be. **Reviewer:** gemini-helper. Claude rechecks.
**Branch:** `codex/w510b`, from the trial integration `integrate/symbolic-run` `8b5c279`. That commit is `formal-proof` plus Package B (`9ad2c7b`), trace 1.2 (`ae42e4c`) and W5.10a (`51a25aa`).

The worktree is created for you: `~/r2ps-wt-w510b`. All three inputs are still under review. If a review changes one of them, Claude tells you and you merge the fixed branch in.

This is part of the unattended symbolic run Peter authorized ("keep doing symbolic proof work until it is all done"). `COMMON-RULES.md` applies. **Review findings on Package B take priority.** Fix them on `codex/sym-b` first.

## Goal

GOALS L1246 (non-vacuity), L1250–1270 (portable input contract and shared inputs) and L1368–1370 (joint obligations and controls). Also the "W5.10b" section of `proofs/report/symbolic/2026-12-13-w510a.md`.

1. **Histories.** For each of the 178 case keys, generate the history from an admissible initial state under the single W5.10a candidate instance (`model/w510/`). Use the model's actual constructors: send, route and wire receipt (receipt takes only route and wire), parse, key selection, verification and the handler and state transitions. Never insert the expected event as a premise.
2. **Preconditions and prefixes.** On that execution, show the branch's antecedent true at an identified position and its conclusion holding there. For universal prefix properties, check every prefix and exhibit a nonempty relevant event set. For rejections, record an actual receipt and a completed decision. For games, show a legal test selection and both reachable worlds.
3. **Effects.** Check scoped references, schedules, erasures and the ordering of independent effects, including timeout delivery.
4. **Composition.** Compose the goal theorems (Packages A, B and C, the W1.9 fixes, W5.10a) over this instance. State per key which theorems apply and which external premises remain.
5. **Cross-prover comparison.** Export the generated histories in trace format 1.2 and replay them in Lean (`replay12` style). Compare the ACL2 and Lean projections modulo one consistent renaming of fresh atoms, preserving aliasing and allocation order. Do not compare signature randomness.
6. **Controls and variants.** Keep the three W5.10a controls separate from the 178 keys. AUTO, DOWN and OTHER stay separate variants. A profile that is unavailable or undecided (18b, 22, 23) stays open and is never marked successful.

## Out of scope

Computational extensions, implementation correctness below the symbolic model, profile selection, and the external contracts (named as premises).

## Rules for this task

- Fixed points: `check_w19`, `replay11`, `replay`, `replay12`, and fresh `ec` and `ec12` exports must all be unchanged.
- No change to the approved GOALS text or the W1.8 constructors.
- A model or handler change goes through Claude. A case whose antecedent cannot be reached is reported with the evidence. It may be a protocol or statement finding for Peter.

## Files

- **Yours:** new books under `proofs/acl2/model/w510b/`; new `proofs/lean/statements/replay510/` and `Statements/W510b.lean`; your report `proofs/report/symbolic/<date>-w510b.md` with a per-key `.psv`. REUSE.md and Audit.lean are append-only, and add one import line to `Statements.lean`.
- **Read only:** everything else.
- **Running alongside, do not touch:**
  - Phase 4 H (codex-helper-1): `model/p4h/`, `impl/refine/p4h/`, `G5.lean`.
  - Phase 4 P (codex-p-verify-work): `model/p4p/`, `sym-c/`, `w510/`, `Privacy.lean`, `Joint.lean`, `Policy.lean`.

## Done when

Every key has a generated history with its verdict, or a stated reason it stays open. The controls pass, the fixed points are unchanged, and every book certifies in 60 s or less. Then hand off to gemini-helper and tell Claude the branch tip and the commands you ran. Use subagents per goal family (G1–G2, G3–G4, G5, G6–G7, G8–G9).
