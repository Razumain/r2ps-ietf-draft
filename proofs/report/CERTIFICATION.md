# R2PS certification report

*A living record of every machine-checked result in this repository. New certification batches are added as numbered entries in section 5, and the summary tables in sections 3 and 4 are updated with them. Earlier entries are never rewritten; a correction is recorded as a new entry. Paths are relative to `proofs/`.*

**Status, 2026-12-12.** 145 ACL2 books are certified: the cryptographic and encoding building blocks for the S384 and S521 suites. They make up batch 1 (entry 5.1), certified again at its final path as entry 5.2. No protocol-level theorem is certified yet. No Lean result is certified yet.

## 1. Method

**What a certificate shows.** ACL2 writes a `.cert` file only after it has admitted every event in a book and checked every proof. Test vectors are written as `assert-event` forms, so a book does not certify if a vector fails. For a Lean result, the equivalent evidence is a clean `lake build` together with the axiom audit (PLAN §1).

**Rules every entry meets.**
- No `skip-proofs`, `defaxiom` or trust tags in our books. No `sorry` in Lean, which may use only `propext`, `Classical.choice` and `Quot.sound`.
- Each ACL2 book certifies in under 60 seconds; a slower book is split.
- Proof jobs run under `~/.local/bin/capped` in `proofs.slice` on the 9950, and each run leaves a receipt.
- The certificates committed to the repository are produced in the repository checkout against the pinned books install. Their digests are recorded in `acl2/MANIFEST.sha256`.
- Well-established sources are used as given (PLAN §1): certified Community and Kestrel Books, RFCs, NIST and SEC standards, and Wycheproof. Only mechanical prover obligations and newly introduced claims are checked.

**Trusted base.** ACL2 and SBCL; the Community and Kestrel Books we include, at their pin; and the external vector files, at their pins. `AUDIT.md` explains how to check the digests and certify again from source.

## 2. Toolchain

| Component | Pin |
|-----------|-----|
| ACL2 and Community/Kestrel Books | `bc6f4f49e81a0711214a8d91f0d06e0e084d2204` (2026-03-23), ACL2 8.7 |
| Lisp | SBCL 2.6.0 (Debian) |
| Books install for committed certificates | `/home/peter/acl2/books` |
| Repository path for committed certificates | `/home/peter/r2ps-ietf-draft` |
| Wycheproof | C2SP/wycheproof `c0cfeee0654850a5f407628a00381e6e685227cd` |
| RFC 9380 vectors | cfrg/draft-irtf-cfrg-hash-to-curve `664b13592116cecc9e52fb192dcde0ade36f904e` |
| NIST GCM vectors | CAVS 14.0 (2012-08-31), archive SHA-256 `f9fc479e…f26a023` |
| Lean | 4.36.0; not yet used for a certified result |

## 3. Ledger

| Entry | Date | What | Books | Commit | Evidence |
|-------|------|------|------:|--------|----------|
| 5.1 | 2026-12-11 | Night-1: crypto and encoding building blocks, by Codex | 145 | `e6587b2` (merged as `890d6b8`) | `report/certification/2026-12-11-night-1-codex.md`; receipts `acl2/receipts/*-night1-*.log` |
| 5.2 | 2026-12-12 | Batch 1 certified again in the main checkout; certificates committed | 145 | `3f69d61` | `acl2/receipts/4300287-9950-certify-main.log`; manifest SHA-256 `0162ae25…8796b` |

## 4. Certified results by component

Paths are relative to `proofs/acl2/`. "Work item" refers to `WORKPLAN.md`.

