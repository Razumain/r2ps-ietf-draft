import replay12.Reader
/- Separate interpreter for the five finite schedules. All requests in
   these schedules start in a provisioned, live home registration. -/
open Replay Replay12
namespace V510
structure S where
  charged : Nat := 0
  lifts : Nat := 0
  short : Nat := 0
  epoch : Nat := 0
  pending : Nat := 0
  deadline : Nat := 0
  deriving Inhabited, DecidableEq

def steps (candidate : String) : List (String × Nat × Nat) :=
  if candidate == "auto" || candidate == "down" then
    [("reserve",1,100),("close",1,100),("reserve",2,100),("close",2,100)] ++
    if candidate == "auto" then [("timer",0,101),("timer",0,102),("timer",0,102)]
    else [("unlock",0,100)]
  else [("registration-evaluate",1,100)]

def transition (profile : String) (s : S) (op : String) (n now : Nat) : String × S :=
  match op with
  | "reserve" =>
    let k := s.short+1
    ("reserve",{ s with short := k, charged := s.charged+1, pending := n, deadline := if profile == "auto" && k == 2 then now+2 else 0 })
  | "close" => if n == s.pending then ("close",{ s with pending := 0 }) else ("nil",s)
  | "timer" =>
    if s.deadline != 0 && s.deadline ≤ now then
      ("reopen-auto",{ s with lifts := s.lifts+1, short := 0, epoch := s.epoch+1, deadline := 0 })
    else ("nil",s)
  | "unlock" => if s.charged > 1 then ("nil",s) else ("unlock",{ s with lifts := s.lifts+1 })
  | _ => match profile with
    | "charged" => ("charged",{ s with short := s.short+1, charged := s.charged+1 })
    | "independent" => ("independent",s)
    | _ => ("nil",s)

def S.fields (s : S) : List String :=
  [0,s.charged,s.lifts,s.short,s.epoch,s.pending,0].map toString

def b (v : Bool) := if v then "1" else "0"
def stateLine (s z : S) (i : Nat) (op : String) (n now : Nat) (tag : String) : String :=
  let net := !["timer","unlock"].contains op
  let login := tag == "reserve"
  let provider := op == "registration-evaluate"
  let independent := tag == "independent"
  let paid := login || tag == "charged"
  let status := if provider then (if tag == "nil" then "refused" else tag) else
                if login then "login" else "nil"
  String.intercalate "|" <|
    [toString i,"c0","client0","opaque",op,if n == 0 then "nil" else toString n,
     "nil",toString now,tag,"1","1","1","1","0","0","0","0","1","1","1","1",
     b (!net),"0","0",b net,"0",b (s == z),"0","1"] ++ s.fields ++ z.fields ++
    [b net,b (!provider && op != "timer"),b net,"1","1","0",
     if net then "110" else if op == "unlock" then "1" else "0",status,
     b (paid || independent),b paid,b paid,b independent,toString s.deadline,toString z.deadline,
     "0","0","0"]

