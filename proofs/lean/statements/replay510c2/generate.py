"""Generate typed W1.9 projections from freshly compared ACL2 exports."""
from pathlib import Path
import json

here = Path(__file__).resolve().parent
def bit(b):
    assert b in ("0","1")
    return "true" if b == "1" else "false"

def count(x):
    return "⟨⟨%s⟩,%s,%s⟩" % tuple(x[:3])

def emit(key, variant):
    stem = key.replace("/", "_")
    lines = (here / "data" / (stem + ".psv")).read_text().splitlines()
    folder = here.parent / "replay510/data" if variant == "joint" else here / "variants"
    case, *raw = map(json.loads, (folder / (stem + ".jsonl")).read_text().splitlines())
    assert case["case"] == key
    events = [e["internal"] for e in raw]
    assert [r["id"] for r in events] == list(range(1, len(events)+1))
    assert {r["at"] for r in events} == set(range(1, len(lines)+1))
    log, history, charges = [], [], {}
    prior = None
    for i, line in enumerate(lines,1):
        x = line.split("|")
        assert len(x)==60 and x[0]==str(i) and x[1:3]==["c0","client0"]
        assert x[9:15]==["1","1","1","1","0","0"]
        assert x[17:21]==["1"]*4 and x[46:48]==["1","1"]
        pre, post = x[29:36], x[36:43]
        if prior is not None:
            assert pre == prior
        prior = post
        op, serial, now, tag = x[4], x[5], x[7], x[8]
        fid_case = x[3]=="fido2"
        rows = [r for r in events if r["at"]==i]
        checks = [r for r in rows if r["event"]=="TrustChecked" and
                  r["fields"]["contract"] in ("joint","provider")]
        assert len(checks)==1
        facts = checks[0]["facts"]
        assert [facts[k] for k in ("interval","charged","lifts","short","epoch")] == list(map(int,post[:5]))
        assert facts["busy"] == (post[5]!="0") and facts["now"] == int(now)
        if variant != "joint":
            assert facts["operation"].lower() == op
            assert facts["class"].lower() == ("refused" if tag=="nil" else tag)
            assert all(y["event"]!="ServiceAccepted" for y in rows)
            assert facts["expires"] == int(x[56])
            assert facts["released"] == (x[51]=="1" and x[50]!="login")
            assert facts["verified"] == (x[54]=="1")
        if not fid_case:
            active, used = x[10], ("0" if x[51]=="0" else x[10] if x[52]=="1" else "2")
            ref = serial if serial.isdigit() else "0"
            log.append(f"⟨{i},{count(pre)},{count(post)},{active},{used},{bit(x[51])},{ref},{bit(x[53])},{bit(x[54])}⟩")
        effects = []
        for r in rows:
            a, eid, e = r["fields"], r["id"], r["event"]
            if e=="AttemptReserved":
                assert x[53]=="1" and str(a["charge"])==serial and serial not in charges
                src = ".registration" if x[50]=="charged" else ".login"
                charges[serial] = f"⟨subj,⟨{pre[0]}⟩,⟨{serial}⟩,{src},⟨{used}⟩,⟨{serial}⟩,some ⟨{pre[4]}⟩,⟨{x[49]}⟩⟩"
                val = f"{charges[serial]} {count(pre)} {count(post)}"
            elif e=="EvaluationReleased":
                assert x[51]=="1" and str(a["charge"])==serial
                # One ideal output per committed reservation, named by its occurrence.
                val = f"{charges[serial]} ⟨{eid}⟩"
            elif e=="AttemptSettled":
                result = {"registration":"(.other 1)","expiry":".expiry","cancel":".cancel","success":".success"}[a["outcome"]]
                assert str(a["charge"])==serial
                val = f"{charges[serial]} {result} {count(pre)} {count(post)}"
            elif e=="IndependentEvaluation":
                assert x[51:55]==["1","0","0","1"] and a["run"]==int(serial)
                val = f"subj.slot ⟨{serial}⟩ ⟨{used}⟩ .registration"
            elif e=="FactorCompleted" and not fid_case:
                assert x[48]=="1" and a["run"]==int(serial)
                val = f"subj ⟨{serial}⟩ ⟨{a['task']}⟩ ⟨{a['transcript']}⟩"
            elif e=="BudgetReopened":
                reason = {"admin":1,"auto":2}[a["cause"]]
                val = f"subj ⟨{reason}⟩ {count(pre)} {count(post)}"
            elif e=="Lock":
                until = f"(some ⟨{a['until']}⟩)" if a["until"] is not None else "none"
                val = f"subj ⟨{a['lock']}⟩ {until}"
            elif e=="LockExpired":
                assert 0 < int(x[55]) <= int(now) and x[56]=="0"
                val = f"subj ⟨{a['lock']}⟩ ⟨{now}⟩"
            elif e=="AdminUnlock":
                assert x[21]=="1"
                val = f"subj ⟨{a['lock']}⟩ ⟨{a['authorization']}⟩"
            elif e=="Block":
                assert post[6]=="1"
                val = "subj ⟨1⟩"
            elif e=="ChallengeIssued":
                assert x[58]=="1" and int(x[49])==a["expires"]
                val = f"fid ⟨{a['run']}⟩ ⟨{a['challenge']}⟩ ⟨{a['token']}⟩ ⟨{a['expires']}⟩"
            elif e=="AssertionAccepted":
                assert a["up"] and a["uv"] and x[43]==x[45]=="1"
                val = "⟨%d⟩ fid ⟨%d⟩ ⟨%d⟩ ⟨%d⟩ ⟨%d⟩ ⟨%d⟩ true true" % tuple(
                    a[k] for k in ("rx","run","challenge","credential","origin","rp"))
            elif e=="ChallengeInvalidated":
                assert a["reason"]=="expiry" and x[57:]==["1","0","1"]
                val = f"⟨{a['challenge']}⟩ ⟨1⟩"
            elif e=="Rejected" and r["actor"]=="server" and a["rx"] is not None:
                val = f"⟨{a['rx']}⟩ ⟨1⟩ ⟨1⟩"
            else:
                continue
            if fid_case:
                log.append(f"⟨{eid},{now},{bit(x[57])},{bit(x[45])},{bit(x[48])},{bit(x[59])}⟩")
            effects.append(e)
            history.append(f"⟨⟨{i}⟩,⟨{eid}⟩,.{e} {val}⟩")
        assert ("EvaluationReleased" in effects) == (x[51:53]==["1","1"])
        assert ("IndependentEvaluation" in effects) == (x[54]=="1")
        assert ("FactorCompleted" in effects) == (tag in ("open","decline"))
        assert ("BudgetReopened" in effects) == (tag in ("unlock","reopen-auto"))
        assert ("AssertionAccepted" in effects) == (tag=="f-open")
        assert ("ChallengeInvalidated" in effects) == (tag=="f-expire")
    assert history and log
    print(f"namespace {stem}")
    print("def writes : List", "Receipt" if fid_case else "Write", ":= [\n  "+",\n  ".join(log)+"]")
    print("def events : History := ⟨[\n  "+",\n  ".join(history)+"]⟩")
    if fid_case:
        print("theorem server (ext : PolicyFacts) : Challenges (web ext writes) events fid :=\n  challenge ext writes events (by decide +kernel)")
        name="server"
    else:
        bound = "(fun i => if i = 0 then 2 else 1)" if variant=="DOWN" else "(Policy.nk Policy.experimentLimits)"
        auto = "true" if variant=="AUTO" else "false"
        print(f"theorem ledger (ext : PolicyFacts) : accounting (policy ext writes {bound} {auto}) events :=\n  account ext writes {bound} {auto} events (by decide +kernel)")
        name="ledger"
    print(f"#print axioms {name}\nend {stem}\n")

print("""import replay510c2.G5
-- Generated from the certified stage by generate.py.
namespace C2
open Statements Statements.G5
set_option maxHeartbeats 5000000
set_option maxRecDepth 8192
""")
for line in (here.parent / "replay510/inputs.psv").read_text().splitlines():
    k, v, _ = line.split("|")
    if k.startswith("G5"):
        emit(k,v)
print("""-- Experiment inputs only, assuming the successful completion is authorized.
theorem inputs : (activeAfter G5p_opq.events subj ⟨9⟩).val + 1 = 2 ∧
    h G5p_opq.events subj ⟨0⟩ = 1 ∧ h G5p_opq.events subj ⟨1⟩ = 0 ∧
    r G5p_opq.events subj ⟨0⟩ = 3 ∧ r G5p_opq.events subj ⟨1⟩ = 1 ∧
    2 * Q (Policy.nk Policy.experimentLimits) 1 = 8 ∧
    Q (fun i => if i = 0 then 2 else 1) 1 = 2 := by decide +kernel
#print axioms C2.inputs
end C2""")
