import replay510.Evidence

open Statements Replay Replay12 JointReplay

namespace Replay510d

def blockCase := "G5block/opq"
def cancelCase := "G5cancel/opq"

-- This export labels the block "blocked". Expiry is the outcome of the
-- settlement of the fourth charge in the same commit, rather than the
-- reason attached to the Block event.
def blockEvidence (settlement block : R12) : String :=
  "def history : History := tr12 (ledger blank rs12) rs12\n" ++
  "theorem evidence :\n" ++
  "  Has history ⟨9⟩ " ++ idx settlement.id ++
    " (.AttemptSettled (G5.Sample.charge 4 0 1) .expiry (G5.Sample.cnt 0 4 1) (G5.Sample.cnt 0 4 1)) ∧\n" ++
  "  Has history ⟨9⟩ " ++ idx block.id ++ " (.Block G5.Sample.opq ⟨(V.s \"blocked\").code⟩) ∧\n" ++
  "  G5.owned history G5.Sample.opq = true ∧\n" ++
  "  G5.Sample.allPrefixes history G5.Sample.budget = true ∧\n" ++
  "  (([8, 9] : List Nat).map fun i =>\n" ++
  "    let t := G5.through history ⟨i⟩\n" ++
  "    let s := G5.Sample.opq\n" ++
  "    (G5.activeAfter t s ⟨i⟩, G5.r t s ⟨0⟩, G5.c t s ⟨0⟩, G5.h t s ⟨0⟩)) =\n" ++
  "    [(⟨0⟩, 4, 4, 1), (⟨0⟩, 4, 4, 1)] ∧\n" ++
  "  (history.rows.all fun row => if row.idx.val ≥ 9 then match row.event with\n" ++
  "    | .AttemptReserved .. | .EvaluationReleased .. | .FactorCompleted .. | .BudgetReopened .. => false\n" ++
  "    | _ => true else true) = true := by\n" ++
  "  exact ⟨" ++ rowProof settlement ++ ", " ++ rowProof block ++
    ", by decide +kernel, by decide +kernel, by decide +kernel, by decide +kernel⟩\n"

def cancelEvidence (release lock settlement admin reopen receipt reject : R12) : String :=
  let observed := "(tr12 (ledger b rs12) rs12)"
  let has := fun (history : String) (row : R12) (event : String) =>
    "  Has " ++ history ++ " " ++ idx row.stamp ++ " " ++ idx row.id ++ " " ++ event ++ " ∧\n"
  let opq := " G5.Sample.opq "
  let charge := "(G5.Sample.charge 2 0 0)"
  let before := "(G5.Sample.cnt 0 2 0)"
  let after := "(G5.Sample.cnt 0 2 1)"
  let receiptProof := "⟨⟨5⟩, ⟨(V.s \"c0\").code⟩, b.hidden " ++ toString receipt.id ++
    " \"wire\", by decide, " ++ rowProof receipt ++ "⟩"
  "def history : History := tr12 (ledger blank rs12) rs12\n" ++
  "theorem evidence (b : Env) :\n" ++
  has "history" release ("(.EvaluationReleased " ++ charge ++ " " ++ idx release.id ++ ")") ++
  has "history" lock ("(.Lock" ++ opq ++ "⟨(V.n 1).code⟩ none)") ++
  has "history" settlement ("(.AttemptSettled " ++ charge ++ " .cancel " ++ before ++ " " ++ after ++ ")") ++
  has "history" admin ("(.AdminUnlock" ++ opq ++ "⟨(V.n 1).code⟩ ⟨(V.n 4).code⟩)") ++
  has "history" reopen ("(.BudgetReopened" ++ opq ++ "⟨(V.s \"admin\").code⟩ " ++ before ++ " " ++ after ++ ")") ++
  "  Transport.Receipt " ++ observed ++ " ⟨5⟩ " ++ idx receipt.id ++ " party.server ∧\n" ++
  has observed reject ("(.Rejected " ++ idx receipt.id ++ " ⟨(V.s \"decision\").code⟩ ⟨(V.s \"refused\").code⟩)") ++
  "  G5.owned history" ++ opq ++ "= true ∧\n" ++
  "  G5.Sample.allPrefixes history G5.Sample.budget = true ∧\n" ++
  "  (([3, 5] : List Nat).map fun i =>\n" ++
  "    let t := G5.through history ⟨i⟩\n" ++
  "    let s := G5.Sample.opq\n" ++
  "    (G5.activeAfter t s ⟨i⟩, G5.r t s ⟨0⟩, G5.c t s ⟨0⟩, G5.h t s ⟨0⟩)) =\n" ++
  "    [(⟨0⟩, 2, 2, 0), (⟨0⟩, 2, 2, 1)] ∧\n" ++
  "  (history.rows.all fun row => if row.idx.val ≥ 4 then match row.event with\n" ++
  "    | .AttemptReserved .. | .EvaluationReleased .. | .FactorCompleted .. | .SessionCreated .. => false\n" ++
  "    | _ => true else true) = true := by\n" ++
  "  exact ⟨" ++ String.intercalate ", " ([release, lock, settlement, admin, reopen].map rowProof) ++
    ", " ++ receiptProof ++ ", " ++ rowProof reject ++
    ", by decide +kernel, by decide +kernel, by decide +kernel, by decide +kernel⟩\n"

