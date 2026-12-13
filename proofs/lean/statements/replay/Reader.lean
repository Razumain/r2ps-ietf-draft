import replay.Types

/-! Strict parser for the canonical, unescaped ASCII profile only. Internal
    names, arities and field order come from TRACE-SCHEMA.json (fcfa250).
    A successful read must also reproduce every input byte. -/
namespace Replay

abbrev Read := Except String
def require (b : Bool) (why : String) : Read Unit := unless b do throw why
def label (s : String) : Bool :=
  !s.isEmpty && s.toList.all fun c => c.isAlphanum || "._:/-".toList.contains c

def scalar (s : String) : Read V := do
  match s with
  | "null" => return .z
  | "true" => return .b true
  | "false" => return .b false
  | _ =>
    if let some n := s.toNat? then return .n n
    let x := ((s.drop 1).dropEnd 1).toString
    require (s == quote x && (x.isEmpty || label x)) "invalid scalar"
    return .s x

def pairs (s : String) : Read Fields := do
  if s.isEmpty then return []
  let mut ps : Fields := []
  for item in s.splitOn "," do
    let [a,b] := item.splitOn "\":" | throw "bad member"
    let k := (a.drop 1).toString
    require (a == "\"" ++ k && label k && (ps.lookup k).isNone) "invalid or duplicate member"
    ps := (k, ← scalar b) :: ps
  return ps.reverse

def factOK : String × V → Bool
  | (k, .n _) => ["accepts","after","at","attempts","before","beforeGeneration","calls","cap","charged","consumed","depth","eligible","epoch","expires","generation","history","iat","interval","lifts","limit","now","origin","population","released","rows","short","source","uses"].contains k
  | (k, .b _) => ["aliasEqual","authorized","blocked","bothEnabled","bound","busy","closed","derivable","direct","distinct","extraction","finalReply","firstReply","firstRequest","keyKnown","known","lateAllowed","lateChanged","live","matches","next","nextAllowed","notice","offer","otherStable","passive","pending","pendingAfter","pendingBefore","ready","replay","requestBound","sameBudget","sameRecord","sameWire","selected","targetChanged","targetKnown","task","taskAfter","taskBefore","terminal","used","verified","write"].contains k
  | (k, .s t) => label t && t.length ≤ 32 && ["algorithm","class","derivation","direction","expected","factorSuite","mode","offered","operation","targetClass"].contains k
  | _ => false

def sortOK (ty : String) (x : V) : Bool :=
  let t := if ty.startsWith "?" then (ty.drop 1).toString else ty
  match x with
  | .z => ty.startsWith "?" || ["Bytes","Term","Set(Term)"].contains t
  | .b _ => t == "Bool"
  | .n n => if t == "Occurrence" then n > 0 else
      !["Bool","Bytes","Term","Set(Term)","Mode","Set(Mode)","ChangeKind","Direction","Outcome"].contains t
  | .s s =>
    if t == "Bytes" then (unpack s).isSome else
    label s && match t with
      | "Bool" | "Time" | "Occurrence" | "Term" | "Set(Term)" => false
      | "Mode" | "Set(Mode)" => ["1fa","2fa"].contains s
      | "ChangeKind" => ["ENROL","UPDATE","RECOVER"].contains s
      | "Direction" => ["request","response"].contains s
      | "Outcome" => ["success","failure","cancel","expiry","no-install"].contains s
      | _ => true

