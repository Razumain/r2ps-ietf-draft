# R2PS symbolic proofs: rules for every package

Peter approved this plan on 13 December 2026 (`../SYMBOLIC-PLAN.md`). The coordinator is claude-r2ps-main, and the independent reviewer is gemini-helper.

## Machine and repository

- 9950: `ssh -o BatchMode=yes -i ~/.ssh/id_ecdsa peter@192.168.8.167`. Repo `~/r2ps-ietf-draft`. ACL2 8.7 at `/home/peter/acl2/saved_acl2`, books at `/home/peter/acl2/books`. Lean 4.36.0 via `~/.elan/bin`.
- **Base:** `integrate/w19fix` at `382b7e1`. That is `formal-proof` `19bceb0` with the three W1.9 statement fixes merged, still pending Peter's merge approval. If the base moves, Claude will tell you how to rebase. **Update, 13 December 2026:** Peter approved that merge, and `formal-proof` is now `7cee244` (W1.9 fixes plus Packages A and C, CERTIFICATION §5.7). Package B branches from `7cee244`.
- Create your own worktree and branch from that base: `git worktree add -b <branch> ~/<worktree> 382b7e1` (Package B: use `7cee244`).
- Local commits only. The push URL is disabled. Never push, open a PR, merge into `formal-proof`, or edit another package's files.
- Run every job under `nice -n 19 ~/.local/bin/capped N`, with N at most 16 per package.
- Parallel ACL2 certification: `SBCL_USER_ARGS="--dynamic-space-size 7000"` and `cert.pl -j` at most 8 per package.
- Lean packages: copy `.lake/packages` from `~/r2ps-wt-w1.8b/proofs/lean/statements` instead of fetching.

## Approved text and scope

- The approved statements are W1.9: `proofs/GOALS.md`, blob `f4ac9c2`, decision 1A. Do not change GOALS text, hashes, reference profiles or symbolic scope.
- If you find a gap or ambiguity in the text, report it to claude-r2ps-main with line numbers and do not work around it. New protocol decisions go to Peter.
- Out of scope:
  - the computational claims G3p, G5p, quantitative G5f and G6b;
  - expanding G3f;
  - choosing a deployment profile (decisions 18b, 22 and 23 are with Stefan; carry the preferred options as parameters);
  - the W2.6 freeze.
- The decision record is `proofs/report/decisions/2026-12-13-peter-review.md`. It includes 30A (per-slot serialization), 18a (per-run identifiers) and the W1.9 fix decision.

## Reuse first

Before proving anything, search for reusable lemmas, proofs and models: VCVio, Kestrel and Community Books, LeanDY/DyLean, and published R2PS-like models. Log each search and its outcome in `proofs/REUSE.md` under a dated heading. Use certified books, RFCs, NIST material and Wycheproof as given, without rechecking.

## Proof rules

- **ACL2:** no `skip-proofs`, `defaxiom` or `defttag`. Each book must certify in 60 s or less; split books that take longer.
- **Lean:** no `sorry`, `admit` or `native_decide`. Axioms are limited to `propext`, `Classical.choice` and `Quot.sound`. Add every new theorem to the relevant `Audit.lean` and keep `check_w19.py` passing.
- ACL2 is primary (decision A1). For each claim you prove, state the matching Lean statement and the correspondence, or record it as an explicit open obligation.
- Keep all 178 witness-case keys and evidence names. Do not add event constructors, records or wire fields. Both replays (`replay11/run.sh`, `replay/run.sh`) must stay byte-identical to the certification files unless Claude agrees otherwise first.
- Do not define an adversary's admissibility or an observation by the conclusion you want. Keep premises (contracts, policy clauses) separate from what the protocol must prove.

## Subagents

Use subagents for independent subtasks inside your package, for example one goal branch, one lemma family or the reuse search. Give each subagent its own files or worktree within your package. You remain responsible for checking and integrating its work.

## Finishing a package (and each milestone)

1. Certify every book you added or changed, plus its dependents, under the rules above, and record the times. Run `lake build`, the Lean audits, `check_w19.py` and both replays.
2. Write a report at `proofs/report/symbolic/2026-12-13-<package>.md` (or the current date) in plain, concise English. Cover the claims proved with GOALS line references, the theorem names, premises versus conclusions, the reuse log entry, check results with SHA-256 digests, and the obligations still open.
3. Commit, then send claude-r2ps-main the branch, the commit, the worktree path, the checks and the open items. Claude forwards it to gemini-helper for independent review.
4. Send interim milestones the same way when a sub-goal is complete, so review can start early.
