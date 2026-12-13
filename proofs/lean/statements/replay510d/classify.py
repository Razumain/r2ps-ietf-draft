"""Classify the exact W5.10b exports using the new Joint comparison."""

import csv
import hashlib
import json
import re
import sys
from collections import Counter
from pathlib import Path


HERE = Path(__file__).resolve().parent
FIXED = HERE.with_name("replay510")
BASELINE = HERE.parents[2] / "report/symbolic/2026-12-13-w510b.psv"
BLOCK = "G5block/opq"
CANCEL = "G5cancel/opq"
BLOCK_EVIDENCE = "WB_G5block_opq.evidence"
EXTENDED_EVENTS = {
    BLOCK: [(9, "AttemptSettled"), (9, "Block")],
    CANCEL: [(3, "EvaluationReleased"), (3, "Lock"), (4, "AttemptSettled"), (4, "AdminUnlock"),
             (4, "BudgetReopened"), (5, "RequestReceived"), (5, "Rejected")],
}
AXIOMS = {"propext", "Classical.choice", "Quot.sound"}
AXIOM_REPORT = re.compile(
    r"'([A-Za-z0-9_]+\.(?:exactInput|evidence))' "
    r"(?:does not depend on any axioms|depends on axioms: \[(.+)\])"
)


def read_table(path):
    with path.open(newline="") as src:
        reader = csv.DictReader(src, delimiter="|")
        rows = list(reader)
        assert all(None not in row and None not in row.values() for row in rows), path
    keyed = {row["key"]: row for row in rows}
    assert len(keyed) == len(rows), path
    return keyed, reader.fieldnames


def audited_evidence(path, baseline):
    expected = {
        row["key"]: declaration
        for row in baseline.values()
        for declaration in row["applicable_evidence"].split(",")
        if declaration.startswith("WB_") and declaration.endswith(".evidence")
    }
    assert len(expected) == 11
    expected[BLOCK] = BLOCK_EVIDENCE
    declarations = set()
    for line in path.read_text().splitlines():
        report = AXIOM_REPORT.fullmatch(line)
        assert report, line
        name, axioms = report.groups()
        assert name not in declarations, name
        assert not axioms or set(axioms.split(", ")) <= AXIOMS, line
        declarations.add(name)
    assert declarations == {
        name.rsplit(".", 1)[0] + "." + suffix
        for name in expected.values()
        for suffix in ("exactInput", "evidence")
    }
    print(f"{len(declarations)} audited declarations")
    return expected


