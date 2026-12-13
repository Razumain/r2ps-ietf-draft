# R2PS night 2 | Wire-format certification on 9950

13 December 2026 · Codex · branch `codex/night-2` · base `bc958ad` · reuse `a2862e4` · sources `9317041`

**All 13 books passed.** The 66 exported theorems, 13 local lemmas and 65 executable assertions cover parts of W6.1 and W6.3–W6.5. As in night 1, this work was taken ahead of the formal dependency W5.8. The results concern the wire format only. They give no protocol acceptance, cryptographic security or end-to-end implementation theorem. The draft matches `fc13cd4` byte for byte.

## Decision needed on the FIDO2 transcript

Draft lines 536 and 595–598 give conflicting scope signals about key establishment. The five-field concatenation at 598 does not specify enough byte boundaries to infer unique parsing in general. See gaps 7 and 11 for related profile decisions. Record this as a **candidate framing gap**.

For any common prefix consisting of mode and both public keys, the following two splits give the same bytes. Numbers below are hexadecimal octets.

| Task | Signature-shaped suffix |
|---|---|
| `41` | `30 0D 02 01 01 02 08 30 06 02 01 01 02 01 01` |
| `41 30 0D 02 01 01 02 08` | `30 06 02 01 01 02 01 01` |

The shorter DER SEQUENCE occupies the last INTEGER of the longer sequence. The theorem `r2ps-fido-task-sig-boundary-witness` checks distinct components and identical preimages. The longer task contains control codes. No evidence is claimed that a service authorizes these tasks, that a key verifies the signatures or that the hash has a collision on distinct inputs. A separate synthetic example exchanges 97 and 133 copies of byte 04 between the two key positions. This models unknown mixed widths with a leading 04 only. It makes no claim of curve membership. A known, fixed point width per role removes that ambiguity.

**Recommendation for review.** Specify the mode, raw versus base64-encoded inputs, public key encoding and suite, task encoding and presence marker, signature representation, DST octets and whether the nonce salt is decoded. One option is four-octet big-endian LP on all five fields. Encode absent and present-empty task distinctly before framing. The other checked option uses a fixed mode width, fixed uncompressed public key widths per role, LP on task and a trailing signature. Neither option has been selected. No draft or policy files changed.

## What was checked

Paths below are relative to `proofs/acl2/wire/`. The last column gives per-book cert.pl seconds on the final worktree run.

| Book | Main result | Seconds |
|---|---|---:|
| pkg6/decimal | Integer inclusion and a finite decimal scale witness for every admitted number | 0.044 |
| pkg6/utf8 | Scalar decoding, round trip and uniqueness of accepted UTF-8 bytes | 0.137 |
| pkg6/domain | Recursive validity, duplicate rejection, arbitrary nested path validity | 0.190 |
| pkg6/receive | Success implies valid UTF-8 and parsed value, unique names at any object depth, header and p_data shape | 0.168 |
| pkg6/semantics | Equality laws on valid values, scalar and ordered array comparison, object order independence | 0.188 |
| pkg6/json-tests | 33 assertions | 0.172 |
| pkg7/compact | Split and join inverses, alphabet, segment canonicality, 3/5 counts and original first field | 0.315 |
| pkg7/jwe-hash | ASCII AAD, 32-byte digest, standard padded base64, suffix invariance, mismatch rejection, direct-frame equivalence, JWS signing input | 0.373 |
| pkg7/header | Header JSON validation preserves original compact segments | 0.344 |
| pkg7/compact-tests | 24 assertions | 0.341 |
| pkg8/transcripts | DE-PWD layout, invalid-field rejection and recovery, JOSE Concat KDF preimage recovery | 0.186 |
| pkg8/fido-framing | Fixed-width uniqueness, DST split, LP-task uniqueness and all-LP round trip | 0.200 |
| pkg8/transcript-tests | Task/signature witness and 8 assertions | 0.162 |

### W6.1 and W6.3 | JSON

The reuse decision is in `proofs/REUSE.md`. Kestrel's parser preserves member lists and decodes escapes. Its value bridge is unnecessary and cannot by itself enforce uniqueness, UTF-8 or decimal representability. The wrapper validates bytes before parsing, then validates decoded keys and strings recursively. The Unicode books supply the partition and inverse lemmas. We use strict scalar UTF-8 and reject a leading BOM and unpaired escapes. RFC 8259 recommends unique object names. This receiver selects rejection for all duplicates, including JOSE names and nested data, even when values agree.

`r2ps-read-json-nested-names-unique` quantifies over paths through received object members and array entries. NIL denotes failure and :NULL represents JSON null. The generic p_data predicate admits only a string, object or null (lines 341 and 348). Exact rational equality applies to admitted finite decimals. Object comparison uses ordered sets of recursively normalized entries, arrays keep order, and strings have no case folding or Unicode normalization. `r2ps-json-object-order-independent` covers arbitrary permutations. Semantic comparison never supplies signing or hash bytes.

### W6.4 and W6.5 | Hash and KDF input inventory

