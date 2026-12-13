"""Check projections from the new driver. No expected event is an input to it."""
from pathlib import Path
import csv
import hashlib
import json
import sys
from collections import Counter

if not __debug__:
    raise RuntimeError("run replay checks with assertions enabled")
root = Path(__file__).resolve().parents[3]
data, comparison, destination = map(Path, sys.argv[1:])
manifest = list(csv.DictReader((root / "report/w1.8/witness-index.psv").open(), delimiter="|"))
inputs = list(csv.reader(Path(__file__).with_name("inputs.psv").open(), delimiter="|"))
lean = {r["key"]: r for r in csv.DictReader(comparison.open(), delimiter="|")}
assert [r[0] for r in inputs] == [r["key"] for r in manifest]
assert len(lean) == 173 and len(inputs) == 178
variant_gap = {"auto":"automatic expiry lift absent from candidate",
               "down":"decreasing B differs from candidate budget",
               "other":"alternate registration policy outside candidate"}
# Only the kernel-audited modules may claim a conditional projection.
proofs = {
    "G2one/one": "wb-mode-executions",
    "G2two/opq": "wb-mode-executions",
    "G2unknown/one": "wb-mode-executions",
    "G2forbidden/one": "wb-mode-executions",
    "G5o/opq": "wb-limits",
    "G5free/opq": "wb-limits",
    "G5last/opq": "wb-limits",
    "G5unlock/opq": "wb-lift-executions",
    "G5cancel/opq": "wb-races",
    "G5finish/opq": "wb-races",
    "G7unlock/opq": "wb-lift-executions"
}
assert set(destination.with_name("targets").read_text().splitlines()) == set(proofs)
counts = Counter()
summary = []
for m, (key, variant, plan) in zip(manifest, inputs):
    g, mode, *axis = key.split("/")
    name = key.replace("/", "_") + ".jsonl"
    base = [key, variant, m["steps"], m["antecedent"], m["requested_projection"]]
    if variant != "joint":
        assert key not in lean and not (data / name).exists()
        summary.append(base + ["-", "-", "-", "-", "-", "-", "-", "open", variant_gap[variant.lower()], "-"])
        counts["variant"] += 1
        continue
    raw = (data / name).read_bytes()
    lines = raw.splitlines()
    assert json.loads(lines[0])["case"] == key
    rows = [json.loads(x)["internal"] for x in lines[1:]]
    diff = lean[key]
    assert len(rows) == int(diff["events"]) and not diff["differences"]
    def events(tag):
        return [r for r in rows if r["event"] == tag]
    def points(tag):
        return [r["id"] for r in events(tag)]
    def at(i):
        return [r for r in rows if r["at"] == i]
    checks = [r for r in events("TrustChecked") if r["fields"]["contract"] == "joint"]
    schedule = [s.split(",") for s in plan.split(";") if s]
    local = [i for i, s in enumerate(schedule, 1) if s[2] in ("unlock", "revoke")]
    assert 0 == int(diff["local_receipt_difference"])
    assert all(not any(r["event"] in ("RequestReceived", "ServerResponseSent") for r in at(i))
               for i in local)
    assert all(r["facts"]["otherStable"] and r["fields"]["ok"] for r in checks)
    # Count release events independently, per subject interval. Check each prefix
    # after charging and after settlement, including unlock without a reset.
    released = Counter()
    held = set()
    for r in rows:
        tag, f, ctx = r["event"], r["facts"], r["ctx"]
        if tag in ("AttemptReserved", "EvaluationReleased"):
            a = (ctx, r["fields"]["charge"])
            if tag == "AttemptReserved":
                assert a not in held
                held.add(a)
            else:
                assert a in held
                held.remove(a)
                released[ctx,f["interval"]] += 1
        if tag in ("AttemptReserved", "EvaluationReleased", "AttemptSettled", "BudgetReopened"):
            assert released[ctx,f["interval"]] <= f["charged"] <= min(4,2*(f["lifts"]+1))
    assert not held
    assert [(r["at"],r["fields"]["rx"]) for r in events("Dispatch")] == [
        (r["at"],r["fields"]["rx"]) for r in events("ServiceAccepted")]
    for r in events("Dispatch"):
        rx = r["fields"]["rx"]
        prior = [x for x in at(r["at"]) if x["fields"].get("rx") == rx and x["id"] < r["id"]]
        assert [x["event"] for x in prior] == ["EnvelopeChecked","SigVerified","ModeChecked","ReplayRecorded"]
        assert prior[2]["fields"]["allowed"] == prior[2]["fields"]["actual"]
    assert len({r["fields"]["rx"] for r in events("ServiceAccepted")}) == len(points("ServiceAccepted"))
    assert len({r["fields"]["entry"] for r in events("ResponseAcceptedAndConsumed")}) == len(points("ResponseAcceptedAndConsumed"))
    reasons = []
    code = "conditional"
    ev = []
    theorem = "wb-reachable-prefix,wb-next-policy"
    if mode in ("platform", "managed"):
        reasons.append("23 profile and provider evidence open")
        code = "open"
    if "error" in axis or g == "G3err":
        reasons.append("protected error encoding open")
        code = "open"
    if g.startswith("G1"):
        ev = points("Dispatch")
        assert len(ev) == (3 if g == "G1a" else 1)
        assert events("SessionCreated")[0]["id"] < ev[0]
        if g == "G1a":
            target = [r for r in events("Dispatch") if r["fields"]["handler"] == "PRIVATE"]
            ev = [r["id"] for r in target]
            assert [r["at"] for r in target] == [5,6]
            assert [r["fields"]["q"] for r in events("ServiceAccepted") if r["at"] >= 5] == [5,3]
            if mode == "opq":
                theorem += ",wb-reverse"
        if g == "G1effect":
            ev = []
            reasons.append("no external effect contract transition")
            code = "open"
        reasons.append("map dispatch to eligible acceptance and supply scoped origin or factor contracts")
    elif g.startswith("G2") or g == "G9reject":
        theorem += ",j-dispatch"
        if g in ("G2one","G2two"):
            ev = points("Dispatch")
            assert len(ev) == 1
            assert events("Dispatch")[0]["fields"]["handler"] == ("PUBLIC" if g == "G2one" else "PRIVATE")
        else:
            ev = points("RequestReceived")
            assert len(ev) == 1 and not points("Dispatch") and not points("ServiceAccepted")
            expected = {"G2unknown":"unknown","G2forbidden":"wrong-mode","G9reject":"protection"}
            assert events("Rejected")[0]["reason"] == expected[g]
            if g == "G9reject":
                suite, = events("SuiteChecked")
                assert suite["fields"] == dict(rx=ev[0],version=1,role="CSK",actual="WRONG",required="ES256",ok=False)
                assert suite["id"] < points("Rejected")[0]
                ev += [suite["id"],points("Rejected")[0]]
                theorem += ",wb-mode-executions"
                reasons.append("observed CX signer mismatch, missing full role and completion adapter")
                code = "open"
        reasons.append("fixed symbolic mode map and verified channel")
    elif g.startswith("G3"):
        code = "open"
        if key.endswith(("/left","/right")):
            theorem += ",wb-two-worlds"
            idx = 1 if mode == "one" else 3
            ev = [r["id"] for r in at(idx) if r["event"] ==
                  ("ServerResponseSent" if "response" in axis or g == "G3err" else "ClientSend")]
            assert len(ev) == 1
            mate = key.rsplit("/",1)[0] + ("/left" if axis[-1]=="right" else "/right")
            assert lines[1:] == (data / (mate.replace("/","_")+".jsonl")).read_bytes().splitlines()[1:]
            reasons.append("two projected worlds only; TestBound and full adversary frame open")
            if g in ("G3policy","G3revoke"):
                assert points("SessionEnded") and points("Erase")
                ev += points("SessionEnded")
        else:
            ev = points("SessionCreated") if g == "G3key" else points(
                "ServerResponseSent" if "response" in axis else "ClientSend")[-1:]
            reasons.append("eligible-prefix deduction and key inventory open")
            if g.startswith("G3later"):
                reasons.append("two-endpoint erase and later disclosure missing")
                ev = []
    elif g.startswith("G4"):
        if g == "G4transport":
            ev = points("TrustChecked")
            assert not points("ResponseReceived") and not points("ResponseAcceptedAndConsumed")
            theorem = "rw-transport,wb-local-transport"
            reasons.append("legacy local response machine outside Joint")
            code = "open"
        elif g == "G4expired":
            ev = points("ResponseReceived")[-1:]
            assert events("Rejected")[-1]["fields"]["rx"] == ev[0]
            assert not any(r["fields"]["rx"] == ev[0] for r in events("ResponseAcceptedAndConsumed"))
            reasons.append("local pending deadline and independent client clock")
        else:
            ev = points("ResponseAcceptedAndConsumed")[-1:]
            assert ev and points("ServerResponseSent")[-1] < ev[0]
            reasons.append("pending identity checked; full response binding and origin link open")
            if g == "G4update":
                reasons.append("final client erasure not projected")
                code = "open"
    elif g.startswith("G5") or g == "G7unlock":
        if g in ("G5token","G5expired","G5f"):
            ev = points({"G5token":"TokenAuthorized","G5expired":"ChallengeInvalidated",
                         "G5f":"AssertionAccepted"}[g])
            reasons.append("A8 local checks and token entitlement not generated")
        else:
            def triple(r):
                return tuple(r["facts"][k] for k in ("interval","charged","lifts"))
            ev = points("EvaluationReleased")
            assert ev
            if g in ("G5o","G5p"):
                assert [triple(checks[i-1]) for i in (6,7,9)] == [(0,3,1),(1,0,0),(1,1,0)]
                if g == "G5p":
                    code = 'open'
                    reasons.append("no computational reduction or kernel cap theorem")
            elif g == "G5free":
                assert triple(checks[-1]) == (0,1,0) and not checks[-1]["facts"]["busy"]
                ev = points("AttemptSettled")
            elif g in ("G7unlock","G5unlock"):
                ev = points("AdminUnlock")
                assert len(ev)==1 and triple(checks[-1]) == (0,2,1) and checks[-1]["facts"]["sameRecord"]
            elif g in ("G5last","G5block"):
                assert triple(checks[-2]) == (0,4,1)
                assert triple(checks[-1]) == ((1,0,0) if g=="G5last" else (0,4,1))
                if g == "G5block":
                    assert points("Block")
                ev = points("AttemptSettled")[-1:]
            elif g in ("G5finish","G5cancel"):
                assert triple(checks[-1]) == ((1,0,0) if g=="G5finish" else (0,2,1))
                assert bool(points("AdminUnlock")) == (g=="G5cancel")
                assert bool(points("Rejected")) == (g=="G5cancel")
                ev = [checks[2]["id"],checks[-1]["id"]]
                theorem += ",wb-races,W510b." + ("cancelFirst" if g=="G5cancel" else "finishFirst")
            if g in ("G5o","G5free","G5block","G5last"):
                theorem += ",wb-limits"
            reasons.append("candidate budget and settlement; external authorization and timing")
    elif g.startswith("G6"):
        ev = points("DBLeak")
        assert len(ev)==1 and len(points("DepwdOp")) == (2 if g=="G6b" else 0)
        code = "open"
        theorem = "w17-"+g.lower()
        reasons.append("device projection separate; joint key binding and both profile inventories missing")
    elif g.startswith("G7") or g.startswith("G8"):
        theorem += ",wb-no-rollback"
        if g.startswith("G8"):
            assert {r["ctx"] for r in events("ResponseAcceptedAndConsumed")} == {"c0","c1"}
            reasons.append("scoped rows only; complete configured key lookup log open")
        if g == "G8a":
            ev = points("ResponseAcceptedAndConsumed")
        elif g.endswith("revoke"):
            ev = points("ClientRevoked")
            assert len(ev)==1 and points("SessionEnded")
        elif g.endswith("displace"):
            ev = points("SessionEnded")
            assert ev and events("SessionCreated")[-1]["id"] > ev[-1]
            assert checks[-1]["facts"]["sameRecord"]
        elif g == "G7fail":
            ev = points("ChangeClosed")
            assert not points("GenerationChange") and checks[-1]["facts"]["sameRecord"]
        else:
            ev = points("GenerationChange")
            assert len(ev)==1 and checks[-1]["facts"]["generation"] == checks[-1]["facts"]["beforeGeneration"] + 1
            if g == "G7recover":
                assert points("Block")[0] < ev[0]
        reasons.append("symbolic authorities and scoped writes; complete adapter evidence open")
    else:
        ev = points("ServiceAccepted")[-1:]
        if g == "G9factor":
            ev = points("GenerationChange") + points("FactorCompleted") + ev
            assert len(ev) == 3 and ev == sorted(ev)
        assert g in ("G9factor","G9envelope")
        code = "open"
        reasons.append("fixed channel only; selected U and complete independently observed roles missing")
    assert ev or code == "open", key
    if int(diff["unmodeled"]):
        code = "open"
        reasons.append("continuity barrier including suffix=" + diff["unmodeled"])
    if diff["native_sequence_gaps"]:
        code = "open"
        reasons.append("native Joint event sequence differs at " + diff["native_sequence_gaps"])
    if key in proofs:
        assert int(diff["matched"]) > 0 and not int(diff["unmodeled"])
        theorem = ",".join(dict.fromkeys([*theorem.split(","), proofs[key],
                                         "WB_" + key.replace("/", "_") + ".evidence"]))
        if g.startswith("G5") and g != "G5unlock":
            reasons.append("allPrefixes on charge projection, transition outcomes checked separately by ACL2")
    elif code == "conditional":
        code = "open"
        reasons.append("no audited W1.9 branch theorem on this export")
    counts[code] += 1
    summary.append(base + [",".join(map(str,ev)) or "-", str(len(rows)), ",".join(
        str(r["at"])+":"+r["facts"]["operation"] for r in checks) or "-",
        diff["matched"],diff["session_refs"],diff["local_receipt_difference"],theorem,code,
        ". ".join(reasons).replace("; ",", "),hashlib.sha256(raw).hexdigest()])
with destination.open("w") as out:
    table = csv.writer(out, delimiter="|", lineterminator="\n")
    table.writerow("key variant steps antecedent requested_projection evidence_ids events commit_tags joint_matches session_refs admin_difference applicable_evidence slice_status limits sha256".split())
    table.writerows(summary)
print(len(summary),dict(counts))
