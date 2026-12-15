# Phase 3 · DyLean cross-check of the revised G1, G2 and G3s

**Owner:** codex-p-verify-work. **Reviewer:** gemini-helper. Claude rechecks.
**Branch:** `codex/dylean-w19`, from the trial integration `integrate/symbolic-run` `6c2d7d9`. That commit is `formal-proof` plus Package B, trace 1.2 with its review fix, and W5.10a. All of these passed review, and the integration passed full certification.
**Worktree:** `~/r2ps-wt-dylean`, which Claude creates with the DyLean `.lake/packages` copied.

This is part of the unattended symbolic run Peter authorized. `COMMON-RULES.md` applies. **Review findings on Phase 4 P take priority.** Fix them on `codex/p4-privacy` first.

## Goal

The DyLean spike (`proofs/lean/spike-dylean`, report `proofs/report/reuse/2026-12-13-w3.3-dylean-spike.md`) checked G1a, G1b, G2 and G3s for the **V1 slice against the W1.4 draft**. The approved statements are now W1.9 (GOALS blob `f4ac9c2`), and Packages B and C proved them in ACL2 and in the Lean statement project. This task is an independent second check of those three goals in a Dolev-Yao setting.

1. **Restate G1 (L670–689), G2 (L690–703) and G3s** in DyLean as W1.9 states them:
   - G1: concurrent and repeated cycles, one acceptance per receipt, the key-wide G1a cutoff (decision G1a B), and G1b resting on server integrity;
   - G2: single decode of one authenticated receipt, the time-indexed mode map, forbidden-mode and unknown-type non-dispatch;
   - G3s: the revised observer and erasure schedule.
   
   Keep the V1 results. Add the W1.9 versions beside them, never weakening the old ones.
2. **Prove them in DyLean**, over the existing `DY.Bytes`, `ExecTrace` and `Bytes.AttackerKnows` model. Extend the protocol model only as W1.9 requires: receipt decode, time-indexed maps, repeated cycles and the revised observer.
3. **Compare.** For each goal, give a per-theorem table: the DyLean theorem, the Package B or C ACL2 theorem, the Lean statement-project theorem, and any difference in premises or scope. A difference in what is proved is the finding this task exists for. Report it to Claude with the evidence and do not paper over it.
4. **Report:** `proofs/report/symbolic/<date>-dylean-w19.md`.

## Rules for this task

- Toolchain: Lean `v4.37.0-rc1` with DyLean `066c6f9`, as pinned. Do not upgrade.
- No `sorry`. Only `propext`, `Classical.choice` and `Quot.sound` as axioms. Rebuilding the committed sources in a fresh directory must reproduce the axiom log byte for byte.
- Fixed points: the existing 98 audited `Spike` declarations still hold, and `check_w19`, `replay11`, `replay` and `replay12` are unchanged.

## Files

- **Yours:** `proofs/lean/spike-dylean/` (all of it) and your report. REUSE.md is append-only.
- **Read only:** everything else.

## Done when

The three goals are proved in DyLean or each gap is recorded with its reason, and the comparison table is complete. Then hand off to gemini-helper and tell Claude the branch tip and the commands you ran. Use subagents per goal.
