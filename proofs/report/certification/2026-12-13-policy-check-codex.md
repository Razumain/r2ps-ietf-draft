# R2PS policy interface · ACL2 check on 13 December 2026

## Findings

**Both books certified.** The recommended N/K policy satisfies the modelled accounting constraints for all positive N and K. The FIDO2 store enforces single use under both witness policies. No instance failure or contradictory requirement surfaced in this subset. This checks the accounting and challenge projections of W1.11. It leaves joint satisfiability of the full 12-clause contract open.

1. **PI-4 requires a check on reopening itself.** Suppose B(0) is 2 and B(1) is 1. After two charges, a reopening with no new charge would leave 2 charged against a limit of 1. Checking only new charges suffices for the prefix maximum but fails “throughout” in PI-4. The model requires a permitted reopening to cover the existing total at the new h. The recommended budget is nondecreasing, so this condition adds no restriction to that witness.
2. **Distinguish a reservation at K from a permanent block.** PLAN §7.4 says the credential is blocked at K. WSCA-POLICY steps 3–4 allow the last reservation to finish and apply the block on unsuccessful closure. We follow the detailed steps. At K, no more reservations or unlocks are allowed. A valid live KE3 can still succeed. Failure, cancellation or expiry then makes the block permanent for that generation. The original charge accounts for a failed KE3 once.
3. **Clarify when temporary unlock can cancel a pending run.** With serialized attempts and a lock applied only after unsuccessful closure, step 5 may have no live reservation to cancel. We treat reaching N below K as freezing new admissions. An authorized unlock of that freeze may cancel the current reservation, even while pending. A prior completion wins if it linearizes first. An unlock that wins first changes epoch and prevents old completion. An administrative action at K cannot create capacity. A deployment that waits for closure before unlocking has fewer traces.
4. **Define additional capacity as a budget increase.** Releasing the single-attempt concurrency slot on a failed run restores availability without adding budget. We do not count that as a reopening. Counting those closures as reopenings would change the interpretation of h and H. Every applied temporary unlock counts, even if automatic. The recommended witness admits only administrator unlocks.
5. **Scope of the checks.** The model assumes correct event classification, fresh identifiers, binding, validation, deadline ordering and linearizable state updates. It supplies neither a protocol implementation nor a probability estimate. It does not settle gaps 6, 12 or 13. PI-5 stability follows here from projecting onto a single generation and stopping on replacement. General credential management, sessions, revocation, disclosure, and other optional features remain outside this check.

Source text is read-only at `a1137cc5a1e62f0c2be47054e4f193cd790884a6` on `codex/w1.2`. See `proofs/GOALS.md` §Policy interface, PI-1 through PI-4, PI-6, PI-O1, PI-F1 and G5 scope, `proofs/PLAN.md` §7.4 and `proofs/WSCA-POLICY.md` §Attempt accounting steps 1–5. The proof branch starts at `bc958ad` on `formal-proof`.

## What ACL2 checked

### Package 9 · OPAQUE accounting

`proofs/acl2/policy/pkg9/opaque.lisp` defines a state with interval index, reopening count h, charge count c, unspent release credits and arbitrary policy data. The event alphabet distinguishes evaluation request, release, success, administrator and automatic reopenings, and installation. Installation ends the trace for this generation. Success denotes a valid authentication independently of session admission. Other events can change policy data without changing charges. The fixed transition supplies the accounting semantics. An encapsulate constrains the budget, admission predicate, policy update and auxiliary invariant.

- **PI-2, PI-3, PI-4 and PI-O1.** `po-accounting` and `po-step-ok` prove preservation for admitted and rejected events. A release must spend one available credit. A charge adds one. No other step lowers the charge count inside an interval. An admitted success advances the index once and zeroes h and c. Each applied reopening increments h and retains c. The generic abstraction counts fungible credits within an interval and discards residual credits at success. Binding a particular evaluation to its charge requires a reservation discipline, supplied here only for the witness.
- **G5.** `po-run` records the state just before each successful reset, then one final row at installation or input exhaustion. This includes the initial interval, a still-open interval, and an empty interval just after a success. `po-every-interval` proves that every row has c ≤ B(h) and c ≤ max over B(0) through B(h). `po-fixed-experiment` lifts this to the maximum through a prespecified H if every row has h ≤ H, or to B(H) when B is nondecreasing through H. The result is per interval. Any analysis over multiple intervals must account for each row and cut the trace at the intended experiment boundary.
- **N/K witness.** The admission code tests the two counters directly. `nk-preserves` maintains c ≤ short + N·h and short ≤ N. `nk-permits` discharges the charge, release and reopening conditions. `nk-every-interval` functionally instantiates `po-endpoints` to obtain c ≤ min(K, N·(h+1)) for every recorded interval. `nk-budget-nondecreasing` proves monotonicity. Positive parameters are supplied as (N . K), with nonpositive or malformed limits normalized to 1.
- **Operational checks.** `nk-charge-idempotent`, `nk-release-once`, `nk-close-once-no-refund`, `nk-last-can-finalize`, `nk-unlock`, `nk-stale-epoch-rejected` and `nk-permanent-block` cover individual transitions. Executable cases include N=1 with K=1 and K=2, duplicates, failed checks, an old-epoch completion, expiry, replacement and a subsequent unfinished interval.

The witness serializes runs. Each event supplies a kind, epoch, server run serial and check result. The latter abstracts signature, freshness, replay and operation-specific checks at commit time, including administrator authorization under A3. The serial strictly increases for new reservations. Epoch starts at zero on installation and increments on unlock, never on success. A pending phase distinguishes reserved and released runs. Cancellation before release also retains the charge, a conservative choice. Unspent credits alone do not authorize a release. Applicable registration evaluations are refused. Automatic expiry of a lock is represented in the generic projection only.

