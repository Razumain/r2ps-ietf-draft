import replay12.Evidence
open Replay Replay12 Statements Coverage

def checked {α : Type} (outcome : Read α) (key : String) : IO α :=
  match outcome with
  | .error msg => throw (IO.userError (key ++ " " ++ msg))
  | .ok value => pure value

def preamble := "import replay12.Evidence\nopen Replay Replay12 Statements Coverage\n" ++
  "set_option maxHeartbeats 8000000\nset_option maxRecDepth 16384\n"

def source (key path g mode axis profile ante proj ident : String) (rs : Rows12)
    (n : Nat) (axes : List String) :=
  let args := String.intercalate " " ([g,mode,axis,profile].map quote)
  preamble ++ "namespace " ++ ident ++ "\n" ++
  "def rs12 : Rows12 := [\n" ++ String.intercalate ",\n" (rs.map R12.src) ++ "]\n" ++
  "def rs : Rows := rs12.filterMap R12.legacy\n" ++
  "def pieces : List (List String) := [\n" ++ String.intercalate ",\n" ((tokens12 key rs).map fun ts =>
    "[" ++ String.intercalate "," (ts.map reprStr) ++ "]") ++ "]\n" ++
  "#guard String.join pieces.flatten == include_str " ++ quote ("../../replay12/data/" ++ path) ++ "\n" ++
  "theorem exactInput : tokens12 " ++ quote key ++ " rs12 = pieces := by rfl\n" ++
  "theorem typed (b : Env) (denote : Nat → Term) : (tr12 b rs12 denote).rows.map (fun x => Inventory.signature x.event) = shape12 rs12 := by rfl\n" ++
  "theorem missing : gaps12 rs12 = " ++ reprStr (gaps12 rs) ++ " := by decide +kernel\n" ++
  "theorem links (b : Env) (denote : Nat → Term) : Inventory.traceOK (tr12 b rs12 denote) = true := by rfl\n" ++
  "theorem manifest : (Inventory.cases[" ++ toString n ++ "]?.map fun c => (c.plan.name,c.values,c.plan.antecedent,c.plan.check)) = some (" ++
   quote g ++ "," ++ reprStr axes ++ "," ++ quote ante ++ "," ++ quote proj ++ ") := by rfl\n" ++
  "theorem projection : projected12 rs12 " ++ args ++ " = some (" ++ quote ante ++ "," ++ quote proj ++ ") := by decide +kernel\n" ++
  "theorem observer : erase12 rs12 = " ++ reprStr (erase12 rs) ++ " := by rfl\n" ++
  "theorem evidence " ++ proof12 g mode rs ++ "\n" ++
  String.join (["exactInput","typed","missing","projection","evidence","links","manifest","observer"].map fun n =>
    "#print axioms " ++ n ++ "\n") ++
  (if g == "G8b" then "#print axioms paired\n" else "") ++
  (if g == "G9envelope" then "#print axioms request\n" else "") ++
  (if g == "G3cek" || g == "G3term" then "#print axioms eligible\n" else "") ++
  "end " ++ ident ++ "\n"

def assertIO (b : Bool) (msg : String) : IO Unit := unless b do throw (IO.userError msg)

def indexRows (input : String) :=
  ((input.splitOn "\n").drop 1).filter (· != "") |>.map (·.splitOn "|")

def main : IO Unit := do
  let rows := indexRows (← IO.FS.readFile "replay12/data/index.psv")
  let previous := indexRows (← IO.FS.readFile "replay11/data/index.psv")
  let witnesses := indexRows (← IO.FS.readFile "../../report/w1.8/witness-index.psv")
  assertIO (rows.map (·.head?) == previous.map (·.head?)) "v1.1 and v1.2 case keys differ"
  let mut seen : List String := []
  IO.println "key|rows|typed_history|reference_check|statement_check|antecedent_label|projection_label|finite_check|missing_bindings|W1.8_evidence|branch_check"
  for l in rows do
    let [key,path,n,commits,publications,_] := l | throw (IO.userError (reprStr l))
    let [c] := Inventory.cases.filter (·.key == key) | throw (IO.userError key)
    let [w] := witnesses.filter (fun row => row[1]? == some key) | throw (IO.userError key)
    let [_,_,_,ante,proj,_,_,_,ev,_] := w | throw (IO.userError key)
    let ident := key.replace "/" "_"
    assertIO (!seen.contains ident && path == "traces/" ++ ident ++ ".jsonl" &&
      c.plan.antecedent == ante && c.plan.check == proj) key
    seen := ident :: seen
    let rs ← checked (read12 key (← IO.FS.readFile ("replay12/data/" ++ path))) key
    let old ← checked (read11 key (← IO.FS.readFile ("replay11/data/" ++ path))) key
    let g :: mode :: axes := key.splitOn "/" | throw (IO.userError key)
    let axis := axes.headD ""
    let profile := axes[1]?.getD ""
    assertIO (n == toString rs.length && commits == toString ((rs.map (·.stamp)).eraseDups.length) &&
      publications == toString (erase12 rs).length) ("index mismatch " ++ key)
    assertIO (erase12 rs == erase old) ("observer mismatch " ++ key)
    assertIO (projected12 rs g mode axis profile == some (ante,proj)) ("finite mismatch " ++ key)
    let code := source key path g mode axis profile ante proj ident rs (witnesses.findIdx (· == w)) c.values
    IO.FS.writeFile (".lake/ec12/" ++ ident ++ ".lean") code
    IO.println (String.intercalate "|" [key,n,if (gaps12 rs).isEmpty then "closed" else "parametric",
      "pass",
      assessment12 g rs, ante, proj, "match", String.intercalate "," (gaps12 rs), ev, status12 g rs])
  assertIO (seen.length == 103) "expected 103 distinct cases"
