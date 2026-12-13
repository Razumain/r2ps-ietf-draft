# R2PS formal proof work plan

The tracker for [PLAN.md](PLAN.md), revision 4. Each item has an id, its dependencies, a done-when test, an owner and a status. Update the status in the same commit as the work, with the item id in the commit message.

- **Status values:** `todo`, `doing`, `blocked` (say on what), `done` (with the commit).
- **Owners:**
  - **Agent:** any coding agent.
  - **Peter:** an owner decision or approval.
  - **Stefan:** settled via Peter.
- **Gates (PLAN §1):**
  - No proof of a goal before its statement and threat-model hashes are approved (W1.9).
  - No proof task without a `REUSE.md` entry.
  - Every gate states its command, corpus version, expected counts or proof names, resource bounds and fresh-checkout receipt.

## Progress

| Work package | Phase | Items | Done |
|--------------|-------|-------|------|
| WP0 Setup and review | P0 | 5 | 5 |
| WP1 Security goals and threat model | P0b | 11 (W1.2 has 13 sub-tasks) | 1 done (W1.1). W1.2 in progress. W1.11 in review (all twelve policy clauses approved, W1.2h pending). |
| WP2 Gaps, profiles and freeze | P0b–P3 | 8 | 0 |
| WP3 D-sym spike | P1 | 4 | 0 |
| WP4 Full symbolic model | P2 | 9 | 0 |
| WP5 Symbolic proofs and contract | P3 | 10 | 0 |
| WP6 Wire format (L2) | P4 | 7 | 0 |
| WP7 Implementation (L3) | P5 | 6 | 0 |
| WP8 Lean computational proofs | P6 | 10 | 0 |
| WP9 Production implementation | P7 | 4 | 0 |

## WP0 Setup and review

| ID | Item | Depends | Done when | Owner | Status |
|----|------|---------|-----------|-------|--------|
| W0.1 | Clone the repo, branch `formal-proof`, disable push | none | Push URL disabled | Agent | done (e0a8a4d) |
| W0.2 | Plan revision 2 and first reuse survey | W0.1 | Committed | Agent | done (31e58e5) |
| W0.3 | Agent background and work plan | W0.2 | Committed | Agent | done (d0c9b2e) |
| W0.4 | Assurance target for the release | W0.3 | Recorded in PLAN §4.3 and §15 | Peter | done: (a) named correspondence assumptions first, (b) checked bridge if needed (2026-12-11) |
| W0.5 | Two review rounds with Codex, applied | W0.3 | Plan revision 4 committed | Agent | done (this commit) |

## WP1 Security goals and threat model (first)

