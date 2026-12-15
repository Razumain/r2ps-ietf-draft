# Package B · Received messages, modes, roles and contexts (G1, G2, G8, G9)

**Owner:** codex-sec-will-be. **Branch:** `codex/sym-b`. **Worktree:** `~/r2ps-wt-sym-b`. Read `COMMON-RULES.md` first. This package continues your W1.9 fix (3).

## Exclusive files

- ACL2: `proofs/acl2/model/g9-*`, `ctx-*`, `dy-*`, `proofs/acl2/spike/`, `proofs/acl2/impl/refine/route*`, `context*`, `l1ext/`, `origin.lisp`, `boundary.lisp`.
- Lean: `proofs/lean/statements/Statements/Transport.lean`, `TransportCases.lean`, `Change.lean` (all of it; coordinate G7 edits from package A through Claude), `Claims.lean`.
- New books under `proofs/acl2/model/sym-b/`.

## Work

1. **G2 (L690–703).** Prove that each dispatch and acceptance uses one decode of one authenticated receipt and the trusted mode-map version in force (`AuthenticatedAt`, `DecisionOK`). Carry this through L1 (`sp-g2-slice`) and L3 `route-*`. Cover the forbidden-mode and unknown-type non-dispatch cases.
2. **G9 (L840–849).** Prove complete coverage of the required roles: the stage roles are derived from the independently interpreted exchange and the trusted role map, and an omitted check never shrinks the set. Cover strong rejection with one-shot completion (`g9-each-success`, `g9-no-downgrade` and onward).
3. **G8 (L828–839).** Prove full state isolation (G8b) over the derived affected sets (`EffectChecks`), and lookups bound to the namespace (G8a), including interleavings (`cx-g8a-receipt`, `cx-g8b`, `cx-interleave` and onward).
4. **G1 (L670–689).** Concurrent and repeated service cycles. Keep a cause-ordered link from receipt to checks to replay insertion to a single acceptance, including deferred decisions. G1a's key-wide cutoff (decision G1a B) stays. G1b rests on server integrity.
5. **Open items from fix (3).** Independent receipt decoding, the final-acceptance link for SessionCreated and GenerationChange, actual lookup, write and processing logs, and trusted role selection. Prove each or keep it as an explicit premise with a reason.

## Done when

The items above are proved, or each is recorded as an explicit open obligation with the reason. The checks pass, and the report is `proofs/report/symbolic/<date>-package-b.md`.
