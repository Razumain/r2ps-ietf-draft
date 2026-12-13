# Branch evidence closure · 13 December 2026

**Keep the verdicts at 7 unconditional, 84 conditional and 12 incomplete.** All 103 traces pass reference checks and match their finite projections. None of the twelve missing proofs follows from a scalar projection alone. This review classifies each gap and adds no assumptions to Lean. I found **no unacknowledged external contract** in the 84 conditional checks at their stated scope. Several inputs to those checks are themselves facts W5.10 must establish. Treating them as provider guarantees would make the model check circular.

Peter has two draft decisions. Decide how to represent the six W1.3 events omitted from v1.1. Also decide whether the two race cases and two expiry cases must reproduce the extra receipt and rejection in the W1.8 examples. Keep these cases open pending that decision and the model evidence below.

The [per-key table](2026-12-13-evidence-closure.psv) joins the [previous results](2026-12-13-event-coverage.psv) to the IDs below and the SHA-256 of each trace. Scope is the same 103 of 178 keys. No change to the vocabulary, statements, captures or proof verdicts. A10 and joint certification remain open.

## Twelve incomplete cases

Line numbers refer to `bb150a6:proofs/GOALS.md`. W1.8 used the earlier `b7ae03c` text. L1213–1217 and L1231–1234 assign actual histories, effective policy, non-vacuity and prefix checks to W5.10. L1333 requires one supporting instance across cases. In the table, **model** means W5.10, **provider** means an independently supplied contract, and **draft** means a specification or representation decision. Several cases have more than one owner.

**Shared ledger obligation.** For I01–I09, `tx-account-events` emits identifiers and `tx-counts` emits snapshots. Supply one consistent interpretation for each handle. A `Charge` binds subject, interval, run, source, key, reservation, epoch and expiry. A `Count` binds interval, charged and h. Prove before/after correspondence, uniqueness and release association to the installed key, and retained charges at commit boundaries. Include the empty prefix and check both intervals where relevant. Check the real policy totals, lifts and `r ≤ charged ≤ B(h)`. Ledger snapshots below use `(interval, charged, h)`. The candidate uses A1, PI-2–4, PI-6 and A7a, with P1–P4 as fixture choices only (L324–353, 1233, 1310). The G7 witness additionally needs the lifecycle view. See `Statements/Base.lean` L327–343 and `Statements/G5.lean` L38–74, 276–386, 507–534.