def payload (name : String) (fs : Fields) : Read Payload := do
  for (k,v) in fs do
    if ["input","signingInput","left","right","output","exposed","snapshot","value"].contains k then
      require (v == .z) "unredacted slot"
  let (p, sorts) : Payload × List String ← match name, fs.map Prod.snd with
    | "ConfigBound", [x0,x1,x2,x3,x4,x5] => pure (.ConfigBound x0 x1 x2 x3 x4 x5, ["Endpoint","Peer","Version","Set(KeyRef)","ModeMap","Set(Suite)"])
    | "TrustChecked", [x0,x1,x2,x3,x4] => pure (.TrustChecked x0 x1 x2 x3 x4, ["Endpoint","Contract","Target","Evidence","Bool"])
    | "ClientSend", [x0,x1,x2] => pure (.ClientSend x0 x1 x2, ["Request","Bytes","Bytes"])
    | "RequestReceived", [x0,x1,x2] => pure (.RequestReceived x0 x1 x2, ["Server","Route","Bytes"])
    | "ServerResponseSent", [x0,x1,x2,x3] => pure (.ServerResponseSent x0 x1 x2 x3, ["Occurrence","Response","Bytes","Bytes"])
    | "ResponseReceived", [x0,x1,x2] => pure (.ResponseReceived x0 x1 x2, ["Client","Route","Bytes"])
    | "EnvelopeChecked", [x0,x1,x2,x3,x4,x5,x6] => pure (.EnvelopeChecked x0 x1 x2 x3 x4 x5 x6, ["Occurrence","Version","?Peer","?Mode","?Session","Bytes","Bool"])
    | "SigVerified", [x0,x1,x2,x3,x4,x5] => pure (.SigVerified x0 x1 x2 x3 x4 x5, ["Occurrence","Peer","KeyRole","KeyRef","Bytes","Bool"])
    | "SuiteChecked", [x0,x1,x2,x3,x4,x5] => pure (.SuiteChecked x0 x1 x2 x3 x4 x5, ["Occurrence","Version","KeyRole","Suite","Suite","Bool"])
    | "ModeChecked", [x0,x1,x2,x3,x4,x5,x6] => pure (.ModeChecked x0 x1 x2 x3 x4 x5 x6, ["Occurrence","Ctx","Version","TypeId","?Set(Mode)","Mode","Bool"])
    | "ReplayRecorded", [x0,x1,x2,x3,x4,x5] => pure (.ReplayRecorded x0 x1 x2 x3 x4 x5, ["Occurrence","Ctx","Client","Nonce","Time","Time"])
    | "ServiceAccepted", [x0,x1,x2,x3] => pure (.ServiceAccepted x0 x1 x2 x3, ["Occurrence","Request","?Task","Time"])
    | "Dispatch", [x0,x1,x2] => pure (.Dispatch x0 x1 x2, ["Occurrence","Ctx","HandlerId"])
    | "Rejected", [x0,x1,x2] => pure (.Rejected x0 x1 x2, ["Occurrence","Stage","Reason"])
    | "Effect", [x0,x1,x2] => pure (.Effect x0 x1 x2, ["Occurrence","Operation","EffectId"])
    | "PendingCreated", [x0] => pure (.PendingCreated x0, ["Pending"])
    | "ResponseAcceptedAndConsumed", [x0,x1,x2,x3] => pure (.ResponseAcceptedAndConsumed x0 x1 x2 x3, ["Occurrence","Entry","Response","Time"])
    | "RegistrationChallenge", [x0,x1,x2,x3,x4] => pure (.RegistrationChallenge x0 x1 x2 x3 x4, ["Peer","Slot","Run","Challenge","Time"])
    | "RegistrationVerified", [x0,x1,x2,x3,x4,x5,x6] => pure (.RegistrationVerified x0 x1 x2 x3 x4 x5 x6, ["Occurrence","Peer","Slot","Run","Challenge","KeyRef","Bool"])
    | "RunOpened", [x0,x1,x2,x3,x4] => pure (.RunOpened x0 x1 x2 x3 x4, ["Subject","Run","Purpose","Task","Time"])
    | "FactorCompleted", [x0,x1,x2,x3] => pure (.FactorCompleted x0 x1 x2 x3, ["Subject","Run","Task","Transcript"])
    | "SessionCreated", [x0,x1] => pure (.SessionCreated x0 x1, ["Session","Binding"])
    | "SessionEnded", [x0,x1,x2] => pure (.SessionEnded x0 x1 x2, ["Session","Reason","Time"])
    | "PolicyApplied", [x0,x1,x2,x3,x4] => pure (.PolicyApplied x0 x1 x2 x3 x4, ["Peer","Action","Occurrence","Bool","Set(Session)"])
    | "AttemptReserved", [x0,x1,x2] => pure (.AttemptReserved x0 x1 x2, ["Charge","Count","Count"])
    | "EvaluationReleased", [x0,x1] => pure (.EvaluationReleased x0 x1, ["Charge","Term"])
    | "KE3Checked", [x0,x1,x2] => pure (.KE3Checked x0 x1 x2, ["Subject","Run","Bool"])
    | "AttemptSettled", [x0,x1,x2,x3] => pure (.AttemptSettled x0 x1 x2 x3, ["Charge","Outcome","Count","Count"])
    | "BudgetReopened", [x0,x1,x2,x3] => pure (.BudgetReopened x0 x1 x2 x3, ["Subject","Reason","Count","Count"])
    | "ChallengeIssued", [x0,x1,x2,x3,x4] => pure (.ChallengeIssued x0 x1 x2 x3 x4, ["Subject","Run","Challenge","Token","Time"])
    | "ChallengeInvalidated", [x0,x1] => pure (.ChallengeInvalidated x0 x1, ["Challenge","Reason"])
    | "LocalUV", [x0,x1,x2,x3,x4] => pure (.LocalUV x0 x1 x2 x3 x4, ["Device","Method","Window","Attempt","Outcome"])
    | "TokenAuthorized", [x0,x1,x2,x3] => pure (.TokenAuthorized x0 x1 x2 x3, ["Device","Token","Scope","Time"])
    | "AssertionIssued", [x0,x1,x2,x3,x4,x5] => pure (.AssertionIssued x0 x1 x2 x3 x4 x5, ["Subject","Challenge","KeyRef","Bytes","Bool","Bool"])
    | "AssertionAccepted", [x0,x1,x2,x3,x4,x5,x6,x7,x8] => pure (.AssertionAccepted x0 x1 x2 x3 x4 x5 x6 x7 x8, ["Occurrence","Subject","Run","Challenge","KeyRef","Origin","RpId","Bool","Bool"])
    | "OobAuthorized", [x0,x1,x2,x3,x4,x5] => pure (.OobAuthorized x0 x1 x2 x3 x4 x5, ["Slot","Principal","Registration","ChangeKind","Grant","Time"])
    | "ChangeClosed", [x0,x1,x2,x3,x4] => pure (.ChangeClosed x0 x1 x2 x3 x4, ["Peer","Slot","Run","ChangeKind","Outcome"])
    | "ChangeStarted", [x0,x1,x2,x3,x4,x5] => pure (.ChangeStarted x0 x1 x2 x3 x4 x5, ["Peer","Slot","Run","ChangeKind","?Generation","?Authority"])
    | "GenerationChange", [x0,x1,x2,x3,x4,x5,x6,x7] => pure (.GenerationChange x0 x1 x2 x3 x4 x5 x6 x7, ["Peer","Slot","Run","ChangeKind","?Generation","Generation","RecordId","Authority"])
    | "LongTermExposure", [x0,x1,x2,x3] => pure (.LongTermExposure x0 x1 x2 x3, ["Endpoint","Target","Set(KeyRef)","Set(Term)"])
    | "ExtractDevice", [x0,x1] => pure (.ExtractDevice x0 x1, ["Target","KeyRef"])
    | "SignAccess", [x0,x1,x2,x3] => pure (.SignAccess x0 x1 x2 x3, ["Target","KeyRef","Scope","IntervalOfTime"])
    | "UVOp", [x0,x1,x2,x3] => pure (.UVOp x0 x1 x2 x3, ["Target","Device","Scope","Outcome"])
    | "DepwdOp", [x0,x1,x2,x3] => pure (.DepwdOp x0 x1 x2 x3, ["Target","KeyRef","TermRef","ResultClass"])
    | "LeakFactor", [x0,x1] => pure (.LeakFactor x0 x1, ["Target","FactorKind"])
    | "DBLeak", [x0,x1] => pure (.DBLeak x0 x1, ["Ctx","Set(Term)"])
    | "ServerControl", [x0,x1] => pure (.ServerControl x0 x1, ["Ctx","Scope"])
    | "RevealSession", [x0,x1,x2] => pure (.RevealSession x0 x1 x2, ["Session","Endpoint","Set(Term)"])
    | "OobCompromise", [x0,x1] => pure (.OobCompromise x0 x1, ["Target","Scope"])
    | "AdminCompromise", [x0,x1,x2] => pure (.AdminCompromise x0 x1 x2, ["Target","Role","Scope"])
    | "ClientControl", [x0,x1] => pure (.ClientControl x0 x1, ["Target","Scope"])
    | "TrustLoss", [x0,x1,x2] => pure (.TrustLoss x0 x1 x2, ["Ctx","Contract","Scope"])
    | "Erase", [x0,x1,x2,x3] => pure (.Erase x0 x1 x2 x3, ["Endpoint","ObjectRef","MaterialClass","?KeyRef"])
    | "TestSelected", [x0,x1,x2,x3,x4,x5,x6,x7,x8] => pure (.TestSelected x0 x1 x2 x3 x4 x5 x6 x7 x8, ["TestId","Peer","Direction","Mode","?Session","Bytes","Bytes","Observer","Schedule"])
    | "TestBound", [x0,x1] => pure (.TestBound x0 x1, ["TestId","Occurrence"])
    | "Observation", [x0,x1,x2] => pure (.Observation x0 x1 x2, ["Observer","Occurrence","Term"])
    | _, _ => throw ("unknown event or wrong arity " ++ name)
  require (p.fields == fs) ("wrong field names/order " ++ name)
  require (sorts.length == fs.length && (sorts.zip fs).all fun (ty,_,v) => sortOK ty v) ("bad sort " ++ name)
  return p

