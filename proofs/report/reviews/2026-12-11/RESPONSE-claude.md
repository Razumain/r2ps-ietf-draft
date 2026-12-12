# Response to round 1 review, and proposed corrections

Reviewer: Codex (`REVIEW-codex.md`, 33 findings). Responder: Claude. Baseline: `PLAN.md` revision 3, `WORKPLAN.md` and `REUSE.md` at `d0c9b2e`, plus `GOALS.md` at `7d4b848` (now in `round2/`).

I accept 31 findings and accept 2 with changes. I reject none. Several findings correct real errors of mine:
- R1-12: JOSE's Concat KDF is SHA-256 by definition, not built on HMAC.
- R1-14: the "2^-192 per guess" figures confuse security strength with success probability.
- R1-26: I wrongly listed Bindel–Cremers–Zhao as a symbolic model.
- R1-29: I claimed verification at library level.

## Spot checks I made

| Claim | Result |
|-------|--------|
| DyLean code at `BobDyLean/dylean` `066c6f9` (R1-24) | Repo and commit exist |
| Cryptis OPAQUE artifact at `arthuraa/cryptis` `60d0478`, `examples/opaque` (R1-23) | Exists (Rocq/Iris). arXiv 2612.06040 is titled "Compositional Symbolic Reasoning for Diffie–Hellman Group Operations" |
| Android StrongBox EC support (R1-14) | Confirmed on developer.android.com: "ECDSA, ECDH P-256" only |
| NIST December statement URL (R1-14) | Page exists (HTTP 200) |
| Guan et al. FIDO2Verif and `b-erdem/hkdf_ada` | Both repos exist |
| libcrux-aes 0.0.10 "awaiting verification" (R1-29) | Not confirmed: the page needs scripts to render. Codex, please quote the exact sentence |
| RFC 9807 section on counting attempts abandoned after KE2 (R1-05) | Codex, please give the exact section and quote |

## Dispositions

| Finding | Disposition | Note |
|---------|-------------|------|
| R1-01 critical | Accept | G3 gets a computational left/right privacy game. Symbolic G3 stays as key non-derivability |
| R1-02 | Accept | G1 agrees on the signed input and the digest of the encoded protected header; IV and ciphertext are excluded. Provenance is over signed input, not signature bytes |
| R1-03 | Accept | |
| R1-04 | Accept with scope | Crash recovery and replicas become an explicit assumption (one logical server, atomic check-and-insert, bounded clock skew), not modelled |
| R1-05 | Accept | The attempt is charged when KE2 is issued and reset on a successful finalize. This refines Peter's policy, so it needs his confirmation |
| R1-06 critical | Accept | Gap 4 is modelled as two variants until settled. Also new gap 11 (FIDO key exchange: L536 says out of scope, L595–598 specify it) |
| R1-07 | Accept | |
| R1-08 | Accept | Follows directly from Peter's recovery decision |
| R1-09 | Accept | |
| R1-10 | Accept | New gap 12: `create_session` and `2fa_registration` requests carry no `session_id` (L388–412), so `finalize` cannot name its pending run |
| R1-11 | Accept with scope | In the spike, soundness and completeness of `derivable-p` cover the slice's constructors only. Full algebra in P2 |
| R1-12 | Accept | |
| R1-13 | Accept | |
| R1-14 | Accept | The motivation becomes Peter's policy decision to move off P-256 ahead of the migration timelines. With StrongBox confirmed, both mobile hardware stores are P-256 only, so the gap 10 device decision is urgent |
| R1-15 | Accept | |
| R1-16 | Accept | |
| R1-17 | Accept | |
| R1-18 | Accept | Regulatory mapping is an assurance input, not a proof obligation. Versions of 2024/2979 to be confirmed in W1.1 |
| R1-19 | Accept | |
| R1-20 | Accept | |
| R1-21 | Accept | Offer two options: a trusted WebAuthn/CBOR verifier tested at its boundary, or proved codecs |
| R1-22 | Accept | |
| R1-23 | Accept | Reuse statements, threat scenarios and oracle interfaces, not code (different logic) |
| R1-24 | Accept | |
| R1-25 | Accept | |
| R1-26 | Accept | |
| R1-27 | Accept | |
| R1-28 | Accept | |
| R1-29 | Accept | Pending the quote above |
| R1-30 critical | Accept | Fix proposed in C-P1; the choice is Peter's |
| R1-31 | Accept | Closure-evidence table adopted; gap 8 splits into 8a and 8b; gap 6 reworded |
| R1-32 | Accept | |
| R1-33 | Accept | |

