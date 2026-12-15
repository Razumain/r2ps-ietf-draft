# R2PS symbolic proofs: work plan (draft, for Peter's approval)

13 December 2026. **Approved by Peter** ("Approve plan"). Peter then named **gemini-helper as the independent reviewer**, through Agent Relay. It reviews W1.9 fix (3) in phase 0 and every package in phase 2. That replaces the rotating cross-review, and Claude still reviews everything. The briefs are in `symbolic/`.

The baseline is the approved W1.9 (`f4ac9c2`) on `formal-proof`, together with the three W1.9 statement fixes once they are merged (phase 0). The quantitative claims G3p, G5p, quantitative G5f and G6b stay deferred, and G3f is not expanded. The approved text is not changed.

## Rules for every agent

- Work on the 9950, in your own worktree and branch from `formal-proof`. Local commits only: no push, no PR, no merge.
- Before proving anything, search for existing lemmas (VCVio, Kestrel, LeanDY, published models) and log the search in `REUSE.md`. Certified books, RFCs and NIST material are used as given.
- ACL2: no `skip-proofs`, `defaxiom` or trust tags, and each book certifies in 60 s or less. Lean: no `sorry`, and only `propext`, `Classical.choice` and `Quot.sound` as axioms.
- Run every job under `nice -n 19 ~/.local/bin/capped N`.
- Use subagents for independent subtasks inside your package, such as one goal branch, one lemma family or the reuse search. A subagent never touches another package's files.
- Report gaps or ambiguities in the approved text to Claude, with no workaround. A new protocol decision goes to Peter.
- Finish each package with a report under `proofs/report/symbolic/`, then a hand-off to its reviewer.

## Phase 0 · Close W1.9 fixes (Claude, codex-p-verify-work)

1. **codex-p-verify-work:** independent review of fix (3), `codex/w19-binding` `34e7e93`.
2. **Claude:** trial integration of fixes (1) to (3). Merge into `formal-proof` only with Peter's direct OK, then recertify at the canonical path.

## Phase 1 · Three parallel packages

| Package | Agent | Goals and work | Main files (exclusive) | Size |
|---|---|---|---|---|
| **A · OPAQUE accounting and credential change** | codex-helper-1 | **G5o:** ACL2 correspondence for the derived Lean intervals (`oa-g5o-at`, `reopen/counters`); J against the derived intervals on measured paths; split `:db-leak` into the option C disclosure classes; uncharged evaluation as its own cutoff; other active slots and resets under 30A. **G7:** whole-record preservation for pure unlock and displacement (review M5); deployed permanent-block and recovery semantics; per-run identifiers through the G7 path. | `acl2/model/opa-*`, `g7*`, `g7gen/`, `w17/`, `impl/refine/reopen/`, `impl/refine/lifecycle/`; Lean `G5.lean` | L |
| **B · Receipts, modes, roles and contexts** | codex-sec-will-be | **G2:** link every dispatch and acceptance to the correct trusted map version and one decode, in ACL2 and through L3 `route-*`. **G9:** coverage of the required roles and stage roles from the interpreted exchange. **G8:** full state isolation (G8b), with lookups bound to the namespace (G8a). **G1:** concurrent and repeated service cycles. Open items from fix (3): receipt decoding, the final-acceptance link, lookup, write and processing logs, and trusted role selection. | `acl2/model/g9-*`, `ctx-*`, `spike/`, `impl/refine/route*`, `impl/refine/context*`; Lean `Transport.lean`, `Change.lean` (G8 and G9), `Claims.lean` | L |
| **C · Confidentiality, responses and device** | codex-p-verify-work | **G3 (symbolic):** the full observer projection, endpoint-specific erasure branches for G3s and G3f, and the OPAQUE wrap tied to honest operations. **G4:** request identity across delayed and duplicated deliveries, and globally unambiguous pending entries. **G6a:** the generic role-separation contract theorem, with dedicated-key B as the reference instance and shared-CAK A with its extra obligations. | `acl2/model/compromise/`, `response/`, `mi-*`, `w46b/`; Lean `Privacy.lean` | L |

The ACL2 model is primary (decision A1). The Lean statements mirror each proved claim, and the correspondence is stated explicitly.

## Phase 2 · Cross-review and integration

