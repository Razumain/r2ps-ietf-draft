# Symbolic certification after the C3b replay change

13 December 2026 · 9950-proof

**The current C3b replay passed in a one-commit clone. The historical regression reproduced the original ledger byte for byte.** Both modes checked the same 14 Lean inputs and 70 declarations. All 28 classifications stand, with 12 conditional symbolic witnesses and 16 open. The computational G3p bound remains deferred.

| Scope | Value |
|---|---|
| Integration base | `0cce8b8db33f4e5c4af094ba917af33425949fdf` |
| Certified source | `codex/c3b-current` at `d55ccb0d44228988826b6a4294e6c3307bd3bb4b` |
| [GOALS](../../GOALS.md) | `f4ac9c27448ca41dc1727dbd14f33269f5b6faef` |
| Isolated full clone | `~/r2ps-final-cert-d55ccb0` on 9950 |
| Receipts | `~/receipts/final-cert-d55ccb0/` on 9950 |
| Review copy | `~/Documents/r2ps-review/final-cert-current/final-cert-d55ccb0/` on the Mac |
| Environment | Linux x86-64, ACL2 8.7, SBCL 2.6.0, Git 2.53.0, Python 3.14.4 |
| Lean | 4.36.0, Lake 5.0.0-src+611c117. DyLean uses its pinned 4.37.0-rc1, Lake 5.0.0-src+0b77e12. |

Only the C3b comparator, runner, regression tests and [instructions](2026-12-13-w510c-3b.md) changed from the integration base. The report is a separate commit. The ACL2 and Lean sources, generators, model, reference data and goal statements are unchanged.

## Why the old instructions failed

The integrated checkout already contains the corrected W5.10b renderer from `074cc05`. The previous instructions supplied that renderer for both versions. The checker expected historical bytes in the first position and correctly rejected `G3p/opq/request/left`. The prior report and logs for `0cce8b8` remain in their original receipts.

The [comparator](../../lean/statements/replay510c3b/compare.py) now checks the corrected raw exports and WB traces in the [C3 manifest](2026-12-13-w510c-3.psv) by default. It checks the full [C3b reference](2026-12-13-w510c-3b.psv) hash, then compares results to its 18 current columns. Only the three historical digest columns are omitted. The [runner](../../lean/statements/replay510c3b/run.sh) also verifies the exact audit hash.

The separate `--historical` invocation adds `f103843f6708a5f0216d431a176d50636f3be07b`, checks each rendering against its own hashes, and requires identical Lean inputs. Both sets of generated modules matched byte for byte. The [controls](../../lean/statements/replay510c3b/test.sh) checked both positive outputs and rejected all ten invalid inputs. Two further checks changed the C3 and C3b reference files separately in an isolated copy. Each change stopped the current comparator before it emitted a result.

## Reproduction checks

A depth-one clone contained only the certified commit. Both renderer ancestors were absent. We ran the current-checkout Bash block from the instructions verbatim. Its ledger and audit matched the full run. A separate clone with history ran both documented blocks together and reproduced both ledgers and audits, including W1.9.

The first shallow-clone trial at `6b70ad6` caught another dependency. The W1.9 checker reads the witness index at `cb4da0f`. Commit `d55ccb0` moved this command to the section requiring history. W1.9 remains part of the full certification.

| Output | SHA-256 |
|---|---|
| Current ledger | `edd9855e1338b76325946fd9571543ec09b3ab17a8529bd2717128fbf648ec93` |
| Historical ledger | `16a568ec22c8d68dc0ef71bc211956b88ef5708762ab20c2d0b75b638f6b4109` |
| Either 70-declaration audit | `7c26f35915b1f0f4b09779cc4aa5083c9666a981d98d50b3e8deac57550edc73` |

Gemini independently reviewed the four changed files and the documentation follow-up on the Mac. It reproduced both ledger hashes, exercised the controls, tested altered inputs and malformed command lines, and reported no findings. The ACL2 and Lean reruns were performed separately on 9950.

## Results

