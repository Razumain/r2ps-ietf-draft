# Provisional proof status for Peter · 13 December 2026

**All 517 ACL2 books and three Lean projects passed the combined run. The end-to-end claim stays open.** The new evidence covers OPAQUE reopening through login and one successful FIDO2 signing cycle for each of two key profiles. Each result depends on a specific serial execution and trusted observations. Combining them across concurrent registrations, resets, queueing and service cycles remains open.

**Four decisions for review**

1. Keep the checked S384 response extension for the tested services. It preserves the 62 legacy formulas. The successful-delivery result assumes a single outstanding exchange. Peer origin also needs independent evidence of the server emission.
2. Count the [six generic G7 results](2026-12-13-g7-generic.md) at L1. The follow-up on `codex/g7-generic` recovers all six N=2, K=4 formulas exactly. It leaves the deployed block decision and joint policy conformance open.
3. Resolve the six events absent from v1.1 and the extra receipt and rejection in four race or expiry samples. All 103 traces pass reference checks. Only seven branch checks are unconditional. An unconditional reference check establishes that links are well formed. It does not establish a security goal.
4. Record platform and authenticator-managed client signing keys (CSKs) separately. The managed proof requires an independent log of three signing calls. The protocol bytes alone cannot establish that the authenticator mediated them.

## Clean run on the 9950

Local `codex/provisional-final` merges `codex/g7-generic` at `54feabb` with `codex/w7.4c` at `fb03682`. Merge `5939da7` was conflict-free. It adds 27 reopening, nine platform and eight managed books to the 473-book G7 baseline. The model, policy and spike trees match the G7 parent. The implementation matches the W7.4c parent. Lean statements match `1b4aa2f`. The two independent Lean projects ran at their existing pins.

| Check | Result | Boundary |
|---|---|---|
| ACL2 8.7 | 517/517 books plus aggregate in 279.99 s. All 518 prover exits were 43 as expected. Longest process 27.36 s. | Clean source archive, warm system books, four workers under `capped 8`. All 134 refinement books included. The archive excluded tracked certificates and prior logs. |
| W7.4b | All 90 original refinement books loaded. The 62 legacy formulas, 347-function logic audit, service cycle and reply checks passed. | Run once with the original input and again with the full aggregate before the comparisons. |
| W7.4c | 126 refinement books, 439 functions. The original and aggregate runs passed the 62-formula comparison, logic audit, private-helper check, reopening and platform examples. | The reopening fixture ends at login. The W7.4b service example has a separate history. |
| W7.4c managed addendum | 134 refinement books, 462 functions. Both runs passed the same checks with the managed example added. | The managed check uses the input label `w74d`. The fixture uses public test data and a modeled provider. |
| W5.10 and generic G7 | The 71 baseline rows over 70 theorems and the G7 dependency results reproduced byte for byte. All seven interface constraints and six exact N/K instances checked. Both mismatched controls were rejected. | No N/K dependency in the generic G7 proofs or statements. The G3s admission path still uses an OPAQUE Boolean type. |
| Statements · Lean 4.36 | All 178 index entries matched. 93 audit entries passed. | Typed witnesses. Reachability in the integrated model remains a separate check. |
| LN4 v1.1 | Fresh export matched all 103 captures and Lean inputs, 1,590 events. All 103 finite projections matched. 752 audit entries passed. | 7 unconditional branch checks, 84 conditional, 12 incomplete. Two histories are closed and 101 need interpretations. |
| LN4 v1 regression | 721 audit entries. Both versions’ result tables and axiom logs matched their pins byte for byte. All 38 malformed controls rejected. | The v1 reference split still has 62 unconditional, 40 conditional and 1 failed. All 103 v1.1 references pass. |
| Computational `acbfc0a` · Lean 4.36 | G5p built and all 37 theorem audits passed. | Clean project with 13 revision-checked cached dependencies. No execution-to-game transfer inferred. |
| DyLean `965b86e` · Lean 4.37.0-rc1 | Rebuilt the spike and pinned dependency from source. All 98 audit entries passed and the audit log matched the earlier run. | Separate V1 comparison project. |

Lean ran under `capped 8` with five Lean threads. All audited declarations used only subsets of `propext`, `Classical.choice` and `Quot.sound`.

## PLAN §4.2 · Goal coverage

The following tables distinguish symbolic results at L1 from transfer to S384 byte handlers at L3. “Checked” applies within the specified domain. “Conditional” identifies additional premises for that transfer. Lean replay checks are witnesses or subclaims unless a separate theorem is named. C1–C3 cover input freshness and cryptographic origin. C4–C6 cover provider and factor interfaces. A2, A3, A5 and A7a cover replay discipline, local authorization, time and atomic durable state.

