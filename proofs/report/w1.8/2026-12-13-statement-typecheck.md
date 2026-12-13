# W1.8 · Statement interface and witness review

13 December 2026 · Draft for Peter · All line references are to `b7ae03c:proofs/GOALS.md`.

## Issues for W1.9, in review order

**The event vocabulary elaborates. Several goals need information outside that vocabulary.** No W1.3 constructor arity error or undefined W1.7 step name was found. The following readings keep the statement checks possible while leaving the source unchanged.

| GOALS lines | Issue | Reading used and decision needed |
|---|---|---|
| 817, 821, 835–838, 937–939 | W1.7 calls for model-generated events, all-prefix conclusions and joint conformance. W1.8 is limited to types and statements. Hand-entered observations cannot establish reachable protocol runs. | Check concrete antecedents and declared projections here. Keep model reachability open for every key. Require the W5.10 drivers to generate events independently, show state and verdicts and validate the joint instance. |
| 580–582, 605–617, 684–690, 700 | `ClientSend(i,q)`, `ServiceAccepted(j,q)` and `Dispatch(j,r,c,handler)` have different apparent arities from the payloads. The leading index is commit metadata. A request has an optional session and an extra iat. | Use occurrence IDs separately from indices, project suppressed fields and require session presence in the G1 result. Preserve exact signing input. Require receiver-side interpretation, hash and signature evidence separately. A verified signature alone supplies no emission. |
| 182–188, 613–616, 690, 846, 902 | Replay insertion and acceptance can share a commit. No internal order or explicit insertion ticket identifies the particular execution. The optional effect fixture asks for exactly one commit, stronger than at most once. | Permit a common index with receipt linkage, require uniqueness during retention and disallow repeated use of the same authenticated input. A2 must justify the internal ordering and retention. Use a separate conditional at-most-once effect statement and a positive effect witness. |
| 603, 609–614, 698–704, 849–850, 939 | Dispatch has no server, type, mode or version. ModeChecked has an optional set. An absent service, an absent policy map, and an empty set are different inputs. The independent absent-map control has no manifest key. | Use a receiver and trusted configuration at decision time. Enforce a unique interpretation and a positive lookup for both dispatch and acceptance. Keep the extra absent-map control outside the 178 keys. |
| 590–591, 617, 743–749, 862–864, 904 | Quantifying over an already eligible pending record would hide an acceptance with no pending record. A transport error and a local timeout have no W1.3 payload. A delayed response has no signed service type or historical request ID. | Quantify over actual consumptions first. Require one eligible entry and one consumption. Carry loss and timeout as local observations. Separate signed-content origin from full request binding. The latter requires an authenticated binding or justified uniqueness across delayed deliveries. Protected errors remain conditional on L739. |
| 609–611, 623–625, 628, 636, 799–811 | SessionCreated, GenerationChange and KE3Checked have no receipt reference. SuiteChecked does not identify the resolved key, agreement partner, point-validation result or complete header. ConfigBound has no function selecting applicable roles. | Use independent decision-to-receipt, context, causal state and suite projections. G9 treats a successful envelope check as in scope. Decide whether this is intended when a later inner check fails. |
| 623, 633–636, 781–791 | No separate installation observation or validated-record link establishes exact installation correspondence. RegistrationVerified carries a key but no record ID. GenerationChange carries a record ID but no key. The FIDO2 installation condition is under the failure heading. | Use independent installation, authority and key-to-record projections. Apply the verification condition to successful installations. Applying it to every cancelled attempt would exclude early cancellation. Preserve the final-response allowance without assuming delivery (L245–246, 282). |
| 357–367, 627–632, 642, 755–765, 926 | LocalUV and TokenAuthorized do not name a supporting assertion. ChallengeInvalidated has no server timestamp. The release count needs a result identity across retransmissions and a charging interval across settlement. | Require scope, clock and binding adapters. Count distinct (charge, output) pairs by charging interval. PI-F1 and A8 remain distinct. The numerical sample uses only the A8 retry limit. |
| 346–353, 757–761, 914–925 | Reading B(H) as the cap for every policy fails on DOWN. Counting ordinary closure as an unlock changes h. H and J are experiment inputs, not policy limits. | Use the maximum over 0 through H. DOWN has Q(1) = 2 while B(1) = 1. Use P1–P4 provisionally. The checked probability statement uses one subject’s bound and the fixed no-crossing branch. A crossing term or varying per-interval caps needs a separate extension. |
| 655–660, 710–737, 769–777, 908–910, 930 | A proof reference alone does not grant knowledge. Setup, aliases, authorized outputs, later state retention and admissible queries cannot be reconstructed from TestSelected, TestBound or DBLeak. | Keep an independent allowed disclosure function, actual observation projection, exposure schedule, support and scoped device contract. The two-bit fixtures use fixed public shape. Post-erasure profiles, protected errors and shared-CAK separation remain conditional. |
| 829–838, 881–894, 931–933 | G9factor starts with ENROL despite an active initial credential by default. G7recover needs blocked state although the top-level step list omits BLOCK. U does not assign every derivation profile. G9reject has no U axis. | Use the empty-target exception for ENROL, a blocked predecessor projection for recovery and a symbolic profile for mismatch. The path to a blocked predecessor and profile feasibility remain open. |
| 582, 590, 593, 630–635 | The response field `class` needs Lean escaping. ChallengeIssued makes Token mandatory while the adjacent text limits authenticator tokens to supporting profiles. | Preserve every field and its arity. Treat the challenge token separately from optional authenticator-local authority. Confirm whether these should have distinct sorts. |

