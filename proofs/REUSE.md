# Reuse log

Every proof task starts here (PLAN.md section 1, "Reuse first"). Newest entries first. Each entry records the task, where we searched, what was found and not found, and the decision.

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