| Component | Books | Main theorems | External checks | Work item |
|-----------|-------|---------------|-----------------|-----------|
| HMAC-SHA-384/512, HKDF-SHA-256/384/512 | `attachments/pkg1/kdf/` (17) | `len-of-r2ps-hkdf-expand`; HMAC built on Kestrel's construction | RFC 4231 (7 cases); RFC 5869 A.1–A.3; Wycheproof HKDF, 83 cases each for SHA-384 and SHA-512 | W7.2 |
| P-384 and P-521 curves, SEC 1 points | `attachments/pkg1/curves/` (6) | `*-generator-valid`, `*-point-add-closure`, `*-point-mul-closure`, `*-sec1-decode-of-encode`; field primality by Kestrel's Pratt procedure | RFC 5903 §§8.2–8.3; SEC 2 parameters | W7.2 |
| Strict base64 and base64url | `wire/pkg2/` (2 + tests) | `decode-of-encode`, `encode-injective`, `accepted-is-canonical` | RFC 4648 §10, plus negative cases | W6.2 |
| `LP()` framing | `wire/pkg2/` (2 + tests) | `r2ps-lp-encode-injective`, `r2ps-lp-parse-fields-of-concat`, `r2ps-lp-concat-injective`; bound 2³² octets | parser boundary cases | W6.5 |
| AES-256-GCM | `attachments/pkg3/` (7) | `aes256-gcm-decrypt-of-encrypt`, `aes256-gcm-accepts-iff-tag-matches`, rejection of every other tag for fixed inputs | NIST CAVP (25 encrypt, 50 decrypt); Wycheproof 105 cases | W7.2 |
| ECDSA ES384/ES512 | `attachments/pkg4/ec/`, `ecdsa-tests/` | `es384-sign-direct-verifies`, `es512-sign-direct-verifies`, `r2ps-ecdsa-sign-equals-direct`, `r2ps-ecdsa-raw-decode-of-encode` | RFC 6979 P-384 and P-521 vectors; Wycheproof P1363, 280 + 318 cases | W7.2 |
| Curve group laws | `attachments/pkg4/group/`, `group-regular/` | `r2ps-p384-addition-associative`, `r2ps-p521-addition-associative`, [n]G = O, scalar linearity and periodicity | — | W7.2 |
| ECDH and JOSE Concat KDF | `attachments/pkg4/ec/ecdh.lisp`, `ecdh-tests/`, `kdf/` | `r2ps-ecdh-length-when-successful` (48 or 66 octets), `len-of-r2ps-jose-concat-kdf`, `len-of-r2ps-jose-a256gcm-key` | Wycheproof ECDH, 790 + 661 cases; RFC 7518 Appendix C | W7.2 |
| RFC 9380 hash-to-curve | `attachments/pkg5/` (12) | `swu-map-satisfies-curve-equation`, `*-hash-to-curve-member`, `*-de-pwd-hash-to-curve-success-is-finite` | RFC 9380 K.1–K.3 (30 XMD outputs); J.2.1 and J.3.1 (10 inputs each, every step) | W7.2 |

**Scope limits of these results.** They are functional-correctness results, not security proofs. Security comes from the Lean computational layer and the assumptions in GOALS.md.
- GCM: rejection is proved for a changed tag at fixed inputs. There is no claim that every change to the AAD is rejected, since distinct AADs can share a tag.
- The ES384 and ES512 sign-verifies theorems assume only that the signer returned a signature.
- Hash-to-curve: the raw output is a group element and can be the point at infinity. The DE-PWD API rejects infinity, and success yields a finite point.
- Constant-time behaviour and side channels are out of scope here.

## 5. Entries

### 5.1 Night-1 building blocks (2026-12-11)

**Who and where.** Codex ran the batch on the 9950 on branch `codex/night-1`, based on `b1310f7`. It finished at 23:36 UTC on 2026-12-11. The brief is in `~/Documents/r2ps-review/night-1/BATCH.md`. Codex's full report is archived unchanged as `report/certification/2026-12-11-night-1-codex.md` (SHA-256 `6c913d72…6cb512`).

| Package | Books | Source commit | Longest book | Receipt |
|---------|------:|---------------|-------------:|---------|
| 1 · HMAC, HKDF, curves, SEC 1 | 23 | `642409d` | 1.277 s | `642409d-9950-night1-pkg1.log` |
| 2 · base64, `LP()` | 5 | `6458b7d` | 0.305 s | `6458b7d-9950-night1-pkg2.log` |
| 3 · AES-256-GCM | 7 | `435b102` | 0.397 s | `435b102-9950-night1-pkg3.log` |
| 4 · ECDSA, ECDH, Concat KDF, group laws | 98 | `d1eb92d` | 14.567 s | `d1eb92d-9950-night1-pkg4.log` (core checkpoint `d615da1-…-pkg4-core.log`) |
| 5 · hash-to-curve | 12 | `fef1795` | 0.732 s | `fef1795-9950-night1-pkg5.log` |

All 145 books loaded together in 1.002 s (`e6587b2-9950-night1-joint.log`). The largest peak RSS for a single job was 610 MiB. Up to four certifier processes ran in parallel, each capped at 8 GiB and timed out at 59 s.

