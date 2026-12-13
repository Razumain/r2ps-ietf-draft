# R2PS trace schema v1

**Version** `r2ps-trace-1` · [JSON Schema, draft 7](TRACE-SCHEMA.json) · W1.3 events and W1.7 cases from `bb150a6:proofs/GOALS.md` · typed projections from `67a5d5d:proofs/report/w1.8/witness-index.psv`.

This is a common interchange format for L1, W7.5 and LN4. Version 1 pins the format independently of L3. The included executables produce and check the provisional W4.6b L1 projections only. The endpoint contract and the complete generated histories remain separate obligations.

## Framing and trust boundary

Use one ASCII JSON object per line, LF terminated, including the final LF. No BOM, blank lines, duplicate names, whitespace outside strings, alternate escapes or noncanonical numbers. Require the exact key order below. Use natural numbers in decimal with no leading zero except 0. Keep identifiers opaque, case sensitive and scoped to their W1.3 sort and trace. No string-to-number conversion. Labels use letters, digits and `._:/-` only.

The first line has `schema`, `layer` and `case`. The layer is `L1` or `L3`. Use the expanded manifest key verbatim. Each subsequent line is one occurrence. For example, the first two lines of a G3 capture are

```json
{"schema":"r2ps-trace-1","layer":"L1","case":"G3cek/opq/request"}
{"view":0,"internal":{"at":0,"id":1,"event":"ConfigBound","actor":"client","ctx":"c0","outcome":"ok","reason":null,"fields":{"endpoint":"client0","peer":1,"version":1,"keys":1,"modes":1,"suites":1},"facts":{"depth":0,"derivable":false,"targetClass":"cek","direction":"request"}}}
```

**Only distribute the erased observer stream to an observer.** The trace file is for the trusted replay checker. The case name, honest activity, timing, rejection decisions, lengths and annotations can identify a branch. To erase, discard the header, read only top-level `view`, remove zeros entirely and return the remaining handles in sequence. Do not retain line counts, positions or event records. No wire field is independently promoted by erasure. Version 1 has no implicit public timestamps. The positive handles denote the model publications. The trusted interpretation supplies opaque wire values or symbolic observations for those handles. Its private backing table never travels in the file. A stream alone cannot recover secrets or reconstruct a full symbolic term. Raw files must remain internal.

| Member | Contract |
|---|---|
| `view` | 0 means no publication. A positive integer names one opaque publication. Equal handles in one interpretation denote equal observations. Preserve multiplicity. |
| `internal.at` | Nondecreasing commit index. Equal indices share one atomic step. Gaps are permitted in a projection. Use the complete commit before observing post-state. |
| `internal.id` | Globally unique occurrence, consecutive from 1. Independent of commit time, nonce identity and wire equality. |
| `internal.event` | Exact W1.3 payload name. All 56 names and ordered fields are pinned in `x-w13-payloads`. |
| `internal.actor`, `internal.ctx` | Role and local context. L1 fixtures use client, server, device or verifier, in c0 or c1. A route is an unauthenticated hint. |
| `internal.outcome`, `internal.reason` | `ok` and null for a recorded observation, including intermediate checks whose `ok` field may be false. `rejected` requires a Rejected occurrence and matching reason. `local` denotes a local timeout, transport failure or cancellation. |
| `internal.fields` | All named fields of this payload, in W1.3 order. Include explicit nulls. |
| `internal.facts` | Ordered scalar measurements for the applicable projection only. The schema closes the vocabulary and types. Replay treats them as internal observations. No verdict, acceptance oracle or expected projection is a file input. |

Occurrence references use an earlier ID in the same trace, including an earlier observation of the same commit where appropriate. A receipt records only local endpoint, route and wire. Never place sender identity, a send ID, a pending entry or an authenticated interpretation on a receipt as network input. Reference receipts from local verification events. In particular `ServerResponseSent.request` points to the local `RequestReceived`. The client checks its own pending entry. The `source` and `origin` measurements in G4 are model-local indices used to compare results after processing, independent of file occurrence IDs.

## Fields, bytes and redaction

The machine schema contains both the field sorts and the ten record definitions in `x-w13-records`. Export a sort-local pseudonym for each record, key reference, set or participant. Preserve equality at the relevant scope. A pseudonym is an opaque natural or label. A field declared optional may be null. Time fields are natural numbers. Boolean fields use JSON booleans. Count handles designate the corresponding snapshots measured in facts. Do not inline a Request, Response, Binding, Charge, Subject or other model record. A pseudonym cannot stand for an authenticated origin supplied to a receiver.

