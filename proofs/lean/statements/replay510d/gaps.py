#!/usr/bin/env python3
"""Reproduce the W5.10b native tag gaps and audit final protected replies.

The W5.10b checker reports the disagreeing stamps but not the sequences.
After a modeled commit passed that checker's decision and state checks, its
expected driver sequence fixes the members of the shared sequence. Recover
their prior order from the original Joint.At.events emission positions, with
the missing unlock settlement handled separately. Optionally compare the
reconstruction against a diagnostic run of the exact old Lean checker.
"""

import argparse
from collections import Counter
import csv
import hashlib
import io
import json
from pathlib import Path


HERE = Path(__file__).resolve().parent
BASELINE = HERE.parent / "replay510"
OLD_EMISSION_ORDER = {
    tag: index
    for index, tag in enumerate(
        [
            "RequestReceived", "ReplayRecorded", "AttemptReserved",
            "EvaluationReleased", "AttemptSettled", "FactorCompleted",
            "ChallengeIssued", "AssertionAccepted", "ChallengeInvalidated",
            "AdminUnlock", "BudgetReopened", "ClientRevoked", "Erase",
            "SessionEnded", "SessionCreated", "ServiceAccepted", "Rejected",
        ]
    )
}
LOCAL_OPERATIONS = {"unlock", "revoke", "block", "timeout"}
OLD_BARRIER = {"begin", "cancel", "timeout", "block"}
HEADER = ["key", "prior_gap_steps", "attribution", "evidence", "export_sha256"]


def check(condition, message):
    if not condition:
        raise ValueError(message)


def read_comparison(path):
    with path.open(newline="") as stream:
        rows = list(csv.DictReader(stream, delimiter="|"))
    result = {row["key"]: row for row in rows}
    check(len(result) == len(rows), f"{path}: repeated comparison key")
    return result


def gap_causes(op, observed):
    causes = []
    if {"AssertionAccepted", "FactorCompleted"} <= set(observed):
        causes.append("assertion-before-completion")
    if {"SessionEnded", "Erase"} <= set(observed):
        causes.append("end-before-erasure")
        if {"FactorCompleted", "ClientRevoked"} & set(observed):
            causes.append("retirement-before-factor-or-revocation")
    if op == "unlock" and "AttemptSettled" in observed:
        causes.append("pending-unlock-settlement")
    return causes


def audit_reply(key, stamp, op, server):
    """Find a final 2FA reply whose Erase is projected before publication."""
    events = {row["event"]: row for row in server}
    if not {"Erase", "SessionEnded", "ServerResponseSent"} <= events.keys():
        return None
    envelope = events["EnvelopeChecked"]
    if envelope["fields"]["mode"] != "2fa":
        return None
    erase, ended, reply = (events[tag] for tag in
                           ("Erase", "SessionEnded", "ServerResponseSent"))
    receipt = events["RequestReceived"]
    session = envelope["fields"]["session"]
    check(op in {"end", "finalize"}
          and session is not None
          and session == ended["fields"]["session"] == erase["fields"]["object"]
          and receipt["id"] == reply["fields"]["request"],
          f"{key}@{stamp}: unexpected final protected reply binding")
    if erase["id"] < reply["id"]:
        return (
            f"ACL2 {stamp}/{op} erasure-before-final-protected-send"
            f" (session {session}, receipt {receipt['id']}, end {ended['id']},"
            f" erase {erase['id']}, send {reply['id']})"
        )
    return None


