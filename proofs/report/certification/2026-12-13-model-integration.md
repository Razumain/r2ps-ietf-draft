# Integrated ACL2 model · provisional results for Peter

13 December 2026 · 9950 · `codex/model-integration` · source `75db33ba8bd6e3909062bfb0774546ab69c1df7b`

**Recommendation.** Keep the integrated books as the provisional ACL2 baseline. Use the bounded A2 result and the new session-key and CEK statements in the comparison. Require the authenticated response header for the conditional G4b claim. Keep the end-to-end goals open until the event observations, profiles and implementation correspondence are agreed.

The two merges preserve the requested inputs. `0593e63` joins `5d3d979` and `b0b5973`. `ad50075` adds `a7024ee`, including G6 and G3f. The integration changes are confined to this branch. GOALS at `bb150a6`, PLAN §7.3, the header proposal at `4ef7081` and the statement-fidelity review at `3a08c4d` inform this assessment. The older reports describe the earlier source revisions.

## Goal coverage

Paths omit `.lisp` and start in `proofs/acl2/model/`, except that `spike/` is its sibling. V1 fixes a server, context, registration per client, two honest clients and one insider, fresh session names and the sign service. Time counts commits in V1. R uses a distinct response history with an external clock. T and NIL below are the values of the R flag `fix`. A10 implementation and computational transfer remain open throughout. Each row describes a proved restriction of its goal.

| Goal | Theorems | Books | Premises and contracts | Variant | Open |
|---|---|---|---|---|---|
| G1a | `sp-g1a-agreement-slice`, `sp-g1a-record-slice`, `sp-g1a-injective-slice` | spike/agreement, spike/server | Valid V1 trace and target step, protected client signing capability and server, A2, A3a, C2/C3. Equal symbolic request and same earlier session record | Fixed owner CSK, V1 OPAQUE | Independent receipt identity through each check, concurrent changing registrations. Gap 1 weakened-receiver check declined |
| G1b | `sp-confirmation-chain`, `sp-live-chain`, `sp-g1b-slice`, `mi-a2-commit`, `mi-a2-distinct` | spike/server, spike/receiver, mi-window | Valid next acceptance, ideal KE3, immutable generation, A2, A5, A7a, C5. Receipt membership, live sign task and atomic insertion | V1, inclusive window, insiders included | PI-1 deferred decisions, receipt occurrence and generation changes. Gaps 4–5 weakened checks declined |
| G1b-FIDO2 | `fi-g1b-fido2`, `fi-shared-insertion`, `fi-verified-completion`, `mi-fi-origin`, `mi-g1b-origin`, `mi-a2-distinct` | fido/server, fido/evidence, mi-service, mi-origin, mi-window | Valid FIDO2 prefix and step, FIDO-created record, C4/C6 agreement, trusted RP and local evidence, PI-F1, A2. The joined result also assumes a valid R trace | Direct or scoped local authorization, atomic admission, shared cache | Key agreement transcript, actual UV events, multiple registrations, rechecks. Gap 6 weakened check declined |
| G2 | `sp-g2-slice`, `sp-g2-witness` | spike/mode | Trusted two-entry map, unique verified interpretation and live session when required, A3a and PI-1 | Create in 1FA, sign in 2FA | All dispatch occurrences, dynamic configuration and handler/receipt correspondence |
| G3s | `sp-prefix-secrecy`, `sp-g3s-private-data-slice`, `mi-g3s`, `mi-fi-g3s`, `mi-integrated-preserves`, `mi-response-secrecy` | spike/goals, spike/trace, mi-keys, mi-origin, mi-secrecy | Policy-valid V1 and ordinary prefix, or valid FIDO2 and R prefixes with no modeled session loss. For response terms require passive views and intact authority. A3a, A9, C3–C6 as applicable | Distinct root and derived CEK. Private service data separate. Both R flags | General matching endpoints, alias-complete exposures, arbitrary compositions, response field secrecy after opening and computational G3c |
| G3f | `cp-g3f`, `cp-g3f-prefix`, `cp-g3f-derived`, `cp-g3f-v1-private-data`, `mi-late-preserves`, `mi-late-cek` | compromise/forward, compromise/schedule, mi-forward, mi-keys | Matched V1 session, valid ordered continuation with endpoint erasures before exposure, A6a/b, provider guarantee C5 | OPAQUE only, `fs` true. Later long-term AKE and database exposure | Justify C5, actual erasure, retained application copies, FIDO2 branch. No static-recipient 1FA forward secrecy |
| G4a | `ra-g4a`, `ra-g4a-occurrence`, `ra-never-reconsume`, `mi-g4a-wire` | response/local, response/pending, mi-replies | Valid R and actual acceptance, A7b pending discipline, trusted configuration, ideal open. One eligible local send consumed. No C2 source premise | T or NIL, both modes, successful and authenticated error responses | All service schemas, local clock fidelity, real parsing and common receipt |
| G4b signed-input source | `ra-c2-at`, `ra-source-before-receipt`, `ra-signed-origin` | response/source, response/origin | **Assume** `ra-c2` and `ra-safe` for the relevant scope. A checked receipt then has an earlier server source for its signed input | Source machinery parameterized, `ra-signed-origin` uses T | Establish C2 from the signing provider and complete observations. Deduction alone cannot identify the sender |
| G4b peer and contents | `ra-addressed`, `ra-g4b-origin`, `mi-g4b-origin` | response/origin, mi-origin | Source premises plus valid R, acceptance and A3a routing. Recover earlier emission, peer, response, class, protected header and timing | T only, decision 11 | NIL has no such proof. Reconcile all profiles and delayed delivery. Equal signed contents do not imply equal IV |
| G4b request identity | `ra-exact-history`, `ra-g4b-full` | response/history, response/origin | Add **both** `ra-request-auth` and `ra-unique` for the scope to the peer result's premises | T, historical uniqueness | Establish independent server request provenance and uniqueness through delivery. A2 alone is insufficient |
| G4b optional injection | `ra-g4-injective` | response/injective | Current and earlier acceptances, C2, safety at both relevant prefixes, current-scope `ra-unique` | T, distinct server origins | Stronger optional result. Separate from exact request identity and its provenance requirement |
| G5o | `oa-g5o-at`, `oa-g5o-nk-explicit`, `oa-injection`, `oa-registration-independent` | opa-g5o, opa-parallel, opa-ledger, opa-domain | PI-2–4, complete mediation, generation-specific key namespace, C5. Releases inject into charges and charges stay within policy at every prefix | Generic policy and N/K instance | Actual interface inventory, registration separation, recovery and budget reset fidelity. Weakened checks for gaps 4–5 and 13 declined |
| G5f server | `fi-g5f-server`, `fi-g5f-distinct`, `fi-consumption`, `fi-support-cases` | fido/single-use, fido/contracts | Valid steps, fresh challenge, PI-F1. At most one authenticated completion and one admission per challenge | Admission can be declined, exclusive deadline, scoped or direct support | A8 covers local attempts, time and authorization reuse. No device count from server events. Gap 6 weakened check declined |
| G6a | `cp-g6a`, `cp-g6-passive`, `cp-composition`, `cp-distinct-operations` | compromise/bound, compromise/joint, compromise/composition | Passive snapshot, honest install, complete alias and prior inventory, A9, C4/C5, typed non-exporting interface. Distinct supported references bounded by distinct prior references plus releases | One installed scope, includes releases on either side of snapshot | Gap 8b provider separation, alternative handles, multi-context coverage and computational G6b. Keep this schedule separate from G3f |
| G7 | `g7-install-iff-notice`, `g7-both-rounds`, `g7-no-double-consumption`, `g7-no-install`, `mi-changed-iff`, `mi-write-history` | g7-commit, g7-origin, g7-history, mi-observations | A3a/b, A5, A7a, C5/C6, authentic grants and serials, single commit order. Record or generation deltas agree with change notices at each modeled step | Single slot, typed finalize evidence, PI-5 | Physical writes and durable notices, same-value writes, unique protected final transmission, exclusion of later reuse of closed runs |
| G8a | `cx-g8a-receipt`, `cx-g8a-create`, `cx-g8a-change`, `cx-g8-direct-evidence`, `mi-receipt-scope` | ctx-receiver, ctx-isolation, mi-observations | Authenticated local context, scoped configuration and material, ideal C2–C6. Changed receipt projection identifies its receiver scope, envelope and 2FA liveness | Context-local selectors, request digest only | Mechanism linking independent context to every decision and provider use, including read-only outcomes and other response profiles |
| G8b | `cx-g8b`, `cx-interleave`, `cx-g8-decisions-interleaved` | ctx-state, ctx-isolation | Context-tagged atomic writes and local reads. Foreign changes preserve the complete other projection | Arbitrary interleaved batches | Physical sharing, scope assignment, side effects and versioned histories |
| G9 | `g9-each-success`, `g9-no-downgrade`, `g9-stage-details`, `mi-executed-index` | g9-enforce, g9-profile, mi-observations | A3a, PI-1, independently supplied route, ordered observer rows and configuration revision. Dispatch identifies the expected key and operation at each actual row index | Fixed roles, configured mixed suites, request digest only | Provider call completeness, real point validation, actual decryption linking both strings and the receipt, configuration transitions |