abbrev E := String × String × List V × Fields
def expected (s z : S) (i start : Nat) (op : String) (n now : Nat) (tag : String) : List E :=
  let net := !["timer","unlock"].contains op
  let provider := op == "registration-evaluate"
  let timer := if z.deadline == 0 then V.z else .n z.deadline
  let f : Fields := [("interval",.n 0),("charged",.n z.charged),("lifts",.n z.lifts),
    ("short",.n z.short),("epoch",.n z.epoch),("busy",.b (z.pending != 0)),("now",.n now),
    ("expires",.n z.deadline),("beforeGeneration",.n 1),("generation",.n 1),
    ("sameRecord",.b true),("otherStable",.b true)]
  let rx := V.n (start+3)
  let a := V.n i
  let one := V.n 1
  let ctx := V.s "c0"
  let mode := V.s "1fa"
  let y := V.b true
  let req : List E := if !net then [] else
    [("client","ClientSend",[a,.z,.z],[]),
     ("client","PendingCreated",[a],[("sent",.n start),("live",y),("expires",.n (now+2))]),
     ("client","Observation",[.s "network",.n start,.z],[]),
     ("server","RequestReceived",[.s "server0",ctx,.z],[]),
     ("server","EnvelopeChecked",[rx,one,one,mode,.z,.z,y],[]),
     ("server","SigVerified",[rx,one,.s "CSK",one,.z,y],[]),
     ("server","ModeChecked",[rx,ctx,one,.s op.toUpper,mode,mode,y],[]),
     ("server","ReplayRecorded",[rx,ctx,.s "client0",a,.n now,.n now],[])]
  let reserve : List E := [("server","AttemptReserved",[.n n,.n (i-1),a],f),
                            ("server","EvaluationReleased",[.n n,.z],f)]
  let effects : List E := match tag with
    | "reserve" => reserve ++ (if z.short == 2 then [("server","Lock",[one,one,timer],[])] else [])
    | "close" => [("server","AttemptSettled",[.n n,.s "cancel",.n (i-1),a],f)]
    | "reopen-auto" => [("server","LockExpired",[one,one,.n now],[]),
                         ("server","BudgetReopened",[one,.s "auto",.n (i-1),a],f)]
    | "independent" => [("server","IndependentEvaluation",[one,.n n,.n 2,.s "registration"],
                        [("distinct",y),("next",y),("charged",.n 0)])]
    | "charged" => reserve ++ [("server","AttemptSettled",[.n n,.s "cancel",.n (i-1),a],f)]
    | _ => if net then [("server","Rejected",[rx,.s "decision",.s "refused"],[])] else []
  let verdict : E := ("server","TrustChecked",
    [.s "server0",.s (if provider then "provider" else "joint"),a,a,.b (tag != "nil")],
    [("operation",.s op.toUpper),("class",.s (if tag == "nil" then "REFUSED" else tag.toUpper)),
     ("sameBudget",.b (s == z)),("released",.n (provider && tag != "nil").toNat),
     ("verified",.b (tag == "independent"))] ++ f)
  let before := req ++ effects ++ [verdict]
  let sent := start + before.length
  before ++ if !net || tag == "nil" then [] else
    [("server","ServerResponseSent",[rx,a,.z,.z],[]),
     ("server","Observation",[.s "network",.n sent,.z],[]),
     ("client","ResponseReceived",[.s "client0",ctx,.z],[]),
     ("client","ResponseAcceptedAndConsumed",[.n (sent+2),a,a,.n now],[("class",.s "SUCCESS")])]

def compareRows (profile key text side : String) : Read Nat := do
  let rs ← read12 key text
  require (String.join (tokens12 key rs).flatten == text) "round trip"
  let mut s : S := {}
  let mut start := 1
  let mut logs := ""
  let mut handle := 0
  for ((op,n,now),i) in (steps profile).zipIdx 1 do
    let (tag,z) := transition profile s op n now
    let rows := rs.filter (·.stamp == i)
    let target := expected s z i start op n now tag
    require (rows.length == target.length) s!"event count at {i}"
    for (r,(actor,name,args,facts)) in rows.zip target do
      let publicWire := ["ClientSend","ServerResponseSent"].contains name
      if publicWire then handle := handle+1
      let rej := name == "Rejected"
      require (r.tag == name && r.actor == actor && r.ctx == "c0" &&
        r.outcome == (if rej then "rejected" else "ok") && r.reason == (if rej then .s "refused" else .z) &&
        r.view == (if publicWire then handle else 0) && r.fields.map Prod.snd == args && r.facts == facts)
        s!"event {r.id} ({name})"
    logs := logs ++ stateLine s z i op n now tag ++ "\n"
    start := start + rows.length
    s := z
  require (start == rs.length+1) "additional event"
  require (logs == side) s!"store mismatch, expected\n{logs}got\n{side}"
  return rs.length
end V510

def main : IO Unit := do
  for name in ["auto","down","independent","charged","refused"] do
    let key := if name == "auto" || name == "down" then "G5" ++ name ++ "/opq" else "G5other/opq/" ++ name
    let base := key.replace "/" "_"
    let bytes ← IO.FS.readFile ("replay510c2/variants/" ++ base ++ ".jsonl")
    let log ← IO.FS.readFile ("replay510c2/data/" ++ base ++ ".psv")
    match V510.compareRows name key bytes log with
    | .error msg => throw (IO.userError (key ++ " " ++ msg))
    | .ok n => IO.println s!"{key}|{n}|{(V510.steps name).length}"
