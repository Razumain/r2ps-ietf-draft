# Proposed overnight work-plan and evidence entries

**For Peter · 13 December 2026 · proposal only.** This file contains replacement rows and two appendable ledger blocks. No tracker or ledger has been edited. Use [the merge plan](MERGE-PLAN.md) to select branches. Apply only the entries for accepted work, including each shared ancestor once.

**Evidence update.** The integration report at `da5b254` postdates the plan. It records a successful staged build of all 261 project books from `75db33b` and a joint load. That resolves the missing staged run at the earlier snapshot. The final-path rebuild, decision on the three Community Books dependencies, contract review and D-sym selection remain open. The result does not authorize an update to final certification totals.

## Replacement rows for WORKPLAN.md

Base `bae08d3:proofs/WORKPLAN.md`, blob `9e42fa177146b2feb553feb9b39e5e367b597fe2`. Replace each row by ID in its existing table. Copy the contents of the blocks without fences or additional headers. The 51 rows include the W1.2 parent and its 13 subtasks. Only the status cells change. The existing W1.2b shorthand on storage means no retained factor copy. The approved text allows transient memory.

The five completed subtasks retain Peter’s recorded approvals. Draft statements, provisional evidence and earlier type checks carry no new approval. The additional W6.6 ref still points at night 2 in this snapshot. No separate parser result is assumed. The WP summary counts stay unchanged.

### WP1 main table

```markdown
| W1.2 | Threat model: parties, honest behaviour, network attacker, corruption and device events with timing, clock model, erasure, out of scope, assumptions A1–A3 and onward | W1.1 | `GOALS.md` §Threat model complete, every assumption numbered | Agent | doing · Peter approved a–c and f–g. The remaining sections and handover are draft. Candidate hash in `bec0eaf` for `bb150a6`. Repeat consistency review after decisions. |
| W1.3 | Define exact parameters for send and receive events separately, including `ClientSend`, `SigVerified`, `SessionCreated`, `ServiceAccepted`, `Effect`, `AttemptReserved`, `GenerationChange`, `Erase`, corruption and device events. Place `Lock`, `AdminUnlock`, `Block` and `ClientRevoked` in the applicable optional layers. Only goals citing those clauses use those events. | W1.2 | `GOALS.md` §Events; goals use only these | Agent | doing · Draft event vocabulary `9bf3417`, revised through `bb150a6`. Lean checked the earlier `b7ae03c` interface at `67a5d5d`. Resolve the listed missing observations. |
| W1.4 | Typed statements for G1–G9, each quantified over every policy meeting the policy interface (PLAN §5.6). Each gives claim type, role and mode, quantified adversary, parameters, observable outcome, corruption timing, variant, assumptions, exclusions, and the spec clauses relied on | W1.3 | `GOALS.md` §Goals complete | Agent | doing · Draft G1–G9 at `bb150a6`. Fidelity review `3a08c4d` covers 14 claims. Recovery from loss on an active slot and the exact theorem scopes remain open. |
| W1.5 | Trace every BCP 14 form (MUST, SHOULD, SHALL, MAY and their negations), conditional table rule, profile choice and imported JOSE, WebAuthn or OPAQUE obligation. Record the clause ID, enforcing role, evidence owner and disposition for each rule. Dispositions are goal, assumption, policy requirement, recommendation or not security-relevant. | W1.4 | Matrix in `GOALS.md`; unmapped rules become gaps | Agent | doing · Draft trace matrix `3342373`, `3e3693d`. 104 keyword occurrences, 52 table entries, 75 additional entries and 54 imported contracts. Reconcile T1, T2 and A09 with the selected draft. |
| W1.6 | Map eIDAS and EUDI assurance inputs, including factor categories, authentication mechanism, attack potential and WSCA obligations. Map eIDAS high as an instance of the layered contract with its own parameter values. Include sole control (Article 26(c)) only if the service claims that signature property. | W1.4 | `GOALS.md` §eIDAS | Agent | doing · Draft eIDAS high and EUDI mapping `a8663d1`. Deployment evidence and review pending. |
| W1.7 | Define a witness reaching the antecedent of each branch, including recovery and update. Run lock, administrator unlock and block witnesses on the recommended instance. Check satisfiability by exhibiting a policy meeting all applicable interface clauses. Include a G3 setup reaching a challenge, the G5 accounting invariant and weakened-model checks where informative. Record redundant hypotheses. | W1.4, W1.11 | `GOALS.md` §Sanity includes branch witnesses and an interface satisfiability check. W5.10 supplies the certified proof. | Agent | doing · Draft witnesses `5d551ae`, `b7ae03c`. Earlier statement fixtures indexed at `67a5d5d`. Model reachability and joint policy conformance remain open. |
| W1.8 | Type-check a small statement interface (types only, not a model) and validate the W1.7 witnesses and game setups on it, including the G2 receiver test, and type-check the policy interface with the recommended policy as an instance | W1.7, W1.11 | Interface builds; each witness and setup is checked | Agent | doing · Provisional Lean 4.36.0 check `93e30ff`, report `67a5d5d`. 178 case keys and 93 audited declarations on the earlier statement text. Recheck revised events and policy inputs. |
| W1.9 | Approval per goal, recording the goal hash and the threat-model hash, which covers the policy interface but not `WSCA-POLICY.md`; reopened when the interface, a profile or a relevant clause changes | W1.5, W1.6, W1.8, W1.11 | Hashes recorded in `GOALS.md` | Peter | blocked · Peter’s individual goal and threat-model approvals are pending. `bec0eaf` records a candidate threat-model hash for `bb150a6` only. |
| W1.10 | Sync the gaps table and the ledger with findings from W1.4–W1.6 | W1.5, W1.6 | Updated | Agent | doing · Draft ledger `c8dafe7` incorporates revision 40, candidate 19 and W4.3 evidence for 15–16. No closure inferred. |
| W1.11 | Policy interface (PLAN §5.6). Refine the layered contract and draft candidate normative requirements in `GOALS.md` §Policy interface. Keep concrete recommendations in `proofs/WSCA-POLICY.md` and classify the W1.2 statements. | W1.2 | Every goal names the layers and PI items it uses. The recommended instance is stated as a witness. | Agent | doing · Peter approved PI-1, PI-5 and PI-6 on 2026-12-12 and the remaining nine clauses on 2026-12-13 through `a1137cc`. PI-8 applies only to G3. Extra disclosures require separate weaker claims. Draft mapping `bb150a6` and provisional component evidence `b26f0d5`. W1.2h and joint instance review remain open. |
```