### G1 · Server agreement

| L1 theorem | L3 transfer | Lean | Premises | Open |
|---|---|---|---|---|
| G1a OPAQUE · `sp-g1a-agreement-slice`, `sp-g1a-injective-slice` | Conditional. `ul-service` and `ul-main-simulation` recover the signed send and matching acceptance. | DyLean V1 G1a. Seven statement cases across G1, none in LN4. | C1–C3, observed sends, timed single cycle. | Repeated cycles require `ul-order`. Overlap and arbitrary schedules remain open. |
| G1b OPAQUE · `sp-g1b-slice`, `sp-commit-safe` | Conditional. `ul-concrete-final`, `ul-paid-opening` and `ul-main-simulation` link the paid opening, completed factor, admission and service. | DyLean V1 G1b. | C4/C5, A2, A3a, A5, A7a, clock bounds. | Derivation and provider meaning, durable effects. |
| G1a FIDO2 platform · `fp-g1a`, `fp-injective` | Conditional. `uf-platform` and `uf-main-simulation` derive the coupling for one changed sign dispatch. | Statement witnesses only. | C1–C3, observed sender, packet origin and fresh inputs. | Concurrent ceremonies and challenge lapse. |
| G1b FIDO2 platform · `fp-g1b-fido2` | Conditional. `uf-post-final` and `uf-main-simulation` connect the consumed challenge to the signing session, acceptance, close and rejected repeats. | Statement witnesses only. | C4/C6, platform interpretation, accurate endpoints and time. | Provider behavior and physical key retirement. |
| G1a FIDO2 managed · `fp-g1a`, `fp-injective` | Conditional. `um-accept`, `um-main-simulation`, `um-dispatch-input` and `um-byte-simulation` bind the observed signing input to the accepted dispatch. | Statement witnesses only. | C1–C3, observed emission, faithful sign-extension log, scoped authority and protected path. | Physical device mediation and other profiles. |
| G1b FIDO2 managed · `fp-g1b-fido2` | Conditional. `uf-post-final`, `um-main-simulation` and `um-byte-simulation` give one ceremony through close. `um-no-additional-call` preserves its calls on further retries. | Statement witnesses only. | C4/C6, A2, A5, A7a, key agreement and accurate observations. | Actual user verification, concurrent sessions and control events. |

Both FIDO2 examples use the same S384 protocol bytes. Twelve physical events project to six ceremony events with one consumed challenge and one accepted signature. The two repeated deliveries leave state unchanged. The managed example checks three independently supplied extension records for challenge, finalize and private service. Its controls reject 16 malformed observations. No hardware test is claimed. The earlier conditional transfers `rx-g1-transfer` and `r-fido-g1b-both` remain available on their own domains.

### G2 · Mode enforcement

| L1 theorem | L3 transfer | Lean | Premises | Open |
|---|---|---|---|---|
| `sp-g2-slice` | Checked for a changed private dispatch by `r9-g2-dispatch`. | DyLean `G2`. LN4 2 unconditional controls, 4 conditional permissions. | A3a, PI-1, A5/A7a for live sessions. | Unique interpretation and map correspondence at every dispatch. |

### G3 · Confidentiality

| L1 theorem | L3 transfer | Lean | Premises | Open |
|---|---|---|---|---|
| `mi-g3s`, `mi-fi-g3s`, `sp-g3s-private-data-slice` | Open. No byte-level secrecy transfer. | DyLean V1 session key and CEK. LN4 12 conditional eligibility checks, 300 prefix equalities. | Honest match, eligible target from creation, disclosure schedule, C3–6 as applicable. | Full observer, G3p computational claim and general exposures. |
| `cp-g3f`, `mi-late-cek` | Open. Logical retirement establishes no physical erasure. | Statement witnesses. | A6a/b, ordered cleanup, OPAQUE C5. | Provider guarantee and FIDO2 extension. |

### G4 · Response authentication

| L1 theorem | L3 transfer | Lean | Premises | Open |
|---|---|---|---|---|
| `ra-g4a`, extended `rx-g4a` | `rx-g4a-bytes` checked for successful S384 delivery with one outstanding exchange. | 5 unconditional controls and 8 conditional local antecedents. | A3a, A7b, correct pending deadline and local state. | General queues and separate signature evidence in LN4. |
| `ra-g4b-origin`, `rx-g4b-full` | Conditional `rx-g4b-bytes` removes the old response-fragment restriction in scope. | 8 conditional peer antecedents. | Earlier server emission, C2 signed segments and header binding, protected signing key. | Exact request identity still needs `rx-request-binding`. |

