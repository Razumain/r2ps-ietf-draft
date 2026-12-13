"""Preserve original evidence IDs and add hashes for the second input."""
import csv
import hashlib
import json
from collections import Counter
from pathlib import Path
import sys

here = Path(__file__).resolve().parent
proofs = here.parents[2]
work = here.parent / ".lake/replay510c1c"
targets = set((work / "targets").read_text().splitlines())
base = proofs / "report/symbolic/2026-12-13-w510c-1.psv"
comparison = here.parent / "replay510/comparison.psv"


def table(path):
    with path.open() as f:
        return list(csv.DictReader(f, delimiter="|"))


rows = table(base)
diffs = {r["key"]: r for r in table(comparison)}
keys = {r["key"] for r in rows}
if len(rows) != 178 or len(keys) != 178 or len(targets) != 36 or not targets <= keys:
    raise ValueError("case inventory")
for r in rows:
    key = r["key"]
    r["c1_status"] = r["slice_status"]
    r["additional_sha256"] = ""
    r["suite_decisions"] = ""
    if key not in targets:
        continue
    g, mode, *_ = key.split("/")
    stem = key.replace("/", "_")
    d = diffs[key]
    evidence = ["U_" + stem + ".evidence"]
    limits = []
    if g.startswith("G9"):
        src = here / "data" / (stem + ".jsonl")
        r["additional_sha256"] = hashlib.sha256(src.read_bytes()).hexdigest()
        events = [json.loads(line)["internal"] for line in src.read_text().splitlines()[1:]]
        r["suite_decisions"] = ",".join(str(e["id"]) for e in events if e["event"] in {
            "EnvelopeChecked", "SigVerified", "KE3Checked", "AssertionAccepted",
            "RegistrationVerified", "ServiceAccepted", "ResponseAcceptedAndConsumed"})
        evidence += ["du-matrix", "Axis.allStages"]
        limits.append("actual symbolic U run, G9 per complete exchange, ideal provider and authenticated version 1")
    elif g == "G8a":
        src = here / "lookups" / (stem + ".txt")
        r["additional_sha256"] = hashlib.sha256(src.read_bytes()).hexdigest()
        evidence += ["du-actual-lookups", "Scoped.separation"]
        limits.append("CX receipt calls with authenticated routing and Scoped.provisioning")
        if mode == "opq":
            limits.append("Scoped.frame for installed session and live pending store, outside credential and challenge handlers excluded")
    else:
        evidence.append("Serial.transfer")
        limits.append("continuous serial log under Flight.verified at each consumed receipt and trusted SSK")
        if g == "G4expired":
            evidence += ["Serial.expiry", "du-local-unique"]
            limits.append("timeout at client deadline, real delayed delivery with no consumption")
        if g == "G4update" or g == "G4expired" or key.endswith("/opq/success"):
            evidence.append("du-continuous")
            limits.append("native OPAQUE schedule compared by operation and disposition, no wire equality")
        else:
            limits.append("no paired native client run")
        if g == "G4update":
            limits.append("final erasure checked separately")
    blocked = False
    if mode in ("platform", "managed"):
        limits.append("decision 23 and provider policy open")
        blocked = True
    if key.endswith("/error") or "/error/" in key:
        limits.append("protected error encoding assumed")
    if d["native_sequence_gaps"]:
        limits.append("native difference at " + d["native_sequence_gaps"])
        blocked = True
    if int(d["unmodeled"]):
        limits.append("uncompared native suffix " + d["unmodeled"])
        blocked = True
    r["limits"] = ". ".join(limits)
    r["slice_status"] = "open" if blocked else "conditional"
    r["applicable_evidence"] = ",".join(dict.fromkeys(r["applicable_evidence"].split(",") + evidence))
with Path(sys.argv[1]).open("w") as out:
    writer = csv.DictWriter(out, fieldnames=list(rows[0]), delimiter="|", lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)
print(Counter((r["c1_status"], r["slice_status"]) for r in rows))
