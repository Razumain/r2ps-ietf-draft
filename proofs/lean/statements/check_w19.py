#!/usr/bin/env python3
"""Check W1.9 signatures, audit and inventory. Run from proofs/lean/statements."""
from collections import Counter
import hashlib
import itertools
from pathlib import Path
import re
import subprocess
import sys

def read(*cmd):
    return subprocess.check_output(cmd, text=True)

def require(condition, label):
    if not condition:
        raise SystemExit(f"FAILED {label}")

raw = read("git", "cat-file", "blob", "33155bb89b87dcad7ef66b1208493f3a553cf6db")
spec = raw.splitlines()
base = Path("Statements/Base.lean").read_text()
def typ(t):
    return re.sub(r"Set\((\w+)\)", r"(Finset \1)", t.replace("?", "Option "))

for n in range(568, 578):
    name, fields = re.findall(r"\x60([^\x60]+)\x60", spec[n-1])[:2]
    record = f"-- L{n}\nstructure {name} where\n" + "\n".join(
        f"  «{x}» : {typ(y)}" for x, y in (s.split(":") for s in fields.split(", ")))
    require(record + "\n  deriving" in base, name)
events = []
for n in range(585, 649):
    for name, args in re.findall(r"\x60(\w+)\(([^\x60]+)\)\x60", spec[n-1]):
        fields = [s.split(":") for s in args.split(", ")]
        events.append("  | " + name + " " + " ".join(
            f"(«{x}» : {typ(y)})" for x, y in fields) + f" -- L{n}")
require(len(events) == 62 and events == [s for s in base.splitlines()
        if s.startswith("  | ") and " -- L" in s], "event signatures")
print("10 records, 62 payloads and all source locations match")

decls = set()
for file in sorted(Path("Statements").glob("*.lean")) + [Path("Statements.lean")]:
    ns = []
    code = re.sub(r"/\-.*?\-/", "", file.read_text(), flags=re.S)
    for line in code.splitlines():
        if line.startswith("namespace "):
            ns.append(line.split()[1])
        if line.startswith("end "):
            require(ns.pop() == line.split()[1], line)
        m = re.match(r"\s*(?:theorem|lemma)\s+(\S+)", line)
        if m:
            decls.add(".".join(ns + [m[1]]))
checks = re.findall(r"^#print axioms (\S+)", Path("Audit.lean").read_text(), re.M)
require(decls.issubset(checks) and len(checks) == len(set(checks)), "audit coverage")
audit = read("lake", "env", "lean", "Audit.lean")
Path(".lake/w19-axioms.log").write_text(audit)
reports = re.findall(r"^'([^']+)' (?:depends on axioms: \[([^\]]*)\]|does not depend on any axioms)$", audit, re.M)
require(Counter(n for n, _ in reports) == Counter(checks), "transitive reports")
for name, deps in reports:
    require(not deps or set(deps.split(", ")) <= {"propext","Classical.choice","Quot.sound"}, name)
print(len(decls), "theorems,", len(checks)-len(decls), "definitions,", Counter(d for _, d in reports))

listing = read("lake", "env", "lean", "--run", "ListCases.lean")
Path(".lake/w19-list.log").write_text(listing)
got = listing.splitlines()
require(got[:51] == spec[1272:1323], "manifest")
baseline = read("git", "show", "cb4da0f:proofs/report/w1.8/witness-index.psv").splitlines()
axes={"N":["one"],"O":["opq"],"A":["platform","managed"],"F":["opq","platform","managed"],"T":["one","opq","platform","managed"],"D":["request","response"],"B":["left","right"],"C":["success","error"],"K":["first","update","recovery"],"S":["independent","charged","refused"],"U":["s384","mixed"]}
rows = [baseline[0]]
for i, line in enumerate(got[:51], 1273):
    case, ax, steps, ant, test = line.split("|")
    for args in itertools.product(*(axes[x] for x in ax.split())):
        key = "/".join([case, *args])
        k, a, b, counts, sig, refs, bad = got[50+len(rows)].split("|")
        require((k,a,b,sig,refs,bad) == (key,ant,test,"true","true",""), key)
        evidence = baseline[len(rows)].split("|")[8]
        require(evidence in decls, evidence)
        row = "|".join([key, steps, ant, test, counts, sig, refs, evidence, "open"])
        require(row == baseline[len(rows)].split("|",1)[1], key + " drift")
        rows.append(f"{i}|{row}")
require(len(rows) == len(baseline) == 179 and len(got) == 229, "key count")
require(len({r.split("|")[1] for r in rows[1:]}) == 178, "key uniqueness")
index = Path("../../report/w1.8/witness-index.psv")
expected = "\n".join(rows) + "\n"
if sys.argv[1:] == ["--write-index"]:
    index.write_text(expected)
require(index.read_text() == expected, "index")
print("51 manifest rows, 178 distinct ordered keys, line-number-only index change")
for f in [index, Path(".lake/w19-axioms.log"), Path(".lake/w19-list.log")]:
    print(hashlib.sha256(f.read_bytes()).hexdigest(), f)