| Step | Result | Observation |
|---|---|---|
| Clean start | Pass | Fresh non-hardlinked clone. Removed 1,686 generated files and verified zero remaining before certification. |
| ACL2 scan | Pass | No skip-proofs, defaxiom or defttag in 695 tracked Lisp books. The no-match grep exit was 1. |
| ACL2 certification | Pass | Exit 0 in 200 s with 16 jobs and 7,000 MB heap. All 695 certified. Zero missing or over 60 s. No isolated rerun required. The C2 v-other book took 1.362 s. |
| Four Lean projects | Pass | All builds and audits exited 0. 662 reports use only the permitted axioms. Zero sorry, sorryAx or native_decide. |
| W1.9 | Pass | 316 theorems, 59 definitions, 10 records, 62 payloads, 51 manifest rows and 178 distinct ordered keys. |
| ec and ec12 | Pass | 103 files each, byte-identical to both report stores and replay inputs. Trace 1.2 validation covered 1,613 events and 165 non-null wire fields. |
| W5.10b and C2 exports | Pass | 173 joint traces, 44 C2 decision logs and five variants matched their committed files. |
| C1c exports | Pass | 22 histories and four scope files matched byte for byte. |
| W5.10e exports | Pass | 15 trace and use-file pairs matched committed hashes and an independent fresh export. |
| C3 and C3b exports | Pass | Both versions checked against the committed digests. 57 C3 raw histories and five projections per version. 14 C3b pair files in each of two formats per version. |
| Legacy replay | Pass | Exit 0. All 103 projection checks reproduced. The baseline still contains 62 unconditional and 40 conditional reference passes plus one failure, G4transport/one, missing ClientSend. |
| Trace 1.1 | Pass | Exit 0. 103 reference passes. Branch checks include 7 unconditional, 84 conditional and 12 incomplete. |
| Trace 1.2 | Pass | Exit 0. 103 reference passes. Branch checks include 9 unconditional, 89 conditional and 5 incomplete. |
| W5.10b | Pass | Exit 0. 22 audited declarations. The fixed comparison and ledger matched. |
| C1 | Pass | Exit 0. Negative controls and 50 declarations checked. |
| W5.10d | Pass | Exit 0. 24 declarations and 178 keys. 12 conditional, 166 open. The 15 original final-reply order questions remain visible in this table. |
| W5.10e | Pass | Exit 0. 69 declarations. The revised order holds through consumption for all 15 executions. All 15 full goals stay open. |
| C2 | Pass | Exit 0. 40 declarations, 176 decisions and 2,252 events. 18 conditional and 26 open in scope. |
| C3 | Pass | Exit 0. 57 cases, 177 steps, 1,581 observations and 10 conditional witnesses. |
| C1c | Pass | Exit 0. 24 negative controls and 82 audited declarations. |
| C3b current | Pass | Full clone and depth-one recipe agree. 18 columns and 70 audited declarations. |
| C3b historical | Pass | 21 columns, 70 audited declarations, identical Lean inputs. Both sets of 28 classifications match. |

## Audit details

The ten slowest ACL2 books follow. The receipt `acl2.tsv` contains every elapsed time, source hash and certificate hash. The archive `book-logs.tgz` contains all 695 individual certification logs.

| ACL2 book | Seconds |
|---|---:|
| `proofs/acl2/impl/refine/l1ext/tests.lisp` | 44.307 |
| `proofs/acl2/impl/refine/branches.lisp` | 38.376 |
| `proofs/acl2/impl/refine/safety-tests.lisp` | 32.139 |
| `proofs/acl2/model/p4p/client-errors.lisp` | 30.419 |
| `proofs/acl2/attachments/pkg4/ecdsa-tests/wycheproof-es512-134-165.lisp` | 29.655 |
| `proofs/acl2/attachments/pkg4/ecdsa-tests/wycheproof-es512-102-133.lisp` | 29.184 |
| `proofs/acl2/attachments/pkg4/ecdsa-tests/wycheproof-es512-070-101.lisp` | 28.826 |
| `proofs/acl2/model/p4p/client-disposition.lisp` | 28.280 |
| `proofs/acl2/attachments/pkg4/ecdsa-tests/wycheproof-es512-232-263.lisp` | 27.943 |
| `proofs/acl2/attachments/pkg4/ecdsa-tests/wycheproof-es512-264-295.lisp` | 27.491 |