def readLine (line : String) : Read R := do
  let [outer,body] := line.splitOn ",\"internal\":{" | throw "internal"
  let [top,tail] := body.splitOn ",\"fields\":{" | throw "fields"
  let [fields,facts] := tail.splitOn "},\"facts\":{" | throw "facts"
  let [(_, .n view)] ← pairs (outer.drop 1).toString | throw "view"
  let [(_, .n stamp), (_, .n id), (_, .s name), (_, .s actor), (_, .s ctx),
       (_, .s result), (_, why)] ← pairs top | throw "bad envelope"
  let p ← payload name (← pairs fields)
  let fs ← pairs (facts.dropEnd 3).toString
  require (fs.all factOK) "unknown or mistyped fact"
  let r : R := ⟨view,stamp,id,p,actor,ctx,result,why,fs⟩
  require (["client","server","verifier","device"].contains actor &&
           ["c0","c1"].contains ctx) "actor or context"
  if name == "Rejected" then
    let .s reason := why | throw "no reason"
    require (result == "rejected" && label reason && why == r.arg "reason") "rejection"
  else if result == "local" then
    require ([V.s "transport", .s "cancelled", .s "timeout"].contains why) "local reason"
  else require (result == "ok" && why == .z) "outcome"
  require (render r == line) "noncanonical event line"
  return r