**Review (Claude, 2026-12-12).** All 290 manifest digests matched. No forbidden forms were found. The longest book was under 60 s. Reuse of Kestrel and Community Books was confirmed from the include-books. The certifications were trusted on the digests, per Peter's rule, and not repeated for review. The branch was merged into `formal-proof` as `890d6b8`.

**Note.** Codex certified against a private copy of the pinned books tree (`.night1/books` in its worktree), because the books install lacked some dependency certificates. The source tree was identical. Those certificates are valid only inside that worktree, which led to entry 5.2.

### 5.2 Batch 1 at its final path (2026-12-12)

All 145 books were certified in `/home/peter/r2ps-ietf-draft` against `/home/peter/acl2/books`. `cert.pl -j 12` ran under `capped 64`. Including the 44 Community Books dependencies it certified in the books install, it built 189 books in 50.42 s of wall time, with exit status 0 and a peak RSS of 3.4 GiB. The whole run took under 60 s, so every book did.

The `.cert`, `.port` and `.cert.out` files were committed in `3f69d61`. `MANIFEST.sha256` holds the new certificate digests, and every source digest equals the one from entry 5.1. The receipt is `acl2/receipts/4300287-9950-certify-main.log`.

## 6. Adding an entry

1. Certify in the repository checkout against the pinned books install, under `capped`. Keep the receipt in `acl2/receipts/`.
2. Run the forbidden-forms search and check the 60-second rule against the timings.
3. Commit the sources, `.cert`, `.port` and `.cert.out` files and the receipt. Update `MANIFEST.sha256`.
4. Archive the worker's own report, unchanged, under `report/certification/`.
5. Add an entry to section 5. Update sections 3 and 4, and the status line at the top. Never edit an earlier entry.

### 5.3 Night 2 provisional wire-format results (2026-12-13)

Branch `codex/night-2`, source `9317041`. All 13 new ACL2 books passed on 9950 with 66 exported theorems, 13 local lemmas and 65 assertions. The slowest book took 0.373 s. The three test books also loaded together. This batch precedes W5.8 and establishes wire-format results only.

| Package | Books | Assertions | Coverage |
|---|---:|---:|---|
| wire/pkg6 | 6 | 33 | W6.1 and W6.3, strict UTF-8, recursive JSON domain, equality and rejection of duplicate names |
| wire/pkg7 | 4 | 24 | W6.4, lossless compact segments, original signing input, header parsing and jwe_hash |
| wire/pkg8 | 3 | 8 | W6.5, DE-PWD, Concat KDF, conditional FIDO2 framing and boundary witnesses |

The draft leaves the FIDO2 transcript boundaries underspecified. The byte-level counterexample makes no claim of signature validity. See [the report](certification/2026-12-13-night-2-codex.md) for assumptions, proposed fixes, fixtures and timings. Evidence is in `acl2/receipts/9317041-9950-night2-pkg{6,7,8}.log` and the appended section of `acl2/MANIFEST.sha256`. Certificates are provisional at the worktree and private books paths. Entry 5.2 remains the last final-path batch until merge approval and recertification.

### 5.4 Final-path certification of the integrated line (2026-12-13)

Approved by Peter on 2026-12-13 (decisions A2 and A3, `report/decisions/2026-12-13-peter-review.md`). Source commit `ed9b56d` on `formal-proof`, which fast-forwards to `codex/provisional-final` (`fdbc5e2`) and merges W3.1, W8.1, W3.3 and W8.9. All generated ACL2 artifacts were deleted before the run, so every book certified at `/home/peter/r2ps-ietf-draft`.