### W1.2 sub-task table

```markdown
| W1.2a | Parties and key inventory: user, client app, device key store, FIDO authenticator, R2PS server (WSCA) per context, HSM backend, out-of-band authority, administrator, configuration provider; keys per party and role (the per-role suite map) | §Parties | none | done · Peter approved the parties and key inventory on 2026-12-12 (`1ed2438`). CSK role clarification `a8b06cb`. |
| W1.2b | Honest behaviour per role: follows the spec variant, never stores the factor, fresh IVs, erasure on time, server checks; the user enters the PIN only into the genuine client | §Honest behaviour | W1.2a | done · Peter approved honest behaviour on 2026-12-12 (`9f0c017`). The knowledge factor is held only transiently in memory. |
| W1.2c | Network and insider attacker: full Dolev–Yao control, no TLS; insider clients in the same context and attacker-controlled contexts (decisions 1–2) | §Attacker | W1.2a | done · Peter approved network and insider scope on 2026-12-12 (`7f1c62b`). |
| W1.2d | Corruption and device events: device extraction, signing access, UV-gated operation, DE-PWD operation, factor leak, database leak, server control, session reveal, out-of-band authority compromise, administrator compromise; for each, what it reveals or grants and which goals it excludes | §Corruption | W1.2a, W1.1 | doing · Draft corruption and device events `415cfc2`. Review capability and exposure scopes. |
| W1.2e | Timing and adaptivity: static or adaptive; before, during or after a session; compromise after completion for forward secrecy; allowed corruptions per goal (feeds W1.4) | §Timing | W1.2d, W1.1 | doing · Draft adaptive timing `415cfc2`. Review per-goal cutoffs against `bb150a6`. |
| W1.2f | Clock model: `iat` windows, skew bound, session, token and reservation expiry; whose clock counts; client clock untrusted | §Clock | W1.2a | done · Peter approved the clock model and timestamp amendment on 2026-12-12 (`106b868`). Editorial integration remains separate. |
| W1.2g | Erasure model: what each endpoint erases and when (ephemeral keys, CEK, session keys, OPAQUE state, reservations), as events | §Erasure | W1.2a | done · Peter approved endpoint erasure on 2026-12-12 (`56eaf12`). |
| W1.2h | Protocol state and persistence, replay cache (A2), accounting interface (A1), credential generations and one logical server. Restart is outside scope. | §State | W1.2a | doing · Draft state model `3b0c563`, `921926a`, `bb150a6`. Slot identity, concurrency and update decisions recorded. Full state text awaits review. |
| W1.2i | Trust contracts and bootstrapping: context keys and configuration, out-of-band authorization issuance, administrator-unlock authentication; compliance tokens as an out-of-scope trusted input (decision 3) | §Trust contracts (A3) | W1.2a | doing · Draft trust contracts and bootstrapping `824f4f5`. Review the binding supplied by each authority. |
| W1.2j | Document exclusions for availability and DoS, side channels, physical attacks beyond extraction, quantum attackers, metadata privacy and the compliance verifier (decisions 3–6). Keep the treatment of co-resident malware in `WSCA-POLICY.md` as recommendations outside the proved bound. | §Out of scope | none | doing · Draft scope exclusions `824f4f5`. Confirm their application to the selected claims. |
| W1.2k | Number, justify, assign an owner to and identify the dependent goals for each assumption. Register policy layers and their applicability alongside A1–A7, including the A6 and A7 subdivisions. Record the proposed A8 local FIDO2 guarantee separately. Distinguish cryptographic from operational assumptions. | §Assumptions | W1.2b–W1.2j | doing · Draft operational and cryptographic assumption registers `824f4f5`, `bb150a6`. Review owners and dependencies. |
| W1.2l | Evaluate stolen device, phished PIN, malware, database breach, server compromise, malicious insider client and compromised out-of-band channel against the applicable interface clauses. State which goals must hold for every conforming policy without fixing deployment values. Peter confirms the scenario table. | §Scenarios | W1.2d, W1.2e, W1.1 | doing · Draft scenario analysis `b103f0a`. Review against the selected policy layers and goal branches. |
| W1.2m | Consistency and handover: TM-1 to TM-3 updated; every event is used by some goal; Codex review; threat-model hash ready for W1.9 | Review record | W1.2a–W1.2l | doing · Draft consistency record `61b1cd6` and handover `bec0eaf`. Candidate hash only. Recheck event coverage and TM-1–3 after review. |
```