### Package 10 · FIDO2 challenges

`proofs/acl2/policy/pkg10/challenge.lisp` projects the store onto any identifier. A fresh identifier can become live only once. An issue or matched, verified acceptance may be filtered under PI-1. Bound assertion failure, cancellation and expiry act independently of this filter. A mismatched identifier has no effect. `pf-once` bounds acceptance pulses by one over any event list. `pf-after-terminal` ensures zero further acceptances from consumed, invalid, cancelled or expired states, including after another issue event. `pf-bound-failure-independent` enforces PI-F1 for authenticated, matched failures.

`pf-open-once` and `pf-sel-once` instantiate that result for an always-admit filter and one that refuses when the policy input is false. Both terminal-state theorems are also instantiated. The model retains terminal state indefinitely. It assumes fresh random challenge generation, correct matching, and an A5 expiry event ordered before every operation at or after the deadline. It does not establish entropy, clock correctness, challenge token protection or local authenticator retry behaviour.

### PI-6 · Atomicity

Each step reads current state and commits the decision with its effects. `pf-no-second-atomic-accept` rules out a second acceptance after the first. Without a common linearization point two workers could each read “live” and both emit acceptance before either writes “consumed”. Similarly two workers could both reserve the one remaining charge, or charge a retried reservation twice. The ACL2 results assume this serialization under A7a. They do not prove that a concurrent implementation supplies it.

## Certification evidence

The source commit is `5d63b93b946f19b8794d73925ae42dc5f6b4b803` on `codex/policy-check`, in `/home/peter/r2ps-wt-policy` on the 9950. ACL2 8.7 used `/home/peter/acl2/books` at `bc6f4f49e81a0711214a8d91f0d06e0e084d2204`. Both books are self-contained. No proof bypasses, new axioms or trust tags were used. Each fresh certification ran serially in detached tmux under `capped 8`, a 59-second timeout and `cert.pl -j 1`. Both ACL2 certification processes returned 43 as expected.

| Check | Book time | Process wall | Peak RSS (KiB) | Receipt under proofs/acl2/receipts and ~/receipts |
| --- | ---: | ---: | ---: | --- |
| pkg9 | 0.272 s | 0.30 s | 304,940 | 5d63b93-9950-policy-pkg9.log |
| pkg10 | 0.107 s | 0.14 s | 247,588 | 5d63b93-9950-policy-pkg10.log |
| Joint load | — | 0.03 s | 213,392 | 5d63b93-9950-policy-joint.log |

The joint ACL2 session loaded both certified books. Both source files matched the Git blobs and all four source and certificate SHA-256 checks passed. Certificates are provisional because they embed the worktree path. Recertify at the final path and refresh the certificate hashes at merge. The three shared files were left unchanged.

## Draft addition to proofs/report/CERTIFICATION.md

### Policy interface preview · 2026-12-13

Two self-contained ACL2 books certified on the 9950 from `5d63b93`. Package 9 proves generic OPAQUE interval accounting, the fixed-H corollary and the recommended N/K instance. Package 10 proves FIDO2 challenge single use and terminal rejection for arbitrary refusal filters and two witnesses. The longest book took 0.272 seconds. Both loaded together. These provisional results cover selected W1.11 obligations for W1.7, W1.8, W5.6 and W5.10. See `report/certification/2026-12-13-policy-check-codex.md` and `acl2/receipts/5d63b93-9950-policy-*.log`. Count these two books in the summary after final-path certification.

## Draft lines for proofs/acl2/MANIFEST.sha256

```text
# pkg9 source_commit=5d63b93b946f19b8794d73925ae42dc5f6b4b803 receipt=/home/peter/receipts/5d63b93-9950-policy-pkg9.log
# cert_pl_wall_s=0.272 process_wall_s=0.30 peak_rss_kib=304940 receipt=/home/peter/receipts/5d63b93-9950-policy-pkg9.log
0cd148adc59cc2217d43f350594ba31cf75863907102ff0138d4d0b557648e80  proofs/acl2/policy/pkg9/opaque.lisp
43e88344948235c0f1e55c9c55ff1e4fd6d815d2a330b2fbdf36ea239a7013ea  proofs/acl2/policy/pkg9/opaque.cert
# pkg10 source_commit=5d63b93b946f19b8794d73925ae42dc5f6b4b803 receipt=/home/peter/receipts/5d63b93-9950-policy-pkg10.log
# cert_pl_wall_s=0.107 process_wall_s=0.14 peak_rss_kib=247588 receipt=/home/peter/receipts/5d63b93-9950-policy-pkg10.log
133998d83325e34240986b1b8bb22f875c94f50a7ea29e4c4fae5567da870525  proofs/acl2/policy/pkg10/challenge.lisp
acdbef26478d70ad11eef97ad7eca2db5757574bd4e0771b2f98500a9c564558  proofs/acl2/policy/pkg10/challenge.cert
```

## Draft addition to proofs/REUSE.md

### 2026-12-13 · Policy interface preview, packages 9 and 10

Before coding, searched the tracked Community Books at `bc6f4f49` for transition systems, invariants, k-induction, quantified definitions and Kestrel interfaces. Examined `tools/k-induction.lisp`, `misc/invariants.lisp`, `std/util/define-sk.lisp` and `kestrel/soft/define-sk2.lisp`. The first two provide induction and invariant tooling. The latter two support quantified specifications and second-order definitions. None of the candidates supplies the R2PS interval or reservation semantics. Structural induction over finite lists, an arbitrary challenge identifier, native ACL2 encapsulation and functional instantiation suffice here. The books introduce only the policy-specific state, transitions, witnesses and proofs. No private dependencies were needed.
