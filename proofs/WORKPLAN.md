# R2PS formal proof work plan

The tracker for [PLAN.md](PLAN.md). Each item has an id, its dependencies, a done-when test, an owner and a status. Update the status in the same commit as the work, and put the item id in the commit message (for example `W1.4: state G1 precisely`).

- **Status values:** `todo`, `doing`, `blocked` (say on what), `done` (with the commit).
- **Owners:**
  - **Agent:** any coding agent.
  - **Peter:** an owner decision or approval.
  - **Stefan:** settled via Peter.
- **Gates:**
  - No proof of a goal starts before its statement is approved (W1.8).
  - No proof task starts without a `REUSE.md` entry.

## Progress

| Work package | Phase | Items | Done |
|--------------|-------|-------|------|
| WP0 Setup | P0 | 3 | 3 |
| WP1 Security goals and threat model | P0b | 9 | 0 (W1.2 doing) |
| WP2 Gap triage and spec fixes | P0b–P3 | 5 | 0 |
| WP3 D-sym spike | P1 | 4 | 0 |
| WP4 Full symbolic model | P2 | 6 | 0 |
| WP5 Symbolic proofs | P3 | 7 | 0 |
| WP6 Wire format (L2) | P4 | 6 | 0 |
| WP7 Implementation (L3) | P5 | 6 | 0 |
| WP8 Lean computational proof | P6 | 6 | 0 |
| WP9 Production implementation | P7 | 4 | 0 |

## WP0 Setup

| ID | Item | Depends | Done when | Owner | Status |
|----|------|---------|-----------|-------|--------|
| W0.1 | Clone the repo on the 9950; branch `formal-proof`; disable push | none | Repo exists, push URL disabled | Agent | done (e0a8a4d) |
| W0.2 | Plan revision 2 and first reuse survey | W0.1 | `PLAN.md` and `REUSE.md` committed | Agent | done (31e58e5) |
| W0.3 | Agent background in the plan, and this work plan | W0.2 | Plan revision 3 and `WORKPLAN.md` committed | Agent | done (this commit) |

## WP1 Security goals and threat model (first)

This package makes the statements accurate before anything is proved. Its output is `proofs/GOALS.md`.