### WP2

```markdown
| W2.1 | `GAPS-LEDGER.md`: one current row per gap, with disposition (spec fix, assumption, "proof obligation assigned" or editorial), owner, closure evidence (PLAN §5.5) and goals; history kept separately; gap 8 split into 8a and 8b; gap 2 closes through the OPAQUE module of the policy interface (PI-2 to PI-4) | W1.5 | Ledger committed and matching the gaps table | Agent | doing · Draft ledger `c8dafe7` covers 19 numbers in 20 rows at revision 40. Gap 8 is split, gap 2 is an assumption and 18 numbers remain open. |
| W2.2 | Fix text for each spec-fix gap, one local commit per gap | W2.1 | Commits on `formal-proof` | Agent | doing · Local draft amendments `0184205` through `8106556` cover 16 gaps. Candidate 19 at `c8dafe7` remains open. Selection and integration on formal-proof pending. |
| W2.4 | Reuse search: ES384 and ES512 support in FIDO2 authenticators; Apple and Google P-384 hardware status (Peter's report) | W0.5 | `REUSE.md` entry | Agent | doing · Draft reuse entry `bec0eaf` covers FIDO metadata and platform key support. Device-specific tests and REUSE integration pending. |
| W2.5 | Gap 10 profile text: per-role suite map, full OPAQUE configuration, 32-byte CEK derivation, FIDO and DE-PWD HKDF inputs, known-answer vectors | W2.4, W2.7 | Spec commit and vectors | Agent, Peter | doing · Draft suite and identifier text `915f28e`, `5d92846`. Vectors `0d6f046` agree on 47 fields in 11 cases. S256 uses host Lisp outside certification. W2.7 and profile decisions pending. |
| W2.8 | Policy requirements for the draft: the layered policy interface as normative requirements on WSCA policy ("a WSCA policy MUST …"), and the `WSCA-POLICY.md` recommendations, for *Security Considerations* or an appendix; one local commit | W1.11, W2.1 | Text committed; settled with Stefan in W2.3 | Agent, Peter | doing · Draft layered WSCA policy text `6dd15e2`. Settlement with Stefan under W2.3 pending. |
```

### WP3

```markdown
| W3.1 | Reuse check: reproduce DyLean natively on Lean 4.37-rc1; estimate the LeanDY port; search for Dolev–Yao work in ACL2. Equal budgets fixed for both candidates | W1.9 for G1, G2, G3 | `REUSE.md` entry with budgets | Agent | doing · Preliminary reuse and native build report `d44dcc9`. Equal budgets proposed. W1.9, budget agreement and REUSE entry pending. |
| W3.2 | ACL2 spike. The slice: 1FA and 2FA wrapping, OPAQUE `create_session` over the ideal aPAKE, one 2FA service. Within it:<br>- a deduction relation with a checker proved sound and complete for the slice;<br>- one secrecy invariant;<br>- one correspondence under interleaving;<br>- one handler step on received bytes;<br>- the gap 1 attack;<br>- the policy as a parameter: an `encapsulate` with the core and OPAQUE layers, and the recommended instance by functional instantiation | W3.1 | Certifies under the gate, or a documented failure | Agent | doing · Provisional fixed-receiver ACL2 V1 spike `6b4f5e0`. Integrated replay and wrapping results `da5b254`. Alternative receiver comparison remains open. |
| W3.3 | The same slice in DyLean (LeanDY as fallback), with the policy layers as hypothesis structures and the recommended instance | W3.1 | Builds with a clean axiom audit, or a documented failure | Agent | doing · Provisional DyLean spike `965b86e` on Lean 4.37.0-rc1. Build and 88 theorem audits passed. Align the compared variants before W3.4. |
| W3.4 | Report the metrics for both candidates (port time, proof effort, cold build, memory, assumptions, remaining obligations, uncovered rules, and how well each handles the policy parameter) and decide D-sym | W3.2, W3.3 | Decision in PLAN §4.4 | Peter | doing · Preliminary comparison `d44dcc9`, `6b4f5e0`, `965b86e`, `3a08c4d`. Recompare the revised ACL2 statements `da5b254` with Lean. Peter’s D-sym decision pending. |
```

### WP4

