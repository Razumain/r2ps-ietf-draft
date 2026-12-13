import replay11.Coverage

namespace Replay12
open Replay Statements

inductive Added where
  | IndependentEvaluation (slot run key source : V)
  | Lock (subject lock deadline : V)
  | AdminUnlock (subject lock authorization : V)
  | LockExpired (subject lock now : V)
  | Block (subject reason : V)
  | ClientRevoked (peer authorization : V)
  deriving Inhabited

def Added.tag : Added → String
  | .IndependentEvaluation .. => "IndependentEvaluation"
  | .Lock .. => "Lock"
  | .AdminUnlock .. => "AdminUnlock"
  | .LockExpired .. => "LockExpired"
  | .Block .. => "Block"
  | .ClientRevoked .. => "ClientRevoked"

def Added.fields : Added → Fields
  | .IndependentEvaluation s r k a => [("slot",s),("run",r),("key",k),("source",a)]
  | .Lock s l d => [("subject",s),("lock",l),("until",d)]
  | .AdminUnlock s l a => [("subject",s),("lock",l),("authorization",a)]
  | .LockExpired s l n => [("subject",s),("lock",l),("now",n)]
  | .Block s r => [("subject",s),("reason",r)]
  | .ClientRevoked p a => [("peer",p),("authorization",a)]

def Added.ref : Added → Inventory.Ref
  | .IndependentEvaluation .. => .IndependentEvaluation
  | .Lock .. => .Lock
  | .AdminUnlock .. => .AdminUnlock
  | .LockExpired .. => .LockExpired
  | .Block .. => .Block
  | .ClientRevoked .. => .ClientRevoked

def Added.gaps (p : Added) : List String :=
  [p.tag ++ "." ++
    match p with
    | .IndependentEvaluation .. => "slot"
    | .ClientRevoked .. => "peer"
    | _ => "subject"]

def sourceKind (v : V) : Source :=
  match v with
  | .s "login" => .login
  | .s "registration" => .registration
  | .s "update" => .update
  | .n n => .other n
  | _ => .other v.code

def Added.event (b : Env) : Added → Event
  | .IndependentEvaluation s r k a => .IndependentEvaluation (b.getSlot s) ⟨r.code⟩ ⟨k.code⟩ (sourceKind a)
  | .Lock s l d => .Lock (b.getSubject s) ⟨l.code⟩ (optional d fun v => ⟨v.num⟩)
  | .AdminUnlock s l a => .AdminUnlock (b.getSubject s) ⟨l.code⟩ ⟨a.code⟩
  | .LockExpired s l n => .LockExpired (b.getSubject s) ⟨l.code⟩ ⟨n.num⟩
  | .Block s r => .Block (b.getSubject s) ⟨r.code⟩
  | .ClientRevoked p a => .ClientRevoked (b.getPeer p) ⟨a.code⟩

def addedPayload (name : String) (fs : Fields) : Read Added := do
  let (p, sorts) : Added × List String ← match name, fs.map Prod.snd with
    | "IndependentEvaluation", [s,r,k,a] => pure (.IndependentEvaluation s r k a, ["Slot","Run","KeyRef","Source"])
    | "Lock", [s,l,d] => pure (.Lock s l d, ["Subject","LockId","?Time"])
    | "AdminUnlock", [s,l,a] => pure (.AdminUnlock s l a, ["Subject","LockId","Authorization"])
    | "LockExpired", [s,l,n] => pure (.LockExpired s l n, ["Subject","LockId","Time"])
    | "Block", [s,r] => pure (.Block s r, ["Subject","Reason"])
    | "ClientRevoked", [p,a] => pure (.ClientRevoked p a, ["Peer","Authorization"])
    | _, _ => throw ("unknown event or wrong arity " ++ name)
  require (p.fields == fs) ("wrong field names/order " ++ name)
  require ((sorts.zip fs).all fun (ty,_,v) =>
    if ty == "Source" then match v with
      | .n _ => true
      | _ => ["login","registration","update"].any (fun src => v == .s src)
    else sortOK ty v) ("bad sort " ++ name)
  return p

