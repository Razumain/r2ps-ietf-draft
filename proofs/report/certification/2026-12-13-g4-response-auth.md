# W5.3 · G4 response authentication

13 December 2026 · 9950 · provisional ACL2 result

**Result.** Each accepted response in the modeled client consumes exactly one eligible pending entry. For the proposed header-binding profile and a protected server signing authority, every acceptance has an earlier server response with the same signed input, contents, class, protected header, peer, mode, session and echoed nonce. Scoped nonce uniqueness across delayed deliveries makes the map to server sends injective. Authenticated request provenance then identifies the exact client request at the server.

This is the client-side service slice for OPAQUE final `create_session` and 2FA `sign`. It covers protected successes and errors. The choice of prover, the gap 8a and 14 proposals and implementation transfer remain provisional.

## Which conclusion needs which premise?

GOALS `bb150a6` lines 745–753 places local uniqueness in G4a and non-injective peer correspondence in G4b. The assignment also asks for injection to server sends. The proof separates that stronger statement to preserve the draft's quantifiers. HANDOVER `bec0eaf` decisions 11 and 12 guide the readings of the two gaps.

| Certified statement | What follows | Additional premises |
| --- | --- | --- |
| `ra-g4a`, `ra-g4a-occurrence` | Actual acceptance implies an earlier send with exactly one eligible pending entry. Its peer, nonce, mode, applicable session and expected service schema match. The client checked the envelope and signature for its own receipt and consumed the entry once. | Honest client transitions, trusted configuration and A7b through acceptance. No server-origin hypothesis. |
| `ra-g4b-origin` | The request referenced by the honest server has that scoped nonce, mode and session. The response has the same signed input, data, class and protected header. | Proposed profile on, C2 response-input provenance, no server control in this context or SSK exposure through acceptance. |
| `ra-g4-injective` | Comparing the current acceptance to **any** earlier acceptance yields distinct server response-send positions. | Both acceptances meet their own authority premises. The later scoped nonce occurs at most once among client sends through that decision. No request-direction C2 premise is needed here. |
| `ra-g4b-full` | The earlier server receipt contains the exact client request, including request header, signing input, timestamp, payload, service and key role. The matching client send strictly precedes that receipt. | Origin conditions plus scoped historical nonce uniqueness and C2 provenance for the authenticated request under the client's protected CSK. |

The strengthened assumptions are explicit. A7b prevents restoration and second consumption. It does not justify historical nonce uniqueness. `ra-unique` forbids a second client send for the same (peer, nonce) throughout the modeled prefix, including after abandonment. This is a conservative delivery horizon. No collision estimate or implementation of nonce generation is proved. `ra-request-auth` says that a server-authenticated request for that key had a matching earlier client signing input, allowing redelivery. The proof derives which entry it came from. A server signature alone supplies no assurance about client signing authority.

## Model and proof

All new sources are under `proofs/acl2/model/response/`. Trace positions count from zero, with the newest commit at the head. Prefixes can contain arbitrarily interleaved sends, server receipts, replies, deliveries and client decisions. A peer comprises the server, context, client and registration. A3a supplies current unambiguous keys and a fixed mapping from (SSK authority, session ID) to peer over the selected horizon.

