# R2PS formal proof plan

Status: planning, revision 4 (2026-12-11). Nothing is built yet. Baseline: `draft-santesson-r2ps.md` at upstream commit `fc13cd4` (draft dated 2026-10-30).

Revision 4 applies two rounds of critical review by a Codex agent and Peter's decisions. The review files are in `~/Documents/r2ps-review/` on Peter's Mac:
- `round1/REVIEW-codex.md`, R1-01 to R1-33;
- `round2/REVIEW-codex-round2.md`, R2-01 to R2-17;
- `round2/CONFIRM-codex.md`, the confirmation;
- `round1/RESPONSE-claude.md` and `round2/RESPONSE-claude-round2.md`, our responses.

The plan proves the security of R2PS, assuming its building blocks (OPAQUE, JWS, JWE, ECDSA, ECDH-ES, AES-GCM, HKDF, WebAuthn) are secure, and produces a proven reference implementation. Gaps are tracked in the living table [R2PS formal-proof gaps](https://claude.ai/artifact/AfQHcovSqxKcYZQZoeUkyd), which is authoritative for gap status (14 gaps on 2026-12-11).

## 0. Background for agents

**The protocol.** R2PS (Remote Two-factor Protected Services) is an IETF Internet-Draft by Stefan Santesson (IDsec Solutions) and Peter Altmann (SIROS Foundation). Clients send stateless requests to a remote service, for example a remote WSCA/WSCD for EUDI wallets.
- Each message is a JWS signed by the sender's context key, wrapped in a JWE.
- In 1FA mode, the JWE uses ECDH-ES to the recipient's static key, and the inner JWS shows possession of the device key.
- In 2FA mode, the JWE uses a session key from a second-factor protocol: OPAQUE for a PIN, or FIDO2 with user verification.
- DE-PWD hardens short PINs with a device-held key.

**The repo.** This directory is a clone of `github.com/Razumain/r2ps-ietf-draft`, which uses the standard i-d-template.
- The spec source is `draft-santesson-r2ps.md`. Line references are to upstream `fc13cd4`.
- All work is on the local branch `formal-proof`; `main` tracks upstream.
- Pushing is disabled on purpose. Never push, re-enable push or open a PR without Peter's explicit request.
- Commits use the identity `AltmannPeter <peter@siros.org>`, which is already in the repo config.

**The machine.** `9950-proof`, reached with `ssh peter@192.168.8.167`.
- ACL2 is at `~/acl2` (Kestrel books).
- Lean 4.36.0 is installed via elan. `~/mcp` has the VCVio and mathlib pins.
- `~/bin/gate.sh` shows the capped gate pattern. Receipts go to `~/receipts`.

**What to read first.**
1. `proofs/WORKPLAN.md`: items, dependencies, status. Update status in the same commit as the work, with the item id in the message.
2. `proofs/GOALS.md`: threat model and goal statements.
3. This plan.
4. `proofs/REUSE.md`: log your reuse search there before any proof.
5. The gaps table; ask Peter if you can't open it.

**Confidentiality.** The draft is public, so it may be delegated to third-party models. Statement approval, policy and spec decisions are Peter's.

## 1. Working rules

- **Where and how to commit.** On the 9950, local branch `formal-proof`, local commits only. Each spec fix that closes a gap is one commit to the draft.
- **Reuse first.** Before proving anything, search VCVio, DyLean, LeanDY, Mathlib, Kestrel and the other ACL2 books, Cryptis, published ProVerif, Tamarin, CryptoVerif and EasyCrypt models, and ePrint and arXiv.
  - Record each search in `proofs/REUSE.md`, classifying each asset as a definition, a proved property, a partial parameter set or a test fixture.
  - A negative result records corpus, revision, search terms and date.
  - A proof task without a `REUSE.md` entry does not start.
- **Trusted sources are used, not re-checked (Peter, 2026-12-11).** Well-established sources are cited and used as given, not re-verified: certified ACL2 and Kestrel books, published Lean libraries at their pins, RFCs, NIST and SEC standards (curve parameters, test vectors), Wycheproof, and peer-reviewed results. Effort goes into what is new to R2PS. Two exceptions:
  - mechanical obligations a prover itself requires, for example a primality certificate that a field library demands;
  - checking a citation, version or claim that a reviewer introduced, as opposed to the source itself.
- **Statements before proofs.** No proof of a goal starts until its statement and the threat model are approved, recorded as two hashes in `GOALS.md` (W1.8).
  - An approval reopens when a relevant policy, profile or spec clause changes.
  - Only affected approvals are invalidated.
- **Gates.** Every gate states:
  - a command;
  - an input corpus and its version;
  - expected case counts, or the names of the proofs and harnesses;
  - resource bounds;
  - a receipt from a fresh checkout of the approved revision, under `~/.local/bin/capped` and `proofs.slice`.

  ACL2 forbids `skip-proofs` and `defaxiom`, and trust tags are allowed only in audited attachment books. Lean forbids `sorry`, and its transitive axiom audit must show only `propext`, `Classical.choice` and `Quot.sound`. A sanity witness evaluated natively counts as an executable test, not as a proof.
- **Machine-auditable artefacts (Peter, 2026-12-12).** Everything an auditor needs lives under `proofs/`, so the future R2PS repository can be checked by machine. ACL2 books are certified in the repository checkout against the pinned books install (`~/acl2/books`, not a private copy). Their `.cert`, `.port` and `.cert.out` files are committed with the sources, and `acl2/MANIFEST.sha256` records the digests. Compiled `.fasl` files are not committed. Lean projects commit their `lake-manifest.json` and axiom-audit output. `AUDIT.md` says how to check the digests and re-certify from source. All reports live under `proofs/report/` (Peter, 2026-12-12). `report/CERTIFICATION.md` is the growing certification report: every certification batch adds an entry there, with its receipts in `acl2/receipts/` and the worker's own report archived unchanged under `report/certification/`. Review rounds go to `report/reviews/`, reuse reports to `report/reuse/`, and task handovers to `report/<task>/`.
- **What a release may claim.** Every implementation-level claim names the correspondence assumptions it rests on (section 4.3).

## 2. Security goals

`GOALS.md` holds the threat model, the assumptions (A1 onward) and, from W1.4, the precise statements. Each statement records:
- claim type, role and mode;
- the quantified adversary and the parameters;
- the observable outcome and the corruption timing;
- the spec variant, assumptions and exclusions;
- the spec clauses it relies on.

The summaries below are not the statements.

| ID | Goal | Claim type | Summary |
|----|------|-----------|---------|
| G1 | Server-side agreement | Correspondence, injective | When the server accepts a 2FA service request, there is an earlier matching client send. The match covers context, client, signer key, session, mode, service type, nonce, `data`, and `jwe_hash` (the digest of the encoded protected header; IV and ciphertext are not covered). The acceptance also requires a completed factor session, a task that allows the type, and an unexpired session. Provenance is over the signed input, not over the signature bytes, because ECDSA signatures are malleable. Attributes derived from the session or the digest are kept apart from fields the CSK signs directly. Each request is accepted at most once. |
| G2 | Mode enforcement | Receiver check | Dispatch follows an independent service-mode policy. A type that requires 2FA is never accepted under 1FA, and unknown types are rejected. |
| G3 | Confidentiality | Symbolic secrecy plus a computational privacy game | Symbolically: keys and eligible `data` are not derivable. Computationally: a left/right game over equal-length eligible payloads in both directions, with permitted metadata and queries. Forward secrecy covers matching endpoints, erasure, and corruption allowed after completion, per mechanism, with 1FA responses in scope. |
| G4 | Response authentication | Correspondence | The client accepts a response only if it matches a pending request entry (peer, context, mode, session, request identity). That entry is consumed on acceptance. Covers authenticated service responses and errors; transport errors are out of scope. |
| G5 | Bounded guessing | Accounting invariant plus a probability bound | Up to the first unauthorized acceptance or replacement, for one credential generation: useful evaluations ≤ the budget B(h) of any policy meeting the policy interface (section 5.6), where h counts budget-reopening events; section 7.4 is the recommended instance. Success probability ≤ the mass of the most likely allowed guesses, which is min(1, q/M) when uniform, plus the cryptographic deviation. FIDO has its own G5, for local UV under the authenticator's policy. |
| G6 | Server compromise | Conditional bound | After database disclosure (OPRF key and records), offline guessing needs access to the client's DE-PWD device operation. This holds under a stated device-operation interface; key extraction, signing access and UV-gated operations are separate corruptions. |
| G7 | Credential change | Authorization and commit | Three transitions change the credential generation:<br>1. first enrolment: empty slot plus out-of-band authorization;<br>2. update: current credential plus a `2fa_update` task over one complete two-round run;<br>3. recovery: blocked credential plus out-of-band authorization scoped to principal and context.<br>Each is one logical commit (section 5.4). |
| G8 | Context separation | Receiver check | With at least two contexts that share local identifiers, the receiver looks up keys and sessions per context, and nothing from one context is accepted in another. |
| G9 | Suite enforcement | Receiver check | The received JOSE algorithm, key type, curve, mode and header match the per-role suite map in the authenticated context configuration. This is enforcement of configuration, not resistance to downgrade in a negotiation. |

## 3. Reuse inventory (as corrected 2026-12-11)

`REUSE.md` holds the dated log, including the corrections made after review.

### ACL2 (books on the 9950, ACL2 `bc6f4f49`)
| Asset | Kind | Use | Missing |
|-------|------|-----|---------|
| Kestrel `crypto/sha-2` (224, 256, 384, 512) | definitions and tests | hashes, transcripts | none |
| Kestrel `crypto/hmac` (SHA-256, SHA-512); `crypto/attachments` | definitions; attachment examples | the HMAC used by HKDF | HMAC-SHA-384, HKDF |
| Kestrel `crypto/ecurve` (generic short-Weierstrass, secp256k1), `crypto/primes` (P-256 orders) | definitions; partial parameters | base for P-384 and P-521 | P-384 and P-521 parameters, verifier correctness, point validation and encodings |
| Kestrel `crypto/ecdsa` (deterministic secp256k1 signing) | signing definitions | template | verification, joint sign/verify properties, NIST curves |
| Kestrel `crypto/aes` block spec; `crypto/interfaces` (`definterface-*`) | definitions; the interface pattern | AES-256 block; L3 interfaces | GCM |
| `std/strings/base64` | a proved theorem: decoding an encoding gives back the input | padded base64 | strict acceptance, base64url without padding |
| Kestrel `json`, `json-parser`, the parser-to-value bridge | definitions | L2 | encodable value domain (the value type admits all rationals), UTF-8 validation, duplicate rejection |
| Kestrel `c/atc`, `java/atj` | code generators | possible | Ada or Rust |
| A Dolev–Yao library in ACL2 | none found | | everything |

### Lean 4 and other provers
| Asset | Kind | Use | Caveats |
|-------|------|-----|---------|
| [VCVio](https://github.com/Verified-zkEVM/VCV-io) at the build pin `1527575` (Lean 4.36.0): `SignatureAlg` (EUF-CMA, SUF-CMA), `SymmEncAlg`, `AsymmEncAlg`, `KeyEncapMech`, `MacAlg`, `PRF`, `HardnessAssumptions` (DLog, CDH, DDH, SDH, t-SDH), generic group model, `Interaction/UC`, reduction-budget examples | definitions and framework | LN1–LN2 | No AEAD-with-associated-data game. `AKE/UAKE` is one-way authentication only, with no compromise or forward secrecy. The DH assumption is chosen by the reduction (Gap-CDH is not present). Record imports at declaration level. |
| VCVio `Interop` (hax and Aeneas) | experimental bridge | Rust route | Small coverage; its own trust base |
| [DyLean](https://github.com/BobDyLean/dylean) `066c6f9` (Lean 4.37.0-rc1), [ePrint 2026/1493](https://eprint.iacr.org/2026/1493) | symbolic framework | primary Lean candidate for D-sym. Its SignedDH example has security theorems and an honest-run witness | Different toolchain. The witness's axiom footprint differs from its theorems', so treat witnesses as tests |
| [LeanDY](https://github.com/SecPriv/leandy) `e070598` (Lean 4.24.0-rc1, LGPL-3) | symbolic framework | alternative candidate | Needs a port; few examples |
| [Cryptis](https://github.com/arthuraa/cryptis/tree/60d04787d78f6d6295a61c884eb3ad15f428930d/examples/opaque) `60d0478` (Rocq/Iris), [arXiv 2612.06040](https://arxiv.org/abs/2612.06040) | machine-checked symbolic OPAQUE (HMQV instantiation): agreement, forward secrecy, compromise, offline guessing | reuse its statements, threat scenarios and oracle interfaces in WP1 | Different logic; not the RFC 9807 3DH composition |
| [Lean 4 symbolic-soundness formalisation, ePrint 2025/1700](https://eprint.iacr.org/2025/1700) | theorem for same-shape expressions under specific encryption hypotheses | prior art for C-P1 | Not a ready theorem for this active, stateful protocol |

### Published analyses and fixtures
| Work | Kind | Use |
|------|------|-----|
| OPAQUE UC proof (Jarecki, Krawczyk, Xu); RFC 9807 §9.2 and §10 | paper proof; guidance | aPAKE assumption and its scope (single server key, no batching); attempt accounting |
| [Barbosa et al., ePrint 2020/756](https://eprint.iacr.org/2020/756); [Bindel, Cremers, Zhao, ePrint 2022/1029](https://eprint.iacr.org/2022/1029) | **computational** proofs | security notions for the `fido2` mode |
| [Guan et al., FIDO2Verif](https://github.com/CactiLab/FIDO2Verif) (ProVerif); [Schrempp, ETH](https://www.research-collection.ethz.ch/entities/publication/b0534f61-f14d-4ba2-8cc6-ba191ce1bb8d) (Tamarin) | symbolic models | symbolic WebAuthn interface. Both predate R2PS's raw-signing extension and ECDHE transcript |
| OEKE in CryptoVerif | mechanised password-AKE proof | methodology |
| [An, Dodis, Rabin](https://www.iacr.org/archive/eurocrypt2002/23320080/adr.pdf) | formal framework for joint signature and encryption (insider and outsider) | the LN3 composition definitions |
| [RFC 7520 §6](https://www.rfc-editor.org/rfc/rfc7520.html#section-6), [JOSE cookbook](https://github.com/ietf-jose/cookbook) | fixtures | nested JWS/JWE test vectors (different algorithms) |
| [Tamarin-to-Gobra/VeriFast refinement](https://github.com/viperproject/protocol-verification-refinement), [EverParse CBOR](https://github.com/project-everest/everparse/blob/master/README-cbor.md), [DeepMind theorem map](https://github.com/google-deepmind/code-verification/blob/main/docs/PAPER_MAP.md) | leads | implementation refinement; CBOR and COSE codecs; examples of theorem structure |

## 4. Architecture

### 4.1 Three kinds of theorem
1. **Symbolic design theorems (L1).** All goals, against a Dolev–Yao attacker.
2. **Implementation refinement (L3 to L1).** Trace properties for the executable handlers.
3. **Computational theorems (Lean):**
   - an authenticity reduction bounding the authenticity bad events;
   - a G3 privacy game and reduction;
   - a G5 budget and probability theorem;
   - a G6 post-compromise bound where one is promised.

There is no global `PerfectCrypto`. Each needed good-event condition is its own predicate, for example `NoForgery(signer)`, `NoAEADForgery(key)`, `Fresh(nonce)` and `IVUnique(key)`, and each computational term says which predicate it discharges.

### 4.2 Transfer obligations
`PLAN.md` keeps one row per goal, filled in by W8.7. It names:
- the source and target semantics;
- the adversary and its resource overhead;
- the observations;
- whether the link is **checked** or **assumed**.

| Claim kind | What the link must show |
|------------|-------------------------|
| Safety (G1, G2, G4, G7, G8, G9) | Every real violation outside the goal's bad events induces a symbolic violation, covering initial state, rejection steps, exposure and erasure |
| Privacy (G3) | Both challenge experiments and the allowed leakage are preserved |
| Guessing (G5) | Every useful evaluation maps to an accounted event |
| G6 | A post-compromise claim of its own |

### 4.3 Assurance decision (Peter, 2026-12-11)
Start with **(a)**: the links between the ACL2 handlers, the symbolic model and the Lean computational model are **named correspondence assumptions**. Every implementation-level claim states them, and LN4 checks them by replaying traces. Finite replay checks examples, not the link.

Move to **(b)**, a checked bridge (a simulation proof, a certified translation, or a direct computational game over the implementation), only if needed; it then gets its own deliverable and budget. Sharing one logic is not sufficient on its own: two models in Lean still need a correspondence proof.

### 4.4 D-sym: where L1 lives
Open; decided by the P1 spike (W3.4).

| Option | For | Against |
|--------|-----|---------|
| ACL2 | Same system as L3, so the refinement is an ACL2 theorem; mature prover | Dolev–Yao library built from scratch |
| Lean (DyLean first, LeanDY second) | Reuse; same system as the computational proof and the Rust route | Toolchain differences (4.37-rc1, 4.24-rc1); the ACL2 L3 cannot refine a Lean L1 by an ACL2 theorem, so that link becomes an assumption under 4.3(a) |

### 4.5 Executables per branch
| D-sym | D-impl | Proved reference | Its refinement theorem | Production build | Assumed links |
|-------|--------|------------------|------------------------|------------------|---------------|
| ACL2 | Rust or SPARK | ACL2 L3 | L3 refines L1 (ACL2) | Rust or SPARK, conformance-tested | L1 to Lean |
| Lean | Rust | ACL2 L3 (conformance-tested), or Rust core extracted to Lean | for the Rust core, via hax/Aeneas against a Lean L1 | Rust | ACL2 L3 to Lean L1, if the ACL2 L3 is kept |
| Lean | SPARK | ACL2 L3 | none to the Lean L1 | SPARK, conformance-tested | ACL2 L3 to Lean L1 |

Every branch keeps a proved reference apart from a conformance-tested production build, and names which properties each covers. Rust memory safety, a Kani result for a stated harness and SPARK absence of runtime errors each cover specific properties only.

## 5. Symbolic part (L1)

### 5.1 Term algebra and attacker
- **Sorted constructors, destructors and projections:**
  - `pk`, `sign` (the signed input is visible), `hash`;
  - AEAD with associated data: `aead(k, iv, ad, m)`;
  - a DH sub-algebra over validated points: `pk(x)`, `h2c(m)` and attacker points, with `dh(a, pk(b)) = dh(b, pk(a))`;
  - KDFs with distinct purposes: `concatkdf` (JOSE, SHA-256), `hkdf` (labelled), `depwd`.
- **Public metadata, observable errors and the allowed device operations** are listed explicitly.
- **Deduction.** The deduction relation is defined inductively and independently. The executable checker `derivable-p` is proved terminating, sound and complete for that relation, modulo the equations:
  - for the spike's constructors in W3.2;
  - for the full algebra in W4.7, with a table of covered operations.
- **`parts` and readable knowledge** are defined separately.
- **The mapping** from concrete receiver operations to this algebra goes in the transfer table.

### 5.2 Corruption and device events
Corruption and device events are kept separate:
- `extract-device(C)`;
- `sign-access(C)`, an unrestricted signing API;
- `uv-op(C)`, a UV-gated operation;
- `depwd-op(C)`;
- `db-leak(ctx)`, the OPRF key and records;
- `server-control(ctx)`;
- `leak-factor(C)`;
- `reveal-session(sid)`, permitted only for sessions that neither are, nor match, the test session.

Erasure events at each endpoint remove the material that could rebuild a key, including ephemeral and cached state.

### 5.3 Ideal building blocks and profiles
- **OPAQUE, interface-level model (W4.9).** OPAQUE is modelled at the level of its OPRF and message flow, not its internal cryptography. The key exchange inside stays ideal. The model has:
  - **OPRF keys** per server seed, credential identifier and credential generation. Registration and login under the same identifier share a key (RFC 9807 §5.2.2 and §6.3.2). Both gap 13 variants are modelled: the identifier as in draft-04, and a generation-specific identifier.
  - **Registration:** evaluate, which is stateless with no authorization in draft-04 (L430), then finalize with a record and out-of-band authorization.
  - **Login:** KE1, KE2, KE3. The client learns the outcome at KE2 (RFC 9807 §9.2), so an honest client with a wrong PIN aborts there.
  - **Records and server compromise.** `db-leak` reveals the records and the OPRF seed, which allows offline testing of a candidate only through its effective password input.
  - **DE-PWD:** that input is `depwd(dh(d, h2c(pw)), context, client_id)`, so computing it for a guess needs the CAK device operation.
  - **Ideal guessing semantics.** Each useful evaluation under the active key is one tested candidate, and the attempt policy of section 7.4 charges it.
  - **Identities** bound at byte level to client and server or context; the full configuration is in section 7.3.
  - **Assumptions beyond the cited proof** are listed: multiple keys, cross-context use, and the registration-evaluate interface (gap 13).

  The statements and threat scenarios of Cryptis's OPAQUE case study are reused through W1.1.
- **WebAuthn.**
  - The CSK, the credential key and the ephemeral ECDH keys are distinct roles.
  - The draft's reading (assertion verified under the CSK) is a discrepancy variant; for the cited roaming extension the signing key is not the credential key.
  - Honest platform and roaming witnesses use the keys and API their profile actually supports.
  - The relying party checks challenge, origin, RP ID, type, UP, UV and the token.
- **FIDO session key.** The ECDHE and transcript follow gap 7's fix if gap 11 makes them normative. Otherwise they are delegated to a named profile, with the claims that depend on it listed.

### 5.4 Protocol state, traces and commit rules
- **Spec variants.** A `spec-variant` record carries one flag per gap disposition.
- **Replay contract (A2).**
  - Namespace: (context, client_id, nonce).
  - Retention covers the whole interval in which the same signed input can pass validation.
  - Check and insert are atomic.
  - Persistence and linearisability are assumed for every admitted execution; restart is out of scope.
  - At-most-once external effects only under an effect-commit contract.
- **Pending OPAQUE login (gap 12).** Lookup and consumption are bound to role, context, client, credential generation, protocol, phase, task and expiry. Two variants:
  - a single pending run per client and context;
  - an authenticated continuation carrying `session_id`.
- **Attempt accounting.** Through the policy interface (section 5.6). Section 7.4 is the recommended instance.
- **G7 commit rule.**
  - Each transition names the slot, the expected old generation, the new record and the operation.
  - The slot state is checked: empty, active, locked or blocked.
  - Out-of-band authorization is bound to principal, context and registration, and is single-use with expiry.
  - Validation, consumption, the generation change and invalidation of pending logins, challenges, reservations and update state form one logical commit. On failure the old generation is kept.
  - The update response is built under the old protected exchange.
  - An administrator unlock reopens a locked account. It is not a generation change.

### 5.5 Gap closure
A versioned ledger (W2.1) gives each gap its disposition, owner, closure evidence and affected goals. Examples:

| Gap | Closure evidence |
|-----|------------------|
| 1 | Agreement and context binding, with an honest concurrent-run witness |
| 2, 13 | The policy assumption A1, coverage of all evaluations under the active key, and the conditional budget |
| 3 | A complete two-round update commits exactly one change (progress kept apart from safety) |
| 4, 5, 11 | Distinct key roles and relying-party obligations; a successful ceremony; failed validation leaves state unchanged |
| 6 | Atomic single-use consumption until expiry |
| 7 | A frozen transcript grammar, injective on legal inputs; both sides derive the same key |
| 8a, 8b | Response binding and mode check (G4, plus G3 where it applies); CAK cross-use lemma (G6, plus G3 where it applies) |
| 9 | Duplicate detection on received JSON, nested `data` included (L2) |
| 10 | Approved per-role profile, a feasible device, receiver enforcement |
| 12 | Pending-login selection under the chosen variant |
| 14 | Reconciled failure-response schema, with failed responses covered by codec and handler tests |

### 5.6 Policy interface (Peter, 2026-12-12)
WSCA policy is a parameter of the model, not a fixed rule set. Each goal is proved for every policy that meets the interface below. A policy that meets it is acceptable, whatever its concrete rules.

**Interface (initial; refined in W1.11, approved with the goals in W1.9).** One contract in layers (Peter, 2026-12-12), not several alternative contracts. Every goal is proved once against the layers it uses. A WSCA policy satisfies the core, the module for each mechanism it enables, and the clause for each optional feature it offers. A feature it doesn't offer has no clause to satisfy.

*Core: every policy.*
- **PI-1, filter only.** A policy decision may reject, defer, lock, block or terminate. It never accepts: every acceptance still requires all protocol checks to pass. G1, G2, G4, G8 and G9 therefore hold for every policy.
- **PI-5, generation stability.** Policy actions never install a credential or change a generation. Only the G7 transitions do, under their authorization and the commit rule (section 5.4).
- **PI-6, atomic application.** Each policy decision is applied atomically with the state change it guards (A7a).
- **PI-7, termination is a session end.** A session that a policy terminates or invalidates ends for §Erasure exactly as at expiry.

*OPAQUE module: every OPAQUE slot.*
- **PI-2, charge before release.** Every evaluation under a slot's active OPRF key is charged to that slot's budget before its output (KE2) is released, or is provably independent of that key (gap 13).
- **PI-3, no refund.** Only a successful authentication in the current generation restores budget. Closing an attempt any other way, by failure, expiry or cancellation, never restores it.
- **PI-4, bounded reopening.** In one generation, the policy permits at most B(h) chargeable evaluations in each interval that ends with a successful authentication or is still open, including the interval before the first success, where h counts budget-reopening events in that interval. B is a function the policy declares. Reopening grants bounded additional capacity and is distinct from a refund (PI-3). G5 is stated in terms of B and a fixed bound H on h.

*FIDO2 module: every FIDO2 slot.*
- **PI-F1, single-use challenges.** The policy never relaxes atomic single-use consumption of a challenge until its expiry (gap 6). Guessing of the local verification secret is limited by the authenticator under its own policy. That is an assumption named in the FIDO2 G5 claim, not a WSCA policy obligation.

*Optional-feature clauses: only where the WSCA offers the feature.*
- **PI-O1, temporary unlock.** Each unlock is a reopening event counted in h (PI-4), is authorized under A3, and cannot lift a permanent block or change the generation (PI-5).
- **PI-O2, client revocation.** Revocation acts only as a filter (PI-1). It atomically invalidates every slot, pending attempt and session of the client in that context (PI-6), each invalidated session ends under PI-7, and the revoked registration can never authenticate again.
- **PI-O3, terminating other sessions.** Where admission policy terminates existing sessions, each termination is a session end (PI-7) and is applied atomically with the admission (PI-6). It never transfers a session's binding or keys to another session.

*Profiles and stronger claims.* A deployment profile, such as eIDAS high or the remote wallet, is an instance of the contract with its own values, so its concrete bounds follow from the generic theorems. A claim stronger than a base goal assumes the contract plus a named extra clause (PI-X1 and onward). Its theorem states that clause as a hypothesis, and the base goals do not depend on it.

**Conformance boundary.** The applicable layers are exactly what a WSCA policy document must satisfy to use R2PS safely. W1.11 drafts them as candidate normative requirements on WSCA policy for the draft ("a WSCA policy MUST …"), leaving the values to deployments.

**What stays in the proofs.** The interface, the threat model and assumptions, the protocol state, and the protocol behaviour the goals rely on: the slot key, generation invalidation, an update authorized by the target slot's own credential, and the gap dispositions.

**What moves out.** Concrete policy goes to `proofs/WSCA-POLICY.md` as recommendations: the values of N, K and H; the epoch scheme; session concurrency and exclusivity; the effect of a lock or block on sessions; revocation authority; wallet presentation rules; and the handling of an unconfirmed update. It feeds the draft's Security Considerations and deployment guidance. It is not gated by the W1.9 hashes, and changing it does not reopen a goal unless the changed policy no longer meets the interface.

**In the provers.**
- **ACL2:** the policy is a set of constrained functions introduced with `encapsulate`, whose constraints are the layers in use: one `encapsulate` for the core and one for each module and optional clause, so a theorem cites only the layers it needs. The goal theorems are proved about them. Functional instantiation turns each into a theorem about a concrete policy, after discharging the constraints for it.
- **Lean:** each layer is a structure of hypotheses, the core extended by each module and clause, and the goal theorems are universally quantified over the layers they use.
- **Witness:** the recommended policy (section 7.4) is shown to meet the interface (W1.8 for types, W4.4 in the model, W7.3 in the implementation), so the interface is satisfiable and the generic theorems are not vacuous.

## 6. Implementation part (L2, L3)

### 6.1 Layer L2: wire format
- **Values.** An encodable JSON domain (integers, plus a decimal policy if needed, not arbitrary rationals), semantic equality for objects and numbers, and strict UTF-8.
- **Duplicates.** Rejected at every object level (gap 9).
- **Base64.** Strict alphabets: base64url without padding for compact JOSE, standard padded base64 for payload members. The existing base64 theorem is reused.
- **Original bytes.** The compact segments are kept for JWS verification, JWE associated data and `jwe_hash`.
- **Partial parser.** Every accepted input has a well-formed interpretation, and every accepted or rejected input has a defined handler post-state.
- **`LP()` and transcripts.** Injectivity, plus α and γ.
- **WebAuthn (W6.7).** One of two:
  - proved codecs (authData, the hash of the received `clientDataJSON`, CBOR attestation objects, COSE keys, DER versus raw ECDSA);
  - a trusted verifier with boundary tests and a stated attestation policy.

  EverCBOR is to be evaluated.

### 6.2 Layer L3: implementation
- **Handlers.** Over bytes, with entropy and time threaded through inputs.
- **Crypto interfaces.** Parameterised by suite. For each primitive the attachment table records:
  - its logical signature and admissibility witness;
  - its coupled constraints (for example joint sign/verify);
  - its guard obligations and the attachment certificate.

  Foreign code (OPAQUE, and possibly the WebAuthn verifier) is an external contract covering error behaviour, randomness, memory, ABI and version, and owner. The reference theorem is conditional on these contracts.
- **Refinement.** Under the predicates of section 4.1. Witness implementations allow early development runs. The release gate needs the actual attachments or contracts.
- **Trust base.** In `TRUST.md`.

## 7. Cipher suites and policy

### 7.1 Rationale
Moving off P-256 is Peter's **policy decision**, taken ahead of migration timelines: NIST IR 8547 (final 2026-10-27), NIST's December statement, browser preferences. It is not a claimed classical break.
- Classical security strengths are 192 bits for P-384 and 256 bits for P-521 (SP 800-57).
- The suites here are proposed profiles. Today the draft says ES256 SHOULD, FIDO uses ES256, and DE-PWD covers a P-256 CAK.

### 7.2 Suites and device capability
| Suite | Signature | ECDH-ES (JOSE KDF) | Session-key KDF | AEAD | Role |
|-------|-----------|--------------------|-----------------|------|------|
| S384 | ES384 | P-384, Concat KDF SHA-256 (RFC 7518 §4.6.2) | HKDF-SHA-384 | A256GCM | Primary |
| S521 | ES512 (P-521) | P-521, Concat KDF SHA-256 | HKDF-SHA-512 | A256GCM | High assurance |
| S256 | ES256 | P-256, Concat KDF SHA-256 | HKDF-SHA-256 | A256GCM | Device hardware and legacy |
| PQ | ML-DSA | ML-KEM or hybrid | to define | A256GCM | Later; needs its own model |

- **Mixed suites accepted (Peter, 2026-12-11).** The context configuration holds a **per-role suite map**: server keys, CSK, CAK, credential signer, ephemeral keys. Device keys can then move from P-256 to P-384 without a protocol change.
- **Device support.** Apple's documented Secure Enclave API and Android's portable StrongBox subset support P-256 for EC today. Peter reports that Apple and Google are moving quickly to P-384. Capability is recorded per API, role and attestation tier. A wrapped software key has a different extraction boundary.

### 7.3 OPAQUE configuration and key derivation (gap 10)
- **The full RFC 9807 configuration:**
  - OPRF suite (P384-SHA384 or P521-SHA512 from RFC 9497);
  - KDF, MAC and hash;
  - KSF and its parameters;
  - Group and Context;
  - identities and a **credential identifier**, generation-specific per gap 13's recommendation;
  - credential-version mapping.
- **Session key to CEK.** The OPAQUE session key (48 or 64 bytes with HKDF-SHA-384 or -512) goes through a labelled HKDF to a 32-byte A256GCM CEK, with salt, label and encodings fixed. The export key stays out of the channel.
- **FIDO and DE-PWD** use byte-exact HKDF inputs, domain-separation tags and point encodings.
- **DH extraction.** A separate argument covers DH input under a public salt.
- **Vectors.** Known-answer vectors for each profile and direction.

### 7.4 Attempt policy (A1; Peter, 2026-12-11; WSCA policy, recommendations only)
This is the recommended instance of the policy interface (section 5.6), with B(h) = min(K, N(h+1)). The proofs do not depend on these values. The full recommendations move to `WSCA-POLICY.md` in W1.11.

- **Where a wrong PIN shows.** With standard OPAQUE, an honest client with a wrong PIN aborts after KE2, and an attacker never needs to send KE3. A wrong PIN is therefore seen only as a KE2 without a successful login.
- **Reservation.** An attempt is reserved atomically and idempotently before KE2 is released. It is keyed by context, credential generation, epoch, pending run and expiry, and charged at most once per tally.
- **Tally N.** After at most N KE2 without a successful login (N = 3 suggested), the WSCA takes a mitigating action of its choice, for example a lock with administrator unlock. An administrator unlock resets only this tally and cancels outstanding reservations from the old epoch.
- **Tally K.** A lifetime tally of KE2 without a successful login is reset **only** by a successful login. At K the credential is permanently blocked, and re-registration with out-of-band authorization is required.

  **Proposed clarification for Peter’s review (W1.11 P2).** Reaching K on reservation closes admission to new reservations and unlocks. The last live reservation may still finalize in its generation and epoch before expiry. Success resets the tallies once even if session admission fails. Failure, cancellation or expiry permanently blocks the generation. The original charge already accounts for a failed KE3. This is the intended reading of “at K” and “before exhaustion” for the provisional instance in WSCA-POLICY steps 3–4. The threshold K itself is unchanged.
- **Failed KE3** (failed client authentication from an authenticated device) counts toward both tallies.
- **Completion.** A reservation issued before exhaustion may finalize until it expires, but only in its own generation and epoch. A successful KE3 resets each tally once. A stale KE3 after a generation change is rejected.
- **Other evaluation interfaces.** Every evaluation under the active credential's OPRF key, registration evaluate included (gap 13), is charged or provably independent.
- **G5 bound:**
  - Up to the first unauthorized success, useful evaluations are at most min(K, N(U+1)) per interval between successes, where U is the number of administrator unlocks.
  - The probability term uses the fixed upper bound H on all events that reopen the budget.
  - Co-resident malware is a policy matter (TM-2).

## 8. Lean 4 part

Starts from the W2.6 freeze. Each item begins with a `REUSE.md` search.

- **LN1, the computational model.** A VCVio oracle computation, with each LN2 term given its sampling law and resource budget.
  - **Primitive games:**
    - VCVio's EUF-CMA (and SUF-CMA where signature bytes matter);
    - an AEAD-with-associated-data game with forgery checking, prototyped and contributed to VCVio;
    - a DH assumption selected by the reduction;
    - PRF, or a random oracle with a separate extraction argument.
  - **aPAKE.** Stated through `Interaction/UC` with an advantage parameter.
- **LN2, the authenticity reduction (W8.4).**
  - A ledger links each term to its source game, event and reduction loss.
  - The resource budget covers time, users, keys, sessions, queries, message lengths and key lifetimes.
  - Collisions are bounded per experiment by Q(Q−1)/2^(b+1), using each sampled value's actual law.
  - GCM bounds are per key, counting both directions and verification queries.
  - One worked deployment budget.
- **LN-P, G3 privacy (W8.8).** The left/right game and its reduction.
- **LN-O, scope of the OPAQUE assumption (W8.10).** Check whether the cited OPAQUE proof (Jarecki, Krawczyk, Xu; RFC 9807 §10) covers R2PS's composition, which has:
  - one server seed shared by many credentials, generations and contexts;
  - registration evaluate exposed as a separate interface;
  - the session key used as a channel key through the CEK derivation;
  - DE-PWD inputs.

  Two outcomes:
  - **Covered**, expected once gap 13 is fixed with generation-specific identifiers so that registration evaluate runs under an unrelated key. LN1 then uses the aPAKE assumption as a black box, with its scope stated.
  - **Not covered.** Model the OPRF in Lean under a one-more-Diffie–Hellman-style assumption chosen by the reduction, and prove what G5 needs with the extra interface. This is research-grade, and gets its own budget.

  W2.7 (the gap 13 decision) gates this item.
- **LN-G, G5 guessing (W8.9).** The budget and probability theorem of section 7.4, using the LN-O outcome. It depends directly on W2.7.
- **LN3, framework lemmas (W8.5).**
  - Separate claims for public-key 1FA and shared-key 2FA: signer, recipient, header binding and key ownership, using An–Dodis–Rabin's distinctions.
  - aPAKE key to channel; replay cache; nonce echo.
  - The lemmas LN2, LN-P and LN-G need are their predecessors.
- **LN4, replay (W8.6).** Consumes the pinned trace schema, both exporters, the frozen contract and the expected post-states.
- **Toolchain.** Lean 4.36.0 with the `~/mcp` pins; the capped gate; a transitive axiom audit.

## 9. Handler contract

`proofs/HANDLER-CONTRACT.md` is produced by W5.7 from the W2.6 freeze. For each message and role it gives the checks, state and outputs, including the suite check, the attempt reservation and the commit rules. Its hash is pinned for every consumer.

## 10. Implementation language

The table in section 4.5 sets the options. In every branch the assurance of each component is recorded by release, backend, property and missing proof.

| Option | Assurance | Notes |
|--------|-----------|-------|
| SPARK | GNATprove: no runtime errors, plus contracts | No proof link to Lean or ACL2 except contracts transcribed by hand. libsparkcrypto is dated. `hkdf_ada` has runtime-error evidence for HKDF-SHA-256. There is no SPARK P-384 or AES-GCM. Fits certified-module firmware. |
| Rust | Memory safety; Kani for named, bounded harnesses | hax and Aeneas lead into Lean (VCVio Interop, experimental). libcrux is verified per component: `libcrux-aes` 0.0.10 carries a "pre-verification" badge, and `libcrux-aead` 0.0.10 says AES-GCM "has not been formally verified yet". Fiat-crypto proves arithmetic, and trust depends on the backend. |
| Lean | Compiled | Not recommended as the implementation language |

D-impl (W9.1) depends on D-sym and on where the server runs. Rust and GNAT are not installed on the 9950 yet.

## 11. Tool choice

ProVerif and Tamarin give symbolic results, and their effort for this protocol has not been measured. They are an optional cross-check (W4.6) on the same slice, using the published FIDO2 artifacts.
- A correspondence result, an inconclusive search and a replayable proof script mean different things, and none is a computational bound.
- Tamarin-to-implementation refinement work exists as prior art.

Rocq is fully capable: SSProve, Cryptis (including the OPAQUE case study above), fiat-crypto and VST. It is not chosen because it is outside the team's toolchain and formal-prover; team expertise is a valid criterion. Results from any external prover need an explicit correspondence to the R2PS definitions.

## 12. Phases

| Phase | Content | Exit |
|-------|---------|------|
| P0 | Repo, plan, reuse survey, work plan, two review rounds | Done (revision 4) |
| P0b | WP1: threat model, events, typed statements, traceability, witnesses checked before approval | Approved statement and threat-model hashes per goal |
| P1 | D-sym spike with equal budgets: secrecy invariant, interleaved correspondence, one handler step on bytes; gap 1 | D-sym decided on recorded metrics; a documented failure counts |
| P2 | Full L1 (OPAQUE interface model, FIDO, G7 transitions, suites, attempt policy); W4.7 full deduction; attacks and witnesses for every open gap | Gap ledger complete; sanity specifications pass on the frozen model |
| P3 | Spec fixes; W2.6 freeze; G1–G9 symbolic proofs; handler contract | Proofs on the frozen variant |
| P4 | L2 wire format, including the W6.7 decision | Certified |
| P5 | L3 with actual attachments or contracts; refinement; independent interop | Release gate (section 1) |
| P6 | Lean: LN1, LN-O (OPAQUE scope), LN2, LN-P, LN-G, LN3, LN4, the transfer record | Theorems or named residual assumptions per goal |
| P7 | Production build and conformance harness | Independent peers each way; expected post-states |

## 13. Repository layout (planned)

```
proofs/
  PLAN.md  WORKPLAN.md  GOALS.md  REUSE.md  AUDIT.md
  report/                CERTIFICATION.md; certification/ reviews/ reuse/ and task handovers
  HANDLER-CONTRACT.md (P3)   TRUST.md (P5)   GAPS-LEDGER.md (W2.1)
  acl2/  model/ attacks/ proofs/ wire/ impl/ attachments/
  lean/                  LN1–LN4, LN-P, LN-G; and L1 if D-sym = Lean
  proverif/              optional cross-check
  traces/                trace schema, exported traces, vectors
```

## 14. Risks

| Risk | Mitigation |
|------|------------|
| Secrecy and deduction proofs are expensive (Cryptis's OPAQUE case study alone has about 3,100 lines of specifications and proofs) | The spike measures this; budgets come from those measurements |
| The correspondence assumptions are not enough for a release | Escalate to option (b) with its own budget |
| Gap 13 (registration-evaluate oracle) | Settle the credential identifier profile early (W2.7). Without a fix, the cited OPAQUE proof may not cover R2PS, and LN-O falls back to a research-grade OPRF model |
| Device hardware is P-256 today | Mixed suites with a per-role map |
| Spec churn | Spec variants and the W2.6 freeze |

## 15. Decision log

| Date | Decision | By |
|------|----------|----|
| 2026-12-11 | Guess limit is WSCA policy. Recommended: N KE2 without success, then a mitigating action; lifetime cap K reset only by success, then a permanent block; failed KE3 counts toward both; administrator unlock resets N only | Peter |
| 2026-12-11 | Assurance: start with named correspondence assumptions (a), escalate to a checked bridge (b) if needed | Peter |
| 2026-12-11 | Suites: mixed suites accepted, with a per-role map so device keys can move to P-384 | Peter |
| 2026-12-11 | Co-resident malware handling left to policy | Peter |
| 2026-12-11 | Well-established sources are used without re-checking them; effort goes to what is new | Peter |
| 2026-12-11 | Threat-model scope: insider clients and attacker-controlled contexts in scope; no TLS assumed; compliance tokens out of scope (trusted input by contract); metadata privacy out of scope; quantum attackers out until a PQ suite; secure-element physical attacks modelled only as key extraction | Peter |
| 2026-12-12 | W1.2a, party 1 of 9. Accepted the User description in GOALS §Parties as drafted at `38a995c`. | Peter |
| 2026-12-12 | W1.2a, party 2 of 9. Accepted the Client application description in GOALS §Parties as drafted at `38a995c`. | Peter |
| 2026-12-12 | W1.2a, party 3 of 9. Distinguish non-exportable keys with high attack resistance from all other keys. | Peter |
| 2026-12-12 | W1.2a, party 3 of 9. Approved the Device key store description with profile-dependent CAK use for DE-PWD. Address the separation of CAK uses in the later review of gap 8b. | Peter |
| 2026-12-12 | W1.2a, party 4 of 9. Approved the FIDO authenticator description. The client application relays registration to the WSCA. WebAuthn assertion signing and request JWS signing are distinct logical roles in both the platform and roaming profiles. | Peter |
| 2026-12-12 | W1.2a, all parties. Model access to specific key operations separately from access to raw key material. Treat extraction as an explicit event. | Peter |
| 2026-12-12 | W1.2a, party 5 of 9. Approved the R2PS server description in GOALS §Parties at `6f45bb5`, with the shared distinction between key custody, operation access and extraction. | Peter |
| 2026-12-12 | W1.2a, party 6 of 9. Approved the HSM backend description. Depending on the deployment, the HSM may protect both R2PS protocol keys and application-specific service keys. Their logical roles remain distinct. | Peter |
| 2026-12-12 | W1.2a, party 7 of 9. Approved the out-of-band authority description. The same organization may operate the authority and the R2PS server. A3 governs authorization issuance, delivery and strength. | Peter |
| 2026-12-12 | W1.2a, party 8 of 9. The HSM operator determines who may act as administrator for a temporary credential unlock and may designate any entity for this role. | Peter |
| 2026-12-12 | W1.2a, party 8 of 9. Approved the Administrator description in GOALS §Parties at `ae5789b`, including the limits on unlock authority under A1 and the authentication and audit contract under A3. | Peter |
| 2026-12-12 | W1.2a, party 9 of 9. Approved the configuration provider as a logical role. Each endpoint enforces the trusted context configuration, including the per-role suite map. Provisioning and establishing authenticity fall under A3. | Peter |
| 2026-12-12 | W1.2a, transient keys. Approved the revised inventory and lifetimes for 1FA and 2FA, distinguishing the current draft from the proposed OPAQUE profiles. | Peter |
| 2026-12-12 | W1.2a, 1FA recipient erasure. The recipient must destroy its derived CEK immediately after the decryption attempt, whether it succeeds or fails. The draft at *1FA mode*, L231, specifies only sender erasure. | Peter |
| 2026-12-12 | W1.2a, suite selection. S384 (P-384) is the primary suite and may also be used in high-assurance deployments. S521 (P-521) is optional. The role label for S521 in §7.2 does not impose a P-521 requirement for high assurance. | Peter |
| 2026-12-12 | W1.2a, per-role suites. Trusted configuration fixes the suite for each key role without negotiation during protocol execution. Both endpoints enforce the configured suites. P-256 is reserved for legacy and device compatibility. | Peter |
| 2026-12-12 | W1.2a approved in full. GOALS §Parties at `0f914ff` covers the nine parties, their key inventory, transient key lifetimes and per-role suite selection. | Peter |
| 2026-12-12 | W1.2b, party 1 of 9. Approved A4 on factor entry. The user supplies the OPAQUE knowledge factor only to the genuine client for the intended context and follows the authenticator’s local verification procedure for FIDO2. Factor disclosure is a separate event. | Peter |
| 2026-12-12 | W1.2b, party 2 of 9. The client may hold the knowledge factor only in volatile memory while the current operation needs it. It then erases the factor. Persistent copies, including encrypted copies, are excluded. | Peter |
| 2026-12-12 | W1.2b, party 2 of 9. Approved the client behaviour, including the pending-request checks proposed for G4. Retain fresh random 96-bit IVs and account for encryptions in both directions under a shared 2FA key when bounding IV collisions. | Peter |
| 2026-12-12 | W1.2b, party 3 of 9. The device key store protects keys and key operations and enforces any authentication requirements associated with each key. It has no knowledge of the protocol purpose of an operation. The implementation requirement in *Device-enhanced passwords*, L685, remains for gap 8b. | Peter |
| 2026-12-12 | W1.2b, party 3 of 9. Approved the device key store behaviour in GOALS at `4cd3182`, limited to protection of keys and operations and enforcement of per-key authentication requirements. | Peter |
| 2026-12-12 | W1.2a and W1.2b, party 4 of 9. Approved the revised FIDO authenticator wording in both sections. CSK management determines how the request JWS is signed, independently of authenticator attachment. Where the authenticator manages the CSK, it uses the WebAuthn `sign` extension. This revises the platform and roaming distinction in the earlier W1.2a decision. | Peter |
| 2026-12-12 | W1.2b, party 5 of 9. Approved the R2PS server behaviour at `0ceeb4d` for the reviewed variant, including verification of request signatures with the registered public CSK and FIDO2 assertions with the registered WebAuthn credential public key. The listed specification dependencies remain open. | Peter |
| 2026-12-12 | W1.2b, party 6 of 9. Describe the HSM in terms of key non-extraction and secure implementation of cryptographic operations. Leave service authorization in the server role. Peter identified PKCS#11 as the interface used in this deployment. | Peter |
| 2026-12-12 | W1.2b, party 6 of 9. Approved the HSM behaviour in GOALS at `e9eeb87`, covering non-extraction of protected private and secret keys, restrictions on access and key use, and secure execution of authorized cryptographic operations within the module. | Peter |
| 2026-12-12 | W1.2a and W1.2b, party 7 of 9. Approved the revised out-of-band authority role. Issuance and delivery of registration authorization data do not by themselves establish the identity or entitlement of the person presenting it. | Peter |
| 2026-12-12 | W1.2b, A3 and G7. Specify the actual authorization bindings under A3. The corresponding G7 guarantees depend on those bindings. The full out-of-band case in PLAN §5.4 requires binding to principal, context and registration, with expiry and single use. | Peter |
| 2026-12-12 | W1.2b, party 8 of 9. Approved the administrator behaviour at `701ebac`. The administrator may authorize a temporary credential unlock only as permitted by WSCA policy under A1. A3 governs administrator authentication and audit. | Peter |
| 2026-12-12 | W1.2b, party 9 of 9. Approved the configuration provider behaviour under A3, including consistent authenticated configuration for each context and its per-role suite assignments. | Peter |
| 2026-12-12 | W1.2b approved in full. GOALS §Honest behaviour at `4ef97d6` covers all nine parties, including A4 on factor entry. | Peter |
| 2026-12-12 | W1.2a–c. Rename the Administrator role to Credential administrator. Its authority remains limited to authorizing temporary credential unlocks under A1 and A3. | Peter |
| 2026-12-12 | W1.2c. Model credential administration, server administration and HSM administration as separate capabilities. A single entity may hold any combination of them. | Peter |
| 2026-12-12 | W1.2c approved in full. Peter approved GOALS §Attacker at `ddcc959` with the clarification on administrative access to HSM operations below. | Peter |
| 2026-12-12 | W1.2c, remote wallet deployment. The WSCA and HSM administrators can request substantially the same HSM operations. The WSCA administrator may have broader use of keys when the WSCA holds wrapped keys unavailable to the HSM administrator. Model effective access separately from possession of raw key material. | Peter |
| 2026-12-12 | W1.2f. Address the unspecified treatment of future request timestamps in the draft at *Inner JWS object*, L262. Make the future offset limit and its effect on A2 replay retention explicit in the clock proposal. | Peter |
| 2026-12-12 | W1.2f. Separate the trusted server time assumption A5 from deployment parameters and protocol rules. Require consistent decisions across server instances, accounting for clock differences. | Peter |
| 2026-12-12 | W1.2f. Retain inclusive timestamp bounds and make the exclusive replay removal condition explicit. Align the proposed specification amendment with A2 by making the replay decision atomic before attempt accounting or service execution. | Peter |
| 2026-12-12 | W1.2f and A3. Include expiry of time-limited out-of-band registration authorization and identify the governing time authority in the external trust contract. | Peter |
| 2026-12-12 | W1.2f approved in full. GOALS §Clock at `1078104` defines A5, deployment parameters, timestamp freshness, A2 replay retention and expiry, including the A3 time authority for registration authorization. | Peter |
| 2026-12-12 | Approved the proposed *Inner JWS object* amendment in GOALS §Clock at `1078104` for handover. Replace draft `fc13cd4` L262 and insert the request timestamp and atomic replay rules after L263. | Peter |
| 2026-12-12 | W1.2g, effective erasure. Define the effect on subsequent compromise of retained endpoint state. Physical memory sanitization remains an implementation responsibility. | Peter |
| 2026-12-12 | W1.2g, session termination. Order server erasure after final protected response construction, including credential updates. Client erasure follows final response processing, abandonment, local termination or timeout. | Peter |
| 2026-12-12 | W1.2g, OPAQUE. Distinguish temporary run state, session keys, the export key and persistent records and secrets. Discard the export key immediately unless it has a defined application-specific purpose. | Peter |
| 2026-12-12 | W1.2g, 1FA. Both endpoints erase the ECDH shared secret and secret intermediates immediately after CEK derivation. | Peter |
| 2026-12-12 | W1.2g and W1.2h. Move reservation closure and retained accounting state to §State and cross-reference §Erasure for temporary secrets. | Peter |
| 2026-12-12 | W1.2g, forward secrecy. Assess G3 separately by mechanism and direction. In 1FA transient erasure alone does not cover subsequent compromise of the recipient's static agreement key. | Peter |
| 2026-12-12 | W1.2g, A6a and A6b. Separate client and server erasure assumptions. Each claim depends only on the relevant endpoint erasure events. | Peter |
| 2026-12-12 | W1.2g approved in full. GOALS §Erasure at `6e54e96` covers A6a and A6b, transient secrets, OPAQUE state, session termination and the scope of forward secrecy. | Peter |
| 2026-12-12 | W1.2h, OPAQUE attempt concurrency. The WSCA permits only one active authentication attempt at a time. Concurrent attempts against the same A1 tallies are excluded. | Peter |
| 2026-12-12 | W1.2h, service scope. A single 2FA session can cover a service's agreed set of exchanges within a security context. Batch document signing, multiple credential issuance and key provisioning can each be bundled as one client-facing service. | Peter |
| 2026-12-12 | W1.2h, wallet presentations. Each presentation requires its own 2FA session. A device signature for one relying party cannot be reused for another. | Peter |
| 2026-12-12 | W1.2h, mutual permission. The server applies trusted context and task policy. Within a credential slot, the new session and every existing session must permit concurrency. Sessions are exclusive by default. No client-controlled flag grants permission. | Peter |
| 2026-12-12 | W1.2h, ordinary session conflicts. An existing exclusive session prevents another ordinary session. A new exclusive session may replace concurrent sessions only under an explicit termination policy. Otherwise the server rejects the conflicting session. | Peter |
| 2026-12-12 | W1.2h, credential update. Successfully establishing an exclusive `2fa_update` session, including for a PIN change, terminates all other sessions for the affected credential slot. Failed authentication leaves existing sessions intact. Abandoning the update after establishment does not restore terminated sessions. | Peter |
| 2026-12-12 | W1.2h, generation change. Invalidate sessions associated with the superseded credential generation. The existing update exchange may protect its final response under §Erasure. | Peter |
| 2026-12-12 | W1.2h, review point 2. Apply the single active authentication attempt rule to both OPAQUE and FIDO2. A pending FIDO2 authentication challenge counts as an active attempt. A1 tallies remain OPAQUE-specific. | Peter |
| 2026-12-12 | W1.2h, review point 3. Established sessions survive a temporary credential lock under their existing conditions. | Peter |
| 2026-12-12 | W1.2h, review point 4. A permanent credential block immediately terminates all sessions for that slot, including credential-update sessions. | Peter |
| 2026-12-12 | W1.2h, review point 5. Successful OPAQUE authentication resets both tallies once even if subsequent session admission is refused. | Peter |
| 2026-12-12 | W1.2h, review point 6. Reject a second credential-update session while an update session is active for the slot. | Peter |
| 2026-12-12 | W1.2h, review point 7. A credential-update session has a short, deployment-defined lifetime that cannot be extended. | Peter |
| 2026-12-12 | W1.2h, review point 8. Loss of the final update response leaves a committed change intact. The client treats the outcome as indeterminate. Recovery is outside this model. Peter suggested delivering the outcome when the client next comes online. | Peter |
| 2026-12-12 | W1.2h, review point 1 clarified. A client may register one current credential per mechanism in a context. One OPAQUE credential with DE-PWD and one FIDO2 credential may coexist on the same phone. Multiple roaming authenticators are permitted as separately registered R2PS clients. | Peter |
| 2026-12-12 | W1.2h, review point 8 clarification. The resource operator can inform the app by push or another channel. A fresh 1FA exchange may convey the outcome where permitted. Client access to WSCA or WSCD services always requires at least 1FA. | Peter |
| 2026-12-12 | W1.2h, credential lifecycle. Credential-update exclusivity and termination on replacement or permanent block apply only to the affected slot. A PIN change leaves FIDO2 sessions intact and FIDO2 replacement leaves OPAQUE sessions intact. Revoking the client ends sessions across its mechanisms in that context. | Peter |
| 2026-12-12 | W1.2h, service concurrency. Within one client and context, enforce trusted service compatibility across mechanisms, independently of credential lifecycle. This extends the earlier mutual permission rule across slots. | Peter |
| 2026-12-12 | Policy interface. WSCA policy is a parameter of the model. Each goal is proved for every policy meeting the interface in §5.6 (PI-1 to PI-7). Concrete policy becomes recommendations in `WSCA-POLICY.md`, outside the W1.9 approval hashes. | Peter |
| 2026-12-12 | Policy interface structure. One contract in layers with a core, a module per enabled mechanism and a clause per optional feature offered. Profiles are instances. Stronger claims use named extra clauses. The layers are the conformance boundary for WSCA policy. | Peter |
| 2026-12-12 | W1.11, PI-1 (Filter only) approved in GOALS §Policy interface. Additional policy conditions preserve protocol requirements, protection mode, bindings and required checks. Continuing conditions must hold at acceptance, including after deferral. The proposed G3 disclosure condition is separate and remains open. | Peter |
| 2026-12-12 | W1.11, PI-5 (Generation stability) approved as revised in `7016907`. Policy may constrain authorized credential changes under PI-1. It cannot itself install, replace or remove a credential, clear an occupied slot, change a generation or restore a superseded generation or its invalidated state. | Peter |
| 2026-12-12 | W1.11, PI-6 (Atomic application) approved in GOALS §Policy interface. Apply the decision and all governed state changes atomically. Check relevant state and time constraints when the decision takes effect, even without a state change. Rejection preserves independent protocol effects and excludes changes conditional on acceptance. | Peter |
| 2026-12-13 | W1.11, PI-7 (Session termination) approved in GOALS §Policy interface. Termination and invalidation are irreversible. No request may be accepted under the session thereafter, including a request received earlier but still pending. Server-side key erasure follows §Erasure. | Peter |
| 2026-12-13 | W1.11, PI-2 (Charge before release) approved in GOALS §Policy interface. Charge the corresponding slot and generation atomically before releasing any evaluation result under an installed credential’s OPRF key, across operations and lock states. Withhold the result if charging is impossible. Demonstrably independent keys are outside scope. Gap 13 remains open. | Peter |
| 2026-12-13 | W1.11, PI-3 (No refund) approved in GOALS §Policy interface. A PI-2 charge is non-refundable after release irrespective of operation, outcome or delivery. Within a slot and generation only successful OPAQUE authentication can start a subsequent interval, at most once per success and independently of session admission. Reopening preserves prior charges and the interval. | Peter |
| 2026-12-13 | W1.11, PI-4 (Bounded reopening) approved in GOALS §Policy interface. For G5 in §2, apply B(h) separately to each accounting interval within a slot and generation. Count each PI-2 evaluation when charged and every reopening in that interval. Enforce the bound throughout, including concurrent operations. H remains a G5 analysis parameter. | Peter |
| 2026-12-13 | W1.11, PI-F1 (Single-use challenges) approved in GOALS §Policy interface. Generate a fresh random challenge with finite lifetime per FIDO2 ceremony. Check and consume it atomically at acceptance regardless of subsequent session admission. On assertion verification failure for an authenticated request bound to a pending ceremony, terminate that ceremony and invalidate its challenge. Retain sufficient state to prevent reuse until expiry and reject expired challenges. Implementation remains open under gap 6. | Peter |
| 2026-12-13 | W1.11, PI-O1 (Temporary unlock) approved in GOALS §Policy interface. Administrative unlocks require authorization for the target slot and current generation under A3. Policy may permit automatic lock expiry without administrator authorization under A5. Neither path changes the generation, lifts a permanent block or reverses revocation. Count each applied OPAQUE unlock atomically under PI-4 and PI-6 without refund or interval reset under PI-3. The recommended instance requires administrator authorization for every unlock. | Peter |
| 2026-12-13 | W1.11, PI-O2 (Client revocation) approved in GOALS §Policy interface. Verify authorization for the registration and context. Atomically and irreversibly invalidate the registration and its associated state across mechanisms without affecting other registrations or contexts. Reject all requests still unaccepted when revocation takes effect and all later requests under that registration. Apply PI-7 to each session. Revocation installs no credential and creates no registration. Subsequent enrolment requires separately authorized registration. | Peter |
| 2026-12-13 | W1.11, PI-O3 (Termination of other sessions on admission) approved in GOALS §Policy interface. Terminate displaced sessions under PI-7 atomically with successful admission under PI-6, within the same security context and authorized policy scope. If authentication, authorization or admission fails, the admission decision leaves existing sessions unaffected. Never transfer session bindings or keys between sessions. | Peter |
| 2026-12-13 | W1.11, G3 deployment disclosures. A deployment may permit additional disclosures only under a separate, weaker confidentiality claim that explicitly identifies each additional disclosure. The base G3 claim remains unchanged. | Peter |
| 2026-12-13 | W1.11, PI-8 (Confidentiality of policy decisions) approved in GOALS §Policy interface for G3 only. Each claim specifies the observer and permitted disclosures. Policy decisions and their immediate or subsequent observable effects, including effects of retained policy state or changes to protocol state, must reveal no further information about cryptographic keys or eligible protected data. Metadata privacy and implementation side channels remain outside scope. | Peter |
