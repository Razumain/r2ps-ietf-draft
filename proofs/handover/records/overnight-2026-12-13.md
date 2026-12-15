# R2PS overnight run, 2026-12-13

> **FIRST READ (2 pages plus tables):** [w1.2/PROVISIONAL-FINAL-fdbc5e2.md](w1.2/PROVISIONAL-FINAL-fdbc5e2.md), the consolidated provisional proof status. Final branch `codex/provisional-final` at `fdbc5e2` (517 ACL2 books certified together in 280 s; includes generic G7 and all W7.4 refinement blocks) merges the integrated ACL2 model, the handlers and refinement, and the Lean replay.
> - **Build:** all 467 ACL2 books certified together from a clean archive in 249 s. All three Lean projects (statements and replay, G5p, DyLean) built and audited, using only the standard axioms. W7.4b re-ran unchanged against the event-coverage model.
> - **The report's three decisions for you:**
>   1. keep the S384 response-grammar extension;
>   2. count G7 as generic: done overnight on `codex/g7-generic` at `54feabb`, with all six G7 theorems generic and the N/K versions recovered exactly;
>   3. resolve the six events outside trace v1.1 and the extra receipt and rejection in four race or expiry samples.
> - **Still open:** the end-to-end L3 → L1 transfer for concurrent cycles and general failure histories, generic G7, and joint policy conformance. `formal-proof` is untouched at `bc958ad`.

> **For merging:** [w1.2/MERGE-PLAN-bae08d3.md](w1.2/MERGE-PLAN-bae08d3.md).
> - All 11 branch tips and their 55 pairs simulate cleanly into `formal-proof`. Nothing is merged.
> - All 494 source and certificate digests match.
> - The projected final run is 261 books.
> - It separates the evidence that is ready from the provisional parts (D-sym, statements, decisions), and lists your three-dependency decision and the bounded-heap settings.

> **Integrated ACL2 model:** [w1.2/model-integration-da5b254.md](w1.2/model-integration-da5b254.md), branch `codex/model-integration` at `da5b254`.
> - All 261 books certify jointly from a clean archive in 119 s, slowest 15.2 s.
> - It has one coverage table with a row per goal: G1a, G1b, G1b-FIDO2, G2, G3s, G3f, G4a, G4b (split into four rows), G5o, G5f, G6a, G7, G8a, G8b and G9. Each row gives the theorems, the premises and contracts, and what stays open.
> - The fidelity points are addressed:
>   - A2 was already bounded, and signed-input and retention proofs are added;
>   - the CEKs are labelled separately, with G3s and G3f covering them;
>   - FIDO2 and response deduction bridges are added;
>   - G4b is split;
>   - G7–G9 have observation links.
> - **Still open:** W5.10 provider and observation links, a common header and suite profile, and the declined weakened-receiver checks for gaps 1, 4–6 and 13.

> **For the merge itself:** `codex/w1.2` at `cd3f1c4`, `proofs/report/w1.2/WORKPLAN-STATUS-PROPOSAL.md`. It has 51 replacement WORKPLAN rows, 11 CERTIFICATION entries and 15 REUSE entries, in merge-plan order and ready to paste. codex-helper is done for the night.

> **Read second, after the handover below:** [w1.2/statement-fidelity-3a08c4d.md](w1.2/statement-fidelity-3a08c4d.md), codex-helper's independent check of every provisional theorem against its goal draft. Main points:
> - The ACL2 and DyLean V1 results differ in the 1FA response hash, the replay clock, the signer condition and the wrapping keys, so they can't be swapped for each other.
> - G4b splits into three claims.
> - G5f's local half rests on A8.
> - G7, G8 and G9 still need links to observed writes, scope and executed operations.
> - There is no blanket vacuity.
>
> I forwarded the model-side points (the bounded A2 window, the derived CEK, the response hash, the G4b split, the link lemmas) to the integration worker.

> **Start here:** [w1.2/HANDOVER-bec0eaf.md](w1.2/HANDOVER-bec0eaf.md) has 30 ordered decisions for you. 1–9 unblock the G1–G3 comparison. It also gives the W1.9 threat-model hash candidate `84c2d1ad…` over GOALS L31–575 at `bec0eaf`, to recompute after your decisions. Everything below is the detail.

*Kept by claude-r2ps-main while Peter sleeps. Nothing is merged into `formal-proof`, pushed or opened as a PR. All merges wait for Peter.*

## Done and reviewed

### Night-2 wire-format proofs (codex-p-proof-work)
- Branch `codex/night-2` at `e0e5861`, worktree `~/r2ps-wt-night2`, clean.
- **What it proved:** 13 ACL2 books in pkg6–8.
  - W6.3, JSON: Kestrel parser reused, strict UTF-8, duplicates rejected at any depth.
  - W6.4, compact serialisation and `jwe_hash`: `jwe_hash` depends only on the first segment.
  - W6.5, transcript inventory: DE-PWD info and the Concat KDF input can be parsed only one way.
- **Size and speed:** 66 exported theorems and 65 vector checks. The slowest book took 0.373 s.
- **My review:** all 497 manifest lines pass, there are no forbidden forms, and I read the key theorems.
- **Findings, now in the gaps table:**
  - Gap 7 has a machine-checked counterexample for the FIDO2 transcript as written, plus proofs that two fix options each parse uniquely.
  - Gap 16 is new: the `apu`/`apv` byte encoding.
- **Decision for Peter at merge:** three dependency books need certifying in `/home/peter/acl2/books` (`unicode/utf8-decode`, `kestrel/json-parser/parse-json`, `kestrel/strings-light/split-chars-repeatedly`) before the final-path recertification.

### Policy-interface check (codex-po-policy-check)
- Branch `codex/policy-check` at `b26f0d5` (sources `5d63b93`), worktree `~/r2ps-wt-policy`, clean.
- **pkg9, OPAQUE accounting:**
  - The per-interval bound is proved generically: c ≤ B(h), and c ≤ max over B(0..H) for a prespecified H.
  - The recommended N/K policy meets the layer by functional instantiation, giving c ≤ min(K, N(h+1)).
  - No instance failure.
