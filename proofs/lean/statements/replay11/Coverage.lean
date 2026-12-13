import replay.Reader
import replay.Link
import replay.Project

namespace Coverage
open Replay Statements

-- Same closed payload language as v1. Only the pending fact and header change.
def line11 (line : String) : Read R := do
  let [outer,body] := line.splitOn ",\"internal\":{" | throw "internal"
  let [top,tail] := body.splitOn ",\"fields\":{" | throw "fields"
  let [fields,facts] := tail.splitOn "},\"facts\":{" | throw "facts"
  let [(_, .n view)] ← pairs (outer.drop 1).toString | throw "view"
  let [(_, .n stamp), (_, .n id), (_, .s name), (_, .s actor), (_, .s ctx),
       (_, .s result), (_, why)] ← pairs top | throw "bad envelope"
  let p ← payload name (← pairs fields)
  let fs ← pairs (facts.dropEnd 3).toString
  if name == "PendingCreated" then
    let ("sent", .n id') :: rest := fs | throw "missing sent"
    require (id' > 0 && rest.all factOK) "invalid pending fields"
  else require (fs.all factOK) "unknown or mistyped fact"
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

def read11 (key input : String) : Read (List R) := do
  let h :: lines := input.splitOn "\n" | throw "empty"
  require (label key && h == obj [("schema",.s "r2ps-trace-1.1"),("layer",.s "L1"),("case",.s key)]) "wrong header"
  require (lines.getLast? == some "" && lines.length > 1) "empty or missing final LF"
  let mut past : Array R := #[]
  let mut last := 0
  for line in lines.dropLast do
    let r ← line11 line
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


def tokens11 (key : String) (rs : Rows) :=
  (objectTokens [("schema",.s "r2ps-trace-1.1"),("layer",.s "L1"),("case",.s key)] ++ ["\n"]) ::
    rs.map rowTokens

def network : Observer := ⟨0⟩
def pending (b : Env) (r : R) (p : V) : Pending :=
  let v := b.getPending p
  let expires := match r.f "expires" with | .n n => some (⟨n⟩ : Time) | _ => v.expires
  {v with sent := ⟨(r.f "sent").num⟩, expires := expires}

-- The observer's denotation is parameterized by the shared publication
-- table. It depends only on the source view, never on a hidden row term.
def event11 (b : Env) (denote : Nat → Term) (rs : Rows) (r : R) : Event :=
  match r.p with
  | .PendingCreated p => .PendingCreated (pending b r p)
  | .Observation _ src _ =>
    let q := rs[src.num - 1]?.getD default
    .Observation network ⟨src.num⟩ (denote q.view)
  | p => p.event b r.id (.s r.ctx)

def tr (b : Env) (rs : Rows) (denote : Nat → Term := fun n => ⟨n⟩) : History :=
  ⟨rs.map fun r => ⟨⟨r.stamp⟩, ⟨r.id⟩, event11 b denote rs r⟩⟩

def linksOK (rs : Rows) := rs.all fun r =>
  if r.tag == "PendingCreated" then
    let id := (r.f "sent").num
    let q := rs[id-1]?.getD default
    id > 0 && id < r.id && q.id == id && q.tag == "ClientSend" &&
    q.stamp == r.stamp && q.ctx == r.ctx && q.arg "q" == r.arg "p"
  else if r.tag == "Observation" then
    let q := rs[(r.arg "source").num-1]?.getD default
    q.view > 0 && q.id < r.id && q.ctx == r.ctx && q.stamp == r.stamp &&
    r.arg "value" == .z && r.view == 0
  else true

def eventCoverage (rs : Rows) (g : String) : Bool :=
  let checks := rs.filter fun r => r.tag == "EnvelopeChecked" && r.actor == "server"
  let dispatch := rs.filter (·.tag == "Dispatch")
  let paired := g == "G8a" || g == "G8b"
  let flowCase := g == "G3cek" || g == "G3term"
  linksOK rs && checks.length == dispatch.length &&
  (checks.zip dispatch).all (fun (x,d) =>
    let m := pick rs "ModeChecked"
    x.id < d.id && x.arg "rx" == d.arg "rx" && x.arg "ok" == .b true &&
    x.arg "version" == m.arg "version" && x.arg "mode" == m.arg "actual" &&
    x.arg "peer" == .n 1 && x.arg "session" == (if x.arg "mode" == .s "2fa" then .n 1 else .z) &&
    isWire (x.arg "header")) &&
  (if paired then
    let ds := rs.filter (fun r => ["ServiceAccepted","ResponseAcceptedAndConsumed"].contains r.tag)
    ds.map R.tag == ["ServiceAccepted","ServiceAccepted","ResponseAcceptedAndConsumed","ResponseAcceptedAndConsumed"] &&
    ds.map R.ctx == ["c0","c1","c1","c0"] &&
    ds.all (fun r =>
      let q := rs[(r.arg "rx").num-1]?.getD default
      r.ctx == q.ctx && r.stamp == q.stamp && r.f "class" == q.f "class" && r.f "mode" == q.f "mode")
   else true) &&
  (if flowCase then
    (rs.filter (·.tag == "Observation")).map (fun r => (r.arg "source").num) ==
      (rs.filter (·.view != 0)).map R.id
   else count rs "Observation" == 0 && count rs "ClientSend" == count rs "PendingCreated")

-- W5.9 predicates inspect their original event classes. Preserve all
-- positions used for indexed request lookup in the service exchange.
def slice (rs : Rows) (g : String) :=
  if g == "G8a" || g == "G8b" then
    rs.filter fun r => ["RequestReceived","ResponseReceived","GenerationChange"].contains r.tag
  else if g == "G4transport" then rs.tail
  else if g == "G3cek" || g == "G3term" then rs.filter (·.tag != "Observation")
  else rs.filter fun r => !(r.tag == "EnvelopeChecked" && r.actor == "server")

def projected (rs : Rows) (g mode axis profile : String) :=
  if eventCoverage rs g then project (slice rs g) g mode axis profile else none

end Coverage

namespace Coverage
open Replay Statements

-- Separate the external view contract from the checkable event rows.
-- No hypothesis about the existence of an envelope or mode event.
def receiverFacts (v : Transport.View) (j : Index) (rx : Occurrence)
    (q : Request) (peer : Peer) (m : Mode) (s : Option Session) (ty : Nat) :=
  v.config j ⟨(V.s "c0").code⟩ = ⟨(V.n 1).code⟩ ∧
  v.interpret j rx q ∧ (∀ q', v.interpret j rx q' → q = q') ∧
  q.peer = peer ∧ peer.ctx = ⟨(V.s "c0").code⟩ ∧ peer.server = v.receiver j rx ∧
  q.type = ⟨ty⟩ ∧ q.mode = m ∧ q.session = s ∧
  v.handler ⟨(V.n 1).code⟩ ⟨(V.s "c0").code⟩ ⟨ty⟩ = some ⟨ty⟩ ∧
  v.modes ⟨(V.n 1).code⟩ ⟨(V.s "c0").code⟩ ⟨ty⟩ = some ⟨[m]⟩ ∧
  (m = .two → ∃ sid, s = some sid ∧ v.live j peer sid)

theorem permittedFromRows (v : Transport.View) (t : History) (j : Index) (rx : Occurrence)
    (q : Request) (p : Peer) (m : Mode) (s : Option Session) (ty : Nat)
    (facts : receiverFacts v j rx q p m s ty)
    (e a : Occurrence) (h : Bytes)
    (modeRow : Has t j a (.ModeChecked rx ⟨(V.s "c0").code⟩ ⟨(V.n 1).code⟩ ⟨ty⟩ (some ⟨[m]⟩) m true))
    (envRow : Has t j e (.EnvelopeChecked rx ⟨(V.n 1).code⟩ (some p) (some m) s h true)) :
    Transport.Permitted v t j rx ⟨(V.s "c0").code⟩ ⟨ty⟩ := by
  obtain ⟨cfg, interp, unique, hp, ctx, srv, ht, hm, hs, handler, modes, live⟩ := facts
  refine ⟨q,⟨[m]⟩,interp,unique,?_,?_,?_,?_,?_,?_,?_,?_⟩
  · rw [hp,ctx]
  · rw [hp,srv]
  · rw [cfg,ht,handler]
  · rw [cfg,ht,modes]
  · rw [hm]
    exact List.Mem.head _
  · rw [cfg,ht,hm]
    exact ⟨j,a,Nat.le_refl _,modeRow⟩
  · rw [cfg,hp,hm,hs]
    exact ⟨h,j,e,Nat.le_refl _,envRow⟩
  · rw [hm,hs,hp]
    exact live

def decision (t : History) (i : Index) (id rx : Occurrence) (e : Event) :=
  Has t i id e ∧ (W789.boundPeer e).isSome = true ∧ W789.Received t rx i ∧
  ∀ (v : W789.View) (l : W789.Local) (d : Ctx),
    v.isolation.localOf id = l → l.peer.ctx ≠ d →
    v.isolation.trusted i l.endpoint l.peer.ctx d → W789.BindingAt v t i id e l d

theorem bindRow {t : History} {i : Index} {id rx : Occurrence} {e : Event}
    (mem : Has t i id e) (b : (W789.boundPeer e).isSome = true) (r : W789.Received t rx i) :
    decision t i id rx e :=
  ⟨mem,b,r,fun _ _ _ a c d => ⟨a,c,d,mem,b⟩⟩

end Coverage

namespace Coverage
open Replay Statements

-- Bind the channel's observable coordinates without choosing hidden keys,
-- a factor run, an initial frame, an exposure schedule or a deduction law.
def channelAt (x : Privacy.Channel) (src : Nat) (cl : Privacy.Class) (m : Mechanism) : Privacy.Channel :=
  {x with mode := .two, mechanism := some m, observer := network, kind := cl,
          send := ⟨src⟩, horizon := ⟨24⟩}

def externalPrivacy (s : Privacy.Symbolic) (h : History) (x : Privacy.Channel)
    (kind : Privacy.SecretSort) (target : Term) (born : Index) :=
  Privacy.shape x = true ∧ s.rules.honestThroughExchange x h ∧
  s.rules.noMatchingRevealOrDirectReturn x h ∧ s.rules.admittedHistory x h ∧
  s.freshKeyOrPrivateData x h kind target born ∧ target ∉ s.initial x.observer ∧
  s.noExplicitExport x target ∧ s.honestMatchingEstablishment x h ∧ s.eligibleFactorHistory x h

theorem eligibleFrom (s : Privacy.Symbolic) (h : History) (x : Privacy.Channel)
    (kind : Privacy.SecretSort) (target : Term) (born : Index)
    (facts : externalPrivacy s h x kind target born)
    (sort : Privacy.sortOK x kind) (within : born ≤ x.horizon) :
    Privacy.secretEligible s h x none kind target born := by
  obtain ⟨shape,honest,noReveal,adm,fresh,init,hidden,est,factor⟩ := facts
  exact ⟨⟨shape,honest,noReveal,adm,trivial⟩,sort,within,fresh,init,hidden,fun _ => ⟨est,factor⟩⟩

end Coverage
