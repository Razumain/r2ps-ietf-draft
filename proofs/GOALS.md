# R2PS security goals and threat model

Status: W1.2 in progress (2026-12-11, revised after review rounds 1 and 2). This file will hold:
- the threat model and assumptions (W1.2);
- the event vocabulary (W1.3);
- the typed goal statements (W1.4);
- traceability (W1.5) and the eIDAS and EUDI mapping (W1.6);
- witnesses and sanity checks (W1.7);
- the approval record, with goal and threat-model hashes (W1.8).

Review status is recorded per sub-task. A1–A3 and TM-1–TM-3 below retain their existing decisions.

## Threat model

### Parties

**W1.2a approved by Peter on 2026-12-12.** A security context identifies a service scope and its key bindings. A client is identified by `client_id` within that context. Two contexts may use the same local identifier. The following inventory assigns operations and key material to logical roles. A deployment may place several roles on one device or service. (Draft `fc13cd4`, *Definitions*, L135–142; *Bootstrapping the protocol*, L178–184; *1FA mode*, L218–231. PLAN §2, G8.)

**Key custody and use.** For each private or secret key, the model distinguishes the component that holds the key, the party that authorizes its use, and the callers that can invoke specific operations under the applicable conditions. The ability to invoke an operation does not imply access to the raw key material. Key extraction is a separate event in which a party obtains that material outside the boundary protecting the key. (PLAN §5.2.)

