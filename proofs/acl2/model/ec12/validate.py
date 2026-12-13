#!/usr/bin/env python3
"""Check Trace 1.2 JSONL structure, coverage keys and SHA-256 independent of ACL2."""
from pathlib import Path
import base64, csv, hashlib, json, re, sys
from jsonschema import Draft7Validator

if not __debug__:
    raise SystemExit("Run with assertions enabled")

proofs = Path(__file__).resolve().parents[3]
report = proofs / "report" / "event-coverage-1.2"
traces = report / "traces"
schema = json.loads((proofs / "TRACE-SCHEMA-1.2.json").read_text())
Draft7Validator.check_schema(schema)
validator = Draft7Validator(schema)
fields = schema["x-w13-payloads"]
with (proofs / "report/certification/2026-12-13-w4.6-w17-coverage.psv").open() as f:
    rows = [r for r in csv.DictReader(f, delimiter="|") if r["status"] == "EXECUTED"]
paths = {r["key"].replace("/", "_") + ".jsonl": r["key"] for r in rows}
assert len(rows) == len(paths) == 103
assert set(paths) == {p.name for p in traces.iterdir()}
base = json.loads((proofs / "TRACE-SCHEMA-1.1.json").read_text())
assert len(fields) == 62
assert all(list(fields[k].items()) == list(v.items()) for k, v in base["x-w13-payloads"].items())
assert list(fields) == schema["definitions"]["internal"]["properties"]["event"]["enum"]
# Check every ordered name and type directly against the approved constructors.
def field_type(t):
    if t.startswith("Option "):
        return "?" + field_type(t[7:])
    if t.startswith("("):
        return field_type(t[1:-1])
    if t.startswith("Finset "):
        return "Set(" + t[7:] + ")"
    return t

source = (proofs / "lean/statements/Statements/Base.lean").read_text()
body = source.split("inductive Event where")[1].split("deriving")[0]
expected = {line.split()[1]: [(k, field_type(t)) for k, t in
               re.findall(r"«([^»]+)» : (.+?)\)(?= |$)", line)]
            for line in body.splitlines() if "|" in line}
assert list(expected) == list(fields)
rules = schema["definitions"]["internal"]["allOf"][1:]
assert [r["if"]["properties"]["event"]["const"] for r in rules] == list(expected)
for name, rule in zip(expected, rules):
    shape = rule["then"]["properties"]["fields"]
    assert list(fields[name].items()) == expected[name]
    assert list(fields[name]) == shape["required"] == list(shape["properties"])
    assert shape["additionalProperties"] is False
    if name not in base["x-w13-payloads"]:
        # Codec controls only. Never count them as transition evidence.
        good = {k: ("registration" if t == "Source" else 1) for k, t in expected[name]}
        obj = {"view": 0, "internal": {"event": name, "id": 1, "at": 1, "actor": "server",
               "ctx": "c0", "outcome": "ok", "reason": None, "fields": good, "facts": {}}}
        validator.validate(obj)
        for k in good:
            obj["internal"]["fields"] = {**good, k: False}
            assert not validator.is_valid(obj), (name, k)
            obj["internal"]["fields"] = {n: v for n, v in good.items() if n != k}
            assert not validator.is_valid(obj), (name, k)
