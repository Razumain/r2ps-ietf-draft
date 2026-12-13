# Peter's review decisions · 13 December 2026

Decisions taken by Peter in the morning review of the overnight provisional run (`codex/provisional-final` at `fdbc5e2`). Recorded by Claude. Statement decisions (A4, the 30 items in `proofs/report/w1.2/HANDOVER.md` on `codex/w1.2`) are still pending and are not recorded here.

## A · Gating

| ID | Decision | Consequence |
|---|---|---|
| A1 · D-sym (W3.4) | **Both, ACL2 primary.** ACL2 carries the symbolic model. DyLean is kept as a cross-check for selected goals. | W3.4 settled. `codex/w3.3` merged as cross-check evidence. Cross-check scope: the V1 goals already compared (G1, G2, G3s), extended only on request. |
| A2 · Shared certificates | **Yes.** Certify `unicode/utf8-decode`, `kestrel/json-parser/parse-json`, `kestrel/strings-light/split-chars-repeatedly` and `kestrel/crypto/primes/nist-p-256-base-prime` in `/home/peter/acl2/books`. | Receipt and SHA-256 digests in `~/receipts/shared-certs-2026-12-13/` on the 9950. |
| A3 · Merge plan | **Follow the plan, all batches.** Local commits only, no push. | `formal-proof` takes `codex/provisional-final` (night-2, policy-check, W1.8, LN4, W6.6, W7.x, model line, generic G7), then W3.1, W8.1, W3.3 and W8.9. W1.2 and W2.2 wait for A4 and Stefan. Final-path rebuild follows. |
| A4 · Statement decisions | **Pending.** Protocol-changing items (#18, #22–#25, #27) first, then the rest in groups. Peter sends some decisions through the Codex machines. | W1.9 stays blocked. |

## B · From the final report

| ID | Decision |
|---|---|
| B1 · S384 response extension | **Keep.** Record as explicit premises: one outstanding exchange for successful delivery, and independent evidence of server emission for G4b peer origin. |
| B2 · Generic G7 | **Count** the six generic theorems as the G7 results at L1, replacing the N=2, K=4 forms. Deployed block decision and joint policy conformance stay open. |
| B3 · Trace gaps | **Extend the trace schema to v1.2** with the six missing W1.3 events, re-export, and investigate the four race or expiry samples with an extra receipt and rejection as possible model or handler defects. |
| B4 · FIDO2 signing keys | **Separate profiles** for platform-held and authenticator-managed CSKs. The managed profile carries the independent sign-call log premise. |

## C · Choices made during the run

| ID | Decision |
|---|---|
| C1 · Provisional D-sym | Superseded by A1. |
| C2 · Missing games | **Ratified for now.** AEAD with associated data, Gap-CDH and ideal aPAKE stay contract assumptions within C1–C6. Peter asked whether building the games in the background on the 9950 is feasible; see the follow-up. |
| C3 · S384 development profile | **Ratified.** |
| C4 · `codex/provisional-final` merge | **Ratified** as the model-line tip. |
| C5 · Gaps 15–19 | **Ratified** as open rows in the gaps table. |
| C6 · Weakened-receiver checks, gaps 1, 4–6, 13 | **Claude runs them** on the 9950 as local ACL2 books on a scratch branch. |
| C7 · Bounded heap | **Ratified.** Added to `AUDIT.md` §3. |
