# R2PS security goals and threat model

Status: W1.2 in progress (2026-12-11, revised after review rounds 1 and 2). This file will hold:
- the threat model and assumptions (W1.2);
- the event vocabulary (W1.3);
- the typed goal statements (W1.4);
- traceability (W1.5) and the eIDAS and EUDI mapping (W1.6);
- witnesses and sanity checks (W1.7);
- the approval record, with goal and threat-model hashes (W1.8).

So far only the decided points below are in.

## Threat model

### Assumptions

**A1, online guessing policy.** The guess limit is WSCA policy, not a protocol requirement. These are the recommendations Peter decided on 2026-12-11 (PLAN §7.4):
- **Where a wrong PIN shows.** With standard OPAQUE an honest client with a wrong PIN aborts after KE2 (RFC 9807 §6.4), and an attacker learns the outcome from KE2 without sending KE3 (§9.2). A wrong PIN is therefore observable only as a KE2 without a successful login.
- **Reservation.** An attempt is reserved atomically and idempotently before KE2 is released. It is keyed by context, credential generation, epoch, pending run and expiry, and charged at most once per tally.
- **Tally N.** After at most N KE2 without a successful login (N = 3 suggested), the WSCA applies a mitigating action of its choice, for example a lock with administrator unlock. An administrator unlock resets only tally N, starts a new epoch, and cancels reservations outstanding from the old epoch.
- **Tally K.** A lifetime tally of KE2 without a successful login is reset only by a successful login. At K the credential is permanently blocked, and re-registration with out-of-band authorization is required.
- **Failed KE3** counts toward both tallies. It is evidence of failed client authentication from an authenticated device, not proof of a wrong PIN.
- **Completion.** A reservation issued before exhaustion may finalize until it expires, in its own generation and epoch only. A successful KE3 resets each tally once. A stale KE3 after a generation change is rejected.
- **Other evaluation interfaces.** Every evaluation under the active credential's OPRF key is charged or provably independent of it. This includes `2fa_registration evaluate` (gap 13).

**A2, replay contract.**
- One logical server; atomic check-and-insert on (context, client_id, nonce).
- Retention covers the whole interval in which the same signed input can pass validation.
- Persistence and linearisability hold for every admitted execution; restart is out of scope.
- At-most-once external effects are claimed only under an effect-commit contract.

**A3, external trust contracts.** These are outside the proofs and are named in every claim that depends on them:
- issuance, delivery and strength of out-of-band authorization;
- authentication and audit of administrator unlock;
- bootstrapping of context keys and configuration, including the per-role suite map.

### Consequences of A1 under the recommended configuration

**TM-1, recovery paths.** A lock reached through tally N is reopened by an administrator unlock: same credential generation, new epoch. A permanent block reached through tally K, or a lost factor, is recovered only by a new `2fa_registration` with out-of-band authorization, which changes the credential generation (G7 recovery transition). Registration security is therefore as important as login security.

**TM-2, the guess bound.** Only a party that can produce CSK-signed requests can open a chargeable attempt: one holding the device keys, or access to the device's signing operation.
- **Stolen device.** The claim runs up to the first unauthorized acceptance or replacement, for one credential generation. Useful evaluations are at most min(K, N(U+1)) per interval between successful logins, with U administrator unlocks. The probability bound uses a fixed upper bound H on all events that reopen the budget, and covers every useful evaluation under the active key (A1, gap 13).
- **Co-resident malware.** Malware alongside the real user gets fresh budget after each of the user's successful logins, up to the K cap per interval. This is noted, not proved. Incomplete and failed attempts are observable to the server and can be reported to the user, but the server cannot tell their cause. How to respond is a policy choice (Peter).
- **Corruption classes kept separate:** key extraction, an unrestricted signing API, a UV-gated operation, and DE-PWD device operations. An authentic signature alone does not show an honest user's intent.

**TM-3, lockout and availability.** A party without the CSK, and without access to its signing operation, cannot originate a fresh chargeable attempt. This assumes signature validation and replay deduplication happen before charging. Delivery failures, interruptions and unavailable clients can also consume quota. Availability, including lockout used as denial of service, is outside G1–G9.
