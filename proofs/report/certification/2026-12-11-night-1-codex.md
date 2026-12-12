# Night 1 ACL2 certification report

**All five packages certified on 9950.** The 145 delivered books certify individually in 0.074–14.567 seconds. A separate ACL2 book loaded all 145 together in 1.002 seconds. Each committed source blob and retained certificate matches its SHA-256 manifest entry and its package receipt. The highest single-job peak RSS was 624,692 KiB. No proof blockers remain.

| Package | Certified books | Source commit | Longest book |
| --- | ---: | --- | ---: |
| 1 · HMAC, HKDF, NIST curves and SEC 1 | 23 | `642409d` | 1.277 s |
| 2 · Strict base64 and LP | 5 | `6458b7d` | 0.305 s |
| 3 · AES-256-GCM | 7 | `435b102` | 0.397 s |
| 4 · ECDSA, ECDH, JOSE Concat KDF and group laws | 98 | `d1eb92d` | 14.567 s |
| 5 · RFC 9380 hash to curve | 12 | `fef1795` | 0.732 s |

The local review branch is `codex/night-1` at `e6587b2f75b5c843386e19a8e610357da80a6f0c` in `/home/peter/r2ps-wt-night1`. Its base is `b1310f70519ba50ab5b342c71b12751717f27d3a`. The joint-load receipt is `/home/peter/receipts/e6587b2-9950-night1-joint.log`. Work finished on 2026-12-11 at 23:36 UTC.

## Package 1 · HMAC, HKDF and the NIST curves

**Certified.** The 23 books in `proofs/acl2/attachments/pkg1/{kdf,curves}/` took 0.118–1.277 seconds each. Source commit `642409d`. Receipt on 9950 at `/home/peter/receipts/642409d-9950-night1-pkg1.log`.

| Item | Books and evidence |
| --- | --- |
| HMAC-SHA-384 | `hmac-sha-384.lisp` specializes the Kestrel HMAC construction. `hmac-hkdf-vectors.lisp` checks all seven RFC 4231 cases, including case 5’s 128-bit truncation. |
| HKDF-SHA-256/384/512 | `hkdf.lisp` implements Extract and Expand. `len-of-r2ps-hkdf-expand` proves the requested octet count for accepted inputs. The API checks the minimum PRK length and the 255-block output limit. The RFC book checks Extract and Expand in RFC 5869 A.1–A.3. The 14 `wycheproof-hkdf-*.lisp` books cover all 83 fixtures for each of SHA-384 and SHA-512, including three over-limit rejections per hash. |
| P-384/P-521 | `nist-curve-parameters.lisp`, `p384-field-prime.lisp`, `p521-field-prime.lisp` and `nist-curves.lisp` supply the domain parameters, mechanically checked field-primality obligations, finite-point validation, scalar multiplication and group closure. Both curves have `*-generator-valid`, `*-coordinates-fit`, `*-point-mul-closure` and `*-point-add-closure` theorems. |
| SEC 1 encoding and scalar fixtures | `sec1-uncompressed.lisp` proves `p384-sec1-decode-of-encode` and `p521-sec1-decode-of-encode`. `curve-tests.lisp` checks the initiator and responder public keys from RFC 5903 §§8.2–8.3, literal point encodings, the P-521 leading zero and malformed inputs. |