- The only permitted octets are actual outer transport bytes in `fields.wire` and the public protected segment in `fields.header` where available. Encode the original octets once using unpadded canonical base64url. Preserve exact bytes in both directions. Null means no byte image at this layer. Empty bytes encode as the empty string. A pure ideal constructor has no octets. Do not serialize Lisp terms, their hashes, synthetic ciphertext or pretty-printed records as bytes.
- The L1 suite adapter records the exact public compact **fixture** passed to the G9 receiver. Its placeholder cryptogram is independent of the symbolic payload. It supplies no end-to-end cryptographic evidence. The CX-only and FI-only projections have no serialized packet. L3 must record actual transport bytes at every concrete send and delivery. A local transport failure creates no delivery.
- Always null out `input`, `signingInput`, `left`, `right`, `output`, `exposed`, `snapshot` and `value`. No keys, plaintexts, password material, private local evidence, exact hidden terms or test choices are permitted anywhere, including annotations. The ACL2 renderer forces the listed slots to null. The case adapters allocate only labels, indices, booleans and public wire bytes. A schema validator cannot establish that an arbitrary producer assigned labels honestly.

## Observation semantics

`tx-export` serializes the chronological, typed event trace. Its private publication slot is looked up in an interpretation by the first matching position, numbered from one. Use a table covering all publications. The model-side decoder `tx-symbols` interprets the erased handles. Reverse chronological publications once for a newest-first deduction frame. For G3 the shared table is `append(w17-flows(), fw-flows())` with first-match lookup. Common setup objects share handles. For the other projections the table is the chronological published subsequence of this case. Opaque handles are local to the selected interpretation. Compare across runs using one consistent sort-preserving renaming, or the same fixed interpretation. The arbitrary-table inverse theorem needs coverage. The native SP theorem also supplies a total canonical interpretation.

The renderer proves the public prefix at the character level. `tx-only-view` and `tx-export-erases` rule out any contribution from internal fields. `tx-native-canonical` covers the native SP knowledge frame, including initial knowledge. `tx-cx-exact` gives the exact W1.7 G3s frame under the shared interpretation. These are observer-projection statements. They do not make a full replay file safe to publish. LN4 must perform erasure before an observer comparison and use the same interpretation or an established correspondence.

## Projection conventions

The [index](report/w5.9/index.psv) binds each case to its file and ground witness. These are projections of the executed slice. An omitted subsystem has no implied successful event. In particular, a scoped-store projection can record just its interleaved receipts and changes. Compact transport and mechanism observations are separate contracts until W5.10.

| Branch | Replay inputs and checks |
|---|---|
| G2 | Actual mode and independent allowed mode, a local receipt reference, dispatch or terminal reason. Unknown and forbidden decisions have no dispatch. |
| G3s | The target class and direction identify the selected emission. Depth 0 precedes the first publication. Each later depth records the deduction result after that prefix, availability of the observed envelope and selection. Check the unique intended position and ordered frame handles. |
| G4 | Pending creation and deadline, wire equality, eligibility count, opening, consumption and closure, class, source, recovered origin and request equality. Timeout precedes delivery. Local transport failure closes the entry without a receipt. Protected error encoding is conditional. |
| G5 and G7unlock | Recompute interval, charge, release, lift, short count, epoch and busy status from the ordered ledger. Check the post-state bounds at each prefix and each branch endpoint. The distribution and entitlement cases are input checks. FI reports the device window, scoped use, challenge consumption or terminal expiry separately. |
| G6 | Compare passive disclosure with entitlement counts before, at and after it. Use alias and target-availability measurements. No device action is executed by replay. |
| G7 | Compare start and closure or replacement, initial and resulting generation, block, task, deadline, notice, write, spent authority and unrelated slot projection. |
| G8 | Check paired contexts in request order c0,c1 and response order c1,c0. Compare pending and replay effects, scoped binding separation and the other store before and after the target change. |
| G9 | Compare ordered verification, agreement and wrapping observations with the public assignment. The OPEN summary includes phase checks, factor and derivation suites. Check that the selected service exchange consumed the response. On a mismatched algorithm, require rejection after the three successful outer checks. |

`TrustChecked` is used as the internal contract checkpoint for ledger, scope, OPEN-role and local terminal input summaries. These annotations are never peer-supplied trust evidence. A value of `ok` on the event itself records observation, independently of the result in its fields. `facts` retain the measured inputs to the projection. A replay recomputes predicates on these observations. It cannot authenticate the exporter, re-run a private deduction from hidden terms, or establish the L1–L3 correspondence.

## Reproduction

From the repository root with certified dependencies, set `ACL2` to the saved prover and `ACL2_SYSTEM_BOOKS` to its pinned books. Use a fresh directory for a new export.

```sh
bash proofs/acl2/model/w59/run.sh export /tmp/r2ps-fresh-traces
bash proofs/acl2/model/w59/run.sh check /tmp/r2ps-fresh-traces
bash proofs/acl2/model/w59/run.sh check proofs/report/w5.9/traces
python3 proofs/acl2/model/w59/validate.py
(cd proofs/report/w5.9 && sha256sum -c SHA256SUMS)
```

The check process loads only the checker and its schema dependencies. `tx-check` uses the public case key and the lines, returning the observed antecedent and projection names upon success or nil on failure. The separate Python structural check uses `jsonschema`, the executed-key PSV, the index and the digest list. Check the digest list for byte identity. Semantic replay permits equivalent internal evidence and is not an integrity mechanism. File names replace each slash in the case key with an underscore and append `.jsonl`. No collision occurs among the 103 keys. Change the version for incompatible field or erasure changes.