| Reviewer | Reviews |
|---|---|
| codex-sec-will-be | Package A |
| codex-helper-1 | Package C |
| codex-p-verify-work | Package B |
| Claude | All three: proof rules, scope against the approved text, reruns of every check |

Claude then trial-integrates all three packages. Merges happen with Peter's direct OK, followed by recertification at the canonical path and a MANIFEST refresh.

## Phase 3 · Joint results (Claude, with one agent once free)

- **W5.10 joint conformance:** one reachable policy instance satisfying all twelve clauses, with the goal theorems composed over it.
- **DyLean cross-check** of the revised G1, G2 and G3s (`lean/spike-dylean`).
- **B3 trace v1.2:** the six missing events and the four race and expiry samples, to move witness cases from open toward reachable.

## Not in scope

- Computational extensions.
- Deployment profile selection: decisions 18b, 22 and 23 with Stefan. Preferred options are carried as parameters.
- The W2.6 protocol freeze, and any change to approved text.

## Status, 13 December 2026

| Item | Revision | Independent review (gemini-helper) | State |
|---|---|---|---|
| W1.9 fixes (1)–(3) | `integrate/w19fix` `67e6de0` | PASS | Merged into `formal-proof` (`3ec7e12`), certified in §5.7 (`f2285c5`) |
| Package C (G3s/G3f, G4, G6a) | `codex/sym-c` `c191bae` | PASS after follow-up (dedicated-key B now rests on disjoint inventories; G4 provenance negative control) | Merged into `formal-proof` (`3ec7e12`), certified in §5.7 |
| Package A (G5o, G7) | `codex/sym-a` `18f6b23` | PASS (run-sensitive L1 store at `32605a0`, lifecycle lift at `18f6b23`, zero findings) | Merged into `formal-proof` (`3ec7e12`), certified in §5.7 |
| Package B (G1, G2, G8, G9) | `codex/sym-b` `9ad2c7b` | PASS (1 Low: generated certificates committed from the worktree, regenerated at canonical certification) | Done; Claude clean check passed (9 books, slowest 10.9 s); in trial integration `8b5c279` |
| Trial integration | `integrate/symbolic-run` `fd5cf37` | gemini: no findings on the C3b recipe fix and W5.10f | Final certification by codex-helper-1: `0cce8b8` passed every step except C3b's recipe with the integrated base (recipe issue). Fixed in `d55ccb0`, plus W5.10f (G4transport conditional, table 13/165). Recertified at `a65eb998`: 696 books (slowest 32.4 s), four Lean projects, all replays pass. Integration fast-forwarded to `fd5cf37`. Basis for the two additions asked of codex-helper-1 |
| Phase 3 · W5.10b, the 178 histories | `codex/w510b-fix` `c86b511` (fix of `4b71647`) | FINDINGS on `4b71647` (2 High, 2 Medium, 1 Low), then PASS on `c86b511` with all five closed | Done: 10 conditional with kernel-checked Lean evidence on exact exports, 163 open, 5 variants; Claude check passed; merged into trial integration `074cc05` |
| Phase 3 · W5.10c slices | C1 fix `74da7cf`; C2 port `codex/w510c-2-port` `ff8b62f`; C3 `bac5617` | C1 fix: PASS (all five findings closed; Claude reproduction passes). C2: PASS; port review requested. C3: PASS | C1 22 conditional / 156 open; C2 18 / 26 of 44 (unchanged by the port); C3 10 / 47 of 57. C1 fix in trial integration; C2 port pending |
| Phase 3 · W5.10c slice C1b (suite axis U, G4 client transfer, 2FA and external frames) | `codex/w510c-1c` `420717f` | PASS, zero findings (G8a now reads actual CX lookup logs; S384 and mixed are real executions) | Done: 35 conditional, 143 open in the whole table; Claude reproduction queued |
| Phase 3 · W5.10e (projection with construction and last use before erasure, observation N3) | `codex/w510e` `76c6040` | PASS, zero findings (code review and local verification; 9950 rerun by gemini pending) | Done by codex-p-verify-work: the 15 terminal 2FA replies are proved in the common final-reply order through consumption (69 audited declarations); all 15 full goals stay open for A6b, later disclosure and other premises; Claude reproduction running |
| Phase 3 · W5.10d (Joint: begin, cancel, timeout, block; native event alignment) | `codex/w510d` `74f84db` | PASS, zero findings (code review and local checks; 9950 Lean rerun by gemini pending its network access) | Done by codex-helper-1: 62 Joint signatures unchanged, 0 native gaps, 87 steps in 33 keys recovered, 12 conditional and 166 open in the new table; Claude check passed |
| Phase 3 · DyLean cross-check | `codex/dylean-w19` `88b2271` | PASS, zero findings | Done; Claude build check passed (220 audited); merged into trial integration; differences recorded as observation N2 |
| Trial integration | `integrate/symbolic-run` `6c2d7d9` | n/a | `8b5c279` fully certified; trace fix `fc7f7bf` merged, replay12 and check_w19 pass |
| Phase 3 · trace format 1.2 (B3) | `codex/trace-v1.2` `fc7f7bf` | FINDINGS on `ae42e4c` (1 Medium: five conditional cases restated their hypotheses; 2 Low), then PASS on `fc7f7bf` with zero findings | Done; to be merged onto the trial integration |
| Phase 3 · W5.10a joint conformance | `codex/w510a` `51a25aa` | PASS (2 Low: admin steps recorded as receipts in Joint.lean, to align in Phase 4 P; Lean witnesses for the controls only) | Done; Claude clean check passed (13 books, slowest 5.2 s); in trial integration `8b5c279` |
| Phase 4 H · handler histories and accounting routing | `codex/p4-handlers` `5f0aa84` | PASS, zero findings | Done; Claude clean check passed (34 books, slowest 17.9 s); in trial integration |
| Phase 4 P · privacy producers and observer refinement | `codex/p4-privacy` `08e399f` | PASS, zero findings | Done; Claude clean check passed (29 books, slowest 20.2 s); in trial integration |

