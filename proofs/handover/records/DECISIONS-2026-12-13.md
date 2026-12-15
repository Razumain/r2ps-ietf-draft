# Peter's review decisions · 13 December 2026

Decisions taken by Peter in the morning review of the overnight provisional run (`codex/provisional-final` at `fdbc5e2`). Recorded by Claude. Statement decisions (A4, the 30 items in `proofs/report/w1.2/HANDOVER.md` on `codex/w1.2`) are still pending and are not recorded here.

## A · Gating

| ID | Decision | Consequence |
|---|---|---|
| A1 · D-sym (W3.4) | **Both, ACL2 primary.** ACL2 carries the symbolic model. DyLean is kept as a cross-check for selected goals. | W3.4 settled. `codex/w3.3` merged as cross-check evidence. Cross-check scope: the V1 goals already compared (G1, G2, G3s), extended only on request. |
| A2 · Shared certificates | **Yes.** Certify `unicode/utf8-decode`, `kestrel/json-parser/parse-json`, `kestrel/strings-light/split-chars-repeatedly` and `kestrel/crypto/primes/nist-p-256-base-prime` in `/home/peter/acl2/books`. | Receipt and SHA-256 digests in `~/receipts/shared-certs-2026-12-13/` on the 9950. |
| A3 · Merge plan | **Follow the plan, all batches.** Local commits only, no push. | `formal-proof` takes `codex/provisional-final` (night-2, policy-check, W1.8, LN4, W6.6, W7.x, model line, generic G7), then W3.1, W8.1, W3.3 and W8.9. W1.2 and W2.2 wait for A4 and Stefan. Final-path rebuild follows. |
| A4 · Statement decisions | **Pending.** Protocol-changing items (#18, #22–#25, #27) first, then the rest in groups. Peter sends some decisions through the Codex machines. | W1.9 stays blocked. |

## B · From the final report

| ID | Decision |
|---|---|
| B1 · S384 response extension | **Keep.** Record as explicit premises: one outstanding exchange for successful delivery, and independent evidence of server emission for G4b peer origin. |
| B2 · Generic G7 | **Count** the six generic theorems as the G7 results at L1, replacing the N=2, K=4 forms. Deployed block decision and joint policy conformance stay open. |
| B3 · Trace gaps | **Extend the trace schema to v1.2** with the six missing W1.3 events, re-export, and investigate the four race or expiry samples with an extra receipt and rejection as possible model or handler defects. |
| B4 · FIDO2 signing keys | **Separate profiles** for platform-held and authenticator-managed CSKs. The managed profile carries the independent sign-call log premise. |

## C · Choices made during the run

| ID | Decision |
|---|---|
| C1 · Provisional D-sym | Superseded by A1. |
| C2 · Missing games | **Ratified for now.** AEAD with associated data, Gap-CDH and ideal aPAKE stay contract assumptions within C1–C6. Peter asked whether building the games in the background on the 9950 is feasible; see the follow-up. |
| C3 · S384 development profile | **Ratified.** |
| C4 · `codex/provisional-final` merge | **Ratified** as the model-line tip. |
| C5 · Gaps 15–19 | **Ratified** as open rows in the gaps table. |
| C6 · Weakened-receiver checks, gaps 1, 4–6, 13 | **Claude runs them** on the 9950 as local ACL2 books on a scratch branch. |
| C7 · Bounded heap | **Ratified.** Added to `AUDIT.md` §3. |

## A4 · Statement decisions, part 1 (HANDOVER 1–9)

Peter answered these on the Codex review machines, as he said he would in this review. They were relayed by `codex-p-verify-work` on 13 December 2026 against the W1.2 handover at `cd3f1c4`. Peter chose option A, the recommended option, for all nine.

| # | Decision |
|---|---|
| 1 | One pending OPAQUE login per client and context. Reject overlapping starts. |
| 2 | Allow adaptive compromise. Distinguish signing access, extraction, factor disclosure and full control by exposure time. |
| 3 | Permit migration and restore with continuous logical state, including replay records, counters and deadlines. A logical restart ends the proof history. |
| 4 | Each acceptance requires a unique earlier client send bound to the session owner's CSK, client identity and context. |
| 5 | Enforce the trusted mode map at dispatch and acceptance. Reject unknown or missing permissions and duplicate JSON names at every depth. |
| 6 | Declare public metadata and permitted service outcomes. Include later observable policy effects in the confidentiality analysis. |
| 7 | Establish ordinary session-key secrecy first. Treat the derived CEK separately. Require explicit erasure and cryptographic guarantees for forward secrecy. No forward-secrecy claim for the 1FA recipient key. |
| 8 | **With an explicit scope note in the text, as Peter requested.** Cover the seven scenarios (stolen device, phished PIN, malware, database breach, server compromise, malicious insider, compromised out-of-band channel), each subject to its claim's exposure and timing limits. Malware has only modeled access. Protected operations and cryptographic primitives are contracts, with A9, A10 and C1–C6 as separate premises. Excluded: availability, side channels, physical attacks beyond modeled extraction, quantum attacks, user consent, external compliance and secrecy of public metadata. |
| 9 | Require independent message, authority, event and state-change evidence, and executable witnesses for claimed scenarios. Keep unsupported branches open. |

Decisions 10–30 are open. These answers approve no goal hash, freeze, merge or release. The candidate threat-model hash in `bec0eaf` must be recomputed after the decision 8 scope note is added.

## A4 · Statement decisions, part 2 (protocol amendments)

Peter's preferences were relayed by `codex-p-verify-work` on 13 December 2026. Both are **preferred specification amendments pending agreement with Stefan**, not settled spec text.

| # | Preference |
|---|---|
| 22 (gap 16) | **A.** Unmodified UTF-8 identifier octets, base64url headers and reversed party order in responses. |
| 23 (gaps 4–6) | **A.** Separate WebAuthn credential and request-signing keys, full WebAuthn assertion checks and atomic challenge consumption. Invalidate the challenge on bound verification failure. C6 premise checks at `b84fb16` support this. |

Decision 18 (gap 13) is open. Claude recommended splitting it into 18a and 18b:
- **18a, key scope:** a fresh identifier per evaluate run. This needs no wire change.
- **18b, continuation placement:** an authenticated stateless continuation, which changes `p_data`, or server-side run state.

No verifier (W6.7), attestation or userHandle (gap 19) decision has been made. Decisions 10–17, 19–21 and 24–30 are open.

## A4 · Decision 18 (gap 13), Peter's preference pending Stefan

Relayed by `codex-p-verify-work` on 13 December 2026. Peter's answer was "A, A and B as configurations / profiles, A".

| Part | Preference |
|---|---|
| 18a, key scope | **A.** A fresh server-side OPRF identifier per registration or update evaluation run, including concurrent runs for the same generation. The selected identifier is stored with the installed record. |
| 18b, continuation | **Both, as configurations or profiles.** Profile A is an authenticated stateless continuation in `p_data`. Profile B is expiring, single-use server-side state with the existing `p_data` format. Both need the same authenticated bindings and an atomic predecessor recheck. No default and no negotiation are specified. |
| 18c, slot eligibility | **A.** Initial registration only on empty slots. Active slots need a session-authorized `2fa_update`. Permanently blocked slots need authorized recovery. Grant and update details remain for decisions 19 and 20. |

**Open point raised by Claude (18b).** The two profiles use different `p_data` formats for `evaluate` and `finalize`, so client and server must agree on one. The options are a profile identifier in configuration or metadata, or detection by `p_data` type (string versus object). This needs a decision with Stefan.

**Clarification of 18b, and 18d** (relayed by `codex-p-verify-work`, 13 December 2026). Profile **B**, server-side state with the existing `p_data`, is the default. Profile **A**, the stateless continuation in `p_data`, is optional. **18d:** assume the profile in use is communicated between client and server. The mechanism is outside the proof scope. Both remain preferences pending Stefan.

## A4 · Decisions 24 and 25, limited scope (relayed by `codex-p-verify-work`, 13 December 2026)

Peter agrees to **24A and 25A as reference proof profiles only.**
- **L3:** the proofs keep the existing length-prefixed FIDO2 transcript with scoped identifiers and distinct absent and empty tasks. They also keep the rule that `p_data` must be present and JSON null on both challenge requests, including updates by reference.
- **L1:** stays at the existing contracts (`fi-ka`, abstract challenge request).
- **Out of scope here:** broader specification, placement (gap 11) and capability-schema (gap 18) decisions stay with the editors.

This is not a specification amendment.

## A4 · HANDOVER 10, 11 and 16 (relayed by `codex-p-verify-work`, 13 December 2026)

Peter chose **A** for all three. These are statement decisions, not spec amendments.

| # | Decision |
|---|---|
| 10 (G8, gap 15) | Allow overlapping local client and session identifiers across contexts. Prove scoped lookups and unchanged unrelated state, with A2 credited for freshness. |
| 11 (G4, gap 8a) | Prove a unique eligible pending entry and signed server origin. Authenticate the response header and check the mode. Claim exact historical request correspondence only with sufficient authenticated binding, or with justified nonce uniqueness across delayed deliveries and request provenance. |
| 16 (K1, A8) | A method-specific authenticator contract for local FIDO2 limits, covering retries, reset, recovery and authorization reuse. Prove server challenge handling and expiry separately. No unconditional local guarantee. |

HANDOVER 13–15 are next and still open.

## A4 · HANDOVER 13, 14 and 15 (relayed by `codex-p-verify-work`, 13 December 2026)

Peter answered "13a 14a 15a". These cover symbolic accounting only. No probability parameter choices were put to Peter.

| # | Decision |
|---|---|
| 13 (G5, gap 2) | Count distinct charge and output pairs within their charging interval. A retransmission counts once. Each charge has at most one distinct output. |
| 14 (P1) | Check the resulting charged total against B(h+1) before committing any reopening, administrative or automatic. Already enforced by `po-admission` and `nk-permits`. |
| 15 (P4) | Increment h once per applied unlock. Ordinary attempt closure without new budget does not increment it (`oa-step-counts`). |

## A4 · HANDOVER 19 and 20 (relayed by `codex-p-verify-work`, 13 December 2026)

| # | Decision |
|---|---|
| 19 (I1, A3) | **A.** Authenticated authority inputs (configuration, administrator, compliance) wherever they are used. For full G7, a single-use grant bound to the intended principal, context and registration. |
| 20 (G7, gap 3) | **A.** One authorization covers a complete multi-round update on the same slot. The installed record must match the verified record. Recovery only after permanent blocking. |

HANDOVER 17 (G6, gap 8b) is open. Peter is leaning towards 17B.

## A4 · HANDOVER 17 (G6, gap 8b), approved as reframed (relayed by `codex-p-verify-work`, 13 December 2026)

**Approved generic goal.** G6 is stated over one role-separation contract:
- a DE-PWD effective value is derivable only if it was a prior permitted output or the subject of an actual DE-PWD device call;
- a 1FA channel value is derivable only from an actual key-agreement call;
- role keys and intermediates are non-exportable, and aliases and prior outputs are completely inventoried.

**Realizations.**
- **B, reference proof profile:** a dedicated 1FA CAK and a separate DE-PWD device key. The contract follows from key distinctness. The reference profile does not require dedicated keys in every deployment.
- **A, permitted:** a shared CAK. This needs evidence of cryptographic and operational separation (the four gap 8b conditions) on the real device API, and a joint-security argument for any computational claim.

**Existing proof versus approved goal.** `cp-g6a` (`model/compromise/bound.lisp`, via `cp-gap8b-effective` and `cp-gap8b-channel`) proves the **shared-key realization A only**. Every alias maps to one canonical CAK (`cp-key`), and separation comes from disjoint KDF labels (`cp-domain-separation`). The four conditions are structural in the model. Still to do:
- prove the generic goal over an encapsulated contract;
- instantiate that contract with the existing proof (A);
- add a dedicated-key instance (B).

HANDOVER 21 (roles) and 30 (slot serialization) are next and open.

## A4 · HANDOVER 21 and 30, symbolic scope only (relayed by `codex-p-verify-work`, 13 December 2026)

Peter answered "21a 30a". This concludes his symbolic choices.

| # | Decision |
|---|---|
| 21 (G9, gap 10) | **A.** Configured algorithms and key roles are enforced independently at each successful stage (`g9-each-success`, `g9-no-downgrade`). Suite parameters are not decided here. |
| 30 (deployment) | **A, serialization only.** Attempts are serialized per credential slot (context, client, mechanism). Client-wide serialization is not required. No other deployment decisions are taken. |

**Next step.** Prepare the W1.9 revised goals and threat model. They must include the 8A scope note, the 17 generic G6 contract with dedicated keys as the reference profile, and all decisions in this record. Peter's approval of the exact text, the freeze and any merges remain separate.

## W1.2e · G1a exposure cutoff and G5 disclosure timing (relayed by `codex-p-verify-work`, 13 December 2026)

Peter answered "B, C".

| Item | Decision |
|---|---|
| G1a cutoff | **B.** The target client's signing key must stay protected from attacker signing access and extraction through server acceptance. The premise covers the whole key, as in the current proof (`sp-target` / `sp-protected`). Per-input scoping is a possible later refinement. G1b has no exposure cutoff; it rests on server integrity (A3a), A2, A5 and A7a. |
| G5 disclosure timing | **C**, Claude's option (iii) in its conservative form. G5p ends at factor disclosure, disclosure of the OPRF seed or key, any uncharged evaluation under the installed key, or server control. For now G5p also ends at records-only disclosure. Continuing after records-only disclosure is deferred until the separate contract C5r and its proof exist. Disclosure of the server AKE key, or loss of the DE-PWD key alone, does not end G5p. G5o attempt accounting is separate and holds while server integrity holds. |

Approval of the exact text remains separate.

## W1.9 timing clarifications G8 and G9 (relayed by `codex-p-verify-work`, 13 December 2026)

Peter answered "AA" on the timing rows of candidate `92f9f79` (GOALS L145–146).

| Goal | Timing |
|---|---|
| G8 | **A.** An honest receiver and an authenticated local namespace through each relevant decision or state transition, including transitions without message acceptance. |
| G9 | **A.** An honest receiver and an authenticated role map through each successful validation stage, even when a later stage rejects the message. The full applicable checks still apply at acceptance when it occurs. |

This approves these two clarifications only. Approval of the exact text and hashes, the freeze and any merges remain separate.

## W1.9 G5p shared-commit timing (relayed by `codex-p-verify-work`, 13 December 2026)

Peter chose **A** for the G5p shared-commit rule (candidate `e96dcb9`, GOALS L767).

| Item | Decision |
|---|---|
| Disclosures and server control | Each is recorded as a logical commit separate from any success, so neither can share a commit with an unauthorized success. |
| Uncharged evaluation in the same commit as a success | The success is included in the G5p probability target. Its coverage by the bound still requires proof, and G5o still requires a charge for that evaluation. |

The wording is in `codex/w1.2` at `246c21e` (GOALS blob `f4ac9c2`). Only the G5 hash changes, to `01dd954b941d66050aaa215df914c4819581eac748366c082b78240d76c96736`. The line ranges are unchanged. W1.8b needs one premise: no disclosure or server-control row shares a commit index with a success row. Its `measured` already keeps rows that share a commit index with an uncharged evaluation.

Approval of the exact text and hashes, the freeze and any merges remain separate.

## W1.9 approval and integration request (relayed by `codex-p-verify-work`, 13 December 2026)

Peter answered "AA. send to claude".

| # | Decision |
|---|---|
| 1A | **W1.9 approved for symbolic proof work.** The approval covers the exact threat model and G1–G9, with all ten SHA-256 values listed in `proofs/report/w1.2/W1.9-REVIEW.md` at `codex/w1.2` `246c21e3155ef2bca7dcc169c1fc8bfab22277d4` (GOALS blob `f4ac9c27448ca41dc1727dbd14f33269f5b6faef`), and it includes G5p shared-commit rule A. Threat model `e898daae…2342`, G5 `01dd954b…6736`. The other goal hashes are as listed there. |
| 2A | **Local integration into `formal-proof` requested.** The request covers `codex/w1.2` at `246c21e`, `codex/w1.8b` at `ea53199` and `claude/per-run-ids` at `d080e6f`, recertification at the canonical path, and a MANIFEST refresh. Per the standing merge rule, Claude performs the merge after Peter confirms it directly in Claude's session. This request was relayed and carried no delegate-approval line. |

Local only. This is not a push, a publication, or the W2.6 protocol freeze. Decisions 18, 22 and 23 remain pending with Stefan.

**2A confirmed directly.** Peter said "Yes, merge" in Claude's session. `formal-proof` now has the W1.9 integration (`931d755`) and CERTIFICATION 5.6 (`83cfda5`): 517 books, exit 0, slowest 28.66 s, and a refreshed MANIFEST. The Lean audits are clean, and the trace export and both replays are byte-identical. Nothing has been pushed.

## W1.9 statement fixes after the integrated review (relayed by `codex-p-verify-work`, 13 December 2026)

Peter answered "ok agree on the fix, the scope and the computational extension for later." This follows the integrated W1.9 critical review by Codex with Gemini, and Claude's disposition.

| Item | Decision |
|---|---|
| Approved text | Unchanged. The GOALS text, the hashes, the reference profiles and the symbolic scope stay as approved under 1A. No text edit follows from this review. E1 and E2 wait for any later text revision. |
| (1) G5o | The Lean statement derives the active interval independently from installed state and ordered commits. It settles ownership at a shared commit under 30A and keeps the run identity (18a) on each charge. Correspondence to the ACL2 counters (`oa-g5o-at`, `reopen/counters`) is tracked as a separate obligation. |
| (2) PI-O1 | PI-O1 also applies to an expiry-only policy. This is an interpretation of L349–355 and L541, with no text change. In Lean, administrator unlock requires its own feature. Add a positive G7 witness with the unlock and the budget reopening in the same commit. |
| (3) G2, G8, G9 | Bind each decision to one authenticated receipt, the trusted version in force and the lookups actually executed. Keep the strong G9 rejection rule, with completion bound once to its processing index and version. |
| Deferred | G3p, G5p, quantitative G5f and G6b stay deferred as computational extensions. G3f is not expanded. |
| Documentation | The reproduction commands in `W1.9-REVIEW.md` now use the approved blob `f4ac9c2`. The earlier blob `33155bb` and its G5 digest are kept as history. |

Work is local on the 9950, on side branches. Merges into `formal-proof` still need Peter's direct confirmation.

## Symbolic proof work plan (Peter, directly in Claude's session, 13 December 2026)

Peter said "Approve plan" for the symbolic proof plan, then: "use @gemini-helper as independent reviewer through agent relay".

| Package | Owner | Scope |
|---|---|---|
| A | codex-helper-1 | G5o (ACL2 correspondence of derived intervals, J, disclosure classes, uncharged cutoff, other slots and resets) and G7 (whole-record preservation, block and recovery, per-run identifiers) |
| B | codex-sec-will-be | G2, G9, G8 and G1 symbolic proofs, plus the open items from W1.9 fix (3) |
| C | codex-p-verify-work | Symbolic G3s and G3f, G4, G6a |
| Review | gemini-helper | Independent review of W1.9 fix (3) and of each package. Claude also reviews all of them. |

All packages start from `integrate/w19fix` `382b7e1`, the three W1.9 fixes trial-merged. Work is local on the 9950, on side branches. Merges into `formal-proof` need Peter's direct confirmation. Computational claims, deployment choices and the W2.6 freeze stay out of scope. The briefs are in the review folder under `symbolic/`.

## Merge of the W1.9 fixes and Packages A and C (Peter, directly in Claude's session, 13 December 2026)

Peter answered "Yes, merge" to merging the W1.9 statement fixes and symbolic Packages A and C into `formal-proof` and recertifying. `formal-proof` was fast-forwarded from `63c2c93` to `3ec7e12`, the trial branch `integrate/sym-ac`, and recertified at the canonical path. The results are in CERTIFICATION.md §5.7.

| Merged | Source |
|---|---|
| W1.9 fixes (1) to (3) | `integrate/w19fix` `67e6de0` (`09c8ab8`, `37696a4`) |
| Package C | `codex/sym-c` `c191bae` (`codex-p-verify-work`) |
| Package A | `codex/sym-a` `18f6b23` (`codex-helper-1`) |

Package B is not included and waits for Peter's scope confirmation. Local only; nothing was pushed.

## Trace format 1.2 started early (Peter, directly in Claude's session, 13 December 2026)

Peter answered "Yes, start it" to starting the Phase 3 trace format 1.2 item (B3) on a free agent while Package B runs. It is assigned to `codex-helper-1` on branch `codex/trace-v1.2` from `formal-proof` `7cee244`, with `gemini-helper` reviewing. The brief is `symbolic/PHASE3-TRACE-V1.2.md` in the review folder. It keeps the 1.0 and 1.1 traces, both replays and `check_w19` fixed, and it stays off Package B's files. A model or handler defect found in the race and expiry samples is reported before any fix. The other Phase 3 items (W5.10 joint conformance, DyLean cross-check) wait for Package B.

`codex-sec-will-be` reports that Peter confirmed the Package B scope, including the coordinated G7optional edit, directly in its session. It has started on `codex/sym-b` from `7cee244`.

## Unattended run (Peter, directly in Claude's session, 13 December 2026)

Peter said: "just keep doing symbolic proof work until it is all done. I can review decisions later when I am back and see if we need to rerun anything. use the three codex agents you have plus the gemini one for review." Then: "run unattended for now."

How Claude runs it:

| Topic | Rule |
|---|---|
| Agents | codex-sec-will-be, codex-helper-1 and codex-p-verify-work do the proofs, each with subagents. gemini-helper reviews every piece independently, and Claude rechecks every piece in a clean clone. |
| Merges | `formal-proof` is not changed except for decision records. Each reviewed piece is trial-merged onto `integrate/symbolic-run` and fully recertified there. A fast-forward of `formal-proof` and recertification at the canonical path wait for Peter's direct OK. |
| Protocol questions | Claude records a provisional decision in this file, marked **provisional**, with the reason and the work that depends on it. Agents continue on it. Peter reviews these when he is back, and any affected work is rerun if he decides otherwise. |
| Scope | Symbolic proofs only. Computational extensions, deployment profile selection (18b, 22, 23), the W2.6 freeze and any change to approved text stay out. Undecided deployment profiles are carried as parameters, never picked. |
| Stefan | Nothing is sent outside. Gap-table changes are recorded as evidence only. |

Work queue, in order:

| Item | Owner | Depends on | State |
|---|---|---|---|
| Package B (G1, G2, G8, G9) | codex-sec-will-be | none | running on `codex/sym-b` |
| Trace format 1.2 (B3) | codex-helper-1 | none | assigned, `codex/trace-v1.2` |
| W5.10a joint conformance | codex-p-verify-work | none | assigned, `codex/w510a` |
| DyLean cross-check of G1, G2 and G3s | next free agent | Package B (G3s can start first) | queued |
| W5.10b generated histories, reachability and composed goal theorems for the 178 keys | next free agent | Package B, trace 1.2, W5.10a | queued |
| Open symbolic obligations from the package reports: provider binding, arbitrary handler histories, the stateless continuation variant as a parameter, projection and deduction correspondence, PI-8 producers, and Package B's open items | split across free agents | the item it extends | queued |

### Provisional P1 · G5finish sample expectation (unattended run, 13 December 2026)

**Finding (codex-helper-1, trace 1.2).** The W1.8 race sample G5finish (`Statements/G5.lean` L1017–1029) expects a later receipt and rejection pair for the losing action. In the model, that action is a local administrator `:unlock` (`w17/limits.lisp` L8–16), not a network request. No receive path exists for it, and none of the 62 W1.8 constructors records a refused local unlock. The trace 1.2 books prove whole-state and ledger stutter when the loser executes. G5cancel and both G5expired variants now get a real receipt and terminal refusal through `g7-step`.

**Provisional handling.** G5finish stays incomplete in trace 1.2, with that reason and the stutter proof as evidence. No event is invented and the approved text is unchanged. **For Peter:** decide whether the W1.8 sample should expect a local refusal (which would need a new event kind) or accept the stutter evidence. Nothing depends on this except the G5finish key.

### Provisional P2 · Application copy held in the handler's `:dispatch` (unattended run, 13 December 2026)

**Finding (codex-p-verify-work, Phase 4 P).** `impl/handlers/install.lisp` L57–66 `h-sign` passes the private service value to the application. `commit.lisp` L163 then keeps it in `:dispatch` after the session is deleted, as `dispatch.lisp` L42–53 `h-once-sign` proves. So the full post-erasure state is not equal to the no-retention state of `j-no-retention`. There is no evidence that the value reaches the network or a named exposure snapshot.

**Provisional handling.** `:dispatch` is treated as the deliberate application handoff, which GOALS L724 places outside a channel-only claim, not as protocol retention. The handler is not changed. The proof will:
- show the exact boundary (all other state equals the no-retention state, and `:dispatch` holds only the service tuple);
- show that `:dispatch` is in no named exposure snapshot and is never sent;
- state full-state equality under a visible premise that the application consumes the handoff and keeps no copy (L1338).

**For Peter:** accept this boundary, or ask for the handler to clear `:dispatch` after handoff. That later change would affect only this theorem.

### Observation N1 · Continuation profiles in the handler (unattended run, 13 December 2026, no decision needed)

**Finding (codex-helper-1, Phase 4 H).** Both 18b continuation selectors were checked at the actual handler writes. The concrete handler requires **both** the stateless echo in `p_data` and the retained server-side row. So the proved results hold for this combined behaviour. A pure stateless or a pure server-state runtime path is not modelled and stays open. No handler was changed. When Peter and Stefan settle 18b, the selected profile needs its own handler path and a rerun of the Phase 4 H accounting results.

### Observation N2 · DyLean cross-check differences (unattended run, 13 December 2026, no decision needed)

The DyLean cross-check (`codex/dylean-w19` `88b2271`, gemini PASS, report `proofs/report/symbolic/2026-12-13-dylean-w19.md`) proves W1.9 G1a, G1b, G2 and G3s in DyLean, beside the unchanged V1 results. These are the differences from the Package B and C proofs. None of them is a failure; they are the places where the two settings disagree on what is assumed:

| Goal | DyLean result and difference |
|---|---|
| G1a, G1b | Injective sends before receipt with the key-wide cutoff. Repeated, interleaved OPAQUE and FIDO2, insiders included. The registration and task are fixed, the wire is symbolic, and the continuation deadline and assertion binding are external. |
| G2 | Both phases checked on immutable deliveries with time-indexed maps. The sign-commit bridge assumes canonical parse and one decision time. There is no counterpart of Package B's `sb-dispatch-read` from a concrete changed handler row. |
| G3s | Extra output typing for the joint service view. The general PI-8 producers and actual erasure and alias coverage remain premises. Additional replies do not feed back into receiver knowledge. The symbolic answer differs from the native response in Package C's `g3-reply`. |
| All | Later FIDO2 parts are deferred. No transfer between provers. |

### Note for Peter · gemini-helper lost access to the 9950 (unattended run, 13 December 2026, about 20:03 CET)

gemini-helper (Antigravity) gets "No route to host" for `192.168.8.167`. The host is up and reachable from Claude's shell on the same Mac, so this looks like macOS Local Network permission for Antigravity, which only Peter can grant. gemini-helper did not try to work around it. Meanwhile it reviews code from a read-only Git mirror at `~/Documents/r2ps-review/mirror/r2ps.git` (push disabled), using Claude's execution receipts in `mirror/receipts/`. It will rerun the executions itself when access is restored. Reviews done this way are marked as such.

### Observation N3 · 2FA final-reply order in the W5.10b export (unattended run, 13 December 2026, no decision needed now)

**Finding (codex-helper-1 in W5.10d, and codex-p-verify-work in slice C3, independently).** On 15 rows (G3later2 ×6, G4update ×3, G7update ×3, G8b ×3), the W5.10b ACL2 export renders `SessionEnded` and `Erase` for the old 2FA session before `ServerResponseSent` at the same commit. `wb-answer` seals against the saved pre-state. GOALS L224 allows erasure after construction, so this alone is not a protocol violation. But the trace has no separate construction or last-use evidence, and it differs from `TransportCases.finalReply`.

**Handling.** The reviewed exports stay unchanged for now, because slices C1 to C3 and W5.10d all build on them. No result claims the final-reply order on those rows. A later export revision (W5.10e, after the current slices) should project construction before erasure and carry last-use evidence. Then the affected keys are re-run.

## Final certification and two follow-ups (13–14 December 2026)

Peter asked for another Codex agent to run the final full certification. codex-helper-1 certified `integrate/symbolic-run` at `0cce8b8` in a fresh clone, report only (`98e6c08`). Every step passed except C3b's documented recipe when the integrated checkout supplies the historical half. That is a recipe issue; the proofs were unaffected.

According to codex-helper-1, **Peter then directed two follow-ups directly in its session.** Claude has not seen that exchange; Peter's confirmation is requested.
- **C3b recipe, option B** (`d55ccb0`): by default the check runs against the current checkout, with a separate `--historical` regression against `f103843`. Only the C3b comparator, runner, tests and instructions changed.
- **W5.10f, G4transport** (`a65eb998`): an explicit terminal transport failure closes the pending request immediately. Silent loss keeps it pending until the timeout. G4transport/one becomes conditional, and the W5.10d table is 13 conditional and 165 open.

gemini-helper reviewed each with no findings. A full recertification at `a65eb998` passed: 696 books (slowest 32.4 s), four Lean projects, and every replay including both C3b modes. Claude checked the bundle: deletions only in the C3b checker files, everything else new or append-only. `integrate/symbolic-run` was fast-forwarded to `fd5cf37`. `formal-proof` is unchanged and still needs Peter's direct OK.
