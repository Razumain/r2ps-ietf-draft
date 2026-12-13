import replay510c1c.Proof
import replay510c1c.Client
import replay510c1c.Frame
open Statements Replay Replay12 W510c

def suiteKeys : List String := ["G9envelope/one/success/s384","G9envelope/one/error/s384","G9envelope/opq/success/s384","G9envelope/opq/error/s384","G9envelope/platform/success/s384","G9envelope/platform/error/s384","G9envelope/managed/success/s384","G9envelope/managed/error/s384","G9factor/opq/s384","G9factor/platform/s384","G9factor/managed/s384","G9envelope/one/success/mixed","G9envelope/one/error/mixed","G9envelope/opq/success/mixed","G9envelope/opq/error/mixed","G9envelope/platform/success/mixed","G9envelope/platform/error/mixed","G9envelope/managed/success/mixed","G9envelope/managed/error/mixed","G9factor/opq/mixed","G9factor/platform/mixed","G9factor/managed/mixed"]
def pairKeys := ["G8a/one/success","G8a/one/error","G8a/opq/success","G8a/opq/error"]
def allKeys := pairKeys ++ suiteKeys ++ ["G4a/one/success","G4a/one/error","G4a/opq/success","G4a/opq/error","G4b/one/success","G4b/one/error","G4b/opq/success","G4b/opq/error","G4update/opq","G4expired/opq"]
def preamble := "import replay510c1c.Proof\nimport replay510c1c.Client\nimport replay510c1c.Frame\nopen Statements Replay Replay12 W510c\n" ++
  "set_option maxHeartbeats 32000000\nset_option maxRecDepth 32768\n"

def flightSource (x : Flight) :=
  "(" ++ String.intercalate "," [toString x.send,toString x.reply,toString x.serial,
    toString x.service,if x.mode = .two then ".two" else ".one",
    if x.result = .success then ".success" else ".error"] ++ ")"

def branch (key : String) (rs : Rows12) : String :=
  if pairKeys.contains key then
    let two := toString (key.contains "/opq/")
    let err := toString (key.endsWith "/error")
    ": Scoped.consistent " ++ two ++ " " ++ err ++ " rs12 logRows = true ∧\n" ++
      "    ∀ cfg, Scoped.provisioning cfg → ∀ v, (" ++ two ++ " = true → Scoped.frame v) → W789.G8a (Scoped.adapter cfg rs12 logRows v) (Scoped.hist " ++ two ++ " rs12) := by\n" ++
      "  exact ⟨by decide +kernel, Scoped.separation (by decide +kernel)⟩"
  else if !suiteKeys.contains key then
    let late := key == "G4expired/opq"
    let xs := (C1.flights (if late then rs.take 32 else rs)).getD []
    let last := xs.getLast?.getD default
    let src := if late then "(rs12.take 32)" else "rs12"
    ": ∃ xs, C1.flights " ++ src ++ " = some xs ∧ Serial.continuous xs" ++
      (if late then " ∧ ∃ t, Serial.delayed rs12 = some t ∧ Serial.timedOut xs t" else "") ++ " := by\n" ++
      "  refine ⟨[" ++ String.intercalate "," (xs.map flightSource) ++ "],rfl,?_" ++
      (if late then ",Serial.late,by decide +kernel,Serial.expiry (by decide +kernel)" else "") ++ "⟩\n" ++
      "  exact Serial.transfer (Flight.certify (by decide +kernel) (x := " ++ flightSource last ++ ") (by decide +kernel))"
  else
  let k := quote key
  ": (Axis.groups rs12).flatten = rs12 ∧ Axis.check " ++ k ++ " rs12 = true ∧\n" ++
  "    ∀ g ∈ Axis.groups rs12, Axis.shape " ++ k ++ " g = true ∧\n" ++
  "      W789.G9 (Axis.adapter " ++ k ++ " g) (Axis.history g) := by\n" ++
  "  have h : Axis.check " ++ k ++ " rs12 = true := by decide +kernel\n" ++
  "  exact ⟨rfl,h,Axis.allStages h⟩"

def path (key : String) := if suiteKeys.contains key then "replay510c1c/data/" else "replay510/data/"

def source (key ident : String) (rs : Rows12) (extra : String) :=
  preamble ++ "namespace U_" ++ ident ++ "\n" ++
  "def rs12 : Rows12 := [\n" ++ String.intercalate ",\n" (rs.map R12.src) ++ "]\n" ++
  "def pieces : List (List String) := [\n" ++ String.intercalate ",\n" ((tokens12 key rs).map fun ts =>
    "[" ++ String.intercalate "," (ts.map reprStr) ++ "]") ++ "]\n" ++
  "#guard String.join pieces.flatten == include_str " ++ quote ("../../" ++ path key ++ ident ++ ".jsonl") ++ "\n" ++
  extra ++ "theorem exactInput : tokens12 " ++ quote key ++ " rs12 = pieces := by rfl\n" ++
  "theorem evidence " ++ branch key rs ++ "\n" ++
  "#print axioms exactInput\n#print axioms evidence\nend U_" ++ ident ++ "\n"

def main : IO Unit := do
  for key in allKeys do
    let ident := key.replace "/" "_"
    let bytes ← IO.FS.readFile (path key ++ ident ++ ".jsonl")
    let .ok rs := read12 key bytes | throw (IO.userError key)
    let mut extra := ""
    if pairKeys.contains key then
      let file := "replay510c1c/lookups/" ++ ident ++ ".txt"
      let contents ← IO.FS.readFile file
      let log := (contents.trimAscii.toString.splitOn "\n").map fun l => l.toList.map fun c => c.toNat - 48
      unless Scoped.render log == contents do throw (IO.userError file)
      extra := "def logRows : Scoped.Log := " ++ reprStr log ++ "\n" ++
        "#guard Scoped.render logRows == include_str " ++ quote ("../../" ++ file) ++ "\n"
    IO.FS.writeFile (".lake/replay510c1c/" ++ ident ++ ".lean") (source key ident rs extra)
    IO.println key
