"""Preserve the audited W5.10b table. Add only C1 evidence and limits."""
from collections import Counter
import csv
from pathlib import Path
import sys

root = Path(__file__).resolve().parents[3]
base = root / "report/symbolic/2026-12-13-w510b.psv"
here = Path(__file__).parent
work = here.parent / ".lake/c1"
targets = set((work / "targets").read_text().splitlines())
comp = {r["key"]: r for r in csv.DictReader((here / "comparison.psv").open(), delimiter="|")}
rows = list(csv.DictReader(base.open(), delimiter="|"))
if len(rows) != 178 or len(targets) != 25:
    raise ValueError("inventory")
seen = set()
for row in rows:
    key = row["key"]
    g, mode, *_ = key.split("/")
    row["w510b_status"] = row["slice_status"]
    if not g.startswith(("G1", "G2", "G4", "G8", "G9")) or row["slice_status"] != "open":
        continue
    proved = key in targets
    diff = comp[key]
    limits = []
    evidence = []
    if proved:
        seen.add(key)
        evidence.append("C1_" + key.replace("/", "_") + ".evidence")
    if mode in ("platform", "managed"):
        limits.append("decision 23 and provider-specific " + mode + " policy remain external")
    if g.startswith("G1"):
        evidence.append("wc-all-exchanges")
        if g == "G1effect":
            evidence.append("wc-sink-execution")
            row["evidence_ids"] = "42"
            limits.append("authenticated acceptance 42, external sinkFrame on any suffix, no exported effect occurrence")
        elif mode == "opq":
            evidence.append("wb-reverse" if g == "G1a" else "wc-opaque-origin")
            limits.append("symbolic CSK authority, scoped registration and authenticated factor contract")
        else:
            limits.append("FIDO assertion, challenge and independently scoped owner binding still need a joint adapter")
    elif g == "G2two":
        evidence.append("wc-all-exchanges")
        limits.append("DecisionOK at service only, verifier and session admission remain external")
    elif g in ("G4a", "G4b", "G4update"):
        evidence.append("wc-all-exchanges")
        limits.append("request guards checked, client envelope and signature verification and trusted SSK assumed, continuous client transfer pending")
        if key.endswith("/error"):
            limits.append("protected symbolic error class only, byte encoding open")
        if g == "G4update":
            evidence.append("wc-final-disposition")
            limits.append("local final erase checked separately, Joint cannot replay begin")
    elif g == "G4expired":
        limits.append("expired receipt rejected, independent advancing client clock and continuous pending simulation missing")
    elif g == "G4transport":
        limits.append("legacy loss outside Joint, no network receipt or actual joint client disposition")
    elif g.startswith("G8"):
        evidence.extend(["wc-all-exchanges", "wc-lookup"])
        if g == "G8a" and mode == "one":
            limits.append("missing exported lookup and key observations and an independent provisioning relation")
        elif g == "G8a":
            limits.append("session creation, credential and challenge lookups outside CX cache, two-client pending adapter missing")
        elif g == "G8b":
            limits.append("no full afterCause frame over external challenge, pending and replay stores at update")
        else:
            evidence.append("wc-cause")
            limits.append("missing complete per-registration frame for revocation" if g == "G8revoke"
                          else "independent displacement set checked, PolicyApplied report and sessionState frame missing")
    elif g == "G9reject":
        evidence.extend(["wc-bad-inner", "wc-first-failure"])
        limits.append("CX signer mismatch, local attempted stages and versioned terminal observation")
    elif g.startswith("G9"):
        evidence.extend(["wc-suite-matrix", "wc-stage-position", "wc-plan"])
        limits.append("parallel " + key.split("/")[-1] + " provider fixtures do not establish the fixed CX wire suite")
        limits.append("factor provider transcript and registration linkage missing" if g == "G9factor"
                      else "no byte binding of every SuiteChecked role to both actual envelopes")
    else:
        raise ValueError(key)
    if diff["native_sequence_gaps"]:
        limits.append("native Joint sequence differs at " + diff["native_sequence_gaps"])
    if int(diff["unmodeled"]):
        limits.append("uncompared suffix length " + diff["unmodeled"])
    if proved and not diff["native_sequence_gaps"] and not int(diff["unmodeled"]):
        row["slice_status"] = "conditional"
    row["limits"] = ". ".join(limits)
    if evidence:
        row["applicable_evidence"] = ",".join(dict.fromkeys(row["applicable_evidence"].split(",") + evidence))
if seen != targets:
    raise ValueError("unaccounted proofs")
with Path(sys.argv[1]).open("w") as out:
    table = csv.DictWriter(out, fieldnames=list(rows[0]), delimiter="|", lineterminator="\n")
    table.writeheader()
    table.writerows(rows)
print(Counter((r["w510b_status"], r["slice_status"]) for r in rows))