- **Pending state.** A `:send` atomically creates the entry whose local ID is its position. It carries the complete request and local deadline. `ra-pending-index` proves that every still-open entry is the latest send for its scope. `ra-pending-unique` then excludes competing entries. A new send cannot replace an open one. Loss, transport abandonment, timeout and acceptance retire the selected entry. A local tick advances client time independently of signed server timestamps. The deadline is exclusive. Withholding delivery need not change client state.
- **Receipt and validation.** A `:deliver` carries only the client, untrusted route and symbolic wire. The local `:accept` presents a delivery index, entry ID, decoded response and local time. No entry is assumed by the theorem. The client resolves the send and uses its peer and expected protection to open the wire. The route carries no proof. A successful decision checks the echoed nonce, live pending state, mode, session, response class and the pending service's schema. `ra-live-entry-and-delivery` and `ra-accepted-error` hold for all such decisions.
- **Envelope contracts.** 1FA uses anonymous ECDH-ES encryption to the CAK with a public ephemeral, context as producer and client as recipient. 2FA uses direct AEAD with the scoped session key. Both carry a server-signed response JWS. The service type remains request-only. With `fix = t`, proposal `4ef7081` adds the signed digest of the actual encoded protected segment and an explicit pending-mode check. With the proposal off, those two proposed checks are absent. No weakened-receiver analysis is claimed.
- **Signature provenance.** `ra-c2` is an ideal signing contract on deliveries. A recognizable valid SSK signature under intact authority must have a previously published signing input. This assumes a dedicated signing interface with publication through response sends. It neither names a target request nor presupposes pending state, a matching recipient, mode, or server occurrence ID. `ra-source` searches only by signed input in the prefix before delivery. `ra-signed-routing` recovers the SSK, mode and session. The CAK identifies the recipient in 1FA. In 2FA the A3a lookup resolves the signed session identifier. `ra-addressed` derives equality of decoded responses. There is no claim of byte-unique signatures, matching ciphertexts or identical IVs.
- **Ordering.** `ra-emission-record` resolves the server's own earlier request reference. `ra-exact-order` supplies the extra ordering under the stronger premises. The resulting order is client send, server receipt, server response, client receipt, client acceptance. `ra-previous-response` retrieves the earlier decision's chosen send in its original prefix. `ra-distinct-scope` and `ra-g4-injective` then distinguish the two sends, even if the server can answer a request more than once.

### Boundaries

PI-1 is represented by serialized commits. A7b integrity is represented by permitted transitions with no rollback. A3a supplies the configuration. The client is honest throughout its modeled prefix. Authority loss events are `:server-control` for the context and `:ssk-exposure` for the selected SSK. Only the respective pre-acceptance prefixes are used for authority checks. Key exposure after acceptance does not rewrite a past prefix.

Canonical terms stand for protected inputs, validated algorithms, signatures, hashes, encryption and authenticated opens. C1–C4, generation of fresh ephemerals and IVs, key-use limits, A9 protected operations and A10 implementation correspondence remain external. The server request boundary is a validated request record. OPAQUE and the live session are service contracts, with C5 needed for any claim about establishment. No new proof of parsing, service execution, wall-clock synchronization, privacy, rotation, update-session final responses, erasure or registration follows. The model covers one concluding OPAQUE success schema with task sign and one symbolic sign result. It does not establish continuity of a provisional identifier across earlier rounds.

## Non-vacuity and controls

`ra-positive-exchanges` and `ra-protected-failures` prove a 21-commit trace. For each acceptance `ra-example` checks the actual transition, authority and history assumptions, local result, selected send and full request binding. The session returned at position 4 is used in the next sign request. The last two pending entries coexist and their replies arrive in reverse order.

| Service | Mode | Result | Client send | Server receipt | Server send | Client receipt | Acceptance |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| create_session final | 1FA | success | 0 | 1 | 2 | 3 | 4 |
| sign | 2FA | success | 5 | 6 | 7 | 9 | 10 |
| create_session final | 1FA | protected error | 11 | 13 | 15 | 19 | 20 |
| sign | 2FA | protected error | 12 | 14 | 16 | 17 | 18 |

Under gap 14 proposal `0183b96`, the protected error data is exactly `{"success":false}`. Both classes of service accept that error and consume the entry. `ra-schema-error-exact` excludes extra fields, including a session identifier in the error data. The 2FA header still carries its session identifier.

`ra-local-controls` checks an actual delayed delivery after timeout, deadline equality before cleanup, local loss and transport failure. `ra-repeat-delivery` checks another delivery after consumption. None supports another acceptance. `ra-v1-example` jointly loads W4.1 and the V1 books and checks selected creation and sign fields against `*sp-once*`. This is a concrete correspondence check. V1 does not separately record the final KE3 request nonce, and no general refinement of trace alphabets is claimed.

## Certification receipt

Source `ec0164013a0ace7901e32ec06102db420c8fc805` on local `codex/w4.1`, base `02818aea2d64d23d7336bee710bc526fa142855d`. On 9950, a fresh source archive used ACL2 8.7, SBCL 2.6.0 and the designated prebuilt `~/receipts/night2-dev/books` copy at `bc6f4f49e81a0711214a8d91f0d06e0e084d2204`. Development certification is provisional pending integration against the pinned installation.