| ID and key | Evidence retained | Missing premise and owner |
|---|---|---|
| I01 `G5free/opq` | Release and cancellation both show `(0,1,0)`. | **Model** — identify the same reservation at settlement, clear busy state, preserve its charge with no reopening and prove `allPrefixes`. PI-3 and P4 distinguish capacity from budget. L1314. |
| I02 `G5last/opq` | Successful settlement takes `(0,4,1)` to `(1,0,0)`. | **Model** — the final pending reservation is still live, matches the verified completion and resets the interval exactly once under P2. Link the deadline, run and finalize receipt, and check all prefixes. **Provider** — A5 time and C5 completion where relied upon. L628, 1318. |
| I03 `G5o/opq` | ACCOUNT ends at `(1,1,0)`. Reservation and release rows exist. | **Model** — bind the enabled OPAQUE subject, integrity through the cutoff, actual release counts 3 and 1 and `allPrefixes` for `G5o_antecedent`. The fuller `G5o` example also needs `FactorCompleted` and declined `PolicyApplied` at the successful boundary. Both are absent. Prove the interval change from the actual step. L1310, 1317. |
| I04 `G5p/opq` | The fixture fixes cap 8 and population 16. L1317 asks for mass input 1/2 only. | **Model** — show enabled subject, a normalized nonnegative `Law`, actual initial views and weights, `Budgeted` on every measured path with H=1 and J=2, and `expectedMass` at the cap. **Provider** — C5 coverage of this law and a justified nonnegative deviation. W1.8’s synthetic `law16` and zero parameter establish no implementation guarantee. L527, 765, 1317. |
| I05 `G5unlock/opq` | `BudgetReopened` changes `(0,2,0)` to `(0,2,1)`. | **Draft** — `Lock` and `AdminUnlock` have no v1.1 forms. **Provider** — A3c authority and audit. **Model** — connect lock ID, current slot and generation to the authorized lift, changed epoch and short count, with one atomic reopening under PI-O1. L452, 646, 1315. |
| I06 `G7unlock/opq` | Generation and same-record metrics accompany the reopening. | **Draft/provider** — same missing lifecycle records and A3c as I05. **Model** — instantiate `LifeAt` with `honest`, `optional`, `appliesTo` and the actual lift event. Show no replacement authority and preserved generation, tying the record comparison to that slot. `Change.lean` L251–260, 550, 569–576. L371–377, 795, 1281. |
| I07 `G5block/opq` | Expiry leaves `(0,4,1)` unchanged. | **Draft** — `Block` is outside v1.1. **Model** — show the matching final expiry and permanent block with subject and reason at that commit, no refund and no new authority under P2. A blocked flag cannot identify the transition. **Provider** — A5 time. L647, 1318. |
| I08 `G5cancel/opq` | First lift gives `(0,2,1)`. The last ledger event is `BudgetReopened`. | **Model** — show the pending run’s cancellation in the lift commit, with `AttemptSettled .cancel` for that second reservation. The earlier cancellation belongs to the first. Prove serialization and recheck under PI-6/P3. **Provider** — A3c. **Draft** — decide the later-decision requirement below. L1319. |
| I09 `G5finish/opq` | First completion is recorded as success, `(0,2,0)` to `(1,0,0)`. | **Model** — bind that successful settlement to the pending run, show the later lift has no effect and the reset happens once. **Provider** — C5 completion and the A3c authority for the proposed lift. **Draft** — same later-decision issue. L1319. |
| I10 `G5other/opq/independent` | A single `EvaluationReleased` carries zero charges and distinct-key metadata. | **Draft** — this is the wrong event class for the independent branch. **Model** — exhibit the registration source, slot, run and key of `IndependentEvaluation`. **Provider** — justify `p.obs.independent` for that key and use under the selected profile. Distinct references alone do not prove independence. Only this S-axis variant is in scope. L415, 627, 1321. |
| I11 `G5expired/managed` | Issue at 100 and invalidation at 110, terminal with zero uses. | **Model** — link the managed-profile challenge to PI-F1 and the A5 deadline. **Draft** — `G5expired .managed` also needs a subsequent receipt and linked rejection, both absent. L630, 767, 1322. |
| I12 `G5expired/platform` | The platform fixture separately records issue and terminal invalidation with zero uses. | **Model** — establish the same time and consumption facts for the platform challenge. **Draft** — no post-expiry receipt or linked rejection for `G5expired .platform` either. L630, 767, 1322. |

**Why the four later decisions matter.** In `proofs/acl2/model/w59/account.lisp` L39–63, `bothEnabled`, `lateAllowed` and `lateChanged` evaluate a candidate action. They do not record a second handler execution. In `w59/factor.lisp` L5–23, the expiry path ends at invalidation. The dictionary (L1319, 1322) asks for ordered effects or terminal expiry. The samples (`G5.lean` L350–369, 456–462) additionally include `RequestReceived` and `Rejected`. If rejection is claimed, L1213 requires a real receipt and completed decision. If the intended check stops at the state projection, label the extra sample steps separately. Neither interpretation licenses adding synthetic events.

## External premises in the 84 conditional cases

The [table](2026-12-13-evidence-closure.psv) uses the group codes below. **(a)** denotes a stated GOALS contract or explicit branch condition, including proposed conditions. **(b)** denotes a fact the W5.10 instance must supply or derive. **(c)** would be an additional external assumption with no stated basis or model obligation. A named contract governs what a provider supplies. W5.10 must still show that the contract applies to the actual case. Parameters such as `Env`, `denote`, `View`, `Policy` and `Selection` are universally quantified. The replay does not construct an admissible interpretation by quantifying over them.

| Family | Distinct keys | Groups | Checked scope |
|---|---:|---|---|
| G2one, G2two | 1 + 3 | R, plus L for G2two | `Permitted` for the recorded dispatch |
| G3cek, G3term | 6 + 6 | P | `secretEligible` for the selected 2FA observation |
| G4a, G4b | 8 + 8 | C, plus S for G4b | `LocalAnte` or `PeerAnte` |
| G5f, G5token | 2 + 2 | F or T | `Supported` at assertion issue |
| G6a, G6b | 1 + 1 | D | `disclosedAt` |
| G7first, G7update, G7recover, G7fail | 3 + 3 + 3 + 9 | H | `CommitAt` or `FailedAt` |
| G8a, G8b | 8 + 3 | B, plus X for G8b | Four `BindingAt` implications each, plus `ScopeAt` for G8b |
| G9envelope, G9reject | 16 + 1 | V, plus J for G9reject | Two `AcceptAt` per positive file or one `InvalidAt` |
| **Total** | **84** | | Each key counted once |

