# R2PS formal-proof plan — round 2 review

**Recommendation.** Apply the source and inventory corrections. Revise C-P1, C-P4, C-P7 and C-W4 before freezing the proof plan. C-P1 still leaves the meaning of an end-to-end claim ambiguous across branches. C-P4 needs an accounting rule that allows the last authorized login attempt to finish. C-P7 needs a credential-change commit rule. C-W4 needs work items that actually produce the new theorems.

Both proposed scope limits are defensible under the conditions in R2-03 and R2-04. Gap 11 accurately describes a contradiction. Gap 12 identifies a real dispatch question for OPAQUE **session creation** and overstates its application to OPAQUE **registration**.

I reviewed the proposed edits in `RESPONSE-claude.md` against the three files at `d0c9b2e`, the supplied `GOALS.md` at `7d4b848`, and the revision 19 amendments appended to `GAPS.md`. A verdict of **ready** below means the edit can close a *planning finding* once applied. Implementation, theorem certification and owner decisions have their own exits. [Pinned protocol draft](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd404dd21aa8feff5feb450b952bde5ab846/draft-santesson-r2ps.md)

## RESPONSE-claude.md

### R2-01 · critical · Define the transfer obligation for each architecture

*Location — C-P1, C-P17, C-W7, C-W9, question 2 for Peter. Revisits R1-01, R1-30 and R1-32.*

Separating trace safety, computational privacy and guessing is right. But line 65 promises an ACL2 theorem from L3 to L1 even in a branch where L1 is defined in Lean. Line 69 treats a single logic as a prerequisite for a mechanised bridge. Two models in Lean still need a correspondence proof. Two logics can share a checked translation, certificate or common semantics. The latter is a substantial, presently uncosted project. Finite LN4 replay checks agreement on the recorded examples.

Give each goal a row naming the exact source and target semantics, adversaries, observations, resource overhead, and checked or assumed link. For safety, show that an eligible real violation outside the goal's bad events induces a symbolic violation, including initial state, rejection, exposure and erasure. For privacy, preserve the two challenge experiments and allowed leakage. For guessing, map each useful evaluation to an accounted event. Give G6 its own post-compromise claim if the plan promises computational resistance there. Use a separate predicate for each needed good-event condition. An authenticity-only LN2 bound cannot discharge unrelated conditions still hidden in a global `PerfectCrypto`.

