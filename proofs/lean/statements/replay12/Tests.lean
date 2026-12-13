import replay12.Evidence
open Replay Replay12 Statements

def req (b : Bool) (name : String) : IO Unit :=
  unless b do throw (IO.userError name)

def parsed (key input : String) : IO Rows12 :=
  match read12 key input with
  | .error msg => throw (IO.userError msg)
  | .ok rows => pure rows

def main : IO Unit := do
  let extras : List (Added × Inventory.Ref × Nat) := [
    (.IndependentEvaluation (.n 1) (.n 1) (.n 2) (.s "registration"), .IndependentEvaluation, 4),
    (.Lock (.n 1) (.n 1) (.n 110), .Lock, 3),
    (.AdminUnlock (.n 1) (.n 1) (.n 1), .AdminUnlock, 3),
    (.LockExpired (.n 1) (.n 1) (.n 110), .LockExpired, 3),
    (.Block (.n 1) (.s "expiry"), .Block, 2),
    (.ClientRevoked (.n 1) (.n 1), .ClientRevoked, 2)]
  let key := "G5unlock/opq"
  let rows := extras.zipIdx.map fun ((p,_,_), n) =>
    (⟨0,n+1,n+1,.inr p,"server","c0","ok",.z,[]⟩ : R12)
  let input := obj (header12 key) ++ "\n" ++ String.join (rows.map fun r => render12 r ++ "\n")
  let got ← parsed key input
  req (decide (shape12 got = extras.map (fun (_,r,n) => (r,n)))) "extended signatures"
  req (String.join (tokens12 key got).flatten == input) "extended exact input"
  for (old,new) in [
      ("r2ps-trace-1.2","r2ps-trace-1.1"),
      ("\"until\":110","\"until\":\"late\""),
      ("\"until\":110","\"deadline\":110"),
      ("\"lock\":1,\"until\":110","\"until\":110,\"lock\":1"),
      ("\"authorization\":1","\"authorization\":null"),
      ("\"source\":\"registration\"","\"source\":\"wrong-branch\""),
      ("\"now\":110","\"now\":false"),
      ("\"facts\":{}","\"facts\":{\"sent\":1}"),
      ("\"peer\":1,\"authorization\":1","\"subject\":1,\"authorization\":1")] do
    let changed := input.replace old new
    req (changed != input && !(read12 key changed).isOk) ("accepted malformed control " ++ old)
  for replacement in ["\"source\":700", "\"source\":\"update\"", "\"source\":\"login\""] do
    req ((read12 key (input.replace "\"source\":\"registration\"" replacement)).isOk) "source is not an occurrence"
  req ((read12 key (input.replace "\"until\":110" "\"until\":null")).isOk) "administrative lock"
  let unlock ← parsed key (← IO.FS.readFile "replay12/data/traces/G5unlock_opq.jsonl")
  req (status12 "G5unlock" unlock == "conditional" &&
    status12 "G5unlock" (unlock.filter (·.tag != "AdminUnlock")) == "incomplete") "missing unlock"

  let cancel := "G5cancel/opq"
  let cancelText ← IO.FS.readFile "replay12/data/traces/G5cancel_opq.jsonl"
  let cancelRows ← parsed cancel cancelText
  let some (receipt, _) := latePair cancelRows "G5cancel" | throw (IO.userError "missing cancellation rejection")
  let broken := cancelText.replace ("\"rx\":" ++ toString receipt.id) "\"rx\":0"
  req (broken != cancelText && !(read12 cancel broken).isOk) "bad rejection reference"

  let expired := "G5expired/platform"
  let expiredText ← IO.FS.readFile "replay12/data/traces/G5expired_platform.jsonl"
  let expiredRows ← parsed expired expiredText
  let changed ← parsed expired (expiredText.replace "\"now\":110" "\"now\":111")
  req ((projected12 expiredRows "G5expired" "platform" "" "").isSome &&
    (projected12 changed "G5expired" "platform" "" "").isNone) "invalid expiry time"
  IO.println "six v1.2 payload signatures verified, eleven malformed controls rejected, missing unlock classified"
