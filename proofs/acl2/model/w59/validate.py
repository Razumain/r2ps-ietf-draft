#!/usr/bin/env python3
"""Check W5.9 JSONL structure, coverage keys and SHA-256 independent of ACL2."""
from pathlib import Path
import base64, csv, hashlib, json, sys
from jsonschema import Draft7Validator

if not __debug__:
    raise SystemExit("Run with assertions enabled")

proofs = Path(__file__).resolve().parents[3]
report = proofs / "report" / "w5.9"
traces = report / "traces"
schema = json.loads((proofs / "TRACE-SCHEMA.json").read_text())
Draft7Validator.check_schema(schema)
validator = Draft7Validator(schema)
fields = schema["x-w13-payloads"]
with (proofs / "report/certification/2026-12-13-w4.6-w17-coverage.psv").open() as f:
    rows = [r for r in csv.DictReader(f, delimiter="|") if r["status"] == "EXECUTED"]
paths = {r["key"].replace("/", "_") + ".jsonl": r["key"] for r in rows}
assert len(rows) == len(paths) == 103
assert set(paths) == {p.name for p in traces.iterdir()}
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
    assert objects[0] == {"schema": "r2ps-trace-1", "layer": "L1", "case": key}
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
        if f.get("wire") is not None:
            wire = f["wire"].encode("ascii")
            decoded = base64.b64decode(wire + b"=" * (-len(wire) % 4), altchars=b"-_", validate=True)
            assert base64.urlsafe_b64encode(decoded).rstrip(b"=") == wire
            wires += 1
        if obj["view"]:
            public.append(obj["view"])
        events[i] = e
        commits.append(e["at"])
    assert sorted(commits) == commits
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
