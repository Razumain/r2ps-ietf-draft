# W1.8b · Lean statement review against W1.9

13 December 2026 · For Peter · Local branch `codex/w1.8b` from `cb4da0f` on the 9950

**Scope.** The [statement project](../../lean/statements) checks signatures, logical targets and finite examples. All 178 model-reachability entries remain open. No new protocol security theorem, implementation correspondence, cryptographic reduction or review approval follows from elaboration.

## Text compared

The [earlier W1.8 report](2026-12-13-statement-typecheck.md) pins `b7ae03c:proofs/GOALS.md` and Lean `93e30ff`. Its issue table already anticipates some later changes, particularly pending entries, hidden receiver evidence, charge/output pairs, DOWN and successful envelope checks. The code comparison uses the integrated tree at `cb4da0f`, including both replay clients. The new source is read from the Git object on `codex/w1.2`, independently of the working copy of GOALS.

| Source | Pin |
|---|---|
| Earlier GOALS SHA-256 | `9acf50ff1b50d77b9fd5d4cc4584dd6574ee0b14cd687015f5d31e6344002cd4` |
| W1.9 text and review map | `e96dcb9:proofs/GOALS.md` and `e96dcb9:proofs/report/w1.2/W1.9-REVIEW.md` |
| GOALS blob | `33155bb89b87dcad7ef66b1208493f3a553cf6db` |
| W1.9 GOALS SHA-256 | `5abf7df3e8d8235d5aadaaa425068c0830a9b2351b2d668a8323125642bcf984` |
| Decisions | `9cc3c0d:proofs/report/decisions/2026-12-13-peter-review.md` |

The initial candidate `92f9f79` was superseded at L3, 145–146, 830, 836, 842 and 846. G8 and G9 use timing A throughout. All new references below are to the revised file. For the literal edits run `git diff -U0 b7ae03c e96dcb9 -- proofs/GOALS.md` from the repository root.

## Text differences and type consequences

### Scope, timing and contracts

| Old lines | New lines | Change and treatment |
|---|---|---|
| 3–29 | 3–7 | Review status and provenance. No protocol parameter. |
| 131, 137–139, 147, 150, 154 | 109, 115–117, 125, 128, 132 | 2A permits initially controlled roles and adaptive losses at their own commit. Scope by affected party, context, registration, slot, generation, endpoint, role, time and underlying key across aliases. Separate extraction, signing authority, actual calls, UV permission, control and factor loss. Prior knowledge persists. Setup and the history adapter supply these facts, including losses before the test. |
| 142 | 120 | Distinguish records (envelope, masking key, client public key, identifier), applicable OPRF seed/key and both. No automatic AKE key, session, later snapshot or control. See G5 and G6. |
| 160–168 | 138–146 | G1a through server acceptance, G1b server integrity without a disclosure cutoff. G2 through each decision. G3 through honest exchange with no matching reveal at any time and branch-specific later erasure. G4 retains client and peer conditions through acceptance. G5 accounting, probability and UV have different horizons. G6 keeps the combined snapshot and observation horizon. G7 checks authority through commit. G8 includes local transitions. G9 includes earlier successful stages. |
| 256, 258, 266, 268, 278, 282 | 234, 236, 244, 246, 256, 260 | One continuous logical history under A7a. Serialize authentication per slot. Reject overlapping OPAQUE starts per client/context, allow unrelated activity. Separate KE3 from admission. Require signature and A2 before a charge, independent or charged registration/update, whole-run update and permanent block for recovery. `Domain`, `StateChecks`, G5 and G7 expose the relevant contracts. Correct start, charge and state instrumentation remains external. |
| 346, 350–353 | 324, 328–331 | P1 checks resulting charges, including simultaneous changes, against B(h+1) before automatic or administrative reopening. P4 counts each applied unlock once. Mere closure adds no reopening. P2/P3 last-reservation and cancellation choices apply to examples. |
| 435, 440, 446, 455 | 413, 418, 424, 433 | PI-1 for G6 before disclosure. Predeclare symbolic caps. A3b grants bind principal, context and registration. Server checks remain required after compromised delivery, which cannot support a recipient inference. |
| 463, 492, 496, 508–509, 511, 513, 519, 521, 526 | 441, 470, 474, 486–487, 489, 491, 497, 499, 504, 510 | Separate operational and primitive assumptions, including A8 method, retry, reset, recovery and reuse, A9 protected operations, A7a state continuity, C4 cross-use and A10 transfer. These are parameters. There is no chosen provider or computational instantiation. |
| 534, 538, 541, 558, 561, 564, 570, 574 | 514, 518, 521, 538, 541, 544, 550, 554 | Seven bounded scenarios delimit applicability of the premises. They do not add goals or strengthen a conditional result. |
| 664, 668, 678 | 652–658, 668 | Preserve quantification over conforming provisioned policies, admissible adversaries and every admitted finite history for fixed variant, configuration and resources. Quantify experiments separately. V1 includes the concurrency limits above. ACL2/DyLean and S384 evidence boundaries add no universal premise. |