- **pkg10, FIDO2 challenges:** a challenge is accepted at most once, and never after it is consumed, invalidated, cancelled or expired, under any refusal filter.
- **My review:** no forbidden forms, all four hashes match, and I read the key theorems.
- **Wording points for Peter's W1.11 review (raised by the model, not settled):**
  1. **PI-4 with a decreasing B.** If B(h+1) < B(h), a reopening could leave existing charges above the new limit. Either require B to be nondecreasing, or allow a reopening only if the existing charges fit B(h+1). The recommended B is nondecreasing, so it is unaffected.
  2. **The block at K.** PLAN §7.4 says "blocked at K". WSCA-POLICY steps 3–4 let the last reservation finish, and the block applies when it closes without success. Align the PLAN wording with the steps.
  3. **Unlock with a pending run.** Can an administrator unlock at N cancel a live reservation? The model allows it, and the first action to commit wins. Decide whether the recommended policy permits it or waits for closure.
  4. **What counts as a reopening.** Freeing the single-attempt slot after a failed run is not a reopening, and does not increment h. Every applied unlock is one. Confirm this reading.

### Independent from-source certification (me), done
- **Result:** all 158 night-1 and night-2 R2PS books certified from source in a fresh path (`~/receipts/repro-2026-12-13`) with a fresh copy of the pinned books (`bc6f4f49`): `cert.pl` exit 0, 0 missing certificates, no forbidden forms.
- **Speed:** 44 s wall time with 16 jobs, a 625 MB per-process peak, and a slowest book of 16.9 s (Wycheproof ES512 tests), all under the 60 s rule.
- **Inputs checked:** the archive at `e0e5861` passed the manifest check before the certificates were deleted.
- **How the earlier attempts failed:** two attempts failed because my wrapper gave each of 24 parallel ACL2 processes a 63 GB SBCL heap. The books then failed at the end of `certify-book`, even though all their assertions passed.
- **Proposed `AUDIT.md` §3 note at merge:** "bound `SBCL_USER_ARGS --dynamic-space-size` per job when running `cert.pl -j`." The receipt is `~/receipts/repro-2026-12-13/receipt.log`, with the two failed attempts kept beside it.

## Gaps table (rev 33)
- **Gap 15 (new):** in 2FA, `jwe_hash` binds a request only to its session id, and that id is unique only within a context.
- **Gap 16 (new candidate):** the byte encoding of `apu`/`apv` in the 1FA Concat KDF is unspecified.
- **Gap 7:** night-2 evidence added.

### W8.1 VCVio audit (codex-p-proof-work)
- Branch `codex/w8.1` at `c5517ea`, report `proofs/report/reuse/W8.1-vcvio-audit.md`. The only change is the report.
- **Axioms:** 300 declarations in 74 files at VCVio `1527575`, Mathlib `fc4f59e` and Lean 4.36.0. Each passed `#check` and `#print axioms`, run twice with identical results, and used only the standard axioms.
- **What we can use:** the EUF-CMA and SUF-CMA games, including SUF split exactly into EUF plus a same-message term; the PKE, KEM, MAC and PRF games; CDH and DDH; ROM lazy sampling; query budgets and a tight birthday bound; an ε-parameterised UC statement; and the PRF-encryption nonce-repeat bound for the GCM IV term.
- **What's missing:**
  - an AEAD game with nonce and associated-data binding plus a forgery event;
  - Gap-CDH and one-more DH;
  - a compromise-aware aPAKE game. UAKE has no long-term compromise or forward secrecy.

  Under the contracts approach these stay assumptions or contracts. Nothing gets built in VCVio.
- **One caution:** VCVio's wire-signature theorem needs canonical encodings. The proof must therefore sign the protected bytes as transmitted, not parsed JSON values.

### W3.1 D-sym reuse report (codex-po-policy-check)
- Branch `codex/w3.1` at `d44dcc9`, report `proofs/report/reuse/W3.1-dsym-reuse.md`.
- **Recommendation:** spike ACL2 against native DyLean on 4.37.0-rc1, kept separate from the VCVio 4.36 stack. Its provisional estimate for the full framework is 48–80 active engineering hours each, which is for you to fix in W3.4.
- **LeanDY:**
  - It builds natively, and the 39 audited declarations use only the permitted axioms.
  - Porting to 4.36 is an estimated 40–100 h: five direct incompatibilities, three left after a scratch patch.
  - **Important finding:** LeanDY's `ChoiceFn` is uninhabited. Lean proves `False` from any `ChoiceFn`, so its `transition_valid` runner can never witness a run. This doesn't make its `valid_trace` theorems false, but anything stated through that runner is vacuous. LeanDY remains the fallback only.
- **DyLean:** moving it down to 4.36 failed in two modules. Its sanity checks use `native_decide`, which adds an extra axiom.
- **Neither framework** supplies an executable deduction checker for our slice.
- **Response:** both spikes must now exhibit a kernel-checked honest-run witness, with no `native_decide`, so their theorems are shown to be non-vacuous.

### W3.3 DyLean spike (codex-p-proof-work), provisional
- Branch `codex/w3.3` at `965b86e` (sources `55628f0`). Report `proofs/report/reuse/2026-12-13-w3.3-dylean-spike.md`. Project `proofs/lean/spike-dylean`, about 1,600 lines across 11 files.
- **Model:** it uses DyLean's attacker-knowledge theorem.
  - Valid traces are built step by step from enabled events, and the attacker can present any message it can derive.
  - The ideal-aPAKE contract says the attacker shares the session key exactly when the client is the insider, the session is unmatched, or a guess has already succeeded.
  - Policy charges go through the contract, generic in B(h).
- **Proved (V1 slice):**
  - G1a: an injective occurrence map, with no key-exposure exception.
  - G1b: verified KE3, live session, replay insertion and ticket consumption, holding even for the insider.
  - G2 with a fixed service map.
  - G3s for the session key, with the separate CEK as its own term.
  - `charged_guess`: every successful guess was charged and stayed under B(h). The N/K instance passes.
- **Gap 1:** with the fix switched off, the spike proves only protected-origin correspondence and the exposure conditions an attack would need. It found no attack trace in the slice.
- **Non-vacuity:** kernel-checked witnesses for both settings of the gap 1 flag. They include the 1FA response, both modes, the insider, an exposed key and a successful policy path.
- **Audit:** 88 theorems and 10 definitions use only the allowed axioms. Cold build 6.7 s, 1.5 GB peak. Replaying from an independent `git archive` gave identical results.
- **Still open:** refinement to ACL2, replay-cache eviction, erasure, and computational transfer.
- **My review:** I read the trace, protocol and knowledge modules and found no vacuity trick. Your review of the contracts (especially `Binding`) decides whether it stands.
- **Next for codex-p-proof-work:** W1.8, type-checking the G1–G9 statement interface in Lean and validating the W1.7 witnesses. This is the critical path to W1.9.