print("62 exact signatures, six additional codecs and their malformed controls verified")
index = ["key|path|events|commits|publications|source"]
digests = []
total = wires = 0
for name, key in sorted(paths.items()):
    blob = (traces / name).read_bytes()
    assert blob.endswith(b"\n") and b"\r" not in blob
    lines = blob.decode("ascii").split("\n")[:-1]
    objects = []
    for line in lines:
        obj = json.loads(line)
        assert json.dumps(obj, separators=(",", ":")) == line
        validator.validate(obj)
        objects.append(obj)
    assert objects[0] == {"schema": "r2ps-trace-1.2", "layer": "L1", "case": key}
    assert len(objects) > 1
    commits = []
    events = {}
    public = []
    for i, obj in enumerate(objects[1:], 1):
        e = obj["internal"]
        assert list(obj) == ["view", "internal"]
        assert list(e) == ["at", "id", "event", "actor", "ctx", "outcome", "reason", "fields", "facts"]
        f = e["fields"]
        assert e["id"] == i and list(f) == list(fields[e["event"]])
        assert (e["reason"] is None) == (e["outcome"] == "ok")
        for slot, typ in fields[e["event"]].items():
            if typ == "Occurrence":
                prior = events[f[slot]]
                assert prior["ctx"] == e["ctx"]
                if slot in ("request", "rx"):
                    assert prior["event"] in ("RequestReceived", "ResponseReceived")
        if e["event"] == "Rejected":
            assert e["outcome"] == "rejected" and e["reason"] == f["reason"]
        if e["event"] == "IndependentEvaluation":
            assert f["source"] == "registration" and e["facts"] == {"distinct":True, "next":True, "charged":0}
        if e["event"] in {"AdminUnlock", "LockExpired"}:
            locks = [a for a in events.values() if a["event"] == "Lock"
                     and a["fields"]["subject"] == f["subject"] and a["fields"]["lock"] == f["lock"]]
            assert len(locks) == 1 and locks[0]["at"] < e["at"]
            assert sum(a["event"] == "BudgetReopened" and a["at"] == e["at"]
                       and a["fields"]["subject"] == f["subject"]
                       for a in (x["internal"] for x in objects[1:])) == 1
        if e["event"] in {"Lock", "AdminUnlock", "LockExpired", "Block", "ClientRevoked"}:
            assert obj["view"] == 0
        if f.get("wire") is not None:
            wire = f["wire"].encode("ascii")
            decoded = base64.b64decode(wire + b"=" * (-len(wire) % 4), altchars=b"-_", validate=True)
            assert base64.urlsafe_b64encode(decoded).rstrip(b"=") == wire
            wires += 1
        if obj["view"]:
            public.append(obj["view"])
        events[i] = e
        commits.append(e["at"])
        if e["event"] == "PendingCreated":
            sent = e["facts"]["sent"]
            source = events[sent]
            assert sent < i and source["event"] == "ClientSend"
            assert source["ctx"] == e["ctx"] and source["at"] == e["at"]
            assert source["fields"]["q"] == f["p"]
        if e["event"] == "Observation":
            source = objects[f["source"]]
            assert obj["view"] == 0 and source["view"] > 0
            assert source["internal"]["at"] == e["at"] and f["value"] is None
        if e["event"] == "EnvelopeChecked" and e["actor"] == "server":
            src = events[f["rx"]]
            raw = base64.urlsafe_b64decode(src["fields"]["wire"] + "===")
            assert src["event"] == "RequestReceived" and f["ok"]
            assert base64.urlsafe_b64decode(f["header"] + "===") == raw.split(b".")[0]
    old = (proofs / "report" / "event-coverage" / "traces" / name).read_text().splitlines()[1:]
    assert public == [x for x in (json.loads(row)["view"] for row in old) if x]
    assert sorted(commits) == commits
    # Compare complete old rows apart from renumbering. The only replacement
    # is the registration evaluation, whose public handle and facts survive.
    earlier = [json.loads(row) for row in old]
    if key == "G5other/opq/independent":
        assert len(earlier) == len(events) == 1
        assert earlier[0]["internal"]["event"] == "EvaluationReleased"
        assert events[1]["event"] == "IndependentEvaluation"
        assert events[1]["facts"] == earlier[0]["internal"]["facts"]
    else:
        current = [r for r in objects[1:] if r["internal"]["event"] in base["x-w13-payloads"]]
        suffix = 3 if key == "G5cancel/opq" else 2 if key.startswith("G5expired/") else 0
        assert len(current) == len(earlier) + suffix
        if suffix:
            assert [r["internal"]["event"] for r in current[-suffix:]] == (
                (["AttemptSettled"] if suffix == 3 else []) + ["RequestReceived", "Rejected"])
            assert current[-1]["internal"]["fields"]["rx"] == current[-2]["internal"]["id"]
        for a, b in zip(earlier, current):
            a["internal"]["id"] = b["internal"]["id"]
            assert a == b, (key, b["internal"]["id"])
    source = next(r["book_or_theorem"] for r in rows if r["key"] == key)
    index.append(f"{key}|traces/{name}|{len(events)}|{len(set(commits))}|{len(public)}|{source}")
    digests.append(f"{hashlib.sha256(blob).hexdigest()}  traces/{name}")
    total += len(events)
for filename, data in [("SHA256SUMS", digests), ("index.psv", index)]:
    path = report / filename
    encoded = ("\n".join(data) + "\n").encode("ascii")
    if sys.argv[1:] == ["--initialize"]:
        with path.open("xb") as out:
            out.write(encoded)
    assert path.read_bytes() == encoded
print(f"Verified {len(paths)} files, {total} events, {wires} non-null wire fields.")