| ID | Item | Depends | Done when | Owner | Status |
|----|------|---------|-----------|-------|--------|
| W1.1 | Reuse search for how goals like ours are stated: Lowe's agreement hierarchy; Jacomme and Kremer's formal analysis of multi-factor authentication (threat scenarios for 2FA); the guessing semantics of the OPAQUE and aPAKE UC functionality; the goal definitions in ePrint 2020/756 and 2022/1029; eIDAS level of assurance high (EU 2015/1502, §2.2.1) and CEM high attack potential | W0.3 | `REUSE.md` entry listing the sources read and what we adopt from each | Agent | todo |
| W1.2 | Threat model: parties and honest behaviour; network attacker; corruption events and when they may happen (static or adaptive, before or after a session); clock model for `iat` windows and expiry; out of scope (DoS, side channels, bootstrapping of context keys); numbered assumptions A1… (for example: context keys bootstrapped securely, the client never stores the factor, fresh IVs, good randomness) | W1.1 | `GOALS.md` §Threat model, with every assumption numbered and justified | Agent | doing (GOALS.md started with A1 and TM-1 to TM-3 from Peter's gap 2 decision) |
| W1.3 | Event vocabulary shared by ACL2, Lean and ProVerif: `ClientSend`, `ServerAccept`, `SessionCreated`, `FactorProved`, `Registered`, `Updated`, the corruption events, and so on, each with exact parameters | W1.2 | `GOALS.md` §Events; every goal in W1.4 uses only these events | Agent | todo |
| W1.4 | Precise statements of G1–G9. For each: an informal sentence; a formal statement over the events; corruption conditions; agreement level and the data agreed on; assumptions used; gaps it depends on; the spec clauses it relies on, with line numbers | W1.3 | `GOALS.md` §Goals is complete for G1–G9 | Agent | todo |
| W1.5 | Traceability from the spec to the goals: map every MUST, SHOULD and MUST NOT in the draft to a goal, an assumption, or "not security-relevant", and every goal clause back to spec text. Anything unmapped becomes a new gap or goal | W1.4 | Traceability matrix in `GOALS.md`; gaps table updated | Agent | todo |
| W1.6 | Regulatory check: show which goals deliver the level-of-assurance-high properties (two factors from different categories, protection against high attack potential, replay resistance, sole control) and the EUDI WSCA expectations, or record each one as out of scope | W1.4 | `GOALS.md` §eIDAS mapping | Agent | todo |
| W1.7 | Sanity specifications per goal, run later in W4.5: an honest witness trace showing the goal is not vacuous, and for each corruption condition a counterexample trace once that condition is dropped, showing the condition is necessary | W1.4 | `GOALS.md` §Sanity tests lists the witness and the counterexamples for every goal | Agent | todo |
| W1.8 | Statement approval: Peter, with Stefan where the spec intent is unclear, approves each goal statement | W1.4–W1.7 | The approved commit hash is recorded per goal in `GOALS.md` | Peter | todo |
| W1.9 | Sync the gaps table with new gaps found in W1.4–W1.6 | W1.5, W1.6 | Table and change log updated | Agent | todo |

## WP2 Gap triage and spec fixes

| ID | Item | Depends | Done when | Owner | Status |
|----|------|---------|-----------|-------|--------|
| W2.1 | Classify each gap as spec fix, assumption, proof obligation (for example, gap 8's lemma) or editorial | W1.5 | Class recorded in the gaps table | Agent | todo |
| W2.2 | Draft the fix text for each spec-fix gap, one local commit per gap (not pushed) | W2.1 | One commit per gap on `formal-proof` | Agent | todo |
| W2.3 | Settle the fixes with Stefan | W2.2 | Gap status set to Settled in spec or Modelled as assumption | Peter, Stefan | todo |
| W2.4 | Gap 10: check Android StrongBox curves and ES384 and ES512 support in FIDO2 authenticators (reuse search) | W0.3 | `REUSE.md` entry; findings added to gap 10 | Agent | todo |
| W2.5 | Gap 10: choose the device option (mixed suites, software keys wrapped by hardware, or post-quantum) and write the suite text | W2.4 | Decision recorded; spec commit | Peter, Stefan | todo |

## WP3 D-sym spike (P1)

| ID | Item | Depends | Done when | Owner | Status |
|----|------|---------|-----------|-------|--------|
| W3.1 | Reuse check for the spike: LeanDY's port effort to Lean 4.36 (dependencies, API drift); where the DyLean code is; any Dolev–Yao work in ACL2 | W1.8 for G1 and G2 | `REUSE.md` entry with an effort estimate | Agent | todo |
| W3.2 | Spike in ACL2: term-algebra subset, `derivable-p`, `valid-trace-p`, 1FA and 2FA wrapping, OPAQUE `create_session` over the ideal aPAKE, one 2FA service; the gap 1 attack trace; the G1 honest witness; a proof of G2 | W3.1 | Certifies under the gate; receipt saved | Agent | todo |
| W3.3 | The same slice in LeanDY or DyLean | W3.1 | Builds under the gate; axiom audit clean | Agent | todo |
| W3.4 | Comparison report (effort, proof size, automation, execution, trust base) and the D-sym decision | W3.2, W3.3 | Decision recorded in `PLAN.md` section 4 | Peter | todo |

## WP4 Full symbolic model (P2)

| ID | Item | Depends | Done when | Owner | Status |
|----|------|---------|-----------|-------|--------|
| W4.1 | FIDO2 `create_session` with an ideal WebAuthn authenticator, reusing the ePrint 2022/1029 model shape | W3.4 | Honest FIDO2 run executes | Agent | todo |
| W4.2 | `2fa_registration` and `2fa_update` roles, for OPAQUE and FIDO2 | W3.4 | Honest runs execute | Agent | todo |
| W4.3 | Cipher suites and suite binding (G9) | W3.4, W2.5 | Suite atom in the context configuration; honest runs on S384 and S521 | Agent | todo |
| W4.4 | One executable attack trace for each open gap, valid under draft-04 and violating its goal | W4.1–W4.3 | One `attacks/gapN` file per open gap | Agent | todo |
| W4.5 | Run the W1.7 sanity specifications for every goal | W4.1–W4.3 | Every witness and counterexample executes as specified | Agent | todo |
| W4.6 | Optional ProVerif cross-check, reusing published FIDO2 models | W4.4 | Results compared with the gap list in `REUSE.md` | Agent | todo |

## WP5 Symbolic proofs (P3)

| ID | Item | Depends | Done when | Owner | Status |
|----|------|---------|-----------|-------|--------|
| W5.1 | Regularity lemmas for long-term secrets | W4.5 | Certified | Agent | todo |
| W5.2 | G3: secrecy and forward secrecy | W5.1 | Certified for the fixed variant | Agent | todo |
| W5.3 | G1 and G4: agreement, including injectivity | W5.2 | Certified | Agent | todo |
| W5.4 | G2, G7, G8 and G9 | W5.1 | Certified | Agent | todo |
| W5.5 | G5: guess counting, using the gap 2 resolution | W5.2, W2.3 | Certified | Agent | todo |
| W5.6 | G6: server compromise, with the CAK dual-use lemma (gap 8) | W5.2 | Certified | Agent | todo |
| W5.7 | `HANDLER-CONTRACT.md`: per message, the checks, state and outputs | W2.3 | Reviewed against the model | Agent | todo |

## WP6 Wire format, L2 (P4)

| ID | Item | Depends | Done when | Owner | Status |
|----|------|---------|-----------|-------|--------|
| W6.1 | Reuse evaluation of Kestrel `json`, `json-parser` and `std/strings/base64` | W5.7 | `REUSE.md` entry and decision | Agent | todo |
| W6.2 | base64 and base64url (no padding): round trip and injectivity | W6.1 | Certified | Agent | todo |
| W6.3 | JSON parse and serialise; canonical form; duplicate-member rejection (gap 9) | W6.1 | Certified | Agent | todo |
| W6.4 | JWS and JWE compact serialisation; the `jwe_hash` byte theorem | W6.2, W6.3 | Certified | Agent | todo |
| W6.5 | `LP()` and the fixed transcript encoding (gap 7) | W6.2 | Certified | Agent | todo |
| W6.6 | Abstraction α and γ, with α(γ(m)) = m | W6.3–W6.5 | Certified | Agent | todo |

## WP7 Implementation, L3 (P5)

| ID | Item | Depends | Done when | Owner | Status |
|----|------|---------|-----------|-------|--------|
| W7.1 | Constrained crypto interfaces, with functional-correctness constraints only, parameterised by suite | W6.6 | Certified | Agent | todo |
| W7.2 | Attachments: HMAC-SHA-384, HKDF, Concat KDF; P-384 and P-521 ECDH and ECDSA; AES-256-GCM; RFC 9380 hash-to-curve; WebAuthn verification; OPAQUE foreign call | W7.1 | Each passes its RFC or NIST test vectors | Agent | todo |
| W7.3 | Handlers and concrete state | W7.1 | Honest runs execute end to end on bytes | Agent | todo |
| W7.4 | Refinement theorem under `PerfectCrypto` | W7.3, WP5 | Certified | Agent | todo |
| W7.5 | Test vectors: RFC vectors plus generated R2PS vectors; interop both directions | W7.2, W7.3 | Vectors committed in `proofs/traces/` | Agent | todo |
| W7.6 | `TRUST.md` | W7.4 | Lists the kernel, the trust tags, the attachments and `PerfectCrypto` | Agent | todo |

## WP8 Lean computational proof (P6, from spec freeze)

| ID | Item | Depends | Done when | Owner | Status |
|----|------|---------|-----------|-------|--------|
| W8.1 | Reuse audit: VCVio `AKE/UAKE`, `Interaction/UC`, `SymmEncAlg`, `SignatureAlg`, `DiffieHellman`; ePrint 2025/1700 | W2.3 | `REUSE.md` entry | Agent | todo |
| W8.2 | Gap-DH assumption and an AEAD game, written to be contributed to VCVio | W8.1 | Builds; axiom audit clean | Agent | todo |
| W8.3 | LN1: the computational model | W8.2 | Builds | Agent | todo |
| W8.4 | LN2: the bad-event theorem bounding `Pr[¬PerfectCrypto]` | W8.3 | Proved, with explicit terms | Agent | todo |
| W8.5 | LN3: framework lemmas (sign-then-encrypt with header binding, aPAKE key to channel, replay cache, nonce echo) | W8.3 | Proved | Agent | todo |
| W8.6 | LN4: replay of the L1 and L3 traces | W7.5, W8.3 | Every regression trace replays | Agent | todo |

## WP9 Production implementation (P7)

| ID | Item | Depends | Done when | Owner | Status |
|----|------|---------|-----------|-------|--------|
| W9.1 | D-impl decision, SPARK or Rust, based on where the server runs | W3.4 | Recorded in `PLAN.md` section 10 | Peter | todo |
| W9.2 | Install the chosen toolchain on the 9950 | W9.1 | Toolchain version recorded | Agent | todo |
| W9.3 | Implementation of the protocol core against the handler contract | W9.2, W5.7 | Builds; proves no runtime errors (SPARK) or passes Kani (Rust) | Agent | todo |
| W9.4 | Conformance harness: vectors, trace replay, differential fuzzing against L3 | W9.3, W7.5 | Passes everything | Agent | todo |