### W3.2 ACL2 spike (codex-po-policy-check), provisional
- Branch `codex/w3.2`: merge `b057188`, sources `da95225`, evidence `6b4f5e0`. Report `proofs/report/certification/2026-12-13-w3.2-acl2-spike.md`.
- **Size:** 13 books, about 1,300 lines, 83 theorems. Cold run 3.8 s, 450 MB peak. 26 digests verified, no forbidden forms.
- **Proved (V1 slice):**
  - G1a: an injective occurrence map, with no session-key exception.
  - G1b, including the insider.
  - G2.
  - G3s indexed by observation prefix, plus a separate theorem for private data.
- **Deduction:** the checker is proved sound and complete (`ds-iff`) for all of the model's observation frames.
- **Reuse:** pkg9 is used by functional instantiation, and the night-2 compact-header and `jwe_hash` books link to the receiver step. No cross-prover assumption is needed.
- **Non-vacuity:** a trace-valid run with two interleaved clients, 1FA replies, verified KE3 and two service accepts in one session, plus a separate insider run.
- **Still missing:** the weakened gap 1 variant and its attack trace. Verified opening, unique inner interpretation and positive match are contract inputs.

### Provisional D-sym choice for tonight: ACL2
- Both spikes reached the same V1 goals. I chose ACL2 for continuing tonight, for three reasons:
  - L3 refining L1 is then an ACL2 theorem (PLAN §4.5);
  - it reuses the certified wire, crypto and policy books with no cross-prover link;
  - it has the proved sound and complete deduction checker.
- DyLean's advantages are Lean's link to the computational side and its gap 1 analysis.
- **This is your decision in W3.4.** The ACL2 work tonight is redone if you choose DyLean.
- **Next for codex-po-policy-check:**
  - finish the gap 1 variant in ACL2;
  - W4.9, the OPAQUE interface model with both gap 13 variants. The expectation is that draft-04 yields an uncharged-evaluation counterexample, and generation-specific identifiers prove the B(h) bound.

