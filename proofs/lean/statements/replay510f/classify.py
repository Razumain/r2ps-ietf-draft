"""Extend the audited W5.10d table with one client-only schedule."""
from collections import Counter
import csv
import hashlib
from pathlib import Path
import re
import sys

KEY = "G4transport/one"
BASE = Path(".lake/replay510d/cases.psv")
COLUMNS = ["client_matches"]
THEOREMS = ["exactInput", "manifest", "projection", "links", "evidence",
            "replay", "timing", "isolation", "verification", "independence",
            "protectedErrorControl", "freshEntry"]


def check(condition, message):
    if not condition:
        raise SystemExit(message)


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def audit(path):
    names = []
    for line in path.read_text().splitlines():
        m = re.fullmatch(r"'Replay510f\.(\w+)' (?:does not depend on any axioms|depends on axioms: \[([^\]]+)\])", line)
        check(m, f"Unexpected Lean output {line!r}")
        names.append(m[1])
        if m[2]:
            check(set(m[2].split(", ")) <= {"propext", "Classical.choice", "Quot.sound"}, line)
    check(names == THEOREMS, "Incomplete or reordered transport audit")
    print(len(names), "audited transport declarations")


def save(path, columns, rows):
    with path.open("w", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=columns, delimiter="|", lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)


def extend(data, out):
    audit(out / "axioms.log")
    schedule = Path("replay510/inputs.psv")
    check(digest(schedule) == "7a7fc3845c3db784e2ec0b9a4ba19518b2ffa3caed6f4461a0ebc27a8d313441", "Changed schedule")
    check(digest(BASE) == "9df162472b65fff56397a5b2a090bef3bb8dde36b71f4b3614caa09447be8873", "Changed W5.10d ledger")
    check(digest(Path(".lake/replay510d/comparison.psv")) ==
          "355d2bc7dcf61284ddfe78de691a8d3c42deb27ee61dd3eb96c218e3eae91abc", "Changed server replay")
    with BASE.open(newline="") as stream:
        reader = csv.DictReader(stream, delimiter="|")
        rows = list(reader)
        columns = reader.fieldnames + COLUMNS
    plans = schedule.read_text().splitlines()
    check(len(plans) == len(rows) == 178, "Wrong case count")
    for row, plan in zip(rows, plans):
        key = row["key"]
        check(plan.startswith(key + "|" + row["variant"] + "|"), key)
        row["client_matches"] = "0"
        if row["variant"] == "joint":
            path = data / (key.replace("/", "_") + ".jsonl")
            check(digest(path) == row["sha256"], key)
        if key != KEY:
            continue
        check(plan == KEY + "|joint|home,opaque,transport,0,nil,100,nil,nil", key)
        check(row["events"] == "3" and row["joint_matches"] == "0" and row["unmodeled"] == "1"
              and row["slice_status"] == "open" and row["differences"] == row["native_sequence_gaps"] == "-", key)
        # One local schedule, with a send and a local disposition. No server commit.
        row.update(client_matches="1", unmodeled="0", evidence_ids="1,2,3", slice_status="conditional",
                   applicable_evidence=row["applicable_evidence"] + ",Replay510f.evidence,Replay510f.replay",
                   limits="One 1FA client trace. Terminal indication and hidden request bindings assumed. "
                          "No server execution or peer origin claim. Silent loss and delayed delivery are controls.")
    check(sum(int(r["joint_matches"]) for r in rows if r["variant"] == "joint") == 625, "Server coverage changed")
    check(sum(int(r["unmodeled"]) for r in rows if r["variant"] == "joint") == 0, "Unmodeled schedule")
    selected = [r for r in rows if r["client_matches"] == "1"]
    check(len(selected) == 1 and selected[0]["key"] == KEY, "Wrong client schedule")
    check(Counter(r["slice_status"] for r in rows) == {"conditional": 13, "open": 165}, "Wrong slice counts")
    save(out / "transport.psv", columns, selected)
    save(out / "cases.psv", columns, rows)
    print("625 server decisions, one local transport schedule, 13 conditional slices and 165 open")


if __name__ == "__main__":
    extend(*map(Path, sys.argv[1:]))