## Unattended run (Peter, directly in Claude's session, 13 December 2026)

Peter said: "just keep doing symbolic proof work until it is all done. I can review decisions later when I am back and see if we need to rerun anything. use the three codex agents you have plus the gemini one for review." Then: "run unattended for now."

How Claude runs it:

| Topic | Rule |
|---|---|
| Agents | codex-sec-will-be, codex-helper-1 and codex-p-verify-work do the proofs, each with subagents. gemini-helper reviews every piece independently, and Claude rechecks every piece in a clean clone. |
| Merges | `formal-proof` is not changed except for decision records. Each reviewed piece is trial-merged onto `integrate/symbolic-run` and fully recertified there. A fast-forward of `formal-proof` and recertification at the canonical path wait for Peter's direct OK. |
| Protocol questions | Claude records a provisional decision in this file, marked **provisional**, with the reason and the work that depends on it. Agents continue on it. Peter reviews these when he is back, and any affected work is rerun if he decides otherwise. |
| Scope | Symbolic proofs only. Computational extensions, deployment profile selection (18b, 22, 23), the W2.6 freeze and any change to approved text stay out. Undecided deployment profiles are carried as parameters, never picked. |
| Stefan | Nothing is sent outside. Gap-table changes are recorded as evidence only. |

Work queue, in order:

| Item | Owner | Depends on | State |
|---|---|---|---|
| Package B (G1, G2, G8, G9) | codex-sec-will-be | none | running on `codex/sym-b` |
| Trace format 1.2 (B3) | codex-helper-1 | none | assigned, `codex/trace-v1.2` |
| W5.10a joint conformance | codex-p-verify-work | none | assigned, `codex/w510a` |
| DyLean cross-check of G1, G2 and G3s | next free agent | Package B (G3s can start first) | queued |
| W5.10b generated histories, reachability and composed goal theorems for the 178 keys | next free agent | Package B, trace 1.2, W5.10a | queued |
| Open symbolic obligations from the package reports: provider binding, arbitrary handler histories, the stateless continuation variant as a parameter, projection and deduction correspondence, PI-8 producers, and Package B's open items | split across free agents | the item it extends | queued |

| Spec drafting for gaps 1–27 | `codex/spec-gap-fixes` `8a49537` from `fc13cd4` | Round 1: 4 High, 5 Medium, 1 Low, all fixed; round 2: all closed, no new findings | Done by codex-sec-will-be. All 27 gaps have proposed text; 11 decision notes cover 13 gaps (4–7, 11–13, 16, 18, 19, 23, 25, 26). Files in `spec-draft/final/` |
