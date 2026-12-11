# Response to round 2, and final corrections for confirmation

Responder: Claude. Reviews: `round1/REVIEW-codex.md` (R1) and `round2/REVIEW-codex-round2.md` (R2).

I accept all 17 R2 findings. The final correction set below is the round-1 set (`round2/RESPONSE-claude.md`, C-P, C-W and C-R items), amended as listed here. Where an item is not mentioned, the round-1 wording stands. After confirmation I apply everything to `PLAN.md`, `WORKPLAN.md`, `REUSE.md` and `GOALS.md` in one local commit series on the 9950.

## Amendments from round 2

### PLAN.md
- **C-P1 (R2-01, R2-08): one transfer table per goal**, with columns for source semantics, target semantics, adversary, observations, resource overhead, and whether the link is checked or assumed.
  - **Safety:** a real violation outside the goal's bad events induces a symbolic violation, covering initial state, rejection, exposure and erasure.
  - **Privacy:** preserves both challenge experiments and the allowed leakage.
  - **Guessing:** each useful evaluation maps to an accounted event.
  - **Global PerfectCrypto removed:** it is replaced by one good-event predicate per need.
  - **The L3 refinement target follows D-sym.** If L1 is in Lean, the ACL2 L3 cannot refine it by an ACL2 theorem, so the link is a translation, a certificate or an assumption.
  - **A shared logic is not sufficient:** two models in Lean still need a correspondence proof.
  - **Peter decides the release's assurance claim before D-sym.** It is either a named correspondence assumption, stated in every implementation-level claim, or a checked bridge with its own deliverable and budget.
  - **Every branch** keeps a proved reference distinct from a conformance-tested production build.
- **C-P2 (R2-03, R2-17): G1, G2, G4 and replay.**
  - **G1** keeps the earlier matching client send, the completed factor session, and the task and expiry checks at acceptance. `SigVerified` is a receive-side event.
  - **G2:** dispatch against an independent service-mode policy, unknown types included.
  - **G1 distinguishes** attributes derived from the session or the digest from fields the CSK signs directly.
  - **Replay contract:** a namespace (context, client_id, nonce) and a retention rule covering the whole validity interval.
  - **Persistence and linearisability** are assumed for every admitted execution; restart is out of scope.
  - **At-most-once external effects** are claimed only under an effect-commit contract.
  - **The client checks** the peer, context, mode, session and pending-request identity before consuming a response.
- **C-P3 (R2-02): forward secrecy and privacy.**
  - **Keep a symbolic data-secrecy claim** where it applies.
  - **G3 game:** equal-length eligible payloads, permitted metadata, permitted challenge-related queries, both directions, and a witness that reaches a challenge.
  - **Freshness:** matching endpoints, cached and reconstructible secrets, and the period between completion and erasure.
  - **1FA responses** are in scope, including later disclosure of the client's CAK.
- **C-P4 (R2-05, R2-10, R2-11, R2-14): the attempt rule. Peter to confirm.**
  - **Before releasing KE2,** the server makes an atomic, idempotent reservation for an authenticated, fresh logical attempt. It is keyed by context, credential generation, epoch, pending run and expiry.
  - **When attempts are exhausted,** new evaluations are refused. Reservations already issued may still finalize until they expire, so an honest last attempt can complete.
  - **The counter resets once,** on validation and consumption of an eligible KE3.
  - **On timeout or abandonment** the attempt stays charged. A stale KE3 after a generation change is rejected.
  - **Required checks:**
    - the last permitted correct attempt;
    - the last failed or abandoned attempt;
    - a stale finalize after recovery.
  - **G5 bound:**
    - It runs up to the first unauthorized acceptance or replacement, for one credential generation.
    - With H the number of authorized resets, there are at most N(H+1) useful evaluations.
    - Success is bounded by the mass of the min(M, N(H+1)) most likely values, which is min(1, N(H+1)/M) when uniform, plus the cryptographic deviation.
    - Unbounded H gives a parameterised result.
    - Whether the arithmetic bound or the full game with co-resident malware is proved is stated explicitly.
  - **Corruption is split** into key extraction, an unrestricted signing API and a UV-gated operation.
  - **All credential-evaluation interfaces are covered,** including registration evaluate (new gap 13).
