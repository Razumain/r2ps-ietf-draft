"""Verify the current C3b export, optionally with its historical predecessor."""
import csv
import hashlib
import json
from pathlib import Path
import re
import sys

if not __debug__:
    raise SystemExit("C3b validation requires Python assertions")
if len(sys.argv) == 3 and sys.argv[1] != "--historical":
    sources = []
elif len(sys.argv) == 6 and sys.argv[1] == "--historical":
    sources = [(Path(sys.argv[2]), Path(sys.argv[3]), "base")]
else:
    raise SystemExit("compare.py [--historical BASE_EXPORT BASE_WB] FIXED_EXPORT FIXED_WB")
sources.append((Path(sys.argv[-2]), Path(sys.argv[-1]), "fixed"))

root = Path(__file__).resolve().parents[3]
manifest = root / "report/symbolic/2026-12-13-w510c-3.psv"
reference = manifest.with_name("2026-12-13-w510c-3b.psv")


def sha(data):
    return hashlib.sha256(data).hexdigest()


assert sha(manifest.read_bytes()) == "8918fa16394ca783d77c9b3f31e2a2b68407eae074a37bcdf850d0857f4837cf"
with manifest.open() as f:
    old = [r for r in csv.DictReader(f, delimiter="|") if r["key"].endswith(("/left", "/right"))]
src = (root / "lean/statements/Statements/W510c3.lean").read_text()
literal = src.split("def pairedRows : List (List Nat) :=", 1)[1]
paired = json.JSONDecoder().raw_decode(literal.lstrip())[0]
assert len(old) == len(paired) == 28 and len({r["key"] for r in old}) == 28
for directory, _, _ in sources:
    for suffix in ("txt", "sexp"):
        assert {p.stem for p in directory.glob("*." + suffix)} == {f"pair{i}" for i in range(1, 15)}


def read(path):
    # Recreate the original C3 print-object$ byte strings, including
    # their initial LF. Keep dotted tails in the C3 parser representation.
    text = path.read_bytes().decode("ascii")
    stack, objects = [[]], []
    for token in re.finditer(r'"(?:\\.|[^"\\])*"|[()]|[^\s()"]+', text):
        word = token[0]
        if word == "(":
            if len(stack) == 2:
                start = token.start()
            stack.append([])
        elif word == ")":
            if len(stack) == 3:
                objects.append(text[start:token.end()])
            value = stack.pop()
            stack[-1].append(value)
        elif word == "NIL":
            stack[-1].append([])
        elif word.isdecimal() or word.startswith('"'):
            stack[-1].append(json.loads(word))
        else:
            stack[-1].append(word)
    assert len(stack) == len(stack[0]) == 1 and len(objects) == 3
    assert text == "\n(" + " ".join(objects) + ")"
    return stack[0][0], [sha(("\n" + x).encode()) for x in objects[1:]], sha(text.encode())


def reconcile(raw, entry, folder, version, rawhash):
    spec, _, rows, events, terms, table, lines = raw
    key = entry["key"]
    assert entry["status"] == "open" and spec[0] == key
    assert len(rows) == int(entry["wb_steps"]) and len(terms) == int(entry["g3_terms"])
    assert rawhash == entry[version + "_raw_sha256"], key
    body = json.dumps([raw[i] for i in [0, 1, 2, 4, 5]], separators=(",", ":")).encode()
    assert sha(body) == entry["execution_sha256"]
    wire = (folder / (key.replace("/", "_") + ".jsonl")).read_bytes()
    assert wire == ("\n".join(lines) + "\n").encode()
    assert sha(wire) == entry[version + "_trace_sha256"]
    assert json.loads(lines[0])["case"] == key and len(lines) == len(events) + 1
    assert table[16:16+len(terms)] == terms
    assert [w for e in events for w in e[8]] == [a[0] for r in rows for a in (r[8], r[11]) if a]
    # The four initial terms are in P4G newest-first order.
    return table[:4][::-1] + table[4:16] + terms


def label(x):
    if x[0] != ":AEAD":
        return x
    v = x[2][2][2][2]
    return [":PROTECTED", x[3], x[4], len(v) if isinstance(v, str) else 0]


def session(q, db):
    reg = next(r[1:] for r in db[0] if r[0] == q[0])
    work = reg[int(q[1] != ":OPAQUE")][0][0][4]
    return next((e[1:] for e in work if e[0] == ":SESSION"), [])


def kind(row):
    return [None, ":SUCCESS", ":ERROR"].index(row[11][0][2][4] if row[11] else None)


def tag(row):
    return [None, ":PUBLIC", ":PRIVATE", ":RESERVE", ":OPEN", ":ISSUE", ":F-OPEN", ":REVOKE"].index(row[7])


def code(v):
    assert v in ([], "A", "B")
    return ord(v) if v else 0


