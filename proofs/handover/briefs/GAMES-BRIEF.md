# Brief: Lean security games for the R2PS contracts (background, 9950)

**For a new Codex session. One task. Approved by Peter on 13 December 2026 (decision C2 follow-up).**

## Goal

Define, in Lean on top of VCVio, the three security games that R2PS currently assumes as contracts because VCVio lacks them. Work in order:

1. **AEAD with associated data**, used by the 2FA JWE (`dir` + A256GCM). Use a nonce-respecting definition with associated data. State confidentiality and ciphertext integrity separately (IND-CPA and INT-CTXT), or as one combined AE game with a proved split.
2. **Gap-CDH** over an abstract prime-order group, used by the 1FA JWE (ECDH-ES). The adversary gets a DDH oracle and must output g^ab.
3. **Ideal aPAKE**, used for OPAQUE. This is a stretch goal. Start only after 1 and 2 are checked, and report the formulation question before building much.

The contracts (C1–C6) stay in force until Peter accepts each game. This work adds games and does not change any R2PS statement.

## Where

- **Machine and repo:** the 9950, `ssh -i ~/.ssh/id_ecdsa peter@192.168.8.167`, repo `~/r2ps-ietf-draft`.
- **Branch:** new local branch `codex/games` from `formal-proof` at `1dd4ed9`, in worktree `~/r2ps-wt-games`.
- **New project:** `proofs/lean/games/`. Pin it exactly like `proofs/lean/computational`: Lean 4.36.0, VCVio `1527575`, Mathlib `fc4f59e`. Copy `.lake/packages` from `~/r2ps-ietf-draft/proofs/lean/computational/.lake/packages` rather than downloading again.
- **Prior audit:** `proofs/report/reuse/W8.1-vcvio-audit.md`. It lists what VCVio already has. 300 declarations were checked, and none was an AEAD-AD, Gap-CDH or aPAKE game.

## Rules

- **Reuse first.** Search VCVio, Mathlib, LeanDY, DyLean and published Lean, Coq/SSProve, EasyCrypt or CryptHOL formalizations of these games. Adopt their definitions where they fit. Log the search in a REUSE entry, citing sources. Do not re-check established definitions (RFC 5116, standard Gap-CDH and aPAKE literature); state which one you follow.
- **Proof rules.** No `sorry`. Axioms are limited to subsets of `propext`, `Classical.choice` and `Quot.sound`. Add `Audit.lean` with `#print axioms` for every theorem, as in `proofs/lean/computational`.
- **Sanity lemmas.** Each game gets lemmas that show it is not vacuous. Examples:
  - a correctness lemma for the honest scheme;
  - a trivial adversary has advantage 0, or the stated baseline;
  - a ciphertext copied from the challenge does not count as a forgery.
- **Scope.** Keep it minimal: only what R2PS needs. No general library work beyond these games.
- **Bridge (stretch).** Where it is short, prove that the PLAN §4.1 good-event predicate (NoAEADForgery for 1, the 1FA key-secrecy step for 2) fails with probability at most the game advantage. If it is not short, write the intended statement and stop.
- **Background priority.** Run everything under `nice -n 19 ~/.local/bin/capped 8` with at most 4 Lean threads, in detached tmux. Yield to any other proof run on the machine.
- **No exports.** No push, no PR, no merge into `formal-proof`. No benchmark material.

## Deliverables

- Commits on `codex/games`: the `proofs/lean/games/` project and its audit output.
- A report at `proofs/report/games/2026-12-13-games.md`. For each game it gives:
  - the definition followed and its source;
  - the theorems and their audit;
  - what is still a contract;
  - for aPAKE, the open formulation question.
- One Agent Relay message to `claude-r2ps-main` when 1 and 2 are done or blocked, then another at the end.