The curve parameters come from SEC 2 v2.0 §§2.5.1 and 2.6.1 and correspond to the NIST parameters specified in SP 800-186. ACL2 discharged the `primep` guards using Kestrel’s certified Pratt procedure and witness data from AFP `Pratt_Certificate` (2025-03-17). The downloaded AFP source has SHA-256 `e0425673f62e47bc410f773af2bc5a47612c8129cb1fc4d68595d4d8d823bc69`. [SEC 2](https://www.secg.org/sec2-v2.pdf) · [NIST SP 800-186](https://doi.org/10.6028/NIST.SP.800-186) · [RFC 4231](https://www.rfc-editor.org/rfc/rfc4231) · [RFC 5869](https://www.rfc-editor.org/rfc/rfc5869) · [RFC 5903](https://www.rfc-editor.org/rfc/rfc5903)

## Package 2 · Strict base64 and length-prefix framing

**Certified.** Five books in `proofs/acl2/wire/pkg2/` took 0.184–0.305 seconds each. Source commit `6458b7d`. Receipt on 9950 at `/home/peter/receipts/6458b7d-9950-night1-pkg2.log`.

| Item | Books and evidence |
| --- | --- |
| Padded standard base64 and unpadded base64url | `base64.lisp` and `base64url.lisp` use the Community Books string codec. Both prove `decode-of-encode`, `encode-injective` and `accepted-is-canonical` under the prefixes `r2ps-base64-` and `r2ps-base64url-`. Re-encoding on acceptance rejects incorrect padding, alphabets and trailing bits. |
| LP fields and concatenations | `lp.lisp` and `lp-fields.lisp` prove `r2ps-lp-encode-rejects-overlong`, `r2ps-lp-prefix-unique`, `r2ps-lp-encode-injective`, `r2ps-lp-parse-fields-of-concat` and `r2ps-lp-concat-injective`. The bound is strict at 2³² octets. |
| Tests | `wire-tests.lisp` covers the RFC 4648 §10 examples, their unpadded adaptations, URL alphabet substitutions, negative encodings and LP parser boundaries. [RFC 4648](https://www.rfc-editor.org/rfc/rfc4648) |

## Package 3 · AES-256-GCM

**Certified.** Seven books in `proofs/acl2/attachments/pkg3/` took 0.204–0.397 seconds each. Source commit `435b102`. Receipt on 9950 at `/home/peter/receipts/435b102-9950-night1-pkg3.log`.

`gcm-core.lisp` implements GHASH, GCTR, both J0 paths and authenticated encryption/decryption with octet inputs and a full 128-bit tag. `gcm-guards.lisp` verifies executable guards. `gcm-proofs.lisp` proves `aes256-gcm-decrypt-of-encrypt`, encryption/decryption lengths, `aes256-gcm-accepts-iff-tag-matches` and fixed-input rejection of every other tag. `aes256-gcm-rejects-changed-aad-when-tag-changes` gives the precise changed-AAD result agreed in the assignment. Distinct AAD values can yield the same tag.

`gcm-test-support.lisp`, `gcm-cavp-encrypt-tests.lisp`, `gcm-cavp-decrypt-tests.lisp` and `gcm-wycheproof-tests.lisp` check 25 NIST encryptions, 25 accepted and 25 rejected decryptions, two derived changed-AAD rejections and all 105 AES-256/full-tag Wycheproof cases (76 valid, 29 invalid). The NIST files are `gcmEncryptExtIV256.rsp` and `gcmDecrypt256.rsp` from CAVS 14.0, 2012-08-31. The archive SHA-256 is `f9fc479e134cde2980b3bb7cddbcb567b2cd96fd753835243ed067699f26a023`. [NIST SP 800-38D](https://doi.org/10.6028/NIST.SP.800-38D) · [NIST CAVP GCM vectors](https://csrc.nist.gov/Projects/cryptographic-algorithm-validation-program/cavp-testing-block-cipher-modes)

## Package 4 · ECDSA, ECDH and the JOSE Concat KDF

**Certified.** All 98 books took 0.187–14.567 seconds each. Source commit `d1eb92d`. Receipt on 9950 at `/home/peter/receipts/d1eb92d-9950-night1-pkg4.log`.

The executable package 4 checkpoint is `d615da1`. Its 71 books certified in at most 14.567 seconds each. Receipt on 9950 at `/home/peter/receipts/d615da1-9950-night1-pkg4-core.log`. All package paths below are relative to `proofs/acl2/attachments/pkg4/`.

| Item | Books and evidence |
| --- | --- |
| Verification and JOSE representation | `ec/ec-key.lisp`, `ec/ecdsa-math.lisp`, `ec/ecdsa-verify.lisp` and `ec/ecdsa-raw.lisp` implement the FIPS scalar equation, key validation and fixed-width R‖S representation. `r2ps-ecdsa-raw-decode-of-encode` and `r2ps-ecdsa-raw-signature-length` prove round trip and length. ES384 uses 96 octets. ES512 uses 132. |
| Deterministic signing | `ec/rfc6979.lisp` and `ec/ecdsa.lisp` use Kestrel’s state-update and bounded-retry pattern with the suite-specific hash, bit truncation and order. The retry bound is 2 to the order bit length. Exhaustion returns failure. The public signing API runs the independent verifier before releasing a signature. `es384-sign-success-implies-verifies` and `es512-sign-success-implies-verifies` establish that API's return contract. |
| ECDH | `ec/ecdh.lisp` validates the private scalar and finite peer point, multiplies and emits the affine x-coordinate in fixed-width big-endian form. `r2ps-ecdh-length-when-successful` proves 48 or 66 octets. `ecdh-tests/` exercises the package 1 SEC 1 decoder and ECDH together. |
| Concat KDF | `kdf/concat-kdf.lisp` uses SHA-256, counter 1, three LP-encoded fields and four-octet SuppPubInfo. It accepts 1–32 output octets, with a 32-octet A256GCM wrapper. `len-of-r2ps-jose-concat-kdf` and `len-of-r2ps-jose-a256gcm-key` prove output lengths. `kdf/concat-kdf-tests.lisp` checks the published A128GCM Appendix C example, the independent A256GCM fixture, hash input framing and invalid inputs. |
| Signatures and test coverage | The two `ec/rfc6979-es*-tests.lisp` books check the published P-384/SHA-384 and P-521/SHA-512 public keys, first nonces and fixed-width signatures for “sample” and “test”. The two `ec/wycheproof-es*-tests.lisp` books and `ecdsa-tests/` cover every case in the pinned IEEE P1363 verification fixture files. |

| Wycheproof file under `testvectors_v1/` | Valid | Invalid | Optional compressed key | Total |
| --- | ---: | ---: | ---: | ---: |
| `ecdsa_secp384r1_sha384_p1363_test.json` | 193 | 87 | 0 | 280 |
| `ecdsa_secp521r1_sha512_p1363_test.json` | 231 | 87 | 0 | 318 |
| `ecdh_secp384r1_ecpoint_test.json` | 771 | 18 | 1 | 790 |
| `ecdh_secp521r1_ecpoint_test.json` | 632 | 28 | 1 | 661 |

The two optional compressed-key inputs are rejected by the requested uncompressed SEC 1 profile. A fixture-ID audit found each of the 2,049 cases exactly once across the corresponding verification or ECDH test books. [FIPS 186-5](https://doi.org/10.6028/NIST.FIPS.186-5) · [RFC 6979](https://www.rfc-editor.org/rfc/rfc6979) · [RFC 7518](https://www.rfc-editor.org/rfc/rfc7518) · [Pinned Wycheproof inputs](https://github.com/C2SP/wycheproof/tree/c0cfeee0654850a5f407628a00381e6e685227cd/testvectors_v1)

The ordinary signing proof uses the actual Kestrel affine-addition and double-and-add functions. `ec/p384-group-prime.lisp` and `ec/p521-group-prime.lisp` discharge subgroup order primality. `ec/ecdsa-scalar-proof.lisp` proves `r2ps-ecdsa-signing-scalar-equation`. `ec/ecdsa-conditional-proof.lisp`, `ec/rfc6979-proof.lisp` and `ec/ecdsa-group-proof.lisp` propagate that fact through the nonce retry loop and reduce verification to a group equality.

The `group/` and `group-regular/` books discharge that equality. `generator-annihilation.lisp` proves [n]G = O for both generators. `scalar-linearity.lisp` and `scalar-periodicity.lisp` derive the scalar laws for the concrete operations. `nonsingularity.lisp` proves the derivative is nonzero at a zero of the curve polynomial on a nonsingular curve. The remaining geometric books cover secants, tangents, vertical sums, inverse cancellation, repeated points and infinity. `group/associativity.lisp` proves `r2ps-sw-add-associative`, `r2ps-p384-addition-associative` and `r2ps-p521-addition-associative`.

`ec/ecdsa-direct.lisp` performs deterministic signing and JOSE encoding. `ec/ecdsa-concrete-proof.lisp` proves `r2ps-ecdsa-sign-direct-verifies`, `es384-sign-direct-verifies` and `es512-sign-direct-verifies`. The sole hypothesis is that the direct signer returned a signature. The proof discharges the group laws on both curves. `r2ps-ecdsa-sign-equals-direct` also proves that the checked and direct APIs agree for all inputs, including failures. An independent gate replay through the direct entry points reproduced all four published suite-matching signatures, taking 1.284 seconds for P-384 and 2.248 seconds for P-521.

## Package 5 · RFC 9380 hash to curve

**Certified.** The 12 books in `proofs/acl2/attachments/pkg5/` took 0.074–0.732 seconds each. Source commit `fef1795`. Receipt on 9950 at `/home/peter/receipts/fef1795-9950-night1-pkg5.log`.

| Item | Books and evidence |
| --- | --- |
| XMD and hash to field | `expand-message-xmd.lisp` and `hash-to-field.lisp` implement SHA-384/512 expansion, including the oversized-DST rule and hash input bounds. `len-of-r2ps-expand-message-xmd`, `len-of-r2ps-hash-to-field` and `r2ps-hash-to-field-in-range` establish the output sizes and both field-element ranges. The suite caller supplies a nonempty domain separation tag. |
| Simplified SWU | `simple-swu.lisp`, `swu-square-root.lisp`, `swu-map-correctness.lisp` and `swu-curves.lisp` prove the square-root fallback and the generic `swu-map-satisfies-curve-equation` theorem. `p384-map-to-curve-simple-swu-valid` and its P-521 counterpart establish finite valid points for each map. |
| Raw output and DE-PWD | `hash-to-curve.lisp` adds the two maps and clears the cofactor. Both `*-clear-cofactor-identity` theorems establish that this operation preserves the point. Both `*-hash-to-curve-member` theorems place the raw result in the curve group, which includes infinity. The DE-PWD operation rejects infinity. Both `*-de-pwd-hash-to-curve-success-is-finite` theorems establish that success returns the finite raw result. |
| Tests | `rfc9380-test-support.lisp` and `rfc9380-{xmd,field,map,curve}-vectors.lisp` check all 30 Appendix K.1–K.3 XMD outputs, including long DSTs. For every one of the ten Appendix J.2.1/J.3.1 inputs they check both field elements, both mapped points and the final raw point. Eight additional assertions exercise identity rejection, generator acceptance and invalid input handling. |

The fixtures are from the RFC’s companion repository at `664b13592116cecc9e52fb192dcde0ade36f904e`. Appendix K supplies SHA-256 and SHA-512 XMD outputs. The P-384 field vectors exercise SHA-384 XMD within the suite. [RFC 9380](https://www.rfc-editor.org/rfc/rfc9380) · [Pinned RFC fixture files](https://github.com/cfrg/draft-irtf-cfrg-hash-to-curve/tree/664b13592116cecc9e52fb192dcde0ade36f904e/poc/vectors)

## Reuse, execution and trust boundary

The branch started at `b1310f70519ba50ab5b342c71b12751717f27d3a` on 9950. The package reuse searches are in `proofs/REUSE.md`, first committed at `034e5cb`. ACL2 8.7 and the Kestrel/Community Books inputs are pinned to `bc6f4f49e81a0711214a8d91f0d06e0e084d2204`. Reused definitions include SHA-2, HMAC, the AES block cipher, finite-field arithmetic, short-Weierstrass addition and double-and-add, byte packing, and the standard base64 codec. The curve implementation uses the published SEC 2 parameters. The field and subgroup prime certificates discharge the mechanical prime-field obligations.

The original ACL2 installation lacked several dependency certificates. Builds used a copy of the pinned Community Books tree at `/home/peter/r2ps-wt-night1/.night1/books` and the existing `/home/peter/acl2/saved_acl2` binary. The gate launched `cert.pl` in detached tmux, with at most four concurrent certifier processes in `proofs.slice`, an 8 GiB limit per job and a 59-second timeout. Each receipt records the measured per-book wall time, process peak RSS and log paths. The fixture data serve as external expected results. The functional theorems use ACL2 proofs.

The corpus pins C2SP/Wycheproof at `c0cfeee0654850a5f407628a00381e6e685227cd`. The two HKDF inputs are `testvectors_v1/hkdf_sha384_test.json` and `hkdf_sha512_test.json`. The GCM input is `testvectors_v1/aes_gcm_test.json`, SHA-256 `985e5ecc172e181eaf49e89508b9470dcf478002eb7e8559c707eb42dc97dfe7`. The EC fixture books identify their original files and test-case numbers. [Pinned Wycheproof vectors](https://github.com/C2SP/wycheproof/tree/c0cfeee0654850a5f407628a00381e6e685227cd/testvectors_v1)

The manifest is `proofs/acl2/MANIFEST.sha256`. It pairs each source hash with the hash of its actual retained certificate and names the receipt. The source commit precedes its manifest commit so the receipt can name the exact source SHA. From `/home/peter/r2ps-wt-night1`, run `sha256sum -c --quiet proofs/acl2/MANIFEST.sha256` to check the retained artifacts. The gate and system-books copy remain in the worktree for replay.

**No trust tags were used.** The audit checked every delivered `.lisp` and `.acl2` file for `skip-proofs`, `defaxiom`, `defttag` and `:ttags`. All 145 individual gate transcripts passed the trust diagnostics check. The joint book certified with ACL2’s default trust-tag policy. Its ACL2 process returned 43 after writing the certificate, the cert.pl convention for a successful ACL2 child. The enclosing cert.pl run returned 0.

The final manifest SHA-256 is `23ad1a7331df559360cc371ba08824042e44d7c45545d6655f5a14d1f5867801`. The audit verified unique source/certificate pairs, their contents against each named source commit and the final Git tree, and their correspondence with the five receipts. The branch and all commits remain local to 9950 for review.