def readTrace (key input : String) (layer := "L1") : Read (List R) := do
  let h :: lines := input.splitOn "\n" | throw "empty"
  require (label key && ["L1","L3"].contains layer && h == header key layer) "wrong header"
  require (lines.getLast? == some "" && lines.length > 1) "empty or missing final LF"
  let mut past : Array R := #[]
  let mut last := 0
  for line in lines.dropLast do
    let r ← readLine line
    require (r.id == past.size + 1 && last ≤ r.stamp) "occurrence or commit"
    for (k,v) in r.p.fields do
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
    past := past.push r
    last := r.stamp
  return past.toList

-- Only checked labels, fixed constructor names and printed naturals enter Lean source.
def V.src : V → String
  | .n val => "(.n " ++ toString val ++ ")"
  | .s val => "(.s " ++ quote val ++ ")"
  | .b val => "(.b " ++ toString val ++ ")"
  | .z => ".z"

def R.src (r : R) :=
  let p := "(." ++ r.tag ++ " " ++ String.intercalate " " (r.p.fields.map fun kv => kv.2.src) ++ ")"
  let fs := "[" ++ String.intercalate "," (r.facts.map fun (k,v) => "(" ++ quote k ++ "," ++ v.src ++ ")") ++ "]"
  "⟨" ++ String.intercalate "," [toString r.view,toString r.stamp,toString r.id,p,quote r.actor,
    quote r.ctx,quote r.outcome,r.reason.src,fs] ++ "⟩"

end Replay
