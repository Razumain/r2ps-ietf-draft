"""Propose literals from the ACL2 numeric serialization. Lean rechecks them."""
from pathlib import Path
import json
import sys

out = Path(sys.argv[1])
for i in range(1, 15):
    name = f"pair{i}"
    left, right, *rows = (out / "data" / (name + ".txt")).read_text().splitlines()
    nums = [[int(n) for n in row.split(',')] for row in rows]
    if len(nums) != 8 or nums[0][:2] != [i, 0] or nums[4][:2] != [i, 1]:
        raise ValueError(name)
    titles = json.dumps(left + "\n" + right + "\n")
    src = f'''import Statements.W510c3b
open Statements Privacy W510c3b
set_option maxHeartbeats 32000000
set_option maxRecDepth 65536
namespace CB_{name}
def d : Data := {nums}
def text := {titles} ++ String.join (d.map fun row =>
  String.intercalate "," (row.map toString) ++ "\\n")
theorem exactInput : text = (include_str "data/{name}.txt") := by decide +kernel

theorem observer :
    actual d false ≠ actual d true ∧
    view [] obs (history d false) (chan d).horizon = actual d false ∧
    view [] obs (history d true) (chan d).horizon = actual d true ∧
    (actual d false).map label = (actual d true).map label := by decide +kernel

theorem cuts (n : Nat) :
    ((actual d false).take n).map label = ((actual d true).take n).map label :=
  projectedCuts observer.2.2.2 n

theorem outcomes :
    line d false 1 = expected d false ∧ line d true 1 = expected d true ∧
    (line d false 1).set 4 0 = (line d true 1).set 4 0 := by decide +kernel

theorem legal (p : Provider) (externalFacts : needs p d) (b output : Bool) :
    Privacy.trialOK (api p d) b (trial d b output) := by
  cases b <;> dsimp only [Privacy.trialOK, api, trial, scheduled, rules, test] <;>
    refine ⟨rfl, ?_, ⟨?_, ?_, ?_, ?_, trivial⟩, ?_, ⟨externalFacts, ?_⟩, ?_, ?_, scopedQueries p ?_, ?_⟩ <;>
    decide +kernel
#print axioms exactInput
#print axioms observer
#print axioms cuts
#print axioms outcomes
#print axioms legal
end CB_{name}
'''
    (out / (name + '.lean')).write_text(src)