| ID | Item | Depends | Done when | Owner | Status |
|----|------|---------|-----------|-------|--------|
| W1.1 | Reuse search for goal formulations: Cryptis OPAQUE statements and threat scenarios; Lowe's agreement hierarchy; Jacomme and Kremer on multi-factor authentication; RFC 9807 §9.2 and §10; Barbosa et al. and Bindel et al. notions; EU 2015/1502 Annex §2.2.1 and §2.3.1; EU 2024/2979 (consolidated) Articles 4(2), 5, 5a and Annex Ia | W0.5 | `REUSE.md` entry: sources, versions, what is adopted from each | Agent (Codex) | done: REUSE.md entry and proofs/report/reuse/W1.1-reuse.md |
| W1.2 | Threat model: parties, honest behaviour, network attacker, corruption and device events with timing, clock model, erasure, out of scope, assumptions A1–A3 and onward | W1.1 | `GOALS.md` §Threat model complete, every assumption numbered | Agent | In progress. Peter approved W1.2a–c and W1.2f–g. W1.2d–e and h–l are drafted for review with W1.11. W1.2m has a draft consistency review. Final hash and handover pending. |
| W1.3 | Define exact parameters for send and receive events separately, including `ClientSend`, `SigVerified`, `SessionCreated`, `ServiceAccepted`, `Effect`, `AttemptReserved`, `GenerationChange`, `Erase`, corruption and device events. Place `Lock`, `AdminUnlock`, `Block` and `ClientRevoked` in the applicable optional layers. Only goals citing those clauses use those events. | W1.2 | `GOALS.md` §Events; goals use only these | Agent | drafted for Peter’s review, no type-check claimed |
| W1.4 | Typed statements for G1–G9, each quantified over every policy meeting the policy interface (PLAN §5.6). Each gives claim type, role and mode, quantified adversary, parameters, observable outcome, corruption timing, variant, assumptions, exclusions, and the spec clauses relied on | W1.3 | `GOALS.md` §Goals complete | Agent | G1–G9 drafted for Peter’s review against draft W1.3. Open for Peter: how an active slot with a lost factor becomes eligible for recovery (REUSE.md W1.1 entry) |
| W1.5 | Trace every BCP 14 form (MUST, SHOULD, SHALL, MAY and their negations), conditional table rule, profile choice and imported JOSE, WebAuthn or OPAQUE obligation. Record the clause ID, enforcing role, evidence owner and disposition for each rule. Dispositions are goal, assumption, policy requirement, recommendation or not security-relevant. | W1.4 | Matrix in `GOALS.md`; unmapped rules become gaps | Agent | draft for Peter’s review. 104 keyword occurrences, 52 table rows, 75 other entries and 54 imported contracts. T1 and T2 require schema decisions |
| W1.6 | Map eIDAS and EUDI assurance inputs, including factor categories, authentication mechanism, attack potential and WSCA obligations. Map eIDAS high as an instance of the layered contract with its own parameter values. Include sole control (Article 26(c)) only if the service claims that signature property. | W1.4 | `GOALS.md` §eIDAS | Agent | drafted for Peter’s review |
| W1.7 | Define a witness reaching the antecedent of each branch, including recovery and update. Run lock, administrator unlock and block witnesses on the recommended instance. Check satisfiability by exhibiting a policy meeting all applicable interface clauses. Include a G3 setup reaching a challenge, the G5 accounting invariant and weakened-model checks where informative. Record redundant hypotheses. | W1.4, W1.11 | `GOALS.md` §Sanity includes branch witnesses and an interface satisfiability check. W5.10 supplies the certified proof. | Agent | witness specifications drafted for Peter’s review. Execution, joint satisfiability and certification pending |
| W1.8 | Type-check a small statement interface (types only, not a model) and validate the W1.7 witnesses and game setups on it, including the G2 receiver test, and type-check the policy interface with the recommended policy as an instance | W1.7, W1.11 | Interface builds; each witness and setup is checked | Agent | todo |
| W1.9 | Approval per goal, recording the goal hash and the threat-model hash, which covers the policy interface but not `WSCA-POLICY.md`; reopened when the interface, a profile or a relevant clause changes | W1.5, W1.6, W1.8, W1.11 | Hashes recorded in `GOALS.md` | Peter | todo |
| W1.10 | Sync the gaps table and the ledger with findings from W1.4–W1.6 | W1.5, W1.6 | Updated | Agent | draft reconciled to revision 36 for Peter’s review |
| W1.11 | Policy interface (PLAN §5.6). Refine the layered contract and draft candidate normative requirements in `GOALS.md` §Policy interface. Keep concrete recommendations in `proofs/WSCA-POLICY.md` and classify the W1.2 statements. | W1.2 | Every goal names the layers and PI items it uses. The recommended instance is stated as a witness. | Agent | Peter approved PI-1, PI-5 and PI-6 on 2026-12-12 and PI-7, PI-2, PI-3, PI-4, PI-F1, PI-O1, PI-O2, PI-O3 and PI-8 on 2026-12-13. On 2026-12-13 Peter approved separate, explicitly weaker G3 claims for additional deployment disclosures. PI-8 applies only to G3. W1.4 will formalize the confidentiality claims. W1.2h remains in review. |


### W1.2 sub-tasks

Scope decisions by Peter (2026-12-11):
1. Insider attackers are in scope: a legitimate client in the same context, and control of other contexts.
2. No TLS is assumed; R2PS's own protection carries all security.
3. Compliance tokens are out of scope. They are an optional input the server trusts by contract, and no goal depends on them.
4. Metadata privacy is out of scope.
5. Quantum attackers are out of scope until a post-quantum suite is specified.
6. Physical attacks on the secure element are modelled only as key extraction.

