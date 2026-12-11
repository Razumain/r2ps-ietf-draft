# Reuse log

Every proof task starts here (PLAN.md section 1, "Reuse first"). Newest entries first. Each entry records the task, where we searched, what was found and not found, and the decision.

## 2026-12-11: first survey, before any proof (P0)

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