### G5 · Accounting and local verification

| L1 theorem | L3 transfer | Lean | Premises | Open |
|---|---|---|---|---|
| G5o · `oa-g5o-at`, `oa-g5o-nk-explicit` | Conditional. `wc-main-simulation`, `wc-reopening-cuts` and `wc-three` link three evaluations to three releases. `wc-g5o-prefix`, `wn-paid` and `wo-g5o` connect prefix payments and a separate accounting projection. | DyLean charging slice. Eight OPAQUE LN4 cases incomplete excluding G5p. | Fixed subject and generation, one pending login at a time, valid initial ledger, N/K agreement on selected service calls, complete C5 observations, A3 and A7a. | Other active slots, generation changes, administrative resets and external coverage. |
| G5p uses the G5o prefix bound | Open between execution and the probability model. | `R2PS.G5p.g5p` and `g5p_point` prove conditional mass and point bounds. LN4 probability case incomplete. | Fixed horizon and interval count, conditional law, C5 coverage and loss. | W8.10 composition and W2.7 scope. |
| `fi-g5f-server`, `fi-consumption` | No complete local bound transferred. | 4 conditional LN4 support checks and 2 incomplete expiry cases. | PI-F1, A5, A8/A9, C6. | Scope, local assurance and later expiry decision evidence. |

The reopening example uses **N=2, K=6**. Failed completion and expiry leave two charges in place. Administrative unlock increases the reopening count to one. The third evaluation raises the charge count to three. Successful login starts a new interval and retains all three release identities in the history. The general ordered prefix argument imposes no fixed limit on the number of admitted reopenings. G7 uses N=2, K=4 only for the concrete specialization.

### G6 · Device and disclosure scope

| L1 theorem | L3 transfer | Lean | Premises | Open |
|---|---|---|---|---|
| `cp-g6a`, `cp-g6-passive`, `cp-composition` | Open. | 2 conditional disclosure checks. | Actual snapshot, aliases, trusted interface and A9. | Generation coverage, device separation and computational G6b. |

### G7 · Credential changes

| L1 theorem | L3 transfer | Lean | Premises | Open |
|---|---|---|---|---|
| Six [generic lifecycle theorems](2026-12-13-g7-generic.md), including `gg-install-iff-notice` and `gg-write-history`. Exact N/K instances checked. | Conditional `r7-byte-install` relates the notice to the real slot and spent authority. | 18 conditional transitions and 1 incomplete unlock. | Serialized slot, symbolic evidence and arbitrary policy decisions at L1. The byte result needs `r7-represented`, A3b/c, A5/A7a. | Deployed policy and permanent-block semantics, complete byte history and unlock evidence. |

### G8 · Context separation

| L1 theorem | L3 transfer | Lean | Premises | Open |
|---|---|---|---|---|
| `cx-g8a-receipt`, `cx-g8b`, `cx-interleave` | Conditional `r8-interleaved` and `r8-same-first-wire` for scoped histories. | 11 conditional cases covering 44 decisions and 3 change scopes. | A3a, serial store, canonical identifiers, fixed external observations. | Full state isolation and independent cause evidence. |

### G9 · Suite enforcement

| L1 theorem | L3 transfer | Lean | Premises | Open |
|---|---|---|---|---|
| `g9-each-success`, `g9-no-downgrade` | Conditional `r9-transport-log` and `r9-complete-receipt` tie stages to the actual invocation. | 16 conditional envelope pairs and 1 conditional rejection. | A3a, occurrence binding, factor map and external profile evidence. | Independent required-role coverage and proof of actual mismatch. |

## Evidence

The [W7.4c report](2026-12-13-w7.4c.md) covers reopening and platform signing. Its [managed addendum](2026-12-13-w7.4c-managed.md) supersedes the earlier managed row. The [G7 report](2026-12-13-g7-generic.md) gives the generic proofs and audit reader. The W7.4b, W5.10, event coverage and evidence closure reports retain the earlier checks. For the independent projects see W8.9 G5p and W3.3 DyLean at their pins.

Reproduce from `5939da741a56b0a50c15a98da1ff65a4fe07d019`. Local 9950 receipts under `$HOME/receipts/ec-dev/` are `test.SHrKJUGU` for clean ACL2 certification, `test.EdbdmhE8` for the six refinement runs, `test.yrYpavdm` for the policy audits and fresh export, `test.F9wzqnMl` for all three Lean projects and both replays, and `test.cPxpJnhw` for the index and axiom checks. The 59 named ACL2 theorems and three supporting function references in these tables resolve in the joint world (`test.X25MlW9o`). No shared approval, release or manifest was updated.