### Event vocabulary and independent observations

[Base.lean](../../lean/statements/Statements/Base.lean) keeps every record, field, optional marker, set, argument order and payload name. The ten records move from L586–595 to L568–577. The 62 event signatures move from L603–636, 642–644 and 653–660 to L585–618, 630–632 and 641–648. No new wire field or event constructor was introduced. The following are the changed observation requirements, including the new evidence paragraphs. The line comments now identify the new declarations.

| Old lines | New lines | Observation and check |
|---|---|---|
| Before 579 | 558–560 | 9A keeps observations independent of the claim. An index may be shared. An occurrence identifies one observation. Keep malformed and unsupported decisions in scope. |
| 617 | 599 | `PendingCreated`, `ResponseAcceptedAndConsumed` use the actual presented entry, even unresolved, plus client-local time, timeout and transport state. Network loss can be invisible. |
| 623 | 605 | `RegistrationChallenge`, `RegistrationVerified` use the pre-generation ceremony. Independently compare the validated credential identifier, public key and proposed record against the write. |
| 625 | 607 | `SessionCreated` needs the concluding authenticated receipt and completed run. Refusal creates no session. `SessionEnded` remains the terminal observation. |
| 628 | 610 | `KE3Checked` includes failed checks and their reserved run and finalize receipt. `AttemptSettled` records a terminal outcome, never another charge. |
| 630 | 612 | `ChallengeIssued`, `ChallengeInvalidated` use server time for issuance, acceptance and invalidation. Separate the challenge token from optional local authority. |
| 631 | 613 | `LocalUV`, `TokenAuthorized` require actual use, supporting verification, scope and local time at use. The method/window contract supplies reset and recovery semantics. |
| 632 | 614 | `AssertionIssued` and `AssertionAccepted` are distinct. Link the latter to verified input and live challenge consumption. Honest issuance needs additional origin premises. |
| 636 | 618–622 | `GenerationChange` needs the concluding receipt, observed installation, authority and before/after state. `DecisionLinks` requires one independently causal local `RequestReceived` no later than each KE3, creation or change. On success check final authenticated peer, slot, run and generation information. OPAQUE creation shares its successful KE3 receipt. Missing or ambiguous provenance fails even when labels or times coincide. |
| Addition | 624 | Project device history by scoped key, aliases, role, input and actual result. Match 1FA operations and link DE-PWD results to prior inventory or `DepwdOp`. A proof reference grants no knowledge. |
| 656 | 644 | `LeakFactor`, `DBLeak`, `ServerControl` have independent affected-scope predicates. Project actual contents across shared keys. All three applicable snapshot classes stop G5p. Only combined disclosure supplies G6. |

### Goal-by-goal changes and witnesses

