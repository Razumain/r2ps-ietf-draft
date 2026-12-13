import replay510.Evidence
open Statements Replay Replay12 JointReplay

def targets : List String := ["G2one/one","G2two/opq","G2unknown/one","G2forbidden/one","G5o/opq","G5free/opq","G5last/opq","G5unlock/opq","G5cancel/opq","G5finish/opq","G7unlock/opq"]

def preamble := "import replay510.Evidence\nopen Statements Replay Replay12 JointReplay\n" ++
  "set_option maxHeartbeats 16000000\nset_option maxRecDepth 32768\n"

def modesProof (g : String) (rs : Rows12) : String := Id.run do
  let privateCall := g == "G2two"
  let n := if privateCall then "3" else "1"
  let rx := if privateCall then "36" else "4"
  let view := "(modeView " ++ quote g ++ " ⟨" ++ rx ++ "⟩ " ++ n ++ ")"
  let tr := "(tr12 (interpret b " ++ quote g ++ " rs12) rs12)"
  let q := "(decoded " ++ quote g ++ " " ++ n ++ ")"
  let i := "⟨" ++ n ++ "⟩"
  let call := " " ++ i ++ " ⟨" ++ rx ++ "⟩ "
  let pre := "(b : Env) :\n  "
  if g == "G2unknown" || g == "G2forbidden" then
    let row := (Replay12.tagged rs "Rejected").headD default
    let deny := if g == "G2unknown" then
      "policyModes " ++ q ++ ".type = none"
      else q ++ ".mode ∉ (⟨[Mode.two]⟩ : Finset Mode) ∧ policyModes " ++ q ++ ".type = some ⟨[.two]⟩"
    return pre ++ "Transport.G2 " ++ view ++ " " ++ tr ++ " ∧\n  " ++
      "Transport.Receipt " ++ tr ++ " ⟨1⟩ ⟨4⟩ party.server ∧\n  Has " ++ tr ++
      " ⟨1⟩ " ++ idx row.id ++ " " ++ typedTerm row ++ " ∧\n  " ++ deny ++
      " := by\n  refine ⟨?_,⟨⟨1⟩,⟨(V.s \"c0\").code⟩,b.hidden 4 \"wire\",by decide,List.mem_of_getElem? (i := 3) rfl⟩," ++
      rowProof row ++ "," ++ (if g == "G2unknown" then "rfl" else "by decide,rfl") ++ "⟩\n" ++
      "  have absent : (" ++ tr ++ ".rows.all fun r => match r.event with\n" ++
      "      | .Dispatch .. | .ServiceAccepted .. => false | _ => true) = true := rfl\n" ++
      "  constructor\n  · intro j id r c h ev\n    have no := List.all_eq_true.mp absent _ ev\n    contradiction\n" ++
      "  · intro j id r q task now ev\n    have no := List.all_eq_true.mp absent _ ev\n    contradiction"
  let mode := if privateCall then ".two" else ".one"
  let handler := if privateCall then "⟨privateType.val⟩" else "⟨0⟩"
  let recRow := if privateCall then "35" else "3"
  let envelope := if privateCall then "36" else "4"
  let signature := if privateCall then "37" else "5"
  let checked := if privateCall then "38" else "6"
  let step := fun j => "List.mem_of_getElem? (i := " ++ j ++ ") rfl"
  let event := fun j => "⟨" ++ i ++ ",⟨" ++ toString (j.toNat!.succ) ++ "⟩,by decide," ++ step j ++ "⟩"
  let ev := (Replay12.tagged rs "Dispatch").headD default
  let a := (Replay12.tagged rs "ServiceAccepted").headD default
  let task := if privateCall then "(some ⟨(V.n 1).code⟩)" else "none"
  return pre ++ "Has " ++ tr ++ " " ++ i ++ " " ++ idx ev.id ++ " (.Dispatch ⟨" ++ rx ++ "⟩ party.ctx " ++ handler ++ ") ∧\n  " ++
    "Has " ++ tr ++ " " ++ i ++ " " ++ idx a.id ++ " (.ServiceAccepted ⟨" ++ rx ++ "⟩ " ++ q ++ " " ++ task ++ " ⟨100⟩) ∧\n  " ++
    "Transport.DecisionOK " ++ view ++ " " ++ tr ++ call ++ "party.ctx " ++ handler ++ " " ++ q ++
    " := by\n  refine ⟨" ++ rowProof ev ++ "," ++ rowProof a ++ ",⟨rfl,rfl,⟨" ++ i ++
    ",⟨(V.s \"c0\").code⟩,b.hidden " ++ rx ++ " \"wire\",by decide," ++ step recRow ++ "⟩,⟨" ++ q ++
    ".headerHash," ++ event envelope ++ ",rfl⟩,rfl," ++ event signature ++ "⟩,⟨rfl,rfl,rfl⟩," ++
    q ++ ",⟨[" ++ mode ++ "]⟩,rfl,(fun _ h => Option.some.inj h),rfl,rfl,rfl,rfl,by decide," ++
    event checked ++ ",⟨" ++ q ++ ".headerHash," ++ event envelope ++ "⟩,?_⟩\n  " ++
    (if privateCall then "exact fun _ => ⟨session,rfl,rfl,rfl,rfl⟩" else "intro h; contradiction")

def branch (g : String) (rs : Rows12) :=
  if g.startsWith "G2" then modesProof g rs
  else if g == "G5unlock" || g == "G7unlock" then (proof12 g "opq" rs).replace "Has, shape" "Has, shape, event12, Coverage.event11, Payload.event"
  else
    let last := (Replay12.tagged rs "EvaluationReleased").getLast?.getD default
    let tr := "(tr12 (ledger blank rs12) rs12)"
    let ch := (last.arg "charge").src
    ":\n  Has " ++ tr ++ " " ++ idx last.stamp ++ " " ++ idx last.id ++
    " (.EvaluationReleased ((ledger blank rs12).getCharge " ++ ch ++ ") ⟨" ++ toString last.id ++ "⟩) ∧\n  " ++
    "G5.Sample.allPrefixes " ++ tr ++ " G5.Sample.budget = true :=\n  ⟨" ++ rowProof last ++ ",by decide +kernel⟩"

def source (key g ident : String) (rs : Rows12) :=
  preamble ++ "namespace WB_" ++ ident ++ "\n" ++
  "def rs12 : Rows12 := [\n" ++ String.intercalate ",\n" (rs.map R12.src) ++ "]\n" ++
  "def pieces : List (List String) := [\n" ++ String.intercalate ",\n" ((tokens12 key rs).map fun ts =>
    "[" ++ String.intercalate "," (ts.map reprStr) ++ "]") ++ "]\n" ++
  "#guard String.join pieces.flatten == include_str " ++ quote ("../../replay510/data/" ++ ident ++ ".jsonl") ++ "\n" ++
  "theorem exactInput : tokens12 " ++ quote key ++ " rs12 = pieces := by rfl\n" ++
  "theorem evidence " ++ branch g rs ++ "\n" ++
  "#print axioms exactInput\n#print axioms evidence\nend WB_" ++ ident ++ "\n"

def main : IO Unit := do
  for key in targets do
    let ident := key.replace "/" "_"
    let bytes ← IO.FS.readFile ("replay510/data/" ++ ident ++ ".jsonl")
    let .ok rs := read12 key bytes | throw (IO.userError key)
    let g := (key.splitOn "/").headD ""
    IO.FS.writeFile (".lake/replay510/" ++ ident ++ ".lean") (source key g ident rs)
    IO.println key