```markdown
| W4.1 | FIDO `create_session`: distinct key roles, gap 4 variants, relying-party checks; platform and roaming witnesses | W3.4 | Witnesses execute | Agent | doing · Provisional FIDO2 model `02818ae` and integrated observation results `da5b254` cover positive service witnesses and server challenges. Variant comparison and device evidence remain open. |
| W4.2 | G7 transitions and commit rule (enrolment, update, recovery) for both mechanisms, and temporary unlock as optional clause PI-O1; tests for a retry and an old finalize in flight | W3.4 | Witnesses and negative tests execute | Agent | doing · Provisional G7 transitions and witnesses `b591c50` cover both mechanisms, blocked recovery, updates, retry and unlock. Modeled write history `da5b254`. Provider and final reply links remain open. |
| W4.3 | Per-role suites, G9 receiver checks, two contexts sharing identifiers (G8) | W3.4, W2.5 | Witnesses execute | Agent | doing · Provisional G8 `a9f41ec` and G9 `5d3d979` with overlapping identifiers and mixed roles. Modeled receipt and operation observations `da5b254`. Deployment links remain open. |
| W4.7 | Full deduction relation for the selected algebra: terminating checker, soundness and completeness modulo equations, coverage table | W4.1–W4.4, W4.9 | Certified | Agent | doing · Provisional ACL2 checker `5d3d979` and integrated frame equivalences `da5b254`. Final algebra, observation contracts and D-sym choice remain open. |
| W4.9 | OPAQUE interface model (PLAN §5.3):<br>- OPRF keys per server seed, credential identifier and generation, with both gap 13 variants;<br>- registration evaluate and finalize;<br>- login KE1, KE2 and KE3, with the client learning the outcome at KE2;<br>- records and seed leakage on `db-leak`;<br>- DE-PWD effective inputs through the CAK device operation;<br>- one tested candidate per useful evaluation under the active key | W3.4, W1.1 | Honest registration and login witnesses execute under both gap 13 variants; under draft-04, an executable trace shows uncounted registration evaluations under the active key (gap 13 evidence); under the generation-specific variant, the same trace is invalid | Agent | doing · Provisional generation-specific OPAQUE model `f380ce0` covers mediated accounting, registration and login. The draft-04 comparison and full interface mapping remain open. |
```

### WP5

```markdown
| W5.2 | G3 symbolic secrecy and forward secrecy (matching endpoints, erasure) | Certified | Agent | doing · Provisional G3s `6b4f5e0`, `965b86e`, conditional OPAQUE G3f `a7024ee` and integrated CEK results `da5b254`. Remaining directions and exposure schedules open. |
| W5.3 | G1 and G4 correspondences, including injectivity and pending-request consumption | Certified | Agent | doing · Provisional G1 `6b4f5e0`, `965b86e`, `02818ae`, G4 `b0b5973` and integration `da5b254`. Separate G4b source, historical request identity and injection premises remain. |
| W5.4 | G2, G8, G9 receiver checks | Certified | Agent | doing · Provisional G2 `6b4f5e0`, `965b86e`, G8 `a9f41ec`, G9 `5d3d979` and modeled observation links `da5b254`. Dynamic dispatch and deployed checks remain open. |
| W5.7 | G6 under the device-operation interface, with the CAK cross-use lemma (8b) | Certified | Agent | doing · Provisional G6a coverage and conditional CAK separation `a7024ee`. The deployed device interface and computational G6b remain open. |
| W5.8 | `HANDLER-CONTRACT.md` from the freeze, with its hash pinned | Reviewed against the model | Agent | doing · Draft handler contract `ded0c8c` maps paired receivers and errors to evidence. Review against the selected model, then pin the post-W2.6 revision. |
| W5.10 | The recommended policy (PLAN §7.4) meets the policy interface: discharge the layer constraints for it, and obtain the concrete G5 bound for N, K and H by instantiation. Each W5 theorem cites only the layers it uses | Certified | Agent | doing · Provisional N/K and layer evidence `b26f0d5`, `f380ce0`, `67a5d5d`, conditional G5p `acbfc0a` and modeled observations `da5b254`. Joint policy satisfaction and provider links remain open. |
```

### WP6

```markdown
| W6.1 | Reuse evaluation: Kestrel `json`, `json-parser`, bridge, `std/strings/base64` | W5.8 | `REUSE.md` decision | Agent | doing · Reuse decision recorded for base64 `890d6b8` and JSON, UTF-8 and JOSE `a2862e4`, `e0e5861`. Reconcile with the frozen W5.8 contract. |
| W6.3 | JSON value domain, semantic equality, UTF-8, duplicate rejection | W6.1 | Certified | Agent | doing · Provisional pkg6 certification `e0e5861`. Six books cover JSON, UTF-8, recursive duplicate rejection and semantic equality. Final-path certification pending. |
| W6.4 | Compact serialisation keeping the original segments; `jwe_hash` | W6.2, W6.3 | Certified | Agent | doing · Provisional pkg7 certification `e0e5861`. Four books cover compact segments, original signing input, header parsing and jwe_hash. Final-path certification pending. |
| W6.5 | `LP()` and transcripts | W6.2 | Certified | Agent | doing · LP foundation `890d6b8` and provisional pkg8 certification `e0e5861`. Transcript results depend on the selected layouts. Final-path certification pending. |
| W6.6 | Partial parser, α and γ, defined post-state for every accepted or rejected input | W6.3–W6.5, W6.7 | Certified | Agent | todo · At `e0e5861` the W6.6 branch shares the wire foundation. No separate partial-parser, α/γ or total post-state certification at this pin. W6.7 still open. |
| W6.7 | WebAuthn trust boundary: proved codecs, or a trusted verifier with attestation policy and boundary tests (evaluate EverCBOR) | W2.6 | Decision and contract recorded | Agent, Peter | doing · Draft decision memo `604a85f` compares a trusted verifier with EverCBOR and native ACL2. Peter’s decision, attestation policy, user-handle treatment and boundary checks remain open. |
```