def blockBranch (rs : Rows12) : Read String := do
  let [settlement] := (Replay12.tagged rs "AttemptSettled").filter (·.arg "outcome" == .s "expiry")
    | throw "expected a single expiry settlement"
  let [block] := Replay12.tagged rs "Block"
    | throw "expected a single permanent block"
  require (settlement.ctx == "c0" && block.ctx == "c0" && settlement.stamp == 9 &&
    block.stamp == 9 && settlement.id < block.id && settlement.f "blocked" == .b true &&
    settlement.f "busy" == .b false && settlement.arg "charge" == .n 4 &&
    block.arg "reason" == .s "blocked") "wrong final closure"
  return blockEvidence settlement block

def cancelBranch (rs : Rows12) : Read String := do
  let atStamp := fun i tag => (Replay12.tagged rs tag).filter (·.stamp == i)
  let [release] := atStamp 3 "EvaluationReleased" | throw "missing pending release"
  let [lock] := atStamp 3 "Lock" | throw "missing lock"
  let [settlement] := atStamp 4 "AttemptSettled" | throw "missing cancellation"
  let [admin] := atStamp 4 "AdminUnlock" | throw "missing unlock"
  let [reopen] := atStamp 4 "BudgetReopened" | throw "missing reopening"
  let [receipt] := atStamp 5 "RequestReceived" | throw "missing late receipt"
  let [reject] := atStamp 5 "Rejected" | throw "missing late rejection"
  require ([release, lock, settlement, admin, reopen, receipt, reject].all (·.ctx == "c0") &&
    settlement.id < admin.id && admin.id < reopen.id && receipt.id < reject.id &&
    release.arg "charge" == settlement.arg "charge" && settlement.f "busy" == .b false)
    "wrong cancellation sequence"
  return cancelEvidence release lock settlement admin reopen receipt reject

def source (key ident : String) (rs : Rows12) (branch : String) : String :=
  let pieces := (tokens12 key rs).map fun ts => "[" ++ String.intercalate "," (ts.map reprStr) ++ "]"
  "import replay510.Evidence\nopen Statements Replay Replay12 JointReplay\n" ++
    "set_option maxHeartbeats 16000000\nset_option maxRecDepth 32768\n" ++
    "namespace WB_" ++ ident ++ "\n" ++
    "def rs12 : Rows12 := [\n" ++ String.intercalate ",\n" (rs.map R12.src) ++ "]\n" ++
    "def pieces : List (List String) := [\n" ++ String.intercalate ",\n" pieces ++ "]\n" ++
    "#guard String.join pieces.flatten == include_str " ++ quote ("../../replay510/data/" ++ ident ++ ".jsonl") ++ "\n" ++
    "theorem exactInput : tokens12 " ++ quote key ++ " rs12 = pieces := by rfl\n" ++
    branch ++
    "#print axioms exactInput\n#print axioms evidence\nend WB_" ++ ident ++ "\n"

def writeProof (key : String) (branch : Rows12 → Read String) : IO Unit := do
  let ident := key.replace "/" "_"
  let bytes ← IO.FS.readFile ("replay510/data/" ++ ident ++ ".jsonl")
  let result := do
    let rows ← read12 key bytes
    return source key ident rows (← branch rows)
  let proof ← match result with
    | .ok proof => pure proof
    | .error err => throw (IO.userError (key ++ ": " ++ err))
  IO.FS.writeFile (".lake/replay510d/" ++ ident ++ ".lean") proof

end Replay510d

def main : IO Unit := do
  Replay510d.writeProof Replay510d.blockCase Replay510d.blockBranch
  Replay510d.writeProof Replay510d.cancelCase Replay510d.cancelBranch
  -- The fixed generator already listed the cancellation case.
  IO.println Replay510d.blockCase