Names below refer to [Statements](../../lean/statements/Statements). Each example checks the named input or finite condition only. An absent execution-level witness is identified with the missing evidence. The setup in `Claims.lean` supplies continuous history, provenance, independent live attempts and managed-call logs. There is no global witness for `Goals`, `Domain`, `StateChecks`, `DecisionLinks` or `ManagedEvidence`. Such a witness would require a reachable joint policy instance with actual handler and provider logs. The traces do not supply those observations.

| Old → new lines | Lean change and scope | Evidence or reason left open |
|---|---|---|
| G1 692, insertion → 682–688 | `Transport.OriginAnte` checks the registered target CSK and equivalent keys including initial authority. Any `SignAccess` or `ExtractDevice` under that key, regardless of target or input scope, through acceptance excludes the claim. Earlier honest send, agreement, verification and injection are conclusions. `ServerAnte` has no such cutoff. G1b checks session owner, verified CSK, factor and replay under server integrity, A3a, A2, A5 and A7a. Separate signing profiles, FIDO credential, challenge and optional effects. | `pairAnte`, `keyWideControl`, `serverAnte`, `effectAnte`. The managed byte example still needs three independent extension-call records. |
| G2 698, 702, insertion → 692–702 | Each dispatch and each acceptance needs a trusted current map, unique interpretation, defined handler, successful mode and envelope decisions, permitted mode, live 2FA session where applicable, duplicate rejection at every depth and revalidation under the decision version. No honest sender premise. | `publicAnte`, `privateMode`, `modeControls`, `decisionControl` including a stale version. Parsing from actual bytes remains external. |
| G3 712, 726, 731–732, 735, insertion → 710, 724, 729–733, 739 | Compare allowed disclosure functions separately from all actual outputs through the horizon including silence, errors, exchanges and later effects. Eligibility cannot be selected by private outcomes. Distinguish ordinary established key, separate CEK, both 1FA directions and service data. `wrapOK` excludes the OPAQUE export key. Later branches need matching completion, both erasures and the named remaining exposure guarantees, including shared-CAK separation for 1FA responses. Retain all earlier knowledge. Transcript choices remain L3 references. | `sessionAntecedents`, `dataAndCekAntecedents`, `wrappingControl`, `laterAntecedents`, `bothWorlds`, `bothTerminalWorlds`. Actual disclosure completeness, post-erasure profiles and reductions remain external. |
| G4 743–749 → 743–751 | Quantify actual client consumptions first. Require one eligible entry tied to the earlier send, authenticated response header, mode, schema, signature and local atomic consumption. Signed-content origin requires honest server emission through protected SSK authority. Exact request identity additionally requires authenticated binding or justified historical uniqueness and provenance. No per-message 2FA credit for `jwe_hash`. | `replyAnte`, `finalAnte`, `controls`. Local failures give no peer evidence. The S384 extension covers one outstanding exchange and still needs independent emission evidence. |
| G5o 755, 759 → 757, 761 | Preserve the separate all-prefix integrity claim. Count distinct (charge, output) pairs by charging interval, deduplicate repeats, forbid a second distinct output per charge and require correct association or independent keys across interfaces. `Policy.Opaque` and `Unlock` add the P1/P4 tests above, including the independent proposed total and the unlock-to-reopening link. | `G5o`, `G5free`, `G5unlock`, `G5auto`, `G5last`, `G5cancel`, `G5finish`, `G5down`, `G5other`. No joint PI implementation or fixed N/K scheduler assumed. |
| G5p 761–765 → 763–769, 775 | `disclosure`, `stops`, `measured` separate factor loss, each applicable snapshot class, uncharged installed-key evaluation and server control from success, replacement and horizon. AKE-only and DE-PWD-key-only losses do not suffice. No continuation under C5r and no inference about offline tests. Keep predeclared H, J and J times the maximum B over 0 through H for the fixed no-crossing branch. | `disclosureClasses`, `unchargedCut`, `G5p_antecedent`, `G5down`. Crossing terms, heterogeneous caps, extra information, C5 deviation and the actual execution law are open. |
| G5f 765 → 771–777 | Separate `Challenges` from method-specific A8. Check verified input, live challenge, strict server deadline, expiry invalidation at or after deadline and at-most-once acceptance. `LocalEvidence` checks successful UV or actual token, its supporting verification and unexpired local use. Count local attempts without requests. A probability claim also needs U, C6 and no independently usable token. | `G5f_antecedent`, `G5token`, `G5expired`, `local_without_request`. No concrete A8 assurance or complete expiry instrumentation. |
| G6 769–775, insertion → 781–804 | `deviceEligible` requires honest installation, combined disclosure and inventory through observation. G6a checks known effective references against deduplicated coverage and prior or matching results, channel values against actual agreement calls, and non-export of private keys/intermediates. Include releases before and after the snapshot. Exclude extraction, direct disclosure, unrestricted equivalent authority, active control and omitted interfaces. Signing alone does not end this claim. | `snapshotAntecedent`, `snapshotEmpty`, `snapshotNoEffectiveInput`, `deviceAntecedent`, `twoOutputs`, `providerInputs`. The sample deduction relation is direct visibility of term labels. |
| G6 771, 775 → 783–800 | B uses independent dedicated keys. A shares the CAK and needs protected typed-only outputs, disjoint unambiguous scoped one-way derivation with at most one effective reference per visible result, complete alias/retained inventory and insider independence, plus authorization, cutoffs and result logging on every interface. G6b additionally requires joint security for A. | `sharedProfileInputs` and `providerInputs` exercise both symbolic profiles. `deviceExperimentAntecedent` checks experiment inputs only. No joint reduction is supplied. L1 evidence for shared A does not instantiate the generic claim or B. |
| G7 781, 789–793 → 808–822 | Quantify store write occurrences and change events independently, including missing counterparts and duplicate writes. Match scope, run, predecessor, generation, authority and validated bytes in one commit. FIDO verifies the issued challenge, public key and credential identifier on the concluding receipt. Single-use grants bind principal, context and registration. Updates require the current same-slot credential and one live whole-run authorization, checked at commit. Recovery requires permanent block. Failure allows early cancellation. Preserve final response, invalidation and independent effects. | `install_antecedents`, `registration_check`, `predecessor_check`, `failure_antecedent`, `optional_antecedents`. Actual write provenance, block path, pre/post state and authorization remain obligations for the handler. |
| G7 insertion → 824–826 | `BoundContinuation` binds operation, context, registration, slot, run, predecessor version, proposed identifier and expiry. Match issued and presented values, authenticated target, live recheck, single use and installed identifier at the same commit. B keeps server state. A uses authenticated stateless data. Separate placement from `IdentifierPolicy` for fresh per-run identifiers and independent or charged evaluation. | `bothPlacements` tests both profiles across change kinds, expiry equality and a wrong run. No executable identifier allocator, signalling choice or 18a–d deployment assumption. |
| G8 799–805, insertion → 830–838 | `G8a` checks configured version, peer, lookup keys/results and actual keys for acceptance, session creation and change, allowing overlapping identifiers. Require per-context 1FA addressing and key selection, A2 freshness in 2FA. `G8b` covers observed local transitions even without receipt or acceptance. Trust is required through each decision or transition. Compare the other context at the same clock, isolating independent causes and unaffected registrations and sessions. | `paired_contexts`, `local_creation_change`, `context_state`, `localTransition`. Encoding, reversal and real store isolation remain external. |
| G9 809–813, insertion → 842–848 | Scope honesty and authenticated role map through each successful envelope, inner or factor check, including success before later rejection. Require the complete set at acceptance. Check stage-specific interpretation, trusted role set, actual fields, key, agreement partner, compatibility, point validation and same-version successful `SuiteChecked` by that index. Reject invalid completed receipts before dispatch or acceptance without forbidding earlier valid stages. | `earlyStage`, `envelope_antecedents`, `envelope_role_map`, `factor_antecedents`, `mismatch_antecedent`. No selected suite or complete byte-to-role adapter. |