def numbers(raw, seq):
    spec, _, rows, events, _, _, _ = raw
    family, profile, *rest = spec[0].split("/")
    p = ["one", "opq", "platform", "managed"].index(profile)
    cls = 2 if family == "G3err" else int(rest[0] == "response")
    j = 3 if p else 1
    at = 4*j + int(cls != 0)
    d = [1+seq//2, seq % 2, p, cls, 4*j-1, j, 65, 66, at, j, at+1, at, 4*len(rows)+2]
    for i, row in enumerate(rows, 1):
        assert row[1] == i
        if tag(row) == 7:
            assert not row[8] and not row[11]
            d.extend([i, 7, 0, 0, 0, 0, 0, 0, row[4]])
            continue
        mode, nonce, body = row[10][:3]
        sid = row[8][0][0][4][2] if mode == ":2FA" else 0
        request = code(body[0][5]) if body[0][0] == ":SERVICE" else 0
        d.extend([i, tag(row), [None, ":1FA", ":2FA"].index(mode), sid, nonce[2],
                  request, code(row[11][3][2][1]), kind(row), row[4]])
    assert d == paired[seq]
    assert d[13+9*(j-1)+(6 if cls else 5)] == 65 + seq % 2

    target, end = rows[j-1], rows[-1]
    opened = target[11][3]
    assert opened[:2] == target[10][:2] and opened[2] == target[11][0][2][6]
    assert kind(target) == 1 + int(cls == 2)
    accepted = [e for e in events if e[7] == j and e[0] == "ResponseAcceptedAndConsumed"]
    assert len(accepted) == 1 and accepted[0][4] == ["class", target[11][0][2][4][1:]]
    before, after = [session(end[2], db) for db in end[5:7]]
    erased = before[4] if before and before != after else 0
    run = after[4] if after else 0
    final = [e for e in events if e[7] == end[1]]
    assert [e[3] for e in final if e[0] == "Erase"] == ([[1, 1, 1, 1]] if erased else [])
    assert [e[3][0] for e in final if e[0] == "SessionEnded"] == ([erased] if erased else [])
    if family == "G3policy":
        assert (tag(end), erased, run) == (4, 1, 2)
        assert [e[3] for e in final if e[0] == "SessionCreated"] == [[2, 2]]
    elif family == "G3revoke":
        assert (tag(end), erased, run) == (7, 1, 0)
        assert [e[3] for e in final if e[0] == "ClientRevoked"] == [[1, end[1]]]
    else:
        assert not erased and before == after and kind(end) == 1
    outcome = [j, [None, ":1FA", ":2FA"].index(opened[0]), opened[1][2], kind(target),
               code(opened[2][1]), end[1], tag(end), kind(end), erased, run]
    return d, outcome


def classify(key):
    family, profile = key.split("/")[:2]
    premises = "External service authorization, provider alias integrity and symbolic framing correspondence."
    if family == "G3err":
        premises += " Authenticated provider error encoding and common error-class selector."
    if profile in ("platform", "managed"):
        need = "independent platform CSK provider" if profile == "platform" else "managed CSK extension calls"
        return "open", "Decision 23 and evidence for " + need + " remain open.", premises
    if family in ("G3policy", "G3revoke"):
        return "open", "Server retirement matches. Client notice or timeout and A6b/P2 disposal missing.", premises
    reason = "Protected error class and continuation match." if family == "G3err" else "Service continuation matches."
    return "conditional", "Paired symbolic disclosures agree at every cut. " + reason, premises


def verify(i):
    serial = f"pair{i}"
    entries = old[2*i-2:2*i]
    keys = [r["key"] for r in entries]
    assert keys[0].endswith("/left") and keys[1] == keys[0][:-4] + "right"
    digests = []
    previous = None
    for folder, traces, version in sources:
        (table, l, r), hashes, rawhash = read(folder / (serial + ".sexp"))
        digests.append(rawhash)
        streams = [reconcile(raw, entries[b], traces, version, hashes[b]) for b, raw in enumerate((l, r))]
        merged = streams[0] + streams[1]
        universe = merged + list(map(label, merged))
        # ACL2 remove-duplicates-equal retains the last occurrence.
        assert table == [x for n, x in enumerate(universe) if x not in universe[n+1:]]
        assert len(table) < 256 and streams[0] != streams[1]
        views = [list(map(label, xs)) for xs in streams]
        assert len(views[0]) == len(views[1])
        for cut in range(4, len(views[0])+1):
            assert views[0][:cut] == views[1][:cut]
        assert l[2][-1] == r[2][-1]
        data = keys.copy()
        for b, raw in enumerate((l, r)):
            d, outcome = numbers(raw, 2*i-2+b)
            ids = [256*table.index(x) + table.index(label(x)) for x in streams[b]]
            data.extend(",".join(map(str, row)) for row in (d, outcome, ids, [4, 12]))
        encoded = ("\n".join(data) + "\n").encode()
        assert encoded == (folder / (serial + ".txt")).read_bytes(), serial
        if previous is not None:
            assert previous == encoded, serial
        previous = encoded
    for entry in entries:
        key = entry["key"]
        assert entry["status"] == "open"
        terms = int(entry["g3_terms"])
        status, reason, premises = classify(key)
        predicate = key.split("/")[0] + " W1.7 sanity (symbolic)"
        yield [key, i, "open", status, predicate, "deferred", reason, premises, entry["wb_steps"], terms, 12, 4, terms+13,
               entry["execution_sha256"],
               *(entry[v + suffix] for _, _, v in sources for suffix in ("_raw_sha256", "_trace_sha256")),
               *digests, sha(encoded)]


ledger = [record for i in range(1, 15) for record in verify(i)]
assert len(ledger) == 28 and sum(r[3] == "conditional" for r in ledger) == 12
assert sum(r[12] for r in ledger) == 1270

# Only emit claims for renderings verified in this run. Pin the full original
# ledger even when comparing just its current-renderer columns.
frozen = reference.read_bytes()
assert sha(frozen) == "16a568ec22c8d68dc0ef71bc211956b88ef5708762ab20c2d0b75b638f6b4109"
rows = [line.split("|") for line in frozen.decode().splitlines()]
columns = [i for i, name in enumerate(rows[0]) if len(sources) == 2 or not name.startswith("base_")]
expected = "\n".join("|".join(row[i] for i in columns) for row in rows) + "\n"
header = "|".join(rows[0][i] for i in columns)
actual = header + "\n" + "".join("|".join(map(str, row)) + "\n" for row in ledger)
assert actual == expected, "C3b ledger mismatch"
sys.stdout.buffer.write(actual.encode())
