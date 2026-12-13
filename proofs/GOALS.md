# R2PS security goals and threat model

**W1.9 review candidate · 13 December 2026.** The choice record is `9cc3c0d:proofs/report/decisions/2026-12-13-peter-review.md`. This version also incorporates Peter’s timing choices for G1–G4 and G7. G5 uses the conservative disclosure cutoff C from the decision record. G8 and G9 incorporate the two timing clarifications in that record. The [review index](report/w1.2/W1.9-REVIEW.md) maps the decisions and gives reproducible candidate hashes. No hash, freeze or specification amendment is approved here.

Read the threat model together with the event vocabulary and the common goal quantifiers. Each goal distinguishes the target statement from the current symbolic evidence (L1). Open obligations include any extension beyond the indicated theorems. Byte-level results (L3), illustrative policy choices and compliance mappings do not widen those theorems. [WSCA-POLICY.md](WSCA-POLICY.md) remains outside the approval hashes.

The historical draft references and clause inventory use `fc13cd4`. References to proposed profiles in the approved descriptions retain their original scope. The 12 approved policy clauses are the only WSCA policy interface for the general claims. P1 and P4 clarify symbolic accounting. P2 and P3 remain open for the example policy.

## Threat model

**Classification for W1.11.** Unless tagged otherwise, every statement here describes protocol state or behaviour, including the parties, adversary, configuration and external assumptions under which that behaviour is analysed. §Policy interface and A1 specify the interface. References to PI clauses invoke that contract. Concrete deployment recommendations are confined to [WSCA-POLICY.md](WSCA-POLICY.md).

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
| Credential administrator | Where administrative unlocks are supported, the credential administrator may authorize the WSCA to lift a temporary lock under A3. This authority alone cannot install a credential or change a generation (PI-5). (PLAN §§5.6 and 15.) |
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

For OPAQUE, the server applies A1 and charges the evaluation before releasing KE2. For FIDO2, it verifies the assertion with the registered WebAuthn credential public key, checks the challenge, type, origin, RP ID hash, UP and UV, and enforces single use of the challenge token.

The server echoes the request nonce in each protected response, signs with the SSK and encrypts with a fresh random 96-bit IV. It erases transient secrets as specified in §Erasure.

These are proposed requirements for the reviewed variant. Session binding depends on gap 1, FIDO2 verification on gaps 4–6, suite enforcement on gap 10 and OPAQUE run and attempt accounting on gaps 12–13. (Draft *Protection modes and sessions*, L188–195, *Outer JWE object*, L200–245, *Inner JWS object* and *Request data*, L248–278, *Success Response*, L292–296, *create_session*, L386–412 and L478–489, *FIDO2 Authenticator protocol*, L516–529, L565–569 and L641–651, and *Security Considerations*, L747–749. PLAN §§2, 5.3–5.4, 7.4.)

**HSM backend.** The HSM prevents extraction of the private and secret keys it protects. It enforces the configured restrictions on access and key use and securely performs authorized cryptographic operations within the module. (PLAN §15, W1.2a and W1.2b HSM decisions. Draft *Applicability under the eIDAS Regulation*, L123–125, and *Definition of service types*, L723–727.)

**Out-of-band authority.** The out-of-band authority issues authorization data for the registration of a second factor and arranges its delivery through a mechanism external to R2PS. Issuance, delivery and authorization strength are governed by A3. (Draft *Bootstrapping the protocol*, L184, and *2fa_registration*, L414–434.)

**Credential administrator.** Where applicable, A3 governs authentication of the credential administrator and audit of an authorized temporary unlock. PI-O1 applies to temporary unlocks. An OPAQUE reopening also falls under PI-3 and PI-4. (PLAN §§5.6 and 15.)

**Configuration provider.** For each security context, the configuration provider supplies the client and server with consistent, authenticated configuration under A3. It binds each peer's registered public keys to the correct identity and key roles and specifies the agreed cryptographic suite for each role. (Draft *Bootstrapping the protocol*, L178–182. PLAN §§2, 7.2 and 15.)

### Attacker

**W1.2c approved by Peter on 2026-12-12.**

**Network and knowledge.** No security goal relies on TLS or other transport protection. The symbolic model gives the attacker full Dolev–Yao control over R2PS traffic in both directions across concurrent exchanges.

The attacker can combine public information, its own inputs and state, observable messages, metadata and errors, and the outputs available to it in each role. Its knowledge includes everything derivable from those sources under the symbolic rules. Observing ciphertext alone does not grant knowledge of its plaintext.

**Insiders and other security contexts.** The attacker may control registered clients in the same security context as an honest client. It may also control clients and servers in other security contexts. Parties under its control need not follow §Honest behaviour. Different contexts may use identical local identifiers, including `client_id`.

**Administrative capabilities.** The model distinguishes three capabilities. A single entity may hold any combination of them.

- **Credential administration** allows authorization of a temporary unlock where supported, subject to A3 and the policy interface.
- **Server administration** gives control over server execution, configuration and state to the extent permitted by the privileges held.
- **HSM administration** allows the administrative operations permitted by the HSM's security policy.

In the remote wallet deployment described by Peter, the WSCA administrator and the HSM administrator can request substantially the same HSM operations. The HSM's policy and the inputs available to each administrator determine which requests it can fulfill. The WSCA administrator may be able to use additional keys when the WSCA holds wrapped keys unavailable to the HSM administrator.

Authority to invoke a cryptographic operation does not imply access to raw key material.

**Shared servers.** If the attacker controls server execution across several contexts, the model treats the server as attacker-controlled in each of those contexts. G8 evaluates context separation at honest receivers. §Corruption covers the compromise of initially honest parties.

(Draft *Definitions*, L135–142, *Bootstrapping the protocol*, L178–182, and *1FA mode*, L218–229. WORKPLAN W1.2 scope decisions 1–2. PLAN §2, G8, and §§4.1, 5.1–5.2, 15.)

### Corruption

**W1.2d · Scoped compromise (2A).** Each occurrence records its trace position, affected party, context, registration, role and object, with slot, generation, endpoint and validity interval where relevant. A slot here always uses §State’s `(context, client_id, mechanism)`. The target of a disclosure is the actual key or record, including all its aliases. Unrelated instances keep their guarantees. Combine capabilities by their actual effects. A compromise is never a blanket exception for an entire trace.

The right column lists the affected parts of claims. Read each row with §Timing. A local validation obligation at an honest receiver remains even if the corresponding origin guarantee is unavailable. Access to an operation covers its specified outputs and grants no implicit key extraction.

| Event | Information or authority granted | Goal boundary for the affected object |
| --- | --- | --- |
| `extract-device(C, role, key)` | The named private key material, for the key’s uses wherever shared. No other device key or user secret is included. | CSK origin in G1, confidentiality for the relevant agreement key in G3, authenticator origin in G5 or the protected device-key premise in G6, according to role. Reassess G7 authority relying on that key. |
| `sign-access(C, role, scope)` | Unrestricted signing within the specified key and input scope while access lasts. Record access separately from an actual operation. | The initial G1a proof excludes unauthorized signing authority under the target CSK. A finer per-input cutoff would need separate evidence. An assertion key affects the trusted assertion premise of FIDO2 G5. Neither grants the other role by default. |
| `uv-op(C, authenticator, scope, result)` | One operation under the configured local verification gate. Record gate outcome, permissions, credential and any valid authorization lifetime. | G5 uses A8 for local attempts. A successful operation alone supplies no user-intent claim. If it grants independent signing access under the target CSK, apply the corresponding G1 origin restriction. |
| `depwd-op(C, key, inputRef, resultClass)` | The output allowed by the declared DE-PWD device interface, with input and result references in the model. | G6 counts effective input information before and after disclosure. G5 concerns WSCA releases only. G3 requires separation from agreement uses under gap 8b. |
| `leak-factor(C, kind, scope)` | The specified human secret, including any explicitly shared uses. An OPAQUE input and a local authenticator PIN are separate unless equated. | Ends the undisclosed-factor branch of G5 for that secret. G6 still distinguishes knowledge of the raw factor from an effective input. Reassess G7’s factor premise. |
| `db-leak(ctx, snapshot)` | Passive disclosure of credential records alone (envelope, masking key, client public key and credential identifier), the applicable OPRF seed or key alone, or both. Record the actual contents and shared seed scope. No AKE private key, session state, future snapshots or control implied. | Each case ends G5p for the affected credential. G5o continues while server integrity holds. G6 uses the combined snapshot. G3 requires a branch admitting the exposure. |
| `server-control(ctx, scope)` | Control of execution and access to retained data and callable services for all affected contexts. Protected operations follow the actual HSM and wrapped-key permissions. | Ends honest-server premises of G1–G2, G4 provenance, G5 enforcement and G7–G9 there. G3 uses its timed exposure rule. G6’s passive case alone gives no active-control claim. |
| `reveal-session(session, endpoint)` | The named endpoint’s available session secrets, including the CEK where held. No erased secret is restored. | G3 excludes the test session and both matching endpoints. G1 and G4 still require independent signature checks. A revealed key is not a signature. |
| `oob-compromise(authority, scope, power)` | Name the affected issuance, delivery, validation or time guarantee. Distinguish reading one grant from authority to issue grants. | Remove just that A3 premise for G7 enrolment or recovery and any dependent origin claim. Unaffected grants remain subject to normal checks. |
| `admin-compromise(role, scope)` | Credential, server or HSM administrator permissions as in §Attacker, including the actual accessible key operations. | Credential authority affects A3 assurance for PI-O1, while G5 still counts each applied unlock. Record any resulting signing, disclosure or server-control capability separately. No automatic G7 installation authority. |
| `client-control(C, scope)` | Control of the named client process, including available plaintext, retained state and permitted device calls. Local gates remain unless separately lost. | Assess G1a by the actual authority to sign and the integrity of the send path. Process control affects G3, G4 and dependent G7 claims where honest processing is required. The server’s G2, G5 accounting, G8 and G9 checks remain. |
| `trust-loss(ctx, component, scope)` | The named A3 configuration or external input ceases to be trustworthy. Identify the changed binding or assertion. | Qualifies G1–G4 and G7–G9 where that binding is needed. A check against supplied configuration alone cannot establish its provenance. |

**D1 · Scope.** Record client control and loss of trust when they occur, including for initially honest instances. Loss of access leaves earlier outputs and knowledge intact. Model permitted operation access separately from extraction.

### Timing

**W1.2e · Adaptive timing (2A).** Record adaptive events on a totally ordered trace of logical commits, including interleaved runs. Choose initially controlled roles at setup. A later event takes effect at its own position. An operation and its atomic state change cannot straddle a corruption in this order. A grant may expire, but learned information remains known. Count events that occurred before the test began.

Define an honest prefix through event `i` by absence of the relevant control or equivalent capability up to and including `i`. Conditions on actual access to an object apply across roles and contexts. An initially dishonest role elsewhere remains permitted. Subsequent control does not alter earlier trace events. Freshness for secrecy is checked over the entire observation horizon, including later reveals. Matching endpoints refer to opposite roles in the same authenticated key establishment with the same context, registration, run, mechanism and key lineage. Equality of an identifier alone is insufficient.

| Goal | Admissibility and cutoff |
| --- | --- |
| G1 | For G1a protect the client’s CSK and equivalent signing authority through WSCA acceptance. Establish the earlier honest send as a conclusion. For G1b require a WSCA that executes the specified checks. G1b has no exposure cutoff and relies on server integrity, A3a, A2, A5 and A7a. |
| G2 | Honest WSCA and trusted mode map through dispatch and acceptance. Check at each decision if separate. Permit hostile senders, disclosed factors and keys. |
| G3 | Both endpoints honest through the protected exchange. No reveal of the test key or matching session at any time. Allow specified later compromise only after matching completion and the relevant erasures at both endpoints under §G3. Permit unrelated reveals. |
| G4 | Honest client and pending state through acceptance. Trusted server origin and response signing authority through acceptance for the peer-send claim. |
| G5 | Preserve accounting integrity throughout each measured interval. Permit signing access. G5p stops at the first applicable cutoff in §G5 (option C), including records-only disclosure. G5o continues while server integrity holds. Local UV needs the relevant gate throughout. |
| G6 | Honest target generation until the named passive disclosure. Include all relevant device results and key uses through observation. Separate extraction, equivalent access and active control. |
| G7 | Require the applicable grant, current credential authority, authenticated configuration and honest commit through installation. Check expiry and revocation at commit. A later disclosure cannot supply earlier authority. |
| G8 | Require an honest receiver and an authenticated local namespace through each relevant decision or state transition, including transitions without message acceptance. Another context may be controlled from setup. |
| G9 | Require an honest receiver and an authenticated role map through each successful validation stage, even if a later stage rejects the message. At acceptance require the full set of applicable checks. |

Source boundaries: PLAN §§2, 5.1–5.4 and 15, [W1.1 reuse report](report/reuse/W1.1-reuse.md) §§1–5 and candidate events. Cryptis motivates the establishment cutoff, Lowe the distinction between peer origin and acceptance, and Jacomme–Kremer the interface-specific capabilities. These are statement patterns only. The profile’s own factor and registration assumptions still need proof or explicit trust.

### Clock

**W1.2f approved by Peter on 2026-12-12.**

**A5, trusted server time.** The logical R2PS server uses nondecreasing time that stays within a deployment-defined bound of a trusted reference clock. The WSCA operator accounts for clock differences between instances so that freshness and expiry decisions are consistent across the logical server. The server treats the client clock as untrusted.

A5 is an operational assumption owned by the WSCA operator. G1, G5 and G7 depend on consistent time for replay protection and expiry.

**Deployment parameters.** The deployment sets two finite, non-negative limits in whole seconds. `W` is the maximum age of a request timestamp. `S` is the maximum permitted future offset. Setting `S = 0` excludes future timestamps.

**Timestamp freshness.** At the replay decision, let `t` be server time in whole Unix seconds. A request passes the timestamp check exactly when `t − W ≤ iat ≤ t + S`. Both bounds are inclusive. This checks the signed timestamp, which is the client's claim about creation time. The client matches responses to pending requests under G4.

**Replay protection under A2.** After validating the JWE, request signature and `jwe_hash`, the server checks timestamp freshness and atomically checks and records `(context, client_id, nonce)` in one logical decision. It rejects stale, excessively future-dated or duplicate requests before charging an attempt or executing a service.

The replay entry remains effective while any instance could still accept the original signed timestamp. With fixed limits, removal is permitted only when `t > iat + W`. The last eligible second can be `W + S` seconds after first acceptance.

**Expiry.** An item is valid only while the governing time is strictly earlier than its expiry. Earlier invalidation still applies. The future offset `S` never extends a deadline.

| Item | When expiry is checked | Governing time |
| --- | --- | --- |
| 2FA session | Request acceptance | Server time |
| FIDO2 challenge token | Token redemption | Server time |
| OPAQUE pending run | Attempt finalization | Server time |
| Time-limited out-of-band registration authorization | Redemption as part of the registration commit | Time authority specified under A3 |

FIDO2 challenge tokens remain single-use under PI-F1. Their consumption mechanism is open under gap 6. Expiry never refunds an evaluation charge (PI-3). The full G7 claim for first enrolment and recovery requires expiry and single use under A3.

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

**OPAQUE outputs and persistent state.** The client immediately discards the export key unless it has a defined application-specific purpose. In that case the application governs its lifetime. R2PS never uses the export key for channel encryption. Committed registration records and long-term server secrets follow their own lifecycle under §State. Closing a pending run and erasing the corresponding temporary secrets are separate events.

**2FA session termination.** A key used solely to derive the CEK is erased immediately after derivation. The following rules apply to the remaining session key material, including the CEK.

- **Server.** When the session ends with a protected response, the server erases the keys immediately after constructing that response or abandoning its construction. A credential update response uses the existing session keys. Otherwise, the server erases the keys upon termination, expiry or invalidation.
- **Client.** The client erases the keys immediately after processing the final protected response, abandoning the exchange, learning that the session has ended or reaching its local timeout, whichever occurs first.

Server expiry under A5 ends eligibility for new requests. It does not establish client-side erasure. An erasure event at one endpoint establishes nothing about the other.

**Forward secrecy.** G3 assesses each mechanism and direction separately. Erasure cannot undo earlier disclosure. The analysis considers separately whether the same value can be derived from retained long-term keys. In 1FA, erasing transient material alone does not establish forward secrecy against later compromise of the recipient's static agreement key.

