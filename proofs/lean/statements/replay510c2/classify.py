"""Preserve the complete W5.10b inventory. Only C2 evidence changes."""
from pathlib import Path
import collections, hashlib, json, sys

base = Path(__file__).parent
proofs = base.parents[2]
original = proofs / "report/symbolic/2026-12-13-w510b.psv"
lines = original.read_text().splitlines()
keys = [v.split("|")[0] for v in lines[1:]]
assert len(set(keys)) == len(keys) == 178
assert keys == [v.split("|")[0] for v in (base.parent / "replay510/inputs.psv").read_text().splitlines()]
work = Path(sys.argv[1])
audit = (work / "axioms.log").read_text()
g7 = (work / "G7Cases.log").read_text().splitlines()
extra = (work / "variants.psv").read_text().splitlines()
assert [line for line in g7 if line.endswith("|matched")] == [k+"|matched" for k in keys if k.startswith("G7")]
assert len(extra) == 5
sha = lambda p: hashlib.sha256(p.read_bytes()).hexdigest()
print(lines[0]+"|previous_status|c2_steps|c2_predicate|c2_observations_sha256")
counts = collections.Counter()
steps = events = 0
for line in lines[1:]:
    f = line.split("|")
    k, v = f[:2]
    goal, factor, *branch = k.split("/")
    if not k.startswith(("G5","G7")):
        print(line+"|"+f[12]+"|-|-|-")
        continue
    stem = k.replace("/","_")
    history = ((base.parent / "replay510/data") if v=="joint" else (base / "variants")) / (stem+".jsonl")
    log = base / "data" / (stem+".psv")
    rows = [s.split("|") for s in log.read_text().splitlines()]
    assert all(len(s)==(60 if k.startswith("G5") else 50) for s in rows)
    assert [int(r[0]) for r in rows] == list(range(1,1+len(rows)))
    traces = [json.loads(e)["internal"] for e in history.read_text().splitlines()[1:]]
    assert {e["at"] for e in traces} == set(range(1,len(rows)+1))
    steps += len(rows)
    events += len(traces)
    old = f[12]
    if v=="joint":
        assert f[14]==sha(history) and int(f[6])==len(traces)
    else:
        assert f"{k}|{len(traces)}|{len(rows)}" in extra
        focus = {"AUTO":["LockExpired","BudgetReopened"],"DOWN":["TrustChecked"],
            "OTHER":["IndependentEvaluation","EvaluationReleased","Rejected"]}
        f[5] = ",".join(str(e["id"]) for e in traces if e["event"] in focus[v] and
                        (v!="DOWN" or e["at"]==len(rows)))
        assert f[5]
        f[6:9] = [str(len(traces)),",".join(r[0]+":"+r[8].upper() for r in rows),str(len(rows))]
        f[9:11] = ["0","0"]
        f[14] = sha(history)
    status = "conditional"
    evidence = ["c2-faithful","c2-common-snapshots","c2-write-and-provider","c2-checked-authorities"] if v=="joint" else ["c2-alt-full-state","v-export-generated"]
    if goal.startswith("G5"):
        decl = "C2."+stem+(".ledger" if factor=="opq" else ".server")
        assert "'"+decl+"'" in audit
        evidence.append(decl)
        if factor=="opq":
            prop = "G5.accounting"
            reason = "Symbolic releases and trusted clock. Concrete handler transfer needs matching decisions."
            if v=="joint":
                evidence += ["c2-paid-prefix","c2-measure"]
            if goal=="G5p":
                evidence.append("C2.inputs")
                prop += " + G5p inputs only"
                status = "open"
                reason = "computational extension, deferred; experiment inputs checked"
            elif v=="AUTO":
                evidence.append("v-auto-joint")
                reason="Expiry-only example under A5 and delivery of the timer. No deployment choice."
            elif v=="DOWN":
                evidence.append("v-down-joint")
                reason="Local authenticated administrative proposal. Decreasing budget veto, no network request for this action."
            elif v=="OTHER":
                evidence.append({"charged":"v-other-charged-joint","independent":"v-other-independent-conformance",
                                 "refused":"v-other-refusal-conformance"}[branch[0]])
                reason={"charged":"Symbolic installed-key charge with last attempt reserved for login. No byte route.",
                        "independent":"Distinct symbolic key and provider statement. Actual independence requires the provider contract.",
                        "refused":"Authenticated receipt, replay insertion and refusal without output. No backend route."}[branch[0]]
        else:
            status = "open"
            prop = "G5.Challenges"
            reason = {"G5token":"Issue only. No TokenAuthorized or local attempt linked to this token.",
                      "G5expired":"Expiry and permanent challenge retirement checked. No deployed authenticator validation.",
                      "G5f":"No AssertionIssued or LocalUV observation, method, window or A8 counter."}[goal]
    else:
        assert "'Replay510c2.G7.replayProof'" in audit
        evidence += ["Replay510c2.G7.replayProof","Replay510c2.G7.observedTrigger"]
        if goal=="G7fail":
            prop="W789.G7b"
            reason="Cancelled "+branch[0]+" change. Record equality and independent effects are symbolic."
        elif goal in ("G7unlock","G7revoke","G7displace"):
            prop="W789.G7optional"
            reason={"G7unlock":"A3 admin authorization and logical record equality.",
                    "G7revoke":"Registration-wide revoke. Finite trace stutters after its last decision.",
                    "G7displace":"Typed admission from checked replacement, receipt and retirement. No physical erasure claim."}[goal]
            if goal=="G7displace": evidence.append("c2-life-displacement-matches")
        else:
            status="open"
            prop="G7a CommitProjection only"
            reason={"G7first":"Missing typed single-use OOB and first registration exchanges.",
                    "G7recover":"Blocked predecessor checked. Missing typed recovery grant and exchanges.",
                    "G7update":"Missing complete task binding, protected final reply and loss disposition."}[goal]
            reason += (" Run binding checked, 18b continuation and provider link open." if factor=="opq" else
                       " No typed registration challenge and verification pair.")
            if goal=="G7recover" and factor!="opq": evidence.append("c2-life-block-matches")
    if factor!="opq":
        status="open"
        reason += " Profile 23 unresolved. Symbolic "+factor+" label only."
    f[11] = ",".join(([f[11]] if f[11]!="-" else [])+evidence)
    f[12:14] = [status, reason]
    counts[goal[:2],status] += 1
    print("|".join(f+[old,str(len(rows)),prop,sha(log)]))
assert steps == 176 and sum(counts.values())==44
assert counts == {("G5","conditional"):12, ("G5","open"):7, ("G7","conditional"):6, ("G7","open"):19}
print(steps,"decisions",events,"events",dict(counts),file=sys.stderr)
