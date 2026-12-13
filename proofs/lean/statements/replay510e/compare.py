"""Cross-check the exported delta against frozen W5.10b and emit the PSV."""
import csv
import hashlib
import json
from pathlib import Path
import sys

if not __debug__:
    raise SystemExit("run without -O")

here = Path(__file__).resolve().parent
prior = here.parents[2] / "report/symbolic/2026-12-13-w510b.psv"
data = Path(sys.argv[1])
reasons = {
    "G3later2": "A6b client disposal, complete material inventory, later disclosures and prefix secrecy absent",
    "G4update": "client erase, continuous pending state, authenticated response and origin binding still open",
    "G7update": "complete update authority, task, loss handling and registration adapter evidence still open",
    "G8b": "full other-context projection including pending, challenge and replay state at this cause still open",
}


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def read(path, key):
    header, *rows = map(json.loads, path.read_text().splitlines())
    assert header["case"] == key
    assert [r["internal"]["id"] for r in rows] == list(range(1, len(rows) + 1))
    return rows


def affected(rows):
    # Independent screen on exported envelope and release, not scenario labels.
    xs = [r["internal"] for r in rows]
    hits = []
    for end in xs:
        if end["event"] != "SessionEnded":
            continue
        same = [r for r in xs if (r["ctx"], r["at"]) == (end["ctx"], end["at"])]
        for sent in same:
            if sent["event"] != "ServerResponseSent":
                continue
            for check in same:
                if check["event"] != "EnvelopeChecked":
                    continue
                f = check["fields"]
                if (f["ok"] and f["rx"] == sent["fields"]["request"]
                        and f["mode"] == "2fa" and f["session"] == end["fields"]["session"]):
                    hits.append(end)
    return hits


def verify(old, new, end, side, key):
    # Reconstruct the entire expected JSON delta independently, including
    # id renumbering and the sole altered back-reference. Compare every field.
    assert len(old) == len(new)
    n = len(old)
    a = end["id"] - 1
    assert old[a + 1]["internal"]["event"] == "Erase"
    assert old[-4]["internal"]["event"] == "ServerResponseSent"
    assert old[-4]["internal"]["at"] == end["at"]
    moved = old[:a] + old[a + 2:-4] + [old[a], old[-4], old[a + 1]] + old[-3:]
    for num, r in enumerate(moved, 1):
        r["internal"]["id"] = num
    assert moved[-3]["internal"]["fields"]["source"] == n - 3
    moved[-3]["internal"]["fields"]["source"] = n - 4
    assert moved == new, key
    f = end["fields"]
    assert side.read_text() == (
        f"{key}|{end['ctx']}|{end['at']}|{f['session']}|seal-last-use|{n-5}\n")
    assert affected(new) == [end]
    assert not any(r["internal"]["event"] == "Erase" and
                   r["internal"]["actor"] == "client" for r in new)
    changes = [r["internal"]["id"] for r in new
               if r["internal"]["event"] == "GenerationChange"]
    assert len(changes) == (0 if key.startswith("G3later2/") else 1)
    return ",".join(map(str, changes)) or "-"


with prior.open() as f:
    ledger = list(csv.DictReader(f, delimiter="|"))
assert len(ledger) == 178
expected = set()
print("key|old_status|new_status|old_order|new_order|commit|sid|old_evidence_ids|generation_id|seal_before_id|end_id|sent_id|erase_id|received_id|consumed_id|reason|old_sha256|new_sha256|use_sha256")
for row in ledger:
    key = row["key"]
    if row["variant"] != "joint":
        continue
    name = key.replace("/", "_") + ".jsonl"
    prev = here.parent / "replay510/data" / name
    assert row["sha256"] == sha(prev)
    old = read(prev, key)
    ends = affected(old)
    if not ends:
        continue
    end, = ends
    newfile = data / name
    side = newfile.with_suffix(".use")
    new = read(newfile, key)
    gen = verify(old, new, end, side, key)
    n = len(new)
    expected.update([name, side.name])
    assert row["slice_status"] == "open"
    reason = reasons[key.split("/")[0]]
    if key.split("/")[1] != "opq":
        reason += ". Decision 23 and provider evidence remain external"
    print(key, row["slice_status"], "open", "unproved", "proved-through-consumption",
          end["at"], end["fields"]["session"], row["evidence_ids"], gen, n-5, n-5,
          n-4, n-3, n-1, n, reason, sha(prev), sha(newfile), sha(side), sep="|")
assert len(expected) == 30 and expected == {p.name for p in data.iterdir()}
