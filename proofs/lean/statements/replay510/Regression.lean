import replay510.C1
open Statements Replay Replay12 W510c

-- Parser-level controls. A replacement must parse and reach the guard.
def mutate (key : String) (ok : Rows12 → Bool) (cases : List (String × String)) : IO Unit := do
  let bytes ← IO.FS.readFile ("replay510/data/" ++ key.replace "/" "_" ++ ".jsonl")
  let .ok rs := read12 key bytes | throw (IO.userError key)
  unless ok rs do throw (IO.userError key)
  for (old,new) in cases do
    let .ok altered := read12 key (bytes.replace old new) | throw (IO.userError old)
    if ok altered then throw (IO.userError ("accepted edit to " ++ old))

def main : IO Unit := do
  let common := [("\"route\":\"c0\"","\"route\":\"c1\""),
    ("\"peer\":1","\"peer\":2"),("\"client\":\"client0\"","\"client\":\"client1\""),
    ("\"ok\":true","\"ok\":false"),("\"role\":\"CSK\"","\"role\":\"SSK\"")]
  for key in ["G1a/opq","G1b/opq","G1effect/opq"] do
    let paired := key == "G1a/opq"
    let bytes ← IO.FS.readFile ("replay510/data/" ++ key.replace "/" "_" ++ ".jsonl")
    let .ok rs := read12 key bytes | throw (IO.userError key)
    let ok := fun rows => C1.scope rows && decide (C1.auth rows paired =
      if paired then Auth.pair else Auth.received)
    if ok (tagged rs "ServiceAccepted") then throw (IO.userError "unbound acceptance")
    mutate key ok (common ++ [("\"type\":\"PRIVATE\"","\"type\":\"PUBLIC\""),
      ("\"handler\":\"PRIVATE\"","\"handler\":\"PUBLIC\"")])
  mutate "G4a/one/success" (fun rs => (C1.flights rs).isSome) common
  IO.println "C1 negative controls passed"
