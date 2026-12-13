import replay510.C1
import replay510.Evidence
open Statements Replay Replay12 JointReplay W510c

def targets : List String := ["G1a/opq","G1b/opq","G1effect/opq","G2two/platform","G2two/managed","G4a/one/success","G4a/one/error","G4a/opq/success","G4a/opq/error","G4a/platform/success","G4a/platform/error","G4a/managed/success","G4a/managed/error","G4b/one/success","G4b/one/error","G4b/opq/success","G4b/opq/error","G4b/platform/success","G4b/platform/error","G4b/managed/success","G4b/managed/error","G4update/opq","G4update/platform","G4update/managed","G9reject/one"]

def preamble := "import replay510.C1\nimport replay510.Evidence\n" ++
  "open Statements Replay Replay12 JointReplay W510c\n" ++
  "set_option maxHeartbeats 16000000\nset_option maxRecDepth 32768\n"

def modesProof (g : String) (rs : Rows12) : String := Id.run do
  let privateCall := g == "G2two"
  let n := if privateCall then "3" else "1"
  let rx := if privateCall then "34" else "4"
  let view := "(modeView " ++ quote g ++ " ⟨" ++ rx ++ "⟩ " ++ n ++ ")"
  let tr := "(tr12 (interpret b " ++ quote g ++ " rs12) rs12)"
  let q := "(decoded " ++ quote g ++ " " ++ n ++ ")"
  let i := "⟨" ++ n ++ "⟩"
  let call := " " ++ i ++ " ⟨" ++ rx ++ "⟩ "
  let pre := "(b : Env) :\n  "
  let mode := if privateCall then ".two" else ".one"
  let handler := if privateCall then "⟨privateType.val⟩" else "⟨0⟩"
  let recRow := if privateCall then "33" else "3"
  let envelope := if privateCall then "34" else "4"
  let signature := if privateCall then "35" else "5"
  let checked := if privateCall then "36" else "6"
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

def flightSource (x : Flight) :=
  "(" ++ String.intercalate "," [toString x.send,toString x.reply,toString x.serial,
    toString x.service,if x.mode = .two then ".two" else ".one",
    if x.result = .success then ".success" else ".error"] ++ ")"

def branch (g : String) (rs : Rows12) : String :=
  if g == "G2two" then modesProof g rs
  else if g == "G1a" then
    ": C1.scope rs12 = true ∧ Transport.G1a Auth.config (C1.auth rs12 true) := by\n" ++
    "  have h : C1.auth rs12 true = Auth.pair := by decide +kernel\n" ++
    "  rw [h]\n  exact ⟨by decide +kernel,Auth.origin⟩"
  else if g == "G1b" then
    ": C1.scope rs12 = true ∧ Transport.ServerAnte Auth.config (C1.auth rs12 false) Auth.accepted ∧\n" ++
    "    Transport.G1b Auth.config (C1.auth rs12 false) ∧ Transport.G2 Auth.config (C1.auth rs12 false) := by\n" ++
    "  have h : C1.auth rs12 false = Auth.received := by decide +kernel\n" ++
    "  rw [h]\n  exact ⟨by decide +kernel,Auth.reached,Auth.liveFactor,Auth.modeDecisions⟩"
  else if g == "G1effect" then
    ": C1.scope rs12 = true ∧ Transport.ServerAnte Auth.config (C1.auth rs12 false) Auth.accepted ∧\n" ++
    "    Transport.G1b Auth.config (C1.auth rs12 false) ∧ Auth.config.effectContract Auth.accepted.id ⟨3⟩ ∧\n" ++
    "    ∀ tail db, sinkFrame tail db → Transport.G1effect Auth.config ⟨(C1.auth rs12 false).rows ++ tail⟩ := by\n" ++
    "  have h : C1.auth rs12 false = Auth.received := by decide +kernel\n" ++
    "  rw [h]\n  refine ⟨by decide +kernel,Auth.reached,Auth.liveFactor,rfl,externalCommit _ _ ?_⟩\n" ++
    "  intro i id a op e\n  simp [Has,Auth.received,Auth.login,Auth.checks,Flight.row,serviceRow]"
  else if g == "G9reject" then
    ": ∃ t, C1.failure rs12 = some t ∧ W789.MustReject Reject.adapter t ⟨6⟩ ⟨4⟩ ∧\n" ++
    "    W789.G9reject Reject.adapter t := ⟨Reject.history,by decide +kernel,Reject.invalid,Reject.noCommit⟩"
  else
    let xs := (C1.flights rs).getD []
    let last := xs.getLast?.getD default
    ": ∃ xs, C1.flights rs12 = some xs ∧ Flight.complete xs := by\n" ++
    "  refine ⟨[" ++ String.intercalate "," (xs.map flightSource) ++ "],rfl,?_⟩\n" ++
    "  exact Flight.certify (by decide +kernel) (x := " ++ flightSource last ++ ") (by decide +kernel)"

def source (key g ident : String) (rs : Rows12) :=
  preamble ++ "namespace C1_" ++ ident ++ "\n" ++
  "def rs12 : Rows12 := [\n" ++ String.intercalate ",\n" (rs.map R12.src) ++ "]\n" ++
  "def pieces : List (List String) := [\n" ++ String.intercalate ",\n" ((tokens12 key rs).map fun ts =>
    "[" ++ String.intercalate "," (ts.map reprStr) ++ "]") ++ "]\n" ++
  "#guard String.join pieces.flatten == include_str " ++ quote ("../../replay510/data/" ++ ident ++ ".jsonl") ++ "\n" ++
  "theorem exactInput : tokens12 " ++ quote key ++ " rs12 = pieces := by rfl\n" ++
  "theorem evidence " ++ branch g rs ++ "\n" ++
  "#print axioms exactInput\n#print axioms evidence\nend C1_" ++ ident ++ "\n"

def main : IO Unit := do
  for key in targets do
    let ident := key.replace "/" "_"
    let bytes ← IO.FS.readFile ("replay510/data/" ++ ident ++ ".jsonl")
    let .ok rs := read12 key bytes | throw (IO.userError key)
    let g := (key.splitOn "/").headD ""
    IO.FS.writeFile (".lake/c1/" ++ ident ++ ".lean") (source key g ident rs)
    IO.println key
