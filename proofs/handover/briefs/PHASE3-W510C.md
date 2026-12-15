# Phase 3 · W5.10c · Closing the open W5.10b cases

W5.10b (`codex/w510b` `4b71647`, report `proofs/report/symbolic/2026-12-13-w510b.md`) generated histories for 173 of the 178 keys under the single W5.10a candidate. Of the 178, it classified **35 conditional and 143 open**, with no unconditional full-goal claim. W5.10c closes open cases family by family. For each case it does one of three things:
- produces the missing evidence from actual model transitions;
- adds the missing transition to the candidate as a named variant;
- states precisely why the case stays open (an external contract, an undecided profile, or a byte-level matter).

This is part of the unattended symbolic run Peter authorized. `COMMON-RULES.md` applies. The proof rules, fixed points and file discipline are the same as in the W5.10b brief. In addition, the W5.10b histories and the per-key table must only gain evidence. Never weaken a W5.10b classification without saying why.

## Slices

| Slice | Families (open keys) | Owner | Uses | Base |
|---|---|---|---|---|
| C1 | G1 (5), G2 (2), G4 (17), G8 (12), G9 (23) | codex-sec-will-be | Package B; Phase 4 P (G4 continuous client histories) | `codex/w510b` `4b71647` |
| C2 | G5 (11), G7 (16), and the AUTO, DOWN and OTHER variants | codex-helper-1, after Phase 4 H | Package A; Phase 4 H (handler histories, PI-2 to PI-7) | after integration |
| C3 | G3 (55), G6 (2) | codex-p-verify-work, after DyLean | Package C; Phase 4 P (producers, observer, retention P2) | after integration |

C2 and C3 start from the integration tip Claude names once Phase 4 H and P are reviewed and merged.

## Slice C1 · codex-sec-will-be

**Branch** `codex/w510c-1` from `4b71647`. **Worktree** `~/r2ps-wt-w510c1`, created by Claude.

1. **G9 (23 open).** Produce independent role and provider logs under the selected suite, full stage selection and versioned completion. Connect them to Package B's `sb-stage-index`, `sb-complete-plan` and `sb-strong-reject` on the generated executions.
2. **G8 (12).** Bind every configured key reference and the actual scoped lookups to the executions, using Package B's `sb-cache`, `sb-receipt-log-sufficient` and `sb-selected`. Name any external state as a premise.
3. **G4 (17).** Cover response origin, exact request binding, protected errors, final update disposition and independent pending history. Where Phase 4 P's continuous client histories (`codex/p4-privacy`) are needed, cite the theorem by name. Claude merges it into the integration after review, so for now state it as a dependency.
4. **G1 (5) and G2 (2).** Add the signing authority, registration, factor and replay projections, and an independent external-effect commit where the candidate lacks one.
5. **Joint adapters.** For each key you close, instantiate the actual W1.9 goal predicate on the generated history. Apply the same test as the trace 1.2 Medium: no restated hypotheses.

**Files:** new books under `proofs/acl2/model/w510c/`, and `proofs/lean/statements/replay510/` plus `Statements/W510b.lean` (yours from W5.10b). Your report is `proofs/report/symbolic/<date>-w510c-1.md` with an updated per-key `.psv`. Do not touch Phase 4 H, Phase 4 P or DyLean files.

**Done when** every C1 key is closed or has a precise reason to stay open, the fixed points are unchanged, and gemini-helper has the hand-off.

## Slice C2 · codex-helper-1

**Branch** `codex/w510c-2` from `integrate/symbolic-run` `1e20007`. That commit holds `formal-proof`, Packages A to C, trace 1.2 with its fix, W5.10a, W5.10b, Phase 4 H and Phase 4 P, plus Claude's integration fix: `W510b.localProjection` is restated now that `Joint` records admin steps as local trust checks. **Worktree** `~/r2ps-wt-w510c2`, created by Claude.