### WP8

```markdown
| W8.1 | Reuse audit at VCVio pin `1527575`, declaration by declaration | W2.6 | `REUSE.md` entry | Agent | doing · Draft reuse audit `c5517ea` at VCVio `1527575` checks 300 declarations. Record the entry and reconcile the build pin at W2.6. |
| W8.9 | LN-G: G5 budget and probability theorem for every policy meeting the interface (PLAN §5.6), stated in B and H, using the W8.10 outcome | W8.3, W4.4, W2.7, W8.10 | Proved | Agent | doing · Provisional conditional G5p proof `3ffb839`, report `acbfc0a`. All 37 theorem audits passed. W2.7, W8.10, C5 and A10 transfer remain open. |
```

## Consolidated entries for report/CERTIFICATION.md

Use the eleven entries below as one dated provisional batch in §5, in [merge-plan](MERGE-PLAN.md) order. Preserve the existing night-2 §5.3 from `e0e5861` exactly once. It currently follows the §6 instructions in that snapshot. Keep the §5 entries together without rewriting historical text. Use the next available number if 5.4 has been allocated. Do not copy the worker manifests or add these counts to the permanent totals. Follow §6 and [AUDIT](../../AUDIT.md) before publishing the final-path record.

The heading pin identifies the report commit. The body identifies the source run. Report and receipt paths in this block are relative to `proofs/report/`. W1.8 and W3.3 have no draft certification entries. Their checks are recorded in the status rows above.

```markdown
### 5.4 Provisional component and model evidence · 13 December 2026

These are provisional results from the individual source revisions. The integrated ACL2 run includes the earlier components. Its 261 project books comprise 140 attachments, 18 wire books, two policy books, 14 spike books and 87 model books. The joint load is an additional check. The Lean results use a separate toolchain. Final-path totals remain unchanged.

#### Policy interface · packages 9 and 10 · `b26f0d5`

Two self-contained ACL2 books certified on the 9950 from `5d63b93`. Package 9 proves generic OPAQUE interval accounting, the fixed-H corollary and the recommended N/K instance. Package 10 proves FIDO2 challenge single use and terminal rejection for arbitrary refusal filters and two witnesses. The longest book took 0.272 seconds. Both loaded together. These provisional results cover selected W1.11 obligations for W1.7, W1.8, W5.6 and W5.10. See `certification/2026-12-13-policy-check-codex.md` and `../acl2/receipts/5d63b93-9950-policy-*.log`. Count these two books in the summary after final-path certification.

#### W8.9 · Conditional G5p probability bound · `acbfc0a`

2026-12-13 · W8.9 LN-G · 9950 · provisional. Source `3ffb839`, Lean 4.36.0, VCVio `1527575`, Mathlib `fc4f59e`. Eight modules built in 7.697 s with cached dependencies. All 37 theorem axiom reports passed. G5p expected top-q and point bounds, uniform specialization and attained numerical witness. A10 and C5 transfer, W2.7 and W8.10 remain conditional. See `certification/2026-12-13-g5p-lean.md`.

#### W3.2 · V1 ACL2 symbolic comparison · `6b4f5e0`

From `da95225`, 13 provisional books under `acl2/spike/` certified with 10 unchanged project dependencies. They cover deduction for the projected observation lists, fixed-receiver G1a/G1b, G2, ordinary G3s, the N/K policy instance, a byte-level 2FA receiver and positive trace witnesses. The cold project run took 3.761 s. The longest spike book took 0.430 s. The weakened variant remains uncovered. See `certification/2026-12-13-w3.2-acl2-spike.md` and `../acl2/receipts/da95225-9950-w32.log`. Recertify at the final path before updating permanent totals.

#### W4.9 · Generation-specific OPAQUE accounting · `f380ce0`

From `39e85d6`, eight provisional books under `acl2/model/` certified with four unchanged project dependencies in 1.588 s. G5o holds at every prefix under the mediated interface contract. Both the pkg9 N/K and concurrent witness instances certified. The maximum book time was 0.526 s. W4.9 remains partial. See `certification/2026-12-13-w4.9-opaque-model.md` and `../acl2/receipts/39e85d6-9950-w49.log`.

#### W4.2 · Credential changes · `b591c50`

From `3a012c7`, eleven provisional G7 books certified with pkg9 in 3.875 s. Maximum book time 2.853 s. Both mechanisms reached authorized first installation, update and blocked recovery. Retry, in-flight completion, response loss, cancellation, unlock and revocation checks passed. The full update task and blocked-only recovery are provisional. See `certification/2026-12-13-w4.2-credential-change.md` and `../acl2/receipts/3a012c7-9950-w42.log`.

#### W4.3 · Context separation · `a9f41ec`

From `fc6ba35`, seven provisional books under `acl2/model/ctx-*` certified with six unchanged dependencies in 2.975 s. The longest book took 0.405 s. G8a separates verified evidence under disjoint actual keys and scoped configuration. G8b preserves the full other-context projection through arbitrary local write batches. Paired contexts with equal local identifiers passed both factor fixtures. See `certification/2026-12-13-w4.3-context-separation.md` and `../acl2/receipts/fc6ba35-9950-w43.log`.

#### G9 and W4.7 · Suite checks and deduction · `5d3d979`

From `ff88f12`, 17 provisional books certified with 26 project dependencies in 4.798 s. Maximum book time 0.503 s. Stagewise suite checks, wire projections and no downgrade certified for the selected receiver. `dy-iff` proves termination-backed decision equivalence over arbitrary initial frames in the canonical algebra. FIDO2 uses the unmerged `02818ae` shapes. Recheck after integration. See `certification/2026-12-13-g9-w4.7.md` and `../acl2/receipts/ff88f12-9950-wg9.log`.

#### W4.1 · FIDO2 model · `02818ae`

2026-12-13 · W4.1 · 9950 · provisional. V1 FIDO2 factor agreement and server challenge single use, positive receiver only. 9 books, 69 top-level theorems, 41/41 with prerequisites, fresh joint load passed. Source `f537180`, ACL2 `bc6f4f49` development books, 4.059 s wall, peak child RSS 455564 KiB. See `certification/2026-12-13-w4.1-fido-model.md`. Alternative receiver questions remain open.

#### W5.3 · Client response authentication · `b0b5973`

2026-12-13 · W5.3 client G4 · 9950 · provisional. Source `ec01640`, ACL2 `bc6f4f49` development books. All 52 project books passed in 4.760 s, including 11 new books and 62 top-level theorems. Fresh joint load passed. G4a local uniqueness, G4b protected origin, and stronger injectivity and exact binding with separate history premises. Two successes and two protected errors. See `certification/2026-12-13-g4-response-auth.md`.

#### W5.7 and W5.2 · Device coverage and later exposure · `a7024ee`

2026-12-13 · W5.7 G6a and W5.2 OPAQUE G3f · 9950 · provisional. Source `7138925`, ACL2 `bc6f4f49` development books. All 63 books passed in 5.250 s. Eleven new books, 84 top-level theorems, fresh joint load passed. Shared CAK separation requires the declared device contract. Later compromise requires the selected C5 profile and both erasures. See `certification/2026-12-13-g6-g3f.md`.

#### Integrated ACL2 model · `da5b254`

2026-12-13 · 9950 · `75db33b` · ACL2 8.7 · 261 project books plus one joint load passed from a clean project stage. Wall 119.305 s, maximum book 15.210 s, peak 646,920 KiB. Receipt `../acl2/receipts/75db33b-9950-model.log`. Provisional until final-path rebuild and contract review.
```

