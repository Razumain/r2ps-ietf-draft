# R2PS formal proof plan

Status: planning. Nothing is built yet. Baseline: `draft-santesson-r2ps.md` at upstream commit `fc13cd4` (draft dated 2026-10-30).

This plan proves the security of R2PS, assuming its building blocks (OPAQUE, JWS/ES256, JWE/ECDH-ES/AES-GCM, HKDF, WebAuthn) are secure. It also yields a proven reference implementation. ACL2 carries the symbolic proof and the implementation. Lean 4 carries the computational proof, which justifies the symbolic proof's crypto assumption, plus a reusable framework.

Gaps found along the way are tracked in the living table [R2PS formal-proof gaps](https://claude.ai/artifact/AfQHcovSqxKcYZQZoeUkyd). That table is authoritative for gap status; this plan only refers to gaps by number.

## 1. Working rules

- **Machine.** All work happens on the 9950 proof machine (`9950-proof`, Ryzen 9 9950X3D, 32 threads, 121 GiB) in `~/r2ps-ietf-draft`.
- **Branch.** Work goes on the local branch `formal-proof`; upstream `main` is left untouched so it can be fetched and merged in.
- **Commits.** Local commits only. Pushing is disabled (`git remote set-url --push origin DISABLED-…`). Nothing is pushed and no PR is opened without Peter's explicit request.
- **Spec fixes.** Each spec fix that closes a gap is one local commit to `draft-santesson-r2ps.md`, so any of them can become a PR later on request.
- **Gates.** Proof runs use the machine's memory caps (`~/.local/bin/capped`, `proofs.slice`) and leave a receipt in `~/receipts`, as `~/bin/gate.sh` does for `mcp`. ACL2 forbids `skip-proofs` and `defaxiom`; trust tags are allowed only in audited attachment books. Lean forbids `sorry`, and an axiom audit must show only `propext`, `Classical.choice` and `Quot.sound`.

## 2. Security goals

These goals are what the theorems state. The gaps table records what blocks each one.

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

Each goal is stated with explicit corruption conditions. For example, G1 holds unless the attacker holds both the device keys and the second factor, or the server is corrupted.

## 3. Architecture

Two theorems are needed, and they meet at one explicit hypothesis.

- **(a) The design is secure.** The protocol meets G1–G8 against a Dolev–Yao network attacker, with crypto treated as perfect.
- **(b) The code implements the design.** The executable handlers, running on bytes, refine the symbolic protocol.

(b) without (a) would prove a faithful implementation of the gaps. (a) without (b) leaves parsing and state-machine bugs. Both live in ACL2, so the proved handlers and the executed handlers are the same definitions.

**The perfect-crypto hypothesis.** ACL2 cannot assume that real ECDSA is unforgeable as a property of a function. Real ECDSA has many valid signatures per message, so `defattach` could never attach it to a function constrained that way. The crypto functions therefore carry only functional-correctness constraints, such as `verify(pk(sk), m, sign(sk, m, r)) = t` and `dec(k, enc(k, iv, m)) = m`, which real implementations satisfy.

Security instead rests on a trace predicate `PerfectCrypto(tr)`, which forbids these bad events:
- a verifying signature under an honest key that no honest party produced;
- an AEAD ciphertext that decrypts under an honest key without being honestly produced;
- a collision of nonces, IVs or session ids;
- a correct password guess beyond the counted online guesses.

The ACL2 theorems take `PerfectCrypto(tr)` as a hypothesis. The Lean computational proof bounds the probability of `¬PerfectCrypto(tr)`. Both sides define this predicate the same way, and it is the only formal seam between them.

```
          ACL2                                     Lean 4
  L1 protocol (terms)  --(a)-->  G1–G8      LN1 computational model
        ^                                    LN2 Pr[¬PerfectCrypto] <= eps
        | refinement under PerfectCrypto      LN3 reusable framework
  L2 wire format (bytes <-> terms)           LN4 trace cross-check
        ^
  L3 implementation (handlers + attached crypto)  --(b)
```

## 4. ACL2 part (a): the design is secure (layer L1, protocol)

### 4.1 Term algebra
Messages are `fty` sum types:
- atoms: agent names, contexts, client_ids, nonces, timestamps, strings, keys;
- `pair`, and `hash(m)`;
- `pk(sk)` and `sign(sk, m)` for ES256;
- `senc(k, iv, m)` for AEAD under the 2FA session key;
- a DH sub-algebra: `dh(secret, point)`, where a point is `pk(x)`, `h2c(m)` (hash-to-curve) or attacker-made.

A normalising function makes `dh(a, pk(b))` equal to `dh(b, pk(a))`. Derived keys are distinct constructors: `concatkdf(z, alg, apu, apv)` for ECDH-ES, `hkdf(ikm, salt, info)` and `depwd(z, context, client_id)`. The 1FA JWE is `aead(concatkdf(dh(e, pkR), …), iv, hdr, m)` with a fresh ephemeral `e`.

This DH structure is what lets the model state the CAK dual-use lemma in gap 8. The point `dh(d, h2c(pw))` is both the DE-PWD input and the ECDH-ES shared secret an attacker obtains by sending `epk = h2c(pw)`. The two uses stay separate only because the KDFs differ and the raw shared secret is never exposed.

### 4.2 Attacker
The attacker is Dolev–Yao. Its knowledge is closed under `analz` (decomposition) and `synth` (construction). For this term algebra, derivability is decidable: saturate `analz` over the finite set of subterms, then check `synth` recursively. It is written as an executable, terminating ACL2 function `derivable-p`, so the model runs.

Corruption events:
- `corrupt-device(C)` reveals CSK and CAK;
- `leak-factor(C)` reveals the password, for example by phishing;
- `corrupt-server(ctx)` reveals SSK, the static ECDH key, the OPRF key and the credential records;
- `reveal-session(sid)` reveals a 2FA session key after it has expired.

### 4.3 Ideal building blocks
- **OPAQUE as an ideal aPAKE.**
  - A server run `sid` yields a fresh `pakekey(sid)`, shared by client and server, only if the client's password input matches the stored record.
  - Each server run gives the attacker at most one `test-pw(sid, guess)`.
  - After `corrupt-server`, the attacker may run offline `test-pw` against the records. With DE-PWD, those tests need `dh(d, h2c(guess))` and hence the CAK.
  - Ideal registration stores a record only on a `finalize` that carries valid authorization.
- **WebAuthn as an ideal authenticator.** An assertion is `sign(credsk, authData(rpIdHash, flags) ‖ hash(clientData(type, challenge, origin)))`. It carries UV only after a `user-verified(C)` event.
- **Session-key derivation.**
  - OPAQUE: the session key is `pakekey(sid)`.
  - FIDO2: the session key is `hkdf(dh(ec, pk(es)), nonce, dst ‖ transcript)`, using the transcript as the draft defines it.

### 4.4 Protocol and traces
- **Traces** are explicit event lists.
- **Validity.** `valid-trace-p` checks each event against the prefix before it:
  - an honest step's precondition holds on the state derived from the prefix;
  - an attacker send carries a message that is `derivable-p` from the attacker's knowledge.
- **Honest roles.** Client and server roles cover:
  - 1FA and 2FA wrapping;
  - `create_session` over OPAQUE and FIDO2;
  - `2fa_registration` and `2fa_update`;
  - one generic service type that requires 2FA and one that allows 1FA.
- **Spec variants.** The model is parameterised by a `spec-variant` record with one flag per gap fix. The same model then runs as "draft-04 as written" or "with fixes N, M", and both stay checkable.

### 4.5 Gap workflow
1. For each gap, `attacks/gapN.lisp` holds a concrete trace with two checks, run by execution:
   - the trace is valid under the draft-04 variant;
   - the trace violates the goal.
2. A fix is proposed, settled with Stefan, and committed to the draft.
3. The fix becomes a variant flag.
4. Under the fixed variant, an `assert-event` shows the attack trace is invalid, and it stays as a regression test.
5. The gaps table is updated: status, resolution, and a change-log row.

Some gaps are settled as assumptions instead, for example a guess limit left to WSCA policy. These become explicit hypotheses of the theorems that depend on them.

### 4.6 Proof sequence
Proofs go by induction over valid traces, using the invariant style of Paulson's inductive method.
1. **Regularity.** Long-term secrets (CSK, CAK, SSK, the static ECDH key, the OPRF key, credsk) never occur in `parts` of the traffic unless their owner is corrupted.
2. **Key secrecy (G3).** 2FA session keys and 1FA content keys are not derivable unless the stated corruptions occur. Forward secrecy holds once the key is revealed after expiry.
3. **Agreement (G1, G4).** Server acceptance implies an earlier honest client event with matching fields, and the nonce echo binds each response to its request. Injectivity comes from the replay cache.
4. **Local checks (G2, G7, G8).** Mode, task and context checks, mostly lemmas about a single step.
5. **Guess counting (G5).** The number of `test-pw` events is bounded by the number of online server runs, plus the attempt limit once gap 2 is settled.
6. **Compromise (G6).** After `corrupt-server`, an offline test needs `dh(d, ·)` and so needs `corrupt-device`.

### 4.7 Exit criterion for (a)
G1–G8 are proved for the fixed variant, every open gap has an executable attack trace for the draft-04 variant, and certification passes the gate.

## 5. ACL2 part (b): the code implements the design (layers L2 and L3)

### 5.1 Layer L2: wire format
- **Bytes and base64.** Bytes are octet lists. There are two base64 encodings: base64url without padding for the compact JOSE parts, and standard base64 with padding for binary payload members, as the draft says. Both get round-trip and injectivity theorems.
- **JSON.**
  - The parser covers full RFC 8259 JSON; Kestrel's `json-parser` is evaluated for reuse. The serialiser emits one canonical form.
  - Theorems: `parse(serialize(v)) = v`, and `serialize` is injective.
  - Duplicate member names are rejected in headers and payloads (gap 9).
- **Compact serialisation.** JWE has five parts with an empty encrypted-key part; JWS has three. Theorems:
  - round trip;
  - the bytes `jwe_hash` covers are exactly the octets before the first `.` that the receiver parsed, never a re-serialisation.
- **`LP()` encoding.** `LP(a) ‖ LP(b)` is injective. This also covers the fixed transcript encoding for gap 7.
- **Abstraction.** An abstraction function α maps bytes to terms, and γ maps terms to bytes for honest emission. Theorem: α(γ(m)) = m for every well-formed m.

### 5.2 Layer L3: implementation
- **Handlers.** `server-step : state × bytes → state × bytes` and `client-step : state × bytes → state × bytes`. The concrete state holds:
  - the session table: id, client_id, CSK, context, task progress, expiry;
  - the replay cache: nonces within the `iat` window;
  - the credential store: OPAQUE records and FIDO2 credentials;
  - the set of used FIDO2 tokens;
  - guess counters.
- **Crypto.** Each primitive is a constrained function (`encapsulate`, in the style of Kestrel's `definterface-*`) with only functional-correctness constraints, plus a `defattach` to an executable implementation:

| Primitive | Attachment source |
|-----------|-------------------|
| SHA-256, HMAC-SHA-256 | Kestrel interfaces and attachments (present) |
| HKDF-SHA-256, Concat KDF | New, built on HMAC and SHA-256 |
| P-256 ECDH, ES256 sign/verify | New, from Kestrel's generic short-Weierstrass book with P-256 parameters (Kestrel ships only secp256k1) |
| AES-256-GCM | New GCM mode over Kestrel's AES-256 block spec |
| Hash-to-curve P-256 (RFC 9380 SSWU) | New |
| OPAQUE (RFC 9807) | Foreign call into a C or Rust library under a trust tag; the proofs use only its constraints |
| WebAuthn verification | New, over ES256 and the JSON layer |

- **Refinement theorem.** For every byte trace `tr` of `server-step` and `client-step` interleaved with arbitrary attacker byte inputs: if `PerfectCrypto(tr)`, then α(tr) is a valid L1 trace. Therefore G1–G8 hold for `tr`.
- **Proof.** One simulation lemma per handler: each concrete step maps under α to an enabled L1 step, or to a rejection.
- **Trust base.** It is listed in `proofs/TRUST.md`: the ACL2 kernel and SBCL, the attachments with trust tags (OPAQUE), and `PerfectCrypto` as the crypto hypothesis.

### 5.3 Exit criterion for (b)
The refinement theorem is proved, and the reference implementation runs both directions against RFC test vectors and R2PS test vectors that it generates itself.

## 6. Lean 4 part

Lean starts when the spec is frozen after the gap fixes. It can run in parallel with L2 and L3.

### LN1: computational model
- **Setting.** The protocol is a VCVio oracle computation in the random-oracle model.
- **Primitive assumptions.** Each primitive is an abstract scheme with its standard game:
  - ES256: EUF-CMA;
  - AES-256-GCM: AEAD (IND-CPA plus INT-CTXT), with a nonce-respecting adversary and random 96-bit IVs;
  - ECDH-ES: gap-DH, with Concat KDF as a random oracle;
  - HKDF: a PRF, or a random oracle where its input is a DH value.
- **OPAQUE** is assumed real-or-ideal indistinguishable from an ideal aPAKE oracle, with an advantage parameter (the UC result of Jarecki, Krawczyk and Xu, stated as an assumption, not proved again).

### LN2: bad-event theorem (discharges the ACL2 hypothesis)
```
Pr[¬PerfectCrypto] ≤ Adv_EUF-CMA(ES256)·n_keys
                   + Adv_AEAD(GCM)·n_sessions
                   + Adv_gapDH + Adv_aPAKE
                   + q_online/|D|
                   + collision terms (nonces 2^-128 each, IVs q²/2^97 per session key, …)
```
- Here `q_online` is the number of online guesses, which gap 2 bounds, and `|D|` is the size of the password dictionary.
- The `q_online/|D|` term is the concrete figure an eIDAS "high attack potential" assessment needs.
- **Optional, later:** direct game-based statements of G1, G3, G4 and G5.

### LN3: reusable framework
Composition lemmas that other protocols in the formal-prover library can reuse:
- sign-then-encrypt with header binding (`jwe_hash`);
- aPAKE key to an AEAD channel;
- a replay cache gives injective agreement;
- the nonce echo binds the response.

Publishing them to the organisation's private library is an owner action.

### LN4: cross-check against ACL2
- A Lean executable definition of the handler contract replays traces exported from the ACL2 model and implementation.
- The shared trace format is JSON in `proofs/traces/`.
- This catches drift between the two models cheaply. It is a test, not a proof.

### Toolchain
- **Pins.** Lean 4.36.0, with VCVio and mathlib pinned to the revisions `~/mcp/etsi-ts-1194762/lean/device-binding` already uses (VCVio `1527575`, mathlib `fc4f59e`), so the package cache can be shared.
- **Gate.** Runs under the same capped pattern as `gate.sh`.
- **Expectation.** VCVio is young; expect to contribute to it, not only use it.

### Exit criterion for Lean
LN2 is proved with explicit terms, LN4 replays every ACL2 regression trace, and the axiom audit is clean.

## 7. Handler contract

`proofs/HANDLER-CONTRACT.md` gives, for each message and each role, what is checked, stored and emitted. It is the shared definition that L1, L3, LN1 and LN4 all cite. It starts after the first gap fixes settle, and changes to it go in the same commit as the model changes.

## 8. Implementation language

The decision record (D-impl):
- **Proven implementation: ACL2 (L3).** It is the only option where the proved handlers and the executed handlers are the same definitions. It serves as the verified reference and test oracle, not as the deployed service.
- **Production implementation: Rust**, when needed. Its crypto would come from vetted crates (for example libcrux, RustCrypto, opaque-ke). It is linked to the reference by conformance testing, not by proof:
  - shared test vectors;
  - replay of ACL2 traces;
  - differential fuzzing with the ACL2 implementation as the oracle.
  
  Write the Rust protocol core as a pure state machine with crypto behind traits, so it can be verified later.
- **Lean as the implementation language: not recommended.** It compiles, but it has no link to the ACL2 proofs and a thin ecosystem for HTTP, JOSE and crypto.
- **Fork to revisit after phase 5.** If the deployed Rust itself must be proved (for example for certification), the practical tools are Aeneas (Rust to Lean) and hax (Rust to F*, Coq or ProVerif). Neither targets ACL2. The Rust would then be proved against a Lean transcription of the handler contract, which adds a design-to-code seam on the Lean side.

Rust is not installed on the 9950 yet.

## 9. Phases

| Phase | Content | Exit |
|-------|---------|------|
| P0 | Repo, branch, plan (this commit) | Plan committed locally |
| P1 | L1 skeleton: term algebra, `derivable-p`, `valid-trace-p`, 1FA and 2FA wrapping, OPAQUE `create_session`, generic services, spec variants | Honest runs execute; attack traces for gaps 1–3 |
| P2 | L1 FIDO2, registration, update | Attack traces for gaps 4–7 and 9; gap 8 lemmas stated |
| P3 | Spec fixes with Stefan; proofs G1–G8 | Section 4.7 met; handler contract started |
| P4 | L2 wire format | Section 5.1 theorems certified |
| P5 | L3 implementation, attachments, refinement | Section 5.3 met; `TRUST.md` complete |
| P6 | Lean LN1–LN4 (from spec freeze, parallel with P4–P5) | Section 6 exit met |
| P7 | Rust production and conformance harness (when needed) | Passes all vectors and replays; D-impl fork decided |

## 10. Repository layout (planned)

```
proofs/
  PLAN.md                this file
  HANDLER-CONTRACT.md    per-message checks, state and outputs (from P3)
  TRUST.md               trust base (from P5)
  acl2/
    model/               L1 term algebra, attacker, roles, traces, variants
    attacks/             gapN.lisp executable attack traces and regressions
    proofs/              G1–G8
    wire/                L2
    impl/                L3 handlers and refinement
    attachments/         crypto attachments (the only books allowed trust tags)
  lean/                  LN1–LN4 package (R2ps)
  traces/                shared JSON trace format and exported traces
```

## 11. Risks

- **Secrecy lemma effort in ACL2.** G3 and G6 need many lemmas about `parts` and `analz`. If they stall, do those two goals in a Lean symbolic model, accepting a second seam.
- **OPAQUE attachment.** A foreign call widens the trust base. As an alternative, the reference implementation can stop at the aPAKE interface and take OPAQUE messages from an external test harness.
- **VCVio maturity.** LN1 and LN2 may need framework work before the R2PS-specific proofs.
- **Spec churn.** Fixes change the model. Spec variants keep the old and new versions checkable, and L2 and L3 wait for P3.