structure R12 where
  view : Nat
  stamp : Nat
  id : Nat
  p : Payload ⊕ Added
  actor : String
  ctx : String
  outcome : String
  reason : V
  facts : Fields

abbrev Rows12 := List R12

def fromLegacy (r : R) : R12 :=
  ⟨r.view,r.stamp,r.id,.inl r.p,r.actor,r.ctx,r.outcome,r.reason,r.facts⟩

instance : Inhabited R12 := ⟨fromLegacy default⟩

def R12.legacy (r : R12) : Option R :=
  match r.p with
  | .inl p => some ⟨r.view,r.stamp,r.id,p,r.actor,r.ctx,r.outcome,r.reason,r.facts⟩
  | .inr _ => none

def R12.tag (r : R12) := r.p.elim Payload.tag Added.tag
def R12.fields (r : R12) := r.p.elim Payload.fields Added.fields
def R12.arg (r : R12) (k : String) := (r.fields.lookup k).getD .z
def R12.f (r : R12) (k : String) := (r.facts.lookup k).getD .z

def shape12 (rs : Rows12) :=
  rs.map fun r => (r.p.elim Payload.ref Added.ref, r.fields.length)

def gaps12 (rs : Rows12) :=
  (rs.flatMap fun r => r.p.elim Payload.gaps Added.gaps).eraseDups

def erase12 (rs : Rows12) := (rs.map (·.view)).filter (· != 0)

def header12 (key : String) : Fields :=
  [("schema",.s "r2ps-trace-1.2"),("layer",.s "L1"),("case",.s key)]

def render12 (r : R12) :=
  "{\"view\":" ++ toString r.view ++ ",\"internal\":{\"at\":" ++ toString r.stamp ++
  ",\"id\":" ++ toString r.id ++ ",\"event\":" ++ quote r.tag ++ ",\"actor\":" ++
  quote r.actor ++ ",\"ctx\":" ++ quote r.ctx ++ ",\"outcome\":" ++ quote r.outcome ++
  ",\"reason\":" ++ r.reason.json ++ ",\"fields\":" ++ obj r.fields ++
  ",\"facts\":" ++ obj r.facts ++ "}}"

def line12 (line : String) : Read R12 := do
  if let .ok r := Coverage.line11 line then return fromLegacy r
  let [outer,body] := line.splitOn ",\"internal\":{" | throw "internal"
  let [top,tail] := body.splitOn ",\"fields\":{" | throw "fields"
  let [fields,facts] := tail.splitOn "},\"facts\":{" | throw "facts"
  let [(_, .n view)] ← pairs (outer.drop 1).toString | throw "view"
  let [(_, .n stamp), (_, .n id), (_, .s name), (_, .s actor), (_, .s ctx),
       (_, .s result), (_, why)] ← pairs top | throw "bad envelope"
  let p ← addedPayload name (← pairs fields)
  let fs ← pairs (facts.dropEnd 3).toString
  require (fs.all factOK) "unknown or mistyped fact"
  require (["client","server","verifier","device"].contains actor &&
    ["c0","c1"].contains ctx) "actor or context"
  require (result == "ok" && why == .z) "outcome"
  let r : R12 := ⟨view,stamp,id,.inr p,actor,ctx,result,why,fs⟩
  require (render12 r == line) "noncanonical event line"
  return r