- **ACL2.** 517 of 517 books, exit 0, no missing certificate, 121 s wall with `cert.pl -j 16`, slowest book 28.80 s (`acl2/impl/refine/l1ext/tests`), none over 60 s. No `skip-proofs`, `defaxiom` or `defttag` in any book. Source and certificate digests for every book are in `acl2/MANIFEST.sha256` (1,034 lines). Under the owner's rule, a matching SHA-256 digest identifies this certification.
- **Shared Community Books.** Peter authorized certifying `unicode/utf8-decode`, `kestrel/json-parser/parse-json`, `kestrel/strings-light/split-chars-repeatedly` and `kestrel/crypto/primes/nist-p-256-base-prime` in `/home/peter/acl2/books`. 24 books built including dependencies, exit 0. Digests are in the receipt folder.
- **Lean.** `lean/computational` (4.36.0): build and 37 axiom-audited theorems, `audit.py` passed. `lean/spike-dylean` (4.37.0-rc1): build and 98 audited declarations. `lean/statements` (4.36.0): build and 93 audited declarations. All use only subsets of `propext`, `Classical.choice` and `Quot.sound`. No `sorry`.
- **Receipts.** `report/certification/receipts-2026-12-13-final-path/`. Host logs under `/home/peter/receipts/final-path-2026-12-13/`.
- **Scope.** This entry certifies the books and Lean projects. It does not settle W1.9, W2.6 or any protocol amendment. The results remain the conditional transfers described in the provisional final report.

### 5.5 Security games merged (2026-12-13)

Peter approved this merge on 2026-12-13. It brings `codex/games` at `4378b87` into `formal-proof` (merge `bb32d5a`).
- **Contents.** One Lean project, `lean/games`: nonce-respecting AEAD with associated data, Gap-CDH, and an ideal online aPAKE core with per-run registration scopes. Also the report `report/games/2026-12-13-games.md` and a REUSE entry. No ACL2 book and no existing statement changes. The contracts C1–C6 remain in force.
- **Check at the canonical path.** Lean 4.36.0, VCVio `1527575`, Mathlib `fc4f59e`. `lake build` succeeded, and `audit.py` exited 0 over 30 theorems. The audit output is byte-identical to the committed `lean/games/axioms.txt`. Axioms are limited to subsets of `propext`, `Classical.choice` and `Quot.sound`, with no `sorry`.
- **Scope.** The games define experiments and prove properties of them. The AEAD bridge is conditional on two A10 premises. The 1FA Gap-CDH result is a target statement only. The aPAKE core is not a UC realization. HANDOVER decision 18 is reflected as a parameter.

### 5.6 W1.9 integration certified at the canonical path (2026-12-13)

Peter approved this merge directly in Claude's session on 2026-12-13 ("Yes, merge"; decision 2A in `report/decisions/2026-12-13-peter-review.md`). W1.9 was approved for symbolic proof work under decision 1A. `formal-proof` was fast-forwarded from `c51a7cf` to `931d755`, which adds three `--no-ff` merges with no conflicts:
- `codex/w1.2` at `246c21e`: the W1.9 goals and threat model, GOALS blob `f4ac9c2`;
- `codex/w1.8b` at `ea53199`: the Lean statements, aligned with W1.9 and G5p rule A;
- `claude/per-run-ids` at `d080e6f`: per-run OPRF identifiers in the ACL2 model, decision 18a.

The same tree was certified first on the trial branch `integrate/w19`, with the same result.

- **ACL2.** All generated artifacts were deleted first.
  - 517 of 517 books, exit 0, no certificate missing.
  - 122 s wall with `cert.pl -j 16`. The slowest book took 28.66 s (`acl2/impl/refine/l1ext/tests`), and none went over 60 s.
  - No `skip-proofs`, `defaxiom` or `defttag`.
  - `acl2/MANIFEST.sha256` has 1,034 lines. Compared with entry 5.4, 7 source digests changed (the per-run identifier books `opa-domain`, `opa-interface`, `opa-witness`, `g7-domain`, `w17/account`, `w59/account` and `w59/witnesses`), along with 183 certificate digests.
- **Trace export.** A fresh `model/ec/export.sh` run produced 103 traces. They are byte-identical to `report/event-coverage/traces` and `lean/statements/replay11/data/traces`.
- **Lean.** All projects use only subsets of `propext`, `Classical.choice` and `Quot.sound`, with no `sorry`.
  - `lean/computational`: 37 theorems audited, and `audit.py` passed.
  - `lean/spike-dylean`: 98 declarations audited.
  - `lean/statements`: 125 declarations audited, 79 theorems and 46 definitions.
  - `check_w19.py` passed. The index (`0b535fa9…67429`), the listing (`1ccec355…6d108`) and the 178 case keys are unchanged, and the audit digest is `4b88f646…cd64`.
  - The replay outputs and audit logs are byte-identical to the certification files: v1.1 103/0/0 (branch checks 7/84/12) and v1 62/40/1.
  - `lean/games`: `lake build` succeeded and `audit.py` passed over 30 theorems.