The declined checks for gaps 1, 4, 5, 6 and 13 remain open. No result here establishes the behavior of a weakened receiver.

## Review dispositions

1. **A2 — fixed at the ACL2 statement boundary.** The original ACL2 `sp-current` and `sp-hits` already implement the bounded test. The review assigns permanent nonce exclusion to Lean. The V1 server uses the number of earlier commits as its clock and tests `iat − 2 ≤ now ≤ iat + 100`. The client and signed timestamp/nonce are recoverable from the signed input. Equal inputs therefore identify the same replay identifier and window. While a second acceptance would be current, the first insertion would still count. `mi-retention` proves that counting the filtered cache gives exactly the existing hit count. `mi-a2-commit` proves zero before and one after insertion at the same time. `mi-a2-distinct` proves duplicate-free signed inputs on all chronological acceptances of either trace family. The assertion checks both endpoints and eviction at the next tick. A full history is a proof representation. The decision ignores expired entries. There is no permanent-history premise in these ACL2 results. The stronger Lean profile remains separate. No claim concerns external effects, unique delivery or nonce uniqueness outside the window.
2. **Wrapping — fixed for symbolic terms, provider bindings left for Peter.** `spike/channel` defines a common 32-byte A256GCM HKDF abstraction `mi-cek`, with the factor profile fixing the omitted parameters. Its root, output and export-key constructor are distinct. V1 and FIDO2 service boxes now use `sp-cek`, direct R replies derive from a scoped session root, context envelopes use `cx-cek` over the completed factor, and the G7 final response view derives from an opaque task root. The G9 example names a derived CEK handle. No channel uses an export key. The direct header still uses `dir`. `mi-service-wrap` and `mi-reply-wrap` check the keys selected by the actual symbolic wires. The separate `cp-message-key` direction-labelled observation is an additional G3f term. `mi-late-cek` covers the actual V1 wrapping key. The simplified KDF does not fix a new byte encoding. W5.10 must identify each local root with the correct provider output, authenticate the profile, justify the salt, label and transcript encodings, and map G9 handles to the derived material. Equality between the independently scoped V1, R, context and detailed FIDO2 roots has not been proved.
3. **Response header — documented and checked.** `mi-first-header` identifies the V1 response's signed hash with the hash of its actual outer header. `mi-proposal-header` and `mi-g4a-wire` check the R proposal's signed protected-segment digest. The V1 hash is a symbolic header projection. The R digest is over the ideal original encoded protected segment. Neither comparison establishes compact-byte equivalence. G4a works for both flags. All peer G4b claims above require T. Lean's original reply lacks that digest. The G8 and G9 projections retain the older request-only digest profile. Peter must choose a common transcript before any cross-model implication is claimed.
4. **G4b — documented separately in the table.** C2 supplies provenance of signed inputs. The proof uses that fact to recover routing, class, exact signed response and strict order. The request-identity result needs two further history assumptions. Optional injection needs the safety and uniqueness conditions stated in its own row.
5. **G7–G9 — fixed for modeled observations, W5.10 open.** `mi-write-history` compares record and generation snapshots against the notice projection for an arbitrary sequence, including unchanged steps. `mi-receipt-scope` starts with a difference in a store projection after the actual modeled receipt commit. `mi-executed-index` relates each indexed row at dispatch to the same log position, expected operation and key. These results still require independent observation of all physical installations, scope assignments and actual provider calls. No logging completeness, persistent atomicity or primitive validation follows from a matching list.

