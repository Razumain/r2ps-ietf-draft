import replay11.Coverage
open Coverage Replay

def rejects (key input : String) (edits : List (String × String)) : IO Unit := do
  unless (read11 key input).isOk do throw (IO.userError ("bad original " ++ key))
  for (old,new) in edits do
    let modified := input.replace old new
    if modified == input || (read11 key modified).isOk then throw (IO.userError old)

def main : IO Unit := do
  let loss ← IO.FS.readFile "replay11/data/traces/G4transport_one.jsonl"
  let cx ← IO.FS.readFile "replay11/data/traces/G8a_one_success.jsonl"
  let flow ← IO.FS.readFile "replay11/data/traces/G3cek_opq_request.jsonl"
  rejects "G4transport/one" loss [
    ("r2ps-trace-1.1","r2ps-trace-1"), ("ClientSend","Unknown"),
    ("\"sent\":1,",""), ("\"sent\":1","\"sent\":0"), ("\"sent\":1","\"sent\":2"),
    ("\"sent\":1","\"sent\":true"), ("\"sent\":1","\"sent\":1,\"sent\":1"),
    ("\"iat\":100","\"sent\":1"), ("\"p\":1","\"p\":2"), ("\"p\":1","\"p\":1,\"sent\":1")]
  rejects "G8a/one/success" cx [
    ("\"sent\":3","\"sent\":1"), ("\"rx\":7","\"rx\":5"), ("\"rx\":9","\"rx\":7")]
  rejects "G3cek/opq/request" flow [
    ("\"source\":2,","\"source\":1,"), ("\"value\":null","\"value\":1"),
    ("\"observer\":\"network\"","\"observer\":\"other\"")]
  IO.println "16 malformed 1.1 controls rejected"
