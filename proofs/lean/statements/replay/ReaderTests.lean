import replay.Reader

open Replay

def main : IO Unit := do
  let input ← IO.FS.readFile "replay/data/traces/G2unknown_one.jsonl"
  let parse := fun txt => readTrace "G2unknown/one" txt "L1"
  unless (parse input).isOk do throw (IO.userError "positive control")
  let edits := [
    ("ModeChecked", "OtherEvent"),
    ("\"version\":1,", ""),
    ("\"version\":1,", "\"version\":1,\"other\":0,"),
    ("\"version\":1,", "\"version\":1,\"version\":1,"),
    ("\"version\":1,", "\"epoch\":1,"),
    ("\"ctx\":\"c0\",\"version\":1", "\"version\":1,\"ctx\":\"c0\""),
    ("\"ok\":false", "\"ok\":0"),
    ("\"facts\":{}", "\"facts\":{\"verdict\":true}"),
    ("\"facts\":{}", "\"facts\":{\"closed\":1}"),
    ("\"view\":1", "\"view\":1,\"extra\":0"),
    ("\"actor\":", "\"extra\":0,\"actor\":"),
    ("\"id\":2", "\"id\":1"),
    ("\"at\":1,\"id\":2", "\"at\":0,\"id\":2"),
    ("\"rx\":1", "\"rx\":3"),
    ("\"rx\":1", "\"rx\":0"),
    ("\"view\":1", "\"view\":01"),
    ("\"wire\":\"", "\"wire\":\"="),
    ("\"outcome\":\"rejected\"", "\"outcome\":\"ok\""),
    ("r2ps-trace-1", "r2ps-trace-2"),
    ("\"layer\":\"L1\"", "\"layer\":\"L1\",\"extra\":1"),
    ("\"internal\":", " \"internal\":")]
  for (old,new) in edits do
    let changed := input.replace old new
    if changed == input || (parse changed).isOk then throw (IO.userError old)
  if (parse (input.dropEnd 1).toString).isOk then throw (IO.userError "missing LF")
  unless unpack "AQI" == some ⟨[1,2]⟩ && unpack "" == some ⟨[]⟩ &&
      (unpack "AB").isNone && (unpack "AB=").isNone && (unpack "A").isNone do
    throw (IO.userError "byte decoding")
  IO.println s!"reader control passed, {edits.length+1} malformed files rejected, byte checks passed"