### W4.9 OPAQUE model, part 1 (codex-po-policy-check, ACL2), provisional
- Branch `codex/w3.2` at `f380ce0` (sources `39e85d6`). Report `proofs/report/certification/2026-12-13-w4.9-opaque-model.md`. 8 new books in `proofs/acl2/model/`, certified in 1.6 s, with no forbidden forms.
- **Proved, with generation-specific identifiers (the recommended gap 13 fix):** r ≤ c ≤ B(h) on every prefix (`oa-g5o-at`). Distinct releases are at most charges, and charges are at most the budget. Both the N/K policy and a concurrent two-reservation policy instantiate the theorem.
- **Premises:** complete mediation and authorization. Key separation is symbolic. G5p, the probability part, stays with Lean.
- **Not done:**
  - the draft-04 gap 13 variant;
  - the weakened gap 1 receiver.

  The worker declined both as "vulnerability investigations / attack traces". I re-asked them as plain premise checks on the specification model (is complete mediation reachable-violated for draft-04, and is G1a's tuple equality violated without fix1), and told it to say so plainly if its policy rules them out. Either way, the gap 13 and gap 1 decisions stay open for you and Stefan.
- **Then:** W4.3, G8 context separation, stating exactly which uniqueness or binding premise gaps 15 and 16 need.

### W1.8 statement type-check (codex-p-proof-work, Lean 4.36), done
- Branch `codex/w1.8`: sources `93e30ff`, report `67a5d5d`. Report `proofs/report/w1.8/2026-12-13-statement-typecheck.md`, plus `witness-index.psv`.
- **Elaborates:** G1–G9 and the policy layers.
- **Witness manifest:** all 178 case keys are kernel-checked, with valid references and arities. There are no undefined steps or arity errors.
- **Audit:** 66 theorems and 27 definitions use only the allowed axioms.
- **Issues to fix in the drafts** (sent to codex-helper):
  - some verdicts need generated state and reachability, so they become W5.10 obligations;
  - receipt links for SessionCreated, KE3Checked and GenerationChange;
  - key-to-record and installation evidence;
  - "pending" as a G4a conclusion, with G4b conditional on gap 8a;
  - authority links and the expiry clock.
- **Next for codex-p-proof-work:** W4.1, the FIDO2 create_session model in ACL2 (branch `codex/w4.1`): G1b-FIDO2, server-side G5f, premise checks for gaps 4, 5 and 6, and a non-vacuity witness.

### W4.6 W1.7 witnesses on the integrated model (codex-po-policy-check), provisional
- Branch `codex/model-integration` at `71c830d` (sources `47a8717`). Report `proofs/report/certification/2026-12-13-w4.6-w17.md` and the per-key `…-coverage.psv`.
- **Manifest agreement:** all 178 keys, steps, antecedents and projections match the manifest (`bb150a6`) and the Lean index (`67a5d5d`).
- **Executed:** 39 keys, at the symbolic projection level. All match, with no differences from the manifest.
- **Unsupported:** 139 keys. The main reasons:
  - the FIDO2 model has no separate platform-CSK or authenticator-managed-CSK profile (about 60 keys, which includes all 88 FIDO2 profile keys once overlaps count);
  - the response receiver accepts only ES256, so it cannot accept an S384 server signature;
  - W5.10 items: paired TestBound worlds, joint histories and provider links;
  - a few missing schemas, such as the 1FA public service and the protected-error private field.
- **Build:** a clean run of all 275 books passed in 121 s.
- **Next:** add the two FIDO2 CSK profiles and align the response-signature suite with the per-role map, then re-run the coverage.

### W7.4c refinement, part 3 (codex-p-proof-work), provisional
- Branch `codex/w7.4c` (from `ea7a840`): sources `ef8028e`, evidence `bbc9b7c`. Report `proofs/report/certification/2026-12-13-w7.4c.md`. 36 new books, additions only.
- **OPAQUE with failures and reopening.** `wc-main-simulation` derives one 17-event SP trace from an N=2, K=6 byte run: failure, expiry, unlock, a third release, then a verified login. The (interval, h, charges) states run (0,0,1) → (0,0,2) → (0,1,2) → (0,1,3) → (1,0,0). **There is no zero-epoch premise any more.**
- **G5o link:** `wc-g5o-prefix` and `wn-paid` link every recorded evaluation to distinct charge and release tickets across the reset.
- **FIDO2, platform CSK:** `uf-main-simulation` covers one consumed challenge, a matching signed input, admission and close. Byte retries at 80 and 195 reject with `:session-binding`, leaving state unchanged.
- **Neither lifecycle needs a supplied L1 schedule or clock map.**
- **Remaining premises:** a fixed subject, deployed N/K calls, fresh inputs, C5 coverage, atomic authority and time, and the provider contracts.
- **Build:** a cold rebuild of 305 books in 156 s, with the 62 legacy formulas unchanged.
- **Managed CSK, the final block:** `codex/w7.4c` at `fb03682`. `um-main-simulation` covers one managed-CSK lifecycle (challenge, finalize, private sign, close, replay). `um-dispatch-input` proves the JWS signing input is exactly equal at dispatch. Replays at 80 and 195 are rejected with state unchanged. 313 books rebuild cold in 157 s, with the 62 legacy formulas unchanged.
- **Still open:** general concurrent lifecycles. Provider authority, accurate logs and device semantics remain contracts.

### W5.10 layer-dependency audit (codex-po-policy-check), provisional
- `codex/model-integration` at `e35b1ad`. Report `proofs/report/certification/2026-12-13-w5.10-layers.md`. All 315 books and the joint load pass.
- **Method:** all 70 coverage theorems were mapped from ACL2 rule summaries and call closures, not by name.
- **OPAQUE layer:** all five constraints and both filter types match their admitted instances exactly.
- **Finding: G7 is not generic yet.** All six G7 statements reach the fixed N=2, K=4 instance, and `g7-both-rounds` uses the `nk-blocked` type rule. The G7 proofs therefore hold for the recommended policy, not yet for every policy meeting the interface. They need re-proving over the encapsulate.
- **Minor:** two G3s proofs reach `po-admit-bool` only through function admission, with no budget premise.
- **No other unlisted abstract obligation.** Full joint policy conformance remains open.

### W7.4b refinement, part 2 (codex-p-proof-work), provisional
- Branch `codex/w7.3`: sources `63260fc`, evidence `ea7a840`. Report `proofs/report/certification/2026-12-13-w7.4b.md`, with updated §4.2 statuses.
- **Unified OPAQUE simulation (`ul-main-simulation`):** arbitrary concrete histories of KE1/KE2, KE3, a sign send and dispatch, with stutters, then two real rejected probes through expiry. It yields one 10-event SP trace with paid opening, completion, session, matching label, injectivity and closure. **No supplied L1 schedule or clock map** is needed in this case.
- **Related results:**
  - `ul-expiry` covers delayed first delivery;
  - `ul-lifecycle` covers repeated sequential cycles;
  - `ul-nk-iff` proves N/K validity, but only for zero reopening epochs.
- **`l1ext`:** a conservative extension of the response grammar, with all 62 original response formulas unchanged. The byte-level G4a and G4b results are improved. All 15 successes, including FIDO2, enrolment and update, and both refusals pass.
- **Build:** a cold rebuild of 267 books in 138 s.
- **Still open:** general interleaving, failures, reopenings, exposures and the computational bridge.
- **Next:**
  - `codex/w7.4c`: failures and reopening (h > 0) in the unified simulation, with N/K validity and the G5o link, then one FIDO2 lifecycle;
  - codex-po-policy-check builds `codex/provisional-all` and writes **one consolidated status report**, `proofs/report/certification/2026-12-13-provisional-all.md`, meant as your first read.

### Evidence closure (codex-po-policy-check), provisional
- `codex/model-integration` at `3e5464d`. Report `proofs/report/certification/2026-12-13-evidence-closure.md`, plus a per-key PSV.
- **Incomplete cases:** all 12 are classified individually.
- **Conditional cases:** all 84 are grouped into 13 overlapping premise groups. **No unacknowledged premise:** every one is a stated GOALS contract or a W5.10 obligation. W5.10 must establish the concrete premises, including the G2 interpretation and G9 invalidity.
- The verdicts stay at 7 unconditional, 84 conditional and 12 incomplete.
- **Your draft decisions:**
  - the six GOALS events outside trace v1.1, at bb150a6 L627 and L646–648;
  - the additional receipt and rejection in the two race and two expiry samples.
- **Next:** a W5.10 layer-dependency audit, checking which policy layers each goal theorem actually uses against the GOALS dependency table. After W7.4b comes the joint `codex/provisional-all` build.

### Event coverage fixed (codex-po-policy-check), provisional
- `codex/model-integration`: model `8e05051`, data `10e8baf`, report `af595c9` (`proofs/report/certification/2026-12-13-event-coverage.md`). `codex/ln4-replay` is at `1b4aa2f`. Additions only.
- **Trace format 1.1:** adds the missing events as private annotations, with consistency proofs. `Pending.sent` (W1.3 L591) is now a required private fact.
- **Replay:**
  - all 103 traces (1,590 rows) pass `Inventory.traceOK` unconditionally, up from 62 unconditional, 40 conditional and 1 failure;
  - all projections match and the 257 public publications are preserved;
  - the v1 regression is byte-identical.
- **Branch evidence:** 7 cases unconditional, 84 conditional on specified external premises, 12 incomplete. **No W1.8 antecedent is intrinsically unsatisfiable.**
- **Draft issue for you:** six extended W1.8 event names are outside the trace vocabulary.
- **Build and audit:** a clean run of 314+1 ACL2 books, and 752 Lean declarations within the allowed axioms.
- **Next:**
  - close or classify the 12 incomplete cases;
  - group the 84 conditional cases by premise and flag any unacknowledged ones;
  - once W7.4b is done, build one `codex/provisional-all` branch and certify everything jointly.

### W7.4 refinement L3 → L1, part 1 (codex-p-proof-work), provisional and conditional
- Branch `codex/w7.3`: merge `ebf3be8` (with `d118e94`), sources `1030433`, evidence `dadfdeb`. Report `proofs/report/certification/2026-12-13-w7.4-refinement.md`, with the per-goal PLAN §4.2 table.
- **Size:** 53 new books, 147 exported theorems, 241 logic audits. Cold rebuild of all 227 books in 120 s.
- **Transferred conditionally:**
  - G1a and G1b, for OPAQUE and both FIDO2 profiles: `rx-g1-transfer` builds enabled L1 transactions from real prefix witnesses, with no L1 scheduling or validity assumptions. It does need explicit envelope, clock, draw and binding premises;
  - G1b's prior admission (`rh-byte-g1b`) and G2 (`r9-g2-dispatch`);
  - `rt-all-receipts` lifts signing, G7 writes, G9 routing, payment and the rejection frames to arbitrary concrete histories, under indexed premises;
  - G5o: every recorded release is paid for;
  - G8 and G4a/b only separately: G8 as a serial context projection, G4a/b for a single exchange.
- **Still OPEN:**
  - the full L3 → L1 simulation (`r-simulation` needs substantial schedule and representation premises);
  - successful FIDO2, enrolment and update replies, which exceed the L1 response grammar;
  - provider profiles, logging, computational conditions, persistence and final-path certification;
  - G3 and G6, out of scope.
- **Next:**
  - one unified simulation of the main OPAQUE lifecycle with minimal premises;
  - a conservative extension of the L1 response grammar, proved conservative;
  - an updated §4.2 table.

### LN4 cross-prover replay in Lean (codex-po-policy-check), provisional: an important finding
- Branch `codex/ln4-replay`: sources `8f45570`, report `8c593dc`. Report `proofs/report/certification/2026-12-13-ln4-replay.md`.
- **Inputs verified:** all 103 trace digests and 1,313 records check out, and 22 malformed controls were rejected.
- **Projections:** all 103 finite projections match.
- **Audit:** 721 declarations within the allowed axioms. Clean Lean run in 57 s.
- **Finding: projection agreement does not equal full statement agreement.** Only G2unknown and G2forbidden close outright. 62 traces pass unconditionally, and 40 more pass only given `Pending.sent`. The model's traces omit W1.3 events the statements need:
  - G4transport has no ClientSend;
  - positive G2 lacks EnvelopeChecked;
  - G8a has no BindingAt;
  - G3 has handles but no Observation rows.
- **Next:** the ACL2 worker adds these events to the model or exporter, with proofs that each matches the step it annotates, then re-exports and re-replays. Any antecedent that no faithful trace can satisfy becomes a draft issue.

### W7.3 executable handlers, development gate PASS (codex-p-proof-work), provisional
- Branch `codex/w7.3`: merge `7d15b60` (of `b299728` and `71c830d`), sources `a994b32`, evidence `e56cac9`. Report `proofs/report/certification/2026-12-13-w7.3-handlers.md`.
- **Size:** 29 handler books with 129 exported theorems. Cold rebuild of 117 books in 38 s, slowest 6 s.
- **Guards:** all 246 functions are guard-verified.
- **Byte scripts (S384), all passing:**
  - OPAQUE login and a one-shot sign;
  - replay and wrong mode;
  - a separate update task with both rounds, and a lost concluding reply;
  - charged failures and admission refusal;
  - grant enrolment and staleness;
  - FIDO2 registration, login, key agreement and update;
  - matched versus unmatched failures.
- **Proved:** the N/K policy attaches to the finite-cap accounting constraints. Handlers are total, rejections leave state unchanged, and slot writes are atomic.
- **Limits:**
  - OPAQUE, WebAuthn and local observations are trusted provider contracts;
  - random draws are deterministic, state typing is structural and commits are sequential;
  - no physical erasure, refinement or independent interop claim yet.
- **Next:** W7.4, L3 refines L1. The handler steps map to model steps under named good-event predicates (NoForgery, NoAEADForgery, Fresh, IVUnique), and the safety goals transfer. This fills the ACL2 half of the PLAN §4.2 transfer table.

### W5.9 trace schema and L1 exporter (codex-po-policy-check), provisional
- `codex/model-integration`: sources `fcfa250`, captures and evidence `d118e94`. Report `proofs/report/certification/2026-12-13-w5.9-traces.md`.
- **Schema:** `proofs/TRACE-SCHEMA.md` and `.json` pin `r2ps-trace-1` JSONL, covering all 56 W1.3 event signatures.
- **Exporter:** the ACL2 exporter has an observer-erasure proof and exact frame proofs. An independent checker validates the output.
- **Replay:** all 103 cases are exported to `proofs/report/w5.9/traces/` and replayed from disk, matching the W1.8 index. Two exports were byte-identical, and nine modified copies were rejected.
- **Build:** all 310 books passed from a clean archive.
- **Next:** a cross-prover replay of the 103 traces in the Lean statement interface (LN4 preview, A10 evidence). Mismatches are reported first.

### W4.6b coverage raised (codex-po-policy-check), provisional
- `codex/model-integration`: `a7fd6c6` adds 21 books, `8d67d1a` holds the evidence. Report `proofs/report/certification/2026-12-13-w4.6b.md` and the updated coverage PSV.
- **Coverage:** 103 W1.7 cases now execute, up from 39, with no projection differing from the manifest. 75 remain unsupported, mostly W5.10 items (joint histories, provider links, paired worlds).
- **FIDO2:** both CSK profiles, platform-managed and authenticator-managed through the sign extension, have G1a, G1b and witnesses. The managed contract binds caller, registration, handle and exact input through completion.
- **Suites:** G4a, G4b and G9 were rechecked on one suite-aware receipt, with ES384 and ES512 server signatures and ES256 client witnesses.
- **Build:** a clean rebuild of 296 books passed.
- **Next:** W5.9, a pinned trace schema plus an L1 exporter. The exporter must be proved not to leak beyond the observation function. All 103 executed cases get exported for later comparison with L3 (W7.5) and replay in Lean (LN4).

### W7.1 crypto interfaces (codex-p-proof-work, ACL2), provisional
- Branch `codex/w6.6`: sources `47fdcea`, evidence `b299728`. Report `proofs/report/certification/2026-12-13-w7.1-crypto-interfaces.md`.
- **Size:** 18 books with 8 encapsulates. All 93 books cold in 22.8 s.
- **Constraints:** 15, each mapped and discharged, at 10 functional-instantiation sites.
- **Covered:**
  - endpoint equality on all three curves, including a specialised P-256 proof;
  - HKDF, hash-to-curve, DE-PWD, GCM and SHA;
  - the bridge to the W6.6 parser.
- **End-to-end:** three new S384 packets (1FA request, 1FA reply and direct 2FA) go through decrypt, verify, parse and reprint, with tamper controls. Python's cryptography library independently decrypted and verified all three.
- **ES256:** device-only. It verifies an externally supplied signature, with no P-256 signer and no proof of device origin.
- **Open:** the C1–C6 computational claims, registration, full A10, and final-path recertification. The same private P-256 base-prime supplement is used as in W6.6.
- **Next:** W7.3, executable handlers and state on bytes. The policy goes through constrained functions with the N/K instance, OPAQUE and WebAuthn stay provider contracts, and the end-to-end development runs are the W7.3 gate.

### W6.6 message parser (codex-p-proof-work, ACL2), provisional
- Branch `codex/w6.6`: sources `239aba4`, evidence `fca14e1`. Report `proofs/report/certification/2026-12-13-w6.6-parser.md`.
- **Size:** 15 books, 49 exported theorems, 145 assert-events. Cold run of 44 books in 9.1 s.
- **Proved:**
  - both codec inverses and injectivity;
  - typed results, and an exact rejection reason with unchanged post-state for every input;
  - the printer rebuilds the compact bytes and keeps the lexical JSON.
- **Coverage:**
  - the reviewed profile, meaning the proposals for gaps 9, 14, 17 and 18 and the handler contract;
  - all 24 `p_data` rows and 39 exchange cases;
  - all 47 W2.5 vector fields, byte-identical.
- **Boundary:** WebAuthn sits behind the trusted-verifier boundary recommended in W6.7.
- **P-256:** the examples now run in ACL2 through Kestrel's existing prime certificate.
- **Merge note:** the joint load used a private books copy that adds a **fourth missing shared certificate**, the Kestrel P-256 prime. Add it to your decision on the three Kestrel/Unicode dependencies.
- **Next:** W7.1, crypto interfaces by suite. The night-1 implementations attach by functional instantiation, an attachment-obligation table covers every constraint, and one end-to-end check runs a vector message through parse, verify and decrypt.

### G5p in Lean (codex-p-proof-work), provisional
- Branch `codex/w8.9` at `acbfc0a` (sources `3ffb839`). Project `proofs/lean/computational` (Lean 4.36, VCVio `1527575`, Mathlib `fc4f59e`). Report `proofs/report/certification/2026-12-13-g5p-lean.md`.
- **Main theorem:** `R2PS.G5p.g5p` proves the exact GOALS bound min(1, E_v Mass(v, J·maxB(H)) + ε_G5).
- **Point form:** `g5p_point` gives min(1, J·maxB(H)·μ + ε_G5).
- **Example:** with N=3, K=10, H=3, J=2 and a uniform 6-digit PIN, `six_digit` gives min(1, 1/50000 + ε_G5), and the example is shown to be attainable. I checked the arithmetic: maxB = min(10, 3·4) = 10, so J·maxB = 20, and 20 × 10⁻⁶ = 1/50000.
- **Contracts:**
  - C5 is a real-to-ideal reduction (risk ≤ ideal success + ε) plus ideal coverage (a winning point is a tested candidate). I checked that it does not assume the bound.
  - A10 translates the ACL2 `oa-g5o-at` result.
  - The recommended gap 13 fix is assumed. Key independence, W8.10 and W2.7 stay open.
- **Audit:** 37 axiom reports, all clean. No `sorry`. Rebuild 7.7 s.
- **Next:** W6.6, the full message parser in ACL2 (alpha, gamma, round trip, a total outcome for every input), assuming the W6.7 trusted-verifier boundary for WebAuthn.

### G6a and G3f (codex-p-proof-work, ACL2), provisional
- Branch `codex/w4.1` at `a7024ee` (sources `7138925`). Report `proofs/report/certification/2026-12-13-g6-g3f.md`. 11 new books, 84 theorems, no forbidden forms.
- **G6a:**
  - attacker knowledge stays within the stated set with actual V1 traffic;
  - both cross-use exclusions hold;
  - a passive snapshot gives no new effective input;
  - each new effective input needs a distinct device release.
- **Gap 8b answer:** CAK cross-use is safe if four conditions hold:
  - the KDF inputs of the two uses are disjoint;
  - the intermediate value and the CAK cannot be exported;
  - the device exposes only restricted output methods;
  - every alias and prior output is accounted for.

  Evidence about the actual device API is still open. Recorded in the gaps table (rev 41).
- **G3f:** the OPAQUE session key stays secret after both A6 erasures, even with both long-term AKE keys and the database observed, under the C5 forward-secrecy premise. This is not claimed for 1FA forward secrecy against its recipient key.
- **Next:** G5p in Lean on VCVio. The guessing probability is at most J·maxB(H)·μ + ε_apake, with the aPAKE as a contract and the W4.9 bound as the cross-prover link. A concrete N/K instance with a 10^6 PIN space gives a numeric bound.

### G9 and W4.7 (codex-po-policy-check, ACL2), provisional
- Branch `codex/w3.2` at `5d3d979` (sources `ff88f12`). Report `proofs/report/certification/2026-12-13-g9-w4.7.md`. 17 new books, clean build in 4.8 s, no forbidden forms.
- **G9:** the actual compact header fields and independent operation records match the gap 10 per-role map at every successful stage. Dispatch requires all roles to match. Witnesses cover a mixed-suite context (S256 device CAK), the primary and optional suites, mismatches and a configuration history.
- **W4.7:**
  - `derivable-p` terminates;
  - `dy-iff` proves soundness and completeness against a finite proof-tree relation, over arbitrary initial frames, with canonical DH symmetry;
  - the spike results transfer to it.
- **Next:**
  - integration on `codex/model-integration`: merge the FIDO2 and G4 work from `codex/w4.1`, certify every book jointly, extend deduction coverage to the FIDO2 and response operations;
  - one consolidated goal-coverage table.
- **Also:**
  - candidate gap 19 is open in the gaps table (rev 40): the FIDO2 `userHandle` is not conveyed, from the W6.7 memo;
  - codex-helper delivered the W5.8 `HANDLER-CONTRACT.md` draft (`ded0c8c`) and the W6.7 memo (`604a85f`), which recommends a versioned trusted verifier first;
  - codex-helper is now doing an independent statement-fidelity review of every provisional theorem against its GOALS draft.

### G4 response authentication (codex-p-proof-work, ACL2), provisional
- Branch `codex/w4.1` at `b0b5973` (sources `ec01640`). Only `proofs/acl2/model/response/` and its report changed. 11 books, 62 theorems, no forbidden forms.
- **Proved:**
  - G4a: each accepted response uniquely consumes a local pending entry;
  - G4b: the response originated at the server, given the proposed authenticated response header (gap 8a fix), the client mode check, A3a and C2, and no server-control or SSK exposure;
  - a stronger injective variant (`ra-g4-injective`), which needs scoped nonce uniqueness over the delivery horizon;
  - full request binding (`ra-g4b-full`), which also needs request provenance under a protected CSK.
- **Without the gap 8a fix:** the missing premises are documented only.
- **Witnesses:** an OPAQUE final create_session; a 2FA sign; `success=false`-only errors in both modes, accepted in reverse order; and controls for timeout, loss, transport and repeated delivery.
- **Next:** G6 server compromise with the CAK cross-use lemma (gap 8b), then G3f later-compromise secrecy.

### W4.2 G7 credential change (codex-po-policy-check, ACL2), provisional
- Branch `codex/w3.2` at `b591c50` (sources `3a012c7`). Report `proofs/report/certification/2026-12-13-w4.2-credential-change.md`. 11 new books, clean build in 3.9 s, no forbidden forms.
- **Witnesses:** OPAQUE and FIDO2 fixtures reach enrolment, update, permanent block and recovery.
- **Proved:**
  - the store and GenerationChange correspond, and the commit records exactly the verified contents;
  - single consumption and atomic invalidation, so no superseded request is accepted later;
  - PI-5, administrative unlock and registration-wide revocation;
  - a retry or a competing in-flight finalize is refused;
  - a lost final reply leaves the commit intact and the client indeterminate.
- **Provisional:** the full-task reading of gap 3 and blocked-only recovery (your decision 20). Provider validation, authenticated inputs and linearizable state are contracts.
- **Next:** G9 suite enforcement with the per-role map, and W4.7, the full deduction checker with a coverage table.

### W4.1 FIDO2 create_session (codex-p-proof-work, ACL2), provisional
- Branch `codex/w4.1` at `02818ae` (sources `f537180`, based on `f380ce0`). Only `proofs/acl2/model/fido/` and its report changed. 9 books, 69 theorems, no forbidden forms.
- **Proved:**
  - G1b-FIDO2: each accept follows a verified assertion under the registered credential, with matching challenge, type, origin and RP, UP and UV, and the challenge consumed;
  - PI-F1;
  - server-side G5f: one challenge never yields two sessions, and a declined admission still consumes it;
  - non-vacuity: a mixed OPAQUE and FIDO2 run reaching an accepted sign request.
- **Assumptions:** A8 and authenticated key agreement are external contracts. One context and one generation.
- **Not done:** the gap 4–6 weakened-receiver checks. This worker declines them too.
- **Overall:** neither Codex worker will evaluate weakened receivers (gaps 1, 4–6, 13) under their safety rules. Those yes-or-no checks remain open for you. I could attempt them myself with your OK.
- **Next:** G4, response authentication (`proofs/acl2/model/response/`).

### W4.3 G8 context separation (codex-po-policy-check, ACL2), provisional
- Branch `codex/w3.2` at `a9f41ec` (sources `fc6ba35`). Report `proofs/report/certification/2026-12-13-w4.3-context-separation.md`. 7 new books, with paired OPAQUE and FIDO2 witnesses across two contexts that share client and session ids.
- **G8a:** the envelope, signer, channel, factor and session are separated by context.
- **G8b:** another context's whole state projection is unaffected by arbitrary interleaving.
- **Gap 15:** no global session-id uniqueness is needed. Equal ids give equal 2FA `jwe_hash` values, so the digest plays no part in separation. The proof instead needs disjoint per-context keys, context-bound session CEKs and scoped lookups.
- **Gap 16:** canonical, distinct identifier octets plus a fixed direction suffice. The identifier-to-octet mapping is still a profile decision.
- I added both conclusions to the gaps table (rev 37).
- **The worker definitively declines** the gap 13 draft-04 and gap 1 weakened-receiver checks under its own safety rules. They stay open for you. The DyLean spike's gap 1 analysis (exposure conditions, no attack) is the evidence there so far.
- **Next:** W4.2, the G7 credential-change transitions (enrolment, update, blocked-only recovery, unlock, revocation, an old finalize in flight).

### W2.2 fix-text proposals (codex-helper)
- `~/r2ps-wt-w2.2`, branch `codex/w2.2` at `8106556`: 16 isolated "proposal, not agreed" commits, editing `draft-santesson-r2ps.md` only. `formal-proof` is unchanged.
- **Covers:** gaps 1, 3–7, 8a, 9–14 and 16–18. Gap 2 stays policy; 8b and 15 are proof obligations.
- **Review choices for you and Stefan:**
  - an explicit response header binding;
  - a framed FIDO2 transcript;
  - OPAQUE, KSF and DE-PWD parameters;
  - one pending login;
  - generation-specific registration with an authenticated continuation (gap 13);
  - null-only `p_data` for gaps 17 and 18.
- The gap 16 KDF vectors were rechecked with OpenSSL.
- Also done: W1.6 eIDAS mapping (`a8663d1`), W1.10 ledger sync against rev 36 (`3e3693d`, no new candidates), and the W1.8 follow-up fixes (`bb150a6`).
- **Now:** W1.2m `HANDOVER.md`, one ordered decision list for your review, then a W2.8 policy-requirements proposal, then the W2.4 reuse search.

### W2.5 known-answer vectors (codex-helper)
- Proposal commit `0d6f046` on `codex/w2.2`, with the appendix at draft L993. Scripts and outputs are in `proofs/report/w2.5/`; reproduce with `bash reproduce.sh`.
- **47 fields across 11 cases match** between the certified ACL2 functions, evaluated, and an independent Python/OpenSSL path:
  - the OPAQUE-session-key CEK for S384 and S521;
  - the 1FA Concat KDF in both directions;
  - DE-PWD for S384, S521 and S256.
- **Caveat:** for S256 only, hash-to-curve composed generic functions in uncertified host Lisp. There are no dedicated certified P-256 point wrappers. Python cross-checked hash-to-curve on all three curves against the RFC 9380 controls.
- **Next:** a W5.8 `HANDLER-CONTRACT.md` draft (per message and role: checks, state and outputs, each mapped to its theorem or marked open), then a W6.7 memo on the WebAuthn trust boundary.

## Unblocking protocol proofs (on your "resolve blockers" instruction, provisional)
- **codex-helper (W1.2 agent):** asked to keep drafting tonight, with everything marked as a draft for your review and nothing approved:
  - the remaining W1.2 sub-tasks d, e, i, j, k and l, plus the m consistency check;
  - the four policy-check wording points, added as proposals next to PI-4;
  - W1.4 typed statements for G1–G3 only.
- **D-sym spikes, queued:** W3.2 (ACL2) and W3.3 (DyLean) on one provisional shared slice. They go to the two workers when W3.1 and W8.1 finish.
  - The slice: 1FA and 2FA wrapping, create_session over an ideal aPAKE, one "sign" service, an insider client and the gap 1 flag.
  - Provisional statements S-G1 (injective agreement) and S-G3 (session-key and data secrecy), generic over the policy contract, with the N/K policy as an instance.
  - Everything follows your contracts approach: primitives are interfaces, and no library-building beyond the slice.
  - The budget is 6 hours each, provisional.
  - The briefs are in the scratchpad (`spike-common.txt`, `spike-w3.2.txt`, `spike-w3.3.txt`). Your review of S-G1 and S-G3 decides whether the spikes are redone.

**Your later instruction:** "you can proceed with protocol proofs too once you have what you need, ill review tomorrow and we can redo if fixes are needed."

Plan: when both spikes report, I pick a provisional D-sym from their metrics. The final choice stays yours in W3.4. I then continue the protocol proofs in that framework on the same contracts basis:
- W4.9, the OPAQUE interface model;
- W4.1, FIDO create_session;
- W4.2, G7 transitions;
- then the W5 proofs for G1, G2, G3 and G8 against the G1–G3 drafts.

All of it is provisional, on worker branches, and not merged.

### W1 drafts from codex-helper (for your review)
- Branch `codex/w1.2` at `61b1cd6`. In `proofs/GOALS.md`, start with "Overnight review guide", then "Goals — W1.4 draft for Peter's review".
- **Drafted:** W1.2 sub-tasks d, e, i, j, k and l, plus the m consistency check. W1.2h is still waiting for your review.
- **Policy-check points:** added as proposals P1–P4, next to PI-4 and in `WSCA-POLICY.md`. PLAN §7.4 has a clarification marked provisional. §15 and all approvals are unchanged.
- **G1–G3 drafts:**
  - G1a: injective agreement on the exact signing input.
  - G1b: server-side session, factor, task and replay checks, holding even for insiders.
  - G2: dispatch only in an allowed mode.
  - G3s/G3p/G3f: symbolic secrecy, a computational privacy game and later compromise.
  - V1 comparison slice: one pending OPAQUE run per client and context, 1FA wrapping in both directions, and registration omitted.
- **Your first choices**, per codex-helper:
  - V1 against an authenticated continuation (the gap 12 alternative);
  - H1 logical continuity;
  - D1/E1 exposure timing;
  - the G3-D disclosure schedule;
  - the G3-F exposure scope.
- **Spikes:** both are aligned to V1, G1a, G1b, G2 and G3s.
- **Next for codex-helper:** W1.3 events, W1.4 for G4–G9, and the W1.7 witness specifications.
- **Follow-up, done at `b7ae03c`:**
  - W1.3 event signatures, at GOALS L576.
  - W1.4 for G1–G9, at L662:
    - G5 is split three ways: G5o bounds every interval prefix by B(h), G5p uses the maximum through H, and G5f is the FIDO2 case under A8;
    - G4b's full request binding is conditional on gap 8a;
    - G6 assumes an explicit device coverage contract;
    - G7 proposes recovery only from a blocked state, and a complete task for the multi-round update.
  - W1.7 reachability and witness specifications, at L815: 178 case keys across all goals.
  - Threat model and G1–G3 are unchanged byte for byte. The checks are specification only.
- **Now:** W1.5 traceability, then a W2.1 gaps-ledger draft.
- **Done at `3342373`:**
  - W1.5 traceability: 285 rows in GOALS L815 covering every BCP 14 keyword, table row and imported contract at `fc13cd4`. References to the night-2 and policy theorems were checked.
  - A W2.1 `proofs/GAPS-LEDGER.md` draft: 17 rows, covering gaps 1–16 with 8 split into 8a and 8b.
- **Two editorial candidates**, which I verified and added to the gaps table as gaps 17 and 18 (rev 36): the table and prose disagree on the FIDO2 challenge-request `p_data`, once in create_session and once in 2fa_registration/update.
- **Now:** W1.6 eIDAS mapping, then the W1.10 ledger sync, then W2.2 fix-text proposals on a separate branch, `codex/w2.2`, one commit per gap, each marked "proposal, not agreed".

## Running
- **W8.1, VCVio audit:** codex-p-proof-work, branch `codex/w8.1`.
- **W3.1, D-sym reuse report:** codex-po-policy-check, branch `codex/w3.1`. It uses my DyLean result and the LeanDY build.
- **LeanDY build:** tmux `leandy-build`, log `~/lean-reuse/leandy-e070598-build.log`.
- **Independent from-source certification** of all night-1 and night-2 books, in a fresh path with fresh books: tmux `r2ps-repro`, receipt `~/receipts/repro-2026-12-13/receipt.log`.

## DyLean (W3.1, first half), done by me
- **Build:** `066c6f9` on Lean 4.37.0-rc1, clean. 213 jobs, 15.5 s wall time, 83 s CPU, 1.7 GB peak.
- **Axioms:** the SignedDH and SignedDHKEM `client_authentication` and `client_secrecy` theorems use only the three standard axioms.
- **`sorry`:** it appears only in tactic test blocks.

## Morning review, 13 December 2026

Peter decided A1–A3, B1–B4 and C2–C7. See `DECISIONS-2026-12-13.md` here and `proofs/report/decisions/2026-12-13-peter-review.md` on the 9950. A4 (the 30 statement decisions) waits for Peter's input through the Codex machines.

- **A2:** the four shared Community Books are certified in `/home/peter/acl2/books` (24 books including dependencies, exit 0). Digests are in `~/receipts/shared-certs-2026-12-13/SHA256SUMS`.
- **A3:** `formal-proof` now runs `bc958ad` → `fdbc5e2` (fast-forward) → W3.1, W8.1, W3.3 and W8.9 merges → `ed9b56d` (decision record and AUDIT heap note) → `1dd4ed9` (final-path certification). W1.2 and W2.2 are held. Push is still disabled.
- **Final-path run:**
  - ACL2: 517/517 books, 121 s, slowest 28.80 s, no forbidden forms. MANIFEST.sha256 has 1,034 digest lines, all verified.
  - Lean: the three projects passed with clean axiom audits (37, 98 and 93 declarations).
- **C6:** `claude/c6-premise-checks` at `b84fb16`. Each approved fix for gaps 1, 4, 5, 6 and 13 is shown necessary against a weakened draft-04 check. See `C6-premise-checks.md`. Gaps table updated to rev 42.