| ID | Sub-task | Produces in `GOALS.md` | Depends | Status |
|----|----------|------------------------|---------|--------|
| W1.2a | Parties and key inventory: user, client app, device key store, FIDO authenticator, R2PS server (WSCA) per context, HSM backend, out-of-band authority, administrator, configuration provider; keys per party and role (the per-role suite map) | §Parties | none | approved by Peter, 2026-12-12 |
| W1.2b | Honest behaviour per role: follows the spec variant, never stores the factor, fresh IVs, erasure on time, server checks; the user enters the PIN only into the genuine client | §Honest behaviour | W1.2a | approved by Peter, 2026-12-12 |
| W1.2c | Network and insider attacker: full Dolev–Yao control, no TLS; insider clients in the same context and attacker-controlled contexts (decisions 1–2) | §Attacker | W1.2a | approved by Peter, 2026-12-12 |
| W1.2d | Corruption and device events: device extraction, signing access, UV-gated operation, DE-PWD operation, factor leak, database leak, server control, session reveal, out-of-band authority compromise, administrator compromise; for each, what it reveals or grants and which goals it excludes | §Corruption | W1.2a, W1.1 | drafted for Peter’s review |
| W1.2e | Timing and adaptivity: static or adaptive; before, during or after a session; compromise after completion for forward secrecy; allowed corruptions per goal (feeds W1.4) | §Timing | W1.2d, W1.1 | drafted for Peter’s review |
| W1.2f | Clock model: `iat` windows, skew bound, session, token and reservation expiry; whose clock counts; client clock untrusted | §Clock | W1.2a | approved by Peter, 2026-12-12 |
| W1.2g | Erasure model: what each endpoint erases and when (ephemeral keys, CEK, session keys, OPAQUE state, reservations), as events | §Erasure | W1.2a | approved by Peter, 2026-12-12 |
| W1.2h | Protocol state and persistence, replay cache (A2), accounting interface (A1), credential generations and one logical server. Restart is outside scope. | §State | W1.2a | drafted for Peter’s review |
| W1.2i | Trust contracts and bootstrapping: context keys and configuration, out-of-band authorization issuance, administrator-unlock authentication; compliance tokens as an out-of-scope trusted input (decision 3) | §Trust contracts (A3) | W1.2a | drafted for Peter’s review |
| W1.2j | Document exclusions for availability and DoS, side channels, physical attacks beyond extraction, quantum attackers, metadata privacy and the compliance verifier (decisions 3–6). Keep the treatment of co-resident malware in `WSCA-POLICY.md` as recommendations outside the proved bound. | §Out of scope | none | drafted for Peter’s review |
| W1.2k | Number, justify, assign an owner to and identify the dependent goals for each assumption. Register policy layers and their applicability alongside A1–A7, including the A6 and A7 subdivisions. Record the proposed A8 local FIDO2 guarantee separately. Distinguish cryptographic from operational assumptions. | §Assumptions | W1.2b–W1.2j | drafted for Peter’s review |
| W1.2l | Evaluate stolen device, phished PIN, malware, database breach, server compromise, malicious insider client and compromised out-of-band channel against the applicable interface clauses. State which goals must hold for every conforming policy without fixing deployment values. Peter confirms the scenario table. | §Scenarios | W1.2d, W1.2e, W1.1 | drafted for Peter’s review |
| W1.2m | Consistency and handover: TM-1 to TM-3 updated; every event is used by some goal; Codex review; threat-model hash ready for W1.9 | Review record | W1.2a–W1.2l | drafted for Peter’s review (consistency only, final review, hash and handover pending) |

## WP2 Gaps, profiles and freeze