def classify(data, comparison, audit, destination):
    baseline, columns = read_table(BASELINE)
    fixed_comparison, _ = read_table(FIXED / "comparison.psv")
    compared, _ = read_table(comparison)
    gaps, _ = read_table(HERE / "gaps.psv")
    with (FIXED / "inputs.psv").open(newline="") as src:
        inputs = list(csv.reader(src, delimiter="|"))
    assert len(inputs) == len(baseline) == 178
    assert [key for key, _, _ in inputs] == list(baseline)
    joint_keys = [key for key, variant, _ in inputs if variant == "joint"]
    assert len(joint_keys) == 173
    assert list(compared) == list(fixed_comparison) == joint_keys
    assert set(gaps) <= set(joint_keys)
    original_gaps = {key for key, row in fixed_comparison.items() if row["native_sequence_gaps"]}
    assert len(original_gaps) == 84 and original_gaps <= set(gaps)
    evidence = audited_evidence(audit, baseline)

    counts = Counter()
    output = []
    for key, variant, plan in inputs:
        row = dict(baseline[key])
        assert row["variant"] == variant, key
        trace = data / (key.replace("/", "_") + ".jsonl")
        if variant != "joint":
            assert not trace.exists() and key not in evidence, key
            counts["open"] += 1
            output.append({
                **row, "unmodeled": "-", "native_sequence_gaps": "-", "differences": "-",
                "prior_native_gap_steps": "-", "projection_attribution": "-", "projection_evidence": "-",
            })
            continue

        payload = trace.read_bytes()
        event_rows = payload.splitlines()
        assert json.loads(event_rows[0])["case"] == key, key
        assert hashlib.sha256(payload).hexdigest() == row["sha256"], key
        diff = compared[key]
        assert len(event_rows) - 1 == int(row["events"]) == int(diff["events"]), key
        prior_gaps = fixed_comparison[key]["native_sequence_gaps"]
        explained = gaps.get(key)
        if explained:
            assert explained["prior_gap_steps"] == (prior_gaps or "-"), key
            assert explained["export_sha256"] == row["sha256"], key
            assert explained["attribution"] in ("joint", "acl2", "both"), key
        acl2_gap = explained is not None and explained["attribution"] in ("acl2", "both")

        schedule = [step.split(",") for step in plan.split(";") if step]
        expected = sum(step[6] != "hold" and step[2] != "transport" for step in schedule)
        matched = int(diff["matched"])
        assert 0 <= matched <= expected, key
        assert int(diff["unmodeled"]) == sum(step[2] == "transport" for step in schedule), key
        complete = matched == expected and not (
            diff["differences"] or diff["native_sequence_gaps"] or int(diff["unmodeled"])
            or int(diff["local_receipt_difference"])
        )

        limits = [
            reason for reason in row["limits"].split(". ")
            if not reason.startswith(("continuity barrier including suffix=", "native Joint event sequence differs at "))
        ]
        if diff["differences"]:
            limits.append("Joint state or driver event differences remain")
        if diff["native_sequence_gaps"]:
            limits.append("native Joint event sequence differs")
        if int(diff["unmodeled"]):
            limits.append("transport step uses the separate response machine")
        if int(diff["local_receipt_difference"]):
            limits.append("local administration trust or receipt projection differs")
        if acl2_gap:
            limits.append("ACL2 projection places Erase before the final protected ServerResponseSent")
        if key in EXTENDED_EVENTS:
            events = [json.loads(line)["internal"] for line in event_rows[1:]]
            selected = [ev for ev in events if (ev["at"], ev["event"]) in EXTENDED_EVENTS[key]]
            assert [(ev["at"], ev["event"]) for ev in selected] == EXTENDED_EVENTS[key], key
            row["evidence_ids"] = ",".join(str(ev["id"]) for ev in selected)
        if key == BLOCK:
            row["applicable_evidence"] += "," + BLOCK_EVIDENCE
            limits.append("kernel checks expiry settlement and block at the same commit, unchanged interval "
                          "counts and budget at every prefix")
        elif key == CANCEL:
            limits.remove("allPrefixes on charge projection, transition outcomes checked separately by ACL2")
            limits.append("kernel checks cancellation and reopening at the same commit, linked late rejection, "
                          "unchanged total and budget at every prefix")
        elif key not in evidence:
            limits.append("no audited W1.9 branch theorem on this export")

        supported = key in evidence and matched > 0 and complete and not acl2_gap
        row["slice_status"] = "conditional" if supported else "open"
        counts[row["slice_status"]] += 1
        row.update(
            joint_matches=diff["matched"],
            session_refs=diff["session_refs"],
            admin_difference=diff["local_receipt_difference"],
            limits=". ".join(dict.fromkeys(limits)),
            unmodeled=diff["unmodeled"],
            native_sequence_gaps=diff["native_sequence_gaps"] or "-",
            differences=diff["differences"] or "-",
            prior_native_gap_steps=prior_gaps or "-",
            projection_attribution=explained["attribution"] if explained else "-",
            projection_evidence=explained["evidence"] if explained else "-",
        )
        output.append(row)

    columns += ["unmodeled", "native_sequence_gaps", "differences", "prior_native_gap_steps",
                "projection_attribution", "projection_evidence"]
    with destination.open("w", newline="") as out:
        writer = csv.DictWriter(out, fieldnames=columns, delimiter="|", lineterminator="\n")
        writer.writeheader()
        writer.writerows(output)
    print(len(output), dict(counts))


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("run replay checks with assertions enabled")
    classify(*map(Path, sys.argv[1:]))