**No branch was shown logically impossible at the statement level.** The controls that depend on local disposition need the extra inputs above. An arbitrary policy can refuse progress. No universal existence claim follows from a positive fixture.

## What elaborated

The [Lake project](../../lean/statements) is at local commit `93e30ff0b19376c78402a3374032e926c54e2e16` on `codex/w1.8`, based on `bc958ad`. Lean 4.36.0 uses core and Std only. The package manifest has no dependencies. The pinned GOALS file has SHA-256 `9acf50ff1b50d77b9fd5d4cc4584dd6574ee0b14cd687015f5d31e6344002cd4`.

- **Base** gives distinct identifier types, ten W1.3 records, 62 payload constructors, and a finite trace parameterized by event type and ordering. The observation wrapper keeps occurrence and index distinct. Well-formed histories require unique IDs and chronological commit order, allowing simultaneous events. Set presentations use lists with membership semantics. The adapter must supply canonical presentations where structural equality of a record containing a set is used. Service-map entries must be unambiguous in the trusted configuration.
- **Claims** fixes a setup and quantifies over conforming policies, admissible adversaries and all admitted finite histories. Experiments are quantified separately. The setup supplies the enabled variant, authenticated configuration, bound, trust, hidden state and observation projections. A future adapter must justify them without filtering on the proposed conclusion.
- **Transport** states injective G1a, independent G1b server evidence, optional effect uniqueness, G2, G4a and both G4b readings. **Privacy** states G3s, G3p with G3f schedules, G6a coverage inclusion and G6b. **G5** states G5o, G5p, G5f and multi-window composition. **Change** states G7a/b and optional lifecycle effects, G8a/b, G9 and the invalid-receipt branch. These are propositions. The proofs concern the interface and example inputs.
- **Policy** separates the core, OPAQUE, FIDO2, optional unlock, revocation and displacement layers. G3 alone adds Confidential. For positive N and K, the arithmetic proofs establish positivity, monotonicity and the ceiling of `min K (N × (h + 1))`. The recommended instance selects N = 2, K = 4, both mechanisms and all optional layers, with administrative reopening. The combined theorem takes layer hypotheses explicitly. AUTO, DOWN and OTHER are distinct fixtures.

### Remaining policy evidence, L288–442 and L937

| Clause | Evidence still needed for a joint implementation |
|---|---|
| PI-1 | Protected bindings and rechecks at the actual decision |
| PI-5 | Stable generations and no reactivation after replacement |
| PI-6 | Atomic decisions and separation of independent effects on refusal |
| PI-7 | Permanent termination and server-side erasure |
| PI-2 | Installed-key coverage and an applicable charge before every release |
| PI-3 | No refund and one new interval per successful completion |
| PI-4 | Accurate cumulative counts and a valid bound after concurrent changes |
| PI-F1 | Challenge entropy, live binding, expiry and irreversible consumption |
| PI-O1 | Unlock authority or due expiry, protected state and one reopening |
| PI-O2 | Full registration invalidation and preservation of unaffected registrations |
| PI-O3 | Authorized atomic displacement and no transfer, including refusal behavior |
| PI-8 | Observer-specific disclosures, retained state and future visible effects |

