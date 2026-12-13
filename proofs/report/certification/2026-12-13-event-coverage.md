# Event coverage · LN4 and W8.6 preview · 2026-12-13

| Check across 103 files | Unconditional pass | Conditional pass | Failed or incomplete |
|---|---:|---:|---:|
| W1.8 `Inventory.traceOK` on v1 | 62 | 40 | 1 |
| W1.8 `Inventory.traceOK` on v1.1 | **103** | **0** | **0** |
| Finite W5.9 projections against the W1.7 labels | 103 | 0 | 0 |
| Branch evidence specified below | **7** | **84** | **12** |

**Decision for Peter.** The occurrence-link gap is closed. Every file typechecks against the unmodified W1.8 constructors. All 42 dispatches have a request envelope check, the paired store has real decision events, and every G3 prefix has the expected observer projection. **Keep A10 open.** Only the two negative G2 controls determine complete histories without a record interpretation. A property may hold for every interpretation even when the file does not determine one history. This explains the seven unconditional branch checks and the 101 parametric histories.

## Branch results and remaining gaps

The [per-key table](2026-12-13-event-coverage.psv) distinguishes the reference check, the exact branch obligation proved, the requested labels and the fields needing an interpretation. Each row has a kernel-checked theorem. The status column classifies its scope. Conditional results apply to the predicate or subclaim named here, with every external premise visible in the generated statement. They do not establish the entire security goal or all clauses of a sample theorem.

| Classification | Files | Branch and evidence |
|---|---:|---|
| Unconditional | 2 | G2unknown and G2forbidden. Receipt, mode decision, rejection, no dispatch, and history independent of hidden data. |
| Unconditional | 5 | G4transport records a send, pending creation, local failure and no consumption. All four G4expired cases prove the pending deadline equals the observed timeout, with the receipt, rejection and no consumption. This holds for every choice of the remaining pending fields. |
| Conditional | 4 | G2one and G2two. Dispatch and receipt are present. Actual `ModeChecked` and `EnvelopeChecked` rows prove `Transport.Permitted` given `receiverFacts`. These explicitly require the independent configuration, unique interpretation, peer, handler and mode lookup, plus liveness for 2FA. |
| Conditional | 12 | G3cek and G3term. The 25 observer prefixes per file and the selected observation are unconditional. `Privacy.secretEligible` needs external channel shape, schedule, target origin, freshness, initial knowledge, export restrictions and establishment evidence. The conditional check takes the selected emission as the candidate birth commit. |
| Conditional | 16 | G4a and G4b. Consumption yields `LocalAnte` or `PeerAnte` given the view premises. The G4a signature verification **conclusion** still lacks a separate event. |
| Conditional | 4 | G5f and G5token. The assertion has `G5.Supported` given scope. The full policy and local assurance assumptions remain external. |
| Conditional | 2 | G6a and G6b. Conditional `disclosedAt` uses the real disclosure row. The snapshot, aliases and `deviceEligible` contract are external. |
| Conditional | 18 | G7first, G7update, G7recover and G7fail. `CommitAt` or `FailedAt` given honesty. Each failure also has no generation change. |
| Conditional | 11 | G8a and G8b. Each file has four typed decisions, four corresponding receipt proofs and four `BindingAt` implications given local resolution, distinct contexts and trust. G8b also has conditional `ScopeAt` on the change. |
| Conditional | 17 | G9envelope has conditional `AcceptAt` in both directions. The request proof uses the accepted envelope case of `acceptanceRx`. The specific request `ServiceAccepted` in the illustrative witness remains absent. G9reject requires the external invalidity and suite view premises. |
| Incomplete | 2 | G5unlock and G7unlock lack `Lock` and `AdminUnlock`. A budget reopening is a separate observation. |
| Incomplete | 1 | G5block lacks `Block`. A scalar blocked flag is insufficient. |
| Incomplete | 1 | G5other/opq/independent contains `EvaluationReleased`, with no `IndependentEvaluation` or certificate of independence. |
| Incomplete | 2 | G5expired has challenge invalidation but omits the later receipt and rejection in the W1.8 sample. |
| Incomplete | 2 | G5cancel and G5finish omit the later receipt and rejection used by the race samples. |
| Incomplete | 4 | G5o, G5p, G5free and G5last have scalar ledger checks and typed initial events. Full charge and count interpretations and policy evidence remain unavailable. G5o lacks the richer completion and policy rows. G5p additionally needs a law and coverage evidence. |

The twelve incomplete cases fail the requested full evidence check. No malformed input, bad occurrence link or finite projection disagreement remains. The other 75 W1.7 keys were outside this replay.

## What changed in 1.1

The model branch adds four books under `proofs/acl2/model/ec`. All previous books, v1 inputs and W1.8 statements are unchanged. The new [format](../../TRACE-SCHEMA-1.1.md) preserves the 56 payload signatures. Relative to the v1 run, 1,313 rows become **1,590**. Added rows comprise 24 ClientSend, 23 PendingCreated, 42 EnvelopeChecked, 22 ServiceAccepted, 22 ResponseAcceptedAndConsumed and 144 Observation. No event class lost rows.