The tmux batch ran from 01:25:43.523 to 01:25:48.283 UTC under `~/.local/bin/capped 8` in `proofs.slice`. It used `cert.pl -j 4` and a measured ACL2 wrapper with `timeout -k 1s 59s` per job. **52/52** books certified in 4.760 s, including all 41 dependencies of the previous W4.1 joint load. The scope peaked at 610,766,848 bytes. Maximum child RSS was 454,776 KiB. Slowest ACL2 child was 0.53 s. All children returned ACL2 certification code 43 and cert.pl exited 0. A fresh process loaded `joint`, returned `:PASSED` and `:G4-PASS`, and exited 0 in 0.36 s.

The 11 books contain 1,215 lines and 62 top-level defthm forms excluding local lemmas. Source checks found no skipped proofs, added axioms or trust tags. All 52 sources matched Git. SHA-256 verification passed for all 208 staged source and artifact files and the 44 retained response files. Generated certificates, port files and certification logs accompany the sources. No compiled Lisp files are retained.

| Book | Top-level theorems | Process s | Peak RSS KiB |
| --- | ---: | ---: | ---: |
| envelope | 4 | 0.45 | 320644 |
| pending | 11 | 0.08 | 236964 |
| schema | 9 | 0.05 | 232164 |
| history | 9 | 0.08 | 234068 |
| source | 4 | 0.06 | 228312 |
| trace | 4 | 0.07 | 240500 |
| local | 6 | 0.34 | 285568 |
| origin | 5 | 0.14 | 248148 |
| injective | 5 | 0.06 | 228380 |
| witness | 4 | 0.06 | 235760 |
| joint | 1 | 0.38 | 450924 |

Receipts on 9950 are in `~/receipts/g4-codex/`. From the worktree root the command was `bash ~/receipts/g4-codex/stage-final final proofs/acl2/model/response/joint.lisp`. Use a fresh directory name instead of `final` for another build. See `cold.log` and, inside `final/`, `jobs.tsv`, per-job logs, `scope`, `peak`, `time`, `joint.log`, `joint.time`, `stage.sha256` and `response.sha256`. No shared ledgers were changed.

## Draft CERTIFICATION.md entry

2026-12-13 · W5.3 client G4 · 9950 · provisional. Source `ec01640`, ACL2 `bc6f4f49` development books. All 52 project books passed in 4.760 s, including 11 new books and 62 top-level theorems. Fresh joint load passed. G4a local uniqueness, G4b protected origin, and stronger injectivity and exact binding with separate history premises. Two successes and two protected errors. See `certification/2026-12-13-g4-response-auth.md`.

## Draft REUSE.md entry

W5.3 searched `02818ae` for response constructors, pending state, server signing and wire inputs. V1 `sp-response` covers the OPAQUE continuation. The dual-mode client receipt, pending state and response-input provenance required new books. Reused `sp-required` from the spike mode map and checked the success fields against the V1 witness. Jointly loaded W4.1 and dependencies unchanged. Added local ideal response contracts following `4ef7081` and `0183b96`. No primitive library or upstream changes.

## Draft MANIFEST.sha256 entry

Development digests for this batch. Regenerate certificates and digests at integration.