## Witness coverage

The [per-key index](witness-index.psv) records each source line, expanded key, step list, antecedent, requested projection, observation counts, structural checks, audited evidence name and open model status. A plus sign separates multiple projections for one key. The 178 keys select 200 finite projections containing 2,254 observations in total, counting repeated fixtures. Mechanism profiles can share a projection when the goal cannot observe the key store. Every selected history has unique IDs, ordered commits and resolved references with the applicable target event sort. TestBound names the actual emission. The step dictionary is checked independently of the expected verdict.

| Draft lines | Keys | Kernel checks on concrete inputs |
|---|---:|---|
| 844–846 · G1 | 7 | Two distinct eligible acceptances with reverse completion order, intervening client activity, two earlier sends, single-session evidence and optional effect occurrence |
| 847–850 · G2 | 6 | Both permitted modes with independent lookups, rejected unknown and forbidden inputs and the extra absent-map control |
| 851–859 · G3 | 55 | Three established keys, eight CEKs, eight private data, sixteen paired ordinary worlds, eight protected-error worlds, eight later disclosures and four terminal-policy cases |
| 860–864 · G4 | 24 | Both response classes, pending and origin inputs, final update response and both erasures, loss and actual delayed delivery after local timeout |
| 865–878 · G5 | 19 | Prefix accounting, both unlock modes, final reservation and ordering controls, three registration-source branches, both authenticator profiles with direct, token and expiry cases |
| 879–880 · G6 | 2 | Empty prior entitlement at passive disclosure and two scoped distinct outputs across the snapshot, deduplicated across aliases |
| 881–887 · G7 | 25 | Nine commits, nine failures and seven optional lifecycle inputs with predecessor, registration and terminal projections |
| 888–891 · G8 | 17 | Eight paired contexts and nine scoped changes with seven protected state families |
| 892–894 · G9 | 23 | Sixteen envelope keys in both directions, six factor keys with registration and authentication projections, and a rejected mismatch |

G3’s fixed-shape fixture checks direct observation at the relevant prefixes. The game examples have inhabited supports. A point-mass example does not validate a cryptographic probability law. G5’s finite rational example uses a uniform law of size 16, H = 1 and J = 2. Q = 4 gives cap 8 and expected mass 1/2. The A8 example allows three local attempts. G6 uses a separate abstract device provider. No computational reduction, implementation reachability, model deduction closure, full protocol verdict or joint policy conformance was proved.

## Reproduction and axiom audit

On 9950, a clean build in tmux with five Lean threads under the 16 GiB cap took 9.52 seconds across 24 Lake jobs. GNU time reported a maximum RSS of 2,026,960 KiB. A second build from a clean archive of the source commit reproduced the audit and listing byte for byte.

```sh
cd proofs/lean/statements
export LEAN_NUM_THREADS=5
~/.local/bin/capped 16 lake build
~/.local/bin/capped 16 lake env lean Audit.lean
~/.local/bin/capped 16 lake env lean --run ListCases.lean
```

The audit prints dependencies for all 66 named theorems plus 27 statement and policy definitions. Of the 93 results, 14 require no axioms, 58 require only `propext`, six use `propext` and `Quot.sound`, and 15 use those two plus `Classical.choice`. No extra axiom or native decision procedure was used. ListCases is a reporting executable. The key checks themselves are kernel proofs.

The first 51 output lines match GOALS L844–894 byte for byte. An independent comparison checked the field names, order and types of all ten records and 62 payloads, and re-expanded the 178 keys in order. Receipts under `~/receipts/w18-codex/` include `verify.log`, `validate.py`, `axioms.log` (SHA-256 `de25e36bd960117197e311e7a9b2165ab8988aad05a67292d8c0ba768cb11008`) and `list.log` (SHA-256 `1ccec35532093672dd061fcf8a6eb266b8b70d61403ed91d757d74893666d108`).