## Deduction and contracts

The existing terminating `derivable-p` and its finite-proof equivalence `dy-iff` in `dy-check` quantify over arbitrary terms and frames. No new trusted deduction rule was required. The integration supplies constructor equalities, new frame invariants and trace-level corollaries. The old-language comparison is restricted to `dy-old` queries. It does not erase the distinction between the extended DH equation and the earlier syntax.

| Boundary | Certified bridge | Limit |
|---|---|---|
| Assertion | `mi-verified-signature` maps successful verification to the registered signing role, authenticator data and client-data hash. `dy-fi-private-field` excludes field 9 | PI-F1 and valid local evidence are still required |
| Challenge token | `mi-token-open` binds the protected issue time, client, context and challenge to the ideal server key | The extension exposes only the sealed representation |
| Agreement | `mi-ka-points`, `mi-ka-binding`, `dy-fi-points-visible`, `mi-no-cek` separate public points from opaque authenticated agreement and its derived output | C4/C6 provide the agreement. Visibility of the points cannot establish it |
| R signature and envelope | `mi-response-operations`, `mi-digest-reflects`, `mi-signature-source` and `mi-g4b-origin` connect the emitted wire and earlier signed input to the checker | Native signed input is one term. Local projections are outside the public destructor rules. The 1FA recipient key is idealized |
| Exactness | `mi-fi-exact` specializes the spike result to valid FIDO2 service prefixes. `mi-public-exact` and `mi-join-exact` reprove agreement with the old proof relation for the larger views | A ready frame must contain the consequences of enabled openings. Both halves are checked again after joining |
| Preservation | `mi-public-preserves` excludes native JWS, signed input, signing and wrapping keys, opaque atoms and the detailed FIDO2 CEK in the passive view. `mi-fi-g3s` and `mi-integrated-preserves` protect service keys and private data after joining. `mi-late-exact` covers the separate post-erasure frame | No theorem grants secrecy for arbitrary disclosures or arbitrary concatenation of the G6, G3f and R frames |

`mi-public xs tr` includes the token of each issue, projected assertion signatures from finalize records, and the actual server reply wires. Public labels and points are synthesizable. The extra view omits client-local evidence, deliveries, decrypted values and exposure events. `mi-join` adds the original service observations, including their own loss rules. `sp-lost` includes insider ownership, session reveal, server control and the prior-match predicate. Its negation alone does not establish that a session exists. For an instantiated security claim, require an actual matching establishment. The FIDO2 origin theorem selects an existing FIDO2 record. It does not classify every creation.

The joined traces are independently valid histories. The certification detects inconsistent ACL2 events, while the comparison also identifies contracts that still need reconciliation. V1 uses fresh session names. G8 permits repeated selectors across contexts. R resolves a session under its signing authority throughout the delivery horizon. R fixes ES256 while G9 permits configured role suites. The OPAQUE late-disclosure schedule is separate from the G6 early snapshot. The challenge-token key, task authority and scoped session roots remain ideal references. These differences prevent treating the loaded books as one implementation trace.

`mi-observation-example` checks two V1 acceptances, an actual FIDO2 chain, a published assertion and sealed token, both R modes and the post-erasure CEK on the positive examples. The observer derives the service and reply wires while the named roots, CEKs and inner response signatures remain unavailable in that example.

## Certification

The clean run used ACL2 8.7 and the private copy of system books pinned at `bc6f4f49e81a0711214a8d91f0d06e0e084d2204`. A Git archive supplied only the 261 project Lisp books and five ACL2 preambles at the source revision above. The system dependencies were prebuilt. Project certificates were excluded. The generated `audit-all.lisp` includes each project book in Git path order and certifies the complete load in one ACL2 world. Its source is embedded in the receipt.

The 261 books comprise 140 attachments, 18 wire, two policy, 14 spike and 87 model books. All passed, as did the generated joint book. The line-initial scan of named definitions, constants, macros, labels and theorems found 1,888 names, all distinct. Redundant dependency inclusions occurred in the joint load. No incompatible event blocked it. The scan does not enumerate every macro-generated event. A source scan found no direct skip-proofs, defaxiom, defttag or set-ld-skip-proofsp forms.

The detached tmux job used `~/.local/bin/capped 8`, `cert.pl -j 4`, and `timeout -k 1s 59s` per prover. It ran from 01:51:59.587 to 01:53:58.892 UTC. Wall time was 119.305 s. Per-book times summed to 461.659 s. The maximum was 15.210 s for `wycheproof-es512-134-165`. Joint load took 1.241 s. Largest individual peak RSS was 646,920 KiB. All 262 measured prover exits were 43, ACL2 certification success. Both driver statuses were zero.