Each axiom column counts declarations using that axiom. Columns can overlap. The audit logs also matched the committed expectations for computational, games and DyLean. The statements audit matched the W1.9 output. A broad lexical screen flagged 50 lines containing `admit` in the DyLean Policy and Protocol files. Review confirmed these are the Boolean policy field, function and references to them. The diagnostic flag in `status/lean-scan` records those matches. The focused scan and audit checks passed.

| Project | Reports | No axioms | propext | Classical.choice | Quot.sound |
|---|---:|---:|---:|---:|---:|
| computational | 37 | 0 | 37 | 37 | 37 |
| spike-dylean | 220 | 5 | 215 | 199 | 177 |
| statements | 375 | 39 | 336 | 58 | 121 |
| games | 30 | 3 | 27 | 12 | 20 |

The eleven replay logs contain 2,755 audit entries. Both C3b runs checked the same 70 declarations. Counting C3b once gives the original 2,685 entries across ten logs. These totals include shared dependencies. The receipts include `replay-audits.tsv` and 329 manifest checks across 323 distinct files in `export-digests.tsv`.

## SHA-256 comparisons

All four Lean project audit hashes matched the previous certification. For historical subsets, the check selected each commit's Audit.lean names in order from the new log and hashed the resulting lines. All 44 comparisons matched the referenced reports.

| Project audit | SHA-256 |
|---|---|
| computational | `48a21241eecd07e84a92cba66b2432547cfbc57065c9860b64109187d4c3f2df` |
| spike-dylean | `de15a499b3dcf79e84dc0208053dee2d7802a0a15405f9c20ad8c005c3b6b1a2` |
| statements | `fdec9134f2067e0844c27740e469f0fd94e0946e5730e29f9e7aad76155509b8` |
| games | `616bda3bf7af9a2f8fedf94984c75c59c793e14f3886c7c26c145d244840dd24` |

