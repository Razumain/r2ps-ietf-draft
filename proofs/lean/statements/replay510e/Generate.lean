import replay12.Evidence
import Statements.W510e
open Replay Replay12 Statements

def targets : List String := [
  "G3later2/opq/request",
  "G3later2/opq/response",
  "G3later2/platform/request",
  "G3later2/platform/response",
  "G3later2/managed/request",
  "G3later2/managed/response",
  "G4update/opq",
  "G4update/platform",
  "G4update/managed",
  "G7update/opq",
  "G7update/platform",
  "G7update/managed",
  "G8b/opq",
  "G8b/platform",
  "G8b/managed"]

def preamble := "import replay12.Evidence\nimport Statements.W510e\n" ++
  "open Replay Replay12 Statements Statements.W510e\n" ++
  "set_option maxHeartbeats 16000000\nset_option maxRecDepth 32768\n"

-- Use the decoded export to propose concrete witnesses. The kernel
-- must match the typed rows and the sidecar at those very positions.
def evidence (key ident : String) (rs : Rows12) : String := Id.run do
  let lastOf := fun tag => (Replay12.tagged rs tag).getLast?.getD default
  let e := lastOf "SessionEnded"
  let s := lastOf "ServerResponseSent"
  let rx := lastOf "RequestReceived"
  let env := lastOf "EnvelopeChecked"
  let recvd := lastOf "ResponseReceived"
  let done := lastOf "ResponseAcceptedAndConsumed"
  let g := lastOf "GenerationChange"
  let stamp := idx e.stamp
  let pos := fun r : R12 => toString (r.id - 1)
  let sid := (e.arg "session").num
  let n := toString sid
  let k := code (.n sid)
  let loc := "⟨⟨(V.s \"c0\").code⟩,(V.n " ++ n ++ ").code⟩"
  let q := idx rx.id
  let id := toString s.id
  let received := toString recvd.id
  let use := "theorem exactUse : (include_str \"data/" ++ ident ++ ".use\") = " ++
    quote (key ++ "|c0|") ++ " ++ toString (" ++ toString e.stamp ++ " : Nat) ++ \"|\" ++ " ++
    "toString (" ++ n ++ " : Nat) ++ \"|seal-last-use|\" ++ toString (" ++
    pos e ++ " + 1 : Nat) ++ \"\\n\" := by decide +kernel\n"
  let v := "def consumed (b : Env) : Transport.Consumption := ⟨" ++ stamp ++ "," ++
    idx done.id ++ "," ++ idx recvd.id ++ "," ++ code (.n e.stamp) ++
    ",b.getResponse (.n " ++ toString e.stamp ++ "),⟨100⟩⟩\n"
  let history := "(tr12 b rs12)"
  let order := "FinalOrder " ++ history ++ " " ++ pos e ++ " " ++ pos recvd ++
    " " ++ pos done ++ " 1" ++ String.join (List.replicate 4 (" " ++ stamp)) ++
    " " ++ loc ++ " " ++ q ++ " ⟨5⟩ " ++ k ++ " ⟨5⟩ " ++ k ++ " (consumed b)"
  let proof := "⟨by decide, by decide, rfl, rfl, ⟨⟨(V.s \"ended\").code⟩,⟨100⟩,rfl⟩," ++
    "⟨b.hidden " ++ id ++ " \"header\",b.hidden " ++ id ++ " \"wire\",rfl⟩,rfl," ++
    "⟨⟨(V.s \"client0\").code⟩,⟨(V.s \"c0\").code⟩,b.hidden " ++ received ++ " \"wire\",rfl⟩,rfl⟩"
  let update := if key.startsWith "G3later2/" then "" else
    "theorem changed (b : Env) : UpdateBefore " ++ history ++ " " ++ pos g ++ " " ++
    pos e ++ " 1 " ++ stamp ++ " :=\n  ⟨by decide,b.getPeer (.n 1),b.getSlot " ++
    (g.arg "slot").src ++ "," ++ code (g.arg "run") ++ ",⟨5⟩,⟨7⟩," ++
    code (g.arg "record") ++ ",b.getAuthority " ++ (g.arg "authority").src ++ ",rfl⟩\n#print axioms changed\n"
  return use ++ v ++ "theorem evidence (b : Env) :\n  " ++ order ++ " ∧\n  " ++
    "Transport.Receipt " ++ history ++ " " ++ stamp ++ " " ++ q ++ " ⟨(V.s \"server0\").code⟩ ∧\n  " ++
    "Has " ++ history ++ " " ++ stamp ++ " " ++ idx env.id ++ " (.EnvelopeChecked " ++ q ++
    " ⟨5⟩ (some (b.getPeer (.n 1))) (some .two) (some " ++ loc ++ ") " ++
    "(b.hidden " ++ toString env.id ++ " \"header\") true) :=\n  ⟨" ++ proof ++ ",⟨" ++ stamp ++
    ",⟨(V.s \"c0\").code⟩,b.hidden " ++ toString rx.id ++ " \"wire\",by decide," ++
    rowProof rx ++ "⟩," ++ rowProof env ++ "⟩\n" ++ update ++
    "theorem localAnte (b : Env) (v : Transport.View)\n" ++
    "    (hc : v.clientOK (consumed b).idx (consumed b).a.peer.client)\n" ++
    "    (ht : v.trusted (consumed b).idx (consumed b).a.peer) :\n" ++
    "    Transport.LocalAnte v " ++ history ++ " (consumed b) :=\n" ++
    "  localAnteOfOrder (evidence b).1 v hc ht\n"

def source (key ident : String) (rs : Rows12) :=
  preamble ++ "namespace WE_" ++ ident ++ "\n" ++
  "def rs12 : Rows12 := [\n" ++ String.intercalate ",\n" (rs.map R12.src) ++ "]\n" ++
  "def pieces : List (List String) := [\n" ++ String.intercalate ",\n" ((tokens12 key rs).map fun ts =>
    "[" ++ String.intercalate "," (ts.map reprStr) ++ "]") ++ "]\n" ++
  "#guard String.join pieces.flatten == include_str " ++ quote ("data/" ++ ident ++ ".jsonl") ++ "\n" ++
  "theorem exactInput : tokens12 " ++ quote key ++ " rs12 = pieces := by rfl\n" ++
  evidence key ident rs ++
  "#print axioms exactInput\n#print axioms exactUse\n#print axioms evidence\n#print axioms localAnte\nend WE_" ++ ident ++ "\n"

def main : IO Unit := do
  for key in targets do
    let ident := key.replace "/" "_"
    let bytes ← IO.FS.readFile (".lake/replay510e/data/" ++ ident ++ ".jsonl")
    let .ok rs := read12 key bytes | throw (IO.userError key)
    IO.FS.writeFile (".lake/replay510e/" ++ ident ++ ".lean") (source key ident rs)
    IO.println ident