| Party | Key material and authority |
| --- | --- |
| User | Supplies the knowledge factor for OPAQUE or satisfies local user verification (UV) at the FIDO authenticator. The user's possession factor is exercised through the registered client context keys. (*Definitions*, L135–142; *FIDO2 Authenticator protocol*, L514–529.) |
| Client application | Constructs requests, invokes the CSK for signing and verifies responses using the server signing public key. For a 1FA request it uses a fresh sender key pair and the server's static agreement public key. For a 1FA response it invokes its CAK. It holds client-side protocol state and the established 2FA channel key. (*1FA mode*, L218–231; *2FA mode*, L233–245; *Inner JWS object*, L248–256.) |
| Device key store | The device key store provides signing with the client signing key (CSK) and key agreement with the client agreement key (CAK), as applicable to the device profile. For each key, the profile records whether the private key can be exported, its resistance to extraction and which operations callers may invoke. The model distinguishes keys that are both non-exportable and resistant to extraction by an attacker with high attack potential from all other keys, including those for which either property is unestablished. Permission to invoke a key operation is distinct from possession of the private key. The CAK may also be used for device-enhanced password derivation (DE-PWD), depending on the configured profile. (*Applicability under the eIDAS Regulation*, L121–125, *1FA mode*, L218–224, *Inner JWS object*, L248–255, *Device-enhanced passwords*, L679–694 and L700–708. PLAN §§5.2–5.5, 7.2.) |
| FIDO authenticator | Performs local user verification (UV) and holds the WebAuthn credential private key used to sign authentication assertions. During registration, the resulting credential identifier and public key are registered with the WSCA via the client application (the Wallet Instance, WI, in a wallet deployment). The platform or the authenticator may manage the registered CSK. A platform-managed CSK signs the request JWS directly. Where the authenticator manages the CSK, it uses the WebAuthn `sign` extension. The WebAuthn assertion signer and the request JWS signer remain distinct logical roles. (*FIDO2 Authenticator protocol*, L516–529, and *2fa_registration*, L646–651. PLAN §15. [YubicoLabs signing extension draft v4, §10.2.1, `previewSign`](https://yubicolabs.github.io/webauthn-sign-extension/4/).) |
| R2PS server | The R2PS server provides protected services within an established security context. In a remote wallet deployment, the Wallet Secure Cryptographic Application (WSCA) fulfills this role and controls access to keys protected by the Wallet Secure Cryptographic Device (WSCD). Within each context, the server verifies incoming request signatures using the public component of the client's registered CSK and signs outgoing responses using its server signing key (SSK). In 1FA mode, the server derives the content-encryption key (CEK) for incoming requests using its static key-agreement private key and the client's ephemeral public key. For 1FA responses, it derives the CEK using a fresh ephemeral private key and the client's registered public CAK. The server manages 2FA session state, including session keys, expiry, and any agreed task restrictions. It is responsible for enforcing the applicable protection mode, the attempt policy under A1, and replay protection under A2. For FIDO2, the server maintains the binding between the WebAuthn credential identifier, its public key, and the client within the security context. It also controls the key used for authenticated encryption of the challenge state carried in challenge tokens. For OPAQUE, the server maintains credential identifiers and registration records and controls the OPRF seed and the server's authenticated key exchange (AKE) private key. (*Applicability under the eIDAS Regulation*, L123–125, *Bootstrapping the protocol*, L178–182, *Protection modes and sessions*, L186–195, *1FA mode* and *2FA mode*, L218–245, *Inner JWS object*, L248–256, *create_session*, L402–412, *OPAQUE protocol*, L469–510, *FIDO2 create_session*, L565–569, *FIDO2 2fa_registration*, L646–651. PLAN §§5.3–5.4, 7.4. [RFC 9807 §§5–6](https://www.rfc-editor.org/rfc/rfc9807.html#section-5).) |
| HSM backend | The Hardware Security Module (HSM) backend provides protected key storage and cryptographic operations on behalf of the R2PS server. In a remote wallet deployment, it fulfills the role of the Wallet Secure Cryptographic Device (WSCD), with access to protected key operations controlled by the WSCA. The HSM may protect both R2PS protocol keys and application-specific service keys, depending on the deployment. These keys serve distinct logical purposes. Application-specific operations and their authorization requirements are defined by the corresponding service profile. (*Applicability under the eIDAS Regulation*, L123–125; *Definition of service types*, L723–727.) |
| Out-of-band authority | The out-of-band authority issues authorization data for second-factor registration. The data is delivered outside R2PS and presented to the R2PS server during registration. The authority may be operated by the same organization as the R2PS server. Its issuance procedures, delivery mechanisms and authorization strength are governed by the external trust contract defined in A3. (*Bootstrapping the protocol*, L182–184; *2fa_registration*, L428–434.) |
| Credential administrator | Where WSCA policy permits temporary credential unlocks, the HSM operator may designate any entity to act as credential administrator. The credential administrator may authorize the WSCA to lift a temporary credential lock. Under A1, the unlock resets tally N while preserving the lifetime tally K and the current credential generation. This authority does not extend to lifting a permanent block imposed when tally K is exhausted. A3 governs authentication and audit of the unlock. (GOALS A1 and A3, PLAN §7.4.) |
| Configuration provider | The configuration provider is the logical role responsible for supplying the client and the R2PS server with trusted configuration for each security context. This configuration binds the context identifier to the peer identities, their public keys and the cryptographic suite assigned to each key role. Each endpoint is responsible for enforcing the configuration when processing messages. The mechanisms by which the configuration is provisioned and its authenticity established are outside the protocol scope and covered by A3. (*Bootstrapping the protocol*, L178–182; PLAN §§2, 7.2–7.3.) |

**Transient keys.** In 1FA mode, the sender generates an ephemeral key-agreement key pair for each message. Both endpoints independently derive the content-encryption key (CEK) using ECDH-ES. The sender destroys the ephemeral private key and the CEK immediately after constructing the JWE. Peter additionally requires the recipient to destroy its copy of the CEK immediately after the decryption attempt, whether it succeeds or fails. (Draft *1FA mode*, L218–231. PLAN §15.)

In 2FA mode, both endpoints maintain shared session key material for the lifetime of the authenticated session and destroy it after use. The current draft uses the session key directly as the CEK. (Draft *2FA mode*, L233–245.)

For FIDO2, the described session establishment uses separate ephemeral ECDH key pairs generated by the client and server. For OPAQUE, the proposed profiles with longer session keys use a labelled HKDF derivation to obtain a 32-byte A256GCM CEK. The OPAQUE export key is excluded from channel encryption. (Draft *FIDO2 Authenticator protocol* and *create_session*, L536, L571–598. PLAN §7.3.)

**Per-role suites.** The authenticated security context configuration specifies the cryptographic suite applicable to each key role, including the server signing and key-agreement keys, CSK, CAK, WebAuthn credential signing key and ephemeral key-agreement keys.

Different key roles within the same security context may use different cryptographic suites. Suite selection is established through trusted configuration and is not negotiated during protocol execution. Each endpoint enforces the configured suite for each applicable key role.

The P-384 suite is primary, the P-521 suite is optional, and the P-256 suite is reserved for legacy and device compatibility. (Draft *Inner JWS object*, L254–255; *FIDO2 Authenticator protocol*, L520; *Device enhanced passwords using P-256*, L687–689. PLAN §§2, 7.2–7.3, 15. Gap 10 covers specification and enforcement of the suite map.)

### Honest behaviour

**W1.2b approved by Peter on 2026-12-12.**

**User (A4, factor entry).** For OPAQUE, the user enters their PIN or password only into the genuine client application for the intended security context. For FIDO2, the user follows the authenticator's local user verification procedure, which may use a PIN or a biometric. (Draft *Defined authentication protocols*, L466–467, and *FIDO2 Authenticator protocol*, L516–522.)

Peter approved A4 on 2026-12-12 and owns this operational assumption. It separates guessing an undisclosed factor (G5, G6) from learning it through disclosure. The model treats disclosure, including phishing, as a separate factor-leak event. (WORKPLAN W1.2b, W1.2d and W1.2l.)

**Client application.** The client follows the configured protocol variant. It holds the user's knowledge factor only in volatile memory and erases it as soon as the current operation no longer needs it. It never saves or uses a persistent copy, even in encrypted form. It erases other transient secrets as specified in §Erasure.

For each request, the client uses the protection mode required by the service and observes any session and task restrictions. It generates a fresh random nonce with at least 128 bits of entropy and a fresh random 96-bit IV.

Before accepting a service response, including an authenticated error, the client validates the JWE and verifies the server's signature. It checks that the server, security context, protection mode, nonce and, where applicable, session match a pending request. On acceptance, it removes that request from the pending list.

The draft requires the server to echo the nonce. The full pending-request checks are proposed for G4 and depend on resolving gap 8a. (Draft *Protection modes and sessions*, L188–195, *1FA mode* and *2FA mode*, L218–245, *Inner JWS object*, L248–263, *Success Response*, L292–296, and *Security Considerations*, L741–749. PLAN §2, G4.)

**Device key store.** The device key store protects the keys it holds and the cryptographic operations it performs. It enforces any authentication requirements configured for each key. (PLAN §§5.2, 15.)

**FIDO authenticator.** The authenticator enforces its local user verification and retry policies. It sets the user presence (UP) and user verification (UV) flags only when the respective requirements are met.

At registration, the authenticator creates a WebAuthn credential for the relying party. It signs assertions with the credential's private key. Where the authenticator manages the CSK, it signs the supplied JWS signing input using the WebAuthn `sign` extension. (Draft *FIDO2 Authenticator protocol*, L516–529, and *2fa_registration*, L606–608, L641–651. PLAN §2, G5, and §5.3. W1.1 reuse report, FIDO G1/G5/G7.)

**R2PS server.** The server enforces the cryptographic suites configured for the security context. It validates the JWE, verifies the request signature with the client's registered public CSK and checks `jwe_hash` against the encoded JWE protected header. It checks freshness and enforces replay protection under A2 before charging an attempt or executing a service.

The server rejects unknown service types and enforces each service's required protection mode and authorization rules. A 2FA request requires an established, unexpired session bound to the same client and context. The server enforces any agreed task restrictions.

For OPAQUE, the server applies A1 and reserves an attempt before releasing KE2. For FIDO2, it verifies the assertion with the registered WebAuthn credential public key, checks the challenge, type, origin, RP ID hash, UP and UV, and enforces single use of the challenge token.

The server echoes the request nonce in each protected response, signs with the SSK and encrypts with a fresh random 96-bit IV. It erases transient secrets as specified in §Erasure.

These are proposed requirements for the reviewed variant. Session binding depends on gap 1, FIDO2 verification on gaps 4–6, suite enforcement on gap 10 and OPAQUE run and attempt accounting on gaps 12–13. (Draft *Protection modes and sessions*, L188–195, *Outer JWE object*, L200–245, *Inner JWS object* and *Request data*, L248–278, *Success Response*, L292–296, *create_session*, L386–412 and L478–489, *FIDO2 Authenticator protocol*, L516–529, L565–569 and L641–651, and *Security Considerations*, L747–749. PLAN §§2, 5.3–5.4, 7.4.)

**HSM backend.** The HSM prevents extraction of the private and secret keys it protects. It enforces the configured restrictions on access and key use and securely performs authorized cryptographic operations within the module. (PLAN §15, W1.2a and W1.2b HSM decisions. Draft *Applicability under the eIDAS Regulation*, L123–125, and *Definition of service types*, L723–727.)

**Out-of-band authority.** The out-of-band authority issues authorization data for the registration of a second factor and arranges its delivery through a mechanism external to R2PS. Issuance, delivery and authorization strength are governed by A3. (Draft *Bootstrapping the protocol*, L184, and *2fa_registration*, L414–434.)

**Credential administrator.** The credential administrator may authorize the WSCA to lift a temporary credential lock under A1 only when WSCA policy permits it. A3 governs authentication of the credential administrator and audit of the unlock. (PLAN §§7.4 and 15.)

**Configuration provider.** For each security context, the configuration provider supplies the client and server with consistent, authenticated configuration under A3. It binds each peer's registered public keys to the correct identity and key roles and specifies the agreed cryptographic suite for each role. (Draft *Bootstrapping the protocol*, L178–182. PLAN §§2, 7.2 and 15.)

### Attacker

**W1.2c approved by Peter on 2026-12-12.**

**Network and knowledge.** No security goal relies on TLS or other transport protection. The symbolic model gives the attacker full Dolev–Yao control over R2PS traffic in both directions across concurrent exchanges.

The attacker can combine public information, its own inputs and state, observable messages, metadata and errors, and the outputs available to it in each role. Its knowledge includes everything derivable from those sources under the symbolic rules. Observing ciphertext alone does not grant knowledge of its plaintext.

**Insiders and other security contexts.** The attacker may control registered clients in the same security context as an honest client. It may also control clients and servers in other security contexts. Parties under its control need not follow §Honest behaviour. Different contexts may use identical local identifiers, including `client_id`.

**Administrative capabilities.** The model distinguishes three capabilities. A single entity may hold any combination of them.

- **Credential administration** allows the credential administrator to authorize the WSCA to lift a temporary credential lock under A1 and A3.
- **Server administration** gives control over server execution, configuration and state to the extent permitted by the privileges held.
- **HSM administration** allows the administrative operations permitted by the HSM's security policy.

In the remote wallet deployment described by Peter, the WSCA administrator and the HSM administrator can request substantially the same HSM operations. The HSM's policy and the inputs available to each administrator determine which requests it can fulfill. The WSCA administrator may be able to use additional keys when the WSCA holds wrapped keys unavailable to the HSM administrator.

Authority to invoke a cryptographic operation does not imply access to raw key material.

**Shared servers.** If the attacker controls server execution across several contexts, the model treats the server as attacker-controlled in each of those contexts. G8 evaluates context separation at honest receivers. §Corruption covers the compromise of initially honest parties.

(Draft *Definitions*, L135–142, *Bootstrapping the protocol*, L178–182, and *1FA mode*, L218–229. WORKPLAN W1.2 scope decisions 1–2. PLAN §2, G8, and §§4.1, 5.1–5.2, 15.)

### Clock

**W1.2f approved by Peter on 2026-12-12.**

**A5, trusted server time.** The logical R2PS server uses nondecreasing time that stays within a deployment-defined bound of a trusted reference clock. The WSCA operator accounts for clock differences between instances so that freshness and expiry decisions are consistent across the logical server. The server treats the client clock as untrusted.

A5 is an operational assumption owned by the WSCA operator. G1, G5 and G7 depend on consistent time for replay protection and expiry.

**Deployment parameters.** The deployment sets two finite, non-negative limits in whole seconds. `W` is the maximum age of a request timestamp. `S` is the maximum permitted future offset. Setting `S = 0` excludes future timestamps.

**Timestamp freshness.** At the replay decision, let `t` be server time in whole Unix seconds. A request passes the timestamp check exactly when `t − W ≤ iat ≤ t + S`. Both bounds are inclusive. This checks the signed timestamp, which is the client's claim about creation time. The client matches responses to pending requests under G4.

**Replay protection under A2.** After validating the JWE, request signature and `jwe_hash`, the server checks timestamp freshness and atomically checks and records `(context, client_id, nonce)` in one logical decision. It rejects stale, excessively future-dated or duplicate requests before reserving or charging an attempt or executing a service.

The replay entry remains effective while any instance could still accept the original signed timestamp. With fixed limits, removal is permitted only when `t > iat + W`. The last eligible second can be `W + S` seconds after first acceptance.

**Expiry.** An item is valid only while the governing time is strictly earlier than its expiry. Earlier invalidation still applies. The future offset `S` never extends a deadline.

| Item | When expiry is checked | Governing time |
| --- | --- | --- |
| 2FA session | Request acceptance | Server time |
| FIDO2 challenge token | Token redemption | Server time |
| OPAQUE reservation | Attempt finalization | Server time |
| Time-limited out-of-band registration authorization | Redemption as part of the registration commit | Time authority specified under A3 |

FIDO2 challenge tokens remain single-use. Their consumption mechanism is open under gap 6. Reservation expiry does not reset either A1 tally. The full G7 claim for first enrolment and recovery requires expiry and single use under A3.

(Draft *Inner JWS object*, L261–263, *Second factor establishment and session creation*, L321–327, *Response parameters*, L351, *create_session*, L402–412 and L565–569, and *2fa_registration*, L414–434. PLAN §§5.4 and 7.4. GOALS A1–A3.)

**Proposed specification amendment, draft `fc13cd4`, *Inner JWS object*.** Peter approved this proposal for handover on 2026-12-12. Replace the common field definition at L262 with the following.

> - `iat` (integer) is the sender's stated message creation time in whole Unix seconds.

Insert the following after the common field list at L263.

> **Request timestamp freshness and replay protection**
>
> Each deployment MUST define a maximum request timestamp age `W` and a maximum future offset `S`, both finite, non-negative whole numbers of seconds.
>
> After validating the JWE, request signature and `jwe_hash`, the server MUST perform the following checks and update as one atomic decision across the logical server, before reserving or charging an authentication attempt or executing a service.
>
> 1. At server time `t` in whole Unix seconds, the server MUST reject the request if `iat < t − W` or `iat > t + S`.
> 2. The server MUST reject the request if a replay entry already exists for `(context, client_id, nonce)`.
> 3. Otherwise, the server MUST record that tuple before proceeding.
>
> The server MUST retain the replay entry for as long as any instance could accept the original signed timestamp. With fixed limits, the server MUST NOT remove the entry until `t > iat + W`.

### Erasure

**W1.2g approved by Peter on 2026-12-12.**

**Effective local erasure.** Each erasure event identifies the endpoint, the affected message, run or session, and the secret erased. After the event, subsequent compromise of that endpoint cannot recover the erased secret from retained copies, caches or residual temporary state. This is an operational assumption. The protocol proof cannot establish physical memory sanitization.

- **A6a, client-side erasure.** The client implementation is responsible for effective erasure of client-side secrets.
- **A6b, server-side erasure.** The WSCA operator is responsible for effective erasure across the logical server, including replicas holding the affected state.

Each claim names the endpoint erasure events it requires. A6a and A6b support G3 where confidentiality depends on prior erasure. G5 and G6 invoke the applicable assumption only where they rely on the absence of residual factor or authentication material.

**Transient secrets.** Each endpoint erases temporary secrets as soon as their last required use ends. Failure, cancellation or timeout triggers erasure of any remaining secrets specific to the abandoned operation.

| Material | Erasure event |
| --- | --- |
| 1FA ECDH shared secret and secret derivation intermediates | Both endpoints erase these immediately after deriving the CEK or abandoning derivation. |
| 1FA sender's ephemeral private key and CEK | The sender erases both immediately after constructing the JWE or abandoning construction. |
| 1FA recipient's CEK | The recipient erases it immediately after the decryption attempt, whether it succeeds or fails. |
| Knowledge factor, DE-PWD and secret intermediates | The client erases each value immediately after its last use in the current operation. |
| FIDO2 ephemeral key agreement, where used | Each endpoint erases its ephemeral private key, shared secret and secret derivation intermediates immediately after their respective last uses. |
| OPAQUE registration and authentication state | Each endpoint erases temporary secrets after their last use, including any provisional session key if establishment fails or is abandoned. The server erases remaining secret run state on completion, expiry or invalidation. |

**OPAQUE outputs and persistent state.** The client immediately discards the export key unless it has a defined application-specific purpose. In that case the application governs its lifetime. R2PS never uses the export key for channel encryption. Committed registration records and long-term server secrets follow their own lifecycle under §State. Closing a reservation and erasing the corresponding temporary secrets are separate events.

**2FA session termination.** A key used solely to derive the CEK is erased immediately after derivation. The following rules apply to the remaining session key material, including the CEK.

- **Server.** When the session ends with a protected response, the server erases the keys immediately after constructing that response or abandoning its construction. A credential update response uses the existing session keys. Otherwise, the server erases the keys upon termination, expiry or invalidation.
- **Client.** The client erases the keys immediately after processing the final protected response, abandoning the exchange, learning that the session has ended or reaching its local timeout, whichever occurs first.

Server expiry under A5 ends eligibility for new requests. It does not establish client-side erasure. An erasure event at one endpoint establishes nothing about the other.

**Forward secrecy.** G3 assesses each mechanism and direction separately. Erasure cannot undo earlier disclosure. The analysis considers separately whether the same value can be derived from retained long-term keys. In 1FA, erasing transient material alone does not establish forward secrecy against later compromise of the recipient's static agreement key.

The FIDO2 key exchange remains subject to gaps 7 and 11. Identification of pending OPAQUE logins remains subject to gap 12. The update task definition remains subject to gap 3. (Draft *Protection modes and sessions*, L195, *1FA mode* and *2FA mode*, L218–245, *2fa_update*, L443–445, *OPAQUE protocol*, L469–510, *FIDO2 Authenticator protocol*, L536 and L595–598, *Device-enhanced passwords*, L681–685 and L700–708, and *Security Considerations*, L741. PLAN §§5.2–5.4, 7.3–7.4 and 15. [RFC 9807 §9.1](https://www.rfc-editor.org/rfc/rfc9807.html#section-9.1) and [§10.4](https://www.rfc-editor.org/rfc/rfc9807.html#section-10.4).)

### State

**W1.2h revised proposal for Peter's review.**

**A7a, server state.** The WSCA operator provides one logical server with linearizable operations, including atomic changes across related records. Failover, migration and restoration must preserve committed state, including counters, generations, epochs, replay entries and consumed authorizations. Server restart and recovery after restart are outside the model. A5 governs server deadlines. G1, G5, G7 and G8 rely on A7a. The proofs must show that the protocol uses these guarantees correctly. A7a supplies the persistence and atomicity required by A2. External guarantees require their own contracts.

**A7b, client state.** For G4 the client implementation protects the integrity of pending requests and prevents restoration of consumed entries. Loss of a pending entry causes rejection of the corresponding response.

**Credential state.** Each `(context, client_id, mechanism)` identifies a slot with at most one current credential. A phone may hold both an OPAQUE credential with DE-PWD and a FIDO2 credential for the same context. Each roaming authenticator registers as a separate client. A slot is empty, active, temporarily locked or permanently blocked. Each installation creates a generation unique within the slot. The mechanism's credential identifier may change.

**Authentication attempts.** The server admits at most one active authentication attempt per slot, atomically rejecting additional attempts. Established sessions do not count as attempts. A pending FIDO2 authentication challenge occupies the slot until completion, failure, cancellation or expiry. The server matches each challenge to its purpose, slot and applicable generation, consumes it atomically on redemption, retains consumption state until expiry and rejects expired or cancelled challenges.

**OPAQUE accounting.** A1 and the G5 budget apply separately to each OPAQUE slot and generation. An accounting epoch starts at installation and at each authorized temporary unlock. Epoch identifiers are never reused within a generation. Before releasing KE2 the server atomically reserves the attempt and charges both tallies once, binding it to the slot, generation, epoch, pending run and expiry. Every evaluation under the active OPRF key counts under A1. Registration evaluations must be counted, refused or provably independent of that key (gap 13).

Only the current pending run in the same generation and epoch may finalize before expiry, including the last permitted reservation. Successful authentication with a valid KE3 closes the reservation and resets both tallies once, even if session admission fails. Failure, cancellation or expiry after KE2 closes the reservation without refund or further charge. No closed reservation can be reused. On exhaustion after an unsuccessful attempt, permanent block at K takes precedence over mitigation at N. A temporary unlock authorized under A3 resets N, preserves K and the generation, and cancels outstanding reservations from the previous epoch. It cannot lift a permanent block.

**Session scope.** The server binds each 2FA session to its slot, generation, purpose, agreed task restrictions, concurrency policy and expiry. Active sessions are unexpired and unterminated. One service may cover several exchanges. In the wallet deployment, each presentation requires its own session and a device signature specific to the relying party. The server binds the session to one presentation and closes it on completion.

**Credential lifecycle.** A temporary lock leaves established sessions in force. Permanent block terminates all sessions for that slot, including updates. A PIN change affects only the OPAQUE slot. FIDO2 replacement affects only the FIDO2 slot. Revoking the client invalidates all its slots, pending attempts and sessions in that context and prevents further use of that registration.

**Service concurrency.** For the same client and context, the server applies trusted context and task policy across all mechanisms. Every pair of coexisting sessions must mutually permit concurrency. The default is exclusive. A client cannot grant permission. An ordinary session is any session other than a `2fa_update` session.

After authentication and authorization, the server checks current state and applies admission and any terminations atomically. Rejection leaves existing sessions intact. Independent expiry, revocation and A1 effects still apply.

| Request | Admission rule |
| --- | --- |
| Ordinary session | Reject if an update is active in its slot. Otherwise admit if compatible with all active sessions. An ordinary exclusive session may replace concurrent ordinary sessions only under an explicit termination policy. It cannot displace an exclusive session or an update. |
| Credential update | Reject if an update is active in the target slot. Check compatibility with every active session in other slots. If any conflict, reject without terminating any session. Otherwise establish the update and simultaneously terminate all ordinary sessions in the target slot. |

An update is always exclusive within its slot. Its concurrency permission governs coexistence with other slots only. Its short, deployment-defined lifetime cannot be extended. Failure or abandonment after establishment does not restore terminated sessions.

**Credential changes.** First enrolment requires an empty slot. Re-registration following permanent block requires a blocked slot. Both use 1FA registration with authorization under A3. An update requires a valid `2fa_update` session for the target slot and current generation. Eligibility for lost-factor recovery remains open for W1.4.

In one logical commit the server verifies the client, slot state, expected generation where applicable and authorization. It records consumption of the applicable authorization or update session, installs the new record, makes the slot active and invalidates all attempts, challenges, reservations, sessions and updates of the superseded generation for further requests. A failed change preserves the record and generation. Prior terminations, accounting, replay and applicable consumption rules still apply.

The existing update keys may be used solely to protect and process the single final response before independent erasure under §Erasure. The update session ends on final disposition, cancellation, invalidation or expiry, whichever comes first.

**Unconfirmed credential update.** Loss of the final response leaves a committed change intact. The client treats the outcome as indeterminate until it receives authenticated confirmation of that update.

In the remote wallet deployment, the resource operator can notify the app by push or another channel. Where service policy permits, the app can obtain confirmation through a fresh 1FA exchange. Client access to WSCA or WSCD services always requires at least 1FA. Notification and recovery are outside this model. An external notification does not satisfy G4 for the original request.

**Request and response state.** The server enforces A2 under §Clock. At-most-once external effects require a contract linking request acceptance to the external operation. Under G4 the client matches each authenticated response to a pending request by peer, context, mode, nonce and applicable session. Acceptance atomically consumes the entry.

**Scope and dependencies.** PLAN §15 records Peter's policy decisions. For review, the single-attempt limit remains per slot. Rejecting an incompatible update across slots is proposed here. The draft does not yet specify these admission rules. Open dependencies include session binding (gap 1), update scope (gap 3), token consumption (gap 6), response matching (gap 8a), pending login identification (gap 12) and registration accounting (gap 13).

(Draft *Definitions*, L135–140, *Bootstrapping the protocol*, L178–182, *Protection modes and sessions*, L195, *Inner JWS object*, L261–263, *Success Response*, L292–296, *Request parameters*, L339–340, *create_session*, L386–412 and L565–569, *2fa_registration*, L414–434 and L641–651, *2fa_update*, L443–445 and L658, and *OPAQUE protocol*, L469–510. PLAN §§2, 5.4, 7.4 and 15.)

### Assumptions

**A1, online guessing policy.** The guess limit is WSCA policy, not a protocol requirement. These are the recommendations Peter decided on 2026-12-11 (PLAN §7.4):
- **Where a wrong PIN shows.** With standard OPAQUE an honest client with a wrong PIN aborts after KE2 (RFC 9807 §6.4), and an attacker learns the outcome from KE2 without sending KE3 (§9.2). A wrong PIN is therefore observable only as a KE2 without a successful login.
- **Reservation.** An attempt is reserved atomically and idempotently before KE2 is released. It is keyed by context, credential generation, epoch, pending run and expiry, and charged at most once per tally.
- **Tally N.** After at most N KE2 without a successful login (N = 3 suggested), the WSCA applies a mitigating action of its choice, for example a temporary lock that the credential administrator may authorize the WSCA to lift. Such an unlock resets only tally N, starts a new epoch, and cancels reservations outstanding from the old epoch.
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
  - The deployment specifies which bindings its authorization mechanism provides. Delivery to a registered address alone establishes neither a binding to a particular user nor the identity of the person redeeming a code.
  - For first enrolment and recovery, the full G7 claim in PLAN §§2 and 5.4 requires authorization bound to the principal, security context and registration, with expiry and single use. Each claim depends on the bindings provided under A3 and the checks enforced at redemption.
  - For time-limited registration authorization, the external contract identifies the time authority used to check expiry at redemption (§Clock).
- authentication of the credential administrator and audit of the unlock;
- bootstrapping of context keys and configuration, including the per-role suite map.

### Consequences of A1 under the recommended configuration

**TM-1, recovery paths.** When the credential administrator authorizes the WSCA to lift a lock reached through tally N, the unlock starts a new epoch within the same credential generation. A permanent block reached through tally K, or a lost factor, is recovered only by a new `2fa_registration` with out-of-band authorization, which changes the credential generation (G7 recovery transition). Registration security is therefore as important as login security.

**TM-2, the guess bound.** Only a party that can produce CSK-signed requests can open a chargeable attempt: one holding the device keys, or access to the device's signing operation.
- **Stolen device.** The claim runs up to the first unauthorized acceptance or replacement, for one credential generation. Useful evaluations are at most min(K, N(U+1)) per interval between successful logins, where U counts unlocks authorized by the credential administrator. The probability bound uses a fixed upper bound H on all events that reopen the budget, and covers every useful evaluation under the active key (A1, gap 13).
- **Co-resident malware.** Malware alongside the real user gets fresh budget after each of the user's successful logins, up to the K cap per interval. This is noted, not proved. Incomplete and failed attempts are observable to the server and can be reported to the user, but the server cannot tell their cause. How to respond is a policy choice (Peter).
- **Corruption classes kept separate:** key extraction, an unrestricted signing API, a UV-gated operation, and DE-PWD device operations. An authentic signature alone does not show an honest user's intent.

**TM-3, lockout and availability.** A party without the CSK, and without access to its signing operation, cannot originate a fresh chargeable attempt. This assumes signature validation and replay deduplication happen before charging. Delivery failures, interruptions and unavailable clients can also consume quota. Availability, including lockout used as denial of service, is outside G1–G9.