### Premise register

Counts below overlap. The two middle columns classify the hypotheses of the replay. The right column records the GOALS basis and any stronger claim that remains open.

| Group and keys | (a) Stated conditions | (b) W5.10 evidence | Basis and scope |
|---|---|---|---|
| R · 4 | A3a supplies trusted version, context, peer, handler and mode maps. PI-1 requires enforcement. | Instantiate `config`, `handler` and `modes` at those exact arguments. Prove `interpret` and uniqueness from the receipt, `q.peer = peer`, its context and server equal the local context and `receiver`, plus the request type, mode and session equal the checked fields. | L450, 530, 702–706. Agreement with the recorded singleton set is specific to these fixtures. `TransportCases.lean` L24–28, 52–55. General G2 asks for membership. |
| L · 3 | A5 and A7a govern time and state for live 2FA sessions. | Produce the actual session ID and `v.live` at dispatch. R includes this implication for all four keys. Its premise is false for G2one. | L504–506, 706. The positive replay checks a dispatch subclaim. |
| P · 12 | Honest exchange, permitted schedule, excluded matching reveal or direct return, no explicit service export, initially private target, honest matching establishment and eligible factor history are explicit G3 conditions. A3a, C1–4 as applicable, C5 for OPQ or C6 for FIDO2. PI-1/7/8 constrain the chosen policy. | Prove `shape` (distinct endpoints, run, session and context), `honestThroughExchange`, `noMatchingRevealOrDirectReturn`, `admittedHistory`, `freshKeyOrPrivateData` at actual creation, exclusion from `s.initial`, `noExplicitExport`, `honestMatchingEstablishment` and `eligibleFactorHistory` for the concrete history. | L714–720, 728, 741, 1304–1305. The symbolic matching premise is explicit. No post-erasure branch, deduction conclusion or probability estimate follows. |
| C · 16 | `clientOK` through acceptance and `trusted` peer under A3a. | Connect both to the interpreted response peer at the consumption index. | L747–753. A7b governs pending-state integrity. The G4a result still lacks a separate `SigVerified` observation for its conclusion. |
| S · 8 | `serverOK` and `sskProtected` through acceptance are explicit G4b conditions. A9 applies to protected operations where selected. | Identify the actual server and SSK, and check the applicable protection interval. | L751–753. These bind the peer antecedent only. |
| F · 2 | G5f requires independent authenticator scope under the selected A8/A9 and C6 profile. | `p.obs.scopedAttempt` links local occurrence 2 to assertion 3 for the right device, method, credential and ceremony. | L508, 511, 631, 767–769. `Supported` alone does not establish a retry bound. |
| T · 2 | G5f permits independently scoped local authorization under an explicitly supporting profile. | `p.obs.scopedToken` links token 3 to assertion 4. Check its supporting verification, scope and live authority on the authenticator clock at use. | L631, 767, 1227, 1322. PI-F1 and A5 separately govern server challenge state. |
| D · 2 | G6 fixes an OPAQUE subject, actual alias set, disclosure and observation cutoff. A3a/A9 govern bindings and device permissions. | Prove `mech`, `aliasKey`, `j` and `o` (disclosure index and ID), `h` (within horizon), `ctx` and `snap` (actual snapshot equals the interpreted terms). | L595, 773–781. `Privacy.lean` L316–325. Full `deviceEligible` still needs generation coverage, installation, exposure limits and interface evidence. |
| H · 18 | `v.change.honest` through the transition is explicit for G7. | Resolve the honest peer at index 2 for each commit or closure. Independently link authority, store and change history for the complete claim. | L638, 785–799. A3b, A5, A7a and PI-5/6 apply by branch. The absence of a generation event on failure leaves store equality open. |
| B · 11 | Distinct contexts and trusted separation under A3a at each decision. | Resolve `localOf id = l` independently of the payload. Establish `l.peer.ctx ≠ d` and `trusted` for that endpoint at each of 44 decisions. | L803–809. Binding of all lookups remains a conclusion. A2, A5 and A7a/b apply to the corresponding state operations. |
| X · 3 | `c ≠ d` and `trusted` at the state transition are the same isolation conditions. | Prove `diff`, `trust` at index 5 and `scopedCause` for occurrence 13 with its actual endpoint, context and registration. | L638, 807, 1328. Cause and same-time preservation need separate evidence. |
| V · 17 | Honest checking under independently configured A3a and PI-1. | Identify `v.suite.applied i rx = sel` and the honest receiver and context for each of 32 acceptances and the one rejection. | L530, 813–817, 1329. The request proof uses `EnvelopeChecked`. The sample’s request `ServiceAccepted` is absent. |
| J · 1 | G9 requires a completed decision on a separately specified mismatch. | Show `completed` and derive `¬ ProfileValid` from the configured profile, unique interpretation and actual role observations. The recorded rejection cannot supply its own invalidity premise. | L815–817, 1299, 1329. No cryptographic provenance condition is needed for local G2 or G9. |