| Output | Reference report | Matching SHA-256 |
|---|---|---|
| replay results.psv | [trace-v1.2](2026-12-13-trace-v1.2.md) | `f10e17f7ffa8d297239044faa5404394bae81e05b8b614eb801e2d10cbcd43db` |
| replay axioms.log | [trace-v1.2](2026-12-13-trace-v1.2.md) | `8069a37a95baae59eb347604756dd8f1e65cac1844db5cd4b7fe42c7ffd3820d` |
| replay11 results.psv | [trace-v1.2](2026-12-13-trace-v1.2.md) | `63c6206aa349b6bbed725147baf99387c973deeeaa45a54adf27e06c994ddbbc` |
| replay11 axioms.log | [trace-v1.2](2026-12-13-trace-v1.2.md) | `440bac961df426ae1d535ec0988c7fef812adba2717ab31bfe05ce9905841037` |
| replay12 results.psv | [trace-v1.2](2026-12-13-trace-v1.2.md) | `7f605d878b18a3bf49ce21394a48f3351a036fe413be43cb553c60f7a7cd6e0f` |
| replay12 axioms.log | [trace-v1.2](2026-12-13-trace-v1.2.md) | `f9d37fdcf2fd4db04c93780baefd819e9878a49aa90841980c06b10a34d3673d` |
| replay510 comparison.psv | [w510b](2026-12-13-w510b.md) | `39bd0bb27e31c5c2ba769dfa61127e30e401097f89f7ba43a0a7a149d19e2127` |
| replay510 cases.psv | [w510b](2026-12-13-w510b.md) | `ec7e1c581f8af724511b9af1e0405aa71816a1e4a9c629ca1c2331fd0223ccbc` |
| replay510 axioms.log | [w510b](2026-12-13-w510b.md) | `41ad1153fb3a0e18a82d387c10d280f9f8b13fef3bf5ce2b1988fc78e23b6274` |
| c1 axioms.log | [w510c-1](2026-12-13-w510c-1.md) | `8f5b1d5131e0a83dd832c928a498918274829455fa926a12a6becef2a4528340` |
| c1 cases.psv | [w510c-1](2026-12-13-w510c-1.md) | `051f0a951420806a6107c37a5e4b4fc02136f6d604e4329003fa24dc4e25864f` |
| replay510d comparison.psv | [w510d](2026-12-13-w510d.md) | `355d2bc7dcf61284ddfe78de691a8d3c42deb27ee61dd3eb96c218e3eae91abc` |
| replay510d cases.psv | [w510d](2026-12-13-w510d.md) | `9df162472b65fff56397a5b2a090bef3bb8dde36b71f4b3614caa09447be8873` |
| replay510d axioms.log | [w510d](2026-12-13-w510d.md) | `e1f63e545d52f53bdf15df1d58a8fbdd6f0f5f689118b3343b1c73380f323a98` |
| replay510e cases.psv | [w510e](2026-12-13-w510e.md) | `c8fe9efe288b030e3617787e2939e9b1cd92739aff115d6c439645cf85c7dc8f` |
| replay510e axioms.log | [w510e](2026-12-13-w510e.md) | `448815629275406f3e1a79471d604ff284a01495a51f267cc39a3c85fce043d2` |
| replay510c2 axioms.log | [w510c-2](2026-12-13-w510c-2.md) | `5bf6fe8557578aec14c984fffe79c640c7a2095bb8513d11474ad51b93a985bd` |
| replay510c2 variants.psv | [w510c-2](2026-12-13-w510c-2.md) | `da48a316a65da19e5706fec2279787d04f6fa03b5e7db50753f350c4d5069202` |
| replay510c2 cases.psv | [w510c-2](2026-12-13-w510c-2.md) | `42ddc7f8b692c5b67536265cbed1c95b09fd8dc2891aaf1de0bb01a0878780d0` |
| c1c-replay axioms.log | [w510c-1c](2026-12-13-w510c-1c.md) | `177a709cf7558b16760ada9f8e1e6c13ffad2dc7d05d004bd53df64f5e5cdf4a` |
| c1c-replay cases.psv | [w510c-1c](2026-12-13-w510c-1c.md) | `7b000ab79112c40b0785158216211312b2cea0870bad7056b600c159520edefd` |
| c3b-current cases.psv | [w510c-3b](2026-12-13-w510c-3b.md) | `edd9855e1338b76325946fd9571543ec09b3ab17a8529bd2717128fbf648ec93` |
| c3b-current axioms.log | [w510c-3b](2026-12-13-w510c-3b.md) | `7c26f35915b1f0f4b09779cc4aa5083c9666a981d98d50b3e8deac57550edc73` |
| c3b-dual cases.psv | [w510c-3b](2026-12-13-w510c-3b.md) | `16a568ec22c8d68dc0ef71bc211956b88ef5708762ab20c2d0b75b638f6b4109` |
| c3b-dual axioms.log | [w510c-3b](2026-12-13-w510c-3b.md) | `7c26f35915b1f0f4b09779cc4aa5083c9666a981d98d50b3e8deac57550edc73` |
| C3 fixed ordinary.lsp | [w510c-3](2026-12-13-w510c-3.md) | `2edd0db18bab4fd23e43d01d86fb809b6d8d047e453f354a99d5d922d1f4c695` |
| C3 fixed pairs.lsp | [w510c-3](2026-12-13-w510c-3.md) | `8d27f842b804a1b1a8736060545bba4d5e5668f9cd8907dd146e4b8e983479b3` |
| C3 fixed device.lsp | [w510c-3](2026-12-13-w510c-3.md) | `279ee3bef963865493b8236b2a933de1e6e9c126965730e96dfc752d2345f68d` |
| C3 fixed inventories.lsp | [w510c-3](2026-12-13-w510c-3.md) | `9c50fbb7cf1977514dfb72fb6e73fa59a544069acdc53fdc4380847a104f419e` |
| C3 fixed later.lsp | [w510c-3](2026-12-13-w510c-3.md) | `1720851264c0866ff4976132112dcc33d4bb669fc52a17e130093724a922505b` |
| C3 base later.lsp | [w510c-3](2026-12-13-w510c-3.md) | `a141cf69fc89de0425d49b7179044183ef390adbf489aede6cbd8ebdb326f20e` |
| C3 ledger | [w510c-3](2026-12-13-w510c-3.md) | `8918fa16394ca783d77c9b3f31e2a2b68407eae074a37bcdf850d0857f4837cf` |
| W5.10d gap audit | [w510d](2026-12-13-w510d.md) | `c11eeae9986185cc01374eed81b93bfae5dd43ba4a02d269ee0dd3127ce7a1e4` |
| DyLean W1.9 | [dylean-w19](2026-12-13-dylean-w19.md) | `de15a499b3dcf79e84dc0208053dee2d7802a0a15405f9c20ad8c005c3b6b1a2` |
| W1.9 inventory | [trace-v1.2](2026-12-13-trace-v1.2.md) | `1ccec35532093672dd061fcf8a6eb266b8b70d61403ed91d757d74893666d108` |
| W1.9 index | [trace-v1.2](2026-12-13-trace-v1.2.md) | `0b535fa95fb8f232ca6a099f671713cfd8643bf8126e3256ac9ccbbc88f67429` |
| W1.9 subset 074cc05 (331) | [w510b](2026-12-13-w510b.md) | `00bcaebbc1f2183da12fbadb41a5ad1b90627dd8f4333dc63873f4a778635549` |
| W1.9 subset 74da7cf (350) | [w510c-1](2026-12-13-w510c-1.md) | `a084fcff597ac8c70b27173c53bc321aca5934bf16fb53c3eec5b774b508a022` |
| W1.9 subset 420717f (350) | [w510c-1c](2026-12-13-w510c-1c.md) | `a084fcff597ac8c70b27173c53bc321aca5934bf16fb53c3eec5b774b508a022` |
| W1.9 subset ff8b62f (345) | [w510c-2](2026-12-13-w510c-2.md) | `617f553d9feaedfd4c6bbf967316fe83a4b8ebb28cc2cbd647af781854cd75f4` |
| W1.9 subset bac5617 (345) | [w510c-3](2026-12-13-w510c-3.md) | `617f553d9feaedfd4c6bbf967316fe83a4b8ebb28cc2cbd647af781854cd75f4` |
| W1.9 subset f103843 (350) | [w510c-3b](2026-12-13-w510c-3b.md) | `6f4c7b7d851162f5c56bdc68bc1430512feadff8d37b8d2f5ba4513a06e04c5b` |
| W1.9 subset 74f84db (335) | [w510d](2026-12-13-w510d.md) | `60296b4ec03905bd04b195c90881b805386d715f161e4f8c78d17c8d75c004ee` |
| W1.9 subset 76c6040 (333) | [w510e](2026-12-13-w510e.md) | `4cfae1232484da10011e99127a5de0fbf9953b1444fd6aa3180dade895741dfe` |