The new books have 853 physical lines, 85 top-level theorems and one assertion. The following table reports cert.pl elapsed seconds and process peak KiB.

| New book | Lines | Theorems | Seconds | Peak KiB |
|---|---:|---:|---:|---:|
| mi-contracts | 79 | 8 | 0.090 | 237,196 |
| mi-forward | 33 | 3 | 0.100 | 239,596 |
| mi-frame | 102 | 13 | 0.163 | 261,088 |
| mi-joined | 81 | 11 | 0.165 | 264,016 |
| mi-keys | 76 | 8 | 0.103 | 248,500 |
| mi-observations | 75 | 6 | 0.529 | 482,500 |
| mi-origin | 94 | 8 | 0.105 | 247,252 |
| mi-public | 76 | 7 | 0.092 | 241,404 |
| mi-replies | 29 | 3 | 1.010 | 469,784 |
| mi-secrecy | 49 | 4 | 0.242 | 283,756 |
| mi-service | 52 | 6 | 0.075 | 233,520 |
| mi-window | 66 | 5 | 0.086 | 237,252 |
| mi-witness | 29 | 1 | 0.482 | 490,532 |
| spike/channel | 12 | 2 | 0.041 | 215,724 |

The per-job receipt is `proofs/acl2/receipts/75db33b-9950-model.log`, mirrored under `~/receipts/`. Logs and fresh artifacts remain in `~/receipts/mi-dev/final.iM7R3wqD/` on the 9950. The evidence refresh covers the 22 source changes and 41 transitive dependents. The other 198 project books were checked in the clean stage and retain their prior repository artifacts. The receipt records the fresh hashes for every stage output. The draft manifest below covers the refreshed set. Rebuild at the final checkout for release evidence. No shared ledger was edited.

## Draft CERTIFICATION.md entry

2026-12-13 · 9950 · `75db33b` · ACL2 8.7 · 261 project books plus one joint load passed from a clean project stage. Wall 119.305 s, maximum book 15.210 s, peak 646,920 KiB. Receipt `proofs/acl2/receipts/75db33b-9950-model.log`. Provisional until final-path rebuild and contract review.

## Draft REUSE.md entry

Reuse the bounded replay proof, separate session/CEK constructors, FIDO2 and R observation bridges, and exactness proofs in `spike/channel` and `model/mi-*` at `75db33b`. Keep source, request identity and injection premises separate for G4b. Require W5.10 provider and observation links before end-to-end use. The Lean spike and the older request-only digest projections need a common transcript decision.

## Draft MANIFEST.sha256 entry