## Witness inventory

The insertion at L850–1243 concerns W1.5/W1.6. It is outside this statement check. Old L817, 821, 835, 837–838 and 904, 930, 933, 937, 939 now correspond to L1246, 1250, 1264, 1266–1267 and 1333, 1359–1361, 1364, 1368, 1370. The revisions separate abstract observations from W5.10 execution, clarify empty ENROL and blocked RECOVER, the example-only policy and clocks, require actual timeout/delivery, both G6 profiles, full role observations and one joint candidate instance. Absent map, ordinary closure and expired pending controls stay outside the key set.

The regenerated manifest from `ListCases.lean` matches all **51** rows at L1273–1323 (formerly 844–894). The [index](witness-index.psv) changes only the source line, by +429 for each row. No key additions, deletions, reorderings or evidence-name changes. There are **178** distinct keys, **200** projections and **2,254** observations counting repeated fixtures. All structural and reference flags are true. All model statuses remain open. The new controls are additional theorem checks, with no change to the case axes or their cardinalities.

## Build and audit

Lean 4.36.0 on the 9950, local detached runs at nice 19 under `capped 16`, six Lean threads for the statement build. Run the following in `proofs/lean/statements` with the pinned Git objects available. The [checker](../../lean/statements/check_w19.py) uses `cb4da0f` for the frozen ordered index and the exact GOALS blob for source declarations. Use `--write-index` only to regenerate the checked index.

