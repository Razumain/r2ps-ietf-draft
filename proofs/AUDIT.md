# Machine audit of the proofs

This folder holds the R2PS proof sources and the certificates that the provers produced from them. The instructions below let anyone check the proofs by machine. Begin with the digest check. Then certify the books yourself from source.

## What is here

| Path | Contents |
|------|----------|
| `acl2/**/*.lisp` | ACL2 books: the theorems and their proofs |
| `acl2/**/cert.acl2` | The portcullis for each directory: the packages and books loaded before a book is certified |
| `acl2/**/*.cert` | The certificates ACL2 wrote when it certified each book |
| `acl2/**/*.port` | The portcullis commands that `cert.pl` recorded for each book |
| `acl2/receipts/` | The receipt of every certification run: commands, per-book times, resources |
| `report/CERTIFICATION.md` | The growing certification report: what is certified, with which evidence, batch by batch |
| `report/` | Every report: the certification report, workers' certification reports (archived unchanged, in `certification/`), review rounds (`reviews/`) and reuse reports (`reuse/`) |
| `acl2/MANIFEST.sha256` | A SHA-256 digest for every source and certificate, with the per-book certification time and the receipt name |
| `PLAN.md`, `WORKPLAN.md`, `GOALS.md`, `REUSE.md` | The proof plan, the work items and their status, the security goals and assumptions, and the record of what we reused |

## Pinned toolchain

- ACL2 and Community Books at commit `bc6f4f49e81a0711214a8d91f0d06e0e084d2204` (2026-03-23), from github.com/acl2/acl2.
- SBCL 2.6.0.
- The repository was certified at `/home/peter/r2ps-ietf-draft`, with `ACL2_SYSTEM_BOOKS=/home/peter/acl2/books`.

## 1. Check the digests

From the repository root:

```bash
sha256sum -c --quiet proofs/acl2/MANIFEST.sha256
```

A clean run prints nothing. The check confirms that the sources and certificates are the ones recorded at certification time.

## 2. Check for forbidden forms

Our books use no unproved assumptions. The search below must print nothing:

```bash
grep -rnE 'skip-proofs|defaxiom|defttag|set-ld-skip-proofsp|:skip-checks|trust-tag' proofs/acl2 --include='*.lisp' --include='*.acl2'
```

## 3. Certify from source

An ACL2 certificate records the absolute paths of the books it was built from. A certificate from this repository is therefore valid only at the path where it was certified. To check the proofs on your own machine, certify them yourself:

```bash
git clone https://github.com/acl2/acl2 && git -C acl2 checkout bc6f4f49e81a0711214a8d91f0d06e0e084d2204
make -C acl2 LISP=sbcl
export ACL2=$PWD/acl2/saved_acl2 ACL2_SYSTEM_BOOKS=$PWD/acl2/books
cd r2ps-ietf-draft
$ACL2_SYSTEM_BOOKS/build/cert.pl -j 8 $(git ls-files 'proofs/acl2/*.lisp')
```

`cert.pl` also certifies any Community Books dependency that is still uncertified, and that takes longest. Every R2PS book must certify in under 60 seconds; see the timings in the manifest. The source digests must match the manifest. Your certificate digests will differ, because certificates embed paths.

When certifying in parallel, bound each ACL2 process's heap. With an unbounded or very large `--dynamic-space-size`, parallel jobs can exhaust memory and fail at the end of `certify-book` even though every assertion passed. The 9950 runs use `export SBCL_USER_ARGS="--dynamic-space-size 7000"` with `cert.pl -j 16` under `~/.local/bin/capped`.

## What a certificate means

ACL2 writes a certificate only after every event in the book is admitted, with every proof checked. Including a certified book does not repeat those proofs. Test vectors (RFCs, NIST CAVP, Wycheproof) are checked inside the books with `assert-event`, which stops certification if a vector fails. A certified book therefore also confirms that its vectors pass.

The scope of each theorem is set out in `PLAN.md` and `WORKPLAN.md`. The trusted base is ACL2 itself, SBCL, and the Community Books we include, which we use as certified.