| Draft lines | Input and scope |
|---|---|
| 215–231 | ECDH-ES Concat KDF uses counter 1, Z, LP(algorithm), LP(U), LP(V), then a 32-bit bit count. `r2ps-jose-hash-input-round-trip` recovers the fields using known Z width and expected output length. The caller supplies decoded party octets in request or reversed response order. Clarify how the identifiers map to base64url apu/apv in [RFC 7518 §4.6.2](https://www.rfc-editor.org/rfc/rfc7518#section-4.6.2). |
| 235–255, 270–278 | Direct JWE has an empty second field. Its AAD and the SHA-256 input for jwe_hash are the ASCII octets before the first period. `r2ps-jwe-hash-only-first-segment` and `r2ps-direct-jwe-hash-check-iff` cover dependence and exact checking within the SHA length bound. JWS uses the original first two segments with one period. The optional JWK thumbprint refers to RFC 7638 and adds no R2PS concatenation. |
| 323–329, 469–510, 675, 708 | OPAQUE transports whole messages. The draft adds no concatenated OPAQUE identity, context or credential encoding. Direct use of a suitable session key adds no framing. A future labelled HKDF profile needs a concrete byte layout before proof. |
| 536, 577–598, 646 | ECDH supplies IKM, nonce supplies salt, and info is DST followed by a fixed 32-byte digest. `r2ps-fido-info-unique` proves that split. The inner hash uses the five fields above. `r2ps-fido-raw-fixed-width-unique` also handles a variable task with fixed mode, key and signature widths. `r2ps-fido-lp-task-unique` requires equal mode widths and 04-prefixed 97- or 133-byte points of known widths per role, with the task framed. `r2ps-fido-lp-all-round-trip` handles five bounded LP fields. rpIdHash takes a single RP ID. WebAuthn internals remain external. |
| 689–708 | Hash-to-curve takes password bytes and the specified suite/DST input. HKDF-Extract uses separate zero salt and x-coordinate IKM. `r2ps-de-pwd-info-round-trip` recovers context and client_id from LP(context) followed by LP(client_id), each shorter than 2³² octets. |

## Fixtures and limits

- pkg6 uses [RFC 3629 §7](https://www.rfc-editor.org/rfc/rfc3629#section-7), [RFC 8259 §§7–8 and 13](https://www.rfc-editor.org/rfc/rfc8259#section-7) and the two JOSE headers. Additional cases are local boundaries, malformed text, type checks, aliasing of names after escapes, nested duplicates and equality checks.
- pkg7 uses [RFC 7515 §3.1](https://www.rfc-editor.org/rfc/rfc7515#section-3.1), [RFC 7516 Appendix A.1](https://www.rfc-editor.org/rfc/rfc7516#appendix-A.1) and [RFC 4648 §10](https://www.rfc-editor.org/rfc/rfc4648#section-10). OpenSSL produced the local hash expectation from the RFC header. The direct-shaped RSA mutation checks framing only. The other mutations are labelled in the source.
- pkg8 uses [RFC 7518 Appendix C](https://www.rfc-editor.org/rfc/rfc7518#appendix-C) with its published A128GCM example, three mutations, two constructed LP cases and two framing examples.

The Kestrel token grammar is reused as given. There is no full grammar equivalence or resource bound on adversarial nesting or exponent size. W6.6 still owns schema, state, header content, cryptographic and acceptance checks. W6.7 and the policy interface remain separate.

## Reproduction and evidence

On `9950-proof` in `/home/peter/r2ps-wt-night2`, ACL2 8.7 and SBCL 2.6.0 used a private copy at `/home/peter/receipts/night2-dev/books` pinned to `bc6f4f49e81a0711214a8d91f0d06e0e084d2204`. No shared installation changes. Each package ran in parallel where dependencies permitted, in detached tmux. Each invocation ran under `~/.local/bin/capped 8` in `proofs.slice`. The ACL2 executable wrapper ran GNU time with `timeout 59 /home/peter/acl2/saved_acl2`. Each source was compared to the source commit and its previous generated artifacts moved aside before certification. All 13 ACL2 exits were 43 and cert.pl exited successfully. No forbidden forms were found. A temporary joint book including all three test books also passed in 0.374 s and is excluded from counts.

| Package | Exported / local | Assertions | Sum of book seconds | Peak KiB | Receipt under acl2/receipts |
|---|---:|---:|---:|---:|---|
| pkg6 | 28 / 0 | 33 | 0.899 | 328624 | 9317041-9950-night2-pkg6.log |
| pkg7 | 28 / 10 | 24 | 1.373 | 432388 | 9317041-9950-night2-pkg7.log |
| pkg8 | 10 / 3 | 8 | 0.548 | 327940 | 9317041-9950-night2-pkg8.log |

From the repository root, verify with `sha256sum -c --quiet proofs/acl2/MANIFEST.sha256`. For a fresh build use the pinned toolchain and the capped wrapper above, set ACL2_SYSTEM_BOOKS to a writable private copy and run cert.pl on the 13 Lisp sources with their night-1 dependencies rebuilt for that path. The earlier tracked night-1 evidence is retained unchanged.

**Provisional certificates.** Final-path certification after approved merge requires Peter's decision on installing the missing certificates for unicode/utf8-decode, kestrel/json-parser/parse-json and kestrel/strings-light/split-chars-repeatedly and their dependencies against `/home/peter/acl2/books`. Rebuild at `/home/peter/r2ps-ietf-draft`, retain the source digests and record the new certificate digests there. No merge or push was performed.