def read12 (key input : String) : Read Rows12 := do
  let h :: lines := input.splitOn "\n" | throw "empty"
  require (label key && h == obj (header12 key)) "wrong header"
  require (lines.getLast? == some "" && lines.length > 1) "empty or missing final LF"
  let mut past : Array R12 := #[]
  let mut last := 0
  for line in lines.dropLast do
    let r ← line12 line
    require (r.id == past.size + 1 && last ≤ r.stamp) "occurrence or commit"
    if let .inl _ := r.p then
      for (k,v) in r.fields do
        if ["request","rx","source","accept","send"].contains k then
          let some t := past[v.num - 1]? | throw "missing earlier occurrence"
          let kinds := match k with
            | "request" => ["RequestReceived"]
            | "rx" =>
              if r.tag == "ResponseAcceptedAndConsumed" then ["ResponseReceived"]
              else if ["EnvelopeChecked","SigVerified","SuiteChecked","Rejected"].contains r.tag then
                ["ResponseReceived","RequestReceived"] else ["RequestReceived"]
            | "accept" => ["ServiceAccepted"]
            | "send" => ["ClientSend","ServerResponseSent"]
            | _ => []
          require (kinds.isEmpty || kinds.contains t.tag) "wrong reference kind"
          require (k != "rx" || t.ctx == r.ctx) "cross-context reference"
    if r.tag == "PendingCreated" then
      let some q := past[(r.f "sent").num - 1]? | throw "pending reference"
      require (q.tag == "ClientSend" && q.ctx == r.ctx && q.stamp == r.stamp &&
        q.arg "q" == r.arg "p" && r.view == 0) "pending mismatch"
    if r.tag == "Observation" then
      let some q := past[(r.arg "source").num - 1]? | throw "observation reference"
      require (r.view == 0 && r.arg "observer" == .s "network" && q.view > 0 &&
        q.stamp == r.stamp && q.ctx == r.ctx && ["ClientSend","ServerResponseSent"].contains q.tag)
        "observation mismatch"
    past := past.push r
    last := r.stamp
  return past.toList

def rowTokens12 (r : R12) :=
  ["{"] ++ str "view" ++ [":", toString r.view,","] ++ str "internal" ++ [":","{"] ++
  str "at" ++ [":",toString r.stamp,","] ++ str "id" ++ [":",toString r.id,","] ++
  str "event" ++ [":"] ++ str r.tag ++ [","] ++ str "actor" ++ [":"] ++ str r.actor ++
  [","] ++ str "ctx" ++ [":"] ++ str r.ctx ++ [","] ++ str "outcome" ++ [":"] ++ str r.outcome ++
  [","] ++ str "reason" ++ [":"] ++ scalarTokens r.reason ++ [","] ++ str "fields" ++ [":"] ++
  objectTokens r.fields ++ [","] ++ str "facts" ++ [":"] ++ objectTokens r.facts ++ ["}","}","\n"]

def tokens12 (key : String) (rs : Rows12) :=
  (objectTokens (header12 key) ++ ["\n"]) :: rs.map rowTokens12

def R12.src (r : R12) :=
  let loc := match r.p with | .inl _ => "Sum.inl" | .inr _ => "Sum.inr"
  let p := "(" ++ loc ++ " (." ++ r.tag ++ " " ++
    String.intercalate " " (r.fields.map fun kv => kv.2.src) ++ "))"
  let fs := "[" ++ String.intercalate "," (r.facts.map fun (k,v) => "(" ++ quote k ++ "," ++ v.src ++ ")") ++ "]"
  "⟨" ++ String.intercalate "," [toString r.view,toString r.stamp,toString r.id,p,quote r.actor,
    quote r.ctx,quote r.outcome,r.reason.src,fs] ++ "⟩"

def event12 (b : Env) (denote : Nat → Term) (rs : Rows12) (r : R12) : Event :=
  match r.p with
  | .inr p => p.event b
  | .inl (.Observation _ src _) =>
    let q := rs[src.num - 1]?.getD default
    .Observation Coverage.network ⟨src.num⟩ (denote q.view)
  | .inl p => Coverage.event11 b denote [] ⟨r.view,r.stamp,r.id,p,r.actor,r.ctx,r.outcome,r.reason,r.facts⟩

def tr12 (b : Env) (rs : Rows12) (denote : Nat → Term := fun n => ⟨n⟩) : History :=
  ⟨rs.map fun r => ⟨⟨r.stamp⟩, ⟨r.id⟩, event12 b denote rs r⟩⟩

end Replay12