```text
# Model integration provisional certificates at /home/peter/receipts/mi-dev/final.iM7R3wqD/stage
# source_commit=75db33ba8bd6e3909062bfb0774546ab69c1df7b receipt=/home/peter/receipts/75db33b-9950-model.log
# cert_pl_wall_s=0.076 process_wall_s=0.06 peak_rss_kib=231492
6c4a4844e6208c69ddfea64aa5c8cc6cd45fb3f2295446844f1ac7b09b40f4ca  proofs/acl2/model/compromise/bound.lisp
61608e24c5ccc395a532c51a71bec27053ad02652d7fd23ba9b1181790180ca3  proofs/acl2/model/compromise/bound.cert
# cert_pl_wall_s=0.130 process_wall_s=0.12 peak_rss_kib=247304
34f3fd6ecc45ee3be129aa271d35e4b2c6aa212c063c6f2fb00db8dc21042aaf  proofs/acl2/model/compromise/composition.lisp
d5d8ffa9dedbf96b2d8bf63fbdfdc9d6ec8198e4c1a886f44ac4130e445e9940  proofs/acl2/model/compromise/composition.cert
# cert_pl_wall_s=0.127 process_wall_s=0.11 peak_rss_kib=250576
8d5fe384abfb532bab90609ef4d0060cccb6fd63b064ba6bae686cc85d5da2de  proofs/acl2/model/compromise/exposure.lisp
9a4c910cb87901571396a78eeba38d7cb99666e0b3529f1e07c42d8cfbf25702  proofs/acl2/model/compromise/exposure.cert
# cert_pl_wall_s=0.109 process_wall_s=0.10 peak_rss_kib=246436
19a8d7d3f4eb4d7765ad46b51d7ec291c4d09d8f25a679babc07bcccb99efb9f  proofs/acl2/model/compromise/forward.lisp
094f542b5e6f542d2c37f2d542a7df892105059dcdfc5b0b92a978bb4730fc81  proofs/acl2/model/compromise/forward.cert
# cert_pl_wall_s=0.264 process_wall_s=0.25 peak_rss_kib=298416
d329dc6cd4825ea9981c3eac3fa315efa04cc6da96f149e68ab252ade26a33c5  proofs/acl2/model/compromise/interface.lisp
da26bbad37c0aa9d839a7146be2b7190c04d5534e218aa9f8fa749170be40159  proofs/acl2/model/compromise/interface.cert
# cert_pl_wall_s=0.069 process_wall_s=0.06 peak_rss_kib=230052
f88321c4ba756b2b3c025b155a3e34f3147f8a9481fe61b0d79489593d586715  proofs/acl2/model/compromise/joint.lisp
e514d4e90f62ce67e709aa36d893a920f905214e8ae087de87bc9a14ee9ad6a4  proofs/acl2/model/compromise/joint.cert
# cert_pl_wall_s=0.272 process_wall_s=0.26 peak_rss_kib=280124
b1a9d60931e16ed65cf40d9b39d18d6fcd15e307ae97ae1d1da62dd36cea227f  proofs/acl2/model/compromise/schedule.lisp
137344e10ed8c8cfb4359cc01280b39d48e779a28e89e95bf945d79a39e01781  proofs/acl2/model/compromise/schedule.cert
# cert_pl_wall_s=0.148 process_wall_s=0.13 peak_rss_kib=249196
9a0d2dd6f91a06053496ada861ddec3113d9656521762be0fdeae6a40250a3ee  proofs/acl2/model/compromise/separation.lisp
3d1bad5192e9f6b7d8b4b4d5d6309fc6eb0d62ee925201307d9ad741b1e0644b  proofs/acl2/model/compromise/separation.cert
# cert_pl_wall_s=0.426 process_wall_s=0.41 peak_rss_kib=460196
2128134b5d09fa274a99a8427887f8d1fc49ecd5d859237dc0a40ce86d4a55ef  proofs/acl2/model/compromise/witness.lisp
7d36a89a5cf619ae323f5a6bf56c1c5de97c91a3c2dbe62c07f3c3e314520b02  proofs/acl2/model/compromise/witness.cert
# cert_pl_wall_s=0.372 process_wall_s=0.36 peak_rss_kib=429484
2344bbbf2bd75ea942146a228cab7eb449d628a4c12e1f0f75d05e429300da9f  proofs/acl2/model/ctx-envelope.lisp
505b006249bde2d5e72dc40131ad12acfa9a4c3c28925735df326be9add17b65  proofs/acl2/model/ctx-envelope.cert
# cert_pl_wall_s=0.406 process_wall_s=0.39 peak_rss_kib=427564
a5fd83425d8275c993502e1abdca83540a88870a3f9e1f9c87432e48ff6cef2d  proofs/acl2/model/ctx-isolation.lisp
6ea9369ca6db2800c5f827e97d9d1499022ecc56f161f1cd7957007799c3be0c  proofs/acl2/model/ctx-isolation.cert
# cert_pl_wall_s=0.063 process_wall_s=0.05 peak_rss_kib=228524
32a5fe90b96973e5911a0b598739a9b340f951a1f22b89da28604e558702ed88  proofs/acl2/model/ctx-keys.lisp
669ed9c0715c8ace36cc0e990eaad99d475844f1608aec558f25f3f66009ece3  proofs/acl2/model/ctx-keys.cert
# cert_pl_wall_s=0.444 process_wall_s=0.43 peak_rss_kib=463348
81887344311b75e70e4d487245e605e2d98a01b24e4a4469f17d8f1929c7d92f  proofs/acl2/model/ctx-receiver.lisp
98e9b7d6558643270f6f81d93f8e0f38c48268548dcb53074da2ab3a6a411676  proofs/acl2/model/ctx-receiver.cert
# cert_pl_wall_s=0.402 process_wall_s=0.39 peak_rss_kib=437220
afba8f56eec8bde3fd11d47a803ae80452d835eeef95ab630dbb27984b92f976  proofs/acl2/model/ctx-witness.lisp
1d7b63b4373daf260c9f57909e8585aabfa4b178f1c1cf46999d4a4e13ec200e  proofs/acl2/model/ctx-witness.cert
# cert_pl_wall_s=0.468 process_wall_s=0.45 peak_rss_kib=466196
073fcc3e3a5956ce4418c39695753a1bf1000393f9808361f4fedc252d11a490  proofs/acl2/model/dy-projections.lisp
04801633c8e76d1a4c232cb155de75d66b3f1bda5ceb13fa88e764e7cca8aba8  proofs/acl2/model/dy-projections.cert
# cert_pl_wall_s=0.088 process_wall_s=0.07 peak_rss_kib=231248
6cd5b366df18f4b8fb3562aaeff2bb1229ebfa034acce792e20b3a6c8f96230e  proofs/acl2/model/dy-spike.lisp
fd3734480b9f99613f5508b5c366dde5f11e6182dddf030eae0cfca2fa5b963e  proofs/acl2/model/dy-spike.cert
# cert_pl_wall_s=0.454 process_wall_s=0.44 peak_rss_kib=462812
4c5a121536e753332f4903f41d02cedfe7273e8cdd297a4fa3fb7bcfd0e006a5  proofs/acl2/model/dy-witness.lisp
a6c835f64a0be82183f805f65f0e296d82a51bf6ecd82b080d3010b0a75ccb68  proofs/acl2/model/dy-witness.cert
# cert_pl_wall_s=0.072 process_wall_s=0.06 peak_rss_kib=230064
47c9a5a43385214ec725efaf724ce4e146ebfb0f87a641107e30addaf4d4d84b  proofs/acl2/model/fido/count.lisp
c7dc8cdd1b90d8e96f1e5f8de719a551cc32f286fa57d601cb793ca6fe355cf7  proofs/acl2/model/fido/count.cert
# cert_pl_wall_s=0.075 process_wall_s=0.06 peak_rss_kib=235848
aaf0fe0e24158a4e2bc42b0d7d0e1003ac42e4b5f85f630d232f9bf11ef54de0  proofs/acl2/model/fido/events.lisp
0777aca8750f64b03860fafa5be8d86c19b04cc5b8fe8e4c8dd17c0616341c3f  proofs/acl2/model/fido/events.cert
# cert_pl_wall_s=0.071 process_wall_s=0.06 peak_rss_kib=234488
9c4b3dd304c4ca3af1b67bce1b326d583bd4654961cb14cae5906f404eae970f  proofs/acl2/model/fido/evidence.lisp
13b14da072b162e5f6f5c067ef76e32433cf2279f9ed3c0a9d6b5561701c63ab  proofs/acl2/model/fido/evidence.cert
# cert_pl_wall_s=0.078 process_wall_s=0.07 peak_rss_kib=237356
ed5a1c386c42487690537988c12e016e09e844da4864db7d71b50c7becebef9a  proofs/acl2/model/fido/server.lisp
18f446639bbfcf84068223a49ff445bea4c2570bb854f14b486b1ab4cc293f82  proofs/acl2/model/fido/server.cert
# cert_pl_wall_s=0.075 process_wall_s=0.06 peak_rss_kib=232040
67973dddfeaee65512e91928c79f907cb3982fa4c0c7ef77f18c00b2dbe858a7  proofs/acl2/model/fido/single-use.lisp
f4a515e91f8a547454ed7236576333d3eb602d2dd073c528e94fb4c191ffd9c2  proofs/acl2/model/fido/single-use.cert
# cert_pl_wall_s=0.102 process_wall_s=0.09 peak_rss_kib=249192
291a1e56f0f259e4cb3a665eb731a7f23247703c665d00308ed66ade08161628  proofs/acl2/model/fido/transition.lisp
3d14a75b6be8f1da5024c29ccffd87060b5acdcc054bbf8e08aa6cd528cb8ac3  proofs/acl2/model/fido/transition.cert
# cert_pl_wall_s=0.445 process_wall_s=0.43 peak_rss_kib=454156
2f47447037bae10999888c2cb7c06ce494feb501cde6fba2a3bb0a50423ee442  proofs/acl2/model/fido/witness.lisp
f2b8f7620368b97503bf27146edcd29cd75add7b4ab35a7c2b48ec4b8d71009c  proofs/acl2/model/fido/witness.cert
# cert_pl_wall_s=0.408 process_wall_s=0.40 peak_rss_kib=438356
76bac21e9e97113cb54d1657631982a7ff9b0b95e6376fca486bcc4bd587a90f  proofs/acl2/model/g9-history.lisp
db761e1939957dc6ebf3c932c835b5c7c4d2a43d6b1def29edd8d4da3883603e  proofs/acl2/model/g9-history.cert
# cert_pl_wall_s=0.470 process_wall_s=0.46 peak_rss_kib=472988
2765b1aae3e312aa914e462561a577dae5d392d266737cd7435b6bb94009f217  proofs/acl2/model/g9-witness.lisp
4c17056cab6bfeaf7161596ece1c9a249a44034d0bfc1de35b2ab6b990e561c0  proofs/acl2/model/g9-witness.cert
# cert_pl_wall_s=0.090 process_wall_s=0.08 peak_rss_kib=237196
57293a703141d05505a4da46bc4fd29981ac44095be72ae3bb073dcfc42003bd  proofs/acl2/model/mi-contracts.lisp
b518a464575f2d32f0cd77ae832615fbc72e4e273e6ced8c75f2377d8acf3daa  proofs/acl2/model/mi-contracts.cert
# cert_pl_wall_s=0.100 process_wall_s=0.09 peak_rss_kib=239596
bdcfbaadbc0ea3e2178233f76114dc93f398294f3fe6dd886432838ee61ace0e  proofs/acl2/model/mi-forward.lisp
980913df540e9749bb1aede808f04df5ee814a1157666f294e3b270201bb6b8c  proofs/acl2/model/mi-forward.cert
# cert_pl_wall_s=0.163 process_wall_s=0.15 peak_rss_kib=261088
c143e5f4c40706b8eaa8838cc8a492618b6c7671ca8cf1c887b32a89e451bc5e  proofs/acl2/model/mi-frame.lisp
c3b5270ad5517a438a107f0c9ad0e52076618623f756560d4cfd9490b9d8f3de  proofs/acl2/model/mi-frame.cert
# cert_pl_wall_s=0.165 process_wall_s=0.15 peak_rss_kib=264016
12801367a416efff2ca1d53d15bdbc19ad6d2b7e48b2c25c99c5a7e5965deeac  proofs/acl2/model/mi-joined.lisp
bcdb1c91d775b2ba98bda3a9550283e701ced5246b7cfe21060c16988448d375  proofs/acl2/model/mi-joined.cert
# cert_pl_wall_s=0.103 process_wall_s=0.09 peak_rss_kib=248500
1b65a7bbdf9d9cb663d611237f84f0637141853ac8cc273e1d33d59fe51597cd  proofs/acl2/model/mi-keys.lisp
056d712c7b7cca103bec18199222e68727e8acd3c1ed5b9611f2bbc714da3960  proofs/acl2/model/mi-keys.cert
# cert_pl_wall_s=0.529 process_wall_s=0.51 peak_rss_kib=482500
b9c4716a31ec747377f4d5bd1938384842e7a5d68f9ab453100553443e9e76cd  proofs/acl2/model/mi-observations.lisp
c869474cd5e9d3dc61f7ce061ee6aa0d0e951c100ab6718e4be3fe7b642e734c  proofs/acl2/model/mi-observations.cert
# cert_pl_wall_s=0.105 process_wall_s=0.09 peak_rss_kib=247252
3ba3a531c6572e2cba81d67082e42efd017d612360628824e62cf1c7c92c33d4  proofs/acl2/model/mi-origin.lisp
eae6c07761e6de755dbfe19ca150e4ee8e70f95967387c81661e54d8210c9f77  proofs/acl2/model/mi-origin.cert
# cert_pl_wall_s=0.092 process_wall_s=0.08 peak_rss_kib=241404
10d0089e883e4bcd3b1e5287da02a641187c753fd0e30d8976614bda7600c1b3  proofs/acl2/model/mi-public.lisp
7fecf83d9760b66d638ed09d1605bbe448f3e9796b77f527a9642ad6e4196887  proofs/acl2/model/mi-public.cert
# cert_pl_wall_s=1.010 process_wall_s=0.99 peak_rss_kib=469784
3921e15bd0872a00902e79fcf0c2fb730582474c46480be79f4dbc2f07377593  proofs/acl2/model/mi-replies.lisp
8153f4e40d3888b8d206a7ce57318a62cb57cd5722dd12299db106da4b0a0c54  proofs/acl2/model/mi-replies.cert
# cert_pl_wall_s=0.242 process_wall_s=0.23 peak_rss_kib=283756
fb2ff4520fa640c51c361441ea9225a4b0f95978de145f102861f2803d20851e  proofs/acl2/model/mi-secrecy.lisp
0ed3cbd80cf8172ae5ed2a94ae6e94e0e208123462032044743d09f481dd2eba  proofs/acl2/model/mi-secrecy.cert
# cert_pl_wall_s=0.075 process_wall_s=0.06 peak_rss_kib=233520
2a5c72dde650dfecccb9f76a417c9f35a37b0872ff2a2c004296a7ccaedc98d0  proofs/acl2/model/mi-service.lisp
a3fcd5bda38374643307588066372cb81adfcb582d473c645e3c4a1c4a6b569a  proofs/acl2/model/mi-service.cert
# cert_pl_wall_s=0.086 process_wall_s=0.07 peak_rss_kib=237252
62e943040e7b18ae5c682b1bc0394628880cc42bd05081e3a95f16801a958d5a  proofs/acl2/model/mi-window.lisp
b69e1079f437dc7ded4c472830249bbbad185b40d28938d8ce8a9073d2859d34  proofs/acl2/model/mi-window.cert
# cert_pl_wall_s=0.482 process_wall_s=0.47 peak_rss_kib=490532
91f52795a988267bec53b05fc7cc2f5f3191bf66626b1f9d36b64d43ff7c2069  proofs/acl2/model/mi-witness.lisp
6ee706ce782b269b5fa523a7258451cd38f53dd13419589dd15d62842343cec8  proofs/acl2/model/mi-witness.cert
# cert_pl_wall_s=0.558 process_wall_s=0.54 peak_rss_kib=338348
526e734082039a1b432d1801235d94f2dbae951763e3b4c2c711259888c53ba8  proofs/acl2/model/opa-g5o.lisp
f71dcefcfeeab730804f6abc30b538efb9ff3688085cc94fb2c39b481eeb826a  proofs/acl2/model/opa-g5o.cert
# cert_pl_wall_s=0.115 process_wall_s=0.10 peak_rss_kib=243212
2342a6643ef0905eb770e191f822a3f1f9b84ba1dc59a18dfa2d795bb79dc5d9  proofs/acl2/model/opa-parallel.lisp
781114c7146bb1af907c7204c594129fb6a396710189f40a64bde87a65be388f  proofs/acl2/model/opa-parallel.cert
# cert_pl_wall_s=0.139 process_wall_s=0.13 peak_rss_kib=258596
54d19e324068abd202c5fce62a0043561a2edf4473eb9316a860975702c95e96  proofs/acl2/model/opa-policy.lisp
cca6dc93d5c50f5687f08a2d2bd261dfabd600ea2f729fec0da442167ed35bbb  proofs/acl2/model/opa-policy.cert
# cert_pl_wall_s=0.076 process_wall_s=0.06 peak_rss_kib=236404
a398681e8bbee37ee201945a9df979b199cfc48098eacfcc0d4bca853a21a87a  proofs/acl2/model/opa-witness.lisp
0751f867bdf822bb0870a4976075d00d3e82594a995bfbb3496d53bd59969739  proofs/acl2/model/opa-witness.cert
# cert_pl_wall_s=0.470 process_wall_s=0.45 peak_rss_kib=319912
427a8832ceb1597f699402da1a1a009d4553a7cf9d8ab3168ae43b67a65976be  proofs/acl2/model/response/envelope.lisp
7ab73409d58c8b17726b1d227c590d1f032203a039e915de5e61277ea5913a6a  proofs/acl2/model/response/envelope.cert
# cert_pl_wall_s=0.075 process_wall_s=0.06 peak_rss_kib=228868
3019c93888c4a63c2d975d682c936b75a4a5b7cdf2a27dacee391462aa57ce18  proofs/acl2/model/response/injective.lisp
43232170a1ea41dbacae1571ada6e7fba60d9d3db3cee16a11c3f8cd92f559dd  proofs/acl2/model/response/injective.cert
# cert_pl_wall_s=0.427 process_wall_s=0.41 peak_rss_kib=450560
5eedec955f3f6ccb85ab5a40f1d40f89105e0fdec5a60a7e9df349fa7e43aead  proofs/acl2/model/response/joint.lisp
b078e9b31ee3f3bf593e03a4cc5b28e70fa970bdb0f36911d5ecaae6bf9942e2  proofs/acl2/model/response/joint.cert
# cert_pl_wall_s=0.365 process_wall_s=0.35 peak_rss_kib=285344
859a166f50eaac7fea6221c088d9b488065e5d28831dd152dc715b89505328ff  proofs/acl2/model/response/local.lisp
441e7e8f3995d6c368b478930458287dd234dd423767ae52e9f6af2f97c1898e  proofs/acl2/model/response/local.cert
# cert_pl_wall_s=0.156 process_wall_s=0.14 peak_rss_kib=248288
c0f181c0f98609013393f0275e6fa83a5f153d8efd54a66646e273ebaf1a84b3  proofs/acl2/model/response/origin.lisp
6b06e915d32bd05f7618b9eb29fc35072db8847d51f13d86c99c1635526eaa3e  proofs/acl2/model/response/origin.cert
# cert_pl_wall_s=0.074 process_wall_s=0.06 peak_rss_kib=230388
dc5cb0fe7de4f68c78677b2b13ccb8b2795c475c9dff24e8cc814459a41de407  proofs/acl2/model/response/source.lisp
44288ad17e2a56e60a3827f71d5b14c849858cd393bf306317a77d7ead842f89  proofs/acl2/model/response/source.cert
# cert_pl_wall_s=0.079 process_wall_s=0.07 peak_rss_kib=240428
82b128d4da755dcc8bcce89430b4c2265d924e2fb5e2885ac6fcfd8e5ca48c9e  proofs/acl2/model/response/trace.lisp
c3380b5386b459898ebfdd8eea1c8bd0223cbff2adddf3aba26715db188eb947  proofs/acl2/model/response/trace.cert
# cert_pl_wall_s=0.079 process_wall_s=0.06 peak_rss_kib=235648
e82b6646f48b4329ffc886f29324362e40d8b6b0d145e5909cecf2bed58b30a0  proofs/acl2/model/response/witness.lisp
019057a0d1ddfe1f62f28d4a8c2d722902a3d6310e7caf13b89656cfe936f52c  proofs/acl2/model/response/witness.cert
# cert_pl_wall_s=0.105 process_wall_s=0.09 peak_rss_kib=236548
4e03ef4b6367c0421793af8d6d35ec04e947c09ea8239340a690b436648855e1  proofs/acl2/spike/agreement.lisp
044f54a0eca567447f9363ec172f9eacbbdd717646a8441a174836d64667f00e  proofs/acl2/spike/agreement.cert
# cert_pl_wall_s=0.041 process_wall_s=0.03 peak_rss_kib=215724
8e222c89b7cb5fddbd6c19add02bc85808ef7b4a8f3af5bd87c105e04a8b963f  proofs/acl2/spike/channel.lisp
bd491d8bb15519efd6365a9cb47f7bb2c9e9c3277c5fd3dea9a519b570aada3f  proofs/acl2/spike/channel.cert
# cert_pl_wall_s=0.423 process_wall_s=0.41 peak_rss_kib=441708
332b4ee5b1d6f5adea3564ecac20cdbd56684580b7b402a221d0366edcb3191c  proofs/acl2/spike/end-to-end.lisp
68e5841ac92b62f7849f7290fa44e5e7029efee42b83099a2ef924b97c6186d8  proofs/acl2/spike/end-to-end.cert
# cert_pl_wall_s=0.396 process_wall_s=0.38 peak_rss_kib=303612
2b46de73d61dc7ebacd8c828acf12ea46b91ffb29d5b66da25c930497f382687  proofs/acl2/spike/goals.lisp
cbd845632c1ecedfceb607c4792bded88c850f61e29fc04bfbadf60bd83c8eff  proofs/acl2/spike/goals.cert
# cert_pl_wall_s=0.336 process_wall_s=0.32 peak_rss_kib=316872
5a11b8e60a89c905ad5ba9f3095aa9af53c186080ec3710769bfcce194d0cd4f  proofs/acl2/spike/observations.lisp
c5099e6ad5973a7939b66515d103342ce5e59103e4e99c55a7cf1a6d5b23f06f  proofs/acl2/spike/observations.cert
# cert_pl_wall_s=0.325 process_wall_s=0.31 peak_rss_kib=285068
5ca1ca61a03758cbcdab5cf2a58d7e3c05e7d713c85db7dd264680127a7f971a  proofs/acl2/spike/origin.lisp
fbf425c9876688759a0d190602c3e733ca12a2c9afdbc84006f2224f6109a5c7  proofs/acl2/spike/origin.cert
# cert_pl_wall_s=0.098 process_wall_s=0.09 peak_rss_kib=242820
16c3ad47c266723e562e964e0eec3280139d000aa13f30935b251861e4f52731  proofs/acl2/spike/policy.lisp
4092c6d62b03887ae86bdd27f71113d29acf5ce50c597d9cbc91dd143a47bf01  proofs/acl2/spike/policy.cert
# cert_pl_wall_s=0.069 process_wall_s=0.06 peak_rss_kib=232652
b76c920192aa69cefc15d2b6b911569b8cc5c4ad103f1bb368ca18d14856e992  proofs/acl2/spike/receiver.lisp
1ff67176473464641cc15cbf94bc758a5f1f3f2f54412fc63817b6a950e6615f  proofs/acl2/spike/receiver.cert
# cert_pl_wall_s=0.115 process_wall_s=0.10 peak_rss_kib=245112
cec0c8e7084152b6ddfe77a6d30ce3c40244c878a580f6085434602783d4ec56  proofs/acl2/spike/server.lisp
a588cbade4c73c4c4d0b63e6ec5c4bebe52ce461a8af34e44b4c0ad2e73924d3  proofs/acl2/spike/server.cert
# cert_pl_wall_s=0.089 process_wall_s=0.08 peak_rss_kib=245500
8c9390213cc7dd26efe38af83381f145c21a31d08c40e77cbc3187504f252906  proofs/acl2/spike/trace.lisp
eb6a81981ad00b42916fbd2747042e652bd01e7bd9b19dcbee18d46ff8adcefd  proofs/acl2/spike/trace.cert
# cert_pl_wall_s=0.451 process_wall_s=0.44 peak_rss_kib=451372
9e82e4d1070c59da9eb52f183d2b70652c2b98c253fd04471041733b5fd0771a  proofs/acl2/spike/wire.lisp
36bc261a86622c00ec8617985b2bebb725d5ee9bca310297a7388bb2e88d24f7  proofs/acl2/spike/wire.cert
# cert_pl_wall_s=0.419 process_wall_s=0.40 peak_rss_kib=442504
cf2b828906878ebd11c20def6103df3cedf4ef590c7e47c43f3ef048b97b71af  proofs/acl2/spike/witness.lisp
417e90f226d4061797021912b1d5b5e13de48518d6079395e335368c923f9d08  proofs/acl2/spike/witness.cert
```