Ask Peter which assurance claim the **selected release** needs before D-sym/D-impl. A named correspondence assumption is a defensible decision if the release expressly states that its implementation-level conclusion is conditional on it. If a checked end-to-end result is required, assign the simulation or direct implementation game a deliverable and budget. Keep a proved reference distinct from a conformance-tested production build in every branch, including Lean L1 with SPARK production. [Example theorem map with separate refinement and preservation results](https://github.com/google-deepmind/code-verification/blob/main/docs/PAPER_MAP.md) · [VCVio interop boundary](https://github.com/Verified-zkEVM/VCVio/blob/1527575/Interop/README.md)

### R2-02 · major · Specify the privacy experiment and both partners’ exposure rules

*Location — R1-01 disposition, C-P1, C-P3 and C-W1.*

Symbolic non-derivability of a key is useful, but a handler may disclose payload data without disclosing the key. C-P3 excludes revealing the test session; the matching endpoint, cached secrets and reconstructible ephemeral state need the same freshness rules. Long-term compromise immediately after completion may occur before erasure. In 1FA, later disclosure of the client's static agreement key also matters for **responses**.

Retain a symbolic data-secrecy claim where applicable, or explicitly narrow that symbolic goal. Give the G3 game equal-length eligible payloads, permitted public metadata and application outputs, permitted challenge-related queries, both directions, and a positive witness reaching a challenge. Define matching sessions, erasure at each endpoint and which later corruptions remain eligible for each mechanism. Use honest 1FA requests **and** responses to check the scope. [Draft lines 218–245](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L218-L245)

### R2-03 · major · Accept the one-server scope with a precise replay contract

*Location — R1-04 disposition and C-P2, lines 71–75.*

One logical server and atomic check-and-insert are reasonable modelling assumptions. They leave the cache key, retention horizon, restart behavior and effect-commit boundary unspecified. Bounded skew alone does not ensure the replay record lives through the entire interval during which the same signed input can pass validation. A verified signature is also a receive-side fact. G1 needs an earlier, matching client-send event, completed factor session, permitted task and unexpired grant.

Specify the replay namespace, time and retention rule, and which state may survive restart or be shared across workers. Either assume the required persistence/linearizability for all admitted executions or end the theorem's scope at the process boundary. Make the client check peer, context, mode, session and pending-request identity before consuming an authenticated response. Prove injectivity for service acceptance. Claim at-most-once external effects only with an effect-commit contract. Distinguish attributes derived from the session or digest from fields directly signed by the CSK. [Draft request freshness, binding and responses](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L258-L302)

### R2-04 · major · Accept the slice-limited attacker proof and schedule its extension

*Location — R1-11 disposition, C-P10, C-W3 and WP4.*

Proving the executable checker equivalent to an independent deduction judgment on exactly the P1 constructors is a valid spike. That certificate stops at the slice. The existing P2 items add FIDO, registration, suites and further state without a named owner or exit for the extended checker.

Add a WP4 item for the complete selected algebra before WP5 relies on it. Require a terminating checker, soundness and completeness modulo the stated equations, and a coverage table for exposed headers, signature contents, AEAD associated data, errors, point validation and allowed device operations. Keep the mapping from concrete receiver operations to this algebra in the transfer table. The D-sym spike should record uncovered rules as an outcome. [Tamarin manual on equational theories](https://tamarin-prover.com/manual/master/book/004_cryptographic-messages.html)

### R2-05 · major · Give the final permitted attempt a valid completion path

*Location — C-P4, C-W10 and the A1 implementation assumption. Revisits R1-05.*

Charging on issuance of KE2 is a sound candidate for a conservative accounting rule. The client can learn the login outcome before sending KE3. But issuing KE2 reserves an opportunity whose result the server does not yet know. If the Nth reservation immediately makes recovery the only permitted operation, an honest Nth attempt can receive KE2 and then be denied its valid finalize. Conversely, delayed or repeated finalize processing must not reset a later generation or epoch.

Specify an atomic, idempotent reservation for an authenticated, fresh logical attempt **before** releasing its KE2. Name its context, credential generation, epoch, pending run and expiry. Exhaustion blocks new evaluations. Define exactly which outstanding paid attempts may still finalize. Reset once on successful validation and consumption of the eligible KE3. Specify timeout, duplicate delivery, concurrent completions and late KE3 behavior, including the point at which the credential becomes recoverable only out of band. Check the last permitted correct attempt, last failed/abandoned attempt, and stale completion after recovery. Keep N, the reset choice and this proposed refinement at their respective approval statuses. [RFC 9807 §9.2](https://www.rfc-editor.org/rfc/rfc9807.html#section-9.2)

### R2-06 · major · Make change of credential generation the G7 authorization boundary

*Location — C-P7, C-W1, GOALS TM-1, W4.2 and W5.4.*

The three transitions resolve the contradiction in the old G7. “Old sessions and counters are invalidated” leaves pending logins, challenges, reservations and update state unaddressed. Ordinary registration also needs an explicit rule for an already active slot. Consuming recovery authorization and replacing a credential in separate commits makes the outcome of concurrent or retried operations ambiguous.

Name the slot (including mechanism or credential identity if multiple are allowed), expected old generation, new record and intended operation. Check empty/active/locked state, bind the out-of-band authority to the correct principal, context and registration, and apply expiry/one-use semantics for an OTP. Make validation, consumption, generation change and invalidation one logical commit. Preserve the old generation on failure. Specify how the successful update response is constructed under its existing protected exchange before old traffic keys become unusable. Test authenticated update and recovery for both mechanisms, including a retry and an in-flight old finalize. Place OOB issuance, delivery and strength in the external trust contract. [Draft registration rules](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L414-L445) · [OPAQUE update](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L491-L510)

### R2-07 · major · Complete the OPAQUE profile and state the sampling assumptions

*Location — C-P11, C-P12, C-P13 and C-R3.*

C-P11 correctly restores SHA-256 Concat KDF for JOSE and proposes deriving a 32-byte CEK from the OPAQUE session secret. RFC 9807 §7 also includes the 3DH **Group** and protocol **Context** in the configuration. Client/server identities are additional inputs. The 48/64-byte lengths depend on the chosen KDF. C-P12's birthday expression requires the relevant independent uniform draws, or an explicitly justified collision-probability bound. A context-unique allocated session ID, a nonce echo and a random GCM IV have different accounting rules.

Specify the complete configuration and credential-version mapping, including KSF parameters, group, context, identities, CEK label, salt, lengths and field encodings. Keep a separate extraction justification for DH input under public salt. Give each LN2 term its actual distribution, multi-user scope, messages/blocks, verification queries and time budget. Preserve any header/transcript hash or derivation hypotheses needed for the particular goal. Record the exact Gap-CDH oracle assumption if needed. The available SDH-family definitions do not select it automatically. [RFC 9807 §7](https://www.rfc-editor.org/rfc/rfc9807.html#section-7) · [RFC 7518 §4.6.2](https://www.rfc-editor.org/rfc/rfc7518.html#section-4.6.2) · [NIST SP 800-38D](https://doi.org/10.6028/NIST.SP.800-38D)

### R2-08 · major · Put proof producers and their dependencies in C-W4

*Location — C-W4–C-W7, C-W9, original W7.4 and W8.3–8.6.*

A phase exit that lists a result does not assign a task to produce it. The original W8.4 still delivers only a bad-event bound. Neither the G3 privacy reduction nor the quantitative G5 theorem has a named producer. The proposed freeze omits its input edges and model version. Requiring a proof gap to be proved before the freeze would make the consuming proof wait on itself.

| Required change | Checkable dependency |
|---|---|
| Freeze the selected profile | W2.6 takes W2.3, the applicable W2.5 decision, approved goal/threat-model hashes, gap dispositions and the existing model/event-interface revision. Allow a disposition of “proof obligation assigned.” W5.7 produces the detailed contract from that freeze. Pin its resulting hash for the consuming models and gates. Rerun W4.5 against the frozen revision. |
| Produce the three computational results | Give the authenticity reduction, G3 privacy game/reduction and G5 budget/probability theorem separate IDs and exits. Identify the LN3 lemmas each uses and make them predecessors. W8.7 records the resulting theorem or the exact residual assumption per goal. |
| Export replayable evidence | W5.8 owns schema and L1 exporter. The concrete exporter belongs with W7.5. W8.6 consumes both exporters, the frozen contract, expected post-states and W8.3. Keep W5.8 independent of L3 because W7.4 already depends on WP5. |
| Release the executable | W6.7 selects the FIDO trust boundary early enough for W6.6 and W7.2/.4 to use it. Gate P5 on the actual attachments or external contracts, implemented handlers, W7.4, independent W7.5 results and W7.6. Witness-only execution remains a development gate. |
| Select a viable branch | W9.1 already depends on W3.4. Add the chosen C-P17 row and its actual reference/production proof exits. Obtain the assurance-target decision before the spike selects a tool on the wrong criterion. |

### R2-09 · minor · Narrow three claims about external evidence

*Location — C-P13, C-W2 and C-W6.*

The Android source documents P-256 in the portable StrongBox EC subset. A claim about every mobile key store, device, algorithm or vendor extension exceeds that evidence. The eIDAS sole-control clause cited in round one applies to advanced electronic signatures, which also include uses outside qualified electronic signatures. Finally, the JOSE cookbook is a set of fixtures. It cannot itself receive output from the R2PS implementation.

Describe hardware capability per API, role and attestation tier. Map sole control if the service claims the relevant signature property. For interop, name an executable independent peer or codec for each direction and the level it covers. Use cookbook fixtures as additional evidence, with separate expected R2PS accept/reject and post-state checks. [Android Keystore](https://developer.android.com/privacy-and-security/keystore#HardwareSecurityModule) · [eIDAS Article 26(c)](https://eur-lex.europa.eu/eli/reg/2014/910) · [IETF JOSE cookbook](https://github.com/ietf-jose/cookbook)

### Requested source quotations

**libcrux.** The versioned `libcrux-aes 0.0.10` page labels its status with the badge **“pre-verification”**. My round-one wording paraphrased that badge. The companion `libcrux-aead 0.0.10` page lists `libcrux-aes =0.0.10` as a dependency and states **“The implementations of AES-GCM 128 and AES-GCM 256 have not been formally verified yet.”** Cite the two pages separately in C-R7. [AES crate](https://docs.rs/crate/libcrux-aes/0.0.10) · [Companion AEAD crate, Verification](https://docs.rs/crate/libcrux-aead/0.0.10#verification)

**OPAQUE.** RFC 9807 §9.2, *Handling Online Guessing Attacks*, second paragraph, explains that receipt of KE2 lets the client learn the authentication outcome. Its next sentence is **“This means that the server should treat any client which fails to send a subsequent KE3 message as an authentication failure.”** The paragraph gives default failure pending successful server finalization as an example. The exact counter implementation and reset policy remain application decisions. [RFC 9807 §9.2, paragraph 2](https://www.rfc-editor.org/rfc/rfc9807.html#section-9.2-2)

## GOALS.md

### R2-10 · major · Stop the stolen-device game at the first unauthorized success

*Location — A1, TM-1 and TM-2, lines 9–23, C-P4 and C-P7.*

A1 correctly records a parameterized WSCA policy and the recommended three-failure configuration. TM-1 correctly identifies OOB registration as the recovery authority. TM-2 says the thief never logs in successfully, which assumes away the very outcome G5 must bound. Honest logins can reset the counter during the life of one unchanged PIN. A reset also need not erase what an adversary learned about earlier guesses.

State the stolen-device claim **up to first unauthorized acceptance or replacement**, for one credential generation, with no intervening authorized reset. For a fixed cap H on successful honest resets and at most N useful evaluations per epoch, the cumulative opportunity cap is N(H+1). For an unchanged secret and no additional leakage, bound success by the mass of its most likely min(M, N(H+1)) values given prior side information, plus the justified cryptographic deviation. The uniform specialization is min(1, N(H+1)/M). If H is unbounded, give a parameterized result. If H is an observed random variable correlated with the secret or adversary, prove an appropriate adaptive statement before substituting its value. Clarify whether the arithmetic bound or the full co-resident-malware game is proved. Separate key extraction, an unrestricted signing API and a locally UV-gated operation. An authentic signature alone does not establish an honest user's intent.

### R2-11 · major · Distinguish authenticated initiation from the cause of failure

*Location — TM-2 line 21 and TM-3 line 25, alongside C-P2/C-P4.*

CSK verification can restrict which logical initiations consume quota. It cannot attribute an absent KE3 to a wrong PIN or to malware. Loss, interruption or an unavailable client can have the same server-side observation. Thus “easy to detect” and an unconditional network-lockout exclusion overstate this threat model.

Limit TM-3 to the inability to originate a *fresh, chargeable* attempt without the necessary authorization, subject to signature validation and replay deduplication before accounting. State separately that delivery failures can consume quota and availability is outside G1–G9. A notification of incomplete attempts can be a policy choice. It supplies no proof of their cause.

## GAPS.md

### R2-12 · major · Keep gap 11 and require evidence for the selected FIDO profile

*Location — revision 19, gap 11, C-P5/C-P16, gaps 4, 5 and 7.*

**Gap 11 is correct.** Draft line 536 defers the FIDO session-key exchange. Lines 595–598 prescribe ECDH and HKDF for it. If the exchange is delegated to another profile, name the profile and state which claims depend on it. If included here, settle the group, validated public-key encoding, transcript bytes, roles and confirmation point. Distinguish the fields covered by the WebAuthn assertion from ephemeral public keys carried by the signed R2PS messages.

Keep the draft's CSK reading as a discrepancy variant. For the cited roaming extension, the signing key differs from the credential key. A model that equates those keys would produce a misleading honest-run witness. Require successful platform and roaming witnesses to use the keys and API actually supported by their profile, and distinguish establishment from subsequent evidence of peer key possession. [Draft lines 516–536](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L516-L536) · [Draft lines 571–598](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L571-L598) · [Cited signing extension](https://yubicolabs.github.io/webauthn-sign-extension/4/#sctn-sign-extension)

### R2-13 · major · Narrow gap 12 to the state each mechanism actually retains

*Location — revision 19, gap 12, R1-10 disposition and C-P9.*

For **OPAQUE login**, the server needs the pending AKE state when it verifies KE3. The provisional session ID appears in responses, and the request schema gives no rule to select the state of one of two concurrent logins for the same client/context. The gap is unspecified correlation. A single-pending-run policy or an authenticated continuation is feasible.

For **OPAQUE registration**, line 430 expressly permits stateless processing of the first exchange. Finalize submits a registration record plus authorization, and the registration response table does not supply a provisional session ID. **FIDO session creation** already echoes a server token. **FIDO registration** verifies the issued challenge in its own ceremony. The absence of a common request field does not establish the same defect for all four cases. [Draft session and registration schemas](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L388-L445) · [OPAQUE states](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L478-L505) · [RFC 9807 §6.4](https://www.rfc-editor.org/rfc/rfc9807.html#section-6.4)

State gap 12 for pending OPAQUE login. Bind lookup and terminal consumption to role, context, client, credential generation, protocol, phase, task and expiry. Define how the selected policy handles overlapping requests, cancellation and retry. Track authorization and generation-safe commit for registration/recovery under G7, and retain G8 for cross-context routing. A signed ID provides authenticated input to lookup. Its presence alone settles neither the lookup nor the state transition.

### R2-14 · major · Add coverage of other credential-evaluation interfaces to G5

*Location — gap 2, C-P4, C-P7, C-P11, and GOALS A1.*

A KE2 counter bounds one login operation. The draft also exposes OPAQUE registration evaluation before final authorization. RFC 9807 uses a server seed and credential identifier in the OPRF processing for both registration and credential responses. Whether the active generation, update and recovery share an evaluation domain is therefore material to a reduction counting *all useful evaluations*. This is a missing proof obligation, not a demonstrated protocol failure. [Draft lines 491–510](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L491-L510) · [RFC registration evaluation](https://www.rfc-editor.org/rfc/rfc9807.html#section-5.2.2) · [RFC credential response](https://www.rfc-editor.org/rfc/rfc9807.html#section-6.3.2)

Extend gap 2 or open a linked profile item. Specify generation-specific credential identifiers, accessible operations and their accounting. Show why prospective-registration evaluations are independent of the test generation, include relevant evaluations in its budget, or expose the remaining assumption. Check that the identifier chosen at registration is reproducible at subsequent login.

### R2-15 · minor · Resolve the session-ID rule on unsuccessful responses

*Location — proposed new schema gap, C-P2 and C-P9, draft lines 370–373, 407 and 412.*

The presence rules and the `create_session` table omit the session ID on failure, while line 412 says it is returned in every response. Two conforming interpretations could produce different W6 and W7 fixtures for the same failure.

Ask the authors to reconcile the text, for example by specifying every **successful** response if that is the intended rule. Define the scope of the success-only fields inside response `data`, preserve the common signed envelope, and include failed intermediate and final responses in the codec/handler gates. [Pinned draft, lines 353–412](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L353-L412)

### R2-16 · major · Give the gaps freeze one current row per decision

*Location — revision 9 table and revision 19 addendum, C-W4/C-W8.*

The addendum correctly locates gap 6 in the example offered to satisfy the draft's single-use requirement. The main table still describes the former defect, retains superseded MUST language for gap 2, and has no current rows for gaps 11–12. Splitting gap 8 assigns G4 and G6 but drops the old G3 dependency without a disposition. Also, C-P11 addresses an implementation design question about a 32-byte CEK, and C-P7 introduces locked-credential recovery. If those rules are needed for *interoperable profile behavior*, their ownership must be visible outside the implementation plan.

Freeze one current, versioned ledger with history separately available. For 8a and 8b assign G3 where response-mode privacy or cross-use actually affects it, or record the justification for retirement. Attach the CEK mapping and byte schedule to gap 10, and the recovery profile or external policy to gaps 2/3 and G7. Give 11 and the narrowed 12 their own closure artifacts. [Draft session-key requirements](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L321-L329) · [Single-use token requirement](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L565-L569)

## Cross-cutting disposition check

### R2-17 · major · Preserve the original finding in each revised acceptance test

*Location — C-P2/C-P15, C-W1 and C-R3/C-R6. Revisits R1-02, R1-16–17, R1-25 and R1-28.*

Several change summaries accept a finding but leave its decisive check implicit. C-P2 updates G1 and G4 while the independent service-mode rule for G2 disappears. C-P15 gives a parser-success condition while W7 needs the corresponding state change on arbitrary bytes. C-W1 puts witnesses in the approval package while the existing W4.5 still schedules their first execution after tool selection. C-R3 and C-R6 change the bibliography while the old W8 tasks still prescribe a DH assumption and a single composition lemma.

Carry the checks in the disposition table into the corresponding PLAN statements and WORKPLAN exits. In particular, type-check each provisional goal and exercise its reachable premise before statement approval. Tie the G2 receiver test, wire-level post-state, selected DH game and separate 1FA/2FA composition claims to named items.

All 33 R1 IDs have a response. The table assesses whether the **proposed wording** addresses each one. “Amend” identifies the remaining edit. “Scoped” accepts the limitation with a stated boundary. Where a proposal serves several findings, its verdict below applies to the named finding.

| Round 1 | Proposed edits | Round 2 disposition |
|---|---|---|
| R1-01 | C-P1, C-W1/C-W7 | **Amend.** Assign the privacy game and the per-world implementation link, R2-01/02/08. |
| R1-02 | C-P2 | **Amend.** Retain G1's earlier send, completed factor session, and expiry/task checks at acceptance. Add G2 dispatch against an independent service-mode policy, including unknown types. “SigVerified” is a receive event. |
| R1-03 | C-P3 | **Amend.** Cover both matching endpoints, actual erasure and response direction, R2-02. |
| R1-04 | C-P2 | **Scoped.** Accept the one-server theorem with the persistence, retention and effect boundary in R2-03. |
| R1-05 | C-P4, C-W10 | **Amend.** Reservation, valid completion, distribution, generations and reset horizon need compatible definitions, R2-05/10/11/14. |
| R1-06 | C-P5, C-P16 | **Amend.** Distinguish the impossible roaming-key interpretation from supported honest profiles. Tie UV checks and transcript semantics to the selected variant, R2-12. |
| R1-07 | C-P6 | **Ready** as a plan for a conditional G6. Keep the allowed device operations, point/byte domains and explicit no-raw-secret boundary in the lemma. |
| R1-08 | C-P7 | **Amend.** Three transitions are right. Assign their commit, invalidation and OOB rules, R2-06. |
| R1-09 | C-P8 | **Ready** for authenticated-configuration enforcement. The two-context witness should exercise receiver lookup and each role's actual algorithm checks. |
| R1-10 | C-P9 | **Amend.** Narrow gap 12 and specify authenticated registration and pending-state selection per mechanism, R2-13. |
| R1-11 | C-P10, C-W3 | **Scoped.** Accept the P1 deduction proof for the slice. Add the P2 owner, full-theory gate and operations coverage, R2-04. |
| R1-12 | C-P11 | **Amend.** Preserve corrected JOSE derivation. Complete the OPAQUE configuration and domain-separated CEK/other KDF profiles, R2-07. |
| R1-13 | C-P1, C-P12 | **Amend.** Add each sampling law, resource budget and goal-specific event/reduction, R2-01/07/08. |
| R1-14 | C-P13 | **Amend.** Classical strengths and policy rationale are ready. Narrow the device claim, R2-09. |
| R1-15 | C-P14 | **Ready** for the abstract interfaces. Gate the actual executable on the attachment certificates and external contracts, R2-08. |
| R1-16 | C-P15 | **Amend.** Include semantic equality for objects and numbers, strict alphabet/encoding policy and actual handler post-state for every accepted or rejected input. A well-formed parsed object alone establishes less. |
| R1-17 | C-W1 | **Amend.** Keep the per-goal fields and paired hashes. Explicitly type-check statement interfaces and validate provisional branch witnesses or game setup before W1.8. Rerun against the frozen model in W4.5. |
| R1-18 | C-W2 | **Amend.** Rule IDs, imported requirements and evidence owners are ready. Retain all BCP 14 forms, conditional table rules and profile choices. Correct the QES-only qualifier, R2-09. |
| R1-19 | C-W3 | **Ready** for an equal-budget comparison with a documented stopping rule. Update W3.1's approval prerequisites for any additional goal exercised by the expanded slice. |
| R1-20 | C-W4 | **Amend.** Encode the graph edges and theorem producers in R2-08. |
| R1-21 | C-P16, C-W5, C-R8 | **Amend.** The format inventory and two verifier options are sound. Name the selected verifier contract/attestation policy, consuming work items and conformance gate, R2-08. EverCBOR is a lead to assess. |
| R1-22 | C-W6 | **Amend.** Require executable interop at the claimed layer, expected accept/reject and post-states, and Kani input/loop bounds as well as harness names, R2-09. |
| R1-23 | C-P18, C-R1 | **Ready.** Credit the pinned symbolic HMQV-based OPAQUE case study with its actual scope. |
| R1-24 | C-R2, C-W3 | **Ready.** Pin the named DyLean example and distinguish native witness evidence from allowed kernel axioms. |
| R1-25 | C-R3 | **Amend.** Declaration-level checking at the build pin is right. Change W8.2's unconditional instruction to add Gap-DH into a reduction-driven choice, R2-07. |
| R1-26 | C-P18, C-R4 | **Ready.** The computational and executable symbolic artifacts now have the correct roles. |
| R1-27 | C-R5, C-P15, C-R9 | **Ready.** Record the actual base64 theorem, partial prime data and JSON bridge. The proposed bounded negative-search format is sound. |
| R1-28 | C-R6 | **Ready for the log.** Carry the remaining LN3 obligation into W8.5 with separate public-key 1FA/shared-key 2FA assumptions and exact signer, recipient and header binding. |
| R1-29 | C-R7 | **Ready** with the corrected version-matched quotations above. Apply the same backend/property distinction to SPARK and Fiat-Crypto. |
| R1-30 | C-P1, C-W7, C-R8 | **Amend.** Separate the early claim decision from the final checked/assumed transfer record, R2-01/08. The theorem map is prior art. |
| R1-31 | C-W8 | **Amend.** Per-gap evidence is the right exit. Update the actual rows, phase references and P2 evidence for gap 2 policy and gap 3 progress, R2-16. |
| R1-32 | C-P17, C-W9 | **Amend.** Make the selected branch build a named reference and require the precise theorem it advertises, R2-01/08. |
| R1-33 | C-P18, C-R8 | **Ready.** Use measured same-slice results, correctly classified proof methods, and the Tamarin/refinement work as prior art. |

### What is now sound

- The response separates payload privacy, authentication and bounded guessing, and withdraws the blanket inference from LN2 to all nine goals.
- Agreement over signed input, explicit erasure, authenticated configuration and distinct FIDO key roles are appropriate starting points for the revised statements.
- A1 records the configurable WSCA limit and the recommended reset policy. TM-1 correctly makes authorized recovery part of G7.
- Gap 6's revised reading and gap 11's draft citations are correct. A bounded D-sym spike and typed, versioned reuse evidence are defensible investments before larger proof work.