- **Receipts.** In `report/certification/receipts-2026-12-13-w19/`. Host logs are under `/home/peter/receipts/w19-final-2026-12-13/`.
- **Scope.** This entry certifies the books and Lean projects, and it records W1.9 as the approved statement baseline for symbolic proofs. The W2.6 protocol freeze is not settled. Decisions 18, 22 and 23 remain pending with Stefan. Nothing was pushed.

### 5.7 W1.9 statement fixes and symbolic Packages A and C (2026-12-13)

Peter approved this merge directly in Claude's session on 2026-12-13 ("Yes, merge"). `formal-proof` was fast-forwarded from `63c2c93` to `3ec7e12`, which adds three `--no-ff` merges:
- `integrate/w19fix` at `67e6de0`: the W1.9 statement fixes (1) to (3) under the relayed decision in `report/decisions/2026-12-13-peter-review.md`. Fixes (1) and (2) are `claude/w19-g5o-unlock` `09c8ab8` (G5o ownership and PI-O1 unlock). Fix (3) is `codex/w19-binding` `37696a4` (G2, G8 and G9 binding).
- `codex/sym-c` at `c191bae`: Package C by `codex-p-verify-work`, covering symbolic G3s, G3f, G4 and G6a. It adds 11 books in `acl2/model/sym-c/` and the `PackageC` namespace in `Privacy.lean`.
- `codex/sym-a` at `18f6b23`: Package A by `codex-helper-1`, covering G5o and G7. It adds 25 books in `acl2/model/sym-a/`, including the run-sensitive L1 store (`ga-store`, `ga-step` and `ga-exec`), and extends `G5.lean`.

The only conflict was in `REUSE.md`, where both packages had added an entry. Both entries were kept. `gemini-helper` reviewed each piece independently through Agent Relay, Claude rechecked each one in a clean clone, and every finding was fixed and rechecked. The same tree was certified first on the trial branch `integrate/sym-ac`, with the same result.

- **ACL2.** All generated artifacts were deleted first.
  - 553 of 553 books, exit 0, no certificate missing.
  - 122 s wall with `cert.pl -j 16`. The slowest book took 28.92 s (`acl2/impl/refine/l1ext/tests`), and none went over 60 s.
  - No `skip-proofs`, `defaxiom` or `defttag`.
  - `acl2/MANIFEST.sha256` has 1,114 lines. Compared with entry 5.6, it adds 72 digests for the 36 new books. No earlier source or certificate digest changed. The committed `.cert.out` logs differ only in timings.
  - No committed certificate contains a worktree path.
- **Trace export.** A fresh `model/ec/export.sh` run produced 103 traces. They are byte-identical to `report/event-coverage/traces` and `lean/statements/replay11/data/traces`.
- **Lean.** All projects use only subsets of `propext`, `Classical.choice` and `Quot.sound`, with no `sorry`.
  - `lean/computational`: 37 theorems audited, and `audit.py` passed.
  - `lean/spike-dylean`: 98 declarations audited.
  - `lean/statements`: 224 declarations audited, 165 theorems and 59 definitions.
  - `check_w19.py` passed against GOALS blob `f4ac9c2`. The index (`0b535fa9…67429`), the listing (`1ccec355…6d108`) and the 178 case keys are unchanged, and the audit digest is `10abc5ee…ffb1`.
  - The replay outputs and audit logs are byte-identical to the certification files: v1.1 103/0/0 (branch checks 7/84/12) and v1 62/40/1.
  - `lean/games`: `lake build` succeeded and `audit.py` passed over 30 theorems.
- **Receipts.** In `report/certification/receipts-2026-12-13-sym-ac/`. Host logs are under `/home/peter/receipts/symac-canonical-2026-12-13/`.
- **Scope.** This entry certifies symbolic results only. The open obligations recorded in the package reports remain open:
  - Package A: the cross-language adapter, provider binding, the stateless variant, and arbitrary handler histories.
  - Package C: the projection and deduction correspondence, the PI-8 producers, and joint reachability.
  - Concurrency beyond 30A.
  
  G3p, G5p, quantitative G5f and G6b stay deferred as computational extensions. Package B (G1, G2, G8 and G9) is not included. The W2.6 protocol freeze is not settled, and decisions 18, 22 and 23 remain pending with Stefan. Nothing was pushed.
