# R2PS decisions for Peter · 13 December 2026

**Draft for review.** Start with 1–9 for the first G1–G3 comparison. Then settle the remaining goal branches and wire choices with Stefan. Each decision stands alone. [GOALS](../../GOALS.md) lines below refer to **`bb150a6`** on `codex/w1.2` throughout. The last column names a proof draft or the related specification change on `codex/w2.2` from `bc958ad`. [Gap ledger](../../GAPS-LEDGER.md) follows revision 36. None of these proposals closes a gap.

## Decision list in proof order

| # | Recommendation | Alternative | GOALS lines at `bb150a6` · commit |
|---|---|---|---|
| 1 | **V1, gap 12.** Compare ACL2 and DyLean with one live OPAQUE login per client and context, an existing credential, explicit confirmation and one 2FA service. Reject overlapping starts. | Carry an authenticated run identifier through login. Registration continuation in decision 18 solves a different problem. | 266–270, 682 · `b4686b1` |
| 2 | **D1/E1.** Order adaptive exposures by atomic commit. Distinguish client control, operation access, extraction and loss of trust. Retain prior knowledge. | Limit the first claim to static exposure, or treat affected roles as untrusted from setup. | 129–170 · `415cfc2` |
| 3 | **H1.** Require continuous logical server history across migration or restore, including deadlines, charges and consumed entries. End the trace at logical restart. Protect pending state separately on the client. | Exclude restore entirely. | 258–260, 513 · `bb150a6` |
| 4 | **G1 and gap 1.** Require injective send correspondence and separately prove live session, replay and CSK binding. Encode OPAQUE identities from client and context. | Use another authenticated identity encoding with an explicit one-to-one mapping. Keep external effects conditional on a separate commit contract. | 182–217, 688–698 · `0184205` |
| 5 | **G2 and gap 9.** Enforce the trusted mode map at dispatch and acceptance. Reject unknown, absent or empty permissions and duplicate names at every JSON depth. | Restrict the comparison to a uniquely parsed subset and defer the byte-level result. | 700–708, 901 · `89ca28c` |
| 6 | **G3-D.** Declare public metadata and permitted outcomes per service. Compare the entire visible history including later policy effects. | Start with fixed public framing and outcomes. Extra disclosures always require the separately scoped weaker claim. | 419, 712–728 · `bfa7174` |
| 7 | **G3-F.** First check ordinary OPAQUE session-key secrecy at each admissible prefix. Keep the CEK distinct. Gate later exposure on both erasures and specific C4–C6 evidence. | Add CEK and payload targets now if both models support them. Defer unsupported post-erasure branches. No 1FA recipient-key forward secrecy. | 230–246, 730–743 · `1e8f641` |
| 8 | **W1.2j–l.** Keep safety under the seven stated scenarios, including scoped malware access. Adopt A9 for protected operations, A10 for model transfer and C1–C6 as separate premises. | Select stronger exposures individually. Treat availability, side channels, physical resistance, quantum security, consent and external compliance as separate studies. | 461–470, 494–546 · `b103f0a` |
| 9 | **W1.3/W1.7.** Require independent receipts, fields, authority and store observations. Recheck the revised statements. Leave generated runs, prefixes and joint conformance to W5.10. | Defer any branch lacking independent evidence. Keep its case open. | 617–640, 1213–1234, 1331–1335 · `bb150a6` |
| 10 | **G8 and gap 15.** Prove scoped lookups and unchanged unrelated state with overlapping local identifiers. Credit A2 for freshness. | Require server-wide session identifiers or bind client and context explicitly if the proof needs more. | 801–809, 909, 944 · `bb150a6` |
| 11 | **G4 and gap 8a.** Require unique eligible pending state as a conclusion. Authenticate the response header and check mode. Full request identity needs binding across delayed deliveries. | Prove adequate nonce uniqueness over the delivery horizon, or retain local acceptance and signed-content origin only. | 745–753, 1300–1302 · `4ef7081` |
| 12 | **Gap 14.** Return the same provisional identifier on successful rounds only. Failure data contains only `success=false`. | Design a distinct authenticated error schema. Defer its claim until specified. | 743–753, 940–944 · `0183b96` |
| 13 | **G5 and gap 2.** Count distinct charge/output pairs by charging interval. For probability fix H and J, use the maximum B through H and conditional factor mass. | Prove accounting alone where distributions, earlier exposure or horizon bounds are unavailable. | 440, 755–765 · `bb150a6` |
| 14 | **P1.** Check resulting charges against `B(h+1)` before committing a reopening, including automatic expiry. | Require nondecreasing B and separately check new charges. | 350 · `ef15366` |
| 15 | **P4.** Count each applied unlock once. Freeing a busy slot without adding budget leaves h unchanged. | Count ordinary closures too and redefine the reopening bound. | 353 · `ef15366` |
| 16 | **K1, A8.** Give a local FIDO2 bound only with a method-specific contract covering retries, reset, recovery and authorization reuse. Check server expiry separately. | Retain server ceremony checks alone. | 492, 511, 630–632, 767 · `bb150a6` |
| 17 | **G6 and gap 8b.** Require a separation argument for the actual CAK interface, including prior and later permitted outputs. | Use a separate device key under a distinct profile or defer shared-CAK G6. | 508, 735, 771–781 · `be31c08` |
| 18 | **Gap 13.** Allocate a fresh OPRF identifier per generation. Bind registration and update to an authenticated continuation and recheck the predecessor at commit. This changes `p_data`. | Keep server-side continuation state. Any installed-key evaluation requires a charge or refusal. | 268, 682, 759, 1141 · `3ea4b80` |
| 19 | **I1, A3.** Require authenticated configuration, administrator and compliance inputs where used. For full G7 bind a single-use grant to principal, context and registration. | Address-only delivery supports grant redemption alone. Omit unsupported enrolment claims. | 444–459, 783–795 · `824f4f5` |
| 20 | **G7 and gap 3.** Authorize one whole update run with the same slot. Compare verified records with actual writes. Limit recovery to permanent block. | Defer multi-round updates or add a separately evidenced loss transition for an active slot. | 272–282, 789–797, 948 · `d4b1563` |
| 21 | **G9 and gap 10.** Enforce roles independently at each successful stage. Review the proposed OPAQUE groups, Argon2id parameters, labelled 32-byte CEK and curve-specific DE-PWD together. | Freeze only the profiles with complete vectors and device evidence. Keep P-384 primary, P-521 optional and P-256 for compatibility. | 811–817, 896, 1225 · `915f28e` |
| 22 | **Gap 16.** Use unmodified UTF-8 identifier octets, base64url headers and reversed party order in responses. | Define another byte mapping only as a distinct interoperable profile with vectors. | 1117 · `5d92846` |
| 23 | **Gaps 4–6.** Require a separate credential key, full WebAuthn assertion checks and atomic challenge consumption. Invalidate on bound verification failure. | Defer this mechanism for profiles unable to enforce the approved PI-F1 contract. | 355–367, 413, 694, 972 · `b41b002`, `834ec20`, `b1c8b1b` |
| 24 | **Gaps 7 and 11.** Specify ephemeral agreement here. Length-prefix every transcript field including scoped identifiers and distinguish absent tasks. | Use an external authenticated agreement profile or a proved unambiguous fixed-width layout. | 737, 964, 976–977 · `01b0503`, `ed5d11f` |
| 25 | **Gaps 17 and 18.** Require present `p_data` with JSON null for both challenge requests, including update by reference. This defers registration preferences. | Define a request object for login or an agreed capability schema with null fallback for registration. | 1159–1168 · `d155940`, `8106556` |
| 26 | **W1.5/W1.6.** Retain clause-level evidence owners. Use the high profile values as illustrations. Require separate device, scheme and conditional Article 26 signing evidence. | Substitute justified deployment parameters and omit any unsupported assurance or signature claim. | 819–849, 1170–1209 · `a8663d1` |
| 27 | **W2.8.** Publish the 12 policy clauses in Security Considerations. Keep concrete values and scheduling informative. | Move the same requirements into a normative appendix. | 288–419 · `6dd15e2` |
| 28 | **P2.** At K stop new reservations and unlocks. Let the last live reservation finish. Block on unsuccessful closure. | Block immediately and discard the last completion. | 351 · `ef15366` |
| 29 | **P3.** At N below K permit authorized cancellation on unlock. Serialize with completion and recheck whichever commits second. | Wait for closure before unlock. | 352 · `ef15366` |
| 30 | **Deployment choices.** Serialize attempts per slot, reject incompatible cross-slot admissions, default to one update per client and context, name the revocation authority and confirm uncertain updates before retry. | Serialize all attempts per client, explicitly permit compatible update pairs or use a separate authenticated recovery flow. | 262–284, 566–572 · [instance](../../WSCA-POLICY.md) L23–63 · `bb150a6` |

