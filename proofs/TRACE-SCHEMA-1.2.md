# R2PS trace 1.2 · Lifecycle and evaluation events

Trace 1.2 extends [1.1](TRACE-SCHEMA-1.1.md) to all 62 event constructors in [Statements/Base.lean](lean/statements/Statements/Base.lean). The header uses `r2ps-trace-1.2`. Apply the [base framing, occurrence, redaction and observer rules](TRACE-SCHEMA.md) and the 1.1 pending and publication links. Keep the 56 prior payload signatures and the ten record definitions. The [machine schema](TRACE-SCHEMA-1.2.json) gives the ordered field names and types in `x-w13-payloads`. Its revision marker identifies the original record vocabulary. The 1.2 validator checks every signature against the Lean source.

The file is internal. An observer receives only the ordered positive `view` handles, with duplicates retained. A lifecycle event never publishes an additional value. Receipts contain local endpoint, route and wire only. In L1, a symbolic message without a byte image uses a null wire. Its references are positive occurrence IDs in the same context. A local administrative decision is not a message receipt.

## Additional payloads

| Event | Ordered fields | Interpretation |
|---|---|---|
| `IndependentEvaluation` | `slot`, `run`, `key`, `source` | Three scope-local handles and a source. The strings `login`, `registration` and `update` name the corresponding source. A natural number denotes `Source.other`. Here `source` is a classification. The occurrence references of `Observation` and `PolicyApplied` retain their 1.1 meaning. |
| `Lock` | `subject`, `lock`, `until` | The subject and lock identify one freeze. A timed lock has an exclusive deadline in the server clock. Null indicates no timed expiry. |
| `AdminUnlock` | `subject`, `lock`, `authorization` | Reference the lifted lock and the corresponding administration authority. A handle alone cannot establish that the authority was valid. |
| `LockExpired` | `subject`, `lock`, `now` | A timed lift records the server time. Expiry of an authentication attempt alone does not lift a lock. |
| `Block` | `subject`, `reason` | A permanent block, with its own payload reason. The occurrence is successful and its envelope reason remains null. |
| `ClientRevoked` | `peer`, `authorization` | Revocation applies to the scoped registration. Its effect differs from blocking a single slot. |

A successful OPAQUE lift shares a commit with exactly one `BudgetReopened` for that subject. Count the reopening once. Preserve all prior charges. Observe a cancelled pending attempt separately in the same commit. A later refused request has its own receipt and a terminal `Rejected` row referencing that receipt. The two rows never publish a second observation.

## Fixture conventions

- The short-window policy freezes new reservations when the reservation reaches N below K. The current attempt may still close. In this single-slot corpus the subject handle is the installed ordinal and the lock handle is one plus the prior epoch. The administrator reference denotes the checked authorization in that scope. For a settled lift, the adapter also compares the audit ticket and both budgets with the G7 transition.
- The independent registration case replaces its former charge-labelled event with one `IndependentEvaluation`. Slot and run are each handle 1 in separate sorts. Key 1 is installed and key 2 denotes the new registration run. The same opaque output retains its public handle. Provider independence remains an external obligation.
- The fixed profile has no automatic unlock. An accepted revocation is checked separately in ACL2. Neither `LockExpired` nor `ClientRevoked` occurs in the 103 files. Reader controls for those shapes supply no execution evidence.
- The original W1.7 source is retained in the index. The extension lives under [ec12](acl2/model/ec12/). Each file starts its occurrence IDs at 1. Use the actual ID of the new receipt even when earlier rows shifted.

## Reproduction

From a clean source stage at the repository root, with ACL2 and Community Books configured, run the following commands. Use an empty destination for each export.

```sh
(cd proofs/acl2/model/ec12 && cert.pl -j 2 *.lisp)
bash proofs/acl2/model/ec12/export-1.2.sh /tmp/r2ps-trace12-new
diff -qr /tmp/r2ps-trace12-new proofs/report/event-coverage-1.2/traces
python3 proofs/acl2/model/ec12/validate.py
diff -qr proofs/report/event-coverage-1.2 proofs/lean/statements/replay12/data
(cd proofs/lean/statements && bash replay12/run.sh)
```

The independent validator checks exact signatures, canonical lines, receipt links, unchanged legacy rows, public handle order, the [case index](report/event-coverage-1.2/index.psv) and digests. Use `--initialize` only on a fresh output directory with neither manifest present. The replay report describes the scope of each branch check.
