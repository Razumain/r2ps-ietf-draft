import replay12.Evidence
import Statements.W510b

open Statements Replay Replay12 Statements.W510c Statements.W510c.Flight
namespace C1

-- Preserve every response consumption. This adapter supports serial
-- client schedules. It refuses to collapse two receipts into one.
def flight (rs : Rows12) (consumed : R12) : Option Flight := do
  let same := rs.filter (·.stamp == consumed.stamp)
  let [s] := tagged same "ClientSend" | none
  let [p] := tagged same "PendingCreated" | none
  let [r] := tagged same "RequestReceived" | none
  let [m] := tagged same "ModeChecked" | none
  let [env] := tagged same "EnvelopeChecked" | none
  let [sig] := tagged same "SigVerified" | none
  let [reply] := tagged same "ServerResponseSent" | none
  let [rx] := tagged same "ResponseReceived" | none
  let n := (s.arg "q").num
  guard (same.all (·.ctx == "c0") && r.id == s.id + 3 && p.id == s.id + 1 &&
    p.f "sent" == .n s.id && p.arg "p" == .n n && p.f "expires" == .n 102 &&
    reply.arg "request" == .n r.id && reply.arg "a" == .n n &&
    rx.id == reply.id + 2 && consumed.id == rx.id + 1 && consumed.arg "rx" == .n rx.id &&
    consumed.arg "a" == .n n && consumed.arg "entry" == .n n && consumed.arg "now" == .n 100 &&
    m.arg "rx" == .n r.id && m.arg "ok" == .b true)
  guard (r.arg "server" == .s "server0" && r.arg "route" == .s "c0" &&
    rx.arg "client" == .s "client0" && rx.arg "route" == .s "c0" &&
    env.id == r.id+1 && sig.id == r.id+2 && env.arg "rx" == .n r.id &&
    sig.arg "rx" == .n r.id && env.arg "version" == .n 1 && env.arg "peer" == .n 1 &&
    sig.arg "peer" == .n 1 && sig.arg "key" == .n 1 && sig.arg "role" == .s "CSK" &&
    env.arg "mode" == m.arg "actual" && env.arg "ok" == .b true && sig.arg "ok" == .b true &&
    m.arg "version" == .n 1 && m.arg "ctx" == .s "c0" && m.arg "allowed" == m.arg "actual")
  let t ← ["PUBLIC","RESERVE","OPEN","PRIVATE","BEGIN","FINALIZE"].findIdx? (· == (match m.arg "type" with
      | .s x => x | _ => ""))
  let cl ← match consumed.f "class" with
    | .s "SUCCESS" => some ResponseClass.success
    | .s "ERROR" => some ResponseClass.error
    | _ => none
  pure (s.id,reply.id,n,t,(m.arg "actual").mode,cl)

def flights (rs : Rows12) : Option (List Flight) := do
  let cs := tagged rs "ResponseAcceptedAndConsumed"
  guard ((tagged rs "ClientSend").length == cs.length &&
    (tagged rs "ResponseReceived").length == cs.length &&
    (tagged rs "ServerResponseSent").length == cs.length)
  cs.mapM (flight rs)

-- Retain all service decisions, replay insertions and factor evidence
-- on the selected peer, including the other client's public acceptance.
-- Numbered symbolic atoms follow the send, even on reversed delivery.
def authRow (rs : Rows12) (paired : Bool) (r : R12) : Option Row := do
  let v := r.arg
  let q := (v "q").num
  let rx := (v "rx").num
  let same := rs.filter (·.stamp == r.stamp)
  let n := (((tagged same "ReplayRecorded").headD default).arg "nonce").num
  let ty := ((tagged same "ModeChecked").headD default).arg "type"
  let x := if ty == .s "RESERVE" then Auth.first else if ty == .s "OPEN" then Auth.finish else
    if n == 5 then Auth.later else Auth.use
  let evt ← match r.tag with
    | "KE3Checked" => some (Event.KE3Checked Auth.owner ⟨(v "run").num⟩ (v "ok").flag)
    | "FactorCompleted" => some (.FactorCompleted Auth.owner ⟨(v "run").num⟩
        ⟨(v "task").num⟩ ⟨(v "transcript").num⟩)
    | "SessionCreated" => some (.SessionCreated ⟨peer.ctx,(v "session").num⟩
        { Auth.binding with expires := ⟨(r.f "expires").num⟩ })
    | "ClientSend" => if paired && (q == 3 || q == 5) then
        some (.ClientSend (request (if q == 3 then Auth.use else Auth.later))
          (atom 6 r.id) (atom 7 r.id)) else none
    | "ServiceAccepted" => some (.ServiceAccepted ⟨rx⟩
        (if q == 4 then Auth.publicQ else request (if q == 5 then Auth.later else Auth.use))
        (optional (v "task") fun task => ⟨task.num⟩) ⟨(v "now").num⟩)
    | "Dispatch" => if paired then none else some (.Dispatch ⟨rx⟩ peer.ctx ⟨service x⟩)
    | _ => if n == 4 then none else match r.tag with
      | "RequestReceived" => some (.RequestReceived peer.server ⟨0⟩ (atom 7 (send x)))
      | "EnvelopeChecked" => some (.EnvelopeChecked ⟨rx⟩ ⟨(v "version").num⟩ (some peer)
          (some (v "mode").mode) (optional (v "session") fun s => ⟨peer.ctx,s.num⟩)
          (atom 2 n) (v "ok").flag)
      | "SigVerified" => some (.SigVerified ⟨rx⟩ peer ⟨1⟩ ⟨(v "key").num⟩ (atom 3 n) (v "ok").flag)
      | "ModeChecked" => some (.ModeChecked ⟨rx⟩ peer.ctx ⟨(v "version").num⟩ ⟨service x⟩
          (some ⟨[(v "allowed").mode]⟩) (v "actual").mode (v "ok").flag)
      | "ReplayRecorded" => some (.ReplayRecorded ⟨rx⟩ peer.ctx peer.client
          ⟨(v "nonce").num⟩ ⟨(v "iat").num⟩ ⟨(v "now").num⟩)
      | _ => none
  pure (row r.id evt)