## Consolidated entries for REUSE.md

Insert this dated block immediately after the log introduction. It contains fifteen draft entries in merge-plan order, including W2.4 from [the handover](HANDOVER.md). Keep the existing W6.1 and W6.3–5 night-2 section from `e0e5861` once. Heading pins identify report commits. Local paths are relative to `proofs/` unless explicitly qualified. W1.8, W2.5 and W6.7 have separate reports but no draft reuse sections at these pins. The provisional framework comparison records a proposal for equal budgets, with the decision still open.

```markdown
## 2026-12-13 · R2PS reuse decisions and provisional model work

### Policy interface · packages 9 and 10 · `b26f0d5`

Before coding, searched the tracked Community Books at `bc6f4f49` for transition systems, invariants, k-induction, quantified definitions and Kestrel interfaces. Examined `tools/k-induction.lisp`, `misc/invariants.lisp`, `std/util/define-sk.lisp` and `kestrel/soft/define-sk2.lisp`. The first two provide induction and invariant tooling. The latter two support quantified specifications and second-order definitions. None of the candidates supplies the R2PS interval or reservation semantics. Structural induction over finite lists, an arbitrary challenge identifier, native ACL2 encapsulation and functional instantiation suffice here. The books introduce only the policy-specific state, transitions, witnesses and proofs. No private dependencies were needed.

### W3.1 · Symbolic framework comparison · `d44dcc9`

Compared DyLean `066c6f9`, LeanDY `e070598` and ACL2 Books `bc6f4f49`. Both Lean pins build natively. Four previously audited DyLean security theorems and 39 newly audited LeanDY declarations meet the three-axiom rule. DyLean's example sanity proof uses native evaluation. LeanDY's total trace choice is uninhabited. A scratch 4.36 build found five direct LeanDY compatibility issues and two failing DyLean modules. No ready ACL2 symbolic protocol deduction library was found. Reuse FTY and Kestrel interfaces and compare ACL2 against native DyLean with an identical executable checker obligation, policy instance and trace slice. Proposed range 48–80 active engineering hours each, pending approval. See [W3.1 evidence and survey](report/reuse/W3.1-dsym-reuse.md) for measurements, references, port estimates and open decisions.

### W8.1 · VCVio inventory · `c5517ea`

**2026-12-13 · W8.1 · VCVio build-pin inventory ahead of W2.6.** Searched 2,073 tracked Lean files at `1527575657c5805f3cbe75c5ebd9e177825f90bb` with Mathlib `fc4f59e` and Lean 4.36.0. Checked 300 declarations from 74 source files. All transitive axiom sets are subsets of propext, Classical.choice and Quot.sound. Reuse EUF/SUF games, canonical wire transport under its hypotheses, PKE/KEM/MAC/PRF definitions, ROM, UC, resource and collision lemmas. Treat generic group bounds as restricted-model results. Adapt the nonce example to the actual law. No AEAD-AD integrity game, Gap-CDH decision oracle, one-more DH game or aPAKE functionality was found. ElGamal’s shared-key sampler does not answer DDH decision queries. Keep interop outside the proof imports. See [the declaration audit](report/reuse/W8.1-vcvio-audit.md) for search terms, limitations, pins, estimates and receipts.

### W2.4 · Authenticator and platform support · `bec0eaf`

**Decision for gap 10.** Reuse the per-role map. Offer only identifiers consistent with the configured credential profile. Check the returned algorithm and key curve. Verify each supported model and firmware in the intended client stack, including the separate CSK path. No device was tested here.

**Authenticator inventory.** [FIDO MDS](https://fidoalliance.org/metadata/) [BLOB](https://mds.fidoalliance.org/) 309, next update 2027-01-01, SHA-256 `8e70fff154924c541323a88f0140c9f48d404904564eb2457537c8262bfcaeb9`. Verified the RS256 signature, certificate chain and hostname. No revocation or deployment trust assessment. Of 557 entries, 384 declare `protocolFamily=fido2`. Count each entry once per [metadata algorithm](https://fidoalliance.org/specs/common-specs/fido-registry-v2.3-ps-20260105.html) regardless of certification or variant.

| Credential algorithm | `authenticationAlgorithms` | Matching reported GetInfo entries | Example |
|---|---|---|---|
| ES384 | `secp384r1_ecdsa_sha384_raw` · 83 | 83 with −35 | YubiKey 5 Series with NFC KVZR57. [Yubico](https://developers.yubico.com/WebAuthn/WebAuthn_Developer_Guide/Algorithms.html) lists ES384 from firmware 5.6. |
| ES512 | `secp521r1_ecdsa_sha512_raw` · 5 | 5 with −36 | ID-One Key and IDEMIA Cosmo FIDO R2 USB-C FIPS E. One of the five is a draft entry marked NOT_FIDO_CERTIFIED. |

All five also advertise ES384. For 117 FIDO2 entries the algorithm list in the recorded [CTAP GetInfo](https://fidoalliance.org/specs/fido-v2.3-ps-20260226/fido-client-to-authenticator-protocol-v2.3-ps-20260226.html#authenticatorGetInfo) is absent or empty. Metadata cannot establish installed market share or live interoperability.

**Identifier choice.** [IANA COSE](https://www.iana.org/assignments/cose/) marks −35 and −36 deprecated and registers ESP384 (−51) and ESP512 (−52). [WebAuthn Level 3](https://www.w3.org/TR/webauthn-3/#dom-publickeycredentialcreationoptions-pubkeycredparams) advises retaining −35 and −36 for compatibility in `pubKeyCredParams`. None of the recorded GetInfo lists advertised −51 or −52. Keep JOSE identifiers separate.

**Platform boundary.** [Apple Security](https://developer.apple.com/documentation/security/protecting-keys-with-the-secure-enclave) documents P-256 for Secure Enclave EC keys. General CryptoKit P-384 support does not demonstrate enclave storage. [Android KeyMint](https://android.googlesource.com/platform/hardware/interfaces/+/refs/heads/main/security/keymint/aidl/android/hardware/security/keymint/IKeyMintDevice.aidl#99) requires P-384 and P-521 in the TEE. The [StrongBox baseline](https://developer.android.com/privacy-and-security/keystore) specifies P-256 for ECDSA/ECDH. I found no evidence in these sources establishing a general Apple Secure Enclave or Google StrongBox P-384 rollout, or corresponding platform passkey support. Require device-specific key and operation evidence before changing those roles.

### W3.3 · DyLean comparison · `965b86e`

Searched W3.1 at `d44dcc9`, DyLean `066c6f9` under `DY/Bytes`, `DY/Trace` and `DY/EquationalTheory`, the W1.4 draft at `61b1cd6`, pkg9 at `b26f0d5` and night-2 pkg7 at `e0e5861`. Reused the DyLean symbolic byte container, chronological observations and attacker least-fixed-point induction. Supplied slice-specific terms, ideal interfaces, state transitions and layered policy obligations. The framework lacks a ready R2PS handler correspondence or OPAQUE continuation and policy model. Keep DyLean as a W3.4 candidate with the explicit ACL2 transfer cost. The V1 project at `55628f0` built in 6.73 s and the audit passed all 88 named theorems, including reachability. See `report/reuse/2026-12-13-w3.3-dylean-spike.md`.

### W8.9 · Conditional G5p probability bound · `acbfc0a`

The W8.1 VCVio audit and a search of the pinned probability and uniform-sampling modules identified the following declarations. The project reuses their exact semantics.

| Module | Declarations used |
| --- | --- |
| `VCVio.OracleComp.ProbComp.Basic`, `VCVio.OracleComp.OracleComp` | `ProbComp`, the `OracleComp` specialization for uniform finite draws |
| `VCVio.OracleComp.Support` | `OracleComp.support_finite` |
| `VCVio.OracleComp.EvalDist.Sum` | `OracleComp.prEvent_eq_tsum_ite`, `OracleComp.prEvent_bind_eq_tsum`, `OracleComp.tsum_prEvent_eq_one` |
| `VCVio.EvalDist.ProbabilityBounds` | `prEvent_bind_le_of_forall_le_of_support`, `prEvent_mono_of_support`, `prEvent_exists_finset_le_card_mul` |
| `VCVio.OracleComp.Constructions.SampleableType.Measure` | `SampleableType.prEvent_uniformSample`, `SampleableType.prEvent_uniformSample_eq_singleton` |
| `PolyFun.Control.Monad.Measure.Event` | `prEvent`, `prEvent_map`, `prEvent_le_one`, `prEvent_congr`, `prEvent_mono` |

Mathlib supplies finite sets, suprema, cardinalities and extended nonnegative real sums. New development covers accounting translation, conditional mass, the ideal contract and its probability consequences. No upstream changes.

### W3.2 · V1 ACL2 symbolic comparison · `6b4f5e0`

Reused the W3.1 search at `d44dcc9` and checked the pinned ACL2 tree for deduction, unification and closure books. The unifiers address term matching and the ABNF closure library addresses grammar operations. Neither supplied the required protocol deduction theorem. Used native list induction and a slice-specific proof-tree relation. Included unchanged `policy/pkg9/opaque` and `wire/pkg7/header` with its dependencies. The former supplied the accounting contract and N/K instance. The latter supplied concrete parsing and hashing. No additional symbolic framework or upstream edits were required.

### W4.9 · Generation-specific OPAQUE accounting · `f380ce0`

A filename search of the pinned ACL2 tree for OPAQUE, OPRF, password and HMAC books found no ready-made interface for this accounting obligation. Reused the abstract pkg9 policy and N/K implementation via the unchanged W3.2 policy book. Added the ticket ledger, a finite-list injection lemma, a prefix proof and a second policy witness. The protocol interface uses ideal references.

### W4.2 · Credential changes · `b591c50`

Reused pkg9's N/K admission, transition, permanent block and administrative unlock machinery. The pinned ACL2 filename search for credential, enrolment and revocation books found no equivalent lifecycle. Added explicit scoped change commands, provider evidence, authority consumption, installation observations and arbitrary-history proofs. OPAQUE and FIDO2 completion are contract inputs. Integration with the independent session models remains separate.

### W4.3 · Context separation · `a9f41ec`

Reused pkg2 Base64url injectivity and decoding, pkg4 JOSE OtherInfo construction, pkg8 round-trip parsing and the system character-code conversions. The pinned system-book filename search for R2PS, JOSE and JWE found no standalone protocol model. Added scoped provider evidence and a local write projection. W3.2 uses a single-context session selector, so this slice supplies a separate multi-context lookup and leaves the spike unchanged.

### G9 and W4.7 · Suite checks and deduction · `5d3d979`

Reused pkg2, pkg6 and pkg7 for header decoding and the W3.2 operator, key, proof and observation conventions. Extended the spike with explicit finite analysis, canonical DH terms and reusable symbolic views. Proved agreement with `ds-iff` on the original ready frames. The pinned ACL2 filename search found Milawa deduction and bit-vector saturation libraries with different purposes. No external symbolic engine or changes to the spike were required.

### W4.1 · FIDO2 model · `02818ae`

W4.1 searched the ACL2 repository at `f380ce0` and the designated Community Books tree for FIDO2, WebAuthn, assertion and challenge handling. The prehash framing work does not supply a WebAuthn credential contract. Reused pkg10's selected challenge transition, the V1 deduction, dispatch, receiver, replay, policy and session machinery, plus the existing examples. Included the W4.9 OPAQUE books unchanged. Added local contracts for token, assertion, A8 evidence and authenticated agreement. No new primitive implementation or upstream changes.

### W5.3 · Client response authentication · `b0b5973`

W5.3 searched `02818ae` for response constructors, pending state, server signing and wire inputs. V1 `sp-response` covers the OPAQUE continuation. The dual-mode client receipt, pending state and response-input provenance required new books. Reused `sp-required` from the spike mode map and checked the success fields against the V1 witness. Jointly loaded W4.1 and dependencies unchanged. Added local ideal response contracts following `4ef7081` and `0183b96`. No primitive library or upstream changes.

### W5.7 and W5.2 · Device coverage and later exposure · `a7024ee`

Searched ACL2 sources at `b0b5973` for DE-PWD, forward secrecy and erasure. The wire and attachment books cover framing and primitive interfaces. The OPAQUE model supplies policy and domain facts. Reused the spike deduction relation, completeness theorem, observation frame, shape and key-source lemmas, confirmation chain and V1 run. Loaded the existing response and FIDO2 books unchanged. New work covers reference sets, scoped device views, combined analysis, two-sided erasure and conditional exposure. No new cryptographic implementation or upstream changes.

### Integrated ACL2 model · `da5b254`

Reuse the bounded replay proof, separate session/CEK constructors, FIDO2 and R observation bridges, and exactness proofs in `spike/channel` and `model/mi-*` at `75db33b`. Keep source, request identity and injection premises separate for G4b. Require W5.10 provider and observation links before end-to-end use. The Lean spike and the older request-only digest projections need a common transcript decision.
```
