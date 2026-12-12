# R2PS amendment confirmation

## A. Verdicts

| Item | Verdict |
|---|---|
| C-P1 | OK |
| C-P2 | OK |
| C-P3 | OK |
| C-P4 | **Objection.** Charge a logical run at most once in each applicable tally and allow the last reserved attempt to finish only in its eligible generation and epoch. |
| C-P7 | **Objection.** Distinguish account lock from credential block in the transition guards. Administrator unlock reopens the account, while replacing a permanently blocked credential requires an OOB-authorized generation change. |
| C-P9 | OK |
| C-P10 | OK |
| C-P11/12 | OK |
| C-P13 | OK |
| C-P15 | OK |
| C-W1 | OK |
| C-W2 | OK |
| C-W4 | OK |
| C-W6 | OK |
| C-W8 | OK |
| W4.7 | OK |
| W8.5 | OK |
| C-R7 | OK |
| RFC 9807 §9.2 entry | OK |
| TM-2 | **Objection.** For the probability bound, use a fixed upper bound H on all budget-reopening events, including administrator unlocks, and justify coverage of every useful evaluation under the active credential key. |
| TM-3 | **Objection.** State the forgery exclusion for a party lacking both the CSK and access to its signing operation. |
| A1 | **Objection.** Define separate account and credential thresholds and specify which tally survives administrator unlock, including how outstanding reservations from the previous epoch are treated. |
| Peter’s decision 1 as written | **Objection.** Call the second observable “failed KE3 verifications.” A wrong PIN can produce no KE3, and an invalid KE3 establishes only failed client authentication. Confirm the proposed overlap and block precedence with Peter. [RFC 9807 §§6.2.3–6.2.4](https://www.rfc-editor.org/rfc/rfc9807.html#section-6.2.3) · [§9.2](https://www.rfc-editor.org/rfc/rfc9807.html#section-9.2) |

## B. Gap 13

**Same OPRF key? Yes, given the same server OPRF seed, byte-identical credential identifier and the same OPAQUE derivation configuration.** RFC 9807 uses the same deterministic derivation in registration and login. That is intentional for the registration that created the active record. Gap 13 concerns a *new* registration evaluation using the **active** record’s identifier. The pinned R2PS draft places registration authorization at finalize and leaves the mapping from registration attempts to OPAQUE credential identifiers unspecified. The same R2PS client ID alone does not settle key reuse. [RFC 9807 §5.2.2](https://www.rfc-editor.org/rfc/rfc9807.html#section-5.2.2) · [§6.3.2](https://www.rfc-editor.org/rfc/rfc9807.html#section-6.3.2) · [§9.1](https://www.rfc-editor.org/rfc/rfc9807.html#section-9.1) · [Draft lines 478–504](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L478-L504)

**Offline PIN testing? Depends.** With a readable KE2 for the active record and usable same-key OPRF results for candidate password inputs, the holder can check those **already evaluated candidates** locally. Each additional distinct candidate still requires a corresponding evaluation. A single recorded KE2 alone does not give an unrestricted offline dictionary test. The gap is that counting KE2 issuances alone can undercount those evaluations if another interface supplies them outside the budget. This is a conditional profile weakness. [RFC 9807 §6.3.3](https://www.rfc-editor.org/rfc/rfc9807.html#section-6.3.3) · [§9.2](https://www.rfc-editor.org/rfc/rfc9807.html#section-9.2)

A distinct, server-enforced prospective-generation identifier or independent seed separates the registration evaluation key from the active one. Requiring independent recovery authorization for access, or charging every applicable same-key evaluation to the enforced budget before release, addresses the **uncounted** path. With DE-PWD, the candidates must be the effective device-enhanced password inputs for that client and context. Physical possession alone does not establish access to a device operation that supplies those inputs for arbitrary guesses. [Draft lines 679–689](https://github.com/Razumain/r2ps-ietf-draft/blob/fc13cd4/draft-santesson-r2ps.md#L679-L689)