-- Validate the actual decoder, address, signer and replay inputs before
-- using the compact symbolic request allocation. Check the interleaved
-- public request too, including its distinct client and registration.
def requestOK (rs : Rows12) (r : R12) : Bool := Id.run do
  let same := rs.filter (·.stamp == r.stamp)
  let [p] := tagged same "ReplayRecorded" | return false
  let [m] := tagged same "ModeChecked" | return false
  let [e] := tagged same "EnvelopeChecked" | return false
  let [s] := tagged same "SigVerified" | return false
  let n := (p.arg "nonce").num
  let ty := ["","RESERVE","OPEN","PRIVATE","PUBLIC","PRIVATE"][n]?.getD ""
  let mode := if ty == "PRIVATE" then V.s "2fa" else .s "1fa"
  let who := if n == 4 then 2 else 1
  let link := fun (x : R12) => x.arg "rx" == .n r.id
  let routed := match tagged same "Dispatch", tagged same "ServiceAccepted" with
    | [], [] => n == 1 || n == 2
    | [d], [a] => decide (n ≥ 3) && link d && link a && d.arg "ctx" == .s "c0" &&
        d.arg "handler" == .s ty && a.arg "q" == .n n
    | _,_ => false
  return ty != "" && routed && r.arg "server" == .s "server0" && r.arg "route" == .s "c0" &&
    link p && link m && link e && link s && p.arg "ctx" == .s "c0" &&
    p.arg "client" == .s (if n == 4 then "client1" else "client0") &&
    m.arg "type" == .s ty && m.arg "ctx" == .s "c0" && m.arg "version" == .n 1 &&
    m.arg "actual" == mode && m.arg "allowed" == mode && e.arg "mode" == mode &&
    m.arg "ok" == .b true && e.arg "ok" == .b true && s.arg "ok" == .b true &&
    e.arg "version" == .n 1 && e.arg "peer" == .n who && s.arg "peer" == .n who &&
    s.arg "role" == .s "CSK" && s.arg "key" == .n who

def scope (rs : Rows12) :=
  (tagged rs "RequestReceived").all (requestOK rs) &&
  rs.all fun r => r.ctx == "c0" && !["SignAccess","ExtractDevice","Effect"].contains r.tag &&
    (r.tag != "SessionCreated" || r.arg "binding" == .n 1) &&
    (!["KE3Checked","FactorCompleted"].contains r.tag || r.arg "subject" == .n 1) &&
    (!["Dispatch","ModeChecked","EnvelopeChecked","SigVerified","ServiceAccepted",
         "ReplayRecorded"].contains r.tag ||
      (tagged rs "RequestReceived").any fun req => req.stamp == r.stamp && r.arg "rx" == .n req.id)

def auth (rs : Rows12) (paired : Bool) : History :=
  if scope rs then ⟨rs.filterMap (authRow rs paired)⟩ else ⟨[]⟩

def failure (rs : Rows12) : Option History := do
  let [req] := tagged rs "RequestReceived" | none
  let [s] := tagged rs "SuiteChecked" | none
  let [deny] := tagged rs "Rejected" | none
  guard (rs.all (fun r => ["ClientSend","PendingCreated","Observation","RequestReceived",
    "SuiteChecked","Rejected","TrustChecked"].contains r.tag))
  guard (s.arg "actual" == .s "WRONG" && s.arg "required" == .s "ES256" &&
    s.arg "role" == .s "CSK" && deny.reason == .s "protection")
  let expected := W789.Witness.suiteFor true ⟨0⟩
  pure ⟨[row req.id (.RequestReceived ⟨0⟩ ⟨0⟩ (atom 7 1)),
    row s.id (.SuiteChecked ⟨(s.arg "rx").num⟩ ⟨(s.arg "version").num⟩ ⟨0⟩
      { expected with alg := ⟨999⟩ } expected (s.arg "ok").flag),
    row deny.id (.Rejected ⟨(deny.arg "rx").num⟩ ⟨1⟩ ⟨1⟩)]⟩

end C1