| ID | Item | Depends | Done when | Owner | Status |
|----|------|---------|-----------|-------|--------|
| W2.1 | `GAPS-LEDGER.md`: one current row per gap, with disposition (spec fix, assumption, "proof obligation assigned" or editorial), owner, closure evidence (PLAN §5.5) and goals; history kept separately; gap 8 split into 8a and 8b; gap 2 closes through the OPAQUE module of the policy interface (PI-2 to PI-4) | W1.5 | Ledger committed and matching the gaps table | Agent | draft for Peter’s review. 17 rows covering 1–16 with 8a and 8b. Live-table reconciliation pending |
| W2.2 | Fix text for each spec-fix gap, one local commit per gap | W2.1 | Commits on `formal-proof` | Agent | todo |
| W2.3 | Settle the fixes with Stefan | W2.2 | Ledger dispositions final | Peter, Stefan | todo |
| W2.4 | Reuse search: ES384 and ES512 support in FIDO2 authenticators; Apple and Google P-384 hardware status (Peter's report) | W0.5 | `REUSE.md` entry | Agent | todo |
| W2.5 | Gap 10 profile text: per-role suite map, full OPAQUE configuration, 32-byte CEK derivation, FIDO and DE-PWD HKDF inputs, known-answer vectors | W2.4, W2.7 | Spec commit and vectors | Agent, Peter | todo |
| W2.6 | Freeze: frozen draft revision, approved goal and threat-model hashes, the policy-interface revision (not the policy values), ledger dispositions, suite profile, model and event-interface revision | W1.9, W2.3, W2.5 | Freeze record with hashes; consumers pin it | Peter | todo |
| W2.7 | Gap 13 decision: the credential-identifier profile, plus the handling of registration evaluate on active or blocked slots | W2.1 | Decision recorded; spec commit | Peter, Stefan | todo |
| W2.8 | Policy requirements for the draft: the layered policy interface as normative requirements on WSCA policy ("a WSCA policy MUST …"), and the `WSCA-POLICY.md` recommendations, for *Security Considerations* or an appendix; one local commit | W1.11, W2.1 | Text committed; settled with Stefan in W2.3 | Agent, Peter | todo |

## WP3 D-sym spike (P1)

| ID | Item | Depends | Done when | Owner | Status |
|----|------|---------|-----------|-------|--------|
| W3.1 | Reuse check: reproduce DyLean natively on Lean 4.37-rc1; estimate the LeanDY port; search for Dolev–Yao work in ACL2. Equal budgets fixed for both candidates | W1.9 for G1, G2, G3 | `REUSE.md` entry with budgets | Agent | todo |
| W3.2 | ACL2 spike. The slice: 1FA and 2FA wrapping, OPAQUE `create_session` over the ideal aPAKE, one 2FA service. Within it:<br>- a deduction relation with a checker proved sound and complete for the slice;<br>- one secrecy invariant;<br>- one correspondence under interleaving;<br>- one handler step on received bytes;<br>- the gap 1 attack;<br>- the policy as a parameter: an `encapsulate` with the core and OPAQUE layers, and the recommended instance by functional instantiation | W3.1 | Certifies under the gate, or a documented failure | Agent | todo |
| W3.3 | The same slice in DyLean (LeanDY as fallback), with the policy layers as hypothesis structures and the recommended instance | W3.1 | Builds with a clean axiom audit, or a documented failure | Agent | todo |
| W3.4 | Report the metrics for both candidates (port time, proof effort, cold build, memory, assumptions, remaining obligations, uncovered rules, and how well each handles the policy parameter) and decide D-sym | W3.2, W3.3 | Decision in PLAN §4.4 | Peter | todo |

## WP4 Full symbolic model (P2)

| ID | Item | Depends | Done when | Owner | Status |
|----|------|---------|-----------|-------|--------|
| W4.1 | FIDO `create_session`: distinct key roles, gap 4 variants, relying-party checks; platform and roaming witnesses | W3.4 | Witnesses execute | Agent | todo |
| W4.2 | G7 transitions and commit rule (enrolment, update, recovery) for both mechanisms, and temporary unlock as optional clause PI-O1; tests for a retry and an old finalize in flight | W3.4 | Witnesses and negative tests execute | Agent | todo |
| W4.3 | Per-role suites, G9 receiver checks, two contexts sharing identifiers (G8) | W3.4, W2.5 | Witnesses execute | Agent | todo |
| W4.4 | Attempt accounting against the policy interface (PLAN §5.6), with the recommended policy (reservations, tallies N and K, epochs) as a witness instance, and the registration-evaluate interface (gap 13) | W3.4, W2.7, W4.9 | Invariant checks execute | Agent | todo |
| W4.5 | Closure evidence per ledger row: attack traces and witnesses | W4.1–W4.4, W4.9, W2.1 | Every open row has its evidence | Agent | todo |
| W4.6 | Run the W1.7 sanity specifications on the frozen model | W2.6, W4.5 | All pass on the freeze revision | Agent | todo |
| W4.7 | Full deduction relation for the selected algebra: terminating checker, soundness and completeness modulo equations, coverage table | W4.1–W4.4, W4.9 | Certified | Agent | todo |
| W4.8 | Optional ProVerif or Tamarin cross-check on the same slice, using published FIDO2 artifacts | W4.5 | Results and measured effort in `REUSE.md` | Agent | todo |
| W4.9 | OPAQUE interface model (PLAN §5.3):<br>- OPRF keys per server seed, credential identifier and generation, with both gap 13 variants;<br>- registration evaluate and finalize;<br>- login KE1, KE2 and KE3, with the client learning the outcome at KE2;<br>- records and seed leakage on `db-leak`;<br>- DE-PWD effective inputs through the CAK device operation;<br>- one tested candidate per useful evaluation under the active key | W3.4, W1.1 | Honest registration and login witnesses execute under both gap 13 variants; under draft-04, an executable trace shows uncounted registration evaluations under the active key (gap 13 evidence); under the generation-specific variant, the same trace is invalid | Agent | todo |

## WP5 Symbolic proofs and contract (P3)

All depend on W2.6, W4.6 and W4.7.

| ID | Item | Done when | Owner | Status |
|----|------|-----------|-------|--------|
| W5.1 | Regularity lemmas for long-term secrets | Certified | Agent | todo |
| W5.2 | G3 symbolic secrecy and forward secrecy (matching endpoints, erasure) | Certified | Agent | todo |
| W5.3 | G1 and G4 correspondences, including injectivity and pending-request consumption | Certified | Agent | todo |
| W5.4 | G2, G8, G9 receiver checks | Certified | Agent | todo |
| W5.5 | G7 commit rule | Certified | Agent | todo |
| W5.6 | G5 accounting invariant, covering every evaluation under the active key, generic in the policy budget B(h) | Certified | Agent | todo |
| W5.7 | G6 under the device-operation interface, with the CAK cross-use lemma (8b) | Certified | Agent | todo |
| W5.8 | `HANDLER-CONTRACT.md` from the freeze, with its hash pinned | Reviewed against the model | Agent | todo |
| W5.9 | Trace schema and L1 exporter (independent of L3) | Schema pinned; exporter runs | Agent | todo |
| W5.10 | The recommended policy (PLAN §7.4) meets the policy interface: discharge the layer constraints for it, and obtain the concrete G5 bound for N, K and H by instantiation. Each W5 theorem cites only the layers it uses | Certified | Agent | todo |

## WP6 Wire format, L2 (P4)

| ID | Item | Depends | Done when | Owner | Status |
|----|------|---------|-----------|-------|--------|
| W6.1 | Reuse evaluation: Kestrel `json`, `json-parser`, bridge, `std/strings/base64` | W5.8 | `REUSE.md` decision | Agent | partial: base64 reused in night-1 (`890d6b8`); JSON pending |
| W6.2 | Strict base64 and base64url | W6.1 | Certified | Agent | done (night-1, `890d6b8`): round trip, injectivity, canonical form, RFC 4648 vectors |
| W6.3 | JSON value domain, semantic equality, UTF-8, duplicate rejection | W6.1 | Certified | Agent | todo |
| W6.4 | Compact serialisation keeping the original segments; `jwe_hash` | W6.2, W6.3 | Certified | Agent | todo |
| W6.5 | `LP()` and transcripts | W6.2 | Certified | Agent | partial (night-1, `890d6b8`): `LP()` injectivity and unique parsing certified; transcripts pending |
| W6.6 | Partial parser, α and γ, defined post-state for every accepted or rejected input | W6.3–W6.5, W6.7 | Certified | Agent | todo |
| W6.7 | WebAuthn trust boundary: proved codecs, or a trusted verifier with attestation policy and boundary tests (evaluate EverCBOR) | W2.6 | Decision and contract recorded | Agent, Peter | todo |

## WP7 Implementation, L3 (P5)

| ID | Item | Depends | Done when | Owner | Status |
|----|------|---------|-----------|-------|--------|
| W7.1 | Crypto interfaces by suite, with the attachment-obligation table | W6.6 | Certified | Agent | todo |
| W7.2 | Attachments and external contracts (OPAQUE, the WebAuthn verifier if trusted), with certificates | W7.1, W6.7 | Each passes independent vectors; contracts recorded | Agent | partial (night-1, `890d6b8`): HMAC/HKDF SHA-2, P-384/P-521, AES-256-GCM, ES384/ES512, ECDH, Concat KDF, RFC 9380 hash-to-curve certified with vectors; to bind to W7.1 interfaces; OPAQUE and WebAuthn contracts pending |
| W7.3 | Handlers and state, with the policy as constrained functions (PLAN §5.6) and the recommended policy as one instance; witness implementations for development runs | W7.1 | End-to-end runs on bytes (development gate) | Agent | todo |
| W7.4 | Refinement under the PLAN §4.1 predicates | W7.3, WP5 | Certified | Agent | todo |
| W7.5 | Independent interop both ways at the claimed layer, vectors with expected accept, reject and post-state, and the concrete exporter | W7.2, W7.3, W5.9 | Passes with expected counts | Agent | todo |
| W7.6 | `TRUST.md`, audited against the actual attachment versions | W7.2, W7.4 | Audited | Agent | todo |

## WP8 Lean computational proofs (P6)

| ID | Item | Depends | Done when | Owner | Status |
|----|------|---------|-----------|-------|--------|
| W8.1 | Reuse audit at VCVio pin `1527575`, declaration by declaration | W2.6 | `REUSE.md` entry | Agent | todo |
| W8.2 | AEAD-with-associated-data game, and the DH assumption the reduction requires | W8.1 | Builds; clean audit | Agent | todo |
| W8.3 | LN1 model, with sampling laws and resource budget | W8.2 | Builds | Agent | todo |
| W8.4 | LN2 authenticity reduction, with a ledger of terms and one worked budget | W8.3, W8.5 | Proved | Agent | todo |
| W8.5 | LN3 lemmas: 1FA public-key and 2FA shared-key composition, aPAKE to channel, replay, nonce echo | W8.3 | Proved | Agent | todo |
| W8.6 | LN4 replay against the pinned schema, both exporters, the frozen contract and the expected post-states | W5.9, W7.5, W8.3 | Every regression trace replays | Agent | todo |
| W8.7 | Transfer record per goal: the theorem, or the named residual assumption (PLAN §4.2) | W8.4, W8.8, W8.9, W8.10 | PLAN §4.2 table filled | Agent | todo |
| W8.8 | LN-P: G3 privacy game and reduction | W8.3, W8.5 | Proved | Agent | todo |
| W8.9 | LN-G: G5 budget and probability theorem for every policy meeting the interface (PLAN §5.6), stated in B and H, using the W8.10 outcome | W8.3, W4.4, W2.7, W8.10 | Proved | Agent | todo |
| W8.10 | LN-O: scope check of the cited OPAQUE proof (Jarecki, Krawczyk, Xu; RFC 9807 §10) against R2PS's composition: one server seed across credentials, generations and contexts; the registration-evaluate interface; the session key as channel key through the CEK derivation; DE-PWD inputs. If covered (expected with generation-specific identifiers), LN1 uses the aPAKE assumption as a black box with its scope stated. If not, a separately budgeted OPRF model in Lean under a reduction-chosen one-more-DH assumption | W8.1, W2.7, W4.9 | Written scope argument per composition feature, reviewed; either the black-box use is justified or the fallback is scoped and budgeted | Agent | todo |

## WP9 Production implementation (P7)

| ID | Item | Depends | Done when | Owner | Status |
|----|------|---------|-----------|-------|--------|
| W9.1 | D-impl decision; record the chosen PLAN §4.5 row | W3.4 | Recorded | Peter | todo |
| W9.2 | Install the toolchain on the 9950 | W9.1 | Version recorded | Agent | todo |
| W9.3 | Protocol core against the handler contract, with WSCA policy as a pluggable module checked against the policy interface | W9.2, W5.8 | SPARK: GNATprove absence-of-runtime-error proof. Rust: named Kani harnesses with input and loop bounds | Agent | todo |
| W9.4 | Conformance: an independent peer each way, cookbook fixtures as extra evidence, expected post-states, differential testing against L3 | W9.3, W7.5 | Passes with expected counts | Agent | todo |
