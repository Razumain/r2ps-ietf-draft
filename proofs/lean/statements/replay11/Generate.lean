import replay11.Evidence
open Replay Statements Coverage

def loadRows (key path : String) : IO (List R) := do
  let input ← IO.FS.readFile ("replay11/data/" ++ path)
  match read11 key input with
  | .error msg => throw (IO.userError (key ++ " " ++ msg))
  | .ok rs => return rs


def preamble := "import replay11.Coverage\nopen Replay Statements Coverage\n" ++
  "set_option maxHeartbeats 8000000\nset_option maxRecDepth 16384\n"


def source (key path g mode axis profile ante proj ident : String) (rs : List R) (n : Nat) (axes : List String) :=
  let args := String.intercalate " " ([g,mode,axis,profile].map quote)
  preamble ++ "namespace " ++ ident ++ "\n" ++
  "def rs : List R := [\n" ++ String.intercalate ",\n" (rs.map R.src) ++ "]\n" ++
  "def pieces : List (List String) := [\n" ++ String.intercalate ",\n" ((tokens11 key rs).map fun ts =>
    "[" ++ String.intercalate "," (ts.map reprStr) ++ "]") ++ "]\n" ++
  "#guard String.join pieces.flatten == include_str " ++ quote ("../../replay11/data/" ++ path) ++ "\n" ++
  "theorem exactInput : tokens11 " ++ quote key ++ " rs = pieces := by rfl\n" ++
  "theorem typed (b : Env) (denote : Nat → Term) : (tr b rs denote).rows.map (fun x => Inventory.signature x.event) = shape rs := by rfl\n" ++
  "theorem missing : gaps rs = " ++ reprStr (gaps rs) ++ " := by decide +kernel\n" ++
  "theorem links (b : Env) (denote : Nat → Term) : Inventory.traceOK (tr b rs denote) = true := by rfl\n" ++
  "theorem manifest : (Inventory.cases[" ++ toString n ++ "]?.map fun c => (c.plan.name,c.values,c.plan.antecedent,c.plan.check)) = some (" ++
   quote g ++ "," ++ reprStr axes ++ "," ++ quote ante ++ "," ++ quote proj ++ ") := by rfl\n" ++
  "theorem projection : projected rs " ++ args ++ " = some (" ++ quote ante ++ "," ++ quote proj ++ ") := by decide +kernel\n" ++
  "theorem evidence " ++ proof11 g mode rs ++ "\n" ++
  String.join (["exactInput","typed","missing","projection","evidence","links","manifest"].map fun n => "#print axioms " ++ n ++ "\n") ++
  (if g == "G8b" then "#print axioms paired\n" else "") ++
  (if g == "G9envelope" then "#print axioms request\n" else "") ++
  (if g == "G3cek" || g == "G3term" then "#print axioms eligible\n" else "") ++
  "end " ++ ident ++ "\n"

def assertIO (b : Bool) (msg : String) : IO Unit := unless b do throw (IO.userError msg)

def status (g : String) :=
  if ["G2unknown","G2forbidden","G4expired","G4transport"].contains g then "unconditional"
  else if ["G5o","G5p","G5free","G5unlock","G7unlock","G5block","G5last","G5finish","G5cancel","G5other","G5expired"].contains g then "incomplete"
  else "conditional"

def main : IO Unit := do
  let list ← IO.FS.readFile "replay11/data/index.psv"
  let index ← IO.FS.readFile "../../report/w1.8/witness-index.psv"
  let witnesses := ((index.splitOn "\n").drop 1).map (·.splitOn "|")
  let mut seen : List String := []
  IO.println "key|rows|typed_history|reference_check|statement_check|antecedent_label|projection_label|finite_check|missing_bindings|W1.8_evidence|branch_check"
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
      assertIO (projected rs g mode axis profile == some (ante,proj)) ("finite mismatch " ++ key)
      let code := source key path g mode axis profile ante proj ident rs (witnesses.findIdx (· == w)) c.values
      IO.FS.writeFile (".lake/ec/" ++ ident ++ ".lean") code
      IO.println (String.intercalate "|" [key,n,if complete rs then "closed" else "parametric",
        "pass",
        assessment11 g, ante, proj, "match", String.intercalate "," (gaps rs), ev, status g])
  assertIO (seen.length == 103) "expected 103 distinct cases"