**Review of possible category (c) assumptions.** The singleton lookup in R and the assignment of candidate birth to the selected send in P are explicit witness choices. W1.8’s symbolic example ties non-session targets to the send (`Privacy.lean` L559–564, 582–589). Replay uses commit 17 for requests and 23 for responses. A proof for an earlier creation must cover the earlier prefixes. The observer equality for arbitrary denotations does not establish target origin. In B, 100 is a fixture clock input consistent with L1231. It supplies no measured time guarantee. All three are model checks under (b). No blanket singleton-map rule, equality of send and creation in every history, or time guarantee was used. A8, A9 and A10 retain their proposed status.

The seven remaining keys are G2unknown, G2forbidden, G4transport and four G4expired variants. They need no premise group for the particular subclaims recorded. The incomplete keys have individual IDs instead.

## Draft issue for Peter · six events outside v1.1

The 56 unique names in `TRACE-SCHEMA-1.1.json` at `definitions.internal.properties.event.enum` are a strict subset of the 62 constructors in `Statements/Base.lean` L357–419. All six differences already have GOALS signatures. The issue concerns versioned export coverage. The older source comments cite L627 and L642–644 because the optional section moved.

| W1.8 event and payload | GOALS at bb150a6 | Base.lean | Intended observation |
|---|---:|---:|---|
| `IndependentEvaluation(slot:Slot, run:Run, key:KeyRef, source:Source)` | 627 | 384 | Explicitly independent evaluation with separate justification |
| `Lock(subject:Subject, lock:LockId, until:?Time)` | 646 | 398 | Temporary lock identity and optional deadline |
| `AdminUnlock(subject:Subject, lock:LockId, authorization:Authorization)` | 646 | 399 | Authorized lift of that lock under PI-O1 |
| `LockExpired(subject:Subject, lock:LockId, now:Time)` | 646 | 400 | Automatic lift under A5 and PI-O1 |
| `Block(subject:Subject, reason:Reason)` | 647 | 401 | Optional permanent block, distinct from temporary lock |
| `ClientRevoked(peer:Peer, authorization:Authorization)` | 648 | 402 | PI-O2 revocation scoped to the peer |

A successful OPAQUE lift has one `BudgetReopened` at the same commit. Its cause requires separate evidence. `LockExpired` and `ClientRevoked` are vocabulary differences even though neither is the missing witness for any of the twelve keys. Preserve v1.1 while deciding whether a later format will carry the extended constructors.

## Verification and limits

I compared model `af595c9` with replay `1b4aa2f` on the 9950. The `Statements` tree matches `67a5d5d` at `405452734d2c521bf4abb664678c3d9aa89abd4e`. GOALS at `bb150a6` has Git blob `4db151aca84aa4fc97cf354606687e5686261d85`. These pins matter because the model branch carries an older draft.

1. Join `proofs/report/event-coverage/index.psv` to the prior results by unique key. Compare each indexed JSONL byte for byte with `proofs/lean/statements/replay11/data` and count event rows after the header. All 103 agree, totaling 1,590 events. The table preserves each key, count, branch status and W1.8 reference.
2. Use the clean replay’s `.lake/ec` modules with the corresponding filename stem. Check each `exactInput` key and the premise names in `evidence`, `eligible`, `paired` and `request` where present. Expand `receiverFacts`, `decision` and `externalPrivacy` in `replay11/Coverage.lean` L150–158, 182–186 and 204–209. The templates are in `replay11/Evidence.lean` and `replay/Branches.lean`. Check the original 752 audit entries against the prior run. The results and axiom log SHA-256 values match the [event coverage report](2026-12-13-event-coverage.md).
3. Inspect the twelve event sequences against the W1.8 samples and the W5.9 exporters. Compare the event-name sets and check the six signatures at the listed GOALS lines. The per-key table SHA-256 is `d01af47d1eb75628979a390b5333be691b47b9d51fc0410d790d1526a0a4cd22`.

This is an evidence review of the existing clean run. The ownership classifications are review judgments. No fresh kernel certification or cross-branch merge is claimed.
