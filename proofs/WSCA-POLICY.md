# Recommended WSCA policy for R2PS

This document gives a candidate implementation of the policy interface in [GOALS §Policy interface](GOALS.md#policy-interface). It is outside the W1.9 approval hashes. Other policies may satisfy the same interface. The protocol checks in GOALS still apply to every request.

The dated decisions below refer to [PLAN §15](PLAN.md#15-decision-log). They record the recommended deployment choices. Items labelled **Proposal** remain optional and do not block any proof. Conformance checks are planned under WORKPLAN W1.8, W4.4 and W7.3 (PLAN §5.6).

## Attempt accounting

**Peter, 2026-12-11, guess limit and PLAN §7.4. Peter, 2026-12-12, W1.2h attempt concurrency and points 2–5.**

For each OPAQUE slot and generation use a short-term limit `N` and an overall limit `K` between successful authentications. Use positive limits, with `N = 3` suggested. The deployment selects `K`. Fix an upper bound `H` on all reopenings for the G5 experiment. The OPAQUE limits do not govern local FIDO2 user verification.

An honest client with the wrong PIN can stop after KE2. The server sees an incomplete run and cannot infer its cause. A failed KE3 indicates failed authentication from an authenticated device, which by itself does not establish a wrong PIN. (PLAN §7.4 and [RFC 9807 §6.4](https://www.rfc-editor.org/rfc/rfc9807.html#section-6.4).)

1. Begin with both counts at zero. Start a fresh accounting epoch on installation and on each authorized temporary unlock. Never reuse an epoch identifier within a generation.
2. Apply signature, freshness and replay checks before charging. Reserve each attempt atomically and idempotently against both limits before releasing KE2. Bind it to the slot, generation, epoch, pending run and expiry. Count each applicable registration evaluation as well unless refused or proved independent (gap 13). Reserve no attempt past either limit.
3. Allow the last permitted reservation to finalize in the current generation and epoch before expiry. Close each reservation once. A valid KE3 resets both counts once, even when session admission is subsequently refused. Failure, cancellation or expiry after release leaves the original charge in both counts. Never charge the same failure a second time.
4. When a run ends unsuccessfully, permanently block at `K` in preference to any mitigation at `N`. At `N` alone, stop further releases until authorized reopening. This instance requires administrator authorization for every temporary unlock. It does not use the automatic expiry option in PI-O1. Neither a time window nor reservation expiry resets a count or unlocks the credential.
5. Verify the credential administrator’s authorization for the target slot and current generation under A3. On authorized temporary unlock, cancel outstanding old-epoch reservations and preserve all charges against `K`. If this exhausts `K`, apply the permanent block. Otherwise reset only the short-term count, start a new epoch and return the slot to active. No temporary unlock can lift a permanent block. No unlock changes the generation.

**Administrator role.** Peter, 2026-12-12, W1.2a party 8 and W1.2a–c. The HSM operator may designate any entity as credential administrator for temporary unlocks. A3 governs authentication and audit. This role alone confers no authority to replace a credential, clear a permanent block or revoke a client.

**Active attempts.** Peter, 2026-12-12, W1.2h attempt concurrency and point 2. Serialize attempts against the same OPAQUE tallies. Apply the single-attempt rule to FIDO2 as well. A pending FIDO2 authentication challenge occupies the attempt until completion, failure, cancellation or expiry. Established sessions do not count as attempts.

**Proposal.** Apply this limit separately per slot. This allows one OPAQUE run and one FIDO2 challenge on the same client. Serialize their admission decisions under PI-6. Choose finite lifetimes for reservations and challenges under A5 and PI-F1. The protocol still has to identify the relevant run and enforce challenge single use (gaps 6 and 12).

### Proposed clarifications for the provisional instance

**W1.11 P1–P4 · Draft for Peter’s review.** Read these choices alongside steps 1–5. They do not amend any approved clause. See `codex/policy-check` at `b26f0d5`, report `proofs/report/certification/2026-12-13-policy-check-codex.md`. Its accounting and challenge projections are narrower than the full policy contract.

1. **P1.** Check the resulting charges against the new `B(h)` on every transition, including reopening itself. For example, two existing charges cannot survive a change from `B(0) = 2` to `B(1) = 1`. The recommended bound is nondecreasing. An alternative is to require every policy to have that property.
2. **P2.** At `K`, freeze new reservations and deny unlocks, even if `N` is also reached. A current, unexpired final reservation retains its right to finish. Valid success resets both tallies once. Unsuccessful closure, including cancellation or expiry, blocks that generation permanently. A failed KE3 adds no second charge. An immediate block at reservation would remove the last chance to finish.
3. **P3.** At `N` below `K`, freeze further admissions. Recommend allowing administrator unlock during the freeze. If unlock commits first, cancel the pending reservation, preserve the cumulative charge, reset the short-term count, advance the epoch and count one reopening. A later old completion is stale. If success commits first, the old freeze has ended and its unlock has no effect. If unsuccessful closure commits first, an unlock still requires a current, eligible lock. Alternative: wait for closure before permitting unlock. These are instance choices under PI-6.
4. **P4.** Closing a failed run releases the concurrency slot without increasing the evaluation budget. Keep `h` unchanged. Count each applied unlock exactly once. Automatic unlock counts in policies that support it. Merely retrying an already applied decision is not another unlock.

## Sessions and services

**Peter, 2026-12-12, W1.2h service scope and wallet presentations.** An ordinary session may cover an agreed set of exchanges for one service. Batch document signing, multiple credential issuance and key provisioning can each form one service. Require a separate 2FA session for each wallet presentation, with a device signature specific to the relying party. Bind the session to one presentation and close it on the final disposition of that presentation.

**Peter, 2026-12-12, W1.2h mutual permission, ordinary session conflicts, credential update, credential lifecycle, service concurrency and points 3–7.**

- Use trusted context and task policy for the same client and context across mechanisms. Default to exclusive sessions. Every pair of coexisting sessions must mutually permit concurrency. A client cannot grant this permission.
- Reject an ordinary request for a new session if an exclusive session conflicts. Replacement of concurrent ordinary sessions by an exclusive ordinary session requires an explicit termination policy. An ordinary session cannot displace an update.
- Reject a second update in the same slot. A credential update becomes exclusive in its own slot upon successful session establishment. Terminate ordinary sessions of that slot in the same decision. Use a short, deployment-defined, non-extendable deadline. End the update on final disposition, cancellation, invalidation or expiry. Abandonment or failure after establishment does not restore terminated sessions.
- A temporary lock leaves established sessions in force. Permanent block terminates all sessions of that slot, including updates. A PIN change leaves FIDO2 sessions intact and FIDO2 replacement leaves OPAQUE sessions intact. Client revocation ends sessions across all its mechanisms in that context.
- Check compatibility and apply all resulting terminations and admission atomically. Failed authentication, authorization or admission leaves existing sessions intact except for independent expiry, revocation or the effects of permanent block.

**Proposals for deployments.** The following choices remain open and do not affect approval of the interface.

| Situation | Suggested handling |
| --- | --- |
| New session conflicts with a session in another slot | Reject the new session and leave all existing sessions intact. Limit ordinary replacement to compatible admission after removing eligible ordinary sessions from the requesting slot only. |
| PIN change with an active FIDO2 service | Admit only when both services permit coexistence. On conflict reject the update. The client can request it again when the conflicting service ends. |
| Simultaneous updates of different slots | Default to one update per client and context. If permitted, configure update pairs separately from ordinary services. |
| Client revocation | Name the revocation authority in deployment configuration. Verify authorization for the target registration and context. Apply PI-O2 only to that registration and its associated state across all mechanisms in that context. Never reuse the revoked registration. Any later enrolment requires a new authorized registration. |

## Unconfirmed credential updates

**Peter, 2026-12-12, W1.2h point 8 and clarification.** Loss of the final response leaves a committed change intact. The client treats the outcome as indeterminate until it receives authenticated confirmation of that update.

In the remote wallet deployment, the resource operator can notify the app by push or another channel. Where service policy permits, the app can obtain confirmation through a fresh 1FA exchange. Client access to WSCA or WSCD services always requires at least 1FA. Notification and recovery are outside the proof scope. An external notification does not satisfy G4 for the original request.

**Proposal.** Where supported, obtain authenticated confirmation of the affected update before trying the credential again. The erasure deadlines in GOALS §Erasure continue to apply.

## Consequences of the recommended instance

These preserve TM-1 to TM-3 from the W1.2 baseline and the 2026-12-11 attempt policy, with the 2026-12-12 W1.2h clarifications.

**TM-1. Recovery paths.** Temporary unlock opens a new epoch in the same generation. Recovery after permanent block requires a new 1FA registration with out-of-band authorization under A3 and a fresh generation under G7. The earlier recommendation also routes lost factors through authorized re-registration. Eligibility for that case remains open in W1.4.

**TM-2. Guess bound.** Under this instance, `h` counts applied administrative unlocks in an interval. At most `N` evaluations occur in each of at most `h + 1` portions separated by unlocks. The cumulative count cannot exceed `K`. Hence `B(h) = min(K, N × (h + 1))`. With `h ≤ H` the interval bound is `B(H)`. This requires stopping releases at each threshold and counting every relevant interface. A mitigation that allows unlimited releases after reaching `N` would not establish this bound.

- For a stolen device, apply the per-generation scope of G5 up to the first unauthorized success or replacement. The bound also covers the interval before the first success and a final incomplete interval.
- With co-resident malware, successive legitimate successes may open further intervals. The single-interval bound cannot be used as a lifetime bound. This deployment observation is outside the proof. Incomplete and failed attempts can be reported to the user. The server cannot infer their cause.
- Keep key extraction, unrestricted signing, UV-gated operation and DE-PWD device operations separate. An authentic signature alone does not establish user intent.

**TM-3. Lockout and availability.** A party without the CSK or signing access cannot originate a fresh chargeable request when signature checks and replay deduplication precede charging. Delivery failures, interruptions and unavailable clients can still consume quota. G1–G9 give no availability guarantee.

### TM-1 to TM-3 · Draft reconciliation for Peter’s review

- **TM-1.** An administrative unlock preserves the generation and accounting interval. The epoch is local to this instance. A permanent block and client revocation have distinct consequences. The former permits the G7 recovery path with fresh authority. The latter requires a separate registration. A lost factor without a block remains undecided.
- **TM-2.** Count by slot, generation and interval. A successful authentication ends the interval even if no session is admitted. P1–P4 describe proposed boundary cases. For general PI-4 apply the maximum of `B(i)` over `0 ≤ i ≤ H` unless monotonicity is established. The recommended instance permits `B(H)`. Neither bound controls an arbitrary number of intervals. A8 governs local verification separately.
- **TM-3.** A valid charge can outlast an incomplete exchange. Expiry or a freed concurrency slot cannot refund a released evaluation. A timing or delivery failure can affect availability while G1–G9 safety claims still hold. Neither successful delivery nor recovery after restart is guaranteed.

## Confidentiality claims

**Peter, 2026-12-13, PLAN §15.** A deployment that permits additional disclosures must identify them explicitly in a separate, weaker G3 claim. The base G3 claim remains unchanged.

For example, if a policy requires extra authentication above a transaction threshold, identify which observers can infer that the threshold was exceeded. If base G3 excludes that disclosure, a deployment permitting it must name the threshold outcome in its separate claim. This example does not set a threshold or authorize any disclosure for the recommended instance.

## Candidate witness for the layered contract

This instance enables both mechanisms and illustrates all three optional features. Omit a module or optional clause only when its mechanism or feature is absent. The local UV bound is an external assumption (A8). The instance assumes no PI-X clause.

| Layer | Clause | How the instance meets the obligation |
| --- | --- | --- |
| Core | PI-1 | Apply additional restrictions only within the required protection mode and established bindings. Preserve all protocol checks and confirm continuing validity on deferred acceptance. |
| Core | PI-5 | Apply policy conditions to G7 transitions. Preserve the generation on lock, unlock or block. Never clear a slot for fresh enrolment or restore invalidated state. |
| Core | PI-6 | Apply the decision and its governed changes atomically against current state and applicable deadlines. On rejection preserve independent effects, including replay records and attempt charges, and omit acceptance-only effects. |
| Core | PI-7 | End the session irreversibly. Prevent acceptance of further requests, including pending and deferred requests, and apply the server-side erasure rules. |
| OPAQUE | PI-2 | Atomically charge the installed credential’s slot and generation before releasing a result under its OPRF key, across all operations and lock states. Withhold the result if the charge cannot be made. |
| OPAQUE | PI-3 | Keep all charges for released results in their interval. Start the next interval once on valid OPAQUE authentication for that slot and generation, independently of session admission. Preserve the interval and prior charges on reopening. |
| OPAQUE | PI-4 | Count each evaluation in the interval in which it is charged. Count all reopenings in that interval and enforce the TM-2 bound throughout, including during concurrent operations. |
| FIDO2 | PI-F1 | Issue a fresh, cryptographically random challenge with finite expiry. Check and consume it atomically at authentication acceptance, even if session admission later fails. Invalidate it and terminate the ceremony on failed assertion verification for a bound authenticated request. Preserve both outcomes until expiry, then reject by time. Gap 6 remains open. |
| Optional | PI-O1 | Verify authorization for the slot and current generation and audit the unlock under A3. Count each applied OPAQUE unlock in `h` atomically with the unlock. Preserve the generation, prior charges, accounting interval, permanent blocks and revocations. |
| Optional | PI-O2 | Atomically and irreversibly invalidate the target registration, its slots, pending attempts, challenges, reservations, sessions and updates. Apply PI-7 to each session. Reject all requests under that registration from revocation onwards, including pending requests. |
| Optional | PI-O3 | Within the same security context and authorized policy scope, terminate displaced sessions under PI-7 atomically with successful admission under PI-6. A failed admission decision leaves existing sessions unaffected. Never transfer session keys or bindings. |
| G3 only | PI-8 | Check what the specified observer can learn from decisions, errors, additional exchanges and later effects of retained state or protocol changes. Compare these observations with the disclosures permitted by the stated claim. Verification awaits the W1.4 claim definitions. |
