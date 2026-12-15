# Package C · Confidentiality, responses and device (G3 symbolic, G4, G6a)

**Owner:** codex-p-verify-work. **Branch:** `codex/sym-c`. **Worktree:** `~/r2ps-wt-sym-c`. Read `COMMON-RULES.md` first. From now on gemini-helper is the independent reviewer, so you can work as an author.

## Exclusive files

- ACL2: `proofs/acl2/model/compromise/`, `response/`, `mi-*`, `w46b/`, `fido/`, `proofs/acl2/impl/refine/reply*`, `managed/`, `local*`.
- Lean: `proofs/lean/statements/Statements/Privacy.lean`.
- New books under `proofs/acl2/model/sym-c/`.

## Work

1. **G3s and G3f, symbolic (L704–740).**
   - The observer projection must include everything actually disclosed: a known snapshot, traffic, prior retained results and later policy releases.
   - Use endpoint-specific erasure obligations for asymmetric 1FA cleanup.
   - Keep the combined OPAQUE branch exactly as at L730; it is not expanded.
   - Tie `opaqueWrap` to honest operations.
   - G3p stays deferred.
2. **G4 (L741–752).**
   - Request identity across delayed and duplicated deliveries.
   - Local pending entries must be globally unambiguous: carry the owner or use an injective encoding.
   - Keep local consumption, signed-content origin and historical request binding as separate claims.
3. **G6a (L779–805; decision 17).**
   - The generic role-separation contract theorem, with dedicated-key B as the reference instance.
   - The shared-CAK A instance keeps its extra obligations: typed-only outputs, one-way derivation, complete alias inventory, insider independence.
   - Keep the entitlement set independent of the derivability test.
   - G6b stays deferred.

## Done when

The items above are proved, or each is recorded as an explicit open obligation with the reason. The checks pass, and the report is `proofs/report/symbolic/<date>-package-c.md`.