## Approval record and W1.9 candidate

[PLAN §15](../../PLAN.md#15-decision-log) controls approvals. Subtask labels below describe this review, including evidence on other branches.

| Work | Status |
|---|---|
| W1.1 | Reuse report available. |
| W1.2a parties, b behaviour, c attacker, f clock, g erasure | Approved 12 December. The clock amendment at L201–217 is approved for handover and still needs editorial integration. |
| W1.2d corruption, e timing | Draft `415cfc2`. |
| W1.2h state | Revised text awaits review. Recorded slot identity, update and concurrency decisions stand. Deployment details remain in the informative instance. |
| W1.2i trust, j exclusions, k assumptions, l scenarios, m consistency | Drafts `824f4f5`, `b103f0a`, `61b1cd6`. TM-1–3 mapped at L566–572. Repeat consistency review after decisions. |
| W1.3 events, W1.4 goals | Drafts `9bf3417`, `9f8c27f`, `bfa7174`, `716d62d`, `be31c08`, `344b1a3`, revised `bb150a6`. No goal approved. |
| W1.5 trace, W1.6 assurance, W1.7 cases | Drafts `3342373`, `a8663d1`, `b7ae03c` with later schema and witness edits. |
| W1.8, W1.9, W1.10 | Type-check covers the earlier text. Approval hashes pending. Ledger reconciled at `3e3693d` with 17 open numbers and gap 2 as assumption. |
| W1.11 | All twelve clauses approved 12–13 December through `a1137cc`. P1/P4 interpretations and P2/P3 instance choices at `ef15366` remain proposals. |
| W2.2, W2.8 | Sixteen gap proposals through `8106556` plus one policy proposal at `6dd15e2`. Peter and Stefan decide the text. |

**Candidate only.** SHA-256 `84c2d1adadae7b3bbbcfa619b5349200a95295688a892e516cb8fa4d822646bd`. Hash the exact Git bytes of `bb150a6:proofs/GOALS.md` from `## Threat model` up to but excluding `## Events` (L31–575 including the separator blank line). This includes the policy interface and its labelled proposals, excludes the separate instance and does not approve any wording. Recompute after edits and pair with each approved goal hash at W1.9.

```sh
git show bb150a6:proofs/GOALS.md | sed -n '31,575p' | shasum -a 256
```

## Evidence index

Read paths with `git show <commit>:proofs/report/<path>` in the 9950 repository. Certification filenames below share the prefix `certification/2026-12-13-`.

| Commit | Report | Scope |
|---|---|---|
| `e0e5861` | `night-2-codex.md` | J0–J2 and K1–K3, wire and derivation projections |
| `b26f0d5` | `policy-check-codex.md` | Accounting and challenge transitions, joint conformance open |
| `d44dcc9` | `reuse/W3.1-dsym-reuse.md` | Symbolic libraries and port choices |
| `f380ce0` on `codex/w3.2` | `w3.2-acl2-spike.md`, `w4.9-opaque-model.md` | ACL2 V1 and generation-specific accounting |
| `965b86e` | `reuse/2026-12-13-w3.3-dylean-spike.md` | DyLean V1 comparison |
| `c5517ea` | `reuse/W8.1-vcvio-audit.md` | VCVio declarations and axiom audit |
| `67a5d5d` | `w1.8/2026-12-13-statement-typecheck.md`, `w1.8/witness-index.psv` | 178 case keys at `b7ae03c`. Reachability open. |

## W2.4 · Draft REUSE entry, 13 December 2026

**Decision for gap 10.** Reuse the per-role map. Offer only identifiers consistent with the configured credential profile. Check the returned algorithm and key curve. Verify each supported model and firmware in the intended client stack, including the separate CSK path. No device was tested here.

**Authenticator inventory.** [FIDO MDS](https://fidoalliance.org/metadata/) [BLOB](https://mds.fidoalliance.org/) 309, next update 2027-01-01, SHA-256 `8e70fff154924c541323a88f0140c9f48d404904564eb2457537c8262bfcaeb9`. Verified the RS256 signature, certificate chain and hostname. No revocation or deployment trust assessment. Of 557 entries, 384 declare `protocolFamily=fido2`. Count each entry once per [metadata algorithm](https://fidoalliance.org/specs/common-specs/fido-registry-v2.3-ps-20260105.html) regardless of certification or variant.

| Credential algorithm | `authenticationAlgorithms` | Matching reported GetInfo entries | Example |
|---|---|---|---|
| ES384 | `secp384r1_ecdsa_sha384_raw` · 83 | 83 with −35 | YubiKey 5 Series with NFC KVZR57. [Yubico](https://developers.yubico.com/WebAuthn/WebAuthn_Developer_Guide/Algorithms.html) lists ES384 from firmware 5.6. |
| ES512 | `secp521r1_ecdsa_sha512_raw` · 5 | 5 with −36 | ID-One Key and IDEMIA Cosmo FIDO R2 USB-C FIPS E. One of the five is a draft entry marked NOT_FIDO_CERTIFIED. |

All five also advertise ES384. For 117 FIDO2 entries the algorithm list in the recorded [CTAP GetInfo](https://fidoalliance.org/specs/fido-v2.3-ps-20260226/fido-client-to-authenticator-protocol-v2.3-ps-20260226.html#authenticatorGetInfo) is absent or empty. Metadata cannot establish installed market share or live interoperability.

**Identifier choice.** [IANA COSE](https://www.iana.org/assignments/cose/) marks −35 and −36 deprecated and registers ESP384 (−51) and ESP512 (−52). [WebAuthn Level 3](https://www.w3.org/TR/webauthn-3/#dom-publickeycredentialcreationoptions-pubkeycredparams) advises retaining −35 and −36 for compatibility in `pubKeyCredParams`. None of the recorded GetInfo lists advertised −51 or −52. Keep JOSE identifiers separate.

**Platform boundary.** [Apple Security](https://developer.apple.com/documentation/security/protecting-keys-with-the-secure-enclave) documents P-256 for Secure Enclave EC keys. General CryptoKit P-384 support does not demonstrate enclave storage. [Android KeyMint](https://android.googlesource.com/platform/hardware/interfaces/+/refs/heads/main/security/keymint/aidl/android/hardware/security/keymint/IKeyMintDevice.aidl#99) requires P-384 and P-521 in the TEE. The [StrongBox baseline](https://developer.android.com/privacy-and-security/keystore) specifies P-256 for ECDSA/ECDH. I found no evidence in these sources establishing a general Apple Secure Enclave or Google StrongBox P-384 rollout, or corresponding platform passkey support. Require device-specific key and operation evidence before changing those roles.
