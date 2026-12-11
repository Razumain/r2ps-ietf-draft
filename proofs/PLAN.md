# R2PS formal proof plan

Status: planning, revision 3 (2026-12-11). Nothing is built yet. Baseline: `draft-santesson-r2ps.md` at upstream commit `fc13cd4` (draft dated 2026-10-30).

This plan proves the security of R2PS, assuming its building blocks (OPAQUE, JWS, JWE, ECDSA, ECDH-ES, AES-GCM, HKDF, WebAuthn) are secure, and yields a proven reference implementation. In revision 1, ACL2 carried the symbolic proof and the implementation, and Lean 4 carried the computational proof that justifies the symbolic crypto assumption, plus a reusable framework. The first reuse survey (section 3) found Lean frameworks for symbolic proofs, so where the symbolic layer lives is now an open decision (D-sym, section 4).

Gaps are tracked in the living table [R2PS formal-proof gaps](https://claude.ai/artifact/AfQHcovSqxKcYZQZoeUkyd), which is authoritative for gap status.

## 0. Background for agents

**The protocol.** R2PS (Remote Two-factor Protected Services) is an IETF Internet-Draft by Stefan Santesson (IDsec Solutions) and Peter Altmann (SIROS Foundation). Clients send stateless requests to a remote service, for example a remote WSCA/WSCD for EUDI wallets.
- Each message is a JWS signed by the sender's context key, wrapped in a JWE.
- In 1FA mode, the JWE uses ECDH-ES to the recipient's static key, which proves possession of the device key.
- In 2FA mode, it uses a session key from a second-factor protocol: OPAQUE for a PIN or password, or FIDO2 with user verification.
- DE-PWD hardens short PINs with a device-held key.

**The repo.** This directory is a clone of `github.com/Razumain/r2ps-ietf-draft`, which uses the standard i-d-template.
- The spec source is `draft-santesson-r2ps.md` (kramdown-rfc). Line references in our documents are to upstream commit `fc13cd4`.
- All proof work is on the local branch `formal-proof`; `main` tracks upstream.
- Pushing is disabled on purpose. Never push, re-enable push or open a PR without Peter's explicit request.
- Commit as `AltmannPeter <peter@siros.org>`, which is already set in the repo config.

**The machine.** `9950-proof`, reached with `ssh peter@192.168.8.167`.
- ACL2 is at `~/acl2`, with Kestrel books.
- Lean 4.36.0 is installed via elan. `~/mcp` has the VCVio and mathlib pins to reuse.
- `~/bin/gate.sh` shows the capped gate pattern. Receipts go to `~/receipts`.

**What to read first.**
1. `proofs/WORKPLAN.md`: the work items, their dependencies and status. Pick items from it and update their status in your commits.
2. This plan.
3. `proofs/REUSE.md`: log your reuse search there before any proof.
4. The gaps table (link above), which is authoritative for gap status. If you can't open it, ask Peter.

**Confidentiality.** The draft is public, so it may be delegated to third-party models. Statement approval and spec decisions are Peter's.

## 1. Working rules

- **Machine.** All work happens on the 9950 proof machine (`9950-proof`, Ryzen 9 9950X3D, 32 threads, 121 GiB) in `~/r2ps-ietf-draft`.
- **Branch.** Work goes on the local branch `formal-proof`; upstream `main` is left untouched so it can be merged in.
- **Commits.** Local commits only. Pushing is disabled. Nothing is pushed and no PR is opened without Peter's explicit request.
- **Spec fixes.** Each spec fix that closes a gap is one local commit to `draft-santesson-r2ps.md`.
- **Reuse first.** Before proving anything, search for existing definitions, lemmas, proofs and models that can be reused: VCVio, LeanDY, DyLean, Mathlib, Kestrel and the other ACL2 community books, published Tamarin, ProVerif, CryptoVerif and EasyCrypt models, and ePrint and arXiv papers. Record every search in `proofs/REUSE.md`, with what was found, what was not, links and the decision taken. A proof task without a `REUSE.md` entry does not start.
- **Gates.** Proof runs use the machine's memory caps (`~/.local/bin/capped`, `proofs.slice`) and leave a receipt in `~/receipts`. ACL2 forbids `skip-proofs` and `defaxiom`; trust tags are allowed only in audited attachment books. Lean forbids `sorry`, and the axiom audit must show only `propext`, `Classical.choice` and `Quot.sound`.

## 2. Security goals

| ID | Goal | Statement |
|----|------|-----------|
| G1 | Server-side agreement | If the server accepts a 2FA request of type T with data D for (context, client_id), then that client's CSK signed exactly (T, D, nonce, JWE header), within a session that `create_session` set up after the user proved the registered second factor. The session is unexpired, its task allows T, and the request is accepted at most once. |
| G2 | Mode enforcement | A service type that requires 2FA is never accepted under 1FA. |
| G3 | Confidentiality | Request and response `data` stay secret, with forward secrecy for 2FA once the session key is destroyed. |
| G4 | Response authentication | The client accepts a response only if the server produced it for that request. |
| G5 | Two-factor property | An attacker holding only the device keys gets at most one second-factor guess per online attempt; one holding only the second factor gets nothing. |
| G6 | Server compromise | After the OPRF key and credential records leak, an offline dictionary attack still needs the CAK when DE-PWD is used. |
| G7 | Enrolment | A second factor is registered only with valid authorization, and replaced only inside a `2fa_update` session. |
| G8 | Context separation | No message, key or session from one context is accepted in another. |
| G9 | Suite binding | Both parties use the cipher suite configured for the context; an attacker cannot downgrade it. |

Each goal is stated with explicit corruption conditions.

## 3. Reuse inventory (first survey, 2026-12-11)

`REUSE.md` continues this list per proof task.

### ACL2 (books on the 9950, ACL2 `bc6f4f49`)
| Asset | Use | Missing |
|-------|-----|---------|
| Kestrel `crypto/sha-2`: SHA-224, SHA-256, SHA-384, SHA-512 | hashes, `jwe_hash`, transcripts | none |
| Kestrel `crypto/hmac`: HMAC-SHA-256, HMAC-SHA-512 | HKDF base | HMAC-SHA-384, HKDF, Concat KDF |
| Kestrel `crypto/ecurve`: prime fields, generic short-Weierstrass, secp256k1 | template for P-384 and P-521 | P-384 and P-521 parameters, point encoding |
| Kestrel `crypto/ecdsa`: deterministic ECDSA (RFC 6979) on secp256k1 | template for ES384 and ES512 | NIST curves |
| Kestrel `crypto/aes` block spec; `crypto/interfaces` and `attachments` (`definterface-*`) | AES-256 block; the constrained-function-plus-attachment pattern for L3 | GCM mode |
| Kestrel `json` (ABNF grammar, values) and `json-parser`; `std/strings/base64` | wire format (L2) | base64url without padding, duplicate-member rejection, round-trip theorems |
| Kestrel `c/atc` (ACL2 to proved C), `java/atj` (ACL2 to Java) | possible code generation | Ada or Rust |
| A Dolev–Yao protocol library | none found in the local books | everything |

### Lean 4
| Asset | Use | Caveats |
|-------|-----|---------|
| [VCVio](https://github.com/Verified-zkEVM/VCV-io) (Lean 4.36.0; the `~/mcp` pin is `1527575`): `SignatureAlg`, `SymmEncAlg` (IND-CPA, IND-CCA), `AsymmEncAlg` (IND-CCA), `KeyEncapMech`, `DataEncapMech`, `MacAlg`, `PRF`, `HardnessAssumptions/DiffieHellman` (DLog, CDH, DDH), `AKE/UAKE`, `Interaction/UC`, `FujisakiOkamoto` | LN1 primitive games; UC for the aPAKE assumption; AKE patterns | No gap-DH or strong-DH; check UAKE against our needs |
| VCVio `Interop/Aeneas` (hax 0.5 and Aeneas, Rust lifted into `OracleComp`) | path from Rust code to VCVio | Experimental; covers only small functions today |
| [LeanDY](https://github.com/SecPriv/leandy) ([paper](https://arxiv.org/pdf/2607.03406)): DY*-style symbolic library, trace and type-based proofs, stateful unbounded protocols | candidate for the symbolic layer | LGPL-3; pinned to Lean 4.24.0-rc1 (port to 4.36 needed); small example set |
| DyLean ([Wallez and Cremers, ePrint 2026/1493](https://eprint.iacr.org/2026/1493)): customisable symbolic semantics and equational theories, DY*-style loops | candidate for the symbolic layer | Code not located yet |
| [Lean 4 formalisation of symbolic-to-computational soundness (ePrint 2025/1700)](https://eprint.iacr.org/2025/1700) | possible formal link between symbolic and computational layers | Research; scope to be checked |

### Published analyses
| Work | Use |
|------|-----|
| OPAQUE UC proof (Jarecki, Krawczyk, Xu; paper only) | the aPAKE assumption; no mechanised OPAQUE proof was found |
| OEKE proof in CryptoVerif | pattern for a mechanised password-AKE proof |
| [Barbosa, Boldyreva, Chen, Warinschi, ePrint 2020/756](https://eprint.iacr.org/2020/756) (WebAuthn and CTAP2 provable security) | the WebAuthn assumption for the `fido2` mode |
| [Bindel, Cremers, Zhao, ePrint 2022/1029](https://eprint.iacr.org/2022/1029) (CTAP 2.1 and WebAuthn 2, including post-quantum) | symbolic WebAuthn model to reuse for gaps 4–6 |
| [ProVerif models of FIDO2 (Guan et al.)](https://cactilab.github.io/assets/pdf/jingjing2022fido2.pdf) | ProVerif cross-check |
| JOSE sign-then-encrypt with header binding | none found; becomes our own LN3 lemma |

## 4. Architecture and the D-sym decision

Two theorems are needed, and they meet at one explicit hypothesis.
- **(a) The design is secure.** The protocol meets G1–G9 against a Dolev–Yao network attacker, with crypto treated as perfect.
- **(b) The code implements the design.** The executable handlers, running on bytes, refine the symbolic protocol.

**PerfectCrypto.** Crypto functions in the implementation carry only functional-correctness constraints, such as `verify(pk(sk), m, sign(sk, m, r)) = t`, which real implementations satisfy. Security rests on a trace predicate `PerfectCrypto(tr)`, which forbids these bad events:
- a verifying signature under an honest key that no honest party produced;
- an AEAD ciphertext accepted under an honest key that was not honestly produced;
- a collision of nonces, IVs or session ids;
- a correct password guess beyond the counted online guesses.

Theorems (a) and (b) assume `PerfectCrypto`. The Lean computational proof (LN2) bounds `Pr[¬PerfectCrypto]`.

**D-sym: where does the symbolic layer (a) live?** Open; decide at the end of P1.

| Option | For | Against |
|--------|-----|---------|
| **ACL2 (revision 1)** | Same system as the implementation (L3), so (a) and (b) share definitions and the refinement is a formal ACL2 theorem; stable, mature prover | The Dolev–Yao library is built from scratch; secrecy lemmas are the most work |
| **Lean, reusing LeanDY or DyLean** | Reuse instead of a new library; same system as the computational proof, with a possible formal soundness link (ePrint 2025/1700); same system as the Rust-to-Lean route (VCVio Interop) | LeanDY needs porting from Lean 4.24-rc1 and has few examples; DyLean code not located; if the implementation stays in ACL2, the design-to-code link becomes a hand-checked correspondence |

**P1 spike.** Model the same slice in both, then decide on evidence:
- 1FA and 2FA wrapping;
- OPAQUE `create_session` over the ideal aPAKE;
- one generic 2FA service;
- the gap 1 attack and the G2 proof.

**What each option means for the rest of the stack:**
- **D-sym = ACL2:** sections 5 and 6 stand as written. The implementation is ACL2 L3. A production Rust or SPARK build is checked against it by testing.
- **D-sym = Lean:** sections 5.1 and 6 move to LeanDY or DyLean. A proven production implementation would then be Rust verified through hax and Aeneas into Lean. ACL2 keeps L2 (wire format) and the executable reference oracle only, or drops out.

## 5. Symbolic part (a): the design is secure (layer L1)

Written for ACL2; the same content applies if D-sym picks Lean.

### 5.1 Term algebra
Messages are `fty` sum types:
- atoms: agents, contexts, client_ids, nonces, timestamps, strings, keys, suite ids;
- `pair`, and `hash(m)`;
- `pk(sk)` and `sign(sk, m)`;
- `senc(k, iv, m)` for AEAD under the 2FA session key;
- a DH sub-algebra: `dh(secret, point)`, where a point is `pk(x)`, `h2c(m)` or attacker-made, and a normaliser makes `dh(a, pk(b))` equal to `dh(b, pk(a))`.

Derived keys are distinct constructors: `concatkdf(z, alg, apu, apv)`, `hkdf(ikm, salt, info)` and `depwd(z, context, client_id)`. The 1FA JWE is `aead(concatkdf(dh(e, pkR), …), iv, hdr, m)` with a fresh ephemeral `e`.

The model is the same for every curve. The cipher suite is an atom bound to the context configuration. That is enough for G9 (no downgrade) and for the CAK dual-use lemma (gap 8): `dh(d, h2c(pw))` is both the DE-PWD input and the ECDH-ES secret an attacker obtains by sending `epk = h2c(pw)`.

### 5.2 Attacker
- **Dolev–Yao.** Knowledge is closed under `analz` and `synth`. Derivability is decidable for this algebra, so `derivable-p` is executable.
- **Corruptions:**
  - `corrupt-device(C)` reveals CSK and CAK;
  - `leak-factor(C)` reveals the password;
  - `corrupt-server(ctx)` reveals SSK, the static ECDH key, the OPRF key and the credential records;
  - `reveal-session(sid)` reveals a 2FA session key after it has expired.

### 5.3 Ideal building blocks
- **OPAQUE as an ideal aPAKE.**
  - A server run `sid` yields a fresh `pakekey(sid)`, shared by client and server, only if the client's password input matches the stored record.
  - Each server run gives the attacker at most one `test-pw(sid, guess)`.
  - After `corrupt-server`, the attacker may run offline `test-pw` against the records. With DE-PWD, those tests need `dh(d, h2c(guess))` and hence the CAK.
  - Ideal registration stores a record only on a `finalize` that carries valid authorization.
- **WebAuthn as an ideal authenticator.** Reuse the Bindel–Cremers–Zhao model shape. An assertion is `sign(credsk, authData(rpIdHash, flags) ‖ hash(clientData(type, challenge, origin)))`. It carries UV only after a `user-verified(C)` event.
- **Session keys.**
  - OPAQUE: `pakekey(sid)`.
  - FIDO2: `hkdf(dh(ec, pk(es)), nonce, dst ‖ transcript)`.

### 5.4 Protocol and traces
- **Traces** are explicit event lists.
- **Validity.** `valid-trace-p` checks each honest step's precondition against the prefix, and checks that each attacker send carries a `derivable-p` message.
- **Roles** cover:
  - 1FA and 2FA wrapping;
  - `create_session` over OPAQUE and FIDO2;
  - `2fa_registration` and `2fa_update`;
  - one 2FA-only and one 1FA-allowed generic service.
- **Spec variants.** A `spec-variant` record carries one flag per gap fix, so "draft-04 as written" and each fixed version stay checkable.

### 5.5 Gap workflow
1. `attacks/gapN.lisp` holds a concrete trace that is valid under draft-04 and violates the goal, checked by execution.
2. The fix is settled with Stefan and committed to the draft.
3. The fix becomes a variant flag.
4. An `assert-event` shows the attack trace is invalid under the fixed variant, and it stays as a regression test.
5. The gaps table is updated.

Gaps settled as assumptions become explicit theorem hypotheses.

### 5.6 Proof sequence
1. **Regularity.** Long-term secrets never occur in `parts` of the traffic unless their owner is corrupted.
2. **Key secrecy (G3).** Including forward secrecy.
3. **Agreement (G1, G4).** Injectivity comes from the replay cache.
4. **Local checks (G2, G7, G8, G9).**
5. **Guess counting (G5).**
6. **Compromise (G6).**

### 5.7 Optional automatic cross-check
A ProVerif or Tamarin model of the same abstraction, reusing the published FIDO2 models. It finds attacks within days and gives an independent check of the gap list. It is not a proof of record: section 11 explains why.

### 5.8 Exit
G1–G9 are proved for the fixed variant, every open gap has an executable attack trace, and the gate passes.

## 6. Implementation part (b): the code implements the design (layers L2 and L3)

### 6.1 Layer L2: wire format
- **Base64.** base64url without padding for the compact JOSE parts; standard base64 with padding for binary payload members. Both get round-trip and injectivity theorems.
- **JSON.**
  - The parser covers full RFC 8259 JSON (Kestrel's `json` and `json-parser` are evaluated for reuse); the serialiser emits one canonical form.
  - Theorems: `parse(serialize(v)) = v`, and `serialize` is injective.
  - Duplicate member names are rejected (gap 9).
- **Compact serialisation.** JWE has five parts, JWS three. Theorems: round trip, and `jwe_hash` covers exactly the octets before the first `.`.
- **`LP()`.** Injectivity, including the fixed transcript encoding for gap 7.
- **Abstraction.** α maps bytes to terms and γ maps terms to bytes, with α(γ(m)) = m.

### 6.2 Layer L3: implementation
- **Handlers.** `server-step` and `client-step` map a state and bytes to a new state and bytes. The state holds:
  - the session table;
  - the replay cache;
  - the credential store;
  - the set of used tokens;
  - guess counters;
  - the context's suite configuration.
- **Crypto.** Each primitive is a constrained function with functional-correctness constraints only, attached by `defattach`. The suite is a parameter (section 7):

| Primitive | Attachment source |
|-----------|-------------------|
| SHA-256, SHA-384, SHA-512 | Kestrel (present) |
| HMAC-SHA-256, HMAC-SHA-512; HMAC-SHA-384 | Kestrel (present); SHA-384 variant new |
| HKDF, Concat KDF | New, over HMAC |
| ECDH and ECDSA on P-384 and P-521 (ES384, ES512); P-256 for legacy contexts | New, on Kestrel's generic short-Weierstrass and RFC 6979 books |
| AES-256-GCM | New GCM mode over Kestrel's AES-256 block |
| Hash-to-curve (RFC 9380): `P384_XMD:SHA-384_SSWU_RO_`, `P521_XMD:SHA-512_SSWU_RO_` | New |
| OPAQUE (RFC 9807, OPRF suites P384-SHA384 and P521-SHA512 from RFC 9497) | Foreign call under a trust tag; the proofs use only its constraints |
| WebAuthn verification | New, over ECDSA and L2 |

- **Refinement theorem.** For every byte trace `tr` of the handlers, interleaved with arbitrary attacker inputs: if `PerfectCrypto(tr)`, then α(tr) is a valid L1 trace, and so G1–G9 hold. It is proved with one simulation lemma per handler.
- **Trust base.** Listed in `proofs/TRUST.md`.

### 6.3 Exit
The refinement theorem is proved. The reference implementation interoperates both ways on RFC test vectors and on the R2PS test vectors it generates itself.

## 7. Cipher suites

P-256 is expected to be deprecated sooner than planned:
- NIST IR 8547 (final, 2026-10-27) deprecates elliptic-curve algorithms after 2030 and disallows them after 2035, and NIST has announced a more aggressive revised timeline.
- Public claims from December 2026 say 128-bit curves are partially weakened. No break has been demonstrated as of 2026-12-08.

The proofs and the reference implementation are therefore parameterised by a suite. The draft hardwires P-256 (ES256, the P-256 DE-PWD profile, FIDO2 ES256), so the suite needs spec text (gap 10).

| Suite | Signature | Key agreement | Hash, KDF | AEAD | OPAQUE OPRF | Hash-to-curve | Role |
|-------|-----------|---------------|-----------|------|-------------|---------------|------|
| S384 | ES384 (P-384) | ECDH-ES P-384 | SHA-384, HKDF-SHA-384 | A256GCM | P384-SHA384 | P384_XMD:SHA-384_SSWU_RO_ | Primary |
| S521 | ES512 (P-521) | ECDH-ES P-521 | SHA-512, HKDF-SHA-512 | A256GCM | P521-SHA512 | P521_XMD:SHA-512_SSWU_RO_ | High assurance |
| S256 | ES256 | ECDH-ES P-256 | SHA-256, HKDF-SHA-256 | A256GCM | P256-SHA256 | P256_XMD:SHA-256_SSWU_RO_ | Legacy only (see constraint below) |
| PQ (later) | ML-DSA | ML-KEM or hybrid | SHA-384 or SHA-3 | A256GCM | open research | none | Migration target |

"P-512" means P-521: JOSE's ES512 is ECDSA on P-521 with SHA-512.

**Device constraint.**
- Apple's Secure Enclave supports only P-256 for elliptic-curve keys. Its newer additions are post-quantum ML-KEM types.
- On iOS, a hardware-held CSK and CAK, the possession factor, cannot be P-384 or P-521 today.
- Android StrongBox and the support for ES384 and ES512 among FIDO2 authenticators still need checking.

Options to decide with Stefan, recorded under gap 10:
1. Mixed suites: P-384 or P-521 on the server, P-256 in device hardware.
2. Software P-384 keys wrapped by the hardware, which weakens the possession factor.
3. Skip to post-quantum or hybrid suites where the device supports them.

**Effect on the proofs.**
- **Symbolic layer:** unchanged.
- **LN2:** the bounds use the group order: about 2^-192 per guess on P-384 and 2^-260 on P-521.
- **L3:** needs the new curve parameters and SHA-384 variants listed in 6.2.

## 8. Lean 4 part

Starts when the spec is frozen after the gap fixes, in parallel with L2 and L3. Each item begins with its `REUSE.md` search.

### LN1: computational model
- **Setting.** The protocol is a VCVio oracle computation in the random-oracle model.
- **Primitive games, reused from VCVio:**
  - `SignatureAlg` (EUF-CMA) for ES384 and ES512;
  - `SymmEncAlg` (IND-CPA, IND-CCA) together with `MacAlg`, or an AEAD game added to VCVio, for A256GCM;
  - `HardnessAssumptions/DiffieHellman` for ECDH-ES. Gap-DH or strong-DH is not in VCVio and must be added.
  - `PRF` for HKDF, or a random oracle where its input is a DH value.
- **OPAQUE.** Assumed indistinguishable from an ideal aPAKE, stated in VCVio's `Interaction/UC` with an advantage parameter. The Jarecki–Krawczyk–Xu proof is cited, not mechanised.
- **Check `AKE/UAKE`** for reusable AKE definitions.

### LN2: bad-event theorem (discharges PerfectCrypto)
```
Pr[¬PerfectCrypto] ≤ Adv_EUF-CMA(ES384/ES512)·n_keys
                   + Adv_AEAD(GCM)·n_sessions
                   + Adv_gapDH + Adv_aPAKE
                   + q_online/|D|
                   + collision terms (nonces 2^-128 each, IVs q²/2^97 per session key, …)
```
- `q_online` is the number of online guesses, bounded by the gap 2 fix, and `|D|` is the size of the password dictionary.
- The `q_online/|D|` term is the figure an eIDAS "high attack potential" assessment needs.
- **Study ePrint 2025/1700** as a way to make the step from LN2 to symbolic a formal theorem, not only a matched definition.

### LN3: reusable framework
Lemmas, each contributed upstream to VCVio or the formal-prover library where it fits (publishing to the organisation's private library is an owner action):
- sign-then-encrypt with header binding (`jwe_hash`), for which no prior formal analysis was found;
- aPAKE key to an AEAD channel;
- a replay cache gives injective agreement;
- the nonce echo binds the response;
- a gap-DH assumption for VCVio.

### LN4: cross-check against the symbolic layer
- A Lean executable of the handler contract replays traces exported from L1 and L3.
- The shared JSON trace format lives in `proofs/traces/`.
- If D-sym picks Lean, LN4 shrinks to checking L3 traces only.

### Toolchain and exit
- **Pins.** Lean 4.36.0, with VCVio and mathlib pinned to the revisions `~/mcp` uses.
- **Gate.** Capped.
- **Exit.** LN2 is proved with explicit terms, LN4 replays every regression trace, and the axiom audit is clean.

## 9. Handler contract

`proofs/HANDLER-CONTRACT.md` gives, for each message and each role, what is checked, stored and emitted, including the suite check. It is the shared definition cited by L1, L3, LN1, LN4 and any production implementation. It starts after the first gap fixes settle.

## 10. Implementation language (D-impl)

- **Proven reference: ACL2 L3**, if D-sym picks ACL2. Its handlers are the proved ones, and it serves as the test oracle.
- **Production build: Rust or SPARK.** It is checked against the reference with shared test vectors, trace replay and differential fuzzing. Its protocol core is a pure state machine with crypto behind interfaces.

| | SPARK (Ada) | Rust |
|---|---|---|
| Built-in assurance | GNATprove proves no runtime errors (overflow, range, bounds) for the whole program, and functional contracts | Memory safety from the type system; panics and overflow need Kani, Verus or Creusot |
| Link to our proofs | Contracts transcribed by hand from the ACL2 handlers or the handler contract; no ACL2-to-SPARK or SPARK-to-Lean bridge | hax and Aeneas extract Rust into Lean, and VCVio `Interop` lifts it into its games (experimental, small coverage) |
| Verified crypto available | libsparkcrypto: SHA-2, HMAC, AES-CBC, ECDSA, mostly runtime-error proofs, dated; no P-384 ECDH, AES-GCM, HKDF or OPAQUE found | libcrux (verified: AES-GCM, SHA-2, ML-KEM, ML-DSA); RustCrypto `p384` (unverified); OPAQUE crates; Rust code generated by fiat-crypto |
| Certification track record | Long: Common Criteria high levels, separation kernels, avionics; fits bounded-memory HSM or WSCD firmware | Growing; little high-EAL history yet |
| JSON and JOSE | Written by hand | Mature crates |

Recommendation:
- Choose **SPARK** if the R2PS server, acting as the WSCA, runs inside a certified module, where proofs of no runtime errors and Common Criteria evidence matter most. Expect to write P-384, GCM and HKDF yourself or bind C code outside the proofs.
- Otherwise choose **Rust**: better crypto, and the only route into the Lean proofs.

Lean is not recommended as an implementation language.

Rust and GNAT/SPARK are not installed on the 9950 yet.

## 11. Why not ProVerif, Tamarin or Coq as the main tool

- **ProVerif and Tamarin.**
  - They are automatic and good at finding attacks, but they return a tool verdict, not a checkable proof object.
  - ProVerif handles mutable state poorly: replay caches, single-use tokens, guess counters and session expiry cause false attacks or non-termination. Tamarin handles state better, but needs hand-written lemmas and can be slow.
  - Neither connects to an implementation, except Rust through hax's ProVerif backend, and neither gives computational bounds.
  - They are used as an optional cross-check (5.7), reusing the published FIDO2 models.
- **Coq (Rocq).**
  - Fully capable: SSProve or FCF for computational proofs, VST and CompCert for C, fiat-crypto for verified field arithmetic, and a hax backend.
  - The reasons not to use it are practical:
    - it is not in this team's toolchain;
    - formal-prover supports Lean and ACL2;
    - Lean now has comparable frameworks (VCVio, LeanDY, DyLean).
  - Its reusable outputs can still be used without adopting the prover: code generated by fiat-crypto, or results cited from SSProve or EasyCrypt proofs.

## 12. Phases

| Phase | Content | Exit |
|-------|---------|------|
| P0 | Repo, branch, plan, first reuse survey, work plan | Done |
| P0b | Security goals first: threat model, event vocabulary, precise statements of G1–G9, traceability to the spec and to eIDAS, approval (WORKPLAN WP1) | Statements approved by Peter; no proof of a goal starts before its statement is approved |
| P1 | D-sym spike: the same slice in ACL2 and in LeanDY or DyLean; attack traces for gaps 1–3 | D-sym decided with evidence |
| P2 | Full L1 in the chosen system: FIDO2, registration, update, suites; attacks for gaps 4–7, 9 and 10; optional ProVerif cross-check | All gaps have attack traces |
| P3 | Spec fixes with Stefan; proofs of G1–G9 | Section 5.8 met; handler contract started |
| P4 | L2 wire format | Section 6.1 certified |
| P5 | L3 implementation and refinement | Section 6.3 met; `TRUST.md` complete |
| P6 | Lean LN1–LN4, from spec freeze, parallel with P4–P5 | Section 8 exit met |
| P7 | Production implementation in Rust or SPARK, with the conformance harness | Passes all vectors and replays |

## 13. Repository layout (planned)

```
proofs/
  PLAN.md                this file
  WORKPLAN.md            work items, dependencies, status
  GOALS.md               threat model, event vocabulary, approved goal statements, traceability (WP1)
  REUSE.md               reuse searches and decisions, per proof task
  HANDLER-CONTRACT.md    per-message checks, state and outputs (from P3)
  TRUST.md               trust base (from P5)
  acl2/  model/ attacks/ proofs/ wire/ impl/ attachments/
  lean/                  LN1–LN4, and L1 if D-sym = Lean
  proverif/              optional cross-check
  traces/                shared JSON trace format and exported traces
```

## 14. Risks

| Risk | Mitigation |
|------|------------|
| Secrecy lemmas in ACL2 take too long | D-sym spike measures this before committing |
| LeanDY port effort; DyLean code unavailable | Spike checks both; ACL2 remains the fallback |
| OPAQUE attachment widens the trust base | Stop the reference at the aPAKE interface and drive it from an external harness |
| VCVio maturity; no gap-DH | Budget framework work in LN1 and contribute it upstream |
| Device hardware limited to P-256 | Decide suite options under gap 10 before P2 |
| Spec churn | Spec variants; L2 and L3 wait for P3 |