def audit_key(key, plan, raw, comparison):
    header, *encoded = raw.splitlines()
    check(json.loads(header)["case"] == key, f"{key}: export identity")
    rows = [json.loads(line)["internal"] for line in encoded]
    check(len(rows) == int(comparison["events"]), f"{key}: export event count")
    check(not comparison["differences"], f"{key}: baseline full comparison failed")
    schedule = [entry.split(",") for entry in plan.split(";") if entry]
    by_stamp = {}
    for row in rows:
        by_stamp.setdefault(row["at"], []).append(row)
    continuous = True
    steps = []
    signatures = []
    evidence = []
    acl2 = 0
    matched = 0
    omitted = 0
    for stamp, (_, _, op, _, _, _, how, _) in enumerate(schedule, 1):
        server = [r for r in by_stamp.get(stamp, []) if r["actor"] == "server"]
        if op in LOCAL_OPERATIONS:
            tags = [r["event"] for r in server]
            check("TrustChecked" in tags
                  and not {"RequestReceived", "ServerResponseSent"} & set(tags),
                  f"{key}@{stamp}: local authority receipt projection")
        reply_issue = audit_reply(key, stamp, op, server)
        if reply_issue:
            evidence.append(reply_issue)
            acl2 += 1
        if op in OLD_BARRIER:
            continuous = False
        if not continuous or op == "transport":
            omitted += 1
            continue
        if how == "hold":
            continue
        matched += 1
        shared = [r for r in server if r["event"] in OLD_EMISSION_ORDER]
        observed = [r["event"] for r in shared]
        native = sorted(
            (tag for tag in observed if not (op == "unlock" and tag == "AttemptSettled")),
            key=OLD_EMISSION_ORDER.__getitem__,
        )
        if native != observed:
            causes = gap_causes(op, observed)
            check(causes, f"{key}@{stamp}: unattributed historic sequence gap")
            steps.append(str(stamp))
            signatures.append("@".join([str(stamp), op, ",".join(native), ",".join(observed)]))
            exported = ",".join(f"{row['event']}#{row['id']}" for row in shared)
            evidence.append(
                f"Joint {stamp}/{op} {'+'.join(causes)}"
                f" [{','.join(native)}] -> [{exported}]"
            )
    check(matched == int(comparison["matched"]), f"{key}: prior matched count")
    check(omitted == int(comparison["unmodeled"]), f"{key}: prior continuity barrier")
    check(",".join(steps) == comparison["native_sequence_gaps"], f"{key}: prior gap stamps")
    if not evidence:
        return None, signatures, acl2
    attribution = "both" if steps and acl2 else "joint" if steps else "acl2"
    return [key, ",".join(steps) or "-", attribution, "; ".join(evidence),
            hashlib.sha256(raw).hexdigest()], signatures, acl2


def audit(data, diagnostic):
    fixed = read_comparison(BASELINE / "comparison.psv")
    with (BASELINE / "inputs.psv").open(newline="") as stream:
        inputs = list(csv.reader(stream, delimiter="|"))
    keys = [key for key, variant, _ in inputs if variant == "joint"]
    check(len(inputs) == 178 and len(keys) == 173 and keys == list(fixed),
          "fixed W5.10b input order and comparison inventory")
    check({f.name for f in data.glob("*.jsonl")} ==
          {key.replace("/", "_") + ".jsonl" for key in keys}, "export inventory")
    if diagnostic is not None:
        check(list(diagnostic) == keys, "old Lean diagnostic inventory")
    result = []
    counts = Counter()
    for key, variant, plan in inputs:
        if variant != "joint":
            continue
        name = key.replace("/", "_") + ".jsonl"
        audited, signatures, acl2 = audit_key(key, plan, (data / name).read_bytes(), fixed[key])
        if diagnostic is not None:
            observed = ";".join(signatures)
            expected = dict(fixed[key], native_sequence_gaps=observed)
            check(diagnostic[key] == expected, f"{key}: disagreement with old Lean diagnostic")
        if audited is not None:
            result.append(audited)
        counts["prior_keys"] += bool(signatures)
        counts["prior_commits"] += len(signatures)
        counts["acl2_keys"] += bool(acl2)
        counts["acl2_commits"] += acl2
    check(counts == {"prior_keys": 84, "prior_commits": 108,
                     "acl2_keys": 15, "acl2_commits": 15}, f"gap inventory: {counts}")
    return result, counts


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("data", nargs="?", type=Path, default=BASELINE / "data")
    parser.add_argument("--lean-diagnostic", type=Path,
                        help="old Check.lean dump with stamp@op@native@observed per gap")
    parser.add_argument("--write", action="store_true", help="regenerate gaps.psv")
    args = parser.parse_args()
    diagnostic = read_comparison(args.lean_diagnostic) if args.lean_diagnostic else None
    rows, counts = audit(args.data, diagnostic)
    buffer = io.StringIO(newline="")
    table = csv.writer(buffer, delimiter="|", lineterminator="\n", quoting=csv.QUOTE_NONE)
    table.writerow(HEADER)
    table.writerows(rows)
    output = buffer.getvalue().encode()
    destination = HERE / "gaps.psv"
    if args.write:
        destination.write_bytes(output)
    else:
        check(output == destination.read_bytes(), "gaps.psv differs from the audited exports")
    print(f"{len(rows)} keys audited, {counts['prior_commits']} prior Lean gap commits,"
          f" {counts['acl2_commits']} final protected reply projection differences")


if __name__ == "__main__":
    main()
