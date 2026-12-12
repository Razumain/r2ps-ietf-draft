# R2PS formal-proof plan — round 1 review

Proceed with the goals package and a bounded proof spike. Start round 2 with the missing confidentiality theorem (R1-01), the FIDO key mismatch that can prevent an honest run (R1-06), and the missing transfer theorem between byte handlers, symbolic traces and computational games (R1-30). The WSCA recovery decision also requires changes to G5, G7 and LN2 (R1-05 and R1-08).

I checked the three review files against their Git blobs at `d0c9b2e` on 9950-proof. Draft line numbers below refer to `fc13cd404dd21aa8feff5feb450b952bde5ab846`. I used the revision 9 gaps snapshot with both December 11 updates to gap 2. Those updates describe WSCA policy. The other nine gaps are open. This is a review of proposed statements, source artifacts and acceptance criteria. The planned R2PS proofs have yet to be built. [Pinned draft](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd404dd21aa8feff5feb450b952bde5ab846/draft-santesson-r2ps.md) · [Published draft-04](https://datatracker.ietf.org/doc/html/draft-santesson-r2ps-04)

## PLAN.md

### R1-01 · critical · Payload confidentiality needs its own theorem

*Location — §§2, 4, 6.2 and 8, G3, PerfectCrypto and LN2.*

All four listed bad events can be absent while the encryption interface discloses its plaintext. Functional correctness and honest origins of accepted signatures and ciphertexts can still hold in that model. A probability bound on those four events therefore leaves G3 open. Symbolic non-derivability of a fresh atom also leaves open whether an observer can distinguish two chosen application payloads.

Give G3 an equal-length, left/right experiment for eligible request and response data. Specify allowed metadata, application outputs, challenge-session freshness, decryption queries and corruption. Prove an advantage bound using channel privacy and the appropriate key-exchange assumptions. For authentication, keep a separate event-correspondence theorem. Report which theorem each LN2 term discharges. [VCVio encryption games at the working pin](https://github.com/Verified-zkEVM/VCVio/tree/1527575/VCVio/CryptoFoundations) · [RFC 7516 §5.2](https://www.rfc-editor.org/rfc/rfc7516.html#section-5.2)

### R1-02 · major · Identify what authenticates the client in G1 and G2

*Location — §0, §2 G1/G2, §4, §5.1 and §5.6.*

In 1FA, the sender encrypts to the recipient's public key. The verified inner JWS supplies evidence of possession of the client signing key. An honest recipient's successful decryption alone gives no such evidence. G1 says the CSK signed the JWE header. The signed input actually contains encoded JWS segments, including a payload with a SHA-256 digest of the *transmitted encoded* outer header. The digest covers neither the IV nor the ciphertext.

Define distinct signature-verification, session-creation, service-acceptance and application-effect events. Require each eligible 2FA acceptance to match an earlier client send for the same context, client, signer, session, mode, service, nonce and agreed data. Define injectivity on those events and the expiry/task check at acceptance. Prove G2 against a separately specified service-mode policy, including dispatch of unsupported types. Use fresh **signed input** for the EUF-CMA provenance event. Ordinary ECDSA can admit multiple valid signatures for one input. An exact-signature provenance claim, especially if signature bytes enter the FIDO transcript, needs a separate argument. [Draft lines 200–278](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L200-L278) · [VCVio EUF-CMA and SUF-CMA definitions](https://github.com/Verified-zkEVM/VCVio/blob/1527575/VCVio/CryptoFoundations/SignatureAlg.lean)

### R1-03 · major · Specify the exposure schedule for forward secrecy

*Location — §2 G3, §§5.2–5.3, W5.2.*

The proposed oracle reveals a session key **after expiry**. A recorded 2FA ciphertext uses that very key as its CEK. If the oracle returns the test session's key, its earlier data is recoverable. Expiry is a clock transition. Erasure is a change to the secrets an endpoint can reveal. In 1FA, later disclosure of the recipient's static ECDH key also has different consequences.

Separate live-session secrecy, later compromise of long-term keys, and disclosure of a session key. Define matching sessions and actual erasure at both endpoints, including ephemeral or cached material sufficient to reconstruct the key. Permit post-completion long-term compromise in the forward-secrecy game and exclude disclosure of the test or matching key material. Give OPAQUE, FIDO ECDHE and 1FA their respective claims. [Draft lines 218–245](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L218-L245) · [RFC 9807 §10.2](https://www.rfc-editor.org/rfc/rfc9807.html#section-10.2)

### R1-04 · major · Bind G4 to an outstanding request and define replay state

*Location — §2 G1/G4, §§5.4, 5.6, 6.2 and LN3, gap 8.*

The response echoes the nonce and omits the request type and outer-header digest. The server's duplicate-nonce window and the client's pending-request table protect different transitions. A time window alone supplies neither an injective completion event nor at-most-once execution across concurrent workers. The draft also distinguishes successful protected responses from HTTP problem details.

Model a pending client request with peer/key, context, mode, session and expected response schema. Match and consume it on completion, or prove why repeated receipt has harmless semantics. Specify the replay-cache namespace, clock skew and retention, atomic check/insert, and crash or replica assumptions. Define precisely whether G4 covers authenticated service errors and how transport errors affect state. Keep *one accepted request* separate from *one durable application effect* unless the commit boundary is modelled. [Draft lines 258–302](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L258-L302)

### R1-05 · major · Derive the guessing budget from the WSCA policy

*Location — §2 G5, §§4, 5.3, 6.2 and LN2, W5.5, gap 2.*

The decision is **at most N failed attempts per credential between resets**, with three recommended. The recommended reset follows a successful login. It excludes timed and administrator resets. Recovery of a locked credential uses out-of-band-authorized re-registration. Three is therefore neither a protocol constant nor a lifetime budget. Counting only rejected final messages also misses an OPAQUE exchange abandoned after the server has supplied password-dependent evidence. RFC 9807 explicitly discusses this accounting. [RFC 9807 §9.2](https://www.rfc-editor.org/rfc/rfc9807.html#section-9.2)

Define an attempt against a credential generation and reset epoch. Specify when the WSCA reserves a try, handles an incomplete or concurrent exchange, commits success, locks the credential and persists the counter. Prove the number of useful evaluations up to first unauthorized success is at most the chosen budget under those rules. Bound cumulative opportunities across honest logins, credential generations and recovery.

For a known distribution, the optimal one-credential guess term is the mass of its most likely allowed guesses conditional on the adversary's prior information. For a uniform dictionary of size M this specializes to min(1, q/M). Three charged guesses against a uniformly generated six-digit PIN give 3/1,000,000 in **one epoch**. An allowed correct guess contributes to unauthorized acceptance even when `PerfectCrypto` holds. State the factor-only case as absence of service acceptance without the required honest-device signature, with its corruption exclusions. Give FIDO local UV and its authenticator policy a separate G5 statement.

### R1-06 · critical · Use the enrolled WebAuthn key for the assertion

*Location — §2 G1/G5, §§5.2–5.4 and 6.2, gaps 4–7, W4.1.*

Draft line 520 uses the CSK for the JWS. Line 526 also directs the server to use it for the ordinary assertion. Lines 606 and 651 enroll a credential public key for assertions. In the exact roaming `sign` extension cited by the draft, the arbitrary-data signing key and the WebAuthn credential key are explicitly distinct. A conforming honest authenticator can therefore fail the proposed verification. The plan's ideal `credsk` silently selects one interpretation. Draft line 536 also calls the FIDO key exchange out of scope while lines 595–598 prescribe it. [Draft FIDO profile](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L512-L598) · [Cited signing extension, v4](https://yubicolabs.github.io/webauthn-sign-extension/4/#sctn-sign-extension) · [WebAuthn assertion verification](https://www.w3.org/TR/webauthn-3/#sctn-verifying-assertion)

Specify the CSK, credential key and ECDH keys as different roles. Bind the credential ID and authorized key to the client/context at registration. Model the RP's challenge, origin, RP ID, type, UP/UV and token checks, and bind the agreed ephemeral keys, roles, profile, task and session in an unambiguous KDF transcript. Distinguish extraction, ordinary signing access and a fresh UV ceremony in corruption events. Require an honest end-to-end run for each supported platform/roaming profile, and settle the key-exchange scope with the authors.

### R1-07 · major · G6 depends on device operations as well as key extraction

*Location — §2 G6, §§5.1–5.3 and 5.6, gap 8, W5.6.*

Section 5.1 describes an attacker obtaining a raw DH secret. Section 5.3 instead grants the desired conclusion that offline tests need the CAK. The draft forbids exposing the raw secret and conditions hardening on the absence of arbitrary DE-PWD evaluations. A device can retain a non-exportable scalar while still exposing operations on it. A leak of records and OPRF secrets is also a narrower event than active control of a server holding all context keys.

Separate database disclosure, server control, device extraction and access to each allowed device operation. Specify validated points, the fixed-width affine x-coordinate, KDF inputs and purpose-specific outputs. State G6 as a bound or non-derivability property under that interface. Prove the cross-use lemma, or isolate keys and approve that profile. Keep the device access restriction visible as a deployment assumption. [Draft lines 675–710](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L675-L710) · [RFC 9380 §3.1](https://www.rfc-editor.org/rfc/rfc9380.html#section-3.1)

### R1-08 · major · Add authorized recovery as a third G7 transition

*Location — §2 G7, §§5.3–5.4, W4.2 and W5.4, gaps 2 and 3.*

G7 permits factor replacement only in a `2fa_update` session. The recommended lockout policy deliberately permits a new `2fa_registration` with out-of-band authorization. Conversely, building valid authorization into an ideal registration-write event makes the handler's authorization proof circular. The draft leaves provisioning of that authority to the deployment.

Give first enrolment into an empty slot, authenticated update under the current credential, and recovery of a locked credential three distinct transitions. Scope out-of-band recovery authorization to its intended client and context. Track credential generation, expiration and consumption of the authorization where required, and the postcondition for old sessions and counters. Check authorization at the actual commit point. Model a whole two-round update and completion once. Test reachability of legitimate recovery and continued lockout in the absence of recovery authority. [Bootstrap boundary](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L176-L184) · [Registration and update](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L414-L445) · [OPAQUE update](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L491-L510)

### R1-09 · major · G8 and G9 need observable context and algorithm checks

*Location — §2 G8/G9, §§5.1, 5.4 and 7, W4.3, gaps 1 and 10.*

Making keys, session IDs and suites separate atoms by construction can prove separation that the receiver never checks. Draft line 412 makes a session ID unique **within a context**. In 2FA, the outer `kid` carries that ID. A locally configured suite also supplies policy, while downgrade resistance depends on how parties obtain, select and validate that policy.

Use at least two contexts permitting the same local identifiers. Specify trusted context selection, lookup by context and key generation, role/direction, and validation of the actual JOSE algorithm, key type, curve, mode and header. Relate the parsed choices to the agreed suite. State G9 as enforcement of authenticated configuration unless a negotiated or changing configuration has its own downgrade theorem. Give mixed suites an explicit per-role mapping. [Draft lines 218–245](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L218-L245) · [Draft line 412](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L412) · [RFC 8725 §§3.1–3.4](https://www.rfc-editor.org/rfc/rfc8725.html#section-3.1)

### R1-10 · major · Specify how OPAQUE finalization selects the pending run

*Location — §§5.3–5.4, §6.2 and LN1, W3.2 and W7.3.*

The 1FA request table carries no `session_id`, the JWE `kid` selects the static recipient key, and the final OPAQUE request carries KE3. The server has returned a provisional session ID, but the draft gives no unambiguous dispatch rule for two in-flight runs for the same client and context. RFC 9807 finalizes against saved per-run state. An ideal operation indexed by an already-correct `sid` hides the obligation. RFC 9807 also identifies single-server-key and no-batching scope in the cited proof. [Draft lines 388–412](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L388-L412) · [Draft lines 478–489](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L478-L489) · [RFC 9807 §§6.4 and 10.2](https://www.rfc-editor.org/rfc/rfc9807.html#section-10.2)

Specify an authenticated continuation or a single-pending-run policy with precise cancellation, retry and expiry rules. Distinguish provisional allocation from final success. Bind the byte representations of OPAQUE identities to client and server/context, with an authenticated, confidential registration channel. State any multi-key, cross-context, corruption or composition assumption that exceeds the cited analysis.

### R1-11 · major · Validate the executable attacker against independent rules

*Location — §§5.1–5.2, 5.4 and 5.6, W3.2–3.3.*

Symmetry of one DH term supplies neither a complete deduction procedure for the proposed algebra nor completeness of the executable checker. Defining valid traces with that checker lets an omitted legal operation make every later goal easier. Section 5.1 also alternates between a three-argument symmetric constructor and an AEAD constructor with associated data.

Define sorted constructors, destructors and projections, public metadata, associated data, signature-message visibility, observable errors and allowed DH/point operations. Prove termination and soundness/completeness of the checker for an independent deduction judgment modulo the chosen equations. Define `parts` and attacker-readable knowledge separately, including key positions. Document which real operations the abstraction covers and why the rest are out of scope. [Paulson’s inductive method](https://www.cl.cam.ac.uk/techreports/UCAM-CL-TR-443.html) · [Tamarin equational theories](https://tamarin-prover.com/manual/master/book/004_cryptographic-messages.html)

### R1-12 · major · Specify three distinct key derivations in the suite table

*Location — §§5.1, 5.3, 6.2 and 7, especially lines 221, 225, 244–246, W7.2.*

1. JOSE direct ECDH-ES uses the SHA-256 Concat KDF. Section 6.2 puts it over HMAC. For A256GCM in direct mode its AlgorithmID identifies `A256GCM`. PartyUInfo, PartyVInfo and the output length also have prescribed encodings. Changing the curve leaves this JOSE algorithm definition intact. [RFC 7518 §4.6.2](https://www.rfc-editor.org/rfc/rfc7518.html#section-4.6.2)
2. The P-384/P-521 OPRF and hash-to-curve identifiers exist. An OPRF identifier supplies only one part of an OPAQUE-3DH configuration. With the proposed HKDF-SHA-384/512 choices, the OPAQUE session-secret lengths are 48/64 bytes. A256GCM requires 32. The draft permits direct use only for suitable output, and distinguishes derivation when necessary. Specify the full configuration, identities, KSF, a labelled 32-byte CEK derivation and credential-version compatibility. Use the session secret, keeping OPAQUE's separate client export key out of the channel interface. [RFC 9807 §§6.4.2 and 7](https://www.rfc-editor.org/rfc/rfc9807.html#section-6.4.2) · [Draft lines 321–329](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L321-L329) · [RFC 9497 suites](https://www.rfc-editor.org/rfc/rfc9497.html#section-4)
3. Give FIDO and DE-PWD their own byte-exact HKDF inputs, domain-separation tags, point encodings and length-limited transcripts. A secret-key HMAC PRF game alone supplies no extraction argument for a DH input under a public nonce or fixed salt. Keep the draft's fixed SHA-256 request-header digest explicit. Publish independent known-answer vectors for each profile and direction. [RFC 5869 §§3.3–3.4](https://www.rfc-editor.org/rfc/rfc5869.html#section-3.3) · [Draft DE-PWD profile](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L687-L710)

### R1-13 · major · Give LN2 a resource budget and a bad-event ledger

*Location — §4 and §8 LN1–LN2, especially lines 282–289, W8.2–8.4.*

For Q independent uniform b-bit draws, an upper bound on **any pair** colliding is Q(Q−1)/2^(b+1). The draft sets a minimum for request-nonce entropy, prescribes random 96-bit 2FA IVs, and requires session-ID uniqueness in a context. Those are different experiments. Within a 2FA key, the IV count includes both directions. Honest nonce echoes and repeated receipt do not constitute fresh draws. GCM also has a 128-bit tag and bounds involving verification attempts and processed blocks.

Define time, users, keys, sessions, queries, message lengths, sampling distributions and key lifetimes. Sum per-key IV collision terms and state how persistent uniqueness is enforced where applicable. Identify the source game, event and reduction loss for every term, including header/transcript hash binding, AEAD privacy and integrity with associated data, key derivation, authenticator credentials and token protection. Justify each multi-user multiplier and distinguish an aPAKE advantage that already accounts for guesses from the policy term in R1-05. Give one worked deployment budget after the assumptions are fixed. [Draft lines 735–751](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L735-L751) · [NIST SP 800-38D §§5, 8 and Appendix B](https://doi.org/10.6028/NIST.SP.800-38D)

### R1-14 · major · Separate curve strength, migration policy and device support

*Location — §7 lines 236–263, REUSE decisions, W2.4–2.5.*

The quoted 2^-192 and 2^-260 “per guess” confuse discrete-log work estimates with success probabilities. A blind uniform scalar guess has probability 1/order. A reduction needs a resource-dependent advantage for its specified problem. NIST's comparable classical strengths are 192 and 256 bits for the P-384 and P-521 ranges. IR 8547 and the December NIST statement concern migration of quantum-vulnerable algorithms, including these larger curves. They supply no P-256-specific classical weakening result. [NIST SP 800-57 Part 1, Table 2](https://doi.org/10.6028/NIST.SP.800-57pt1r5) · [Final IR 8547](https://doi.org/10.6028/NIST.IR.8547) · [NIST December statement](https://www.nist.gov/pqc/nist-statement-implications-recent-research-cryptographic-security)

Present S384/S521 as proposed profiles with a policy rationale. The base JWS text says ES256 **SHOULD** be used, the FIDO subprofile specifies ES256, and the published DE-PWD profile covers a P-256 CAK. Record capabilities per CSK, CAK, credential signer, server and ephemeral counterpart. Apple's published classical enclave interface and Android's documented StrongBox EC subset support P-256. A wrapped software key has a different use/extraction boundary. Any PQ migration also needs its own authentication, key exchange and factor-hardening model. [Draft lines 252–256](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L252-L256) · [Apple Secure Enclave](https://developer.apple.com/documentation/cryptokit/secureenclave/p256) · [Android StrongBox](https://developer.android.com/privacy-and-security/keystore#HardwareSecurityModule)

### R1-15 · major · Prove or record each ACL2 attachment obligation

*Location — §§1, 4 and 6.2, W7.1–7.2 and W7.6.*

An `encapsulate` witness establishes consistency of the logical constraints. A normal `defattach` for constrained functions has instantiated constraint and guard obligations and affects execution. A successful vector run neither discharges those obligations nor proves that foreign OPAQUE code implements the assumed API. Functional sign/verify correctness is itself a joint specification of two operations.

For each primitive, list its logical signature, admissibility witness, coupled constraints, guard obligations and actual attachment certificate. Give any foreign call an explicit contract, error behavior, randomness and memory assumptions, ABI/version and owner. Thread entropy and time through the executable state or inputs. Mark the reference theorem conditional on the remaining external contracts. Kestrel's HMAC attachment gives a small concrete example. [ACL2 DEFATTACH reference](https://acl2.org/doc/index-seo.php?xkey=ACL2____DEFATTACH) · [Pinned Kestrel attachment](https://github.com/acl2/acl2/blob/bc6f4f49/books/kestrel/crypto/attachments/hmac-sha-512.lisp)

### R1-16 · major · Scope the JSON round trip and prove acceptance on received bytes

*Location — §6.1 and §6.2 refinement, W6.2–6.6, gap 9.*

Kestrel's JSON value type admits all ACL2 rationals and object member lists with duplicate names. A finite JSON decimal cannot encode 1/3 exactly, and a duplicate-rejecting parser cannot return every such object value. Canonical sorting can also change list order. The value book describes its names and strings as ISO-8859-1, and the parser documents an omitted UTF-8 validation step. Full Unicode support needs an explicit representation. The encoder's left inverse leaves the handling of arbitrary received encodings open. [Kestrel value type](https://github.com/acl2/acl2/blob/bc6f4f49/books/kestrel/json/values.lisp) · [Pinned parser's stated scope](https://github.com/acl2/acl2/blob/bc6f4f49/books/kestrel/json-parser/parse-json.lisp#L18-L34) · [RFC 8259 §§4, 6, 8](https://www.rfc-editor.org/rfc/rfc8259.html)

Define encodable semantic values and object equality, the numeric domain, UTF-8 policy, uniqueness of decoded names at each applicable object, and the two base64 alphabets. Preserve original compact segments through JWS verification, JWE associated data and `jwe_hash`. Give the parser a partial abstraction with rejection, and prove that every accepted byte input has a well-formed interpretation and induces the declared state transition. [JWS signing input](https://www.rfc-editor.org/rfc/rfc7515.html#section-5.2) · [JWE validation](https://www.rfc-editor.org/rfc/rfc7516.html#section-5.2)

## WORKPLAN.md

### R1-17 · major · Make WP1 approval sensitive to an inaccurate statement

*Location — W1.2–1.9, W3.1, W4.5, PLAN §2 line 59.*

The table says corruption conditions are explicit, but the nine summaries omit most timing, parties and exclusions. W1.4 accepts prose and event formulas, W1.8 approves them, and W4.5 executes the sanity checks only after the tool choice. An honest trace can satisfy an implication whose accept premise is unreachable. One trace also cannot establish a privacy game or a guessing bound. A sufficient corruption condition can be redundant, so a counterexample for every removed condition may be impossible even for a correct theorem.

In WP1, type-check a small statement interface. For each goal record its claim type, role/mode, quantified adversary, parameters, meaningful observable outcome, time of corruption, variant, assumptions and exclusions. Require a witness reaching the actual antecedent for each relevant branch, including recovery. For G3/G5, check a well-formed distinguishing experiment or attempt-accounting invariant. Use a weakened-model check where informative and record redundant hypotheses for removal or justification. Approve an immutable statement **and its threat model** per goal. Reopen approval when a relevant policy, profile or spec clause changes.

### R1-18 · major · Complete the normative and regulatory traceability matrix

*Location — W1.1, W1.5–1.6 and W1.9, PLAN LN2.*

Searching only MUST, SHOULD and MUST NOT misses the draft's SHALL for HTTP errors, table-defined presence conditions, optional service branches and dependencies imported from JOSE and WebAuthn. The regulatory mapping also collapses distinct requirements. Regulation 2015/1502 Annex §2.2.1 concerns factor categories and the means' characteristics. §2.3.1 covers the authentication mechanism and high attack potential. Sole control in eIDAS Article 26(c) concerns advanced electronic signatures. A PIN-guess probability is one input to an assurance case. [Draft lines 298–302](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L298-L302) · [2015/1502, consolidated Annex](https://eur-lex.europa.eu/legal-content/EN/TXT/?uri=CELEX%3A02015R1502-20220711) · [eIDAS Article 26](https://eur-lex.europa.eu/eli/reg/2014/910)

Give each normative rule, profile choice and external obligation a versioned clause ID, enforcing role, disposition and evidence owner. Map wallet communication and WSCA obligations to the applicable provisions of 2024/2979, including Articles 4(2), 5, 5a and the mechanism list in Annex Ia. Keep hardware resistance, operational recovery, client non-storage and evaluation of attack potential as explicit evidence requirements. Identify which service would actually assert sole control. [2024/2979, consolidated August 2026](https://eur-lex.europa.eu/legal-content/EN/TXT/?uri=CELEX%3A02024R2979-20260811)

### R1-19 · major · Give the D-sym spike a decisive slice and a stopping rule

*Location — W3.1–3.4, PLAN §§4, 12 and 14.*

The timed risk is secrecy, attacker deduction and the bridge from arbitrary bytes. The spike chiefly asks for an honest G1 run and a local G2 policy check. Both candidates must currently build before W3.4 can decide, even if a port is demonstrably impractical. The plan also schedules gaps 1–3 in P1 while W3.2 and W3.3 exercise only gap 1.

Give each candidate the same initial engineering budget and inputs. After approval of the affected statements, exercise one secret-knowledge invariant, one nontrivial correspondence under interleaving, and one handler step from received bytes. Record toolchain port time, human proof effort, cold-build time, memory, assumptions and remaining obligations. Accept a documented failed spike as decision evidence. Budget suite implementation, WebAuthn codecs and the computational bridge separately. For scale, the Cryptis paper reports 3,112 lines of specifications and proofs in its 3,245-line OPAQUE case study alone. Use the team's spike measurements for the calendar estimate. [Christian et al., Table I](https://arxiv.org/html/2612.06040v1)

### R1-20 · major · Turn the phase descriptions into enforceable dependencies

*Location — W2.3–2.5, W5.1–5.7, W6.1, W7.2–7.6 and W8.1–8.6.*

| Affected work | Evidence in the tracker | Proposed dependency or exit |
|---|---|---|
| Fixed-variant proofs and handler contract | W5.2/.3/.4/.6 can certify before applicable fixes settle. W5.7 depends only on W2.3. W2.5 selects suites independently. | Name a frozen draft, per-goal gap dispositions, suite and model revision. Link proofs and contract to the relevant freeze. |
| Executable handlers and trust | W7.3 requires end-to-end execution but depends only on the abstract interface. W7.6 can finish after W7.4 without an audit of actual attachment versions. | Name witness implementations for an early run. Require W7.2, binding certificates and external contracts for the executable release. |
| LN2, LN3 and LN4 | W8.1 can start after W2.3 alone. W8.4 and W8.5 are siblings, W8.6 lacks a versioned L1 trace producer, and the P6 exit omits LN3. | State which LN3 lemmas LN2 uses and which are later generalizations. Pin the contract, trace schema, exporters and corpus before replay. Give required LN3 artifacts an exit. |
| Proof approvals | W3.1 names approval for G1/G2 while W1.8 lists the entire WP1 batch. Recovery changes G5/G7 again. | Track each approved goal hash, threat-model hash and affected variant. Invalidate only the affected approvals. |

### R1-21 · major · Budget the WebAuthn wire formats and verifier

*Location — W4.1–4.2, WP6, W7.2, PLAN §§5.3 and 6.2.*

“WebAuthn verification over ECDSA and L2” omits authenticator-data decoding, CBOR attestation objects, COSE public keys, attestation formats/trust policy and the hash of the received `clientDataJSON`. WebAuthn ES256 uses an ASN.1 DER signature. JOSE ES256 uses two fixed-width integers concatenated on the wire. Registration is in scope and the draft expressly requires attestation validation. [Draft lines 631–651](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L631-L651) · [WebAuthn signature formats](https://www.w3.org/TR/webauthn-3/#sctn-signature-attestation-types) · [JOSE ECDSA format](https://www.rfc-editor.org/rfc/rfc7518.html#section-3.4)

List the accepted formats, algorithm encodings, trust anchors or attestation policy, caller-visible errors and verified versus external code. Either add typed codec/verification obligations or accept a documented trusted verifier with tests on its exact boundary. Evaluate EverCBOR's covered CBOR/COSE subset against that list before building codecs. [EverParse CBOR artifact](https://github.com/project-everest/everparse/blob/master/README-cbor.md)

### R1-22 · major · Replace file-presence and “passes everything” gates with independent checks

*Location — W4.4–4.5, W7.5–7.6, W8.6, W9.3–9.4 and PLAN §6.3.*

W7.5 is done when vectors are committed. Two components sharing the same encoder can agree on the same error. A trace file's existence also checks neither its expected outcome nor its post-state. “Passes Kani” identifies no harness or domain.

Pin an independent producer/consumer and run interoperability in both directions. Add expected acceptance, rejection and state outcomes for each supported mode, direction and lifecycle branch. Include a profile's independent positive fixtures, recovery/lockout cases, and malformed input handled at the intended layer. Give each gate a command, corpus version, expected case counts, proof or harness names, resource bounds, and a fresh-checkout receipt on the approved revision. Audit transitive Lean axioms and ACL2 trust tags. Keep the empirical interop result distinct from the universal handler theorem. [IETF JOSE cookbook and machine-readable fixtures](https://github.com/ietf-jose/cookbook) · [Kani unwinding checks](https://model-checking.github.io/kani/tutorial-loop-unwinding.html)

## REUSE.md

### R1-23 · major · A machine-checked symbolic OPAQUE case study is available

*Location — “Published work” and “Not found”, lines 31–38, PLAN §3, W1.1 and W3.1.*

Christian et al., posted December 3, 2026, provide a Cryptis/Rocq development for OPAQUE with an HMQV instantiation. The artifact includes agreement, forward secrecy, compromise and offline-guessing results. The paper separately discusses a 3DH Tamarin comparison with different coverage. This materially changes the survey and the estimated cost of writing conjectures from scratch. [Authors’ paper](https://arxiv.org/abs/2612.06040) · [Pinned Cryptis artifact and proof files](https://github.com/arthuraa/cryptis/tree/60d04787d78f6d6295a61c884eb3ad15f428930d/examples/opaque)

Reuse its statements, threat scenarios and oracle interfaces in WP1. Record which instantiation and theorem each comparison covers. The unfilled target here is a computational realization of the **specified RFC 9807/R2PS composition**. The separately published CryptoVerif OEKE model is useful PAKE methodology for a different protocol. [OEKE authors’ model](https://bblanche.gitlabpages.inria.fr/CryptoVerif/OEKE/)

### R1-24 · major · DyLean has code and a directly relevant signed-DH example

*Location — “Lean” lines 28–30, PLAN §§3–4 and 14, W3.1–3.3.*

The authors publish DyLean. Revision `066c6f9` includes signed-DH security theorems and an honest-run witness. Its toolchain is Lean 4.37.0-rc1. The cited LeanDY revision targets 4.24.0-rc1, and the working VCVio pin uses 4.36.0. DyLean's example also exposes a concrete gate issue. Its security theorems and its native-evaluated sanity witness have different axiom footprints. [DyLean security theorems](https://github.com/BobDyLean/dylean/blob/066c6f9/Examples/SignedDH/SecurityTheorems.lean) · [Honest-run witness and axiom output](https://github.com/BobDyLean/dylean/blob/066c6f9/Examples/SignedDH/SanityChecks.lean) · [DyLean pin](https://github.com/BobDyLean/dylean/blob/066c6f9/lean-toolchain) · [LeanDY pin](https://github.com/SecPriv/leandy/blob/e070598/lean-toolchain)

Budget native-toolchain reproduction first and co-import/port work only where the chosen architecture requires it. Record the relevant theorem names, licenses and proof dependencies. Use kernel-checked evidence for witnesses required by the axiom gate, or explicitly treat those witnesses as executable tests.

### R1-25 · major · Match VCVio definitions to the exact reductions

*Location — “Searched” and “Decisions”, lines 11 and 46, PLAN §§3 and 8, W8.1–8.3.*

The survey examined `17c73b97` while the project proposes building against `1527575`. The latter already contains t-SDH and adaptive rational SDH definitions and a generic-group development. A signature-style SDH problem and Gap-CDH with a decisional oracle are distinct assumptions. Its UAKE definitions target one-way authentication and exclude compromise/forward-secrecy properties needed here. A UC namespace or an encryption game likewise supplies infrastructure, with substantive instantiation work remaining. [Pinned SDH definitions](https://github.com/Verified-zkEVM/VCVio/blob/1527575/VCVio/CryptoFoundations/HardnessAssumptions/SDH.lean) · [UAKE scope](https://github.com/Verified-zkEVM/VCVio/blob/1527575/VCVio/CryptoFoundations/AKE/UAKE/Defs.lean) · [UC computational framework](https://github.com/Verified-zkEVM/VCVio/blob/1527575/VCVio/Interaction/UC/Computational.lean)

Record declaration, revision, hypotheses and missing adapter for each import. Derive the required DH problem from the R2PS reduction before funding a new assumption. Prototype a nonce-respecting AEAD game with associated data and forgery checking, and use existing VCVio query-budget examples for the reduction bookkeeping. [Pinned reduction-budget example](https://github.com/Verified-zkEVM/VCVio/blob/1527575/Examples/PRFTagReader/ReductionBudgets.lean)

### R1-26 · major · Reclassify the FIDO2 evidence by proof method

*Location — “Published work” line 33, PLAN §3 and §5.3, W4.1 and W4.6.*

Bindel, Cremers and Zhao give computational games and reductions for WebAuthn 2 and CTAP 2.1. Calling their paper an executable symbolic WebAuthn model directs W4.1 to the wrong artifact. Guan et al. publish a ProVerif library and registration/authentication model files. Schrempp also supplies a Tamarin study of WebAuthn 2, CTAP 2.1 and human interaction. All predate the R2PS use of the raw-signing extension and its ECDHE transcript.

Use the computational papers, including Barbosa et al., to select the relevant security notions and assumptions. Use the actual ProVerif/Tamarin artifacts to explore the symbolic interface. List the changed version, key roles, UV policy and R2PS-specific bindings that require a new proof. [Bindel et al., authors’ publication](https://cispa.de/en/research/publications/71740-fido2-ctap-2.1-and-webauthn-2-provable-security-and-post-quantum-instantiation) · [Barbosa et al.](https://eprint.iacr.org/2020/756) · [Guan et al. artifact](https://github.com/CactiLab/FIDO2Verif) · [Schrempp, ETH](https://www.research-collection.ethz.ch/entities/publication/b0534f61-f14d-4ba2-8cc6-ba191ce1bb8d)

### R1-27 · minor · Credit the existing ACL2 lemmas and price the missing ones

*Location — “ACL2” lines 23–25, PLAN §3 and §6.2, W6.1 and W7.2.*

At `bc6f4f49`, the standard base64 book already proves decoding an encoded byte list returns that list, which yields encoder injectivity on its domain. It documents decoder permissiveness and lacks the URL variant. Kestrel has P-256 base/field-order primality material and a JSON parser-to-value bridge. Its deterministic secp256k1 book supplies signing functions. Generic point operations and a signing API still leave verifier correctness, accepted point encodings and joint sign/verify properties to establish. [Base64 theorem](https://github.com/acl2/acl2/blob/bc6f4f49/books/std/strings/base64.lisp#L848-L857) · [Prime books](https://github.com/acl2/acl2/tree/bc6f4f49/books/kestrel/crypto/primes) · [JSON bridge](https://github.com/acl2/acl2/blob/bc6f4f49/books/kestrel/json/parser-output-to-values.lisp) · [ECDSA signing interface](https://github.com/acl2/acl2/blob/bc6f4f49/books/kestrel/crypto/ecdsa/deterministic-ecdsa-secp256k1.lisp)

Log each asset as a definition, proved property, partial parameter set, or test fixture. Give negative search results a corpus, revision, search terms and date. Reuse the padded-base64 theorem, and scope new work to strict acceptance, base64url and the validated values and curves actually needed.

### R1-28 · minor · Reuse the sign-then-encrypt literature and JOSE fixtures

*Location — “Not found” and “Decisions”, lines 38 and 45, PLAN LN3, W7.5.*

The exact R2PS byte-level header-binding theorem remains a reasonable contribution. An, Dodis and Rabin already give a formal framework for joint signature/encryption, with insider and outsider distinctions. RFC 7520 §6 and the JOSE working-group repository provide an independent nested JWS/JWE fixture. Its algorithms differ from the R2PS profiles.

Reuse the adversary/identity distinctions and the nesting/serialization fixture. Give LN3 separate hypotheses for public-key 1FA and shared-key 2FA, signer identity, recipient, header-digest binding and key ownership. Record the exact theorem still needed. [An, Dodis and Rabin](https://www.iacr.org/archive/eurocrypt2002/23320080/adr.pdf) · [RFC 7520 §6](https://www.rfc-editor.org/rfc/rfc7520.html#section-6) · [JOSE cookbook](https://github.com/ietf-jose/cookbook)

### R1-29 · major · Verify assurance per library, backend and version

*Location — “Not found” line 39, PLAN §10 implementation table, W7.2 and W9.1–9.3.*

The `libcrux-aes` 0.0.10 release describes its AES-GCM code as awaiting verification. A project-level “verified” label overcredits that component. A reusable SPARK HKDF-SHA-256 implementation exists with runtime-error evidence and a generic other-hash package of different assurance. Fiat-Crypto's maintainers distinguish proofs of arithmetic from the trust placed in each target backend. None of those facts supplies a proof of an R2PS handler.

Inventory each candidate by release, enabled backend/features, precise property, assumptions and missing proofs. Compare the SPARK SHA-256 specialization and the extracted numerical kernels against W7.2 before estimating full reimplementation. Keep claims about the availability of one full-stack library distinct from the availability of individual components. [libcrux AES release](https://docs.rs/crate/libcrux-aes/0.0.10) · [SPARK HKDF project](https://github.com/b-erdem/hkdf_ada) · [Fiat-Crypto proof coverage](https://github.com/mit-plv/fiat-crypto#what-is-proven)

## Cross-cutting findings

### R1-30 · critical · Add a theorem that connects the real and symbolic executions

*Location — PLAN §§4, 6.2 and 8 LN2–LN4, WORKPLAN W7.4 and W8.3–8.6, REUSE line 30.*

The symbolic theorem quantifies over valid L1 traces. L3 projects byte handlers through α, and LN2 samples a different Lean experiment. Identical event names and finite replay establish agreement on examples only. Per-handler simulation also needs the initial state, arbitrary received bytes, rejection/no-output steps, stateful attacker observations and matching corruption/erasure events. The cited Lean soundness theorem concerns same-shape symbolic expressions and indistinguishability under specific encryption hypotheses. It supplies no ready theorem for this active, stateful multi-primitive protocol. [Soundness theorem in the authors’ artifact](https://github.com/ravst/SymbolicCryptographyLean/blob/main/SymbolicGarbledCircuitsInLean/Expression/ComputationalSemantics/Soundness.lean)

Give each goal a named transfer obligation. For trace safety, specify a state relation and construct the allowed symbolic execution for every eligible real execution outside the stated bad events, preserving the observations and violations at issue. For privacy, use an observational relation or a direct computational game. Show how a real adversary and its resources map to the experiment. Require a machine-checked bridge for an end-to-end *proved* claim, or name the exact correspondence that remains an assurance assumption. Put the bridge in WP7/WP8 with an owner and exit. A published Lean case study provides useful examples of separately named refinement, reduction and non-vacuity theorems. [Case-study theorem map](https://github.com/google-deepmind/code-verification/blob/main/docs/PAPER_MAP.md)

### R1-31 · major · Give each gap a closure test appropriate to its claim

*Location — PLAN §§5.5, 5.8 and 12, WORKPLAN W2.1–2.5 and W4.4, GAPS snapshot.*

P1 assigns gaps 1–3, the spike only names gap 1, and P2 asks for all gaps to have attack traces while omitting gap 8 from its list. Some rows concern a policy, an ambiguous profile or the ability of an honest run to complete. One invalidated trace is also weaker than a theorem for all fixed-variant runs. Use a versioned ledger with an approved disposition, owner, theorem or test and affected goal per row.

| Gap | Appropriate evidence for closure |
|---|---|
| 1 | Agreement and context binding for session lookup and OPAQUE identities, with an honest concurrent-run witness. |
| 2 | The adopted WSCA assumption, recommended reset/recovery transitions and the conditional budget of R1-05. Replace the stale MUST proposal in the decision view. |
| 3 | A complete two-round update succeeds and commits one credential change. Distinguish progress from unauthorized-replacement safety. |
| 4–5 | Distinct credential roles and relying-party verification obligations, with a successful ceremony and failed validation leaving state unchanged. |
| 6 | Draft line 569 already **requires** single use. Its window/IV example does not establish it. Prove atomic consumption through expiry and mark the example for clarification. |
| 7 | A frozen, unambiguous transcript grammar, injectivity on its legal inputs and both parties deriving the same key. |
| 8 | Split response binding/mode checking from CAK cross-use. Track separate owners and evidence for G4 and G6. |
| 9 | Duplicate detection on received JSON, including nested `data`. Test at L2 or extend the L1 representation to retain duplicates before interpretation. |
| 10 | Approve the per-role profile, demonstrate feasible devices and enforce allowed algorithms at the receiver. Treat optional future profiles as separate variants. |

### R1-32 · major · Choose the reference implementation and its assurance claim together

*Location — PLAN §§4, 10–11 and P5–P7, WORKPLAN WP6–WP9, REUSE tool decisions.*

The Lean branch points §6 toward Lean, leaves ACL2 L2/the reference oracle optional, and proposes proved Rust. WP6 and WP7 still require ACL2 and `defattach`, and W9.1 can select SPARK. Under the ACL2 branch a proved reference with a separately tested production implementation is coherent. Under the Lean branch the tracker lets the project finish without identifying any proved executable.

For each D-sym/D-impl pair, name the executable artifact, its semantics, refinement theorem, trusted interfaces and conformance-only outputs. Rust memory safety, a Kani result for a stated harness, and SPARK absence of runtime errors each cover specific properties. Proving application refinement needs functional contracts or simulation through the selected translator, supported language subset, compiler/model and external code. VCVio's hax examples and Aeneas interop have separate interfaces. Record which one transports each relevant function. [VCVio interop](https://github.com/Verified-zkEVM/VCVio/blob/1527575/Interop/README.md) · [hax trust assumptions](https://hax.cryspen.com/manual/faq/trust/) · [GNATprove assurance levels](https://docs.adacore.com/R/docs/gnat-25.1/spark2014/html/spark2014_ug/en/usage_scenarios.html) · [Kani proof harnesses](https://model-checking.github.io/kani/)

### R1-33 · minor · Evaluate tools by the evidence the project requires

*Location — PLAN §§5.7 and 11, WORKPLAN W3.4 and W4.6, REUSE survey.*

The prediction that ProVerif finds attacks within days has no project measurement. A symbolic correspondence result, an inconclusive search and a replayable Tamarin proof script have different meanings. There is also published Tamarin-to-implementation work generating I/O specifications for Gobra and VeriFast, demonstrated on a substantial part of WireGuard. Rocq has machine-checked computational frameworks such as SSProve and the Cryptis example in R1-23. EasyCrypt has its own proof system. Results in an external prover still require an explicit correspondence to the selected R2PS definitions.

Keep team expertise as a valid selection criterion. Record the supported fragment, state/concurrency coverage, proof replay or trusted solver, implementation connection and measured effort on the same slice. Treat ProVerif/Tamarin's symbolic results and a concrete computational bound as separate deliverables. [ProVerif project](https://bblanche.gitlabpages.inria.fr/proverif/) · [Tamarin implementation-refinement artifact](https://github.com/viperproject/protocol-verification-refinement) · [SSProve](https://github.com/SSProve/ssprove) · [EasyCrypt](https://easycrypt.gitlab.io/easycrypt-web/)

### What is sound

- Keeping design security and executable-handler refinement as distinct theorems gives reviewers a clear place to inspect each assumption.
- Pinning the draft and retaining named baseline and fixed variants makes spec decisions reproducible.
- Preserving the transmitted JOSE header for the request digest, distinguishing compact base64url from payload base64, and giving length-prefixing a theorem are good wire-level choices.
- Starting with goals, honest reachability, explicit compromise events and a comparable proof spike is a good use of effort once the exits above are tightened.
- Treating OPAQUE and WebAuthn as explicit interfaces, documenting the trust base and retaining regression replay alongside proofs gives the project a feasible first milestone.
