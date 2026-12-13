import replay.Reader
import replay.Branches
import replay.Link
open Replay Statements

def loadRows (key path : String) : IO (List R) := do
  let input ← IO.FS.readFile ("replay/data/" ++ path)
  match readTrace key input with
  | .error msg => throw (IO.userError (key ++ " " ++ msg))
  | .ok rs => return rs


def preamble := "import replay.Project\nimport replay.Link\nopen Replay Statements\n" ++
  "set_option maxHeartbeats 8000000\nset_option maxRecDepth 16384\n"


def referenceProof (g : String) (rs : Rows) : String :=
  let p := pick rs "PendingCreated"
  let sent := pick rs "ClientSend"
  if g == "G4transport" then
    "theorem links (b : Env) : Inventory.traceOK (history b rs) = false := by
   change Inventory.traceOK ⟨[⟨⟨1⟩,⟨1⟩,.PendingCreated (b.getPending (.n 1))⟩,
       ⟨⟨2⟩,⟨2⟩,.TrustChecked ⟨(V.s \"client0\").code⟩ ⟨(V.s \"local-transport\").code⟩ (b.getTarget (.n 1)) ⟨5⟩ false⟩]⟩ = false
   simp [Inventory.traceOK,Inventory.rowOK,Inventory.link,Inventory.signature]\n"
  else if count rs "PendingCreated" == 0 then
    "theorem links (b : Env) : Inventory.traceOK (history b rs) = true := by rfl\n"
  else
    "theorem links (b : Env) (h : (b.getPending (.n 1)).sent = ⟨" ++ toString sent.id ++ "⟩) :
    Inventory.traceOK (history b rs) = true := by
  have residual : Inventory.traceOK (history b rs) = Inventory.rowOK (history b rs)
    ⟨⟨8⟩,⟨" ++ toString p.id ++ "⟩,.PendingCreated (b.getPending (.n 1))⟩ := Bool.and_true _
  rw [residual]
  simp only [Inventory.rowOK, Inventory.link, h]
  rfl\n"

def source (key path g mode axis profile ante proj ident : String) (rs : List R) (n : Nat) (axes : List String) :=
  let args := String.intercalate " " ([g,mode,axis,profile].map quote)
  preamble ++ "namespace " ++ ident ++ "\n" ++
  "def rs : List R := [\n" ++ String.intercalate ",\n" (rs.map R.src) ++ "]\n" ++
  "def pieces : List (List String) := [\n" ++ String.intercalate ",\n" ((chunks key rs).map fun ts =>
    "[" ++ String.intercalate "," (ts.map reprStr) ++ "]") ++ "]\n" ++
  "#guard String.join pieces.flatten == include_str " ++ quote ("../../replay/data/" ++ path) ++ "\n" ++
  "theorem exactInput : chunks " ++ quote key ++ " rs = pieces := by rfl\n" ++
  "theorem typed (b : Env) : substantiated b rs := by rfl\n" ++
  "theorem missing : gaps rs = " ++ reprStr (gaps rs) ++ " := by decide +kernel\n" ++
  referenceProof g rs ++
  "theorem manifest : (Inventory.cases[" ++ toString n ++ "]?.map fun c => (c.plan.name,c.values,c.plan.antecedent,c.plan.check)) = some (" ++
   quote g ++ "," ++ reprStr axes ++ "," ++ quote ante ++ "," ++ quote proj ++ ") := by rfl\n" ++
  "theorem projection : project rs " ++ args ++ " = some (" ++ quote ante ++ "," ++ quote proj ++ ") := by decide +kernel\n" ++
  "theorem evidence " ++ branch g rs ++ "\n" ++
  String.join (["exactInput","typed","missing","projection","evidence","links","manifest"].map fun n => "#print axioms " ++ n ++ "\n") ++
  "end " ++ ident ++ "\n"

def assertIO (b : Bool) (msg : String) : IO Unit := unless b do throw (IO.userError msg)

def main : IO Unit := do
  let list ← IO.FS.readFile "replay/data/index.psv"
  let index ← IO.FS.readFile "../../report/w1.8/witness-index.psv"
  let witnesses := ((index.splitOn "\n").drop 1).map (·.splitOn "|")
  let mut seen : List String := []
  IO.println "key|rows|typed_history|reference_check|statement_check|antecedent_label|projection_label|finite_check|missing_bindings|W1.8_evidence"
  for l in (list.splitOn "\n").drop 1 do
    if !l.isEmpty then
      let [key,path,n,_,publications,_] := l.splitOn "|" | throw (IO.userError l)
      let [c] := Inventory.cases.filter (·.key == key) | throw (IO.userError key)
      let [w] := witnesses.filter (fun row => row[1]? == some key) | throw (IO.userError key)
      let [_,_,_,ante,proj,_,_,_,ev,_] := w | throw (IO.userError key)
      let ident := key.replace "/" "_"
      assertIO (!seen.contains ident && path == "traces/" ++ ident ++ ".jsonl" &&
        c.plan.antecedent == ante && c.plan.check == proj) key
      seen := ident :: seen
      let rs ← loadRows key path
      let g :: mode :: axes := key.splitOn "/" | throw (IO.userError key)
      let axis := axes.headD ""
      let profile := axes[1]?.getD ""
      assertIO (n == toString rs.length && publications == toString (erase rs).length) key
      assertIO (project rs g mode axis profile == some (ante,proj)) ("finite mismatch " ++ key)
      let code := source key path g mode axis profile ante proj ident rs (witnesses.findIdx (· == w)) c.values
      IO.FS.writeFile (".lake/ln4/" ++ ident ++ ".lean") code
      IO.println (String.intercalate "|" [key,n,if complete rs then "closed" else "parametric",
        if g == "G4transport" then "fail" else if count rs "PendingCreated" > 0 then "needs Pending.sent" else "pass",
        assessment g, ante, proj, "match", String.intercalate "," (gaps rs), ev])
  assertIO (seen.length == 103) "expected 103 distinct cases"
