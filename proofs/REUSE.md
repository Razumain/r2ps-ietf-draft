# Reuse log

Every proof task starts here (PLAN.md section 1, "Reuse first"). Newest entries first. Each entry records the task, where we searched, what was found and not found, and the decision.

## 2026-12-13 · R2PS primitive games on VCVio

**Task.** Define single-key nonce-respecting AEAD, Gap-CDH and the ideal online part of aPAKE. See the [game report](report/games/2026-12-13-games.md) for definitions, tests and open assumptions.

**Local search.** Started from [W8.1](report/reuse/W8.1-vcvio-audit.md) and its 300-declaration audit. Searched tracked Lean sources at [VCVio 1527575](https://github.com/Verified-zkEVM/VCVio/tree/1527575657c5805f3cbe75c5ebd9e177825f90bb), [Mathlib fc4f59e](https://github.com/leanprover-community/mathlib4/tree/fc4f59e), [LeanDY e070598](https://github.com/SecPriv/leandy/tree/e070598) and [DyLean 066c6f9](https://github.com/BobDyLean/dylean/tree/066c6f9) for AEAD, INT-CTXT, Gap-CDH and PAKE variants. DyLean's `DY/ALaCarte/Basic.lean` illustrates a symbolic AEAD constructor. No directly reusable instance of these three experiments surfaced.

**Published formalizations.** Searched for Lean, Rocq/Coq, EasyCrypt and CryptHOL games. [EasyCrypt's encryption tutorial](https://easycrypt.gitlab.io/easycrypt-web/docs/tutorials/encryption-from-prf/proof/), [SSProve](https://github.com/SSProve/ssprove) and [CryptHOL's hashed ElGamal example](https://www.isa-afp.org/browser_info/current/AFP/Game_Based_Crypto/outline.pdf#page=55) provide game and reduction patterns. The latter uses CDH with a random oracle. [Cryptis OPAQUE](https://github.com/arthuraa/cryptis/tree/60d04787d78f6d6295a61c884eb3ad15f428930d/examples/opaque) provides symbolic compromise and guessing scenarios, inventoried in [W1.1](report/reuse/W1.1-reuse.md). None supplied a drop-in Lean experiment with the required interfaces. This search is bounded by the pins and examples examined.

**Adopted.** Use VCVio's `LeftOrRight.oracle`, the state pattern of `SymmEncAlg.IND_CCA_impl`, `Measure.boolDist`, `DiffieHellman.cdhExperiment`, `SampleableType.prEvent_uniformSample_eq_singleton`, `simulateQ` and `IsQueryBoundP`. Mathlib supplies `ZMod`, its field instance and cardinality. Use the registration namespace and exposure convention of [opa-domain](acl2/model/opa-domain.lisp). For decision 18, generalize the existing separation proof to distinct scopes and reuse the registration transition for interleaved runs. Keep all three scope choices expressible. The ideal online experiment omits the simulator and exposure semantics needed for full UC.

## 2026-12-12: night-1 ACL2 building blocks merged

**Task.** Night-1 batch (packages 1–5), done by Codex, merged into `formal-proof` as `890d6b8`. Codex's own search ledger is the section "Night 1 implementation searches" at the end of this file.

**Reused as given:** Kestrel `hmac`, `sha-2`, `ecurve`, `prime-fields` and `defprime` (with its Pratt primality procedure), and `aes`; Community Books `std/strings/base64`; SEC 2 curve parameters; vectors from RFCs 4231, 4648, 5869, 5903, 6979, 7518 and 9380, NIST CAVP and Wycheproof.

**Built new:** HMAC-SHA-384 and -512 as specialisations of Kestrel's HMAC; HKDF; P-384 and P-521 instances; strict base64(url) and `LP()`; the GCM accept-iff-tag theorems; ES384/ES512 verification of RFC 6979 signatures; the Concat KDF; RFC 9380 hash-to-curve.

**Check.** All 290 `MANIFEST.sha256` digests matched in the worktree, and the longest book took 14.6 s to certify. The certificates are not committed and stay in `~/r2ps-wt-night1`; the main checkout matches all 145 source digests.

## 2026-12-11: W1.1, how goals like ours are stated

**Task.** W1.1, the reuse search for goal formulations, done by Codex and self-reviewed. The full report, with its search ledger, adoption summary per goal and candidate W1.3 events, is `proofs/report/reuse/W1.1-reuse.md` (SHA-256 `9c7897e4…`). Claude reviewed it on 2026-12-11; well-established sources were used as given.

**Sources, as pinned in the report:**
- Cryptis OPAQUE `60d0478`, six games, and arXiv §§VI–VII;
- Lowe (CSFW 1997);
- Jacomme and Kremer (CSF 2018, TOPS 2021). Their ProVerif repository was not reachable anonymously, so the results are cited from the papers;
- RFC 9807 §§5.2.2, 6, 7, 9.2 and 10;
- Barbosa et al., ePrint 2020/756, corrected 2022-05-26 (Theorem 1; Theorems 6–7 for composition);
- Bindel et al., ePrint 2022/1029 v1.1;
- WebAuthn Level 3 (2026-08-25) and CTAP 2.2;
- EU 2015/1502 (consolidated 2022-07-11; the factor definitions are in Annex §1), EU 2024/2979 (consolidated 2026-08-11), ECCG ACM v3.0 and CEM:2022;
- DyLean `066c6f9`, SignedDH.

**Adopted:**
- Lowe's injective agreement on the full tuple for G1.
- G4 split into peer-origin correspondence and one-time consumption of the pending entry.
- G3: key and data non-derivability plus the left/right game. Forward secrecy is stated per mechanism. 1FA's static recipient key limits the claim for that branch.
- G5: the useful-evaluation invariant for OPAQUE, and a separate local-UV claim for FIDO under the authenticator's policy.
- G6: device-query history counts, including queries made before the database leak.
- G7: one authorized commit per change. UV trust established at enrolment is carried as a credential invariant (draft L641–651, WebAuthn §7.1).
- The W1.3 candidate event set.

**Not adopted:**
- The first-login UV gap. It was withdrawn on self-review, since normal enrolment establishes UV trust.
- Any claim that a signed UV flag shows a person's identity or intent.
- Any reading of an absent KE3 as a PIN diagnosis.

**Not found:**
- a finite-PIN budget, charging under the active key, or a left/right payload game in Cryptis;
- multi-key or batching coverage in the RFC 9807 analysis;
- R2PS conformance results in the regulatory sources.

**Open, for Peter (W1.4):** how an active slot whose factor is lost becomes eligible for recovery. Either a validated loss report moves the generation to a recovery-eligible state, or an authenticated loss determination is a precondition of a single OOB-authorized replacement commit.

## 2026-12-11: corrections after review rounds 1 and 2

**Task.** Correct the first survey using Codex's reviews (R1-23 to R1-29, R2 quotations), which were spot-checked by Claude.

**Errata to the first survey:**
- **"No mechanised OPAQUE proof" is wrong.**
  - [Cryptis](https://github.com/arthuraa/cryptis/tree/60d04787d78f6d6295a61c884eb3ad15f428930d/examples/opaque) at `60d0478` (Rocq/Iris; [arXiv 2612.06040](https://arxiv.org/abs/2612.06040)) has a machine-checked symbolic OPAQUE case study with an HMQV instantiation, covering agreement, forward secrecy, compromise and offline guessing.
  - Kind: proved properties in another logic. Use: statements, threat scenarios and oracle interfaces for WP1.
  - Not the RFC 9807 3DH composition.
- **"DyLean code not located" is wrong.**
  - [BobDyLean/dylean](https://github.com/BobDyLean/dylean) at `066c6f9`, on Lean 4.37.0-rc1.
  - The SignedDH example has security theorems and an honest-run witness whose axiom footprint differs from the theorems'.
- **VCVio was surveyed at `17c73b97`, not at the build pin `1527575`.** At the pin:
  - SDH and t-SDH and a generic group model are present;
  - Gap-CDH is not;
  - `AKE/UAKE` covers one-way authentication only, with no compromise or forward secrecy;
  - there is no AEAD-with-associated-data game.

  Decision: choose the DH assumption from the reduction, and record imports at declaration level.
- **Bindel, Cremers and Zhao (ePrint 2022/1029) and Barbosa et al. (ePrint 2020/756) are computational proofs, not symbolic models.**
  - The symbolic artifacts are [Guan et al., FIDO2Verif](https://github.com/CactiLab/FIDO2Verif) (ProVerif) and [Schrempp, ETH](https://www.research-collection.ethz.ch/entities/publication/b0534f61-f14d-4ba2-8cc6-ba191ce1bb8d) (Tamarin).
  - All predate R2PS's raw-signing extension and ECDHE transcript.
- **ACL2 assets were under-credited.**
  - `std/strings/base64` proves that decoding an encoding returns the input. It is permissive on input and has no URL variant.
  - Kestrel has P-256 order primality material and a JSON parser-to-value bridge.
  - The Kestrel JSON value type admits all rationals, and the parser omits UTF-8 validation.
- **"No formal analysis of sign-then-encrypt" was too broad.**
  - [An, Dodis and Rabin](https://www.iacr.org/archive/eurocrypt2002/23320080/adr.pdf) give a formal framework (insider and outsider).
  - [RFC 7520 §6](https://www.rfc-editor.org/rfc/rfc7520.html#section-6) and the [JOSE cookbook](https://github.com/ietf-jose/cookbook) give nested fixtures.
  - The exact R2PS byte-level header-binding theorem is still ours (LN3).
- **"libcrux verified: AES-GCM" was wrong.**
  - The `libcrux-aes` 0.0.10 badge reads "pre-verification".
  - The `libcrux-aead` 0.0.10 page says: "The implementations of AES-GCM 128 and AES-GCM 256 have not been formally verified yet."
  - Assurance is recorded per component, release, backend and property.
  - `b-erdem/hkdf_ada` gives SPARK HKDF-SHA-256 with runtime-error evidence.
  - Fiat-crypto proves arithmetic; trust depends on the target backend.
- **"P-256 weakened" framing withdrawn.**
  - NIST IR 8547 and the December statement concern quantum migration of all these curves.
  - Moving off P-256 is Peter's policy decision.
  - Android's portable StrongBox subset lists "ECDSA, ECDH P-256" (developer.android.com, checked 2026-12-11).

**New entries:**
- **RFC 9807 §9.2, paragraph 2.** KE2 lets the client learn the outcome, and "the server should treat any client which fails to send a subsequent KE3 message as an authentication failure". This supports PLAN §7.4.
- **RFC 9807 §5.2.2 and §6.3.2.** Registration and login derive the OPRF key from the same seed and credential identifier (gap 13).

**Leads to evaluate:**
- [Tamarin-to-Gobra/VeriFast refinement](https://github.com/viperproject/protocol-verification-refinement);
- [EverParse CBOR](https://github.com/project-everest/everparse/blob/master/README-cbor.md) (W6.7);
- the [DeepMind code-verification theorem map](https://github.com/google-deepmind/code-verification/blob/main/docs/PAPER_MAP.md);
- the [Lean symbolic-soundness artifact](https://github.com/ravst/SymbolicCryptographyLean), which covers same-shape expressions only.

**Format rule from now on.** Every asset is classified as a definition, a proved property, a partial parameter set or a test fixture. Every negative result records corpus, revision, search terms and date.

## 2026-12-11: first survey, before any proof (P0)

*Partly superseded by the corrections above.*

**Task.** Find what the whole plan can reuse.

**Searched:**
- ACL2 books on the 9950 (`~/acl2/books`, ACL2 `bc6f4f49`): `kestrel/crypto`, `kestrel/json`, `kestrel/json-parser`, `kestrel/c`, `std/strings`, and a grep for Dolev–Yao and protocol-verification books.
- VCVio at `17c73b97` (2026-12-11): the module tree under `VCVio/CryptoFoundations`, `VCVio/Interaction/UC` and `Interop`.
- LeanDY at `e070598` (2026-07-07).
- Web searches:
  - mechanised OPAQUE proofs in Tamarin, ProVerif, CryptoVerif and EasyCrypt;
  - formal models of FIDO2, WebAuthn and CTAP2;
  - Dolev–Yao libraries in Lean 4;
  - formal analysis of JOSE sign-then-encrypt;
  - verified SPARK crypto covering P-384, AES-GCM and ECDH;
  - P-256 attack news and NIST deprecation;
  - P-384 support in Secure Enclave, StrongBox and passkeys.

**Found.** See PLAN.md section 3 for the full tables. In short:
- **ACL2:**
  - Kestrel has SHA-2 (224, 256, 384, 512), HMAC-SHA-256 and HMAC-SHA-512, generic short-Weierstrass curves with secp256k1, deterministic ECDSA, the AES block cipher, the `definterface` and attachment pattern, a JSON grammar and parser, base64, ATC and ATJ.
  - It has no GCM, HKDF, NIST curve parameters or Dolev–Yao library.
- **Lean:**
  - VCVio has signature, symmetric and asymmetric encryption, KEM, MAC, PRF, DLog, CDH and DDH, AKE (UAKE) and UC modules, and experimental Rust interop via hax and Aeneas.
  - LeanDY is a DY*-style symbolic library (LGPL-3, pinned to Lean 4.24.0-rc1).
  - DyLean is ePrint 2026/1493; its code is not located.
  - ePrint 2025/1700 formalises symbolic-to-computational soundness in Lean 4.
- **Published work:**
  - Paper proofs exist for OPAQUE (UC, by Jarecki, Krawczyk and Xu) and for WebAuthn and CTAP2 (ePrint 2020/756).
  - Symbolic FIDO2 models exist: ePrint 2022/1029, and ProVerif models by Guan et al.
  - OEKE has a CryptoVerif proof.

**Not found:**
- a mechanised OPAQUE proof;
- any formal analysis of JOSE nested sign-then-encrypt;
- a verified SPARK library covering P-384 ECDH and ECDSA, AES-GCM and HKDF;
- a public break of P-256 (as of 2026-12-08).

**Decisions:**
- D-sym (ACL2 or Lean for the symbolic layer) is opened, to be decided by the P1 spike.
- Suites are parameterised, with P-384 primary, P-521 for high assurance and P-256 for legacy only (gap 10).
- JOSE sign-then-encrypt becomes our own LN3 lemma.
- Gap-DH is to be added to VCVio.

## Night 1 implementation searches — 2026-12-11

Base b1310f7; ACL2/community books bc6f4f49e81a0711214a8d91f0d06e0e084d2204. These are searches of the pinned filenames and Lisp definitions, not claims about other versions.

- Package 1. Reuse Kestrel crypto/sha-2 SHA-256/384/512, crypto/hmac HMAC-SHA-256 and HMAC-SHA-512 and their block/key-pad pattern. No concrete HMAC-SHA-384 or RFC 5869 HKDF book located under kestrel/crypto (terms hmac, hkdf, extract, expand). For curves use ecurve/short-weierstrass, generic point predicates and scalar operation, BV pack/unpack, and the number-theory/defprime certificate method where required. P-384/P-521, aliases secp384r1/secp521r1 and a SEC1 codec were not located by the filename search. SEC 2 v2 and FIPS 186-5 are trusted domain-parameter sources.
- Package 2. Reuse std/strings/base64 and its decode-of-encode theorem, byte-list BV pack/unpack and list take/nthcdr. Searches of std, kestrel and projects for base64url, base64-url and length-prefixed found no matching strict URL codec or exact four-octet field-list parser. Existing standard decoder needs an explicit canonical acceptor for this profile.
- Package 3. Reuse kestrel/crypto/aes/aes-spec AES::aes-256-encrypt, block then key. Community Books filenames gcm/ghash/gctr and Kestrel crypto Lisp contents GHASH/GCTR/Galois-counter-mode yielded no mode implementation. NIST SP 800-38D defines the mode.
- Package 4. Reuse generic curve operations plus package 1, the secp256k1 RFC 6979 pattern in kestrel/crypto/ecdsa, SHA-2 and package 2 length encoding where applicable. Searches of Lisp filenames for ECDSA/ECDH and concat-kdf in Kestrel yielded no P-384/P-521 ES384/ES512 instance or JOSE Concat KDF. RFC 6979 and RFC 7518 supply the algorithm framing.
- Package 5. Reuse SHA-384/512, prime-field and short-Weierstrass operations and package 1 parameters. Searched the installed Lisp filenames in kestrel and std for hash-to-curve, expand-message, sswu and 9380 without a match. RFC 9380 sections 5, 6, 8 and appendices J/K supply suites and fixtures.

### Night 1 implementation details

The package 4 group-law search additionally inspected projects/curve25519, projects/groups and kestrel/algebra/groups-encap at the same ACL2 revision. The Curve25519 associativity proof specializes a different field and Montgomery curve. The abstract group theorems require their group hypotheses to be discharged. The short-Weierstrass book supplies point-addition and scalar-multiplication closure and neutral-element laws; its scalar multiplication uses double-and-add. A generic certified short-Weierstrass associativity theorem was not located. Package 4 uses the package 2 length-prefix codec, Kestrel unpackbv, the SHA-256 octet interface and its length theorem for JOSE Concat KDF.

The package 1 field-primality obligations use Kestrel defprime and Pratt certificates published with the Isabelle Archive of Formal Proofs entry Pratt_Certificate (2025-03-17). The downloaded source SHA-256 is e0425673f62e47bc410f773af2bc5a47612c8129cb1fc4d68595d4d8d823bc69. ACL2 checks the certificate data. Package 5 uses the RFC 9380 test fixtures in cfrg/draft-irtf-cfrg-hash-to-curve at 664b13592116cecc9e52fb192dcde0ade36f904e. Packages 1, 3 and 4 use C2SP/Wycheproof at c0cfeee0654850a5f407628a00381e6e685227cd where indicated in the books.

## 2026-12-13 — W6.1 (JSON), W6.3–W6.5, night 2

Ahead of W5.8, only wire building blocks. Searched the draft and proofs at
bc958ad and the [pinned Community Books](https://github.com/acl2/acl2/tree/bc6f4f49e81a0711214a8d91f0d06e0e084d2204/books)
by tracked paths and symbol searches for JSON, UTF8, Unicode, duplicate, escape,
rational, JOSE, JWE, JWS, split, base64, SHA-256, LP, concat, R2PS and FIDO2.
This extends the first survey for the ACL2 target.

- **pkg6.** Kestrel json/values and operations give typed definitions but
  allow duplicate names, arbitrary rationals and byte strings. The
  parser-output-to-values bridge changes representation without enforcing
  our invariants. Use json-parser/parse-json and parsed-json directly,
  preserving member lists and processing escapes before name comparison.
  Reuse unicode/utf8-decode (scalar values, partition and inverse theorems).
  No ready recursive JOSE policy or object-order-independent equality found.
  Add an encodable numeric domain, UTF-8 validation of text and decoded
  names/values, recursive uniqueness and semantic comparison.
- **pkg7.** Kestrel strings-light/split-chars-repeatedly retains empty
  components unlike std/strings/strtok. Reuse it, pkg2 canonical base64url
  decoder and standard base64 encoder, and Kestrel crypto/sha-2/sha-256
  definition and size theorem. No JOSE codec or jwe_hash found. Add inverse,
  shape and segment-binding results. RFC 7515 and 7516 supply fixtures.
- **pkg8.** Searched draft hash, SHA, KDF, concatenations, OPAQUE and LP,
  local transcript and Concat KDF symbols and Community Books paths.
  Reuse pkg2 lp-fields parser, injectivity and prefix uniqueness, Kestrel
  list lemmas, pkg4/kdf/concat-kdf definitions and RFC 7518 Appendix C
  fixture where applicable. No R2PS FIDO transcript theorem found.
  Distinguish LP and fixed-width results from underspecified byte layouts.

Night 2 implementation detail. At the same pin, std/osets/primitives
and membership supply ordered insertion, membership and extensionality
for semantic objects. Kestrel utilities/strings/chars-codes supplies the
ASCII projections for pkg7. The combined header reader reuses pkg6
directly. RFC examples and locally derived cases are distinguished in
each test book.

## 2026-12-13 · Package C symbolic G3, G4 and G6a

- Searched [W1.1](report/reuse/W1.1-reuse.md), [W3.1](report/reuse/W3.1-dsym-reuse.md) and their published-model references for response agreement, disclosure and role separation. Cryptis OPAQUE and the surveyed WebAuthn models inform the separation of assumptions. None of the surveyed statements supplies this pending-entry or DE-PWD contract.
- Searched VCVio 1527575 and [W8.1](report/reuse/W8.1-vcvio-audit.md) for role separation and observer machinery. Computational experiments stay deferred. Searched DyLean 066c6f9 (AttackerKnowledge) and LeanDY e070598 (Lib/Attacker, Lib/Crypto) for knowledge and secrecy. Retained the existing ACL2 deduction relation and the typed Lean statement vocabulary to avoid a second encoding.
- Searched Kestrel and Community Books filenames for deduction, protocol and set/list tools. Reviewed lists-light subset and duplicate-removal options. The existing model's lists and observation rules suffice. Lean uses core List lemmas. No new dependency.
- G3. Searched the certified R2PS model for composition, publication, erasure and later exposure proofs. Reused `sp-ready-one`, `sp-shared-view`, `dy-legacy-exact`, the device frame, the combined disclosure schedule and the service and reply wrapping lemmas. Extended the observer without adding equations.
- G4. Searched for pending entries, history, receipt identity and consumption. Reused the W5.3 response books through `response/witness`, including `ra-g4a-occurrence`, `ra-g4b-origin` and `ra-g4b-full`. The one-exchange refinement alone does not establish cross-owner uniqueness.
- G6a. Searched the compromise layer for interface, separation and coverage. Reused `compromise/bound`, `cp-covered`, `cp-calls`, `cp-snapshot-at`, `cp-view`, `cp-initial` and `ds-iff`. Extended the two role inventories to handle independent keys.
- Review follow-up. Checked `compromise/interface`, `compromise/separation` and `sym-c/g6-frame`. Their channel and effective values already have distinct labels, so the common-label control needs a separate agreement projection. Reused the generic frame contract, deduction theorem, occurrence search, snapshot interface and prior ledger. The G4 counterexample reuses the existing W5.3 service constructors. The Lean proof examples reuse `Witness.device` and its operation records.

## 2026-12-13 · Package A, symbolic G5o and G7

Search before new proofs at `382b7e1`. Scope is single-subject interval ownership, measured paths, exposure classes, slot isolation and credential installation.

- Searched the local VCVio sources for credentials and query-bound lemmas. The `SimulateQ` resource lemmas concern query accounting. They do not model installed generations or serialized releases. Defer probability transfer.
- Searched Community Books filenames for OPAQUE, credentials, ledgers and intervals and inspected Kestrel `lists-light`, maps and alists. The interval library concerns numeric domains. Reuse ACL2 list recursion and existing certified dependencies instead of a new collection library.
- Compared [LeanDY](https://github.com/SecPriv/leandy), [DyLean](https://github.com/BobDyLean/dylean/tree/066c6f9) and the [pinned trace-library inventory](report/reuse/W3.1-dsym-reuse.md). Searched published symbolic protocol models for OPAQUE and credential changes and consulted the [Cryptis OPAQUE inventory](report/reuse/W1.1-reuse.md). Compromise and trace reasoning are relevant, but the inspected results do not give R2PS charging intervals or the installation transition.
- Reuse the local `opa-*` ledger, `oa-g5o-at`, `wc-correspondence`, `wc-reopened`, `g7-*` and `g7gen` transition families, plus Lean `G5.activeBefore`, `owned` and `Budgeted`. Keep the actual release and installation observations separate from policy premises. No imported result establishes cross-language correspondence by itself.

## 2026-12-13 · Package B, symbolic G1, G2, G7, G8 and G9

Search before the first proof at `7cee244`. The W1.9 text is unchanged.

- Searched local VCVio `1527575` for authentication, replay and query logs. BR93 and the logging examples concern computational experiments. No quantitative transfer is used.
- Searched Kestrel and Community Books for alists, lookup, assignment and protocol books. Kestrel `alists-light/lookup-equal` and `std/alists/put-assoc-equal` are relevant. Prefer the model's existing alist operations and ACL2 list induction so the original equality and missing-value conventions remain visible.
- Searched DyLean `066c6f9` (signatures, SignedDH and ACME) and LeanDY `e070598` (SimpleAuth and OneHop), with the [local comparison](report/reuse/W3.1-dsym-reuse.md). Their event correspondence patterns inform the ordering of checks. Neither supplies the R2PS receiver's mode map or session store.
- Compared published [FAPI 2.0](https://publ.sec.uni-stuttgart.de/hosseynikuesterswuertele-iacr-2024-078.pdf) and the [WebAuthn inventory](report/reuse/W1.1-reuse.md) for session and identity binding. The models differ in message and state formats. No theorem is imported.
- Searched the certified R2PS books for `sp-g1a-agreement-slice`, `sp-g1a-injective-slice`, `sp-g1b-slice`, `sp-g2-slice`, L3 routing, `g9-each-success`, `g9-no-downgrade`, `cx-g8a-receipt`, `cx-g8b`, `cx-interleave` and the G7 generation/write history. Reuse those interfaces where their observations match. For the coordinated G7 change reuse the atomic unlock fixture and the independent credential and authority observations. Preserve the separation between a policy decision and actual store writes.

## 2026-12-13 · Phase 3, trace format 1.2 (B3)

Search before proof work on `7cee244`. The reuse target is a typed, observer-preserving extension of the existing witness export.

- Searched the [VCVio inventory](report/reuse/W8.1-vcvio-audit.md) for trace replay, events and query accounting. Query bounds do not supply the R2PS event or occurrence mappings.
- Searched Kestrel and Community Books for JSON and list processing. Keep the existing certified string, list and rendering dependencies to preserve canonical bytes.
- Compared event and trace support in the [pinned LeanDY and DyLean survey](report/reuse/W3.1-dsym-reuse.md) and the [DyLean spike](report/reuse/2026-12-13-w3.3-dylean-spike.md). Neither supplies this format or the W1.8 payload map.
- Searched the [published model inventory](report/reuse/W1.1-reuse.md) for OPAQUE and WebAuthn witnesses. Their completion properties do not identify R2PS ledger transitions or receipt IDs.
- Reuse the local `w59` row renderer and observer projection, `ec` capture and edge checks, the W1.7 fixture drivers, Package A lifecycle and accounting facts where applicable, and `replay11` checks. Distinguish observed transitions from external evidence throughout.

## 2026-12-13 · W5.10a · Joint policy

Searched before proving the joint step at `4d910aa`.

- Searched VCVio for WSCA, OPRF, WebAuthn, reopening, rate limits, termination and query bounds. Example query bounds do not supply a serialized installation, release or unlock rule.
- The same policy terms in LeanDY and DyLean produced no matching Lean source. The [symbolic inventory](report/reuse/W3.1-dsym-reuse.md) and [published-model survey](report/reuse/W1.1-reuse.md) cover Cryptis OPAQUE and WebAuthn. Neither surveyed result combines both credentials with R2PS admission and revocation.
- Searched Kestrel and Community Books filenames for credentials, OPAQUE, WebAuthn, revocation and update-nth. The list update libraries do not provide this cross-slot transition. Keep the existing G7 accessors and ACL2 list operations.
- Reuse the checked substitutions in `w510-layers`, pkg9 and pkg10, the FIDO log, G7 and Package A's run table, and the Package C response fixture. Keep provider approval, sampling and erasure contracts separate.

## 2026-12-13 · W5.10b generated histories

- Inspected the local [VCVio audit](report/reuse/W8.1-vcvio-audit.md), DyLean at 066c6f9 and LeanDY at e070598 for trace replay, witness indexing and atom renaming. Authentication examples and game interfaces give useful separation of events and conclusions, but no R2PS command interpreter.
- Checked Kestrel's JSON, alist and cryptography books and the Community Books pipeline used by W5.9. Reuse the repository's certified event renderer, parser and state machines in preference to a second encoding.
- Compared the published Cryptis OPAQUE and WebAuthn work in the [W1.1 survey](report/reuse/W1.1-reuse.md). Their factor-specific premises leave the R2PS policy and scoped replay store to the joint instance.
- Inspected W5.10a's decision, fixtures and joint invariants, Package B's terminal and namespace checks, the W1.7 cases, event coverage 1.2 and Lean's replay12. Existing case projections are comparison data only. Drive the joint policy from inputs and observe its actual decisions before classifying a branch.

## 2026-12-13 · Phase 4 H · Handler histories

Search before new proofs on `ae42e4c` for serialized handler writes, delivery history, accounting, routing and reply order.

- Searched the [VCVio inventory](report/reuse/W8.1-vcvio-audit.md) for freshness and accounting. Wire freshness transfer assumes an injective map. It cannot supply the provider's actual cross-scope ID contract.
- Searched Kestrel and Community Books for reservation, ledger, session and list or lookup facts. Reuse ACL2 list induction and the existing certified store lookup and update facts. No matching R2PS handler invariant was identified.
- Compared [LeanDY and DyLean](report/reuse/W3.1-dsym-reuse.md) and [the DyLean spike](report/reuse/2026-12-13-w3.3-dylean-spike.md). Strict prior histories and earlier charge witnesses are useful. Neither interprets these handler state writes.
- Searched the [published model survey](report/reuse/W1.1-reuse.md) for credential replacement and OPAQUE accounting. Model-level registration results do not prove R2PS dispatch or retirement order.
- Use Package A's ga-handler, sa-adapter, sa-interval, sa-delivery and sa-measured families, the reopen simulation and existing handler lemmas. Separate observed changes from external inputs, especially provider independence and A7a.

## 2026-12-13 · Phase 4 P · Privacy projections

- Searched local VCVio, LeanDY and DyLean sources for observation, deducibility, secrecy, erasure, noninterference, pending and wire. VCVio's examples concern computational claims. LeanDY's labels and DyLean's AttackerKnowledgeTheorem do not share the handler state, occurrence IDs or retention semantics.
- Searched Kestrel and Community Books for prefix, subsequence, deduction and privacy support. The list prefix and subsequence books do not implement per-owner indices. Use existing ACL2 list recursion and the model's trace and frame lemmas.
- Checked the [W1.1 survey](report/reuse/W1.1-reuse.md) and [W3.1 inventory](report/reuse/W3.1-dsym-reuse.md) for Cryptis OPAQUE and WebAuthn. Neither surveyed result supplies a WSCA application handoff or the R2PS observer projection.
- Reuse Package C's G3 publication, G4 consumption and G6 role results, W5.10a's serialized policy, and the certified handler reply, dispatch and client facts. Keep actual output production independent of secrecy conclusions.

## 2026-12-13 · DyLean W1.9 cross-check

- Searched the local VCVio audit tree and LeanDY and DyLean sources for replay, erasure, key compromise, mode enforcement and attacker knowledge. LeanDY has another attacker representation. DyLean supplies the byte knowledge and trace machinery already instantiated by the spike. The computational audit does not supply a WSCA receipt rule.
- Searched Kestrel and Community Books for replay and suffix support. The JVM and utility facts do not represent the receiver. Use Lean core lists and arithmetic.
- Reviewed the [published model survey](report/reuse/W1.1-reuse.md), [symbolic inventory](report/reuse/W3.1-dsym-reuse.md) and [V1 report](report/reuse/2026-12-13-w3.3-dylean-spike.md). Use the pinned spike terms, packet origin and knowledge proofs. Compare the receiver and observer to Packages B and C without importing their conclusions.

## 2026-12-13 · W5.10b review corrections

Revisited the W5.10b search above. VCVio's game interfaces and the surveyed PAKE and WebAuthn models do not supply a proof over these JSONL histories. Kestrel's lookup lemmas and the LeanDY and DyLean trace libraries do not carry the W1.9 projections. Reused the certified W5.10a policy and Package B channel, replay12's canonical reader, typed event map, unlock and lifecycle generators, and G5.Sample.allPrefixes. The source binding and branch declarations run in Lean for each supported key.

## 2026-12-13 · W5.10c slice C2

Search before new proofs on `1e20007` for policy variants, decision logs and state transitions.

- Searched [VCVio](report/reuse/W8.1-vcvio-audit.md) for credential, history and identifier arguments. Its computational primitives do not establish the symbolic adapter.
- Searched Kestrel and Community Books for table lookup and history facts. Retain the certified ACL2 map and list operations already used by the handler proofs.
- Compared [LeanDY and DyLean](report/reuse/W3.1-dsym-reuse.md) and [the DyLean spike](report/reuse/2026-12-13-w3.3-dylean-spike.md). Ordered event references are reusable ideas. The existing joint candidate provides the matching transitions.
- Searched the [published model survey](report/reuse/W1.1-reuse.md) for OPAQUE and credential replacement models. These do not supply joint decision logs or policy variants.
- Reuse W5.10a and W5.10b, Phase 4 H and Package A. Require an explicit relation before transferring a concrete handler fact to a generated symbolic history.

## 2026-12-13 · W5.10c slice C3

- Searched VCVio and its dependencies for paired worlds and indistinguishability, and LeanDY and DyLean for attacker knowledge. Perfect secrecy and symbolic closures lack the candidate's session, delivery and provider observations.
- Searched Kestrel and Community Books projects for key inventories, erasure and paired worlds. No matching adapter surfaced. The [published model survey](report/reuse/W1.1-reuse.md) records Cryptis OPAQUE's different disclosure game.
- Reuse the full W5.10b transition function and plan inputs, Package C, Phase 4 P producers, per-cut frame, cleanup, P2 boundary and role lemmas. Check the actual rows independently of the earlier classifications. Use the existing Privacy predicates on the Lean side.

## 2026-12-13 · W5.10c C1

- Reviewed the local VCVio audit (W8.1), the published OPAQUE and WebAuthn models in W1.1 and the W3.1 symbolic comparison. The authentication interfaces separate signing authority from agreement. They do not model these pending, effect or registration stores.
- Searched DyLean Trace and TraceRuntime and LeanDY SimpleAuth and TraceOperations. Reused the repository's typed histories and replay12 source binding since they already represent the W1.9 predicates and the exact exports.
- Searched Community Books projects and Kestrel alists-light for lookup and replay results. Used the certified Package B cache and first-completion lemmas for the actual scoped receiver. Used the existing G9 public framing fixtures with a separate provider schedule.
- Inspected Phase 4 P at 08e399f for cp-history, cp-linked-accept, cp-consumed-once and cp-local-disposition. Transfer of the continuous client history remains an explicit dependency. No Phase 4 files changed.

## 2026-12-13 · W5.10d · Joint lifecycle and replay

- Searched the [VCVio audit](report/reuse/W8.1-vcvio-audit.md), [LeanDY and DyLean review](report/reuse/W3.1-dsym-reuse.md), [DyLean spike](report/reuse/2026-12-13-w3.3-dylean-spike.md) and [protocol models](report/reuse/W1.1-reuse.md) for change, expiry and lifecycle transition support. These sources do not implement this registration state or replay schedule.
- Checked Kestrel and Community Books reuse notes for list and event-order facts. Use Lean Std lists with the existing Joint membership and ordered-observer lemmas. Reuse W5.10a decisions, W5.10b fixed accounting evidence, and trace 1.2 readers. The ACL2 handler projections in C2 are a comparison boundary, external to this base.

## 2026-12-13 · W5.10e final protected reply

- Searched local VCVio, LeanDY and DyLean sources for last use, erasure, session end and final reply. VCVio's game and representation lemmas do not order these handler events. No matching LeanDY or DyLean lemma surfaced.
- Searched the Kestrel and Community Books project trees for the same terms. The memoization and PLTPA matches do not bind a session key to a published packet. Use ACL2 list operations and the existing CX, J, WB and EC12 definitions.
- Checked the [W1.1 survey](report/reuse/W1.1-reuse.md) and [symbolic inventory](report/reuse/W3.1-dsym-reuse.md) for related protocol models and erasure. Their PAKE and FIDO results do not supply this projection or a client disposal event.
- Reused the typed TransportCases finalReply example, Transport.Receipt and LocalAnte, the trace 1.2 reader and the W5.10b exact-input proof pattern. The new comparison uses positions within a commit.

## 2026-12-13 · W5.10c C1b

- Revisited the local W8.1 VCVio audit, W1.1 and W3.1 reuse notes and their OPAQUE and WebAuthn model references. None provides the project-specific receiver role ledger or the continuous pending-store projection.
- Inspected DyLean TraceRuntime and Trace, and LeanDY SimpleAuth.TraceOperations. The local Privacy.P4Client projection already preserves receipt ownership and eligibility for exactly these types. Reused it with Flight.certify.
- Searched Kestrel alists-light and Community Books for table and replay lemmas. Reused the certified CX operations, Package B lookup functions and stage checks instead of importing a second cache. Used cp-history and cp-qualified with a proved single-pass fold of the Phase 4 P schedule.

## 2026-12-13 · W5.10c C3b paired tests

- Searched VCVio, LeanDY and DyLean sources for paired worlds, admissible queries, allowed disclosures, direct returns and left/right tests. The VCVio relational program logic and DyLean Merkle tree example do not encode the WSCA observer or this service contract. No suitable LeanDY match surfaced.
- Searched Kestrel and Community Books projects for the same terms. The left/right matches in ATC and Leo describe syntax and evaluation. Use ACL2 list equality, finite plans and the existing certified producer results.
- Checked the [W1.1 survey](report/reuse/W1.1-reuse.md) and [symbolic inventory](report/reuse/W3.1-dsym-reuse.md). The PAKE and WebAuthn results do not give a two-choice service authorization or physical error encoding. Keep those assumptions explicit.
- Reuse C3's full WB executions, annotated test bindings, CX interpretation and provisioning, the W5.10a policy sequence, Phase 4 P projection and displacement results, and Lean Privacy.trialOK, scheduled, selected and view. Compare the projected frames separately from raw ciphertext observations.

## 2026-12-13 · W5.10f client transport failures

- Reused the W4.6b response machine, RA pending and closure predicates, and W5.10b export. ACL2 checks the actual receiver on the same protected reply under three local dispositions.
- Extended Joint with a client state and kept its server decision function. Reused the W1.9 Pending, response, event and history types, the trace 1.2 serializer and the W5.10d comparison. The existing Transport.Example controls describe finite observations. The new transition proofs also track the origin and irreversible retirement of each entry.