```text
# W5.3 G4 source_commit=ec0164013a0ace7901e32ec06102db420c8fc805 receipt=/home/peter/receipts/g4-codex/cold.log
# cert_pl_wall_s=0.466 process_wall_s=0.45 peak_rss_kib=320644 receipt=/home/peter/receipts/g4-codex/final/job-1797125144410528866-462917.raw
31d2dfe167f1871bc4f9f1d9764f9da53d35e67157627324bbd6e5c7d992cd47  proofs/acl2/model/response/envelope.lisp
774d1e4964daceacc404d097dce653da9f56bd6123dad06c877b9614a57e046c  proofs/acl2/model/response/envelope.cert
# cert_pl_wall_s=0.095 process_wall_s=0.08 peak_rss_kib=236964 receipt=/home/peter/receipts/g4-codex/final/job-1797125144464045138-462936.raw
b85be47d0b20e5e8007114646797dcf713945d8e78df72057437302a257b53e6  proofs/acl2/model/response/pending.lisp
9e88cfa41049ae08d56fa8caa7137f9dfc55208a3d1f5790c2cf8c78928e6e5f  proofs/acl2/model/response/pending.cert
# cert_pl_wall_s=0.068 process_wall_s=0.05 peak_rss_kib=232164 receipt=/home/peter/receipts/g4-codex/final/job-1797125144469389354-462948.raw
8a776903ac92fe616880b0f97fc6b4f8b84e7a7cacfb84687702da4d47be4408  proofs/acl2/model/response/schema.lisp
f8855239321240daebcdf34717e863f8d76cc126de8b2c5804f3accf26afb672  proofs/acl2/model/response/schema.cert
# cert_pl_wall_s=0.089 process_wall_s=0.08 peak_rss_kib=234068 receipt=/home/peter/receipts/g4-codex/final/job-1797125144891069377-463058.raw
980f8609fdb43943c6fee2d9a117fe4934cd18fb261f8a8ebaeac5aef5b21a06  proofs/acl2/model/response/history.lisp
841a494b25b9f980cd0d0de4f85a6093a2e93e6ae0c45648fa9cf40113da017d  proofs/acl2/model/response/history.cert
# cert_pl_wall_s=0.073 process_wall_s=0.06 peak_rss_kib=228312 receipt=/home/peter/receipts/g4-codex/final/job-1797125144893566051-463064.raw
dc5cb0fe7de4f68c78677b2b13ccb8b2795c475c9dff24e8cc814459a41de407  proofs/acl2/model/response/source.lisp
d36a25ca7b405d91f3f840cd9794f93b418981a9d0b6a8537806589199c3c6c7  proofs/acl2/model/response/source.cert
# cert_pl_wall_s=0.082 process_wall_s=0.07 peak_rss_kib=240500 receipt=/home/peter/receipts/g4-codex/final/job-1797125145106966691-463180.raw
82b128d4da755dcc8bcce89430b4c2265d924e2fb5e2885ac6fcfd8e5ca48c9e  proofs/acl2/model/response/trace.lisp
fd92307d9229baca51d2b4b8bb956e2a5bc109c1434f45b89d0997f2526ed639  proofs/acl2/model/response/trace.cert
# cert_pl_wall_s=0.353 process_wall_s=0.34 peak_rss_kib=285568 receipt=/home/peter/receipts/g4-codex/final/job-1797125145202814505-463212.raw
859a166f50eaac7fea6221c088d9b488065e5d28831dd152dc715b89505328ff  proofs/acl2/model/response/local.lisp
7b11178f83a1de4558bd7f1201efd18cee95b8ca6833be72e0c4750d1d708fb2  proofs/acl2/model/response/local.cert
# cert_pl_wall_s=0.157 process_wall_s=0.14 peak_rss_kib=248148 receipt=/home/peter/receipts/g4-codex/final/job-1797125145569610485-463311.raw
c0f181c0f98609013393f0275e6fa83a5f153d8efd54a66646e273ebaf1a84b3  proofs/acl2/model/response/origin.lisp
6416dfc76fc39c017a409f2d87e7a6b79c03eb305ec2e34dc61b4d0ae2510834  proofs/acl2/model/response/origin.cert
# cert_pl_wall_s=0.074 process_wall_s=0.06 peak_rss_kib=228380 receipt=/home/peter/receipts/g4-codex/final/job-1797125145761572871-463359.raw
3019c93888c4a63c2d975d682c936b75a4a5b7cdf2a27dacee391462aa57ce18  proofs/acl2/model/response/injective.lisp
76bd9f246ec47e70d9b6d4759a738ae12f82d4f4ecad8c4db608038717fb2fa8  proofs/acl2/model/response/injective.cert
# cert_pl_wall_s=0.072 process_wall_s=0.06 peak_rss_kib=235760 receipt=/home/peter/receipts/g4-codex/final/job-1797125145932835437-463442.raw
e82b6646f48b4329ffc886f29324362e40d8b6b0d145e5909cecf2bed58b30a0  proofs/acl2/model/response/witness.lisp
e2f79bf9108e2a0b9de25a5512fdd42f64cadcf42c3c840695cab937bd4dd488  proofs/acl2/model/response/witness.cert
# cert_pl_wall_s=0.397 process_wall_s=0.38 peak_rss_kib=450924 receipt=/home/peter/receipts/g4-codex/final/job-1797125147887343205-463608.raw
5eedec955f3f6ccb85ab5a40f1d40f89105e0fdec5a60a7e9df349fa7e43aead  proofs/acl2/model/response/joint.lisp
444d1e1eafc09dc7c4cebea62a4941e3323db2751f81b4530a08227b2d77dd6f  proofs/acl2/model/response/joint.cert
```