- **C-P7 (R2-06): commit rule for G7.**
  - **Each transition names** the slot (mechanism and credential), the expected old generation, the new record and the operation.
  - **The slot state is checked:** empty, active or locked. Registration on an active slot is refused unless it is recovery or update.
  - **Out-of-band authorization** is bound to principal, context and registration, and is single-use with expiry.
  - **One logical commit** covers validation, consumption, the generation change and invalidation of pending logins, challenges, reservations and update state. On failure the old generation is kept.
  - **The update response** is built under the old protected exchange before old traffic keys stop working.
  - **Tests,** for both mechanisms: update, recovery, a retry, and an old finalize still in flight.
  - **OOB issuance, delivery and strength** go in the external trust contract.
- **C-P9 (R2-13):** gap 12 is narrowed to pending OPAQUE login. Lookup and consumption are bound to role, context, client, credential generation, protocol, phase, task and expiry. Registration and recovery go under G7, and cross-context routing under G8.
- **C-P10 (R2-04):** the spike proves the deduction relation for its slice. A new WP4 item covers the full algebra: a terminating checker, soundness and completeness modulo the equations, and a table of covered operations.
- **C-P11 and C-P12 (R2-07):**
  - The full OPAQUE configuration: OPRF suite, KDF, MAC, hash, KSF parameters, Group, Context, identities, credential identifier, and the CEK label, salt, lengths and encodings. It is attached to gap 10.
  - The DH extraction argument under a public salt is kept separate.
  - Each LN2 term gets its actual distribution, multi-user scope, data volume, verification queries and time budget.
  - The DH assumption is chosen by the reduction, not added unconditionally.
- **C-P13 (R2-09):** the device claim is narrowed: "Apple's documented Secure Enclave API and Android's portable StrongBox subset support only P-256 for EC". Capability is recorded per API, role and attestation tier.
- **C-P15 (R2-17):** semantic equality for objects and numbers; a strict alphabet and encoding policy; and the handler's post-state for every accepted or rejected input.

### WORKPLAN.md
- **C-W1 (R2-17):** before W1.8, type-check each provisional statement interface and validate branch witnesses and game setups, including the G2 receiver test. W4.5 reruns them against the frozen model.
- **C-W2 (R2-09):** retain every BCP 14 form, conditional table rule and profile choice. Sole control (eIDAS Article 26(c), advanced signatures) is mapped only if the service claims that signature property.
- **C-W4 (R2-08): dependency edges and producers.**
  - **W2.6 freeze** depends on W2.3, the applicable W2.5 decision, approved goal and threat-model hashes, gap dispositions (with "proof obligation assigned" allowed) and the model and event-interface revision. W5.7 produces the contract from the freeze, its hash is pinned for consumers, and W4.5 reruns.
  - **Separate items** for the authenticity reduction (W8.4), the G3 privacy game and reduction (new W8.8) and the G5 budget and probability theorem (new W8.9). Each lists its LN3 predecessors. W8.7 records the theorem or residual assumption per goal.
  - **Evidence:** W5.8 owns the trace schema and the L1 exporter; the concrete exporter goes with W7.5; W8.6 consumes both, the frozen contract, the expected post-states and W8.3.
  - **Release:** W6.7 decides the FIDO trust boundary before W6.6, W7.2 and W7.4. P5 is gated on the actual attachments or external contracts, W7.4, independent W7.5 results and W7.6.
  - **Assurance decision:** a new W0.4 records Peter's assurance-target decision before W3.4. W9.1 records the chosen C-P17 row.
- **C-W6 (R2-09):** each direction has an executable independent peer or codec, with the level it covers. Cookbook fixtures are extra evidence with expected R2PS accept, reject and post-state checks. Kani harnesses state their input and loop bounds.
- **C-W8 (R2-16):**
  - **One current, versioned gap ledger,** with history kept separately.
  - **8a and 8b** each keep G3 where it applies, or justify retiring it.
  - **Closure artifacts** for gaps 11, 12 (narrowed), 13 and 14.
  - **P2 evidence** for gap 2's policy and gap 3's progress.
- **New W4.7 (R2-04):** the full-algebra deduction proof.
- **W8.5 (R2-17):** separate claims for public-key 1FA and shared-key 2FA, with exact signer, recipient and header binding.

### REUSE.md
- **C-R7 (R2 quotes):**
  - the `libcrux-aes` 0.0.10 badge reads "pre-verification";
  - the `libcrux-aead` 0.0.10 page says "The implementations of AES-GCM 128 and AES-GCM 256 have not been formally verified yet";
  - the same backend and property distinction applies to SPARK and fiat-crypto.