* **Client emission and pending state.** W1.3 already defines `Pending.sent : Occurrence` in `bb150a6:proofs/GOALS.md` L591. The new required private fact `sent` belongs only to PendingCreated. It references the preceding same-context, same-commit client send. The reader materializes this field and any measured deadline in the typed record. There are 64 links in 53 files. The 40 exchange paths use the actual pending transition. The loss case and the separate OPQ path expose previously omitted sends. The paired CX service driver records its two symbolic packet constructions at their pending writes. G3 keeps its original emissions. Receive-only fixtures do not create a sender. No receipt carries trusted provenance.
* **Permitted requests.** `ec-dispatch-exact` ties the extra request annotation to the actual dispatch predicate and proves successful outer validation. It uses the original encoded protected segment. The positive profile has one version and scoped peer, and one local session name when direct mode applies. The adapter uses sort-local handles 1 for those identities. This preserves the public fixture bytes and cannot supply an authenticated interpretation or replace signature evidence.
* **Paired contexts.** `BindingAt` is a predicate over a decision. `ec-decision-exact` and `ec-decision-writes` tie each event to the scoped receive operation and its actual replay insertion or pending removal. The model accepts requests in c0,c1 order and responses in c1,c0 order. The CX driver is untimed. I supplied 100 as an explicit constant local clock input, matching the W1.8 service fixtures. No timing guarantee follows. Symbolic packets retain null byte images. The driver covers the selected service slice. Setup traffic is outside its scope.
* **Observer.** `ec-observe-exact` ties each logical value to the emitting row's actual publication. The rendered value is null and the additional row has view zero. The Lean history takes a denotation function over shared handles. The proof covers every function, including noninjective ones, and all cutoffs 0–24. The 12 files contribute 300 prefix equalities. A proof about erasure does not make the complete file public.
* **Erasure and coverage.** `ec-erases`, `ec-private-annotations` and `ec-file-erasure` prove the private-channel invariant. `ec-all-103` checks that every key exports, each new edge links correctly and the decoded observer frame equals the original. The independent validator checks exact public sequences per file and compact protected segments. Both versions have **257** positive publications. No new reachability credit is claimed.

## Draft findings for codex-helper

No W1.8 antecedent was shown impossible for every faithful execution. The original missing positive G2 and G8 event premises were projection omissions. The Pending.sent issue was a serialization omission. The remaining interoperability questions are as follows.

1. W1.8 has six constructors outside the 56-name v1.1 payload table. These are IndependentEvaluation, Lock, AdminUnlock, LockExpired, Block and ClientRevoked. Reconcile the versioned payload list and the extended vocabulary before relying on lifecycle or independent-evaluation samples. Do not equate distinct event kinds.
2. Specify the private interpretation for opaque records and the external view contracts. Decide which branch comparisons require the exact sample event class and which accept any witness of the goal predicate, especially G9 request acceptance.
3. Clarify the CX clock convention and scope of client emission in the untimed store projection. W1.8's sample reply order differs from the paired driver's order. Occurrence links and local context identify the corresponding decision. Exact row offsets cannot be shared across the two.

## Reproduction and certification

On the 9950, branch `codex/model-integration` adds model source `8e05051` and captures `10e8baf` above `d118e94`. Branch `codex/ln4-replay` adds Lean source and the same captures at `1b4aa2f` above `8c593dc`. Both sides have data tree `c4fbc5861cd04adb81f8ca7b7deee7f840d3cb52`. The two checkouts remain separate. Only a local fast-forward fetch transferred the Lean branch to the model repository.

* ACL2 8.7 certified a fresh archive of 314 books including the four additions, plus a generated joint load. The [315-job receipt](../../acl2/receipts/8e05051-9950-event-coverage.log) records exit code 43 throughout. The capped four-worker build took 139.13 s. The longest prover job took 15.84 s. A second export from the clean stage matched all 103 files byte for byte.
* Lean 4.36.0 plus Std completed the clean build and replay in 63.01 s. The 752 declarations comprise seven per key, with three additional G8b paired proofs, twelve G3 eligibility proofs and sixteen G9 request proofs. The audit found 206 using only `propext` and 546 using `propext`, `Classical.choice` and `Quot.sound`. All 16 new malformed controls and all 22 earlier controls were rejected. Two runs produced the same per-key results and audit bytes. A separate replay of v1 reproduced its original result table and 721-declaration audit byte for byte.
* SHA-256 of the v1.1 index of trace digests is `d11f3ca8447aad895fa9ff416dcee4cf96b95e2a5d783f196055b1a097df7e09`. The results table hashes to `63c6206aa349b6bbed725147baf99387c973deeeaa45a54adf27e06c994ddbbc` and the axiom log to `440bac961df426ae1d535ec0988c7fef812adba2717ab31bfe05ce9905841037`.

The Lean generator uses exact token preimages with a separate byte equality guard against each file. Parsing, source generation, file I/O and hashes are outside the kernel. The proofs use kernel reduction or proof terms. No native decision axiom or admitted obligation was accepted. The [audit log](2026-12-13-event-coverage-axioms.log) and per-case table are from the clean run.

On the model branch, run `python3 proofs/acl2/model/ec/validate.py`. To regenerate the captures, use the certified stage and the export command in the format note. On the Lean branch, run `bash replay11/run.sh` from `proofs/lean/statements`. Use the 9950 cap in tmux. Generated case modules, `results.psv` and `axioms.log` are under `.lake/ec`. The original v1 runner remains separate.

This is provisional local evidence. No shared plan, statement or approval ledger changed.