The FIDO2 key exchange remains subject to gaps 7 and 11. Identification of pending OPAQUE logins remains subject to gap 12. The update task definition remains subject to gap 3. (Draft *Protection modes and sessions*, L195, *1FA mode* and *2FA mode*, L218–245, *2fa_update*, L443–445, *OPAQUE protocol*, L469–510, *FIDO2 Authenticator protocol*, L536 and L595–598, *Device-enhanced passwords*, L681–685 and L700–708, and *Security Considerations*, L741. PLAN §§5.2–5.4, 7.3–7.4 and 15. [RFC 9807 §9.1](https://www.rfc-editor.org/rfc/rfc9807.html#section-9.1) and [§10.4](https://www.rfc-editor.org/rfc/rfc9807.html#section-10.4).)

### State

**W1.2h · Symbolic state.** The rules below apply independently of the WSCA's choice of policy. The reviewed variant requires the stated checks even where the draft leaves their implementation open.

**A7a, server state.** The WSCA operator provides one logical server with linearizable operations, including atomic changes across related records. Failover, migration and restoration must preserve committed state, including accounting records, generations, replay entries and consumed authorizations. A logical restart ends the history. Preserving that history includes preserving deadlines and invalidations. A5 governs server deadlines. G1, G5, G7 and G8 rely on A7a. The proofs must show that the protocol uses these guarantees correctly. A7a supplies the persistence and atomicity required by A2. External guarantees require their own contracts.

**A7b, client state.** For G4 the client implementation protects the integrity of pending requests and prevents restoration of consumed entries. Loss of a pending entry causes rejection of the corresponding response.

**Credential identity.** A slot is identified by `(context, client_id, mechanism)`. Each slot is empty or holds one current credential. The same client may have one OPAQUE credential with DE-PWD and one FIDO2 credential in the same context. Each roaming authenticator registers as a separate client. A generation identifies a particular installation and is never reused within its slot. A mechanism's credential identifier may change on replacement. (PLAN §15, W1.2h point 1.)

**Generation and credential value.** Only an authorized credential change under G7 creates a generation. Every successful installation creates a fresh generation even if the same credential value is used again. The superseded generation and the state invalidated at replacement remain unusable. PI-5 does not decide whether a prior credential value may be reused.

**Authentication state.** The server binds each pending authentication run to the client, context, mechanism, purpose, applicable generation and expiry. It accepts a completion only for the corresponding live run and consumes it atomically. It rejects stale, cancelled, expired and previously consumed runs. Each FIDO2 authentication challenge has a finite lifetime. The server retains sufficient state to reject consumed and invalidated challenges until expiry (PI-F1). At or after expiry it rejects them under §Clock. Serialize authentication attempts per slot. Reject an overlapping OPAQUE login start for the same client and context. No client-wide serialization follows from this rule. Session concurrency remains subject to the applicable policy. The protocol bindings remain dependencies under gaps 6 and 12.

OPAQUE success requires a valid KE3 for the current run and generation. Session admission is a separate decision. Closing a run preserves the accounting history required by A1, independently of erasure of temporary secrets. A request that triggers a charge must first pass signature verification and A2. Every registration or update evaluation must either be independent of the installed OPRF key or be charged against it. Gap 13 concerns the realization of this rule.

**Sessions.** Each established 2FA session is bound to the authenticating slot and generation, purpose, agreed task restrictions, session keys and expiry. At request acceptance the server checks that the session is live, the generation is current and the request is in scope. A task may cover several exchanges. Termination prevents further use of the session for requests. Admission, refusal and termination must respect §Policy interface.

**Credential changes (G7).** An installation must follow one of these transitions.

| Transition | Required state and authority |
| --- | --- |
| First enrolment | Empty target slot and 1FA registration with applicable A3 authorization |
| Update | A live `2fa_update` session established by authenticating with the target slot's own current credential in its current generation. Authentication through another slot cannot authorize this change. |
| Recovery after permanent block | Blocked target credential and 1FA re-registration with applicable A3 authorization. Loss of a factor on an active slot does not satisfy this condition. |

In one logical commit, the server verifies the client, target slot, expected state, current generation where applicable and authorization. It records consumption of the applicable authorization or update session, installs the new record in a fresh generation and invalidates all pending runs, challenges, reservations, sessions and updates of the superseded generation for further requests. A3 governs external authorization guarantees. The server rejects stale completions even if their runs began before the commit. This generation change does not change any other slot.

The existing update keys may protect and process only the single final response before independent erasure under §Erasure. Loss of that response does not reverse a commit. A failed change preserves the current credential record and generation. Accounting, replay and applicable consumption rules still apply. One live authorization covers the complete multi-round update on that slot, subject to the gap 3 task binding.

**Request and response state.** The server enforces A2 under §Clock. At-most-once external effects require a contract linking request acceptance to the external operation. Under G4 the client matches each authenticated response to a pending request by peer, context, mode, nonce and applicable session. Acceptance atomically consumes the entry.

Session binding and response matching remain subject to gaps 1 and 8a. (Draft *Definitions*, L135–140, *Bootstrapping the protocol*, L178–182, *Protection modes and sessions*, L195, *Inner JWS object*, L261–263, *Success Response*, L292–296, *Request parameters*, L339–340, *create_session*, L386–412 and L565–569, *2fa_registration*, L414–434 and L641–651, *2fa_update*, L443–445 and L658, and *OPAQUE protocol*, L469–510. PLAN §§2, 5.4, 5.6 and 15.)

### Policy interface

**W1.11 review, PLAN §5.6.** Peter approved PI-1, PI-5 and PI-6 on 2026-12-12 and PI-7, PI-2, PI-3, PI-4, PI-F1, PI-O1, PI-O2, PI-O3 and PI-8 on 2026-12-13. PI-8 applies only to G3. The following requirements are candidate specification text. They define one contract for WSCA policy. Each base goal is stated for every policy satisfying the layers used by that goal, subject to its other protocol checks and assumptions. The WSCA operator is responsible for conformance.

#### Candidate normative requirements

A WSCA policy MUST satisfy the core, the module for each enabled authentication mechanism and the clause for each optional feature it offers. These layers define the conformance boundary for policy. An optional clause applies only when its feature is offered. Each G3 confidentiality claim also requires PI-8.

**Core for every policy**

- **PI-1. Filter only.** A WSCA policy MAY impose additional conditions on the acceptance of an operation.

  A WSCA policy MUST NOT waive or override any applicable protocol requirement, including the required protection mode, weaken or disregard protocol-established bindings, or substitute a policy decision for authentication or other required protocol checks.

  The WSCA MUST ensure that all protocol conditions required to remain valid at the time of acceptance are satisfied, including when acceptance has been deferred.

- **PI-5. Generation stability.** A WSCA policy MAY impose additional conditions on the credential changes defined in §State, subject to PI-1.

  A WSCA policy MUST NOT itself install, replace or remove a credential, reset an occupied slot to empty, or change a credential generation.

  A WSCA policy MUST NOT restore a superseded generation or reactivate any state invalidated by its replacement.

- **PI-6. Atomic application.** The WSCA MUST apply each policy decision and all server state changes governed by that decision as a single atomic operation.

  At the point the decision takes effect, it MUST be valid against all relevant server state and applicable time constraints, including when the decision results in no state change.

  Rejection MUST NOT reverse independent protocol effects or cause state changes conditional on acceptance.

- **PI-7. Session termination.** Termination or invalidation of a session MUST be irreversible.

  Once termination or invalidation takes effect, the WSCA MUST NOT accept any request under that session, including previously received but unaccepted requests.

  The WSCA MUST apply the server-side session key erasure requirements defined in §Erasure.

**OPAQUE module for each enabled OPAQUE slot**

- **PI-2. Charge before release.** Before releasing the result of an OPRF evaluation performed under the OPRF key of a currently installed credential, the WSCA MUST atomically charge the evaluation against the corresponding credential slot and generation.

  This requirement applies irrespective of the protocol operation through which the evaluation is requested or the credential's lock or block status.

  If the evaluation cannot be charged, the WSCA MUST NOT release its result.

- **PI-3. No refund.** Once the WSCA has released an OPRF evaluation result, the corresponding charge under PI-2 MUST NOT be refunded, irrespective of the protocol operation, its outcome or successful delivery of the result.

  Following installation of a credential generation, only successful OPAQUE authentication for that slot and generation may initiate a subsequent accounting interval, irrespective of whether a session is subsequently established.

  A successful authentication MUST NOT initiate more than one accounting interval.

  Reopening the available authentication budget MUST NOT refund previous charges or initiate a new accounting interval.

- **PI-4. Bounded reopening.** For each OPAQUE credential slot and generation, the WSCA policy MUST define a finite upper bound B(h) on the cumulative number of evaluations charged under PI-2 within an accounting interval, where h is the number of budget-reopening events that have occurred during that interval.

  The first accounting interval begins upon credential installation. Each subsequent interval begins immediately following successful OPAQUE authentication under PI-3.

  Every evaluation MUST be counted in the accounting interval in which it is charged. Every event granting additional authentication capacity without initiating a new accounting interval MUST be counted as a budget-reopening event.

  The WSCA MUST enforce B(h) throughout each accounting interval, including during concurrent operations.

**W1.11 · Accounting interpretations and example policy.** P1 and P4 apply to the symbolic interface (14A, 15A). P2 and P3 remain illustrative choices for the recommended instance alone. The following table leaves the approved PI-4 wording unchanged. See `b26f0d5`, policy-check report, findings 1–5.

| ID | Recommended reading | Alternative or consequence |
| --- | --- | --- |
| P1 · Symbolic · Reopening | Check the post-decision total against `B(h+1)` before committing a reopening. With no simultaneous charges this requires `charged ≤ B(h+1)`. | A nondecreasing `B` would be a stronger restriction. It suffices for unchanged charges but restricts policy choice. Even automatic expiry needs a valid resulting state. |
| P2 · Example only · Last reservation | At `K` stop new reservations and unlocks. Permit the existing last live reservation to finish. Block permanently on unsuccessful closure. A timely valid completion resets the counts once. | Immediate blocking at reservation would discard the final permitted completion and change the recommended instance. |
| P3 · Example only · Unlock at `N` below `K` | Permit an authorized administrator to cancel a live final short-term reservation when lifting the freeze. Serialize with completion under PI-6. Recheck the conditions of the later decision. | Wait until the reservation closes before allowing unlock. This admits fewer histories. |
| P4 · Symbolic · Reopening unit | Releasing a busy attempt slot after failure restores scheduling availability, with no increase in remaining evaluation budget. It does not increment `h`. Each applied unlock increments `h` once, including automatic expiry under PI-O1. | Counting ordinary closures would change the meaning of `h` and require a different bound on reopenings. Rejected unlocks and repeated delivery of the same committed decision add nothing. |

**FIDO2 module for each enabled FIDO2 slot**

- **PI-F1. Single-use challenges.** The WSCA MUST generate a fresh, cryptographically random challenge with a finite lifetime for each FIDO2 authentication ceremony.

  At acceptance, the WSCA MUST atomically verify that the challenge remains valid, unused and bound to the corresponding authentication ceremony, and mark it as consumed.

  A consumed challenge MUST remain consumed irrespective of whether a session is subsequently established.

  If assertion verification fails for an authenticated request bound to a pending authentication ceremony, the WSCA MUST terminate that ceremony and invalidate its challenge.

  The WSCA MUST retain sufficient state to prevent reuse of consumed or invalidated challenges until expiry.

  The WSCA MUST reject expired, cancelled, consumed or otherwise invalidated challenges.

**Optional features**

- **PI-O1. Temporary unlock.** Where administrative unlocks are supported, the WSCA MUST verify that the credential administrator has authorized the lifting of the temporary lock for the specified credential slot and current generation under A3.

  WSCA policy MAY also permit a temporary lock to expire automatically without administrator authorization. A5 governs expiry.

  A temporary unlock MUST NOT lift a permanent block, reverse a client revocation or change the credential generation.

  For OPAQUE, the WSCA MUST count each applied temporary unlock, including automatic expiry, as a budget-reopening event under PI-4, atomically with the unlock under PI-6. PI-3 applies to both forms of unlock.

- **PI-O2. Client revocation.** Where client revocation is supported, the WSCA MUST verify that revocation is authorized under the applicable policy for the specified client registration and security context.

  The WSCA MUST atomically and irreversibly invalidate that registration and all associated credential slots, pending authentication attempts, challenges, reservations, updates and sessions across all authentication mechanisms.

  Revocation MUST NOT affect other client registrations or security contexts.

  Once revocation takes effect, the WSCA MUST reject all requests under the revoked registration, including previously received but unaccepted requests.

  Each invalidated session MUST terminate in accordance with PI-7.

  Revocation MUST NOT install a replacement credential or establish a new client registration. Subsequent enrolment requires a separately authorized registration.

- **PI-O3. Termination of other sessions on admission.** Where WSCA policy requires existing sessions to end upon admission of a new session, the WSCA MUST terminate those sessions atomically with successful admission under PI-6.

  Such termination MUST be confined to the same security context and the scope authorized by the applicable policy.

  If authentication, authorization or admission fails, existing sessions MUST remain unaffected by the admission decision.

  Each displaced session MUST terminate in accordance with PI-7.

  The WSCA MUST NOT transfer session bindings or keys from one session to another.

**G3 only**

- **PI-8. Confidentiality of policy decisions.** Each applicable confidentiality claim MUST specify the observer and the permitted disclosures.

  The WSCA policy MUST NOT disclose information about cryptographic keys or eligible protected data to that observer beyond the permitted disclosures, whether through its decisions or their observable effects.

  This requirement applies to immediate and subsequent observable effects, including those arising from retained policy state or changes to protocol state resulting from policy decisions.

#### Proof scope and dependencies

The normative proposal above ends before this subsection. PI-6 relies on A7a. PI-7 invokes A6b and leaves the client's independent A6a triggers intact. PI-O1 relies on A3 for administrative unlocks and A5 for automatic expiry. PI-2 and PI-F1 specify obligations whose protocol implementations remain open under gaps 13 and 6 respectively.

**PI-F1 scope.** The WSCA authenticates the outer R2PS `finalize` request, verifies the challenge token and matches the request to a pending ceremony under §State before applying the assertion failure rule. An unmatched request is rejected and does not by itself establish failure of a particular ceremony. A8 covers local user verification retries. G1, G5 and G7 rely on fresh, bound, unexpired challenges and at-most-once acceptance. Invalidation on assertion verification failure is an additional conformance requirement. (Draft *FIDO2 create_session*, L565–569, for the challenge token.)

**PI-2 scope.** Evaluations performed under an OPRF key demonstrably independent of any currently installed credential's OPRF key are outside this accounting requirement.

**PI-5 scope.** PI-5 governs logical credential state. It imposes no storage retention requirement. A temporary unlock under PI-O1 preserves the generation. Revocation under PI-O2 permanently invalidates the client registration and its slots. Neither action makes a previously occupied slot eligible for first enrolment under that registration.

**G3 deployment disclosures (Peter, 2026-12-13).** A deployment may permit disclosures beyond those allowed by the base G3 claim only under a separate, weaker confidentiality claim that explicitly identifies each additional disclosure. The base claim remains unchanged. Establishing the weaker claim does not establish base G3.

**PI-8 scope.** PI-8 constrains what the specified observer can learn from policy decisions and their effects. Metadata privacy and implementation side channels remain outside scope. W1.4 will specify each claim’s observer, permitted disclosures, eligible payloads and formal criteria for symbolic secrecy and computational privacy.

A deployment profile, including a remote wallet or a high-assurance profile, instantiates this contract with its own parameters. A stronger claim must name any extra policy hypothesis as PI-X1 or a subsequent numbered clause. No base goal depends on a PI-X clause. The concrete instance in [WSCA-POLICY.md](WSCA-POLICY.md) is outside the W1.9 approval hashes.

**Dependencies by goal (PLAN §§2 and 5.6).** The table lists direct proof dependencies. Module entries apply only to the corresponding mechanism. Optional entries apply only to executions using that feature. A dash means no additional policy hypothesis in that column. Conformance still requires every applicable clause.

| Goal | Core and claim-specific clauses | Mechanism module | Optional features | What the proof uses |
| --- | --- | --- | --- | --- |
| G1 Server agreement | PI-1, PI-5, PI-6, PI-7 | FIDO2 PI-F1 | PI-O2, PI-O3 | Current binding, completed authentication and a live session at acceptance. A2 supplies at-most-once request acceptance. |
| G2 Mode enforcement | PI-1 | — | — | Independent mode and dispatch checks. |
| G3 Confidentiality | PI-1, PI-7, PI-8 | — | PI-O2, PI-O3 | Acceptance checks, erasure at policy-triggered session ends and limits on immediate and later disclosures to the specified observer. Additional disclosures require a separate, weaker claim. |
| G4 Response authentication | PI-1 | — | — | Client matching and consumption of pending entries under A7b. |
| G5 OPAQUE guessing | PI-1, PI-5, PI-6 | OPAQUE PI-2, PI-3, PI-4 | PI-O1 | All relevant releases charged and bounded within the correct generation and interval. |
| G5 FIDO2 local verification | PI-1, PI-6 | FIDO2 PI-F1 | — | Single-use challenge binding on the server. The local guessing bound comes from the authenticator assumption below. |
| G6 Passive disclosure | PI-1 | — | — | Protocol checks before compromise. The post-disclosure claim relies on the DE-PWD device interface, with no reliance on enforcement after takeover. Any additional disclosure assumption requires separate review. |
| G7 Credential change | PI-1, PI-5, PI-6, PI-7 | FIDO2 PI-F1 | PI-O1, PI-O2, PI-O3 | Authorized commit, current authentication and invalidation of prior authority. A temporary unlock cannot change a generation. |
| G8 Context separation | PI-1, PI-5, PI-6 | — | PI-O2, PI-O3 | Context-scoped operations preserve bindings and never transfer session keys. |
| G9 Suite enforcement | PI-1 | — | — | Independent verification of the configured suite for each key role. |

**G5 scope.** The following probability parameters are symbolic and remain subject to separate review. For each OPAQUE slot and generation, `B(h)` bounds the evaluations charged in a single accounting interval. Before the experiment, fix an upper bound `H` on reopenings per interval. Use `max { B(i) | 0 ≤ i ≤ H }` per interval, or `B(H)` if `B` is nondecreasing. Include the initial interval and any unfinished interval, counting each interval once. A claim spanning several intervals must account for each. The analysis is per slot and generation up to the first unauthorized success or replacement. It supplies no total across clients or mechanisms sharing a human secret.

The FIDO2 G5 claim names A8 for the local guessing bound. PI-F1 governs the server's challenge handling and supplies no local retry limit.

### Trust contracts (A3)

**W1.2i · Authenticated inputs (19A).** Each contract has a provider, an authenticated input, a check at its point of use and a limit on the conclusion. The provider may be internal to the operator. Its assurance is external to the protocol.

| Contract and owner | External guarantee | Receiver obligation and scope |
| --- | --- | --- |
| A3a · Configuration provider | Authenticate the context, peer, registration, public key and key role bindings, suite map and service-to-mode map. Supply the applicable mechanism profile, including relying party and allowed origins for FIDO2. | Use the applicable trusted version at the decision point. Resolve local identifiers within that context. If no unambiguous binding exists, the corresponding check cannot pass. G1–G4 and G7–G9 require the relevant bindings. G5–G6 rely on the selected credential and device profile. |
| A3b · Out-of-band authority and delivery provider | Declare issuance authority, delivery endpoint and protection, grant strength, validity period, trusted time source, intended operation and actual bindings. | At first enrolment or recovery check the applicable grant against the target, expiry and expected state. Consume it once with the G7 commit. A3 supplies the authenticity of the grant. A7a supplies atomicity of local consumption. |
| A3c · Administrator identity and audit providers | Authenticate the designated credential administrator and reliably record the authorized unlock and its target. | The WSCA verifies the authority for that slot and generation at application. PI-O1 limits its effect. G5 still counts the reopening. G7 still requires its own change authority. Automatic expiry uses A5. |
| A3d · External compliance verifier, where required | Supply a trusted result scoped to the configured subject, binding, purpose and validity conditions. | Use only the result applicable to this operation. PI-1 preserves all other protocol checks. G1, G2 or G7 invokes this premise only if the claim includes the compliance condition. No guarantee about verifier internals is inferred. |

**I1 · Grant binding.** Require full G7 for grants bound to the principal, security context and registration, with expiry and single use. A registered-address delivery alone supports only a separately labelled claim about control of the grant. If the external provider offers fewer bindings, list them and state a weaker grant-redemption result, or omit that enrolment branch. Never infer the recipient’s identity solely from delivery. Grant format and carrier remain deployment choices.

The authenticated map is the reference for G2. Its provision precedes dispatch and is independent of request fields and of an additional PI-1 refusal. Keyed lookups and policy checks are protocol obligations. A3 does not assume their success.

Draft *Bootstrapping the protocol*, L176–184, *Protection modes and sessions*, L186–195, *2fa_registration*, L414–434 and L641–651, *Compliance tokens and RATS*, L712–721. PLAN §§2, 5.4 and 15. Assumptions A3a–d refine the inventory below.

### Out of scope

**W1.2j · Scope (8A).** These limits apply to all goal statements unless a future, explicitly separate claim enlarges the model.

- Availability, delivery, prompt completion, denial of service and recovery after logical server restart are outside scope. Safety still applies to every accepted prefix, including one ending in a timeout or interrupted exchange.
- Metadata privacy and implementation side channels are outside scope. List public fields, lengths, error classes and observable protocol steps for G3. PI-8 still limits what policy effects may disclose. Protocol deadlines remain relevant under A5.
- Use classical adversaries. A quantum claim requires a separate suite and analysis. Physical compromise of a secure element is represented only by named key extraction. No assurance rating, physical resistance estimate or implementation evaluation follows.
- Compliance verification is external under A3d. No claim authenticates a person from local verification alone or establishes consent to particular service data. The assurance mapping belongs to W1.6.
- Model the specific capabilities available to co-resident software under §Corruption. Deployment advice and the limits of any cumulative estimate appear in [WSCA-POLICY.md](WSCA-POLICY.md). No lifetime malware bound is asserted.
- A2 addresses request acceptance. An external business effect needs a separate commit contract. An erased endpoint secret and an application’s retained copy of service data have different lifetimes.

Basis: WORKPLAN W1.2 decisions 1–6, PLAN §§4.3, 5.2, 5.4 and 15, and W1.1 reuse report §§3, 5–6.

### Assumptions

**A1, online guessing policy (interface).** For each enabled OPAQUE slot the WSCA policy meets PI-2 to PI-4. The WSCA operator owns A1. OPAQUE G5 needs the resulting bound on useful evaluations. See the [recommended instance](WSCA-POLICY.md#attempt-accounting) for one implementation.

**A2, replay contract.**
- The server atomically checks and records `(context, client_id, nonce)` as specified in §Clock.
- Retention covers the whole interval in which the same signed input can pass validation.
- A7a provides persistence and atomicity across the logical server.
- At-most-once external effects are claimed only under an effect-commit contract.

**A3, external trust contracts.** Each claim identifies the external guarantees it needs. These guarantees are assumed.
- Issuance, delivery and strength of out-of-band authorization.
  - The deployment specifies which bindings its authorization mechanism provides. Delivery to a registered address alone establishes neither a binding to a particular user nor the identity of the person redeeming a code.
  - For first enrolment and recovery, the full G7 claim in PLAN §§2 and 5.4 requires authorization bound to the principal, security context and registration, with expiry and single use. Each claim depends on the bindings provided under A3 and the checks enforced at redemption.
  - For time-limited registration authorization, the external contract identifies the time authority used to check expiry at redemption (§Clock).
- Where administrative unlocks are supported, authentication of the credential administrator and audit of the administrative unlock.
- Bootstrapping of context keys and configuration, including the per-role suite map.

**A8, FIDO2 local verification (method-specific external assumption).** The authenticator enforces the local UV retry limits stated in the FIDO2 G5 claim. The authenticator provider owns this guarantee. It bounds local attempts that the WSCA cannot observe or count. The claim must state the covered verification method and any reset conditions.

#### Operational register

**W1.2k · Premises (8A).** This index identifies the responsible party and the part of a claim that depends on each premise. Definitions in the cited sections control. Use a premise only for the affected branch. A failed premise removes the corresponding inference, while independent receiver checks remain obligations.

| ID | Owner | Required property and use |
| --- | --- | --- |
| A1 | WSCA operator | PI-2–PI-4 bound OPAQUE releases in G5. The same charge history is needed wherever G6 relies on a pre-disclosure budget. |
| A2 | WSCA operator | Freshness and durable duplicate rejection give G1 at-most-once acceptance. The independent effect contract is required only for a stronger external-effect claim. |
| A3a–d | Providers named in §Trust contracts | Preserve the particular configuration, grant, unlock or compliance premise called out there. State the actual bindings in each dependent claim. |
| A4 | Peter, as user-behaviour assumption owner | Honest factor entry keeps disclosure separate from guessing in G5 and G6. It supplies no service consent. |
| A5 | WSCA operator | Consistent server time supports replay windows and deadlines in G1, G5 and G7. G2 and G8 use it where a live session is required. G3 uses it only for deadline-dependent state, never as evidence of local erasure. |
| A6a / A6b | Client implementation / WSCA operator respectively | Effective local erasure at the separately observed endpoints in G3, and in G5 or G6 where residual secrets matter. See §Erasure for each material class. |
| A7a | WSCA operator | Persistent, linearizable state supports G1, G5, G7 and G8. Other goals use it for the particular atomic policy effects they depend on. |
| A7b | Client implementation | Integrity and single consumption of pending state support G4. When a G3 response branch invokes pending-state validation, require that integrity there too. |
| A9 | Device, authenticator and HSM providers | Enforce the selected export and operation permissions, trusted origin of local flags and applicable key-use separation in G1, G3–G7. Model each loss at its event. This guarantee gives no local retry bound. |
| A10 | Implementers of the linked components | A transfer from abstract traces to byte handlers or computational games requires the named observation, acceptance, state and disclosure correspondences in PLAN §4.3. Apply per transferred G1–G9 result only. Trace replay alone does not establish a correspondence theorem. |

**K1 · Local verification (16A).** A8 must identify the verification method and cover retries, reset, recovery and reuse of prior authorization. Without such evidence retain only the server-side assertion, challenge and expiry obligations. Neither PI-F1 nor OPAQUE counters supply A8.

**H1 · Continuity (3A).** Require one logical history under A7a. Admit migration, replica changes and restore only if that history is preserved. No rollback is admitted.

**Policy applicability.** The WSCA operator owns conformance. PI-1, PI-5, PI-6 and PI-7 form the core. PI-2–PI-4 apply per enabled OPAQUE slot and PI-F1 per enabled FIDO2 slot. PI-O1, PI-O2 and PI-O3 apply when their respective features are offered. PI-8 is required for G3 only. The table in §Policy interface gives direct goal dependencies. Stronger PI-X assumptions require a separately named claim. A1 refers to the OPAQUE module and adds no second budget.

#### Cryptographic premises

**Separate cryptographic contracts (8A).** The external primitive or profile provider supplies the stated guarantee, and the proof author must justify the exact instantiation, resource bounds and composition. Symbolic constructors have only the deduction rules in the chosen model. Computational premises below are obligations for the corresponding reductions. No numerical advantage or implementation security is assumed from a symbolic result.

| ID | Owner and premise | Why needed |
| --- | --- | --- |
| C1 | External entropy source and endpoint implementers. Fresh draws at the required sizes with independence across roles unless explicitly shared. | G1, G3–G5, G7. Account for collisions, including IVs per key across both directions. |
| C2 | External signature and hash providers. Unforgeability for new signing inputs and the binding properties of the configured digests and key identifiers. | G1, G4, G7, G8. Signature byte uniqueness is unnecessary for signed-input provenance. |
| C3 | External authenticated encryption provider. Confidentiality and integrity with associated data under the actual nonce and key-use limits. | G1, G3, G4, G8. Include envelopes and protected challenge state where used. |
| C4 | External agreement and KDF providers. The selected validated group, DH and derivation assumptions, complete transcript, role and context binding for the profile. | G1, G3, G6, G8. Shared CAK use requires gap 8b evidence. FIDO2 depends on agreement and transcript binding under gaps 7 and 11. |
| C5 | External OPAQUE profile provider. Authenticated key establishment, explicit completion, relevant forward secrecy and one effective test per covered evaluation under the chosen ideal interface. | G1, G3, G5–G8. Multi-key, cross-context and registration interfaces need separate justification under PLAN §5.3 and LN-O. |
| C6 | External FIDO2 profile provider. Registered assertion origin, challenge binding and, where selected, authenticated ephemeral agreement with the stated forward-secrecy guarantee. | G1, G3, G5, G7 and G8. Local retry behaviour remains A8. Profile choice is open under gap 11. |

G2 and G9 are local validation predicates on independently supplied inputs. Stronger provenance conclusions would additionally require the corresponding cryptographic premises. See PLAN §§4.1–4.3, 5.1–5.4 and 8, W1.1 reuse report §§1–7 and draft *Outer JWE object*, L200–245, *Inner JWS object*, L248–278, authentication profiles L469–598 and DE-PWD L685–710.

**Scope note (8A).** Each of the seven scenarios below uses the exposure and timing limits of the claim it invokes. Malware has only its modelled access. Protected operations, transfer and primitive security rely on separate A9, A10 and C1–C6 contracts. The claims exclude availability, side channels, physical attacks beyond modelled extraction, quantum attacks, human consent, external compliance and secrecy of declared public metadata.

### Scenarios

**W1.2l · Scenario scope (8A).** Use the stated baseline capabilities. The alternative in each row is a separately labelled stronger exposure. Peter may select that case in addition to the baseline. For every policy meeting the applicable clauses, require the conclusions in the middle column under the remaining premises of §Timing. Each row inherits the receiver checks in G2, G8 and G9 wherever the receiver and its configuration remain honest. A denial of service alone does not violate these goals.

| Scenario and baseline | Required for every conforming policy | Scope change to review |
| --- | --- | --- |
| Stolen device, possession only | Preserve G1 and G4 when origin keys and honest paths remain protected. G5 uses PI-2–PI-4 for OPAQUE and PI-F1 plus A8 for the local FIDO2 branch. G7 still needs authority. | Add specified signing, gated use or extraction separately. Possession alone supplies no generic UV outcome. |
| Phished PIN, `leak-factor` only | Preserve independent CSK origin in G1, G3 for unaffected secrets, device conditions of G6 and G7 change checks. PI-1 and PI-5 still apply. | Include a separately compromised client if justified. The probability of learning an already disclosed factor is outside G5. |
| Co-resident software with a stated interface | Preserve A1 accounting at the honest server, PI-F1 single use and G7 atomic commit under PI-5 and PI-6. G1 and G3 depend on precisely which inputs and outputs the interface exposes. | Use full `client-control` instead of a limited interface. No service-consent or lifetime attempt claim follows. |
| Passive disclosure of records and OPRF material | Require the conditional G6 device-interface result with all earlier and later device outputs in scope. G5 accounting and G7 checks at an honest server continue. G3 uses only branches allowing that snapshot. | Add independent key exposure or server control explicitly. A1 alone supplies no bound on exposure outside the WSCA. |
| Control of a previously honest server | Preserve completed honest-prefix G1 and G2 facts. Test G3 only for eligible completed, erased exchanges with admitted later exposure, including PI-7 and PI-8 where relevant. Require G8 at unaffected honest receivers. | Earlier control removes the corresponding honest-prefix premise. No post-control conformance of that server is assumed. |
| Malicious registered insider or controlled other context | Preserve G1 for honest targets, G3 under the declared observations, G4 peer checks, G7 change authority and G8 scoped lookup even with repeated local identifiers. PI-1, PI-5, PI-6 and applicable PI-O2/PI-O3 operations respect context scope. | Shared authority or shared secrets require an explicit alias and exposure analysis. The insider’s own valid send is not an honest-client witness. |
| Compromised out-of-band channel | Require G7 state checks, single consumption and commit atomicity under A7a, PI-5 and PI-6 wherever the verifier remains honest. Retain unaffected registration and update claims. | Distinguish exposure of one delivered grant from compromised issuance. Drop principal assurance where its A3b premise fails. An administrator unlock remains a distinct PI-O1 operation. |

The choice of scenarios follows [W1.1 reuse report](report/reuse/W1.1-reuse.md) §§1–6. The assurance mapping and deployment ratings are deferred to W1.6.

### Review record

**W1.2m · Draft consistency review for Peter.** The following event families supply inputs to W1.3. Use the same typed occurrence to reference a capability in §Corruption and in a goal. The event names below include protocol actions and experiment annotations. Occurrences have distinct identities and trace positions. Secret parameters can be proof-only annotations. Events emitted together in an atomic transition have one commit position. Separate receipt from acceptance. Every event in §Corruption is assigned to goals in its own row.

| Provisional events | Consumer and invariant |
| --- | --- |
| `ConfigBound`, `TrustChecked`, `ModeChecked`, `SuiteChecked`, `Dispatch` | G2, G8, G9 compare the receiver’s actual result with independently provisioned configuration. |
| `ClientSend`, `RequestReceived`, `SigVerified`, `ReplayRecorded`, `ServiceAccepted` | G1 relates signed input to an earlier send and distinct acceptance. G2 checks dispatch. An `Effect` is used only by the conditional G1 external-effect extension with A2. |
| `RunOpened`, `FactorCompleted`, `SessionCreated`, `SessionEnded` | G1, G3, G7 and G8 separate authentication, admission and termination. PI-O3 displacements are `SessionEnded` events with a reason. |
| `PendingCreated`, `ServerResponseSent`, `ResponseAcceptedAndConsumed` | G4 response origin and pending-state consumption. G3 distinguishes directions. |
| `AttemptReserved`, `EvaluationReleased`, `IndependentEvaluation`, `KE3Checked`, `AttemptSettled`, `BudgetReopened` | G5 and G6 distinguish evaluation, outcome and interval history. G1 uses successful completion. The recommended epoch is a witness annotation only. |
| `ChallengeIssued`, `LocalUV`, `TokenAuthorized`, `AssertionIssued`, `AssertionAccepted`, `ChallengeInvalidated` | G1 and G5 distinguish authenticator evidence, challenge acceptance and terminal rejection. A token authorization event applies only to supporting profiles. |
| `OobAuthorized`, `ChangeStarted`, `GenerationChange` | G7 checks the predecessor, grant or update session, single consumption, replacement and invalidation as one commit. G8 checks the target context. |
| `Lock`, `AdminUnlock`, `LockExpired`, `Block`, `ClientRevoked` | G5 and G7 use PI-O1 for administrator unlock where enabled. G7 uses block as a recovery precondition when present. A timed unlock is one `BudgetReopened` event scoped to the enabled PI-O1 branch. G1, G3, G7 and G8 use PI-O2 revocation only where enabled. No concrete threshold is required. |
| `Erase`, `TestSelected`, `Observation` | G3 records both endpoint erasures, matching roles, allowed disclosures and the complete observation history. G5 and G6 use relevant erasures. Test selection is an experiment annotation. |

**Consistency results.** A2 supplies G1 request uniqueness independently of policy. PI-5 already forbids generation changes by policy. PI-O1 makes the boundary explicit for unlocks and supplies reopening accounting. PI-F1 governs server challenges, A8 governs local retries. A5 expiry cannot stand in for A6a erasure. The twelve approved clauses have consumers in §Policy interface. The recommended instance in [WSCA-POLICY.md](WSCA-POLICY.md) preserves TM-1 to TM-3 outside the approval hash. P1 and P4 govern symbolic reopening. Only the example instance depends on the open P2 and P3 choices. The G1–G3 drafts below also depend on W1.3 fixing the event vocabulary. G5 accounting and any dependent probabilities need distinct statements. The policy-check report provides no general satisfiability result or computational bound.

**Where the recommended instance enters the review.** Each recommendation has a narrower scope than the corresponding goal.

| Recommendation | Interface check | Limit of the conclusion |
| --- | --- | --- |
| TM-1 · Recovery | G7, A3b, PI-5 and applicable PI-O1/PI-O2 distinguish unlock, replacement and a separate registration. | Only a permanently blocked predecessor qualifies for recovery. |
| TM-2 · Accounting | G5, PI-2–PI-4 and applicable PI-O1 count releases and reopenings in each interval. A8 is separate. | The candidate `N/K` formula is specific to this instance. P1–P4 concern the boundary cases. |
| TM-3 · Availability | G1 and G5 retain replay and charge effects under A2, PI-3 and PI-6. | A surviving charge carries no inference of delivery, fault or eventual service. |

**Pending.** Check the revised event interface and witnesses under W1.8. Check separate G5 disclosure cases and review all candidate ranges under W1.9. No specification gap closes by adopting a premise. Gap 2 remains the A1 assumption.

## Events — W1.3 draft for Peter’s review

### Trace and types

**Projection limits (9A, B3).** Require independent evidence of receipts, authority, events and actual writes, and executable witnesses for claimed scenarios. Keep unsupported branches open. Trace v1.1 does not represent `IndependentEvaluation`, `Lock`, `AdminUnlock`, `LockExpired`, `Block` or `ClientRevoked`. These stay in the vocabulary. Verify all six in v1.2 and reconcile the four race or expiry samples with additional receipt and rejection events before claiming coverage.

Each occurrence has `at:Index`, `id:Occurrence` and exactly one payload below. `id` is globally unique within a trace. A transition emits a finite set at one index. Endpoint and direction accompany each role-specific check through its local receipt. For example, `SigVerified` with `ok=true` is written as successful verification in the statements. Its pre-state precedes all its observations and its post-state includes the whole commit. Internal decisions in a commit may reference other observations in that commit, without creating an intermediate externally visible state. Equality of occurrence IDs, wire bytes, nonces and sessions are four different relations. W1.4 notation such as `ClientSend(i,q)` projects the occurrence at index `i`. Fields in a theorem can be suppressed only by projection or explicit existential quantification.

Use the distinct sorts in §Common domains and quantifiers. `?T` means an option with explicit absence. `[T]` is a finite list, `Set(T)` a finite set. Every field typed `Occurrence` references a specific local observation. Each remaining capitalized name is a distinct, equality-comparable sort unless a record or enumeration is given. Use opaque identifiers for participants, registrations, records, policies, authorizations, reservations, epochs, intervals, entries, grants, challenges, transcripts, terms and key references. Only counters and sizes use `Nat`. No scalar coercion across identifier sorts.

| Record | Fields in order |
| --- | --- |
| `Peer` | `ctx:Ctx, client:Client, server:Server, reg:Registration`. Record the locally resolved registration, including the registration lifetime. |
| `Subject` | `peer:Peer, slot:Slot, generation:Generation`. Slot agrees with the context and client of the peer. |
| `Binding` | `subject:Subject, run:Run, task:Task, purpose:Purpose, started:Time, expires:Time, transcript:Transcript, key:KeyRef`. Mechanism follows from the slot. |
| `Request` | `peer:Peer, csk:KeyRef, session:?Session, mode:Mode, type:TypeId, nonce:Nonce, data:Bytes, headerHash:Bytes, signingInput:Bytes, iat:Time`. The G1 tuple projects a present session and flattens the peer. Derive `iat` from the signed bytes. |
| `Response` | `peer:Peer, ssk:KeyRef, session:?Session, mode:Mode, nonce:Nonce, class:ResponseClass, data:Bytes, signingInput:Bytes, iat:Time`. Classes are service success and authenticated service error. Local request type is not an extra signed response field. |
| `Pending` | `entry:Entry, sent:Occurrence, peer:Peer, mode:Mode, session:?Session, nonce:Nonce, type:TypeId, expires:?Time`. Entry is a one-use local identity. |
| `Suite` | `role:KeyRole, alg:Algorithm, keyType:KeyType, curve:?Curve, enc:?Algorithm, derivation:?Profile`. Fields inapplicable to the role are absent. |
| `Charge` | `subject:Subject, interval:Interval, run:Run, source:Source, key:KeyRef, reservation:Reservation, epoch:?Epoch, expires:Time`. Sources include login, registration and update. Epoch belongs to a witness, not the general bound. |
| `Count` | `interval:Interval, charged:Nat, h:Nat`. Read the bound from the fixed policy. |
| `Target` | `ctx:Ctx, client:?Client, registration:?Registration, role:Role, slot:?Slot, generation:?Generation, object:ObjectRef`. Use the actual alias set from configuration when interpreting capability events. |

**Receive boundary.** A delivery supplies only the receiver, local route and actual bytes. It has no authenticated sender, sender occurrence ID, trusted mode, solution to a lookup or pending entry supplied by the network. The route is a lookup hint. Derive the local interpretation independently. Link an emission to a receipt in the proof, never by copying an origin annotation onto the receipt. The authenticated request and response records, recovered inputs and secret terms are private observations of the model. Only the wire and the outputs admitted by §Attacker and G3 enter the observer’s view.

### Transport, verification and dispatch

| Payload signature | Observation |
| --- | --- |
| `ConfigBound(endpoint:Endpoint, peer:Peer, version:Version, keys:Set(KeyRef), modes:ModeMap, suites:Set(Suite))` | Installed configuration. `ModeMap` is the partial service map in G2. Resolve a role against the version in force. |
| `TrustChecked(endpoint:Endpoint, contract:Contract, target:Target, evidence:Evidence, ok:Bool)` | Actual A3 input check. |
| `ClientSend(q:Request, header:Bytes, wire:Bytes)` | Client emission. Header is the encoded outer protected-header segment. |
| `RequestReceived(server:Server, route:Route, wire:Bytes)` | Server receipt, including malformed messages. This occurrence is `r` in G2. |
| `ServerResponseSent(request:Occurrence, a:Response, header:Bytes, wire:Bytes)` | Server emission. Request references the local request receipt. |
| `ResponseReceived(client:Client, route:Route, wire:Bytes)` | Distinct client receipt. A transport error alone never creates a protected response record. |
| `EnvelopeChecked(rx:Occurrence, version:Version, peer:?Peer, mode:?Mode, session:?Session, header:Bytes, ok:Bool)` | Local envelope validation. Use empty header bytes when parsing produced none. Direction follows the receipt. |
| `SigVerified(rx:Occurrence, peer:Peer, role:KeyRole, key:KeyRef, signingInput:Bytes, ok:Bool)` | Actual verification result. A false result records an attempted check only. |
| `SuiteChecked(rx:Occurrence, version:Version, role:KeyRole, actual:Suite, required:Suite, ok:Bool)` | One check per applicable role and received key. Missing or malformed inputs require rejection. |
| `ModeChecked(rx:Occurrence, ctx:Ctx, version:Version, type:TypeId, allowed:?Set(Mode), actual:Mode, ok:Bool)` | Independent configured lookup and actual mode. |
| `ReplayRecorded(rx:Occurrence, ctx:Ctx, client:Client, nonce:Nonce, iat:Time, now:Time)` | Successful atomic A2 insertion only. |
| `ServiceAccepted(rx:Occurrence, q:Request, task:?Task, now:Time)`, `Dispatch(rx:Occurrence, ctx:Ctx, handler:HandlerId)` | Local acceptance and actual dispatch. Record these independently. |
| `Rejected(rx:Occurrence, stage:Stage, reason:Reason)` | Terminal rejection of that receipt. The reason is internal unless disclosed. |
| `Effect(accept:Occurrence, operation:Operation, effect:EffectId)` | Optional external effect under the extra A2 commit contract only. |
| `PendingCreated(p:Pending)`, `ResponseAcceptedAndConsumed(rx:Occurrence, entry:Entry, a:Response, now:Time)` | Record client pending state at send, then response acceptance with its local atomic consumption. Record every actual acceptance even when its entry identifier does not resolve. Project the presented identifier independently of the pending store. Treat timeout and transport failure as client-local inputs with their observed timing and state effects. Network loss need not be observable by the client. |

### Authentication, accounting and change

| Payload signature | Observation |
| --- | --- |
| `RegistrationChallenge(peer:Peer, slot:Slot, run:Run, challenge:Challenge, expires:Time)`, `RegistrationVerified(rx:Occurrence, peer:Peer, slot:Slot, run:Run, challenge:Challenge, key:KeyRef, ok:Bool)` | FIDO2 registration or replacement before a new generation exists. Use the registration ceremony and G7 check rather than a fabricated active subject. Project the validated credential identifier, public key and proposed record from the verified ceremony, independently of the installed record. |
| `RunOpened(subject:Subject, run:Run, purpose:Purpose, task:Task, expires:Time)`, `FactorCompleted(subject:Subject, run:Run, task:Task, transcript:Transcript)` | Distinguish an open authentication run from successful server verification. |
| `SessionCreated(session:Session, binding:Binding)`, `SessionEnded(session:Session, reason:Reason, now:Time)` | Creation and terminal invalidation. An admission refusal creates no session. Link creation to the authenticated concluding request receipt and completed run. |
| `PolicyApplied(peer:Peer, action:Action, source:Occurrence, accepted:Bool, affected:Set(Session))` | Decision and affected sessions. For PI-O3 group the new session and all displaced endings at one index. |
| `AttemptReserved(charge:Charge, before:Count, after:Count)`, `EvaluationReleased(charge:Charge, output:Term)` | One charge identity and its associated release. Project every chargeable source. An explicitly independent evaluation uses `IndependentEvaluation(slot:Slot, run:Run, key:KeyRef, source:Source)` and requires a separate independence premise. |
| `KE3Checked(subject:Subject, run:Run, ok:Bool)`, `AttemptSettled(charge:Charge, outcome:Outcome, before:Count, after:Count)` | Terminal outcomes are success, failure, cancellation or expiry. Settlement alone cannot count as a second charge. Link each KE3 check, including failure, to its actual finalize receipt and reserved run. |
| `BudgetReopened(subject:Subject, cause:Reason, before:Count, after:Count)` | Applied increase in permitted budget within an interval. Optional unlock events reference this same commit. |
| `ChallengeIssued(subject:Subject, run:Run, challenge:Challenge, token:Token, expires:Time)`, `ChallengeInvalidated(challenge:Challenge, reason:Reason)` | PI-F1 applies to authentication challenges. Use `RegistrationChallenge` for the separate enrolment ceremony. Observe server time under A5 at issue, acceptance and invalidation. The challenge token is separate from local UV authority. |
| `LocalUV(device:Device, method:Method, window:Window, attempt:Attempt, outcome:Outcome)`, `TokenAuthorized(device:Device, token:Token, scope:Scope, expires:Time)` | Authenticator-local events. Include a token only for profiles using that authority. Observe the authority actually used for each assertion and the authenticator’s own clock at use. |
| `AssertionIssued(subject:Subject, challenge:Challenge, credential:KeyRef, input:Bytes, up:Bool, uv:Bool)`, `AssertionAccepted(rx:Occurrence, subject:Subject, run:Run, challenge:Challenge, credential:KeyRef, origin:Origin, rp:RpId, up:Bool, uv:Bool)` | Distinct authenticator output and server acceptance. Successful acceptance consumes the matching challenge under PI-F1. Link the accepted assertion to its verified input. Relating that input to honest issuance additionally requires the origin premises. |
| `OobAuthorized(slot:Slot, principal:Principal, reg:Registration, operation:ChangeKind, grant:Grant, expires:Time)` | External authorization with actual bindings. The full form is available only under A3b. |
| `ChangeClosed(peer:Peer, slot:Slot, run:Run, operation:ChangeKind, outcome:Outcome)` | A concluded failure, cancellation or expiry need not have an installation event. On success reference the same run as the commit. |
| `ChangeStarted(peer:Peer, slot:Slot, run:Run, operation:ChangeKind, expected:?Generation, authority:?Authority)` | Operation is first enrolment, update or recovery. Authority may arrive at finalization. |
| `GenerationChange(peer:Peer, slot:Slot, run:Run, operation:ChangeKind, old:?Generation, new:Generation, record:RecordId, authority:Authority)` | One installation commit. `Authority` is a tagged grant or update session. Establish consumption and invalidation from the state transition. Link the commit to its concluding receipt and observe the actual installation separately. |

**Independent evidence for decisions.** Keep the payload signatures fixed. Project the causal request receipt of each `KE3Checked`, `SessionCreated` and `GenerationChange` from the handler invocation or its retained continuation, keyed by decision occurrence. Require exactly one local `RequestReceived` with that provenance, at or before the decision. For success require the authenticated final input, receiver, context, registration, slot, run and applicable generation to agree with the verified exchanges. In an OPAQUE login the successful KE3 check and resulting creation share that receipt. Several observations may share one index. Neither a coincident timestamp nor equal identifiers establish causation. An absent or ambiguous required link fails the check. Keep the decision in the quantified set.

Project actual lookups, validated fields, credential writes and pre/post state from the executing transition independently of the goal verdict. The trusted configuration in force supplies the expected roles and constraints. A check’s claimed result cannot supply its own evidence.

**G6 observations.** Project the scoped key, aliases, role, input reference and actual released result of each device operation from the provider history. For agreement, require the matching 1FA call independently of channel derivability. For DE-PWD, link each result to the prior inventory or the actual `DepwdOp`. Coverage of the provider history by the typed witnesses and replay is an open obligation.

**Optional projections.** Only enable the following events when the feature exists. They add no threshold or lock requirement to a core theorem. A permanent-block recovery branch requires a blocking feature. A generic blocked predecessor may instead be an authenticated initial state. The projection for blocking is a proposed witness interface, not a new numbered PI obligation.

| Layer | Signature and consumer |
| --- | --- |
| PI-O1 where temporary locks and unlocks exist | `Lock(subject:Subject, lock:LockId, until:?Time)`, `AdminUnlock(subject:Subject, lock:LockId, authorization:Authorization)`, `LockExpired(subject:Subject, lock:LockId, now:Time)`. G5 and G7 project these. For OPAQUE count a successful lift once via `BudgetReopened`. |
| Optional permanent-block policy | `Block(subject:Subject, reason:Reason)`. Optional G5 witness and G7 recovery only. PI-O1 prevents an unlock from lifting it. |
| PI-O2 | `ClientRevoked(peer:Peer, authorization:Authorization)`. G1, G3, G7 and G8 project it only in this branch. |
| PI-O3 | `PolicyApplied` with admission action and `SessionEnded` with displacement reason. Only the G1, G3, G7 and G8 branches using PI-O3 project the reason. |

### Exposure, erasure and observations

Use the following typed spellings for the event families in §Corruption. A time-limited permission has `valid:IntervalOfTime`, distinct from a budget interval. Snapshot and exposure contents are finite sets of named terms or capabilities. A scope names the permitted interface, key and operation domain. Exposure of a term is different from receiving a reference to it.

| Payload signatures | Consumer |
| --- | --- |
| `LongTermExposure(endpoint:Endpoint, target:Target, keys:Set(KeyRef), exposed:Set(Term))` | Projection of an explicitly permitted later disclosure in G3f. Distinguish acquired bytes from new operation capabilities. Use `SignAccess` for permission alone and retain the original compromise event when applicable. |
| `ExtractDevice(target:Target, key:KeyRef)`, `SignAccess(target:Target, key:KeyRef, scope:Scope, valid:IntervalOfTime)` | G1, G3, G5–G7 according to key role. |
| `UVOp(target:Target, device:Device, scope:Scope, result:Outcome)`, `DepwdOp(target:Target, key:KeyRef, inputRef:TermRef, result:ResultClass)` | G1, G3, G5, G6. Distinguish an allowed call, a failed call and an available result. |
| `LeakFactor(target:Target, kind:FactorKind)`, `DBLeak(ctx:Ctx, snapshot:Set(Term))`, `ServerControl(ctx:Ctx, scope:Scope)` | Classify the snapshot by its contents under §Corruption. Check applicable keys across aliases. G5p stops for each class. G6 uses the combined case. G3, G7 and honest-receiver premises apply by scope. |
| `RevealSession(session:Session, endpoint:Endpoint, exposed:Set(Term))`, `OobCompromise(target:Target, power:Scope)`, `AdminCompromise(target:Target, role:Role, scope:Scope)` | G3 and relevant G1, G4–G7 premises. |
| `ClientControl(target:Target, scope:Scope)`, `TrustLoss(ctx:Ctx, component:Contract, scope:Scope)` | §Timing cutoffs for each dependent goal. |
| `Erase(endpoint:Endpoint, object:ObjectRef, material:MaterialClass, key:?KeyRef)` | G3, G5 and G6. Identify the affected envelope, run or session and material separately at both endpoints. |
| `TestSelected(test:TestId, peer:Peer, direction:Direction, mode:Mode, session:?Session, left:Bytes, right:Bytes, observer:Observer, schedule:Schedule)`, `TestBound(test:TestId, send:Occurrence)`, `Observation(observer:Observer, source:Occurrence, value:Term)` | G3p experiment annotations. Bind the test to the exact challenged emission, including when several messages share one session. Keep the bit and hidden choice private. G3s uses only the observation projection. |

## Goals — W1.4 draft for Peter’s review

**W1.9 candidates.** Only the specified G1–G3 slice is targeted by the W3.2 and W3.3 comparison. No theorem, protocol amendment or W1.9 approval is asserted. The provisional W1.3 signatures appear in §Events. Here `j` names a commit position and each occurrence at that position has a separate identity, even where suppressed in notation. W1.5 owns complete traceability. The draft reference is `draft-santesson-r2ps.md` at `fc13cd4`. W1.1 reuse report §§1–5 and its adoption summary supply statement patterns. The variant below records the extra checks required by each branch.

**Evidence boundary.** Use the L1 theorems only with their stated premises. The evidence inventory is `fdbc5e2:proofs/report/certification/2026-12-13-provisional-all.md`. A successful build, byte example or witness does not establish a general claim. Each extension beyond the indicated evidence remains open. Any change to a relied-on interface, clause or profile requires a fresh review of its dependents.

### Common domains and quantifiers

For each goal, fix an explicit variant `V`, an authenticated configuration `Γ`, applicable trust contracts, and a resource bound where computational. Quantify over **every** WSCA policy `P` meeting the interface for enabled mechanisms and features and over every admissible adversary `A`. Direct dependencies are in §Policy interface. A specialized witness does not restrict `P`. Symbolic claims range over every finite, reachable, interleaved trace `τ` of this variant with the §Attacker network, registered insiders, controlled other contexts and the adaptive events of §Timing. No fairness, delivery or TLS premise. Quantify only over typed inputs to a handler after explicit parsing, but include malformed receptions in the transition system and require rejection before service dispatch. An event predicate observes what happened. It does not include its proposed security conclusion by definition.

| Type | Interpretation and equality |
| --- | --- |
| `Index`, `Occurrence` | Logical commit order and unique event within the trace. Write `i < j` for strict precedence. Several observations of one commit share an index. |
| `Ctx`, `Client`, `Server`, `Registration`, `KeyRef` | Distinct sorts. Registration binds a client and its context to authenticated peer and key roles. A key reference includes role and registration scope. Resolve actual shared material separately for exposure. |
| `Mode`, `Mechanism`, `Direction` | `1FA` or `2FA`, OPAQUE or FIDO2, request or response. A protected error has response direction and an explicit class. |
| `Slot`, `Generation`, `Run`, `Session` | Slot as in §State. Generation scoped by slot. Run identity persists across phases. Lookup also checks role, slot, generation, protocol, phase, purpose and expiry. Session reference includes context and session identifier with immutable creation record. `Option(Session)` is absent in 1FA. |
| `TypeId`, `Task`, `Nonce`, `Bytes`, `Time` | Exact service identifier, agreed scope or unrestricted marker, replay nonce, octet string and server time under A5. `rid = (context, client_id, nonce)` is a replay key, not a global event identity. |

**V1 · Comparison scope (1A).** Use authenticated context and CSK binding, a unique parse including nested `data`, enforced role suites, and one live OPAQUE continuation per client and context matched across phases under PLAN §5.4. Use the same signed and protected fields on both proof platforms. Reject overlapping starts. Keep an abstract authenticated key exchange with explicit server confirmation and distinguish registration inputs. For the provisional slice omit registration evaluation and assume an already authorized current generation. The full model must cover gap 13 via separate keys or enforcement of PI-2. The slice includes 1FA wrapping in both directions, 1FA OPAQUE session creation and one 2FA service. Record when a theorem is only for that slice. The configurable general targets below also cover FIDO2 where the selected profile supplies the needed transcript and key guarantees. No provisional choice disposes of a gap.

### G1 · Server agreement

**Type and endpoints.** Injective trace correspondence for a 2FA service request accepted by an honest WSCA. Quantify over every target registration, eligible service type, authenticated client signing key, factor session and occurrence. The network learns the wire representation. Signing inputs and decrypted fields in events are proof annotations, never additional public observations.

Let `q` consist of `context:Ctx`, `client:Client`, `server:Server`, `registration:Registration`, `csk:KeyRef`, `session:Session`, `mode:Mode`, `type:TypeId`, `nonce:Nonce`, `data:Bytes`, `headerHash:Bytes` and `signingInput:Bytes`. Compare the exact JWS signing input, including its protected header and payload encodings. Interpret `data` as the authenticated member’s bytes under a unique parse, related to the actual handler value. A symbolic projection retains their unambiguous representation. The CSK signs the request members including `type`, `nonce`, `data` and `jwe_hash`. The latter is SHA-256 over the ASCII encoded protected-header segment of the received compact JWE, before the first period. It covers neither IV nor ciphertext. Derive peer, signing authority, registration, mode and session from verified configuration, key selection, envelope and session processing. Do not equate ECDSA signature byte strings.

For the comparison, use `ClientSend(i,q)` at honest emission and `ServiceAccepted(j,q)` when the receiver commits acceptance. Observe `RequestReceived` independently of validation. Obtain `q` on each side from its own local state and wire interpretation. Attach `SessionCreated` to the factor run and its session record, with effective task, expiry and immutable key reference. The proof must relate the sender’s session record to the receiver’s record. A successful signature check is not a send event.

**Statement G1a.** Let `Acc` be the set of actual `ServiceAccepted(j,q)` occurrences at the honest target with 2FA and the origin premises below. There exists an injective map `f : Acc → ClientSend occurrences`. For every `a ∈ Acc`, `f(a) = ClientSend(i,q')` is an honest send with `i < j` and equality in every component of `q`. The witnesses map acceptance occurrences to send occurrences, so repeated services may use the same factor session. Require evidence of `SigVerified` under the scoped CSK on that input and a matching recomputed header digest before or at acceptance.

**Statement G1b.** For every honest 2FA acceptance, even when client origin is outside G1a, require an earlier `SessionCreated` for the same context, registration, slot, generation and session. A successful `FactorCompleted` for that run and mechanism precedes creation or is part of the same commit. For OPAQUE this requires verified KE3 for the live run. For FIDO2 require a verified assertion under the registered credential with the required challenge, origin, RP, type, UP and UV checks and PI-F1. Require that the session and registration are still live, the generation is current, the service is allowed by its task and mode, and server time is strictly before expiry at acceptance. For the same receipt and signed input, require successful signature, digest and time-window checks and a unique successful A2 insertion of `rid` before execution. If acceptance is deferred, recheck all conditions required then under PI-1. Distinct acceptances cannot use the same authenticated request twice. Prove this from the inclusive timestamp window, retained replay entry and linkage of that entry to a single acceptance. Do not claim global nonce uniqueness after the window or at-most-once external effects without the extra contract.

**Conditions.** G1a requires a trusted registration and signing path. Through WSCA acceptance exclude extraction of the target CSK and any attacker signing access under that key, including equivalent authority through any alias. Do not assume a send to define this cutoff. A later compromise leaves an earlier correspondence intact. G1b checks server evidence even for an insider. The target WSCA must execute the specified checks with A2, A3a, A5, A7a, A9 as applicable and A3d only for a claimed compliance check. PI-1, PI-5, PI-6, PI-7, FIDO2 PI-F1 and applicable PI-O2/PI-O3 apply directly. No inference of human approval, undisclosed PIN or a fresh UV action per service. Computational transfer tracks C1–C4 plus C5 or C6, with separate freshness, binding, forgery and establishment obligations under A10. No blanket perfect-cryptography premise.

**References and reachability.** Draft *Protection modes and sessions* L186–195, *Outer JWE object* L200–245, *Inner JWS object* L248–278, *create_session* L386–412, OPAQUE L478–489 and FIDO2 L516–598. Gaps 1, 9, 10 and relevant branches of 4–7, 11, 12 and 14 remain conditional. W1.7 should exhibit interleaved successful sessions and two distinct service sends under a reusable task with distinct accepted occurrences.

**L1 scope (4A).** Bind the verified CSK and `client_id` to the 2FA session owner in the selected context (gap 1). FIDO2 relies on authenticated agreement (`fi-ka`), a credential distinct from the CSK, full assertion verification and atomic single-use challenges (23A, pending Stefan). The platform and authenticator-managed CSK profiles are separate. The managed byte example needs independent records of three extension calls.

`sp-g1a-agreement-slice` and `sp-g1a-injective-slice` cover protected OPAQUE sends. `sp-g1b-slice` assumes the receiver executes the checks by construction. It has no exposure cutoff. It relies on server integrity, A3a, A2, A5 and A7a. The G1a premise is key-wide under `sp-target` and `sp-protected`. `fp-g1a`, `fp-injective` and `fp-g1b-fido2` cover the FIDO2 projections. General concurrent ceremonies and repeated service cycles beyond these projections remain open.

### G2 · Mode enforcement

**Type and endpoints.** Universal receiver safety predicate at the honest WSCA for both modes. Parameterize by context `c`, independent authenticated map `M(c,t) : Option(Set(Mode))` from A3a, received request occurrence `r`, dispatch occurrence `j`, actual handler `handler`, service `t` and actual mode `m`. Use the configuration applicable at each dispatch and acceptance. Service handlers are distinct from transport, parsing and error paths.

**Statement.** Use `r:Occurrence`, `j:Index` and a trusted `Handler(c,t)` lookup, separate from the dispatch trace. For every `Dispatch(j,r,c,handler)`, there is a unique authenticated interpretation of `r` yielding service `t` and verified envelope mode `m`. Both lookups must be defined, with `handler = Handler(c,t)` and `m ∈ M(c,t)`. A successful `ModeChecked` for that same input, context and map precedes or accompanies dispatch. A 2FA mode also requires a live session under §State. An unknown service, undefined or empty allowed set, ambiguous parse, failed protection check or disallowed mode admits neither service dispatch nor `ServiceAccepted`. In particular a 2FA-only service cannot be dispatched in 1FA. An allowed mode imposes no duty to accept. Do not infer the required mode from the mode that happened to be received.

For each `ServiceAccepted` require the same unique interpretation and a successful mode decision under the authenticated map applicable at acceptance. Reject duplicate JSON member names at every depth. If the decisions are separate, revalidate the applicable permissions at each.

**Conditions.** All senders may be controlled and possess valid credentials or keys. Require honest processing and trust in the applicable map through dispatch and acceptance. PI-1 is the direct policy dependency. Invoke A5 and A7a for live session checks, A3d only for a separately claimed compliance condition and A10 for transfer. This is a local check, with no premise that the sender is honest and no independent cryptographic origin conclusion. An unknown type may still elicit a protocol error.

**References and reachability.** Draft L186–195, L216–245, L248–278, `create_session` L386–388 and `2fa_registration` L414–416 (1FA), `2fa_update` L443–445 (2FA), service registry L755–768. Gap 9 concerns unique interpretation. Gap 3 concerns update task extent. Require a permitted dispatch in each mode and explicit non-dispatch for an unknown type and for a forbidden mode. For the slice, use the configured 2FA service and 1FA session creation.

**L1 scope (5A).** `sp-g2-slice` covers the modelled dispatch. Linking every actual dispatch and acceptance to the correct version of the trusted mode map and a unique parse remains open.

### G3 · Confidentiality

**Type and endpoints.** G3s is a symbolic non-derivability invariant. G3p is a separate computational privacy game. G3f specifies the later-compromise branches of each. Quantify independently over honest client-to-WSCA requests and WSCA-to-client responses, including 1FA responses. Use the common domains, policy quantifier and §Timing. Each instance declares its own target and exposure schedule. A client seeing its intended response is not a confidentiality violation.

**Parameters fixed by the claim.** Select `direction:Direction`, `mode:Mode`, `mechanism:Option(Mechanism)`, `context:Ctx`, target registration, peer identities, run and session if present, request occurrence, message class, endpoint pair, protected term or service payload, suite map and key lineage. Specify an observer `O`, a disclosure function `L`, query domain `Q`, allowed corruption histories `F` and a horizon. Identify the authorized recipients separately from `O`. Parameters also include the security parameter, time, users, contexts, keys, message lengths, lifetime and query counts for G3p. Treat externally observable choices as outputs, never as trusted assertions made by the policy.

**G3-D · Base disclosure schedule (6A).** Give the network observer the public setup, its own inputs and permitted role outputs. Enumerate permitted metadata independently of the policy: endpoints, direction, public protocol and algorithm identifiers, encoded outer headers including exposed identifiers and public ephemeral values, message lengths, and the prescribed public framing and phase schedule of the chosen service. Explicitly classify exposed transport status and public error classes per branch. Keep IVs, ciphertexts, tags, presence or absence of responses, visible errors, extra exchanges and future visible effects in the actual view. Observing a difference is not permission to disclose it. Inner fields remain private unless independently public or expressly permitted. For any service with additional intended disclosures, specify their exact function, recipients and timing in a separate weaker claim. No branch claims metadata privacy or implementation side-channel protection.

**Eligibility.** Choose an honest protected exchange and branch using the same public setup and service semantics in the compared executions. For G3s a target is a fresh secret key or designated private service term absent from initial public inputs. For G3p choose two distinct, well-formed, equal-octet-length alternatives for the same service and direction, with identical allowed disclosures and the same public framing. Keep peer, class, task, public context, length constraints and admissible prehistory fixed. For responses use a matching request and a service relation that admits both replies. Generate and protect the **whole** corresponding honest message in each world, including its signature and dependent fields. Neither a challenge byte string nor a test secret may be explicitly exported to the observer by the service contract. Define restrictions from contracts, query identities, role and history, never from whether the observer succeeds, sees a different policy decision or learns the secret. W1.7 must exhibit reachable, distinct eligible pairs for each promised branch.

**G3s.** For every admitted trace, every observation index `i` from target creation through the horizon and each eligible `x` in the specified key or private-data sort, require `x ∉ Derive(View(O,τ,≤i))`. The view accumulates public values, observations, permitted outputs, prior knowledge and all disclosures to date. A proof annotation adds no knowledge. Erasure never subtracts knowledge. Key cases distinguish the 1FA CEK, the established 2FA key and a separately derived CEK where used. Include the service-data case independently. Do not equate secrecy of a term with concealment of every predicate of that term.

**G3p.** For every bounded interactive observer, run `Exp(b)` with hidden choice `b ∈ {0,1}` at one eligible `TestSelected`. The observer supplies an admissible pair after the allowed prefix. Execute the honest send with alternative `b`, then permit continued interleaved interaction under the same policy and query rules. Observations include the whole wire view, permitted role results, induced policy behaviour and all later outputs through the horizon. Require

`|Pr[Exp(1) outputs 1] − Pr[Exp(0) outputs 1]| ≤ ε_G3(V, profile, resources)`.

Use `b:Bit`, `Exp(b):Distribution(Bit)`, `L:History → DisclosureSequence` and an interactive observer returning one bit. A history includes query and observation order. Define allowed queries from the observer’s public prefix and declared bounds. The probabilities include endpoint, policy, environment and observer randomness. Require a negligible bound in the asymptotic formulation under explicit primitive assumptions, or an explicit concrete bound at stated resources. No bound is claimed here. Account separately for setup and establishment deviations, signing or envelope integrity where used, KDF and encryption privacy, identifier and hash collisions, and per-key IV collisions across both directions. Each term needs its own game or event and reduction loss. A10 requires preservation of both experiments, the observation schedule and leakage. A symbolic secrecy proof alone cannot discharge this inequality.

**Admissible interaction.** Permit normal protocol delivery, delay, duplicate delivery, concurrent sends, other registrations, valid insider operations, protected error responses and unrelated session disclosures. The target and matching keys remain ineligible for direct reveal at both endpoints, including through aliases and before test selection. No direct plaintext-return query for the challenge or its matching secret state. Normal receiver processing of the challenge and visible outcomes remain in the experiment. Keep legitimate derivation queries and profile-permitted device outputs in the view. Declare the available operations and their scopes before the test. Enforce restrictions symmetrically at the interface, without discarding histories on the basis of a private outcome. An operation that supplies the protected secret directly is a distinct exposure branch. Conditional secret release through ordinary protocol or policy behaviour is a proof obligation, not a way to declare a test ineligible.

**G3f · Exposure schedule.** A matched pair agrees on the authenticated roles, context, registration, mode, direction, key establishment transcript and session where applicable. In 1FA pair the particular envelope send and processing under the selected recipient key. Ordinary confidentiality includes a message still in transit. A later-compromise branch needs successful matching, completion and the relevant distinct A6a and A6b erasure events at both endpoints before exposure. Include any final response, local abandonment or timeout in the erasure history. End-of-session at the WSCA alone is insufficient. Model disclosed retained state as actually held. A post-completion service plaintext deliberately retained by the application is outside a channel-only claim against disclosure of that copy. Keep protocol retention and PI-8 effects in scope.

| Branch | Eligible later exposure and boundary |
| --- | --- |
| 1FA request | Permit later exposure of unrelated keys and sender signing material after erasure, subject to key separation. Keep the WSCA recipient’s static agreement key and equivalent computation protected for the full horizon. No forward secrecy against its later compromise. |
| 1FA response | Apply the same rule to the client CAK as recipient. Include the actual DE-PWD device interface where applicable. For a shared key, require the G6 separation evidence under gap 8b. No forward secrecy against later exposure of that CAK or equivalent agreement authority. |
| OPAQUE 2FA, each direction | Use a separate post-erasure branch for later disclosure of the named long-term AKE keys and registration database, only to the extent guaranteed by the selected C5 profile and reduction. No matching session reveal or pre-completion target control. A profile without the required guarantee supports only the ordinary branch. |
| FIDO2 2FA, each direction | Conditional on authenticated ephemeral agreement, transcript binding and erasure under C4 and C6. Name the long-term signing keys exposed after both erasures. No additional key-agreement claim follows from assertion verification alone. Without a selected agreement profile, defer this branch. |

**G3-F · Ordinary secrecy first (7A).** For every matching, honest OPAQUE establishment in V1 and each later index within the ordinary admissible prefix, require that the established session key is absent from the symbolic deduction closure at that index. Retain wrapping in both modes. Model a separately derived CEK as a distinct term under PLAN §7.3. Never use the OPAQUE export key for wrapping. Keep both 1FA directions, service payload secrecy, computational privacy and the later-compromise extensions as explicit separate targets. Passing the slice establishes none of the omitted cases.

**Dependencies.** Direct policy layers are PI-1, PI-7 and PI-8, plus PI-O2 and PI-O3 when invoked. State the observer and permitted disclosures for every claimed variant. Rely on A3a for trusted keys and profiles, A5 and A7a for deadline and state effects, A7b for branches using client pending state, A6a and A6b for erasure, A9 for selected protected interfaces and A10 for correspondence. Invoke C1–C4 as applicable plus C5 for OPAQUE or C6 for FIDO2. The OPAQUE idealization must list permitted evaluation interfaces, effective factor assumptions and the treatment of successful guessing. In a symbolic model without a probability measure, state the honest matching-establishment premise explicitly and report any idealized factor interface. In the computational claim account for successful guessing in the bound. Any necessary guessing term is an explicit dependency on G5 with A1 and PI-2–PI-4, or on local FIDO2 G5 with A8 and PI-F1, rather than a free assumption of success probability zero. Do not exclude a history merely because authentication succeeded.

**References.** PLAN §§2, 4.1–4.3, 5.2–5.6 and 8. Draft *Outer JWE object* L200–245, *Inner JWS object* and response formats L248–304, session establishment L317–349 and L386–412, OPAQUE L469–510, FIDO2 L516–598 and DE-PWD L685–710. Gaps 1, 4–7, 8a, 8b and 9–14 apply according to the selected binding, mechanism, parsing, response and evaluation variants. A protected error requires a specified authenticated encoding. No transport error is treated as an authenticated service response.

**L1 scope.** `mi-g3s`, `mi-fi-g3s` and `sp-g3s-private-data-slice` cover their selected symbolic targets. FIDO2 requires authenticated `fi-ka` agreement. The length-prefixed transcript with scoped identifiers and distinct absent and empty tasks is only the 24A L3 reference profile. `cp-g3f` and `mi-late-cek` cover limited later exposure or retirement. Full observation histories, FIDO2 later exposure, actual erasure, byte-level secrecy and G3p remain open.

### G4 · Response authentication

**Type and endpoints.** Non-injective peer correspondence plus local uniqueness for an honest client. Quantify first over every actual `ResponseAcceptedAndConsumed(rx,entry,a,now)` at `j`, for arbitrary entry identifier, response and client receipt. Include successful service responses and authenticated service errors in both modes. Keep `rx` distinct from the server’s request receipt and from the client’s earlier send. No pending record is presumed.

**G4a · Local acceptance.** There must exist exactly one eligible `p:Pending` in the client’s pre-state for this response, with `p.entry = entry` and an earlier `PendingCreated(p)` tied to the client’s `ClientSend`. Match the scoped peer, SSK role, context, registration, nonce, mode and applicable session. Validate the response class and schema under the pending service. Require the validated envelope, authenticated response header, matching mode and server signature for this receipt. Consume the entry in the accepting transition. Two acceptances cannot consume the same entry. A missing, ambiguous, expired or previously consumed entry cannot support acceptance. In the update branch respect the single final response allowance in §Erasure. Use the client’s actual local pending-state disposition at acceptance. The `now` field of that observation is local time and never evidence for A5.

**G4b · Origin.** Under the peer-origin conditions there is an earlier `ServerResponseSent(request,a',header,wire)` with equal signed input, authenticated contents and response class, and matching verified peer, mode and session. Resolve the service from the pending request. At `fc13cd4` the response does not sign a request-only `type` or `jwe_hash`. A historical nonce match alone cannot identify a request across reuse. Only under an unambiguous authenticated request binding or separately justified nonce uniqueness across all admissible delayed deliveries together with request provenance, additionally require the server’s referenced receipt to correspond to the same request as the pending send (gap 8a). Without that premise retain the local G4a and signed-content origin subclaim, with no assertion of unique historical request identity. No injection to distinct server sends is claimed.

**Conditions and observations.** Use PI-1, A3a and A7b. A5 applies to server decisions only. Require honest client processing through acceptance for G4a. G4b additionally requires an honest peer and protected SSK authority through acceptance. Permit concurrent unrelated requests, controlled peers elsewhere and later disclosure. C1–C4 apply to the relevant encodings, key and envelope, C5 or C6 to any claimed establishment and A9/A10 to protected operations and transfer. Internal response contents are ghost observations. An HTTP error without R2PS protection gives no peer evidence. Draft L200–278, L292–304 and L386–412. Gaps 8a, 9 and 14 affect binding, parsing and error coverage. Gap 3 affects the update branch. Supply timeout and transport outcomes locally. Model loss as withheld delivery. They cannot establish a protected receipt or peer origin. A later delivery remains a distinct receipt subject to G4a.

**L1 scope (11A).** Authenticate the response header and check mode. Give `jwe_hash` no credit for per-message 2FA binding. A2 supplies request freshness. `ra-g4a` and `ra-g4b-origin` address local acceptance and signed origin separately. The S384 delivery extension covers one outstanding exchange and needs independent server emission evidence for origin. General queues and historical request identity without the stated binding remain outside that result.

### G5 · Bounded authentication attempts

**Type and observer.** Separate server accounting safety from conditional probability and local authenticator claims. Quantify over one `s:Subject`, its applicable authentication interface and interleaved histories through a finite horizon. Authorization for the test is a fixed experiment label for the run, independent of whether the server accepts it. An unauthorized success means the first successful factor completion in a run without that authorization. It is independent of subsequent admission. Count its supporting evaluations. Do not equate protocol acceptance with human consent.

**G5o · OPAQUE accounting.** For each interval `I:Interval` in the generation and prefix `u`, let `c(I,u)` count distinct committed reservation charges and `h(I,u)` count applied budget reopenings in that interval. Let `r(I,u)` count distinct covered evaluation results released against those charges. Count distinct pairs of charge identity and released output. Retransmission of the same pair counts once. Equal outputs on distinct charges count separately. Prohibit a second distinct output against one charge. Attribute by charging interval even if settlement is later. Require an injective association from releases to prior or atomically committed charges for the correct key and subject. Independently keyed releases need an explicit independence result. Admit no uncharged release under the installed key, including other service interfaces.

For every prefix require `r(I,u) ≤ c(I,u) ≤ B(h(I,u))` with a finite policy-specified bound. The first interval starts at installation. Successful OPAQUE authentication closes the old interval and starts the next exactly once. Reopening preserves charges and the interval. Use PI-3 on released outputs. For any proposed pre-release cancellation rule, preserve the cumulative charged count of PI-4. Settlement, admission refusal and repeated delivery cannot create another interval. State the accounting invariant throughout all intervals, including concurrent commits, before applying a probability cutoff.

**Reopening (13A–15A).** Before an automatic or administrative reopening, check the resulting charged total against `B(h+1)`. Count each applied unlock once. Closing an attempt without restoring budget leaves `h` unchanged. The general claim uses only applicable clauses of the twelve-clause policy interface. No concrete N/K scheduler is assumed.

**G5p · Conditional probability target, parameters open.** Fix `H:Nat` before the experiment. Require `h ≤ H` in each measured interval, or stop before the first excess reopening and account separately for crossing that boundary. Put `Q(H) = max {B(i) : 0 ≤ i ≤ H}`. Use `B(H)` only for nondecreasing `B`. For at most `J` measured intervals the total cap is `q = J × Q(H)`, or the sum of their individual caps. Count the initial and unfinished intervals once each. Stop at first unauthorized success, replacement, end of the declared horizon or loss of the specified secret premise. Include the event reaching each applicable success cutoff. Earlier relevant observations must be in the initial information model or the measured history.

For a fixed initial view `v`, let `Mass(v,q)` be the sum of the largest at most `q` point masses in the conditional distribution of the factor. Require the probability of unauthorized success in scope to be at most `min(1, E_v[Mass(v,q)] + ε_G5)` under the C5 ideal-information contract and the stated computational deviation. For uniform support of size `M > 0` independent of the view the mass is `min(1,q/M)`. Require an explicit reduction bounding additional information and establishment deviations. If the view receives independent factor information later, name the extra term or restrict the branch. No bound independent of `J` or across distinct slots is inferred. The accounting result remains separate.

**G5p disclosure timing (C).** In addition to the stopping conditions above, end the claim at the earliest of knowledge-factor disclosure, credential-record disclosure alone, exposure of the applicable OPRF seed or key, any uncharged evaluation under the installed key, or server control. Apply these conditions also to combined disclosures. Record each disclosure and server control as a logical commit separate from any success. If an unauthorized success shares a logical commit with an uncharged evaluation under the installed key, include that success in the probability target. Its coverage still requires proof, and G5o still requires a charge for that evaluation. Exposure of the server AKE key alone affects the applicable G1 and G3 premises and does not by itself end G5p. Loss of the DE-PWD device key alone also leaves this cutoff unchanged.

Continuing after records-only disclosure would require a separate contract C5r and proof that the disclosed records give no additional password test beyond accounted evaluations. This strengthening is deferred. The cutoff implies no finding that records alone enable offline guessing. G5o continues while server integrity holds. Ending G5p cannot excuse a missing charge under G5o.

**G5f · FIDO2.** For each `device:Device`, `method:Method` and `window:Window`, A8 supplies its retry limit `R`, reset and recovery conditions, and any claimed bound `U(method,window)` on unauthorized local verification. Count actual `LocalUV` attempts, including those without a server request. Require at most `R` attempts in the stated window under that external contract. Identify any permitted reuse of prior local authorization and count it as such. For each honest `AssertionIssued` requiring UV, identify the supporting successful `LocalUV` occurrence for that device and ceremony, or the actual `TokenAuthorized` occurrence and its supporting verification. Verify the method, device, permitted scope, credential and use conditions against independent authenticator state. For reuse, require live authority on the authenticator’s clock at use and record each use. A UV flag alone supplies no link. Separately require each `AssertionAccepted` to match the verified assertion, subject, run and live challenge, with at-most-once consumption under PI-F1. Use A5 server time for challenge expiry. Reject at or after the deadline, even before cleanup. Expiry invalidation requires a server observation at or after the deadline. Failure can invalidate earlier. Under A8 and C6 the corresponding unauthorized assertion probability is bounded by the stated local bound plus the declared binding and cryptographic deviation, capped at one, only for branches with no independent authorized token already usable. State separate window composition or a union bound for several windows. With no A8 probability premise claim only challenge handling and the declared retry constraint. No OPAQUE budget, generic biometric rate or fresh UV per service is inferred.

**Dependencies.** OPAQUE uses PI-1, PI-5, PI-6, PI-2–PI-4 and PI-O1 where offered, A1–A5 as applicable, A7a, C5 and C1–C4 on the authentication path. FIDO2 uses PI-1, PI-6, PI-F1, A3a, A5, A7a, A8, A9 and C1–C3/C6 as applicable. A6a/b govern residual material and A10 governs transfer. Preserve server integrity and trusted local gates over the measured windows. Permit possession or CSK access separately from the protected second factor. Draft L386–434, L469–510, L516–569 and L641–651. Gaps 2, 4–6, 11–13 and PLAN §§5.3, 5.6, 7.4 delimit these branches. P2 and P3 concern only the example policy.

**L1 scope (13A, 16A).** `oa-g5o-at` covers a fixed subject and generation, valid initial ledger, serialized attempts and complete evaluation observations. Registration and update evaluations require independent keys or a charge under PI-2. The per-run identifier variant (18a, pending Stefan) remains open. The existing model combines records and OPRF material. Separate exposure cases and the link from execution to the conditional Lean G5p bound remain open.

`fi-g5f-server` and `fi-consumption` cover server checks under PI-F1. Require separate credential and request-signing keys, full assertion checks and atomic challenge consumption or invalidation on bound failure (23A, pending Stefan). Local bounds need independent A8 evidence. Complete expiry observations and local assurance remain open.

### G6 · Device protection after database disclosure

**Type and scope.** Conditional information bound for an honestly installed OPAQUE generation using the declared DE-PWD device interface. Fix `s:Subject`, key reference and alias set, derivation profile, `d:Index` for a passive `DBLeak` covering that generation, `u ≥ d`, and the observer’s declared initial information. Use the combined snapshot of records and scoped OPRF material in §Corruption. A database event does not imply server control or access to the CAK.

**Role-separation contract (17).** For the target device, a derivable DE-PWD effective value must be a permitted prior output or covered by an actual DE-PWD device operation with that result. A derivable 1FA channel value requires an actual matching key-agreement operation. Private role keys and secret intermediates remain non-exportable. Inventory every alias, retained equivalent and prior output. The proof observes actual calls and permitted results independently of derivability.

**G6a · Symbolic target.** Let `D(s,u)` be the set of distinct effective-input references covered by the explicitly declared prior information and device-interface outputs released to the observer through `u`. Define membership from the input/output contract and actual events, independently of the observer’s deduction closure. Include equivalent information from all aliases and prior retained outputs. Each device method has an explicit per-call coverage bound. Let `Known(s,u)` be the effective inputs for this derivation actually derivable by the observer in the symbolic view. Require `Known(s,u) ⊆ D(s,u)` using the reference of each known value. For each derivable target channel value require a corresponding matching agreement result in the device history through `u`. In particular a passive snapshot alone adds no effective input to an otherwise empty entitlement set. A reference in a proof event is not itself observable key material.

**G6b · Computational obligation.** For a bounded observer, the probability of producing a valid effective input for the selected generation outside the declared coverage is at most `ε_device + ε_composition`, with named device and cross-use assumptions, parameter and resource bounds. A profile claiming one covered input per successful operation must justify that mapping. Deduplicate overlapping coverage. Do not equate this with a numeric bound on human knowledge or a continued server-side rate limit.

**Cutoffs.** Include authorized outputs before and after the snapshot. Knowledge persists after authorization ends. Exclude direct target-secret disclosure, extraction, unrestricted equivalent authority, active target control and omitted interfaces throughout observation. Ordinary signing authority alone does not remove G6.

**B · Reference proof profile.** Use a dedicated 1FA CAK and an independent DE-PWD device key. Key distinctness separates the roles under the protected interfaces. This profile places no dedicated-key requirement on other deployments.

**A · Shared CAK.** Require evidence for all four gap 8b conditions on the actual device API.

1. Protect the CAK and raw shared value. Expose only typed outputs without a raw or equivalent unrestricted operation.
2. Use disjoint, unambiguous KDF labels and scoped inputs, one-way derivation and at most one effective reference per visible DE-PWD result.
3. Cover all aliases, retained equivalents and permitted outputs. Establish independence of unrelated insider keys.
4. Enforce the stated cutoffs and authorization on every interface. Record actual results.

A computational shared-key claim also requires joint security across both uses.

**Dependencies.** PI-1 before disclosure, A3a, A6a/b where relied on, A9, C1, C4 and C5, with A10 for transfer. Any pre-disclosure budget claim invokes G5o separately. No post-control conformance is assumed. Draft L218–229, L469–510, L666–710, PLAN §§5.2–5.3 and 8. Gaps 8b, 10 and 13 remain explicit, particularly cross-context, shared seed and registration interfaces.

**L1 scope.** `cp-g6a`, via `cp-gap8b-effective` and `cp-gap8b-channel`, covers A only, with one canonical CAK and structural separation. Open obligations are the theorem over the abstract contract, its instantiation with A, the dedicated-key instance B, concrete device evidence and G6b. See `fdbc5e2:proofs/report/certification/2026-12-13-g6-g3f.md`.

### G7 · Credential-change authorization and commit

**Type and scope.** State-transition safety and injective consumption of authority at an honest WSCA. Quantify over `peer:Peer`, `slot:Slot`, `run:Run`, operation, expected predecessor `old:?Generation`, `new:Generation`, credential record and grant or session. Quantify over all actual installations in the credential store and all `GenerationChange` occurrences independently. Observe the pre-state immediately before the commit and the post-state immediately after. Include writes with missing event evidence and events with no matching write. The client, context, registration, slot, operation and run must agree with the accepted exchanges and their authenticated authority. The installed record must be the one validated for this change. A policy decision alone supplies no change authority.

| Branch | Necessary predecessor, mode and earlier evidence |
| --- | --- |
| First enrolment | Empty slot of a valid registration, 1FA registration and an unconsumed grant for the principal, security context and registration, checked for operation, target and expiry under A3b. |
| Update | The expected current generation and a live 2FA update session established using that slot’s own current credential. Verify authorization at commit, including the complete permitted task and the record’s run binding. No other slot authorizes this transition. |
| Recovery | A permanently blocked expected predecessor and a 1FA re-registration with fresh applicable A3b authority. Optional block history may witness the predecessor. An earlier client revocation does not qualify as a credential block. |

**G7a · Commit.** Require a one-to-one match between committed installations and `GenerationChange` occurrences at the same commit, including scope, predecessor, new generation and exact credential record. Link the record identifier to validated record contents from the concluding receipt and compare those contents with the independent store write. For FIDO2 require successful `RegistrationVerified` for the issued challenge, registration, slot and run. The verified credential identifier and public key must equal those in the installed record. For OPAQUE match the validated registration record and its assigned identifier under the selected gap 13 variant. Observe grant or update-session consumption from the authority state separately. The predecessor check, authority verification and consumption, creation of a never-before-used generation, installation and invalidation for future use of all prior-generation pending runs, challenges, reservations, sessions and updates are one linearizable change. Distinct commits cannot consume the same grant or update session. No other slot changes by reason of installation. A separately triggered policy effect must have its own authorized scope. The one final protected update response follows §Erasure. Its loss cannot reverse the committed state.

**G7b · Failure.** A refused or unsuccessful installation leaves the credential record and generation unchanged. Use `ChangeClosed` to observe a concluded change attempt with no commit. Require no installation by that run. Early cancellation need not reach credential verification. Independent replay, accounting, expiry, authorization consumption and erasure rules still apply. The model asserts no delivery or completion guarantee. A temporary unlock, if present, confers no replacement authority. A revocation does not clear a registration for re-enrolment.

**Authorization (19A, 20A).** A single-use grant must bind the intended principal, context and registration for full enrolment or recovery. A single authorization covers the complete multi-round update on the same slot. Reject expiry or revocation before commit. Recovery requires permanent block. No other slot may supply the authority. The only policy premises are the applicable clauses of the twelve-clause interface.

**Conditions and observations.** Server state and consumed authority are proof observations. Require honesty through commit, authenticated registration or current factor authority, and applicable time and consumption guarantees. Limit any principal conclusion to full A3b. A compromised delivery route removes that inference, without relaxing the honest server’s state checks. PI-1, PI-5, PI-6, PI-7, applicable PI-F1 and PI-O1/PI-O2/PI-O3 apply. Invoke A2, A3a–d as relevant, A5, A7a, A9, C1–C4 and C5 or C6. Invoke A6a/b for final-response erasure and A10 for transfer. A1 separately governs charged evaluations. Draft L176–195, L317–349, L414–455, L491–510 and L600–658. Gaps 1, 3, 4–7, 10–13 and PLAN §5.4 apply by branch.

**OPAQUE dependency (18, pending Stefan).** Require independence from the installed OPRF key or charge the evaluation. The preferred profile assigns a fresh server-side identifier to each registration or update evaluation run, even for the same generation, and stores the selected identifier with the installed record. Assume the profile is known to both endpoints. B uses expiring single-use server state and the existing `p_data` by default. Optional A carries an authenticated stateless continuation in `p_data`. Both require authenticated run and target bindings, single use and an atomic predecessor recheck. Profile signalling is outside scope.

**L1 scope.** The six generic lifecycle results, including `gg-install-iff-notice` and `gg-write-history`, cover the serialized slot under abstract evidence. Per-run identifiers in both OPAQUE and G7, deployed block decisions, joint policy conformance and general handler correspondence remain open.

### G8 · Context separation

**Type and scope.** Receiver safety and isolation of state at an honest client or WSCA. Quantify over distinct `c,d:Ctx`, including overlapping local client, key, credential and session identifiers, a receiver, one registration, a decision or transition index and, for receipt-driven decisions, `rx:Occurrence`. Include both modes, both response classes and directions, both factor families, and any allowed interleaving. The peer in `d` may be controlled. The peer in `c` may be a registered insider. Use the authenticated configuration in force at each decision or transition. For receipt-driven decisions require the corresponding receipt and independent causal links in §Events. G8b also covers scoped transitions without message acceptance. For transitions without a receipt, project their actual local cause.

**G8a · Binding.** At every `ServiceAccepted`, `ResponseAcceptedAndConsumed`, `SessionCreated` or `GenerationChange` in `c`, all peer, key-role, replay, pending, credential, policy and session lookups used by that transition must resolve to the authenticated namespace of `c`. Compare the receiver’s actual key reference and context-bound cryptographic evidence, including protected addressing or transcript binding as appropriate. Equal local labels cannot substitute for matching bindings. Evidence valid solely for `d` cannot by itself authorize an acceptance in `c`. Independent honest origin claims still require G1 or G4. Check lookup keys and results against the receiver’s independently selected context and configuration version. Project affected namespaces from the observed writes.

**G8b · State.** A transition scoped only to `c` must preserve the projection onto `d` of registration, credential, reservation, replay, pending, challenge and session state. Compare the pre- and post-state at the same time and factor out independent simultaneous transitions by their own cause. Require the PI-O2 and PI-O3 branches to preserve all unaffected registrations or sessions in their respective scopes. This is isolation of authorization and state. No traffic unlinkability or independence of shared infrastructure availability is claimed.

**Conditions.** Require an honest receiver, an authenticated local namespace under A3a and trusted key/context separation through each relevant decision or state transition, whether or not a message is accepted. For an intentionally shared cryptographic key require a separate binding argument across its uses. Otherwise exclude that variant. A2, A5, A7a/b and A9 apply to their respective state and key operations. PI-1, PI-5, PI-6 and applicable PI-O2/PI-O3 apply directly. C1–C4 plus C5 or C6 support the corresponding evidence, A10 the transfer. Observe scoped resolutions in the proof even if the wire hides them. Draft L135–142, L176–195, L218–278, L292–296, L386–412, L469–510, L565–598 and L641–651. Gaps 1, 7, 8a, 8b, 10–12 concern branch-specific bindings.

**L1 scope (10A).** Allow overlapping client and session identifiers. Require per-context 1FA key selection and authenticated `apu`/`apv` binding of client and context. Byte encoding and reversal for responses are preferences pending Stefan (22A). In 2FA credit A2 nonce and timestamp checks for freshness. Give `jwe_hash` no per-message binding role. `cx-g8a-receipt`, `cx-g8b` and `cx-interleave` cover scoped histories under the modelled key and store assumptions. Full implementation state isolation and independent evidence of transition causes remain open.

### G9 · Suite enforcement

**Type and scope.** Local receiver predicate over each successful validation stage and any resulting acceptance. Quantify over an honest receiver, `rx:Occurrence`, decision index, `version:Version`, context, mode, direction and every key role actually required by the selected mechanism and profile. Include 1FA requests and responses, direct 2FA encryption, both signing directions, credential verification and applicable ephemeral and derivation roles. No key-role selection comes from an unverified algorithm label alone. A successful envelope check is in scope for the envelope roles even if inner verification later fails. Apply inner and factor roles at the corresponding successful check and require the complete applicable set at acceptance.

**Statement.** Compute the required role set from trusted configuration and the service, mode, direction and mechanism independently of the fields supplied. For each required role require an earlier or simultaneous successful `SuiteChecked` for the same receipt and applicable version. The receiver’s actual algorithm, resolved key type, curve where applicable, content protection and derivation profile must equal the configured values. Validate protected header type, content type, key identifier, mode and required parameter presence and absence against the role profile. Reject before acceptance on ambiguity, unknown configuration, missing required information or mismatch. Check group compatibility for each individual agreement and enforce point validation for its selected group. No equality of curves across unrelated roles is required. A local configuration change cannot retroactively validate a prior failed receipt. Derive expected roles per stage from the trusted profile and independently interpreted exchange. Project actual fields and their presence from the received protected bytes, and key references, agreement partner, point-validation outcome and derivation parameters from executed operations. Compare these with the trusted role map and the recorded check. An omitted check cannot remove a required role.

**Conditions and observations.** The observer for this check is the receiver’s trace projection of actual validated fields, key roles, configured expectations and acceptance. Require an honest receiver and an authenticated role map under A3a through each successful validation stage, even if a later stage rejects the message. If acceptance occurs, require both through acceptance and verify the complete applicable role set there. Permit controlled senders, key disclosure and arbitrary offered inputs. PI-1 prevents waivers. A10 applies only for transfer. This is a check of the configured profile, with no assertion about suitability of a suite, regulatory eligibility, negotiation, secrecy or peer honesty. Draft L176–182, L200–278, L319–329, L469–489, L516–520, L565–598, L641–651 and L685–710. PLAN §§7.2–7.3. Gaps 7, 9–11 and profile-specific key-role choices remain open.

**L1 scope (21A).** `g9-each-success` and `g9-no-downgrade` check configured roles and algorithms at each successful stage. No concrete suite parameters are selected here. Complete byte-to-role correspondence and provider validation remain separate obligations.

## Traceability — W1.5 draft for Peter’s review

**Scope.** [Protocol source](../draft-santesson-r2ps.md) pinned at `fc13cd4`, blob `01376fb45ab3f97b4631d7e4fdb967ea1a1465d5`. Line numbers refer to the unrendered source, including front matter. The matrix follows the base exchanges, both specified mechanisms, the DE-PWD profile, optional compliance interface and administrative tables. Refer to [the draft ledger](GAPS-LEDGER.md) for existing numbered issues. No draft or profile choice here constitutes approval.

**Reading the IDs.** `Rline.ordinal` identifies one uppercase BCP 14 occurrence in source order on that line. Compound negations count once. Its line range includes any directly governed list. `Dline` captures definitions, profile choices and non-keyword obligations. `Tline` preserves one table row, including success-dependent presence and null values. Imported contracts have their own section identifiers below. The source boilerplate directive L129 and emphatic standalone NOT at L412 add no new BCP 14 occurrence. The source figure at L150–168 is a diagram.

The inventory contains **104 keyword occurrences on 81 lines** (66 MUST, 6 MUST NOT, 11 SHOULD, 1 SHALL, 15 MAY and 5 RECOMMENDED), **75 additional source entries**, **52 table entries** and **54 imported contract entries**. Table presence, protocol-state and conditional rules compose. A value of JSON null and an absent member are different.

**Roles.** B = both endpoints, with the sender constructing and the recipient checking. C = client including its local cryptographic provider. S = WSCA. A = authenticator and its client integration. The WSCA sets the challenge and requests UV when applicable. D = deployment or configuration authority. I = registry or designated expert. For the WebAuthn path, the WSCA is the relying party. A ceremony row names the principal enforcer. Client integration includes the API calls and authenticator outputs. Receiver checks stay with the relying party. Authentication of device assertions and validation of attestation are separate obligations.

**Disposition.** `goal` assigns a protocol, handler or wire obligation. `trust` names an external or operational premise. `policy` invokes the policy interface. `rec` is guidance. `out` has an explicit non-goal or external owner. `open` flags a candidate with no agreed interpretation or evidence owner. The force column remains controlling for the source, including normative requirements outside our proof scope. G, A, C and PI identifiers refer to the goal, assumption, cryptographic premise and policy registers above. W identifiers are [workplan](WORKPLAN.md) owners, including W6.6 schema parsing, W6.7 WebAuthn boundary and W7.1–W7.3 cryptographic contracts and handlers. A G identifier names the affected claim. W6.6 and W7.3 own the remaining wire and handler checks even where only the claim appears. HTTP denotes the transport adapter outside G4. Registry denotes IANA and expert administration. An assigned owner is a proof obligation, not a result.

### Certified projections and limits

Use `git show <pin>:proofs/report/certification/<file>` for the following reports. They can be on different branches. Their ACL2 results apply to the pinned definitions only. Final-path recertification and the implementation correspondence remain separate.

- **W0** · `e0e5861:proofs/report/certification/2026-12-11-night-1-codex.md`, package 2, source `6458b7d`. Canonical encoding, inversion and injectivity of padded base64 and unpadded base64url. This does not select the right field encoding.
- **J0, J1, J2, K1, K2, K3** · `codex/night-2` at `e0e5861`, report `2026-12-13-night-2-codex.md`, source `9317041`. Paths below are relative to `proofs/acl2/wire/` at that pin.
- **P9, P10** · `codex/policy-check` at `b26f0d5`, report `2026-12-13-policy-check-codex.md`, source `5d63b93`. Paths are relative to `proofs/acl2/policy/` there. The projections assume atomic transitions and do not establish joint conformance.

| Tag | Book and checked property | Remaining obligation |
| --- | --- | --- |
| J0 | pkg6/utf8, decimal, domain, receive and semantics. `r2ps-read-json-nested-names-unique` and `r2ps-json-object-order-independent` cover recursive names and semantic equality. | The generic p_data shape permits string, object or null. Phase schemas, field presence and parsing-to-acceptance still need W6.6. Semantic equality never substitutes for signed bytes. |
| J1 | pkg7/compact and header. Compact segment counts, canonical segments, split/join and preservation of original header bytes. | Validate selected role, algorithms and key references in the handler. |
| J2 | pkg7/jwe-hash. `r2ps-jwe-hash-only-first-segment`, `r2ps-direct-jwe-hash-check-iff`, original signing input, AAD and digest formatting under book bounds. | Signature and tag verification, role binding and contextual agreement remain separate. |
| K1 | pkg8/transcripts. `r2ps-jose-hash-input-round-trip` for the chosen input grammar with known shared-secret width and expected output length. | The caller supplies decoded party octets. No wire-to-identifier interpretation follows. |
| K2 | pkg8/fido-framing and transcript-tests. `r2ps-fido-info-unique`, `r2ps-fido-raw-fixed-width-unique`, `r2ps-fido-lp-task-unique` and `r2ps-fido-lp-all-round-trip` apply under their respective width or length constraints. | No R2PS grammar selected. The reported boundary example concerns byte layout only. No session or signature theorem follows. |
| K3 | pkg8/transcripts. `r2ps-de-pwd-info-round-trip` for bounded pairs of length-prefixed identifiers. | No proof of key isolation, group processing or KDF security. |
| P9 | pkg9/opaque. `po-accounting`, `po-every-interval`, `po-fixed-experiment` and `nk-every-interval` cover budget projections and the candidate N/K instance. | A1/PI-2–PI-4 and applicable PI-O1 also need actual interface coverage, binding and ownership of each charge. The instance checks `nk-charge-idempotent`, `nk-release-once`, `nk-close-once-no-refund`, `nk-last-can-finalize`, `nk-unlock`, `nk-stale-epoch-rejected` and `nk-permanent-block` are limited to their modelled transitions. No probability result. |
| P10 | pkg10/challenge. `pf-once`, `pf-after-terminal` and `pf-bound-failure-independent` cover single use and matched terminal states. | PI-F1 depends separately on valid matching, generation, clocks, cryptographic protection and actual serialization. A8 stays external. |

### Source clauses

| ID | Lines | Force | Role | Evidence | Disposition | Obligation or scope |
| --- | --- | --- | --- | --- | --- | --- |
| D104 | 104-115 | text | D | G1 G3 W1.6 | goal | Application framing and factor claims. No inference of human approval from a signature. |
| R117.1 | 117 | RECOMMENDED | D | G5 C5 | rec | Prefer OPAQUE for the knowledge-factor profile. |
| D119 | 119-125 | text | D | W1.6 | out | Assurance context and remote-wallet applicability go to the assurance mapping. |
| D129 | 129 | text | D | BCP14 | out | Keyword convention. Count explicit draft occurrences separately from generated boilerplate. |
| D135 | 135-137 | text | B | G1 G8 G9 A3a | goal | Separate context key sets, paired agreement and signing roles, one- and two-factor modes. |
| R138.1 | 138 | MAY | B | G1 | goal | A session may have a task. Maintain the selected binding. |
| D139 | 139 | text | B | G2 A3a | goal | Service identifier selects a defined data structure. |
| R140.1 | 140 | MAY | B | G1 PI-7 | policy | Optional task agreement and termination on completion or failure. |
| D141 | 141-142 | text | D | A4 A9 | trust | Distinguish possession from knowledge or biometric verification. |
| D146 | 146-168 | text | B | G1 G2 G4 G9 J1 J2 | goal | Compact JWE encloses sender-signed compact JWS. Verify inner type independently from outer mode. ES256 in the diagram is the draft example. |
| D170 | 170-172 | text | B | G2 A7a | goal | Agree identifiers and service schemas. Stateful service handling remains explicit. |
| R174.1 | 174 | MAY | D | A3a G2 | goal | Additional service definitions need their own contract and mode map. |
| D178 | 178-182 | text | B | A3a G8 | trust | Bootstrapping supplies separated authentic peer keys per context. |
| R184.1 | 184 | MAY | D | A3b G7 | trust | OTP or other external grant. Bindings depend on the provider contract. |
| D188 | 188 | text | S | G1 G2 | goal | Complete the second factor before protected 2FA service use. |
| R190.1 | 190-193 | MAY | B | G2 | goal | 1FA permits registration, factor verification and expressly lower-protection services. |
| R195.1 | 195 | MAY | B | G1 PI-7 | goal | Optionally bind a task. |
| R195.2 | 195 | MAY | B | G1 PI-7 | goal | A task may permit a sequence. Check scope, completion and expiry. |
| D202 | 202-205 | text | B | G3 C3 C4 | goal | Static recipient plus ephemeral sender for 1FA. Direct session key for 2FA. Forward secrecy conditional on the G3f branch. |
| D207 | 207-212 | text | B | G2 G9 J1 | goal | Only the protected header selects mode. Map both R2PS typ values. |
| R214.1 | 214 | MAY | D | A3a G9 | out | A new agreed typ needs a separate profile. No coverage beyond the two modelled modes. |
| R218.1 | 218 | MUST | B | G3 G9 K1 | goal | 1FA ECDH-ES and complete required protected header. |
| R220.1 | 220 | MUST | B | G2 G9 | goal | 1FA typ r2ps-1fa. |
| R221.1 | 221 | MUST | B | G3 G9 K1 | goal | 1FA alg ECDH-ES, direct agreement. |
| R222.1 | 222 | MUST | B | G3 G9 C3 | goal | 1FA enc A256GCM. |
| D223 | 223 | text | B | G3 G9 C4 | goal | epk is the sender’s fresh public agreement key. Validate the selected group. |
| D224 | 224 | text | B | G8 G9 A3a | goal | kid selects the server agreement key on request and the CAK on response. |
| R225.1 | 225 | MUST | B | G3 G8 K1 | goal | apu identifies client on request and context on response. Gap 16. |
| R226.1 | 226 | MUST | B | G3 G8 K1 | goal | apv identifies context on request and client on response. Gap 16. |
| R227.1 | 227 | MUST | B | G9 | goal | 1FA cty jose. |
| D229 | 229 | text | B | G8 | goal | Scope client identifier to the security context. |
| R231.1 | 231 | MUST | B | G3 A6a A6b J1 | trust | Erase sender ephemeral private key and CEK after construction. Direct compact form has empty encrypted-key field. |
| R235.1 | 235 | MUST | B | G3 G9 J1 | goal | 2FA direct CEK use and protected header presence. |
| R237.1 | 237 | MUST | B | G2 G9 | goal | 2FA typ r2ps-2fa. |
| R238.1 | 238 | MUST | B | G9 | goal | 2FA alg dir. |
| R239.1 | 239 | MUST | B | G3 G9 C3 | goal | 2FA enc A256GCM. |
| D240 | 240 | text | B | G1 G8 | goal | kid is a scoped session identifier. Gaps 1 and 15. |
| R241.1 | 241 | MUST | B | G9 | goal | 2FA cty jose. |
| R243.1 | 243 | MUST | B | G3 C1 C3 J1 | goal | Per-message random 96-bit IV. Empty encrypted-key segment in direct mode. |
| R245.1 | 245 | MUST | B | G3 A6a A6b PI-7 | trust | End use of ephemeral session key and erase at each endpoint. |
| D250 | 250 | text | B | G1 G4 J2 | goal | Context signing key by direction. Service content within signed payload. |
| R252.1 | 252 | MUST | B | G9 J1 | goal | JWS protected header has at least the following members. |
| R254.1 | 254 | SHOULD | B | G9 | rec | ES256 preference in this draft. Gap 10 tracks role-specific variants. |
| R255.1 | 255 | MUST | B | G1 G8 | goal | Request kid identifies the registered CSK in context. |
| R255.2 | 255 | SHOULD | C | G9 A3a | rec | Use CSK public JWK thumbprint where selected. |
| R255.3 | 255 | MUST | B | G4 G8 | goal | Response kid identifies SSK. |
| R256.1 | 256 | MUST | B | G1 G4 G9 | goal | Directional typ r2ps-request+jws or r2ps-response+jws. |
| R258.1 | 258 | MUST | B | G1 G4 J0 W0 | goal | JSON object with all four common fields. Binary members use padded standard base64. |
| D260 | 260 | text | B | G9 W6.6 | goal | String version 1.0. |
| D261 | 261 | text | B | G1 G4 C1 W0 | goal | New request nonce with at least 16 bytes of entropy, standard base64 and exact response echo. |
| R262.1 | 262 | MUST | S | A2 A5 G1 | goal | Integer Unix iat and maximum age. Future skew rule is a separate proposal. |
| R262.2 | 262 | MUST | S | A2 G1 | goal | Reject duplicate nonce within the window. Deployment sets freshness and retention. |
| D263 | 263 | text | B | G1 G2 G4 J0 | goal | data is a service-specific object. Gap 9 includes nested objects. |
| R267.1 | 267 | MUST | B | G1 G2 J2 | goal | Require type and jwe_hash on requests. |
| R267.2 | 267 | MUST NOT | B | G4 W6.6 | goal | Exclude both request-only fields from responses. Gap 8a. |
| D269 | 269-275 | text | B | G1 G2 G8 J2 | goal | String type selects handler and mode. SHA-256 covers only the encoded protected header. Gap 15. |
| R278.1 | 278 | MUST | S | G1 J2 | goal | Recompute from the exact received first segment. |
| R278.2 | 278 | MUST | S | G1 J2 | goal | Reject unequal digest. |
| R280.1 | 280 | MAY | B | A3d PI-1 | trust | Compliance members optional on requests only. |
| D282 | 282 | text | B | A3d W6.6 | trust | String token represents an external assessment. |
| D283 | 283 | text | B | A3d W6.6 | trust | String proof only with a token. Interpret per agreed profile. |
| D284 | 284 | text | B | A3d W6.6 | trust | String token type only with token. Apply configured default if omitted. |
| R286.1 | 286 | SHOULD | B | A3d PI-1 | rec | Bind token to key possession on presentation or proven identity. |
| R294.1 | 294 | SHOULD | S | G4 | rec | Normal protected response for success or service-defined errors. |
| R296.1 | 296 | MUST | B | G4 W6.6 | goal | Only common response fields with service data. Echo request nonce unchanged. |
| R300.1 | 300 | SHOULD | S | G4 | rec | Return suitable error when normal processing fails. Distinguish transport errors. |
| R302.1 | 302 | SHALL | S | HTTP | out | HTTP API uses RFC 9457 problem details. Transport adapter obligation. |
| R304.1 | 304 | RECOMMENDED | S | HTTP | rec | Recommended HTTP code map in the row inventory. |
| D319 | 319-321 | text | S | G1 G3 | goal | Return the session-creation properties on successful establishment. |
| R323.1 | 323 | MUST | B | G3 C1 C4 | goal | CEK-compatible length and parameters, uniform key distribution. |
| R323.2 | 323 | MUST | B | G3 C1 | goal | Unique key per session. |
| R323.3 | 323 | MUST | B | G3 C5 C6 | goal | Mechanism-specific forward secrecy with the stated exposure schedule. |
| D324 | 324-327 | text | B | G1 G8 A5 | goal | Bind identifier, context, optional task and absolute expiry independent of task progress. |
| R329.1 | 329 | MAY | B | G3 G9 | goal | Use the output directly only when suitable. |
| R329.2 | 329 | MUST | B | G3 G9 C4 | goal | Derive a suitable key otherwise. HKDF is an example. Gap 10. |
| D333 | 333-340 | text | B | W6.6 G1 G7 | goal | Request strings protocol, state, authorization_type and task. Authorization is binary. Requested maximum duration is an integer in seconds. |
| R341.1 | 341 | MAY | B | J0 W6.6 | goal | Request p_data allows string, object or null subject to phase schema. |
| R347.1 | 347 | MUST | B | G1 G4 W6.6 | goal | Boolean success present on every service response. |
| R348.1 | 348 | MAY | B | J0 W6.6 | goal | Corresponding response p_data domain, further constrained by phase. |
| D349 | 349-351 | text | B | G1 G4 A5 | goal | Session ID and task confirmation strings. Expiration integer in seconds since epoch. |
| D355 | 355-364 | text | B | W6.6 G1 G7 | goal | Interpret first, last, all or protocol-specific positions. A single exchange is both first and last. |
| R368.1 | 368 | MUST | B | W6.6 | goal | Required means present. |
| R369.1 | 369 | MAY | B | W6.6 | goal | Optional permits presence in the indicated position. |
| R370.1 | 370 | MUST | B | W6.6 | goal | On-success field present when true. |
| R370.2 | 370 | MUST | B | W6.6 | goal | On-success field absent otherwise. |
| R371.1 | 371 | MUST | B | W6.6 G4 | goal | Require if requested in corresponding request, within the success path. |
| D373 | 373 | text | B | W6.6 G4 | goal | Failure data carries only success=false. Gap 14 for session_id. |
| D377 | 377-383 | text | B | G2 A3a | goal | Three defined services. Other mechanisms need a defined exchange schema. |
| R388.1 | 388 | MUST | B | G2 | goal | create_session always uses 1FA. |
| R400.1 | 400 | MUST | S | G1 A5 | goal | Default the requested duration when omitted. |
| R412.1 | 412 | MUST | S | G1 G8 | goal | Identifier unique in context. Return rule subject to gap 14. Establish only on concluding protocol success. Gaps 12 and 15. |
| R416.1 | 416 | MUST | B | G2 G7 | goal | 2fa_registration uses 1FA. |
| D428 | 428-434 | text | B | A3b G7 | trust | Authorization content by type, otp via out-of-band delivery. Final placement subject to mechanism-specific rules. |
| R445.1 | 445 | MUST | B | G2 G7 | goal | 2fa_update uses existing 2FA. |
| R445.2 | 445 | MUST | B | G1 G7 | goal | Require the update task and its exchange scope. Gap 3. |
| R445.3 | 445 | MUST | S | G7 | goal | Require the existing second factor for change. |
| R466.1 | 466 | SHOULD | D | G5 C5 | rec | opaque for server-side password verification. |
| R467.1 | 467 | SHOULD | D | G5 C6 | rec | fido2 for device-attested deployments. |
| D471 | 471-476 | text | B | G1 G7 C5 | goal | opaque two-round evaluate and finalize phases. |
| R480.1 | 480 | MUST | B | G2 | goal | OPAQUE session creation in 1FA. |
| R493.1 | 493 | MUST | B | G2 G7 | goal | OPAQUE registration in 1FA. |
| R495.1 | 495 | MUST | B | G7 A3b | goal | Authorization required at finalize. |
| R495.2 | 495 | MUST NOT | B | G7 A3b | goal | Authorization absent at evaluate. |
| R508.1 | 508 | MUST | B | G2 G7 | goal | OPAQUE update in 2FA. |
| D510 | 510 | text | B | G7 PI-5 | goal | Registration payload sequence, previous second-factor session key, no external grant needed. |
| D514 | 514-518 | text | B | G1 G5 G7 C6 | goal | fido2, local UV and distinct logical signing roles. Validate attestation at enrolment. |
| D520 | 520 | text | C | G1 G9 A9 | goal | Draft ES256 JWS using platform CSK or authenticator signing extension on the exact input. Gaps 4 and 10. |
| D522 | 522 | text | A | G1 G5 A8 | trust | Request and perform local UV. Carry assertion and UV result inside p_data. |
| R524.1 | 524-527 | MUST | S | G1 G5 C6 | goal | Verify assertion signature and UV. L526 names CSK, while L651 enrols credential key. Preserve discrepancy variant for gaps 4–5. |
| D529 | 529-534 | text | B | G1 G7 | goal | Register a credential. Use challenge then finalize. |
| D536 | 536 | text | D | G3 C6 | trust | Separately defined agreement conflicts with L595–598 scope. Gap 11. |
| R540.1 | 540 | MUST | B | G2 | goal | FIDO2 create_session in 1FA. |
| D542 | 542-544 | text | B | G1 C6 | goal | Two exchanges for challenge, assertion and session-key establishment. |
| D553 | 553 | text | B | G1 G2 W6.6 W7.5 (17) | open | Challenge request is null here, object in L548. Review T1. |
| D555 | 555-566 | text | B | G1 PI-F1 W0 | goal | Response includes base64 challenge at least 16 bytes, opaque token and user_verification. Echo the token. |
| R567.1 | 567 | MUST | S | G1 G5 PI-F1 | goal | Require UV. |
| R569.1 | 569 | MUST | S | G1 C3 PI-F1 | goal | Protect challenge, iat, client_id and context with server-only authenticated encryption. Validate issuance and binding. |
| R569.2 | 569 | RECOMMENDED | S | G9 C3 | rec | Server chooses token protection algorithm. A256GCM preferred. |
| R569.3 | 569 | MUST | S | G1 G5 PI-F1 P10 | policy | Enforce single authentication use. Terminal-state projection only, gap 6. |
| D571 | 571-581 | text | B | G1 G9 W0 W6.7 | goal | Finalize echoes token and carries assertion with client_epub, credential_id, authenticator_data, client_data and signature. Decode each binary value. |
| D586 | 586-590 | text | B | G3 G9 W0 | goal | Finalize response contains server_epub, base64. |
| D595 | 595-597 | text | B | G3 C4 C6 | goal | Ephemeral agreement input under selected profile. Gap 11. |
| R598.1 | 598 | MUST | B | G3 C4 K2 | goal | HKDF with finalize nonce salt, 32-byte result, fixed r2ps-2fa_authentication-fido2 label plus transcript digest. |
| R598.2 | 598 | MUST | B | G1 G3 G8 K2 | goal | SHA-256 of mode, ordered ephemeral public keys, task and assertion signature. Byte profile conditional on gaps 7 and 11. |
| R602.1 | 602 | MUST | B | G2 G7 | goal | FIDO2 registration in 1FA. |
| R604.1 | 604 | MUST | B | G7 A3b | goal | Require authorization at finalize. |
| R604.2 | 604 | MAY | B | G7 A3b | goal | Also allow authorization at challenge. |
| D606 | 606-610 | text | B | G7 C6 | goal | Run two-round credential creation. Bind the registered credential to the client within context. |
| R619.1 | 619 | MAY | B | G7 W6.6 W7.5 (18) | open | Capabilities or preferences permitted, otherwise null. L614 requires an object. Review T2. |
| D621 | 621 | text | D | G7 W6.6 W7.5 (18) | open | Capability schema decision belongs to T2. |
| D623 | 623-627 | text | S | G7 C1 W0 | goal | Registration challenge response with base64 challenge of at least 16 bytes. |
| D631 | 631-637 | text | B | G7 W0 W6.7 | goal | Finalize credential_id, attestation_object and client_data as base64 values. |
| R641.1 | 641 | MUST | S | G7 W6.7 C6 | goal | Perform WebAuthn attestation validation at finalize. |
| R641.2 | 641 | MUST | S | G7 W6.7 | goal | Apply each enumerated check below. |
| D643 | 643 | text | S | G7 W6.7 | goal | Check webauthn.create type after client-data parsing. |
| D644 | 644 | text | S | G7 W6.7 | goal | Match issued registration challenge. |
| D645 | 645 | text | S | G7 W6.7 | goal | Validate origin against relying party configuration. |
| D646 | 646 | text | S | G7 W6.7 | goal | Decode attestation and verify RP ID hash. |
| D647 | 647 | text | S | G7 W6.7 | goal | Require UP. |
| D648 | 648 | text | S | G7 W6.7 | goal | Require UV. |
| D649 | 649 | text | S | G7 W6.7 | goal | Verify attestation statement under its format. |
| D651 | 651 | text | S | G7 G8 C6 | goal | On success bind identifier and public key to client in context. Use this credential for later assertions. |
| D653 | 653 | text | B | G7 W6.6 | goal | Successful finalize response has null p_data. |
| D658 | 658 | text | B | G2 G7 | goal | Reuse FIDO2 registration data under previous 2FA session key. No external grant needed. Gap 3. |
| D664 | 664-671 | text | D | G5 G6 C5 | trust | Separate KSF and device hardening assumptions in OPAQUE. Neither supplies entropy to the human factor. |
| R675.1 | 675 | SHOULD | D | G5 C5 | rec | Configure an appropriate memory-hard KSF. |
| R675.2 | 675 | MUST | B | G5 G7 C5 | goal | Same KSF and parameters at registration and authentication. |
| R677.1 | 677 | SHOULD | D | G6 | rec | Use device enhancement for short PINs. |
| R681.1 | 681 | MUST | C | G6 G7 | goal | Use the same effective-input derivation across registration, authentication and re-registration. |
| R683.1 | 683 | RECOMMENDED | D | G6 | rec | Use DE-PWD for the post-disclosure profile. |
| R683.2 | 683 | MUST NOT | C | G3 G6 A9 | goal | Keep DE-PWD and secret intermediates local. Only OPAQUE protocol messages cross this boundary. |
| R685.1 | 685 | SHOULD | D | G6 A9 | rec | Use protected device hardware. |
| R685.2 | 685 | MUST | C | G3 G6 C4 | goal | Separate dual CAK roles. Gap 8b. |
| R685.3 | 685 | MUST NOT | C | G3 G6 A9 | goal | Keep raw shared secrets inside the protected operation. |
| D689 | 689-695 | text | C | G6 G9 C4 | goal | P-256 profile, exact unnormalized UTF-8 factor, registered CAK and UTF-8 context and client identifiers. Gap 10. |
| R698.1 | 697-698 | MUST | C | G6 K3 | goal | Four-octet big-endian byte lengths. Reject unrepresentable fields. |
| D702 | 702 | text | C | G6 C4 | goal | Profile hash-to-curve suite, fixed default or application ASCII domain without trailing zero. |
| R703.1 | 703 | MUST | C | G6 C4 | goal | Enforce valid scalar operation and required identity-point rejection. |
| D704 | 704-706 | text | C | G6 C4 K3 | goal | Fixed-width coordinate, configured extract and expand profile, ordered framed identifiers. K3 covers framing only. |
| R708.1 | 708 | MUST | C | G6 C5 | goal | 32-byte effective password is the OPAQUE input. Preserve OPAQUE stretching stage. |
| R710.1 | 710 | MUST | D | G6 G9 A3a | trust | Fix derivation and input conventions for the registered credential. |
| D714 | 714-716 | text | B | A3d PI-1 | trust | External compliance profile, validity and presenter binding. |
| D718 | 718 | text | B | A3d | trust | Key-bound presentation with applicable per-request proof. |
| D719 | 719 | text | B | A3d | trust | Identity binding checked through authenticated request when chosen. |
| D721 | 721 | text | D | A3d | trust | Agree token type, binding and proof outside the base protocol. |
| D725 | 725-731 | text | D | G2 A3a | goal | Each service specifies its data and mode. Identifiers must be unambiguous in the agreement. |
| R735.1 | 735 | MUST | D | A3a A9 | trust | Secure trusted key exchange and ongoing custody. |
| R737.1 | 737 | SHOULD | D | G5 G6 | rec | Evaluate hardening for short or low-entropy factors. |
| D739 | 739 | text | D | A4 G5 | rec | Consider shared-factor scope across contexts. No aggregate bound claimed. |
| R741.1 | 741 | MUST NOT | C | A4 A6a | trust | No persisted knowledge factor. |
| R741.2 | 741 | MUST NOT | C | A4 A6a | trust | Never substitute a stored factor during a run. |
| R743.1 | 743 | RECOMMENDED | S | A3d PI-1 | rec | Request compliance evidence where deployment policy requires it. External verification only. |
| D745 | 745 | text | S | Availability | out | Pre-authentication resource use is an availability matter. |
| D747 | 747 | text | S | G2 PI-1 | goal | Check actual mode against independent service requirement. |
| R749.1 | 749 | MUST | B | G3 C1 C3 | goal | New random 96-bit IV per encrypted message. Count both directions under a shared key. |
| D751 | 751 | text | B | G1 G3 G4 G5 G6 G7 G9 A3d | trust | Apply relevant imported security considerations under the selected mechanism. |
| D757 | 757-765 | text | I | Registry | out | Specification Required. Record service type, description and reference. |
| D773 | 773 | text | I | Registry | out | Review public permanent specification, unique identifier, data schema and required mode. |
| D777 | 777-796 | text | I | Registry | out | Four application subtypes, no parameters, binary compact JOSE, common template and IETF change control. |

### Table rules

Use the presence definitions R368.1–R371.1 with the failure override D373. A required success value of null still requires a present member. Apply the corresponding registration payload rows to updates via D510 and D658, changing the mode and authorization context there. The HTTP rows implement the recommendation at R304.1. Registry entries are administrative.

| ID | Service and direction | Member or state · condition · value | Role | Evidence | Disposition |
| --- | --- | --- | --- | --- | --- |
| T308 | HTTP | ILLEGAL_REQUEST_DATA → 400 | S | HTTP | rec |
| T309 | HTTP | UNAUTHORIZED → 401 | S | HTTP | rec |
| T310 | HTTP | ACCESS_DENIED → 403 | S | HTTP | rec |
| T311 | HTTP | ILLEGAL_STATE → 409 | S | HTTP | rec |
| T312 | HTTP | UNSUPPORTED_REQUEST_TYPE → 415 | S | HTTP | rec |
| T313 | HTTP | SERVER_ERROR → 500 | S | HTTP | rec |
| T314 | HTTP | TRY_LATER → 503 | S | HTTP | rec |
| T394 | session request | protocol · all · required | B | W6.6 G1 | goal |
| T395 | session request | p_data · all · required | B | W6.6 G1 J0 | goal |
| T396 | session request | state · all · required | B | W6.6 G1 | goal |
| T397 | session request | session_duration · first · optional | B | W6.6 G1 | goal |
| T398 | session request | task · first · optional | B | W6.6 G1 | goal |
| T406 | session response | success · all · required | B | W6.6 G1 | goal |
| T407 | session response | session_id · all · required on success · gap 14 | B | W6.6 G1 | goal |
| T408 | session response | p_data · all · required on success | B | W6.6 G1 J0 | goal |
| T409 | session response | task · last · required if requested | B | W6.6 G1 | goal |
| T410 | session response | session_expiration_time · last · required on success | B | W6.6 G1 | goal |
| T422 | registration request | protocol · all · required | B | W6.6 G7 | goal |
| T423 | registration request | p_data · all · required | B | W6.6 G7 J0 | goal |
| T424 | registration request | state · all · required | B | W6.6 G7 | goal |
| T425 | registration request | authorization · protocol · required | B | W6.6 G7 A3b | goal |
| T426 | registration request | authorization_type · protocol · optional | B | W6.6 G7 A3b | goal |
| T440 | registration response | success · all · required | B | W6.6 G7 | goal |
| T441 | registration response | p_data · all · required on success | B | W6.6 G7 J0 | goal |
| T451 | update request | protocol · all · required | B | W6.6 G7 | goal |
| T452 | update request | p_data · all · required | B | W6.6 G7 J0 | goal |
| T453 | update request | state · all · required | B | W6.6 G7 | goal |
| T459 | update response | success · all · required | B | W6.6 G7 | goal |
| T460 | update response | p_data · all · required on success | B | W6.6 G7 J0 | goal |
| T486 | OPAQUE session | evaluate · Request · AKE message 1 as Base64 encoded string | B | W6.6 G1 C5 J0 | goal |
| T487 | OPAQUE session | evaluate · Response · AKE message 2 as Base64 encoded string | B | W6.6 G1 C5 J0 | goal |
| T488 | OPAQUE session | finalize · Request · AKE message 3 as Base64 encoded string | B | W6.6 G1 C5 J0 | goal |
| T489 | OPAQUE session | finalize · Response · null | B | W6.6 G1 C5 J0 | goal |
| T501 | OPAQUE registration | evaluate · Request · Registration request as Base64 encoded string | B | W6.6 G7 C5 J0 | goal |
| T502 | OPAQUE registration | evaluate · Response · Registration response as Base64 encoded string | B | W6.6 G7 C5 J0 | goal |
| T503 | OPAQUE registration | finalize · Request · Registration record as Base64 encoded string | B | W6.6 G7 C5 J0 | goal |
| T504 | OPAQUE registration | finalize · Response · null | B | W6.6 G7 C5 J0 | goal |
| T548 | FIDO2 session | challenge · Request · Authentication challenge request as JSON object · T1 | B | G1 G2 W6.6 W7.5 (17) | open |
| T549 | FIDO2 session | challenge · Response · Authentication challenge response as JSON object | B | W6.6 G1 C6 J0 | goal |
| T550 | FIDO2 session | finalize · Request · Authentication finalize request as JSON object | B | W6.6 G1 C6 J0 | goal |
| T551 | FIDO2 session | finalize · Response · Authentication finalize response as JSON object | B | W6.6 G1 C6 J0 | goal |
| T614 | FIDO2 registration | challenge · Request · Registration challenge request as JSON object · T2 | B | G7 W6.6 W7.5 (18) | open |
| T615 | FIDO2 registration | challenge · Response · Registration challenge response as JSON object | B | W6.6 G7 C6 J0 | goal |
| T616 | FIDO2 registration | finalize · Request · Registration finalize request as JSON object | B | W6.6 G7 C6 J0 | goal |
| T617 | FIDO2 registration | finalize · Response · null | B | W6.6 G7 C6 J0 | goal |
| T769 | service registry | create_session — Authenticate the user's two factors and create a session | I | Registry | out |
| T770 | service registry | 2fa_registration — Register the user's second factor | I | Registry | out |
| T771 | service registry | 2fa_update — Update the user's second factor | I | Registry | out |
| T800 | media registry | r2ps-request+jws — An R2PS inner JWS carrying a service request. | I | Registry | out |
| T801 | media registry | r2ps-response+jws — An R2PS inner JWS carrying a service response. | I | Registry | out |
| T802 | media registry | r2ps-1fa — An R2PS outer JWE in 1FA protection mode. | I | Registry | out |
| T803 | media registry | r2ps-2fa — An R2PS outer JWE in 2FA protection mode. | I | Registry | out |

### Imported obligations

These are section-level contracts for the paths R2PS invokes. They include conditional steps when the corresponding feature is used. Unselected JOSE algorithms, general JSON serializations and unrelated WebAuthn extensions are outside this mapping. The complete referenced procedures govern each selected path. Verifier internals remain with the named provider until W6.7 and W7.2 settle the evidence boundary. The import IDs are local row IDs. Read A10 in the import ID column as WebAuthn assertion processing. In the evidence column A1–A10 and C1–C6 always refer to the assumption register.

- **J01–J17.** [JWS](https://www.rfc-editor.org/rfc/rfc7515.html#section-5), [JWE](https://www.rfc-editor.org/rfc/rfc7516.html#section-5), [JOSE algorithms](https://www.rfc-editor.org/rfc/rfc7518.html#section-4.6), [thumbprints](https://www.rfc-editor.org/rfc/rfc7638.html#section-3) and [base encodings](https://www.rfc-editor.org/rfc/rfc4648.html#section-4).
- **A01–A17.** [WebAuthn Level 3 registration](https://www.w3.org/TR/webauthn-3/#sctn-registering-a-new-credential), [assertion verification](https://www.w3.org/TR/webauthn-3/#sctn-verifying-assertion) and the [draft signing extension v4](https://yubicolabs.github.io/webauthn-sign-extension/4/). Step numbers refer to the Level 3 procedures consulted for this review. Pin the exact profile at W2.6. A stricter R2PS flag requirement still applies when a general ceremony offers alternatives.
- **O01–O18.** [RFC 9807](https://www.rfc-editor.org/rfc/rfc9807.html#section-5), including [configuration](https://www.rfc-editor.org/rfc/rfc9807.html#section-7) and [security considerations](https://www.rfc-editor.org/rfc/rfc9807.html#section-10). R2PS wire framing surrounds complete messages. The scope of the ideal interface still needs LN-O.
- **K01–K02.** [HKDF](https://www.rfc-editor.org/rfc/rfc5869.html#section-2) and [hash-to-curve](https://www.rfc-editor.org/rfc/rfc9380.html#section-8.2). The explicit HTTP obligation in R302.1 refers to [problem details](https://www.rfc-editor.org/rfc/rfc9457.html).

| ID | Source | Draft lines | Role | Evidence | Disposition | Applicable contract |
| --- | --- | --- | --- | --- | --- | --- |
| J01 | 7515 §§2–3,7.1 | 146,250 | B | G1 G4 J1 J2 | goal | Use three compact segments, UTF-8 protected object and original encoded header and payload for signing. |
| J02 | 7515 §§4,5.2 | 252–258 | B | G1 G4 J0 | goal | Validate JOSE syntax, unique understood header names and supported critical parameters. Apply R2PS stricter duplicate rejection to payloads separately. |
| J03 | 7515 §§4.1,5,10 | 250–256 | B | G1 G4 G9 C2 | goal | Explicit algorithm allowlist, trusted role-key lookup, key usage and algorithm compatibility. No unsecured or MAC substitution. |
| J04 | 7515 §§5.1–5.3,10 | 250–278 | B | C2 W7.1 | trust | Generate and verify signature over exact input, reject errors, compare names and strings under JOSE rules. No alternate serialization for verification. |
| J05 | 7515 §§6,8–10 | 255 | B | A3a A9 | trust | Select trustworthy keys by local scope, check certificate and key provenance where accepted. No implicit trust in an embedded or remotely referenced key. |
| J06 | 7516 §§3,7.1 | 146,200–243 | B | G3 J1 | goal | Five compact fields, no unprotected or per-recipient header, UTF-8 JSON, unpadded base64url and an empty encrypted-key field for both direct profiles. |
| J07 | 7516 §§4,5.2 | 207–243 | B | G2 G9 J0 | goal | Enforce alg and enc independently, required fields and critical parameter processing. Reject unsupported mandatory processing and invalid encodings. |
| J08 | 7516 §§4.1.3,5 | 146,200–243 | B | G3 PI-8 W6.6 | goal | Only process supported compression as profiled. Header integrity and authentication precede use of recovered plaintext. Account for observable length in the claimed profile. |
| J09 | 7516 §§5.1–5.3 | 200–243 | B | G3 C3 J2 | goal | Derive or select CEK by mode, validate sizes, use original encoded protected segment as associated data, require tag verification and reject failures. |
| J10 | 7516 §§5,11 | 146,200–245,300 | B | G3 C1 A6a A6b | trust | Enforce key lifetimes, randomness, key protection and error-handling contract. Validate inner JWS after outer processing. |
| J11 | 7518 §§3.4,6.2 | 254–256,520 | B | G1 G4 G9 C2 | goal | Match ECDSA curve, hash, point representation and fixed-width signature components to the selected JOSE algorithm. Convert external formats only under a defined adapter. |
| J12 | 7518 §§4.5,5.3 | 235–245 | B | G3 C3 G9 | goal | Direct mode requires the configured CEK, empty encrypted key, 256-bit key for A256GCM, 96-bit IV and 128-bit tag. Bound use per key in both directions. |
| J13 | 7518 §§4.6,6.2,8.8 | 218–231 | B | G3 G9 C4 | goal | Fresh sender ephemeral key, public-only epk, matching group and validated public coordinates, trusted static recipient. Direct mode selects the content algorithm and key size. |
| J14 | 7518 §§4.6.1–2 | 225–229 | B | G3 G8 K1 | goal | Party headers use base64url. Concat KDF takes decoded U and V octets, length-prefixed algorithm and party fields, SHA-256 and output length in bits. Gap 16 addresses identifier encoding. |
| J15 | 7518 §§5.3,8 | 218–245,749 | B | C1 C3 W7.1 | trust | Account for GCM uniqueness and invocation bounds, algorithm-specific key requirements and integrity. Fresh random draws still need collision accounting. |
| J16 | 7638 §§3–4 | 255 | C | G9 A3a | rec | When used, compute the thumbprint from the required public members in the prescribed ordering and UTF-8 representation, with a specified hash and encoding. |
| J17 | 4648 §§3–5 | 146,258,261 | B | W0 W6.6 | goal | Keep standard padded binary strings distinct from unpadded JOSE segments. Check alphabets, padding and canonical encoding per field. |
| A01 | WebAuthn §§5–7,13 | 514–529,606–651 | B | C6 W6.7 | trust | Profile RP ID, origins, challenge generation, timeouts, supported algorithms, extensions and allowed credential classes. Abort on failed required checks. |
| A02 | WebAuthn §7.1 steps 1–4 | 606–641 | B | G7 W6.7 | goal | Configure creation options and challenge, require successful creation and expected response type, retain extension outputs for processing. |
| A03 | WebAuthn §7.1 steps 5–11 | 635–645 | S | G7 W6.7 | goal | Decode original client data as required. Check creation type, decoded challenge binding and allowed origin, plus framing and top-origin conditions if present. |
| A04 | WebAuthn §7.1 steps 12–16 | 641–648 | S | G7 W6.7 | goal | Hash original client data, decode attestation CBOR, check RP ID hash and flags. R2PS requires both UP and UV for this ceremony. |
| A05 | WebAuthn §7.1 steps 17–20 | 641–651 | S | G7 G9 W6.7 | goal | Check backup-flag consistency, any applicable backup policy and membership of the credential algorithm in the offered set. |
| A06 | WebAuthn §7.1 steps 21–24, §8 | 641–649 | S | C6 W6.7 | trust | Select the attestation format, apply its verification procedure and validate trust anchors and attestation outcome under the declared policy. |
| A07 | WebAuthn §7.1 steps 25–27 | 651 | S | G7 G8 W6.7 | goal | Validate credential ID size and existing registrations. Match attested ID to the supplied ID. Construct the credential record including public key and authenticator state. |
| A08 | WebAuthn §7.1 steps 28–29 | 651–658 | S | G7 W6.7 | goal | Process extension results, store the accepted record for the correct account and apply G7 change authority at commit. |
| A09 | WebAuthn §7.2 steps 1–6 | 522–527,565–581 | B | G1 G8 W6.7 | goal | Prepare assertion options. Check returned response class, extension results, allowed credential list when present, account and user-handle bindings for the selected flow. |
| A10 | WebAuthn §7.2 steps 7–14 | 565–581 | S | G1 PI-F1 W6.7 | goal | Preserve authenticator bytes and client JSON. Check get type, issued challenge, origin and applicable cross-origin and top-origin conditions. |
| A11 | WebAuthn §7.2 steps 15–19 | 522–527,567 | S | G1 G5 W6.7 | goal | Check RP ID, UP, required UV and backup flags. Apply applicable stored backup eligibility and state policy. |
| A12 | WebAuthn §7.2 steps 20–21 | 526,579–581 | S | G1 C6 W6.7 | goal | Verify assertion under registered credential public key using authenticator data and hash of original client bytes. Preserve discrepancy at L526. |
| A13 | WebAuthn §7.2 steps 22–25 | 524–529,651 | S | G1 G5 W6.7 | goal | Process counter signal and extensions, update counter, backup and UV state as applicable, and finish only on success. A counter signal alone is not a retry bound. |
| A14 | WebAuthn §§6.1,6.5.5,13.4.3 | 559–581,627–651 | A | G1 G7 C6 | trust | Authenticator-data layout, flag meanings, applicable signature encoding and fresh trusted challenges. R2PS outer base64 differs from challenge encoding inside client data. |
| A15 | sign v4 §10.2.1 | 520 | B | G1 G9 A9 W6.7 | trust | If selected, use a distinct signing pair, authorized algorithm and UP/UV policy. Bind the signing public key and handle at creation, verifying signing-key attestation where used. |
| A16 | sign v4 §10.2.1 | 520 | B | G1 C2 W6.7 | goal | Use the proper ceremony input, exactly the allowed credential-ID map, correct key handle and signing argument format. Validate output against the exact JWS signing input and the CSK. This extension is a versioned draft. |
| A17 | WebAuthn §§5,6,9,13 | 516–529,641 | A | A8 A9 C6 | trust | Enforce local key and UV access rules, permitted extension processing, algorithm support, RP scoping and authentic flag semantics. A8 retry policy is a separately proposed assumption. |
| O01 | 9807 §§2–4 | 469–510 | B | G1 G3 C5 | trust | Use the configured serialization, lengths, group encodings, OPRF interface, key derivation and credential construction. Default absent identities to public keys. |
| O02 | 9807 §§4,10.6 | 491–510 | B | G3 G7 C5 | trust | Use authenticated envelope storage and recovery, bind identities and server key, enforce the envelope MAC property and discard intermediates on failed recovery. |
| O03 | 9807 §§5.1–5.2.1 | 493–502 | C | G7 C5 W7.2 | goal | Construct a valid registration request under the configured input profile and retain required client state only for the run. |
| O04 | 9807 §5.2.2 | 495–502 | S | G5 G6 G7 C5 | goal | Use the credential identifier and seed scoped to the registration and return the configured server public key. Gap 13 governs evaluation accounting. |
| O05 | 9807 §5.2.3 | 503–510 | B | G7 C5 | goal | Complete registration with matching identities and configuration, validate peer keys and store the accepted record only under change authority. |
| O06 | 9807 §§6.1,6.2.1 | 486 | C | G1 C5 | goal | Generate the first message with fresh client state and preserve the matching state through completion. |
| O07 | 9807 §§6.2.2,6.3 | 487 | S | G1 G5 C5 P9 | goal | Select the scoped record, key and credential response. Bind the server message and state to the exact incoming run. P9 covers accounting only. |
| O08 | 9807 §6.2.3 | 488 | C | G1 G3 C5 | goal | Recover credentials and verify the server before client completion or export-key use. Handle failure without establishing a session. |
| O09 | 9807 §6.2.4 | 488–489 | S | G1 PI-6 C5 | goal | Finish against the correct pending state. No session key on invalid client authentication. R2PS admission is separate. |
| O10 | 9807 §§6.3,8,10.9 | 486–489 | S | C5 W7.2 | trust | Specify unknown-record handling and the conditional simulated-response path for the enumeration-protection profile. |
| O11 | 9807 §6.4 | 469–489 | B | C5 G1 G3 | trust | For 3DH, follow key exchange, preamble, identities, context, transcript, distinct derived keys and confirmation checks on both endpoints. |
| O12 | 9807 §7 | 329,469,675 | D | G9 C5 | trust | Pin OPRF mode, groups, KSF, digest, KDF, MAC, context, security parameters and length compatibility. Respect group recommendation and any selected XOF output requirement. |
| O13 | 9807 §§8,9.1,10.3 | 469,681–710 | D | G8 C5 | rec | Fix credential identifiers, configured context and alternate identities. Specify whether the recommended identity binding of OPRF inputs applies to this profile. |
| O14 | 9807 §§9.2–3 | 478–489 | S | A1 PI-2 PI-3 PI-4 P9 | policy | Account for incomplete completion and process errors. The numbered budget rules are R2PS policy. P9 covers the stated accounting abstraction. |
| O15 | 9807 §§10.1–5 | 329,469–510 | B | G3 C5 | trust | Declare analysis scope, identities, export-key separation and permitted static-key usage. Multi-key and registration composition remain proof obligations. |
| O16 | 9807 §10.7 | 469–510 | B | G9 C5 W7.2 | goal | Validate peer public keys at registration and authentication, including ephemeral inputs. Enforce group-specific element and input validation. |
| O17 | 9807 §§10.8–13 | 675–710 | D | G5 G6 C5 A9 | trust | Declare stretching and salt profile, protect masked credential and long-term AKE state, preserve credential secrecy and separate any later credential authentication uses. |
| O18 | 9807 Apps A–B | 329,469 | D | C5 | out | Alternate key recovery and AKEs require separate profiles. An encrypting recovery variant needs authenticated encryption with key commitment. No substitution is assumed. |
| K01 | 5869 §§2–3 | 329,598,705–706 | B | G3 G6 C4 | goal | Specify digest, salt, IKM, extract/expand stages, domain label, info bytes, output size and separation for each selected use. |
| K02 | 9380 §§3,5,8.2 | 689–704 | C | G6 C4 | goal | Use the stated P-256 random-oracle suite with the profile’s exact input and domain, encodings and point validation. |

### Open editorial choices in the source inventory

T1 maps to gap 17 and T2 to gap 18, including update by reference at L658. Both schema choices remain open for the editors. The owner column gives the intended verification route.

| Candidate | Rows | Draft decision needed | Proposed route after clarification |
| --- | --- | --- | --- |
| T1 | T548, D553 | For FIDO2 session creation the challenge request row says JSON object, while the dedicated text specifies null. Recommend a present member with null and a matching table entry. Alternative: specify a request object and its fields. | Editors choose the schema, then W6.6 and W7.5 check the selected frame under G1/G2. |
| T2 | T614, R619.1, D621 | For FIDO2 registration the challenge request row says JSON object. The prose permits preferences and otherwise requires null. Recommend specifying object-or-null and the profile governing object contents. Alternative: defer the preferences option and specify null only. | Editors select the form, then W6.6 and W7.5 check the branches under G7. |

The five open rows reduce to these two schema choices. The W6.6 owner can enforce a selected schema once defined. J0 alone cannot decide either interpretation. Existing numbered issues, especially response presence under gap 14, remain tracked separately. The handling of an empty encrypted-key field, key-identifier hints and thumbprint alternatives remains under J1 and the corresponding profile checks.

**L3 reference only (24A, 25A).** The reference uses the scoped length-prefixed transcript described under G3 and requires a present `p_data` with JSON null for both challenge requests, including updates by reference. L1 retains `fi-ka` and an abstract challenge request. The editors still decide the wire schema and placement.

## eIDAS and EUDI — W1.6 draft for Peter’s review

This mapping takes the cited requirements as inputs. It concerns a remote wallet in which the wallet instance is the R2PS client and the WSCA is the R2PS server. The WSCD performs the protected operations under the WSCA’s authority. The deployment must identify those boundaries, the covered assets, every means of invoking their operations and the party responsible for each check. A goal names evidence to obtain. No row records a conformity finding.

### Identification at assurance level high

[Implementing Regulation (EU) 2015/1502, Annex](https://eur-lex.europa.eu/legal-content/EN/TXT/HTML/?uri=CELEX%3A02015R1502-20220711), consolidation of 11 July 2022. Apply the cumulative requirements to the electronic identification means in the notified scheme. The high profile below is a proposed instance of the same layered contract.

| Annex provision | Contract contribution | Evidence outside the protocol |
| --- | --- | --- |
| §1(2)(a)–(c), §2.2.1 low and substantial | G1, G2, G5, G7, A3a, A4 and A9. Bind at least two distinct factor categories to the holder. A device key contributes possession only with evidence of control of its use. A user-entered OPAQUE PIN contributes knowledge. DE-PWD adds no category of its own. | The issuer substantiates holder binding and control. For FIDO2 document the actual UV methods and fallbacks. A PIN may supply knowledge or a biometric may supply inherence. A UV flag alone does not distinguish them. Two signatures do not establish two categories. Assess common access paths and loss of control of either factor. |
| §2.2.1 high | G1, G5–G7, A8 where used and A9. Distinguish extraction from authority to use a protected key. | Demonstrate resistance to duplication, tampering and high attack potential, and the holder’s ability to protect the means against other users. Include recovery, administrative access and local enforcement. |
| §§2.2.2–2.2.4 | G7, A3a–d as applicable, A7a, PI-5–7 and enabled recovery and revocation clauses. Preserve invalidation and require fresh authority for replacement. | Issuance, delivery, activation, suspension, revocation, reactivation and renewal or replacement procedures belong to the scheme. Classify each update before applying §2.2.4. A factor change alone does not settle that question. |
| §2.3.1 low 1, substantial 1 | G1, G2, G4, G8, A2, A5, A7a/b and PI-1, PI-6. Require fresh dynamic authentication and verification of the means and its current validity before release of person identification data. | The releasing service checks scheme status and links the release to that verification. R2PS acceptance alone cannot establish validity with the issuer or enforcement at the relying party. |
| §2.3.1 low 2 | G3, PI-8 and A6a/b cover the stated observations and erasures. | Where the mechanism stores person identification data, demonstrate protection against loss and compromise, including offline analysis, in storage, backups and recovery. |
| §2.3.1 low 3, substantial 2 and high | G5 covers bounded guessing, G3 confidentiality, G1/G4 authentication, A2 replay, G2/G8/G9 binding and C1–C6 the applicable primitive contracts. Apply G6 only within its specified disclosure model. | Establish that subversion remains highly unlikely at high attack potential. Assess cumulative exposure, actual factor distributions, implementation and operational evidence. No numeric threshold follows from this mapping. |
| §§2.1 and 2.4 | A3 identifies trusted inputs. | Identity proofing, scheme governance, audit and organisational compliance are outside the R2PS proof. |

**Illustrative high profile for review.** Require 2FA for every covered release, check current validity at dispatch and allow one pending authentication per slot. Apply PI-1 and PI-5–8, the module for the selected mechanism and PI-O1–O3 only for enabled features. For OPAQUE use PI-2–4 with `N=2`, `K=4`, `B(h)=min(4,2(h+1))` and administrator-authorized reopening preserving charges. Only successful authentication resets the interval. For `J=1` interval and `H=1` reopening the G5p budget is four, including the unfinished interval. H bounds this experiment. Apply G5p anew across all relevant intervals. For FIDO2 require PI-F1 and, for the local bound, a proposed A8 contract of three local PIN attempts per verification window with no reset or bypass within it. A biometric method needs its own assessment. Example time limits in seconds are `W=60`, `S=5`, challenge and reservation lifetime 60 and session lifetime 300, subject to earlier invalidation and A5. These are review parameters, independent of the WSCA recommendation. Deployment evidence must justify each value. The regulation supplies none of these numbers.

**Attack potential.** Use the applicable evaluation method and record the target and version, Security Target, assumed environment, evaluation component and certificate scope supporting A8/A9 and G1/G5–G7. [CEM:2022 rev. 1, informative Annex B §B.6, Tables B.2–B.3](https://www.commoncriteriaportal.org/files/ccfiles/CEM2022R1.pdf#page=464) distinguishes estimated effort from resistance. In that method AVA_VAN.5 calls for resistance to High. Neither a retry count nor a non-exportable key establishes that rating. Evaluation of a component does not settle the assurance of the complete means.

### Wallet and WSCA obligations

[Implementing Regulation (EU) 2024/2979, Articles 3–5a and Annexes I and Ia](https://eur-lex.europa.eu/legal-content/EN/TXT/HTML/?uri=CELEX%3A02024R2979-20260811), consolidation of 11 August 2026.

| Provision | R2PS contribution and remaining responsibility |
| --- | --- |
| Art. 3(1), Art. 4(1) | G2 and PI-1 contribute to service gating. The wallet unit must gate the functions in eIDAS Art. 5a(4) until user authentication, except authentication for access itself. The provider shows use of at least one WSCD for critical assets under A9. |
| Art. 4(2) | G1–G4, G8, G9, A2, A3a, A7a/b, PI-8 and the applicable C contracts address integrity, authenticity and confidentiality. Cover both directions, errors, metadata, bootstrap and any other channels separately wherever outside the goals. Review all permitted disclosures. A weaker G3 variant requires its own assessment. |
| Art. 4(3), Art. 5(1)(b), (g) | Apply §2.2.1 above to covered high eID operations processing critical assets and to WSCA authentication in that setting. Assess the WSCA’s high design obligations under (g) independently. |
| Art. 5(1)(a) | G1, G2, A7a, PI-1 and PI-6. The WSCA must successfully authenticate the user before covered wallet cryptographic operations on WSCD-stored critical assets. Document the exception asset by asset for those needed to authenticate the user. A 1FA channel alone supplies no such user authentication. |
| Art. 5(1)(c)–(f) | Secure generation (A9), secure erasure capability (A6a/b, PI-7), private-key possession proofs (G1/G7 only for the corresponding keys and ceremonies) and lifetime private-key protection (A9, G6 in scope) need separate implementation evidence for all relevant assets and keys. |
| Art. 5(1)(h) | G2, A9 and PI-1 cover dispatch through the WSCA. Show separately that only WSCAs can execute the covered cryptographic and other critical-asset operations in high eID. Include direct administrative and wrapped-key operation paths even when extraction is impossible. |
| Art. 5(2), Annex I | Where a WSCA is provided to an embedded secure element, evidence of the listed or equivalent specifications belongs to the provider, outside R2PS. |
| Art. 5a, Annex Ia | A3a and G9 bind and enforce the role map for the Art. 4(2) channel. Separately assess every composition, parameter, use condition and validity date against the applicable ECCG Agreed Cryptographic Mechanisms. Record the edition used. [ENISA publication record](https://certification.enisa.europa.eu/publications/eucc-guidelines-cryptography_en), W1.1 review pin v3.0. Annex Ia gives no fixed edition. No suite is cleared here. |

### Sole control where a service claims an advanced electronic signature

[Regulation (EU) 910/2014, Art. 26(1)(a)–(d)](https://eur-lex.europa.eu/legal-content/EN/TXT/HTML/?uri=CELEX%3A02014R0910-20241018#art_26). For (c), the signatory must be able to use the signature creation data under their sole control with high confidence. G1, G2, G7, A3, A9 and PI-6 can support the authenticated request and authority chain. The signing service must separately substantiate signatory intent, binding to the precise data or approved batch, control of each signing operation and exclusion of independent use through recovery, delegation or administration. A request JWS authenticates a protocol request. It does not establish sole control of the document signing key. Unique linkage (a), identification (b) and detection of subsequent changes (d) require evidence from the signature service outside these goals. No qualified-signature conclusion follows.

## Sanity — W1.7 witness specifications, draft for Peter’s review

**Non-vacuity · W5.10 model obligation.** For each claimed branch and enabled variant require a concrete finite trace from an admissible initial state under a named conforming policy, with the branch’s actual antecedent true at an identified position. Show that its conclusion holds there. For universal prefix invariants check every prefix and exhibit a nonempty relevant event set. For rejections record an actual receipt and completed handler decision. For games exhibit a legal test selection and both reachable worlds. Never discharge a missing premise by implication alone. Existential reachability for a supporting instance does not assert progress for every policy. A policy that declines every request cannot serve as the positive witness.

### Portable input contract

The fenced manifest is pipe-delimited ASCII. Split each row into five fields, then split axes and steps on spaces. Expand independent axes by Cartesian product in the order written. The identifier and selected axis values form a unique case key. Use the same input in ACL2 and Lean. The check names in the final column denote the projections in the step dictionary under the corresponding goal. The antecedent is a required observation of the specified actions. Require every clause of the associated goal branch in addition to that observation. The driver acts on model inputs and checks emitted events and actual state snapshots. It must never insert the expected event as a premise. W1.8 at `67a5d5d` checks typed statements and concrete projections against the earlier `b7ae03c` text. Its 178 case keys retain open model verdicts. W5.10 owns generated histories, reachability, all-prefix checks and joint certification. Recheck the revised statements before relying on the earlier results.

| Axis | Ordered domain |
| --- | --- |
| N / O | N is a single 1FA case without a session. O is a single OPAQUE case. These axis names are independent of accounting limits. |
| A / F / T | A expands to FIDO2 platform, FIDO2 authenticator-managed CSK. F expands to OPAQUE followed by A. T expands to N followed by F. Use a distinct assertion key in both FIDO2 profiles. |
| D / B / C | D chooses request or response. B chooses left or right. C chooses service success or protected service error. |
| K / S | K chooses first enrolment, update or recovery. S chooses independently keyed registration, charged registration or refusal. |
| U | Homogeneous S384 or mixed roles. For the mixed abstract fixture select P-256 for CSK, P-384 for server signing and both keys of each ECDH pair, and P-256 for the WebAuthn credential. Use an OPAQUE profile explicitly supporting the selected derivation. Real device feasibility is separate. |

Use N as the default transport fixture for public service controls. For a capability-dependent case, including a scoped authenticator token, use an explicitly supporting profile. Track unavailable profiles and undecided variants as open, never successful. Use a separate public test configuration for the profile choice. No device claim follows from a symbolic fixture.

### Inputs shared by the two drivers

1. Start each row afresh. Provision contexts `c0,c1`, scoped peers `client0,server0`, distinct registrations and disjoint keys under A3a. Repeat local client, service and session labels across contexts. Default to `c0`. Each selected factor has generation `g0` in an active slot, no session and zero charges, except that every ENROL starts with an empty target, including G9factor, and RECOVER requires the blocked predecessor reached as specified below. Other slots and one unrelated client are sentinels. Both endpoints and external providers follow their contracts. Use a named initial-state constructor for previously registered credentials and supply an independent ENROL trace reaching it. Initialize A5 server time at 100, `W=20`, `S=0`, lifetime 10 for runs and grants, 40 for sessions and 5 for update sessions. Use the issue time of each object. Take ordinary steps without clock advance, except explicit expiry transitions. Deadlines are exclusive.
2. Model independent draws by fresh typed atoms indexed by case, role and counter, starting at zero. For paired privacy worlds use the same public fixture and draw schedule, independent of the bit. Use distinct draws across messages, including directions. A request at time `t` uses `iat=t`. Use distinct requests with fixed, valid schema. The reference handler `public` accepts only 1FA, `private` only 2FA, `unset` is absent. Provision registration and session creation as 1FA and update as 2FA. Permit two ordinary private calls in a reusable service task. Apply the same authenticated profile and single-valued parsing rules at each endpoint.
3. For the baseline instance use the documented WSCA recommendations with test parameters `N=2, K=4, H=1`, one pending run per slot and explicit administrator authority. `B(h)=min(4,2(h+1))`. H bounds the measured experiment only. Apply P1 and P4. Use P2 and P3 only as provisional example choices. A8’s example contract permits three local attempts per fixed window with no reset during that window. No empirical biometric probability is assumed. The G3 fixture has fixed public shape, no policy access to the private field and equal public outcomes. A4 applies throughout ordinary honest runs.
4. For W5.10 instantiate real constructors of the selected model for sending, delivery, parsing, key selection, verification and state transitions. Receipt takes only route and wire. An exchange comprises the local send and pending creation, distinct receipt, receiver processing, protected reply and distinct receipt and processing at the client. A step ends at quiescence of that exchange unless a pause is specified. Project a result as `case key, variant, policy, seed, ordered action list, ordered commits, event IDs, antecedent indices, pre/post projections, verdict`. Compare modulo a single consistent renaming of fresh atoms preserving aliasing and allocation order. Do not compare signature randomness. Compare exact authenticated bytes where both sides implement the byte layer.

### Case manifest

```text
id|axes|steps|antecedent|check
G1a|F|OPEN PAIR|two-accepts|distinct-sends
G1b|F|OPEN ONE|accepted|live-factor
G1effect|O|OPEN ONE EFFECT|external-commit|one-effect
G2one|N|PUBLIC|dispatch|mode-1
G2two|F|OPEN ONE|dispatch|mode-2
G2unknown|N|UNKNOWN|receipt|no-dispatch
G2forbidden|N|WRONGMODE|receipt|no-dispatch
G3key|F|OPEN ONE|matched|secret-session
G3cek|T D|START FLOW|protected|secret-cek
G3term|T D|START FLOW|protected|secret-data
G3p|T D B|START SELECT FLOW FOLLOW|challenge-sent|paired-view
G3err|T B|START SELECT ERROR FOLLOW|challenge-sent|paired-error
G3later1|N D|START FLOW ERASE LATE1|erased|secret-data
G3later2|F D|START FLOW END ERASE LATE2|erased|secret-data
G3policy|O B|OPEN SELECT ONE DISPLACE ERASE|displaced|terminal-view
G3revoke|O B|OPEN SELECT ONE REVOKE ERASE|revoked|terminal-view
G4a|T C|START REPLY|response-accepted|one-entry
G4b|T C|START REPLY|response-accepted|server-origin
G4update|F|UPDATE|final-response|one-entry
G4transport|N|TRANSPORT|transport-error|no-accept
G4expired|T|START DELAY|expired-pending|no-accept
G5o|O|ACCOUNT|charged|all-prefixes
G5p|O|ACCOUNT|intervals|mass-input
G5free|O|FREE|closed|budget-stable
G5unlock|O|ADMIN|reopened|one-lift
G5auto|O|AUTO|reopened|one-lift
G5block|O|BLOCK|blocked|final-closed
G5last|O|LASTOK|at-limit|reset-once
G5cancel|O|CANCELFIRST|pending-limit|cancelled
G5finish|O|FINISHFIRST|pending-limit|reset-once
G5down|O|DOWN|reopen-request|limit-preserved
G5other|O S|OTHER|registration-decision|key-scope
G5f|A|OPEN ONE|assertion|local-bound
G5token|A|TOKEN|scoped-authorization|token-scope
G5expired|A|EXPIRE|expired|terminal-challenge
G6a|O|SNAPSHOT|passive-disclosure|device-scope
G6b|O|DEVICEVIEW|passive-disclosure|device-bound-input
G7first|F|ENROL|first-commit|install
G7update|F|UPDATE|update-commit|replace
G7recover|F|RECOVER|recovery-commit|replace
G7fail|F K|ABANDON|no-commit|unchanged
G7unlock|O|ADMIN|reopened|same-generation
G7revoke|F|OPEN REVOKE|revoked|registration-ended
G7displace|F|OPEN DISPLACE|displaced|same-generation
G8a|T C|DUAL|paired-contexts|scoped-lookups
G8b|F|DUAL CHANGE|update-commit|other-unchanged
G8revoke|F|DUAL REVOKE|revoked|other-unchanged
G8displace|F|DUAL DISPLACE|displaced|other-unchanged
G9envelope|T C U|START REPLY|response-accepted|role-map
G9factor|F U|ENROL OPEN ONE|accepted|role-map
G9reject|N|MISMATCH|receipt|no-dispatch
```

### Step dictionary and expected projections

**Transport and agreement**

- `START` selects no session for N and performs `OPEN` otherwise. `OPEN` uses the chosen registered factor over 1FA. OPAQUE takes evaluate and finalize with verified KE3. FIDO2 takes challenge and finalize with a successful local verification and matching registered assertion. Check live binding, successful completion and admission before the next action. Use the same context and client for both phases.
- `PUBLIC` sends an ordinary 1FA request. `ONE` sends one 2FA service request under the created session. `PAIR` uses two distinct request nonces under that session. Interleave an honest exchange by the sentinel client between the two request sends and complete pending exchanges in reverse send order. Require two target acceptances with distinct matching send occurrences, independent verified signed inputs, one live factor session and one replay insertion per target receipt. `EFFECT` invokes a separate effect-commit fixture keyed to the preceding acceptance and checks exactly one external commit for it.
- `UNKNOWN`, `WRONGMODE` and `MISMATCH` submit, respectively, the absent type, the 2FA-only service in 1FA and an otherwise well-formed fixture carrying an algorithm outside its configured role map. Use the model’s typed conformance inputs. Require rejection of the actual receipt with no dispatch or acceptance. Positive mode cases check the independently recorded dispatch and map entry.
- `REPLY` completes one selected-mode exchange with class C. `TRANSPORT` supplies a client-local error input without a protected receipt. `DELAY` creates a pending entry with a local deadline two time units later, completes the server reply and withholds delivery until the client has processed its timeout. Require a real delivery observation and no client acceptance. No synchronization of the two clocks is assumed. Require no client acceptance for transport. For G4a start with the actual consumption and establish the unique eligible pending entry and its single consumption. For G4b compare the authenticated response with the earlier honest server output. Check same-request binding only under the additional gap 8a premise. G4update checks the single protected final reply and the pending entry before final client erasure. Mark protected error cases conditional on an agreed encoding.

**Privacy and terminal state**

- `SELECT` chooses one private service field with left and right byte values 0x41 and 0x42 respectively, encoded as single-character JSON strings in a fixed-size field. Keep public metadata, service, direction, outcome and authorized disclosure schedule fixed. For responses use one request whose service permits either response. `FLOW` performs one exchange and designates the D message. Without SELECT, use a fresh, initially private symbolic data atom instead. `ERROR` designates the protected service error response with the selected private field. `FOLLOW` performs another ordinary exchange of fixed public shape. Compare the allowed disclosure projection over both choices, record all observations and demonstrate reachable distinct choices. Do not equate randomized ciphertexts or infer indistinguishability from two runs.
- For G3s select the established session key, selected message CEK or private data term as named by the check. For G3p check `TestBound` against the actual selected send occurrence. Verify the model’s deduction predicate at each eligible prefix from creation. `END` closes the session and lets the client learn the end. `ERASE` completes the honest endpoint cleanup schedule and verifies both local observations for the selected material, including immediate erasures already performed. If there was no protected end notice, advance to the client’s independent timeout. `LATE1` permits only the named later sender signing-key disclosure, leaving the recipient agreement key protected. `LATE2` selects the G3f post-erasure snapshot of OPAQUE long-term AKE keys and registration database, or the FIDO2 credential, CSK and SSK signing authorities as applicable. Require matching completion, both erasure cutoffs and continuing secrecy of the private service term. Use no retained application copy. Record unproved profile premises as open. Require separate `LongTermExposure` observations for the admitted key disclosures, and `DBLeak` for the OPAQUE snapshot.
- `DISPLACE` admits an explicitly authorized exclusive replacement in the same slot using a fresh factor run. Configure the prior ordinary session as eligible for replacement. `REVOKE` applies authorized PI-O2 revocation to the target registration. Check simultaneous terminal state, erasure, context scope and lack of inherited session keys. G3policy and G3revoke require the observed lifecycle result to be independent of the private field. For those two rows SELECT applies to the request in ONE. G7 checks that displacement preserves the credential generation and that revocation never makes the old registration eligible again.

**Accounting and local verification**

Let `close` denote an honest authorized reservation and release followed by local cancellation before completion. Complete settlement. `pending` stops immediately after release. `success` performs a complete honest authentication with admission declined by fixture policy, so only the accounting interval changes. These inputs are deterministic abstract protocol actions. Write the expected projection as `(interval, charged, h)` starting at `(0,0,0)`. Check the actual release-to-charge association and `r ≤ charged ≤ B(h)` on every prefix. Keep a separate short-term count in the instance. Use the same pending generation and epoch until a committed transition changes it.

| Step | Schedule and expected observation |
| --- | --- |
| FREE | Perform one close. Check that the busy flag clears, the budget stays at `(0,1,0)` from release through settlement and no unlock occurs. |
| ADMIN | Two closes reach `(0,2,0)` and a temporary lock. Apply one authorized unlock. Expect `(0,2,1)`, a new epoch, zero short-term count and unchanged generation. |
| AUTO | Use a separate PI-O1 instance with automatic expiry at time 102, then run the same two closes. Advance to 102. Expect one applied lift with the ADMIN count projection and no administrator event. |
| ACCOUNT | ADMIN, success, close. Require `(0,3,1)` before successful completion, `(1,0,0)` after, then `(1,1,0)` at the unfinished interval. For G5p use `J=2` and a fixed independent uniform abstract distribution of size 16. The predeclared cap is 8 and its mass input is 1/2. Check these inputs only. |
| BLOCK / LASTOK | ADMIN, close, pending. At `(0,4,1)` no new reservation or unlock is available. For BLOCK let the pending run expire at its deadline, preserving the total and blocking the generation. For LASTOK complete it successfully before the deadline. Expect `(1,0,0)` once. |
| CANCELFIRST / FINISHFIRST | Close, pending. At `(0,2,0)` order one authorized lift and one successful completion both ways under P3. Lift first gives `(0,2,1)` with cancellation and no old completion. Completion first gives `(1,0,0)` and no effective lift. |
| DOWN | In a separate P1 fixture set `B(0)=2` and `B(i)=1` for positive `i`. After two closes propose a lift. Require refusal with unchanged `(0,2,0)`. |
| OTHER | Select the S branch over an already occupied slot. The independent profile requires an independent key reference and its justification, the covered profile requires one corresponding charge before release, and refusal has no output. Stop before any registration commit. |
| TOKEN / EXPIRE | TOKEN performs a successful local check and a permitted scoped token use for an honest ceremony. EXPIRE issues a challenge, then advances to its deadline. Check token permissions or terminal expiry as applicable. G5f requires a valid assertion, one consumed live challenge, and a local count within A8. |

**Device, credential, context and suite projections**

- `SNAPSHOT` observes the combined passive database event after honest OPAQUE setup with no released device output to the observer. Check empty target coverage and absence of target effective input in the observer’s deduction closure. `DEVICEVIEW` uses a separate abstract provider contract with one scoped, labelled authorized output before the snapshot and one after it. Use two distinct references. Require exactly two declared entitlements, the same references across aliases, and no inferred extraction. This checks G6b’s experiment inputs only. No raw device keys or human secrets are test inputs.

- For the revised G6 witnesses, distinguish the shared-key and dedicated-key profiles. Check channel provenance against actual agreement operations, and effective-input provenance against the permitted prior inventory and DE-PWD operations. Retain the original case names. Coverage of the new contract and both instances remains open.
- `ENROL` starts empty and completes a fresh authorized 1FA registration. `UPDATE` starts with the active credential, opens a task-specific session using that slot and completes the whole update under 2FA. `RECOVER` starts with a blocked generation and uses a fresh recovery grant over 1FA. For OPAQUE, also reach the blocked predecessor via BLOCK. For FIDO2 use the explicit optional block transition in a supporting instance. Exercise both mechanism rounds for the selected change. Expect one fresh installation, correct consumable authority, permanent invalidation of the old generation where present and no unrelated state change. `ABANDON` follows the selected K branch until just before installation and cancels. Require an actual concluded attempt with no replacement, preserving independent accounting and expiration effects.
- `DUAL` provisions the paired contexts, performs START and REPLY separately in each and interleaves their receipts while retaining the two scoped registration and key references. Use service success when C is absent. `CHANGE` opens the target update and commits as in UPDATE. Check G8a scoped resolution on both paths. For G8b and optional endings compare the other context’s complete protected-state projection before and after the target commit with no intervening time advance.
- For G9 compare the complete configured role set against the actual validated suite observations at every applicable receipt. Expand U independently of the mechanism. Include client and server signing, the applicable agreement pair, 2FA direct wrapping, credential and ephemeral keys where applicable. A supported role must have a positive observation, even if its algorithm is constant throughout the sample. Record the concrete derivation profile and feasibility of each role assignment for W5.10. For G9reject name the configured profile and mismatched input separately since the key has no U axis.

### Joint policy and review obligations

For W5.10 use one candidate instance across the positive cases with the same contract and state transition definitions. See [the witness matrix](WSCA-POLICY.md#candidate-witness-for-the-layered-contract). Instantiate both mechanisms, the three optional features, A8’s separate example and the G3 fixed-shape service. Additional AUTO, DOWN and OTHER variants have separate case labels. A reachability test for one combination does not establish joint conformance. Require the candidate to satisfy each of the twelve clauses on every applicable transition, including when decisions share records. Report any missing obligations individually. The accounting and challenge projections at `b26f0d5` do not certify the full combination.

**Controls.** Repeat the G2 positive mode case with an independently absent map entry, G5 accounting with an ordinary closure that frees scheduling capacity at a fixed budget, and the G4 local case with an expired pending entry. Require actual recorded rejection or unchanged accounting as appropriate. These are checks of statement sensitivity on abstract data. A2 versus PI-1 for duplicate acceptance and PI-5 versus PI-O1 for generation stability are candidates for redundancy review. Distinguish a hypothesis unused by one proof from an interface requirement that still applies. W1.8 records statement projections and leaves protocol reachability open. W5.10 must generate the traces, demonstrate each precondition and report the resulting state and verdict per case, including the extra controls separately from the 178 keys.
