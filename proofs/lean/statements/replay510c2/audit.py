"""Audit every explicit theorem, including generated case declarations."""
import re
from pathlib import Path
import sys
base=Path(__file__).parent
wanted=set()
for path in sorted(base.glob("*.lean")):
    if path.name=="Audit.lean":
        continue
    text=path.read_text()
    assert not re.search(r"\b(?:sorry|admit|native_decide|axiom)\b",text),path
    names=[]
    for line in text.splitlines():
        if line.startswith("namespace "):
            names.append(line.split()[1])
        elif line.startswith("end "):
            assert line.split()[1]==names.pop(),line
        else:
            m=re.match(r"^(?:@\[.*?\]\s+)?(?:private )?theorem\s+(\S+)",line)
            if m:
                wanted.add(".".join(names+[m[1]]))
if len(sys.argv)==1:
    print("import replay510c2.G5Cases\nimport replay510c2.G7Cases\n")
    for decl in sorted(wanted):
        print("#print axioms",decl)
else:
    found=set()
    for line in Path(sys.argv[1]).read_text().splitlines():
        m=re.fullmatch(r"'([^']+)' (?:does not depend on any axioms|depends on axioms: \[(.*?)\])",line)
        assert m and m[1] not in found,line
        found.add(m[1])
        if m[2]:
            assert set(m[2].split(", ")) <= {"propext","Classical.choice","Quot.sound"},line
    assert found==wanted and len(found)>=37, (found-wanted,wanted-found)
    print(len(found),"C2 declarations audited")
