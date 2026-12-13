# Per-run OPRF identifiers in the ACL2 model (decision 18a) · 13 December 2026

Peter asked for this change on 13 December 2026. It implements his 18a preference, which is still pending agreement with Stefan: a fresh OPRF identifier for each registration or update evaluation run, including concurrent runs for the same generation. The branch is `claude/per-run-ids`, taken from `formal-proof` at `9cc3c0d`. It is not merged.

## Changes

**OPAQUE accounting model.**
- **Subject state.** `model/opa-domain.lisp` gives the installed subject a seventh field, the run that installed the generation (NIL for a provisioned initial record).
- **Identifier.** `oa-id` and `oa-key` now include that run.
- **Replacement and evaluation.** `oa-replacement` takes the run, and `oa-reg-eval` evaluates under the identifier of its own run.
- **New theorem.** `oa-run-separated`: two distinct runs never evaluate under the same identifier.
- **Strengthened theorems.**
  - `oa-identifier-injective` now also recovers the run.
  - `oa-finalization-bound` records that the installed run is the finalized run.

**Registration offers.** In `model/opa-interface.lisp`:
- The single-offer rule is replaced. Any number of distinct runs may be pending, a run may not be offered twice, and finalization must match the offer of its own run (`oa-offer s run tr`).
- `oa-generation-separated`, `oa-registration-independent`, `oa-output-cases` and `oa-commit-replaces` are unchanged in statement and still certify.

**Witness.** `model/opa-witness.lisp` now has two concurrent runs, `:r` and `:r2`. It shows that finalizing `:r` installs `:r`'s key, that `:r2` evaluated under a different identifier, and that offering `:r` twice is rejected.

**Export layers.** `model/w17/account.lisp`, `model/w59/witnesses.lisp` and `model/w59/account.lisp` are updated to the new signatures, with run `:new0`.

**G7 credential-change model.** `model/g7-domain.lisp` gains the theorem `g7-offer-run-separated`: distinct runs never share an evaluation offer.
- **No structural change needed.** The G7 offer was already scoped by the pair (next-generation label, run). The L3 install view pairs the logical label with the handler's actual per-run identifier (`:new-gen`).
- **Why the label is kept.** `g7-id` stays the label of the installed generation. Changing it would affect the 134 refinement books with no change to any G7 conclusion.

## Checks

- **ACL2.** All 517 books certified at `~/r2ps-wt-perrun` with `cert.pl -j 16`: exit 0, 127 s, slowest book 29.6 s. No `skip-proofs`, `defaxiom` or `defttag`.
- **Traces.** A fresh W5.9 export (`model/ec/export.sh`) passes all 103 traces. They are byte-identical to `report/event-coverage/traces` and to `lean/statements/replay11/data/traces`, so the Lean replay inputs do not change.

## Open

- **Certification.** The certificates in this branch embed the worktree path. Merging into `formal-proof` needs recertification at the canonical path and a refreshed `MANIFEST.sha256`.
- **Statement text.** GOALS still describes 18a as an open obligation for the models (`codex/w1.2` at `e96dcb9`, G5 L1 scope). After the merge, that sentence can cite this change.