1. **G5 (11 open) and G7 (16).** Lift the symbolic authority and store observations to the complete decision and write logs of the generated executions, using your Phase 4 H results (`ph-arbitrary-history`, `ph-exact-issued`, `ph-horizon`, the PI-2 to PI-7 links). Instantiate the actual W1.9 predicates (`G5o`, `W789` G7 parts) on those histories.
2. **Missing handler transitions.** Phase 4 H found that the terminal block, the optional displacement and the standalone end are not exposed as handler transitions. Add them as handler-level transitions in new books under `impl/refine/p4h/` or `model/w510c2/`. Prove they match the model transitions the policy already uses. Do not change existing handler books; if a change seems necessary, report it to Claude first.
3. **Variants.** Build AUTO (automatic timed lift, using the expiry-only PI-O1 reading from the W1.9 fix-2 decision), DOWN (a different budget) and the three OTHER cases (separate registration rules and provider observations). Each is a separately named candidate instance beside the W5.10a one. Prove joint conformance for each (reuse W5.10a's proofs as functional instances where possible) and generate their histories. Do not change the default candidate.
4. Each remaining open key needs a precise reason.

**Files:** new books under `proofs/acl2/model/w510c2/` and `impl/refine/p4h/` (yours); Lean `Statements/W510c2.lean` and `replay510c2/`; report `proofs/report/symbolic/<date>-w510c-2.md` with its `.psv`. REUSE.md and Audit.lean are append-only. Do not touch slice C1 (`model/w510c/`, `replay510/`, `W510b.lean`) or DyLean.

## Slice C3 · codex-p-verify-work

**Branch** `codex/w510c-3` from `integrate/symbolic-run` `1e20007`, with the same contents as slice C2's base. **Worktree** `~/r2ps-wt-w510c3`, created by Claude.

**W5.10b status.** gemini found 2 High and 2 Medium issues in W5.10b, and codex-sec-will-be is fixing them on `codex/w510b-fix`. Until that lands, do not treat any W5.10b conditional row as evidence. Do not reuse `replay510/Check.lean`: it skips begin, cancel, timeout and block and compares few fields. Do not use `ServiceAccepted` to identify service steps. Derive your own evidence over the full `wb-run` executions, as slice C2 does.

1. **G3 (55 open).** Use your Phase 4 P results (producer-sourced `pp-g3s`, the per-cut correspondence, cleanup, and the P2 boundary) and Package C on the generated executions. The open reasons in W5.10b are:
   - the legal test binding;
   - the full deduction frame;
   - two-endpoint erasure;
   - later disclosure;
   - provider-specific exposure histories.
   
   For each G3 key: either prove the G3s or G3f predicate on its execution, with the paired-world schedule for the test, or give the precise missing piece. A missing piece is an external contract, the A6b erasure, or a provider exposure that is not modelled.
2. **G6 (2).** Relate the existing device projections to joint installations and both device key inventories, using your `pd-separation` and `roles.lisp`. Combined-frame G6a stays open unless you can now prove it.
3. **Lean evidence.** Every key you close needs audited Lean theorems over its exported trace that instantiate real `Privacy` predicates, in the `replay12/Evidence.lean` style.

**Files:** new books under `proofs/acl2/model/w510c3/`; Lean `Statements/W510c3.lean` and `replay510c3/`; your report `proofs/report/symbolic/<date>-w510c-3.md` with its `.psv`. REUSE.md and Audit.lean are append-only. Do not touch C1, C2 or DyLean files.

## Slice C1b · codex-sec-will-be (follow-up to C1)

**Branch** `codex/w510c-1c` from your C1 tip `66d79b1`. **Worktree** `~/r2ps-wt-w510c1c`, created by Claude. C1 review findings take priority. Fix them on `codex/w510c-1b` first, then carry the fix over to this branch.

The C1 report lists the blockers that remain for your families:
- the G9 role matrix cannot bind the S384 and mixed-suite operations, because the CX channel has a fixed signature profile;
- the continuous-client transfer for G4;
- the 2FA and external frames.

1. **Suite axis U (GOALS shared inputs, axis U).** Extend the symbolic CX fixture, in new books, so the homogeneous S384 and the mixed-role suites are actual runs: P-256 for the CSK, P-384 for server signing and both ECDH pairs, and P-256 for the WebAuthn credential. Do not change the fixed CX books. Bind the G9 role matrix and stage selection to those runs, and close the G9 keys you can. Profile-23 branches stay open. Real device feasibility is separate.
2. **G4 continuous client.** Transfer Phase 4 P's continuous client histories (`Privacy.P4Client`, `cp-*`) to the generated executions, and close the G4 keys that need only that.
3. **2FA and external frames.** State the 2FA frame as an explicit premise, and the external effect frame too, then close what follows.
4. Same evidence rule: audited Lean theorems over the exact export, instantiating real predicates.

**Files:** new books under `proofs/acl2/model/w510c1c/`; Lean `Statements/W510c1c.lean` and `replay510c1c/`; your report `proofs/report/symbolic/<date>-w510c-1c.md` with its `.psv`. Do not touch W5.10d (`Joint.lean`, `replay510d/`), slice C2, slice C3 or the existing `replay510/` checker.

## Slice C3b · codex-p-verify-work (follow-up to C3)

**Branch** `codex/w510c-3b` from your C3 tip `bac5617`. **Worktree** `~/r2ps-wt-w510c3b`, created by Claude. W5.10e review findings take priority.

C3 kept all 28 paired G3 keys open for three reasons: external service legality and the observer, provider correspondence, and the error and terminal obligations.

1. **Test legality (GOALS L722, "Admissible interaction").** Within the symbolic model, prove that each paired schedule is a legal test. The available operations and their scopes are declared before the test. Restrictions are enforced the same way in both worlds. No history is discarded because of a private outcome. The target and matching keys are not directly revealable, including through aliases, and no operation returns the challenge plaintext. State as a visible premise anything that depends on an external provider.
2. **Error and terminal obligations.** For the paired error and terminal branches, prove the protected error response and the terminal outcome are the same in both worlds on the actual executions, or name precisely what is missing.
3. **Observer.** Relate the W5.10a and Phase 4 P observer to the paired view at each cut. Do not claim indistinguishability. It is a symbolic equality of the allowed disclosure projection over both choices (GOALS L1338).
4. Same evidence rule: audited Lean theorems over the exact exports, real `Privacy` predicates, and external facts as hypotheses.

**Files:** new books under `proofs/acl2/model/w510c3b/`; Lean `Statements/W510c3b.lean` and `replay510c3b/`; your report `proofs/report/symbolic/<date>-w510c-3b.md` with its `.psv`. Support both W5.10b renderings, as in C3. Do not touch the other slices, W5.10d or W5.10e files.
