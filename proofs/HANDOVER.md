# R2PS formal proofs · handover

15 December 2026 · branch `wip/symbolic-handover` · work in progress

This file is the entry point for anyone picking up the R2PS formal-proof work. It says what is proved and where it lives, how to reproduce it, what is decided or provisional, and what comes next. It covers the symbolic phase only. The computational phase has not started beyond game skeletons.

## 1 · What this work is

The work proves the security goals of [draft-santesson-r2ps](https://github.com/Razumain/r2ps-ietf-draft/blob/main/draft-santesson-r2ps.md) as of `main` at `fc13cd4`. OPAQUE, JWS, JWE, ECDSA, ECDH-ES, AES-GCM, HKDF and WebAuthn are assumed secure.

- **Goals G1–G9** and their assumptions are stated in [GOALS.md](GOALS.md). The approved W1.9 version has blob `f4ac9c27448ca41dc1727dbd14f33269f5b6faef`, unchanged since approval.
- **The symbolic phase** treats each primitive as an ideal black box. The attacker controls the network and may corrupt some parties. The question is whether any sequence of actions breaks a goal. ACL2 is the primary prover (decision A1). Lean mirrors each proved claim and checks the scenario evidence. A DyLean cross-check covers G1, G2 and G3s.
- **The computational goals** G3p, G5p, quantitative G5f and G6b are deferred. Game skeletons are in `lean/games/` and [report/games/](report/games/). The reductions and loss terms are not derived.
- **The plan and work breakdown** are in [PLAN.md](PLAN.md) and [WORKPLAN.md](WORKPLAN.md). Reuse of existing libraries is logged in [REUSE.md](REUSE.md).

## 2 · Branches

All branches are local to the proof machine (9950) in `~/r2ps-ietf-draft`. Nothing has been pushed. `origin` push is disabled on purpose.

| Branch | Commit | What it is | Status |
|---|---|---|---|
| `main` | `fc13cd4` | Upstream draft-04, the baseline for every line reference | Upstream |
| `formal-proof` | `5c5c8b3` | Canonical proof branch. Certified in §5.7 of [report/CERTIFICATION.md](report/CERTIFICATION.md) at `f2285c5`, plus decision records only | Behind the integration |
| `integrate/symbolic-run` | `fd5cf37` | Every reviewed symbolic package merged and fully recertified at `a65eb998` | Certified, **not yet merged** into `formal-proof` |
| `wip/symbolic-handover` | this branch | `fd5cf37`, plus the two decision-record commits from `formal-proof` (N1, N2), plus this handover | Work in progress |
| `codex/spec-gap-fixes` | `8a49537` | Proposed spec text for all 27 gaps, from `fc13cd4`: `draft-santesson-r2ps.md` and `spec-gap-fixes.md` (rationale and review record) | Proposal, not applied, not proved against |

Moving `formal-proof` to the certified state requires Peter's direct OK. After that: merge `integrate/symbolic-run` (or this branch), recertify at the canonical path `~/r2ps-ietf-draft`, refresh the MANIFEST and add a CERTIFICATION section. The two branches differ only by the two decision-record commits, so the merge is trivial.

The `codex/*`, `claude/*` and other `integrate/*` branches are the individual work packages. Each is already merged into `integrate/symbolic-run`. They are kept for provenance. The package-to-commit map is in [handover/records/SYMBOLIC-PLAN.md](handover/records/SYMBOLIC-PLAN.md).

## 3 · What is proved

Certified state: `integrate/symbolic-run` at `a65eb998`, report at `fd5cf37` ([report/symbolic/2026-12-13-g4-certification.md](report/symbolic/2026-12-13-g4-certification.md)).

| Check | Result |
|---|---|
| ACL2 | 696 of 696 books in 153 s on a clean clone. The slowest book takes 32.4 s; the limit is 60 s. No `skip-proofs`, `defaxiom` or trust tags. |
| Lean | Four projects (computational, spike-dylean, statements, games) with 697 audit entries. No `sorry`. Only `propext`, `Classical.choice` and `Quot.sound` as axioms. |
| W1.9 statements | 351 theorems, 59 definitions, 51 manifest rows and 178 distinct scenario keys. |
| Replays | 2,767 audit entries over 12 logs. All 48 output comparisons and 329 export hash checks match. |
| Scenario table | Of the 178 keys, **13 are conditional** (audited Lean evidence over the exact exported trace, plus a case-specific ACL2 theorem, with external facts as visible hypotheses) and **165 are open**, each with a stated reason. |

The 13-or-165 figure is the strict whole-scenario count. The packages prove much more at the level of individual goals and handlers. Read the package reports in [report/symbolic/](report/symbolic/):

- **Package A** (G5o accounting, G7 credential change), **Package B** (G1, G2, G8, G9), **Package C** (G3s and G3f symbolic, G4, G6a).
- **Phase 3:** trace format 1.2, W5.10a joint policy conformance, W5.10b histories for the 178 keys, W5.10c slices C1, C1b, C2, C3 and C3b, W5.10d lifecycle, W5.10e final-reply order, W5.10f G4 transport, and the DyLean cross-check.
- **Phase 4:** H (handler histories and accounting routing) and P (privacy producers and observer refinement).

Every package was reviewed independently (gemini-helper) and rechecked by Claude in a clean clone before integration. The review verdicts are listed in [handover/records/SYMBOLIC-PLAN.md](handover/records/SYMBOLIC-PLAN.md).

Certification receipts: [report/receipts/final-cert-a65eb998/](report/receipts/final-cert-a65eb998/) holds the per-book times and SHA-256 digests (`acl2.tsv`, `SHA256SUMS`), the Lean audit digests and the replay status. Per the trust rule, a book whose source and certificate digests match these receipts counts as certified without rerunning. The full receipt set, including logs, bundles and patches, is in `~/receipts/final-cert-a65eb998/` and `final-cert-a65eb998.tgz` on the 9950.

## 4 · Reproducing

Machine: 9950, Linux x86_64. ACL2 8.7 at `/home/peter/acl2` (`saved_acl2`, books in `books/`) on SBCL 2.6.0. Lean 4.36.0 through elan. DyLean pinned at `066c6f9` on Lean 4.37.0-rc1. Python 3.14.

Rules for every job:

- Run under `nice -n 19 ~/.local/bin/capped N`. `capped` is copied to [scripts/capped](scripts/capped). It puts the job in a memory-capped systemd scope.
- Use `SBCL_USER_ARGS="--dynamic-space-size 7000"` for ACL2.
- Delete generated ACL2 products (`*.cert`, `*.port`, `*.fasl` and so on) before certifying a fresh clone, because certificates record their canonical path.

Scripts are in [scripts/](scripts/). They hard-code `/home/peter` paths and write receipts to `~/receipts/`.

| Script | Use |
|---|---|
| `w19-integration.sh REPO RECEIPTS` | Full ACL2 certification of every book, plus the Lean builds and audits. Writes book times, SHA-256 digests and a forbidden-form scan. |
| `symrun-trial.sh` | Full trial of `integrate/symbolic-run`: the above, plus `check_w19`, every replay, every export with its comparison, and the games build. |
| `branch-check.sh REV BASE` | Clean-clone check of one package: certifies the books changed since BASE, then runs the Lean build, audit, `check_w19` and the base replays. |
| `trace12-check.sh`, `dylean-check.sh`, `repro*.sh` | Package-specific reproductions (trace 1.2, DyLean, slices C1, C1b, C2, C2 port, C3b and W5.10e). |

Package reports name their own replay commands. C3b has a default mode (current checkout) and a `--historical` mode against `f103843`. See [report/symbolic/2026-12-13-c3b-recertification.md](report/symbolic/2026-12-13-c3b-recertification.md).

## 5 · Gaps in the draft

[handover/GAPS-2026-12-15.md](handover/GAPS-2026-12-15.md) is an export of the gaps table at revision 54. The live table is a private Claude Doc kept by Peter. It lists 28 items:

- **Gaps 1–27** are places where the draft text is missing, ambiguous or allows an attack in the model. Gap 2 is settled as WSCA policy. The rest are open.
- **Gap 28** is a design question raised at IETF 127 saag: ECDH-ES or HPKE base mode for 1FA.
- **Author decisions** are needed on 13 gaps, as 11 choices (4–7, 11–13, 16, 18, 19, 23, 25, 26), plus gap 28. Each row lists Option A (the text drafted on `codex/spec-gap-fixes`) and the alternative.

The proposed spec text is on `codex/spec-gap-fixes` at `8a49537`. It went through two independent review rounds: the first found 4 High, 5 Medium and 1 Low, all fixed; the second confirmed all closed, with nothing new. It has not been proved against. Wire changes in it (FIDO2 key-derivation framing, `user_handle`, `evaluate_nonce`) need versioning and new test vectors.

## 6 · Decisions

| Kind | Where | Notes |
|---|---|---|
| Peter's decisions | [report/decisions/2026-12-13-peter-review.md](report/decisions/2026-12-13-peter-review.md), and the full record in [handover/records/DECISIONS-2026-12-13.md](handover/records/DECISIONS-2026-12-13.md) | Includes 30A (per-slot serialization), 18a (per-run OPRF identifiers), G5p rule A, W1.9 approval (1A). |
| Provisional P1 | DECISIONS, "Provisional P1" | G5finish: a losing local administrator unlock is proved to leave state and ledger unchanged. No refusal event is invented. Peter to accept, or ask for a local refusal event. Maps to gap 25. |
| Provisional P2 | DECISIONS, "Provisional P2" | The application copy in the handler's `:dispatch` is treated as the deliberate handoff, outside protocol retention. Peter to accept, or ask the handler to clear it. Maps to gap 26. |
| Observations N1–N3 | DECISIONS | N1: the handler needs both 18b continuation forms, and the chosen profile needs its own handler path and a Phase 4 H rerun. N2: differences between the DyLean and ACL2 settings. N3: the final-reply order on 15 rows, addressed by W5.10e. |
| Unverified | DECISIONS, "Final certification and two follow-ups" | codex-helper-1 reported that Peter directed C3b option B (`d55ccb0`) and W5.10f (`a65eb998`) in its own session. Not yet confirmed by Peter. Both were independently reviewed and certified. |

## 7 · Next steps

1. **Peter:** confirm the C3b and W5.10f follow-ups, and give the OK to move `formal-proof` to the certified state. Then recertify canonically.
2. **Peter and Stefan:** decide the 11 gap choices and gap 28. Accept or revise P1 and P2.
3. **Apply** the agreed text from `codex/spec-gap-fixes` to the draft. Restate the affected GOALS rows. Rerun the affected proofs:
   - the chosen 18b profile needs its own handler path and a Phase 4 H rerun;
   - an Option B on gaps 25 or 26 needs a Phase 4 rerun;
   - an HPKE choice changes the 1FA header, KDF, codec and vector books.
4. **Open scenarios:** work down the 165 open keys. Each `.psv` table in `report/symbolic/` gives the reason per key. Many depend on step 2.
5. **Computational phase:** derive the game reductions in `lean/games/` (VCVio). Reuse published analyses as given (OPAQUE, HPKE if chosen, ECDSA, AES-GCM). The open 1FA step is the Concat KDF extraction, which an HPKE choice would replace with the published HPKE analysis.
6. **Before any publication:** see section 9.

## 8 · How the work was run

Codex agents on Agent Relay did the proofs, each in its own worktree and branch on the 9950: codex-helper-1, codex-sec-will-be and codex-p-verify-work. gemini-helper reviewed every package independently. Claude (`claude-r2ps-main`) planned, wrote the briefs, rechecked every package in a clean clone, trial-merged and recorded decisions. From 13 December the run was unattended by Peter's instruction, with provisional decisions recorded for his review.

The agent briefs are in [handover/briefs/](handover/briefs/), and the common rules are in `COMMON-RULES.md`. Records of earlier runs are in [handover/records/](handover/records/), including the overnight report of 13 December, the W1.9 packet and the C6 premise checks.

Rules that held throughout:

- Local commits only: no push, no PR. Merges into `formal-proof` only with Peter's direct OK.
- Search for reusable lemmas before proving anything, and log the search in REUSE.md.
- Use certified books, RFCs, NIST material and Wycheproof as given, without rechecking.
- ACL2 and Lean proof rules as in section 3.

## 9 · Before publishing this branch

This branch was written for the local team. Before it goes to a public repository, check:

- **Records** name internal agents and contain unreviewed provisional choices and Peter's working notes: `handover/records/`, `handover/briefs/`, `report/decisions/`.
- **Paths** to `/home/peter` and machine details appear in scripts and receipts.
- **Author emails** in the commit history are agent placeholders (for example `codex@openai.com`).
- **Consent:** the upstream repository is Stefan's. Agree with him what goes there, and whether as a branch or a separate repository.
- **Size:** the branch tracks 562 ACL2 certificates. The repository `.git` is about 61 MB.