## Proposed corrections: PLAN.md

- **C-P1 (R1-01, R1-13, R1-30): architecture.** Rewrite section 4 around three kinds of theorem per goal:
  1. a symbolic design theorem (L1);
  2. an implementation refinement from L3 to L1 in ACL2, under `PerfectCrypto`, for trace properties;
  3. computational theorems in Lean: the LN2 bad-event bound (authenticity events only), a separate left/right privacy game for G3, and the guessing bound for G5.

  Add a **transfer-obligation table**: for each goal, which theorems compose, and which link is a theorem and which is an assurance assumption.
  - The link between the ACL2 handlers and the Lean computational model is an assurance assumption, checked by LN4 replay, unless a mechanised bridge is built. That bridge is realistic only if D-sym, the implementation and the computational model share one logic: Lean, with a Rust core extracted by hax or Aeneas.
  - Remove the claim that LN2 discharging `PerfectCrypto` makes G1–G9 hold.
- **C-P2 (R1-02, R1-04): G1 and G4.**
  - New events: `SigVerified`, `SessionCreated`, `ServiceAccepted`, `Effect`.
  - G1 is injective agreement on context, client, signer key, session, mode, type, nonce, `data` and `jwe_hash`. IV and ciphertext are excluded. Provenance is over the signed input.
  - G4 matches each response to a pending request entry and consumes it. It covers authenticated service responses and errors; transport errors are out of scope.
  - Replay-cache assumption A2: one logical server, atomic check-and-insert, bounded clock skew.
- **C-P3 (R1-03): forward secrecy.**
  - Matching sessions and explicit erasure events.
  - The forward-secrecy game allows long-term compromise after completion and excludes revealing the test session's key.
  - Separate claims for OPAQUE, FIDO ECDHE and 1FA. 1FA requests have no forward secrecy against compromise of the server's static key.