## Reproduction on 9950

For C3b alone, follow the [standalone and historical instructions](2026-12-13-w510c-3b.md). For the full suite, run the commands below with an unused working directory. The receipt scripts record the parallel jobs, arguments and additional validation. Each job ran in tmux at nice 19 under a 16 GiB cap. This example runs sequentially. The Lean package cache was reused only after checking each pinned manifest. Local project builds started clean.

```bash
tmux new-session -s final-check 'nice -n 19 ~/.local/bin/capped 16 bash'
# Inside the new shell
set -euo pipefail
export PATH="$HOME/.elan/bin:$HOME/acl2/books/build:$PATH"
export ACL2="$HOME/acl2/saved_acl2" ACL2_SYSTEM_BOOKS="$HOME/acl2/books"
export SBCL_USER_ARGS="--dynamic-space-size 7000" LEAN_NUM_THREADS=4 LC_ALL=C
work=$(mktemp -d "$HOME/verify-symbolic-XXXXXXXX")
root="$work/clone"
out="$work/exports"
mkdir "$out"
git clone --no-hardlinks --no-checkout "$HOME/r2ps-c3b-current" "$root"
cd "$root"
git switch -c codex/final-cert-current d55ccb0d44228988826b6a4294e6c3307bd3bb4b
find proofs/acl2 -type f \( -name '*.cert' -o -name '*.cert.out' -o -name '*.port' \
  -o -name '*.fasl' -o -name '*.lx64fsl' -o -name '*.acl2x' \
  -o -name '*.cert.time' -o -name '*.out' \) -print -delete > "$work/removed"
rc=0
git grep -nEi 'skip-proofs|defaxiom|defttag' -- 'proofs/acl2/*.lisp' || rc=$?
test "$rc" = 1
git ls-files 'proofs/acl2/*.lisp' > "$work/books"
(
  cd proofs/acl2
  mapfile -t books < <(sed 's,^proofs/acl2/,,' "$work/books")
  cert.pl -j 16 "${books[@]}" 2>&1 | tee "$work/cert.log"
  for b in "${books[@]}"; do test -s "${b%.lisp}.cert"; done
)
for p in statements computational games spike-dylean; do
  (
    cd "proofs/lean/$p"
    cache="$HOME/r2ps-wt-symrun/proofs/lean/$p"
    cmp lake-manifest.json "$cache/lake-manifest.json"
    mkdir -p .lake
    cp -a --reflink=auto "$cache/.lake/packages" .lake/
    lean --version
    lake --version
    lake build
    lake env lean Audit.lean
    if test -f audit.py; then python3 audit.py; fi
    if test -f check_audit.py; then python3 check_audit.py; fi
    if test -f check_w19.py; then python3 check_w19.py; fi
  )
done
rc=0
git grep -nE '\b(sorry(Ax)?|native_decide)\b' -- 'proofs/lean/*.lean' || rc=$?
test "$rc" = 1
src="$root/proofs/lean/statements"
model=proofs/acl2/model
bash "$model/ec/export.sh" "$out/ec"
bash "$model/ec12/export-1.2.sh" "$out/ec12"
bash "$model/w510b/export.sh" "$out/traces"
bash "$model/w510c2/export.sh" "$out/c2"
bash "$model/w510c1c/export.sh" "$out/u"
bash "$model/w510c1c/scope.sh" "$out/lookups"
bash "$model/w510e/export.sh" "$out/final"
bash "$src/replay510c3/export.sh" "$out/c3-fixed"
bash "$src/replay510c3b/export.sh" "$out/fixed-b"
diff -qr "$out/ec" proofs/report/event-coverage/traces
diff -qr "$out/ec12" proofs/report/event-coverage-1.2/traces
diff -qr "$out/ec" "$src/replay11/data/traces"
diff -qr "$out/ec12" "$src/replay12/data/traces"
diff -qr "$out/traces" "$src/replay510/data"
diff -qr "$out/c2/data" "$src/replay510c2/data"
diff -qr "$out/c2/variants" "$src/replay510c2/variants"
diff -qr "$out/u" "$src/replay510c1c/data"
diff -qr "$out/lookups" "$src/replay510c1c/lookups"
(cd proofs && python3 acl2/model/ec12/validate.py)
python3 "$src/replay510c3/compare.py" "$out/c3-fixed" "$out/traces"
bash "$src/replay510c3/run.sh" "$root" "$out/c3-replay"
diff -qr --exclude=export.in --exclude=export.log "$out/c3-fixed" "$out/c3-replay/raw"
diff -qr "$out/c3-replay/traces" "$out/traces"
bash "$model/w510e/export.sh" "$out/final-repeat"
diff -qr "$out/final" "$out/final-repeat"
(
  cd "$src"
  bash replay/run.sh
  bash replay11/run.sh
  bash replay12/run.sh
  bash replay510/run.sh "$out/traces"
  bash replay510/c1.sh "$out/traces"
  bash replay510d/run.sh "$out/traces"
  bash replay510e/run.sh "$out/final"
  bash replay510c2/run.sh "$out/c2"
  bash replay510c1c/run.sh "$out"
  bash replay510c3b/run.sh "$out/fixed-b" "$out/traces"
)
# Historical checks only
mkdir "$work/base"
git archive f103843f6708a5f0216d431a176d50636f3be07b proofs/acl2 |
  tar --exclude='*.cert' --exclude='*.port' --exclude='*.cert.out' \
      --exclude='*.fasl' --exclude='*.lx64fsl' --exclude='*.acl2x' \
      --exclude='*.cert.time' --exclude='*.out' -xf - -C "$work/base"
(
  cd "$work/base"
  cert.pl -j 4 proofs/acl2/model/w510c3b/export.lisp
  bash proofs/acl2/model/w510b/export.sh "$out/base-wb"
  bash "$src/replay510c3/export.sh" "$out/c3-base"
  bash "$src/replay510c3b/export.sh" "$out/base-b"
)
python3 "$src/replay510c3/compare.py" "$out/c3-base" "$out/base-wb"
cd "$src"
inputs=("$out/base-b" "$out/base-wb" "$out/fixed-b" "$out/traces")
bash replay510c3b/run.sh --historical "${inputs[@]}"
bash replay510c3b/test.sh "${inputs[@]}"
cmp .lake/replay510c3b/axioms.log .lake/replay510c3b-history/axioms.log
```