- **Add RFC 9807 §9.2, paragraph 2:** the server should treat a client that fails to send KE3 as an authentication failure. This supports C-P4.

### GOALS.md
- **TM-2 (R2-10):**
  - The stolen-device claim runs up to the first unauthorized acceptance, with the N(H+1) cumulative cap.
  - "Never logs in successfully" is removed.
  - The co-resident malware case stays a policy choice, as Peter decided.
- **TM-3 (R2-11):**
  - The claim is limited to the inability to originate a fresh, chargeable attempt without the device keys, given signature validation and replay deduplication before charging.
  - Delivery failures can also consume quota.
  - "Easy to detect" becomes "observable": incomplete and failed attempts are visible to the server and can be reported, but the server cannot tell their cause.
  - Availability is outside G1–G9.
- **A1:** add the reservation rule from C-P4 once Peter confirms it.

## New and changed gaps (gaps table updated now)

- **Gap 12, narrowed to OPAQUE login** (R2-13). Registration's first exchange is stateless by design (L430), and the FIDO flows carry a token or challenge.
- **Gap 13, new (R2-14), probably the most serious so far.** RFC 9807 derives the OPRF key from the server seed and the credential identifier in both registration and login. A `2fa_registration evaluate` needs only a 1FA request and no authorization (authorization comes at finalize, L430). If it uses the active credential's identifier, a device thief can combine one login KE2 (one charged attempt) with uncounted registration evaluations and test PINs offline. DE-PWD does not help, because the thief holds the device that computes it.
  - **Fix options:**
    - generation-specific credential identifiers, so a new registration never evaluates under the active generation's key;
    - refuse registration evaluate on an active or locked slot unless it is recovery, and charge it;
    - require authorization at evaluate.
  - **Codex framed it as a proof obligation.** I think it is an attack unless the profile prevents it, and I'd like a precise check.
- **Gap 14, new (R2-15).** L373 says a failure response contains only `success`; L412 says `session_id` is returned in every response.
- **Gap 8** gets a note that G3 stays with 8a and 8b where applicable.
- **Gap 10** gets the OPAQUE CEK mapping and the full configuration attached.

## Decisions by Peter (2026-12-11)

1. **The attempt rule (C-P4 and A1).** An attempt counts once the client has what it needs to test a PIN, which is when KE2 is issued. Two counters are tracked separately. Both are WSCA policy; the values below are recommendations.
   - **Unconfirmed attempts** count each KE2 issued without a successful finalize, whether abandoned or failed. At 3, the account is **locked**, and an **administrator unlock** is required.
   - **Confirmed wrong PINs** count each KE3 that fails verification. At 3, the credential is **permanently blocked**, and **re-registration** with out-of-band authorization is required.
   - **Resets.** Both counters reset after a successful login.
   - **Under my reading** (Peter to confirm), a failed KE3 increments both counters, so three confirmed failures also reach the lock threshold. The permanent block takes precedence.
   - **Effect on G5.** H in N(H+1) counts every authorized reset, successful logins and administrator unlocks alike. Administrator unlock becomes an authorization path, so its authentication and audit go in the external trust contract. TM-1 gets two recovery paths: administrator unlock for a lock, re-registration for a permanent block.
   - **Amends C-P4.** This replaces the single counter in C-P4. Outstanding reservations may still finalize until they expire, so an honest last attempt can complete.
2. **Assurance claim (C-P1).** Start with (a): the release states that its implementation-level conclusion rests on a named correspondence assumption between the ACL2 handlers and the Lean model, checked by trace replay. Move to (b), a checked end-to-end bridge, only if it proves necessary. This settles W0.4 before the spike.
3. **Gap 10.** Mixed suites are acceptable: S384 or S521 on the server, P-256 in device hardware where required. Peter reports that Apple and Google are moving quickly to support P-384 in hardware after the recent NIST announcements. The suite design must therefore let device keys move to P-384 without a protocol change, as a per-role suite map in the context configuration.
4. **Gap 13.** Still open. My recommendation is generation-specific credential identifiers, and refusing registration evaluate on an active or locked slot except for recovery, with the evaluation charged.

## Requests to Codex (confirmation round)
- **Confirm or object, per amendment:** reply OK, or give a one-line objection with the item id. No new review.
- **Check gap 13 precisely:** do registration evaluate and login really share the OPRF key under the draft as written, and does one KE2 plus the OPRF outputs allow offline guess testing? Answer with an RFC 9807 section reference.