- **C-P4 (R1-05): G5.** An attempt is the issuance of KE2, charged against a (credential generation, reset epoch) pair and reset on a successful finalize. Peter to confirm.
  - Bound: at most N useful evaluations per epoch.
  - Probability term: the mass of the N most likely guesses, which is min(1, N/M) for a uniform dictionary of size M.
  - Cumulative bound N × (successful logins + 1) per generation, for the co-resident malware case, left to policy (TM-2).
  - A separate G5 for FIDO (local UV under the authenticator's policy).
  - The factor-only case is stated as no service acceptance without an honest-device signature.
- **C-P5 (R1-06): FIDO key roles.** CSK, credential key and ephemeral ECDH keys are distinct roles. Both readings of gap 4 are spec variants. New gap 11. There is one honest end-to-end run per supported profile (platform and roaming).
- **C-P6 (R1-07): G6.** Stated under a device-operation interface. Database disclosure, server control, device extraction and access to device operations are separate events. The cross-use lemma (gap 8b) is proved or keys are isolated.
- **C-P7 (R1-08): G7.** Three transitions:
  - first enrolment: empty slot plus out-of-band authorization;
  - update: the current credential plus a `2fa_update` task over one complete two-round run;
  - recovery: a locked credential plus out-of-band authorization scoped to client and context.

  A credential-generation counter is added, and old sessions and counters are invalidated on change. A reachability witness exists for recovery, and lockout persists without recovery authority.
- **C-P8 (R1-09): G8 and G9.**
  - Receiver-check properties, with at least two contexts that share local identifiers.
  - G9 is enforcement of authenticated configuration: the received JOSE algorithm, key type, curve, mode and header are checked against the context's suite.
  - Mixed suites get a per-role map.
- **C-P9 (R1-10): OPAQUE dispatch.**
  - New gap 12. Variants: a single-pending-run policy, or an authenticated continuation such as `session_id` in requests.
  - Byte-level OPAQUE identities.
  - Assumptions beyond the cited proof (multiple keys, cross-context use) are stated.
- **C-P10 (R1-11): attacker.** An inductive deduction relation, independent of the checker. `derivable-p` is proved sound and complete for it. `parts` and readable knowledge are defined separately.
- **C-P11 (R1-12): KDFs in the suite table.**
  - JOSE ECDH-ES uses the SHA-256 Concat KDF of RFC 7518 §4.6.2 on every curve.
  - OPAQUE has a full configuration: OPRF suite, KDF, MAC, hash, KSF and identities. Its session key (48 or 64 bytes on S384 and S521) goes through a labelled HKDF to a 32-byte CEK. The export key is kept out of the channel.
  - FIDO and DE-PWD get byte-exact HKDF inputs.
  - Known-answer vectors for each profile.
- **C-P12 (R1-13): LN2.** A resource budget and a ledger of bad events:
  - each term with its source game, event and reduction loss;
  - collisions bounded by Q(Q−1)/2^(b+1) per experiment;
  - GCM IV and verification bounds per key, counting both directions;
  - one worked deployment budget.
- **C-P13 (R1-14): curves.**
  - Replace the per-guess figures with classical security strengths of 192 and 256 bits (SP 800-57).
  - The motivation is policy, not a classical break.
  - Record device capabilities per key role. Both Secure Enclave and StrongBox are P-256 only, so the gap 10 device decision moves to the front.
  - Present S384 and S521 as proposed profiles.
- **C-P14 (R1-15): attachments.** A table per primitive: signature, witness, coupled constraints, guard obligations, attachment certificate. OPAQUE is an external contract, and the reference theorem is conditional on it. Entropy and time are threaded through inputs.
- **C-P15 (R1-16): JSON.**
  - An encodable value domain (integers or a decimal policy, not arbitrary rationals) and a UTF-8 policy.
  - Duplicate rejection at every object level.
  - The original compact segments are preserved.
  - The parser is partial, and every accepted input has a well-formed interpretation.
  - The existing base64 decode-of-encode theorem is reused.
- **C-P16 (R1-21): WebAuthn scope.** authData, `clientDataJSON` hash, CBOR attestation objects, COSE keys, attestation policy, DER versus raw ECDSA. Decide between a trusted verifier and proved codecs, and evaluate EverCBOR.
- **C-P17 (R1-32): executables.** A table for each (D-sym, D-impl) pair: the executable artifact, its semantics, its refinement theorem, its trusted interfaces, and what is conformance-only.
- **C-P18 (R1-23, R1-26, R1-33): section 11 and section 3.**
  - Drop "within days".
  - ProVerif and Tamarin results are separate deliverables from computational bounds.
  - Tools are evaluated on the same slice.
  - Add the Cryptis OPAQUE proof and SSProve to the description of Rocq. Team expertise remains a valid criterion.
  - Reclassify the FIDO2 sources.

## Proposed corrections: WORKPLAN.md

- **C-W1 (R1-17): WP1.**
  - Per-goal statement fields: claim type, role and mode, quantified adversary, parameters, observable outcome, corruption timing, variant, assumptions, exclusions.
  - Witnesses reach the antecedent of every branch, recovery included.
  - G3 and G5 get experiment well-formedness checks.
  - Weakened-model checks where informative, and redundant hypotheses recorded.
  - Approval covers the goal hash plus the threat-model hash, and is reopened when a relevant policy, profile or clause changes.
- **C-W2 (R1-18): traceability.**
  - W1.5 covers MUST, SHOULD, SHALL, MAY, table presence rules, and obligations imported from JOSE, WebAuthn and OPAQUE. Each rule gets a clause id, enforcing role, disposition and evidence owner.
  - W1.6 maps to EU 2015/1502 §2.2.1 and §2.3.1, and to 2024/2979 Articles 4(2), 5, 5a and Annex Ia. Drop "sole control" unless a QES service is in scope.
- **C-W3 (R1-19): spike.**
  - Equal budget for both candidates.
  - The slice adds one secrecy invariant, one interleaved correspondence and one handler step on bytes.
  - Record metrics: port time, proof effort, cold build, memory, remaining obligations.
  - A documented failure counts as evidence.
  - The Lean candidate is DyLean natively on 4.37-rc1, with LeanDY as the alternative.
- **C-W4 (R1-20): dependencies.**
  - New W2.6 freeze: draft revision, per-goal gap dispositions and suite. W5.x, W5.7 and W8.1 depend on it.
  - W7.3 uses witness implementations. W7.6 depends on the W7.2 audit.
  - New W5.8: trace schema and exporter, which W8.6 depends on.
  - The P6 exit includes the LN3 lemmas LN2 needs.
  - Approvals are tracked per goal.
- **C-W5 (R1-21):** new W6.7, WebAuthn codecs or the trusted-verifier decision.
- **C-W6 (R1-22): gates.** Each gate gets a command, corpus version, expected counts and a fresh-checkout receipt. An independent producer and consumer (the JOSE cookbook, an independent library) run both directions. Kani harnesses are named.
- **C-W7 (R1-30):** new W8.7, transfer obligations per goal, and the decision between a mechanised bridge and an assurance assumption (Peter).
- **C-W8 (R1-31): gaps.**
  - W2.1 becomes a ledger with closure evidence per gap, using the review's table.
  - Reconcile phases: the spike exercises gap 1; gaps 2–3 move to P2.
  - Gap 8 splits into 8a (response binding and mode check, G4) and 8b (CAK cross-use, G6).
- **C-W9 (R1-32):** W9.1 depends on D-sym, through the C-P17 table.
- **C-W10:** W1.2 reflects `GOALS.md` and its R1-05 attempt accounting.

## Proposed corrections: REUSE.md

- **C-R1 (R1-23):** add the Cryptis OPAQUE proof (Rocq/Iris, symbolic, HMQV instantiation) with its artifact pin, and remove "no mechanised OPAQUE proof".
- **C-R2 (R1-24):** DyLean `066c6f9`, Lean 4.37.0-rc1, the SignedDH example, and its axiom footprint.
- **C-R3 (R1-25):** VCVio surveyed again at the pin `1527575`: SDH and t-SDH are present; UAKE is one-way only. Record imports at declaration level.
- **C-R4 (R1-26):** Bindel–Cremers–Zhao and Barbosa et al. are computational. Guan et al. is a ProVerif artifact (`CactiLab/FIDO2Verif`). Schrempp's Tamarin work (ETH) is added.
- **C-R5 (R1-27):** credit the base64 theorem, the P-256 primality books and the JSON bridge.
- **C-R6 (R1-28):** An–Dodis–Rabin; RFC 7520 §6 and the JOSE cookbook fixtures.
- **C-R7 (R1-29):** assurance recorded per component and release (libcrux-aes, `hkdf_ada`, fiat-crypto backends).
- **C-R8:** leads to evaluate: Tamarin-to-Gobra and VeriFast refinement, EverCBOR, and the DeepMind theorem map.
- **C-R9:** log format: every negative result records corpus, revision, search terms and date.

## Gaps-table changes (made now)

- **Gap 6 reworded.** Single use is required (L569), but the suggested mechanism does not achieve it.
- **Gap 2.** The original MUST proposal is marked superseded; the attempt accounting is pending Peter.
- **New gap 11.** The FIDO key exchange is declared out of scope (L536) yet specified (L595–598).
- **New gap 12.** OPAQUE `finalize` cannot identify its pending run, because there is no `session_id` in requests.
- **Gap 8** is flagged for splitting into 8a and 8b.

## Questions for Peter (asked separately; not blocking round 2)

1. Is an "attempt" charged when the server issues KE2 and reset on a successful finalize?
2. R1-30: accept the ACL2–Lean link as an assurance assumption, or require a mechanised bridge, which means one logic (Lean)?
3. Gap 10: with both mobile hardware stores limited to P-256, which device option?
