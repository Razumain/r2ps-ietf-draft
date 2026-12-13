# G4 transport disposition · Certification

13 December 2026 · [G4 model and reproduction](2026-12-13-w510f.md)

**An explicit terminal failure closed the named entry immediately. With no delivery and no terminal indication, it remained eligible until the exclusive local deadline.** The same protected reply succeeded before expiry on the live path. It was rejected after either closure. Neither local outcome proves that the server processed the request.

| Item | Result |
|---|---|
| Certified source | `codex/g4-transport` at `a65eb998ad3b8d85cba21c1a60c55fb05bc97568` on `9e931a3cf5ffb7f3e0c1f1d50a2ed50e2f5a0560` |
| [GOALS](../../GOALS.md) | Unchanged blob `f4ac9c27448ca41dc1727dbd14f33269f5b6faef` |
| Clean ACL2 | 696 of 696 books in 153 s. Maximum 32.404 s. The [new book](../../acl2/model/w510f/transport.lisp) took 1.272 s. No missing certificates. |
| Four Lean projects | 697 audit entries. The original 375 statements audit entries are byte-identical. The [client extension](../../lean/statements/Statements/W510f.lean) adds 35 theorems. |
| W1.9 | 351 theorems, 59 definitions, 51 manifest rows and 178 distinct ordered keys. |
| Replay | 2,767 audit entries across 12 logs, including repeated dependencies and both C3b runs. All 48 output comparisons and 329 export hash checks matched. |
| [G4transport/one](2026-12-13-w510f.psv) | The W5.10d table gains one conditional client schedule. Its 625 server decisions stand. Totals are 13 conditional and 165 open. No other case changed status. |
| Historical traces | The frozen v1 trace still fails its required send reference. Versions 1.1 and 1.2 pass all 103 reference checks. The current three-row export matches v1.2 byte for byte. |
| Negative controls | Lean rejected a removed send and a changed terminal target. The classifier rejected an incomplete audit. |
| C3b | Current, historical and one-commit replays passed. The two sets of generated Lean modules matched and all 28 classifications stand. |

The W5.10f classification is scoped to the [exact exported witness](../../lean/statements/replay510/data/G4transport_one.jsonl). Silent loss is withholding delivery. Its timeout and delayed receipt are separate controls. The model assumes correct identification of terminal indications, a local entry for delivery, and the declared verification results. It makes no claim of peer origin or historical request identity across nonce reuse. See [the proof boundaries](2026-12-13-w510f.md).

## Independent review

Gemini reviewed the ten changed files against `9e931a3` and reported no findings. Its Mac review verified the audit inventory, server projection, response controls and typed export correspondence. It reproduced both classification hashes and confirmed rejection in nine negative classifier tests. The ACL2 and Lean executions were performed on 9950.

## Audit record

Each job ran on 9950-proof under tmux at nice 19 with a 16 GiB cap. The fresh clone at `~/r2ps-final-cert-a65eb998` started clean. We removed 1,686 generated products before rebuilding ACL2 with 16 jobs. Lean reused pinned package caches after manifest checks. ACL2 8.7 and SBCL 2.6.0 ran alongside Lean 4.36.0 and the pinned DyLean 4.37.0-rc1. No disallowed ACL2 forms or unaudited Lean declarations were found. The broad lexical scan flagged the same 50 DyLean policy uses of `admit` as before. The separate proof and axiom checks passed.

| Project | Audit entries | SHA-256 |
|---|---:|---|
| computational | 37 | `48a21241eecd07e84a92cba66b2432547cfbc57065c9860b64109187d4c3f2df` |
| spike-dylean | 220 | `de15a499b3dcf79e84dc0208053dee2d7802a0a15405f9c20ad8c005c3b6b1a2` |
| statements | 410 | `ac8a26c921139deb7be23b5962691ef67316866837f92c339c0049fc7e08976f` |
| games | 30 | `616bda3bf7af9a2f8fedf94984c75c59c793e14f3886c7c26c145d244840dd24` |

| Receipt | SHA-256 |
|---|---|
| `results/replay510f/cases.psv` | `55dabe960affeb2570d8dd2dd254cb52f7422c1adaa8f20f490a10c01c6dc47f` |
| `results/replay510f/transport.psv` | `3cc671f6f55bd4c2865ceb604c8687d4e4a383b20dfad7d8ec52531bcdc606fd` |
| `results/replay510f/axioms.log` | `fe60012784abb7cfbdf578c6b106d08dec16c557ec11fca8ff5fb96a4de62989` |
| `exports/traces/G4transport_one.jsonl` | `771b085c8745616c2dcbe16df3073acb959687b00f28cdb1b6298577eb13b1cd` |
| `acl2.tsv` | `b13f819b4ca1e8afd34d14fdafa93a3250f27c1a563c6ea82ba0bd5de871a45b` |
| `digests.tsv` | `836446bfe0e43a9b827368fff4609e390003513cacb51bad2ed1ec57b0f897b5` |
| `export-digests.tsv` | `a9edd8019cd05ebc2d64e7ea5a722c45c524598d9cf44ecc9081bca9ba449132` |
| `replay-audits.tsv` | `30efd090e3250292c2923c9a40272dd54f37fda7d80a00e6f48203b1fead55c0` |
| `status.tsv` | `3952da164846c461fafe54b7a1a13770a04227771d2e2a70177d381266c87d58` |

Detailed commands, exit codes, logs, individual book times and hashes, exports and comparisons accompany this report in `~/receipts/final-cert-a65eb998/` on 9950 and `~/Documents/r2ps-review/final-cert-g4/final-cert-a65eb998/` on the Mac. The report commit adds this file only. The transport code, tests and instructions are in its parent.