```sh
lake build
python3 check_w19.py
bash replay11/run.sh
bash replay/run.sh
```

Lake completed 24 jobs. The [transitive audit](2026-12-13-w19-axioms.log) covers **77 named theorems and 44 definitions** (previously 66 and 27). Of 121 results, 24 use no axioms, 73 use only `propext`, seven add `Quot.sound` and 17 also use `Classical.choice`. No other axiom, `sorry`, `admit` or native decision procedure was found. The checker independently expands the axes and verifies the Lean report, evidence names and declaration coverage.

| Artifact | SHA-256 |
|---|---|
| Statement audit | `2437e44cc55639458bcca8b773d2af72d72b0f92997dbf3975aa84ceee9ed6ae` |
| Manifest and case listing, identical to W1.8 | `1ccec35532093672dd061fcf8a6eb266b8b70d61403ed91d757d74893666d108` |
| Regenerated index | `0b535fa95fb8f232ca6a099f671713cfd8643bf8126e3256ac9ccbbc88f67429` |

## LN4 replay results

Both clients rebuilt. Only the expected index digest changed in each runner. No trace, parser, schema, verdict or replay predicate was edited. Both verified all 103 input digests, passed the reader and byte checks and rejected the 22 malformed controls. v1.1 rejected the additional 16 malformed controls. Each version had 103 typed finite projection matches, two closed histories and 101 parametric histories. The following outputs and their audit logs compare byte for byte with the prior certification files.

| Version | Events | Audited | Unconditional / conditional / failed reference checks | Branch checks |
|---|---:|---:|---|---|
| [v1.1](../certification/2026-12-13-event-coverage.psv) · [audit](../certification/2026-12-13-event-coverage-axioms.log) | 1,590 | 752 | 103 / 0 / 0 | 7 unconditional, 84 conditional, 12 incomplete |
| [v1](../certification/2026-12-13-ln4-replay.psv) · [audit](../certification/2026-12-13-ln4-axioms.log) | 1,313 | 721 | 62 / 40 / 1 | No v1.1 branch classification |

No new type or reference failure. The known v1 failure is `G4transport/one`, missing the earlier `ClientSend` for the pending reference. The twelve incomplete v1.1 branches are `G5block/opq`, `G5cancel/opq`, `G5expired/managed`, `G5expired/platform`, `G5finish/opq`, `G5free/opq`, `G5last/opq`, `G5o/opq`, `G5other/opq/independent`, `G5p/opq`, `G5unlock/opq` and `G7unlock/opq`.

