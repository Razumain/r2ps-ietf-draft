import replay510c1c.Frame
import replay510c1c.Client
open Statements Replay Replay12

def altered (key : String) (ok : Rows12 → Bool) (changes : List (String × String)) : IO Unit := do
  let dir := if key.startsWith "G9" then "replay510c1c/data/" else "replay510/data/"
  let input ← IO.FS.readFile (dir ++ key.replace "/" "_" ++ ".jsonl")
  let .ok rs := read12 key input | throw (IO.userError key)
  unless ok rs do throw (IO.userError key)
  for (x,y) in changes do
    let .ok rows := read12 key (input.replace x y) | throw (IO.userError ("parse " ++ x))
    if ok rows then throw (IO.userError ("undetected " ++ x))

def main : IO Unit := do
  let u := "G9envelope/opq/success/mixed"
  altered u (Axis.check u)
    [("\"actual\":\"S256\"","\"actual\":\"S384\""),
     ("\"required\":\"S384\"","\"required\":\"S256\""),
     ("\"operation\":\"DEVICE\"","\"operation\":\"VERIFY\""),
     ("\"class\":\"SUCCESS\"","\"class\":\"ERROR\""),
     ("\"bound\":true","\"bound\":false"),("\"verified\":true","\"verified\":false"),
     ("\"matches\":true","\"matches\":false"),("\"type\":\"OPEN\"","\"type\":\"RESERVE\"")]
  altered "G4expired/opq" (fun rs => (Serial.delayed rs).isSome)
    [("\"now\":102","\"now\":101"),("\"reason\":\"expired\"","\"reason\":\"other\"")]
  let log := Scoped.expected true
  let ok := fun rs => Scoped.consistent true false rs log && Scoped.certify true rs log
  altered "G8a/opq/success" ok
    [("\"route\":\"c1\"","\"route\":\"c0\""),("\"peer\":1","\"peer\":2"),
     ("\"role\":\"CSK\"","\"role\":\"SSK\""),("\"expires\":102","\"expires\":101"),
     ("\"nonce\":6","\"nonce\":5"),("\"ok\":true","\"ok\":false")]
  let .ok rs := read12 "G8a/opq/success" (← IO.FS.readFile "replay510/data/G8a_opq_success.jsonl")
    | throw (IO.userError "scoped input")
  for pos in [2,4,5,7,11,16,21,26] do
    let changed := log.modify 8 (fun row => row.modify pos (· + 1))
    if Scoped.certify true rs changed then throw (IO.userError s!"ledger field {pos}")
  IO.println "24 negative controls passed"