Reference success checks the replay's existing projection. In particular `Permitted` alone does not establish `AtDecision`, `Supported` does not supply independent `LocalEvidence`, and `disclosedAt` does not establish device eligibility. Observing a change, scoped event or successful stage alone cannot establish installation correspondence, unobserved state isolation or the trusted role map. No new W1.9 conclusion is inferred from old traces.

## Review items

- **Timing at a shared commit (L763–767).** The existing prefix convention includes the stopping index and excludes later indices. Success must be counted at its cutoff. If an unrelated premise loss and a success can share one logical commit, the text gives no finer ordering. Peter should confirm the treatment of such ties before using a numerical bound. No claim is made for a post-loss continuation.
- **Evidence boundaries (L620–624, 816, 824).** The authenticated-change adapter receives both predecessor and new generation. Which bytes authenticate each applicable value is profile-dependent. Keep credential identifier, record bytes, role aliases and actual write provenance distinct. Resolve 18, 22 and 23 with Stefan before selecting a deployment. No complete implementation witness exists for these projections.
- **B3 and W5.10.** v1.1 omits `IndependentEvaluation`, `Lock`, `AdminUnlock`, `LockExpired`, `Block` and `ClientRevoked`. Reconcile the two cancellation/finish race cases and both expiry cases with the extra receipt and rejection observations in the separate v1.2 work. Preserve independent actual causes and the full provider history. The joint twelve-clause instance, active-state construction, reachability, primitive contracts and A10 transfer remain open.

## Addendum · G5p shared-commit rule A (13 December 2026)

Peter chose A for the timing question at a shared commit (decision record `6381d41`). The text is at `246c21e:proofs/GOALS.md`, blob `f4ac9c27448ca41dc1727dbd14f33269f5b6faef`, L767. Only the G5 hash changed, to `01dd954b941d66050aaa215df914c4819581eac748366c082b78240d76c96736`. The checker now reads that blob. Lines 568–648 and 1272–1323 are unchanged.

| Text at L767 | Lean |
|---|---|
| Record each disclosure and server control as a logical commit separate from *any* success. | `completion s` covers every `FactorCompleted` of the subject, authorized or not. This is broader than `success`, which covers unauthorized completions only. `separated p s t` requires that no row with `disclosure p s` true shares an `idx` with a completion row. `conditional` now requires `separated p s x.path = true` for every path in the law, next to `Budgeted`. |
| A success sharing a commit with an uncharged evaluation under the installed key is in the probability target. | No change: `measured` stops only at rows with a strictly larger `idx`. `separated` does not constrain `unchargedInstalled`. |
| Coverage still requires proof. G5o still requires the charge. | No change. `c5Coverage` remains an input, and `Associated` still forbids any uncharged installed-key release. |

**New checks.**
- `sharedUncharged`: an unauthorized success in the same commit as an uncharged evaluation stays in `measured`, and the path is `separated`.
- `separatedDisclosure`, server control or factor disclosure in the same commit as a completion fails `separated`:
  - with an unauthorized completion;
  - with an authorized completion;
  - with factor disclosure in place of server control.
- `separatedDisclosure`, the control in its own earlier commit: the path is `separated` and the success leaves `measured`.
- `separatedDisclosure`, the shared commit: shows the success that the new premise excludes.
- `G5p_antecedent` now also witnesses `separated` on all 16 paths of `law16`.

**Results.**
- Lake built 24 jobs.
- The [audit](2026-12-13-w19-axioms.log) has **79 theorems and 46 definitions**, all using only `propext`, `Classical.choice` and `Quot.sound`. Its SHA-256 is `4b88f6466cef2e9201117fd399a16a87ce49075b65d48243a91b4a0c8bf4cd64`. Compared with the previous audit, the only differences are four added lines: `sharedUncharged`, `separatedDisclosure`, `completion` and `separated`.
- The manifest listing and the index are unchanged (`1ccec355…6d108`, `0b535fa9…67429`), with 178 keys.
- Both replay clients produced results and audit logs byte-identical to the certification files:
  - v1.1: 103/0/0, with branches 7/84/12;
  - v1: 62/40/1.
- `G5p/opq` remains incomplete.
