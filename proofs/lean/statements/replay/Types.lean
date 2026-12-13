import Statements

/-! A trace is a projection. Resolve hidden values by sort and handle, never by
    consulting the statement examples. Each environment is scoped to one file. -/
namespace Replay
open Statements

inductive V where
  | n (val : Nat) | s (val : String) | b (val : Bool) | z
  deriving BEq, Repr, Inhabited

def V.num : V → Nat | .n num' => num' | _ => 0
def V.flag : V → Bool | .b val => val | _ => false
def V.mode (x : V) : Mode := if x == .s "1fa" then .one else .two
def V.change (x : V) : ChangeKind :=
  if x == .s "ENROL" then .first else if x == .s "UPDATE" then .update else .recovery
def V.result : V → Outcome
  | .s "success" => .success
  | .s "cancel" => .cancel
  | .s "expiry" => .expiry
  | .s "failure" => .failure
  | _ => .other 0

-- Sort-local names. Reserve W1.8's three TypeId codes. Numeric pseudonyms
-- and all remaining ASCII labels live in separate ranges modulo two.
def V.code : V → Nat
  | .s "PUBLIC" => 0
  | .s "SIGN" => 1
  | .s "UNSET" => 2
  | .n val => 3 + 2*val
  | .s val => 4 + 2 * val.toList.foldl (fun n c => n * 128 + c.toNat) 1
  | _ => 0

def digit (c : Char) : Nat :=
  let n := c.toNat
  if 65 ≤ n && n ≤ 90 then n - 65 else if 97 ≤ n && n ≤ 122 then n - 71
  else if 48 ≤ n && n ≤ 57 then n + 4 else if n == 45 then 62 else if n == 95 then 63 else 64

def decode64 (s : String) : Bytes × Bool := Id.run do
  let mut valid := true
  let mut rem := 0
  let mut bits := 0
  let mut out := []
  for c in s.toList do
    let d := digit c
    valid := valid && d < 64
    rem := rem * 64 + d
    bits := bits + 6
    if bits ≥ 8 then
      bits := bits - 8
      out := UInt8.ofNat (rem / 2^bits) :: out
      rem := rem % 2^bits
  return (⟨out.reverse⟩, valid && bits < 6 && rem == 0)

def unpack (s : String) : Option Bytes := if (decode64 s).2 then some (decode64 s).1 else none

structure Env where
  getPeer : V → Peer
  getRequest : V → Request
  getResponse : V → Response
  getModeMap : V → ModeMap
  getSuite : V → Suite
  getPending : V → Pending
  getSlot : V → Slot
  getSubject : V → Subject
  getBinding : V → Binding
  getCharge : V → Charge
  getCount : V → Count
  getAuthority : V → Authority
  getTarget : V → Target
  getSetKeyRef : V → (Finset KeyRef)
  getSetSuite : V → (Finset Suite)
  getSetSession : V → (Finset Session)
  hidden : Nat → String → Bytes
  term : Nat → Term
  terms : Nat → Finset Term

def bytes (b : Env) (i : Nat) (k : String) : V → Bytes
  | .s s => (decode64 s).1
  | _ => b.hidden i k

def optional {α : Type} (x : V) (f : V → α) : Option α :=
  if x == .z then none else some (f x)

-- Closed v1 payload vocabulary in schema order. Reader validates scalar sorts.
inductive Payload where
  | ConfigBound (x0 x1 x2 x3 x4 x5 : V)
  | TrustChecked (x0 x1 x2 x3 x4 : V)
  | ClientSend (x0 x1 x2 : V)
  | RequestReceived (x0 x1 x2 : V)
  | ServerResponseSent (x0 x1 x2 x3 : V)
  | ResponseReceived (x0 x1 x2 : V)
  | EnvelopeChecked (x0 x1 x2 x3 x4 x5 x6 : V)
  | SigVerified (x0 x1 x2 x3 x4 x5 : V)
  | SuiteChecked (x0 x1 x2 x3 x4 x5 : V)
  | ModeChecked (x0 x1 x2 x3 x4 x5 x6 : V)
  | ReplayRecorded (x0 x1 x2 x3 x4 x5 : V)
  | ServiceAccepted (x0 x1 x2 x3 : V)
  | Dispatch (x0 x1 x2 : V)
  | Rejected (x0 x1 x2 : V)
  | Effect (x0 x1 x2 : V)
  | PendingCreated (x0 : V)
  | ResponseAcceptedAndConsumed (x0 x1 x2 x3 : V)
  | RegistrationChallenge (x0 x1 x2 x3 x4 : V)
  | RegistrationVerified (x0 x1 x2 x3 x4 x5 x6 : V)
  | RunOpened (x0 x1 x2 x3 x4 : V)
  | FactorCompleted (x0 x1 x2 x3 : V)
  | SessionCreated (x0 x1 : V)
  | SessionEnded (x0 x1 x2 : V)
  | PolicyApplied (x0 x1 x2 x3 x4 : V)
  | AttemptReserved (x0 x1 x2 : V)
  | EvaluationReleased (x0 x1 : V)
  | KE3Checked (x0 x1 x2 : V)
  | AttemptSettled (x0 x1 x2 x3 : V)
  | BudgetReopened (x0 x1 x2 x3 : V)
  | ChallengeIssued (x0 x1 x2 x3 x4 : V)
  | ChallengeInvalidated (x0 x1 : V)
  | LocalUV (x0 x1 x2 x3 x4 : V)
  | TokenAuthorized (x0 x1 x2 x3 : V)
  | AssertionIssued (x0 x1 x2 x3 x4 x5 : V)
  | AssertionAccepted (x0 x1 x2 x3 x4 x5 x6 x7 x8 : V)
  | OobAuthorized (x0 x1 x2 x3 x4 x5 : V)
  | ChangeClosed (x0 x1 x2 x3 x4 : V)
  | ChangeStarted (x0 x1 x2 x3 x4 x5 : V)
  | GenerationChange (x0 x1 x2 x3 x4 x5 x6 x7 : V)
  | LongTermExposure (x0 x1 x2 x3 : V)
  | ExtractDevice (x0 x1 : V)
  | SignAccess (x0 x1 x2 x3 : V)
  | UVOp (x0 x1 x2 x3 : V)
  | DepwdOp (x0 x1 x2 x3 : V)
  | LeakFactor (x0 x1 : V)
  | DBLeak (x0 x1 : V)
  | ServerControl (x0 x1 : V)
  | RevealSession (x0 x1 x2 : V)
  | OobCompromise (x0 x1 : V)
  | AdminCompromise (x0 x1 x2 : V)
  | ClientControl (x0 x1 : V)
  | TrustLoss (x0 x1 x2 : V)
  | Erase (x0 x1 x2 x3 : V)
  | TestSelected (x0 x1 x2 x3 x4 x5 x6 x7 x8 : V)
  | TestBound (x0 x1 : V)
  | Observation (x0 x1 x2 : V)
  deriving Inhabited

abbrev Fields := List (String × V)

def Payload.tag : Payload → String
  | .ConfigBound .. => "ConfigBound"
  | .TrustChecked .. => "TrustChecked"
  | .ClientSend .. => "ClientSend"
  | .RequestReceived .. => "RequestReceived"
  | .ServerResponseSent .. => "ServerResponseSent"
  | .ResponseReceived .. => "ResponseReceived"
  | .EnvelopeChecked .. => "EnvelopeChecked"
  | .SigVerified .. => "SigVerified"
  | .SuiteChecked .. => "SuiteChecked"
  | .ModeChecked .. => "ModeChecked"
  | .ReplayRecorded .. => "ReplayRecorded"
  | .ServiceAccepted .. => "ServiceAccepted"
  | .Dispatch .. => "Dispatch"
  | .Rejected .. => "Rejected"
  | .Effect .. => "Effect"
  | .PendingCreated .. => "PendingCreated"
  | .ResponseAcceptedAndConsumed .. => "ResponseAcceptedAndConsumed"
  | .RegistrationChallenge .. => "RegistrationChallenge"
  | .RegistrationVerified .. => "RegistrationVerified"
  | .RunOpened .. => "RunOpened"
  | .FactorCompleted .. => "FactorCompleted"
  | .SessionCreated .. => "SessionCreated"
  | .SessionEnded .. => "SessionEnded"
  | .PolicyApplied .. => "PolicyApplied"
  | .AttemptReserved .. => "AttemptReserved"
  | .EvaluationReleased .. => "EvaluationReleased"
  | .KE3Checked .. => "KE3Checked"
  | .AttemptSettled .. => "AttemptSettled"
  | .BudgetReopened .. => "BudgetReopened"
  | .ChallengeIssued .. => "ChallengeIssued"
  | .ChallengeInvalidated .. => "ChallengeInvalidated"
  | .LocalUV .. => "LocalUV"
  | .TokenAuthorized .. => "TokenAuthorized"
  | .AssertionIssued .. => "AssertionIssued"
  | .AssertionAccepted .. => "AssertionAccepted"
  | .OobAuthorized .. => "OobAuthorized"
  | .ChangeClosed .. => "ChangeClosed"
  | .ChangeStarted .. => "ChangeStarted"
  | .GenerationChange .. => "GenerationChange"
  | .LongTermExposure .. => "LongTermExposure"
  | .ExtractDevice .. => "ExtractDevice"
  | .SignAccess .. => "SignAccess"
  | .UVOp .. => "UVOp"
  | .DepwdOp .. => "DepwdOp"
  | .LeakFactor .. => "LeakFactor"
  | .DBLeak .. => "DBLeak"
  | .ServerControl .. => "ServerControl"
  | .RevealSession .. => "RevealSession"
  | .OobCompromise .. => "OobCompromise"
  | .AdminCompromise .. => "AdminCompromise"
  | .ClientControl .. => "ClientControl"
  | .TrustLoss .. => "TrustLoss"
  | .Erase .. => "Erase"
  | .TestSelected .. => "TestSelected"
  | .TestBound .. => "TestBound"
  | .Observation .. => "Observation"

def Payload.fields : Payload → Fields
  | .ConfigBound x0 x1 x2 x3 x4 x5 => [("endpoint", x0), ("peer", x1), ("version", x2), ("keys", x3), ("modes", x4), ("suites", x5)]
  | .TrustChecked x0 x1 x2 x3 x4 => [("endpoint", x0), ("contract", x1), ("target", x2), ("evidence", x3), ("ok", x4)]
  | .ClientSend x0 x1 x2 => [("q", x0), ("header", x1), ("wire", x2)]
  | .RequestReceived x0 x1 x2 => [("server", x0), ("route", x1), ("wire", x2)]
  | .ServerResponseSent x0 x1 x2 x3 => [("request", x0), ("a", x1), ("header", x2), ("wire", x3)]
  | .ResponseReceived x0 x1 x2 => [("client", x0), ("route", x1), ("wire", x2)]
  | .EnvelopeChecked x0 x1 x2 x3 x4 x5 x6 => [("rx", x0), ("version", x1), ("peer", x2), ("mode", x3), ("session", x4), ("header", x5), ("ok", x6)]
  | .SigVerified x0 x1 x2 x3 x4 x5 => [("rx", x0), ("peer", x1), ("role", x2), ("key", x3), ("signingInput", x4), ("ok", x5)]
  | .SuiteChecked x0 x1 x2 x3 x4 x5 => [("rx", x0), ("version", x1), ("role", x2), ("actual", x3), ("required", x4), ("ok", x5)]
  | .ModeChecked x0 x1 x2 x3 x4 x5 x6 => [("rx", x0), ("ctx", x1), ("version", x2), ("type", x3), ("allowed", x4), ("actual", x5), ("ok", x6)]
  | .ReplayRecorded x0 x1 x2 x3 x4 x5 => [("rx", x0), ("ctx", x1), ("client", x2), ("nonce", x3), ("iat", x4), ("now", x5)]
  | .ServiceAccepted x0 x1 x2 x3 => [("rx", x0), ("q", x1), ("task", x2), ("now", x3)]
  | .Dispatch x0 x1 x2 => [("rx", x0), ("ctx", x1), ("handler", x2)]
  | .Rejected x0 x1 x2 => [("rx", x0), ("stage", x1), ("reason", x2)]
  | .Effect x0 x1 x2 => [("accept", x0), ("operation", x1), ("effect", x2)]
  | .PendingCreated x0 => [("p", x0)]
  | .ResponseAcceptedAndConsumed x0 x1 x2 x3 => [("rx", x0), ("entry", x1), ("a", x2), ("now", x3)]
  | .RegistrationChallenge x0 x1 x2 x3 x4 => [("peer", x0), ("slot", x1), ("run", x2), ("challenge", x3), ("expires", x4)]
  | .RegistrationVerified x0 x1 x2 x3 x4 x5 x6 => [("rx", x0), ("peer", x1), ("slot", x2), ("run", x3), ("challenge", x4), ("key", x5), ("ok", x6)]
  | .RunOpened x0 x1 x2 x3 x4 => [("subject", x0), ("run", x1), ("purpose", x2), ("task", x3), ("expires", x4)]
  | .FactorCompleted x0 x1 x2 x3 => [("subject", x0), ("run", x1), ("task", x2), ("transcript", x3)]
  | .SessionCreated x0 x1 => [("session", x0), ("binding", x1)]
  | .SessionEnded x0 x1 x2 => [("session", x0), ("reason", x1), ("now", x2)]
  | .PolicyApplied x0 x1 x2 x3 x4 => [("peer", x0), ("action", x1), ("source", x2), ("accepted", x3), ("affected", x4)]
  | .AttemptReserved x0 x1 x2 => [("charge", x0), ("before", x1), ("after", x2)]
  | .EvaluationReleased x0 x1 => [("charge", x0), ("output", x1)]
  | .KE3Checked x0 x1 x2 => [("subject", x0), ("run", x1), ("ok", x2)]
  | .AttemptSettled x0 x1 x2 x3 => [("charge", x0), ("outcome", x1), ("before", x2), ("after", x3)]
  | .BudgetReopened x0 x1 x2 x3 => [("subject", x0), ("cause", x1), ("before", x2), ("after", x3)]
  | .ChallengeIssued x0 x1 x2 x3 x4 => [("subject", x0), ("run", x1), ("challenge", x2), ("token", x3), ("expires", x4)]
  | .ChallengeInvalidated x0 x1 => [("challenge", x0), ("reason", x1)]
  | .LocalUV x0 x1 x2 x3 x4 => [("device", x0), ("method", x1), ("window", x2), ("attempt", x3), ("outcome", x4)]
  | .TokenAuthorized x0 x1 x2 x3 => [("device", x0), ("token", x1), ("scope", x2), ("expires", x3)]
  | .AssertionIssued x0 x1 x2 x3 x4 x5 => [("subject", x0), ("challenge", x1), ("credential", x2), ("input", x3), ("up", x4), ("uv", x5)]
  | .AssertionAccepted x0 x1 x2 x3 x4 x5 x6 x7 x8 => [("rx", x0), ("subject", x1), ("run", x2), ("challenge", x3), ("credential", x4), ("origin", x5), ("rp", x6), ("up", x7), ("uv", x8)]
  | .OobAuthorized x0 x1 x2 x3 x4 x5 => [("slot", x0), ("principal", x1), ("reg", x2), ("operation", x3), ("grant", x4), ("expires", x5)]
  | .ChangeClosed x0 x1 x2 x3 x4 => [("peer", x0), ("slot", x1), ("run", x2), ("operation", x3), ("outcome", x4)]
  | .ChangeStarted x0 x1 x2 x3 x4 x5 => [("peer", x0), ("slot", x1), ("run", x2), ("operation", x3), ("expected", x4), ("authority", x5)]
  | .GenerationChange x0 x1 x2 x3 x4 x5 x6 x7 => [("peer", x0), ("slot", x1), ("run", x2), ("operation", x3), ("old", x4), ("new", x5), ("record", x6), ("authority", x7)]
  | .LongTermExposure x0 x1 x2 x3 => [("endpoint", x0), ("target", x1), ("keys", x2), ("exposed", x3)]
  | .ExtractDevice x0 x1 => [("target", x0), ("key", x1)]
  | .SignAccess x0 x1 x2 x3 => [("target", x0), ("key", x1), ("scope", x2), ("valid", x3)]
  | .UVOp x0 x1 x2 x3 => [("target", x0), ("device", x1), ("scope", x2), ("result", x3)]
  | .DepwdOp x0 x1 x2 x3 => [("target", x0), ("key", x1), ("inputRef", x2), ("result", x3)]
  | .LeakFactor x0 x1 => [("target", x0), ("kind", x1)]
  | .DBLeak x0 x1 => [("ctx", x0), ("snapshot", x1)]
  | .ServerControl x0 x1 => [("ctx", x0), ("scope", x1)]
  | .RevealSession x0 x1 x2 => [("session", x0), ("endpoint", x1), ("exposed", x2)]
  | .OobCompromise x0 x1 => [("target", x0), ("power", x1)]
  | .AdminCompromise x0 x1 x2 => [("target", x0), ("role", x1), ("scope", x2)]
  | .ClientControl x0 x1 => [("target", x0), ("scope", x1)]
  | .TrustLoss x0 x1 x2 => [("ctx", x0), ("component", x1), ("scope", x2)]
  | .Erase x0 x1 x2 x3 => [("endpoint", x0), ("object", x1), ("material", x2), ("key", x3)]
  | .TestSelected x0 x1 x2 x3 x4 x5 x6 x7 x8 => [("test", x0), ("peer", x1), ("direction", x2), ("mode", x3), ("session", x4), ("left", x5), ("right", x6), ("observer", x7), ("schedule", x8)]
  | .TestBound x0 x1 => [("test", x0), ("send", x1)]
  | .Observation x0 x1 x2 => [("observer", x0), ("source", x1), ("value", x2)]

def Payload.ref : Payload → Inventory.Ref
  | .ConfigBound .. => .ConfigBound
  | .TrustChecked .. => .TrustChecked
  | .ClientSend .. => .ClientSend
  | .RequestReceived .. => .RequestReceived
  | .ServerResponseSent .. => .ServerResponseSent
  | .ResponseReceived .. => .ResponseReceived
  | .EnvelopeChecked .. => .EnvelopeChecked
  | .SigVerified .. => .SigVerified
  | .SuiteChecked .. => .SuiteChecked
  | .ModeChecked .. => .ModeChecked
  | .ReplayRecorded .. => .ReplayRecorded
  | .ServiceAccepted .. => .ServiceAccepted
  | .Dispatch .. => .Dispatch
  | .Rejected .. => .Rejected
  | .Effect .. => .Effect
  | .PendingCreated .. => .PendingCreated
  | .ResponseAcceptedAndConsumed .. => .ResponseAcceptedAndConsumed
  | .RegistrationChallenge .. => .RegistrationChallenge
  | .RegistrationVerified .. => .RegistrationVerified
  | .RunOpened .. => .RunOpened
  | .FactorCompleted .. => .FactorCompleted
  | .SessionCreated .. => .SessionCreated
  | .SessionEnded .. => .SessionEnded
  | .PolicyApplied .. => .PolicyApplied
  | .AttemptReserved .. => .AttemptReserved
  | .EvaluationReleased .. => .EvaluationReleased
  | .KE3Checked .. => .KE3Checked
  | .AttemptSettled .. => .AttemptSettled
  | .BudgetReopened .. => .BudgetReopened
  | .ChallengeIssued .. => .ChallengeIssued
  | .ChallengeInvalidated .. => .ChallengeInvalidated
  | .LocalUV .. => .LocalUV
  | .TokenAuthorized .. => .TokenAuthorized
  | .AssertionIssued .. => .AssertionIssued
  | .AssertionAccepted .. => .AssertionAccepted
  | .OobAuthorized .. => .OobAuthorized
  | .ChangeClosed .. => .ChangeClosed
  | .ChangeStarted .. => .ChangeStarted
  | .GenerationChange .. => .GenerationChange
  | .LongTermExposure .. => .LongTermExposure
  | .ExtractDevice .. => .ExtractDevice
  | .SignAccess .. => .SignAccess
  | .UVOp .. => .UVOp
  | .DepwdOp .. => .DepwdOp
  | .LeakFactor .. => .LeakFactor
  | .DBLeak .. => .DBLeak
  | .ServerControl .. => .ServerControl
  | .RevealSession .. => .RevealSession
  | .OobCompromise .. => .OobCompromise
  | .AdminCompromise .. => .AdminCompromise
  | .ClientControl .. => .ClientControl
  | .TrustLoss .. => .TrustLoss
  | .Erase .. => .Erase
  | .TestSelected .. => .TestSelected
  | .TestBound .. => .TestBound
  | .Observation .. => .Observation

set_option linter.unusedVariables false in
def Payload.gaps : Payload → List String
  | .ConfigBound x0 x1 x2 x3 x4 x5 => ["ConfigBound.peer"] ++ ["ConfigBound.keys"] ++ ["ConfigBound.modes"] ++ ["ConfigBound.suites"]
  | .TrustChecked x0 x1 x2 x3 x4 => ["TrustChecked.target"]
  | .ClientSend x0 x1 x2 => ["ClientSend.q"] ++ (if x1 == .z then ["ClientSend.header"] else []) ++ (if x2 == .z then ["ClientSend.wire"] else [])
  | .RequestReceived x0 x1 x2 => (if x2 == .z then ["RequestReceived.wire"] else [])
  | .ServerResponseSent x0 x1 x2 x3 => ["ServerResponseSent.a"] ++ (if x2 == .z then ["ServerResponseSent.header"] else []) ++ (if x3 == .z then ["ServerResponseSent.wire"] else [])
  | .ResponseReceived x0 x1 x2 => (if x2 == .z then ["ResponseReceived.wire"] else [])
  | .EnvelopeChecked x0 x1 x2 x3 x4 x5 x6 => (if x2 == .z then [] else ["EnvelopeChecked.peer"]) ++ (if x5 == .z then ["EnvelopeChecked.header"] else [])
  | .SigVerified x0 x1 x2 x3 x4 x5 => ["SigVerified.peer"] ++ (if x4 == .z then ["SigVerified.signingInput"] else [])
  | .SuiteChecked x0 x1 x2 x3 x4 x5 => ["SuiteChecked.actual"] ++ ["SuiteChecked.required"]
  | .ModeChecked x0 x1 x2 x3 x4 x5 x6 => []
  | .ReplayRecorded x0 x1 x2 x3 x4 x5 => []
  | .ServiceAccepted x0 x1 x2 x3 => ["ServiceAccepted.q"]
  | .Dispatch x0 x1 x2 => []
  | .Rejected x0 x1 x2 => []
  | .Effect x0 x1 x2 => []
  | .PendingCreated x0 => ["PendingCreated.p"]
  | .ResponseAcceptedAndConsumed x0 x1 x2 x3 => ["ResponseAcceptedAndConsumed.a"]
  | .RegistrationChallenge x0 x1 x2 x3 x4 => ["RegistrationChallenge.peer"] ++ ["RegistrationChallenge.slot"]
  | .RegistrationVerified x0 x1 x2 x3 x4 x5 x6 => ["RegistrationVerified.peer"] ++ ["RegistrationVerified.slot"]
  | .RunOpened x0 x1 x2 x3 x4 => ["RunOpened.subject"]
  | .FactorCompleted x0 x1 x2 x3 => ["FactorCompleted.subject"]
  | .SessionCreated x0 x1 => ["SessionCreated.binding"]
  | .SessionEnded x0 x1 x2 => []
  | .PolicyApplied x0 x1 x2 x3 x4 => ["PolicyApplied.peer"] ++ ["PolicyApplied.affected"]
  | .AttemptReserved x0 x1 x2 => ["AttemptReserved.charge"] ++ ["AttemptReserved.before"] ++ ["AttemptReserved.after"]
  | .EvaluationReleased x0 x1 => ["EvaluationReleased.charge"] ++ ["EvaluationReleased.output"]
  | .KE3Checked x0 x1 x2 => ["KE3Checked.subject"]
  | .AttemptSettled x0 x1 x2 x3 => ["AttemptSettled.charge"] ++ ["AttemptSettled.before"] ++ ["AttemptSettled.after"]
  | .BudgetReopened x0 x1 x2 x3 => ["BudgetReopened.subject"] ++ ["BudgetReopened.before"] ++ ["BudgetReopened.after"]
  | .ChallengeIssued x0 x1 x2 x3 x4 => ["ChallengeIssued.subject"]
  | .ChallengeInvalidated x0 x1 => []
  | .LocalUV x0 x1 x2 x3 x4 => []
  | .TokenAuthorized x0 x1 x2 x3 => []
  | .AssertionIssued x0 x1 x2 x3 x4 x5 => ["AssertionIssued.subject"] ++ (if x3 == .z then ["AssertionIssued.input"] else [])
  | .AssertionAccepted x0 x1 x2 x3 x4 x5 x6 x7 x8 => ["AssertionAccepted.subject"]
  | .OobAuthorized x0 x1 x2 x3 x4 x5 => ["OobAuthorized.slot"]
  | .ChangeClosed x0 x1 x2 x3 x4 => ["ChangeClosed.peer"] ++ ["ChangeClosed.slot"]
  | .ChangeStarted x0 x1 x2 x3 x4 x5 => ["ChangeStarted.peer"] ++ ["ChangeStarted.slot"] ++ (if x5 == .z then [] else ["ChangeStarted.authority"])
  | .GenerationChange x0 x1 x2 x3 x4 x5 x6 x7 => ["GenerationChange.peer"] ++ ["GenerationChange.slot"] ++ ["GenerationChange.authority"]
  | .LongTermExposure x0 x1 x2 x3 => ["LongTermExposure.target"] ++ ["LongTermExposure.keys"] ++ ["LongTermExposure.exposed"]
  | .ExtractDevice x0 x1 => ["ExtractDevice.target"]
  | .SignAccess x0 x1 x2 x3 => ["SignAccess.target"]
  | .UVOp x0 x1 x2 x3 => ["UVOp.target"]
  | .DepwdOp x0 x1 x2 x3 => ["DepwdOp.target"]
  | .LeakFactor x0 x1 => ["LeakFactor.target"]
  | .DBLeak x0 x1 => ["DBLeak.snapshot"]
  | .ServerControl x0 x1 => []
  | .RevealSession x0 x1 x2 => ["RevealSession.exposed"]
  | .OobCompromise x0 x1 => ["OobCompromise.target"]
  | .AdminCompromise x0 x1 x2 => ["AdminCompromise.target"]
  | .ClientControl x0 x1 => ["ClientControl.target"]
  | .TrustLoss x0 x1 x2 => []
  | .Erase x0 x1 x2 x3 => []
  | .TestSelected x0 x1 x2 x3 x4 x5 x6 x7 x8 => ["TestSelected.peer"] ++ (if x5 == .z then ["TestSelected.left"] else []) ++ (if x6 == .z then ["TestSelected.right"] else [])
  | .TestBound x0 x1 => []
  | .Observation x0 x1 x2 => ["Observation.value"]

set_option linter.unusedVariables false in
def Payload.event (b : Env) (i : Nat) (ctx : V) : Payload → Event
  | .ConfigBound x0 x1 x2 x3 x4 x5 => .ConfigBound ⟨x0.code⟩ (b.getPeer x1) ⟨x2.code⟩ (b.getSetKeyRef x3) (b.getModeMap x4) (b.getSetSuite x5)
  | .TrustChecked x0 x1 x2 x3 x4 => .TrustChecked ⟨x0.code⟩ ⟨x1.code⟩ (b.getTarget x2) ⟨x3.code⟩ x4.flag
  | .ClientSend x0 x1 x2 => .ClientSend (b.getRequest x0) (bytes b i "header" x1) (bytes b i "wire" x2)
  | .RequestReceived x0 x1 x2 => .RequestReceived ⟨x0.code⟩ ⟨x1.code⟩ (bytes b i "wire" x2)
  | .ServerResponseSent x0 x1 x2 x3 => .ServerResponseSent ⟨x0.num⟩ (b.getResponse x1) (bytes b i "header" x2) (bytes b i "wire" x3)
  | .ResponseReceived x0 x1 x2 => .ResponseReceived ⟨x0.code⟩ ⟨x1.code⟩ (bytes b i "wire" x2)
  | .EnvelopeChecked x0 x1 x2 x3 x4 x5 x6 => .EnvelopeChecked ⟨x0.num⟩ ⟨x1.code⟩ (optional x2 fun a => (b.getPeer a)) (optional x3 fun a => a.mode) (optional x4 fun a => ⟨⟨ctx.code⟩, a.code⟩) (bytes b i "header" x5) x6.flag
  | .SigVerified x0 x1 x2 x3 x4 x5 => .SigVerified ⟨x0.num⟩ (b.getPeer x1) ⟨x2.code⟩ ⟨x3.code⟩ (bytes b i "signingInput" x4) x5.flag
  | .SuiteChecked x0 x1 x2 x3 x4 x5 => .SuiteChecked ⟨x0.num⟩ ⟨x1.code⟩ ⟨x2.code⟩ (b.getSuite x3) (b.getSuite x4) x5.flag
  | .ModeChecked x0 x1 x2 x3 x4 x5 x6 => .ModeChecked ⟨x0.num⟩ ⟨x1.code⟩ ⟨x2.code⟩ ⟨x3.code⟩ (optional x4 fun a => ⟨[a.mode]⟩) x5.mode x6.flag
  | .ReplayRecorded x0 x1 x2 x3 x4 x5 => .ReplayRecorded ⟨x0.num⟩ ⟨x1.code⟩ ⟨x2.code⟩ ⟨x3.code⟩ ⟨x4.num⟩ ⟨x5.num⟩
  | .ServiceAccepted x0 x1 x2 x3 => .ServiceAccepted ⟨x0.num⟩ (b.getRequest x1) (optional x2 fun a => ⟨a.code⟩) ⟨x3.num⟩
  | .Dispatch x0 x1 x2 => .Dispatch ⟨x0.num⟩ ⟨x1.code⟩ ⟨x2.code⟩
  | .Rejected x0 x1 x2 => .Rejected ⟨x0.num⟩ ⟨x1.code⟩ ⟨x2.code⟩
  | .Effect x0 x1 x2 => .Effect ⟨x0.num⟩ ⟨x1.code⟩ ⟨x2.code⟩
  | .PendingCreated x0 => .PendingCreated (b.getPending x0)
  | .ResponseAcceptedAndConsumed x0 x1 x2 x3 => .ResponseAcceptedAndConsumed ⟨x0.num⟩ ⟨x1.code⟩ (b.getResponse x2) ⟨x3.num⟩
  | .RegistrationChallenge x0 x1 x2 x3 x4 => .RegistrationChallenge (b.getPeer x0) (b.getSlot x1) ⟨x2.code⟩ ⟨x3.code⟩ ⟨x4.num⟩
  | .RegistrationVerified x0 x1 x2 x3 x4 x5 x6 => .RegistrationVerified ⟨x0.num⟩ (b.getPeer x1) (b.getSlot x2) ⟨x3.code⟩ ⟨x4.code⟩ ⟨x5.code⟩ x6.flag
  | .RunOpened x0 x1 x2 x3 x4 => .RunOpened (b.getSubject x0) ⟨x1.code⟩ ⟨x2.code⟩ ⟨x3.code⟩ ⟨x4.num⟩
  | .FactorCompleted x0 x1 x2 x3 => .FactorCompleted (b.getSubject x0) ⟨x1.code⟩ ⟨x2.code⟩ ⟨x3.code⟩
  | .SessionCreated x0 x1 => .SessionCreated ⟨⟨ctx.code⟩, x0.code⟩ (b.getBinding x1)
  | .SessionEnded x0 x1 x2 => .SessionEnded ⟨⟨ctx.code⟩, x0.code⟩ ⟨x1.code⟩ ⟨x2.num⟩
  | .PolicyApplied x0 x1 x2 x3 x4 => .PolicyApplied (b.getPeer x0) ⟨x1.code⟩ ⟨x2.num⟩ x3.flag (b.getSetSession x4)
  | .AttemptReserved x0 x1 x2 => .AttemptReserved (b.getCharge x0) (b.getCount x1) (b.getCount x2)
  | .EvaluationReleased x0 x1 => .EvaluationReleased (b.getCharge x0) (b.term i)
  | .KE3Checked x0 x1 x2 => .KE3Checked (b.getSubject x0) ⟨x1.code⟩ x2.flag
  | .AttemptSettled x0 x1 x2 x3 => .AttemptSettled (b.getCharge x0) x1.result (b.getCount x2) (b.getCount x3)
  | .BudgetReopened x0 x1 x2 x3 => .BudgetReopened (b.getSubject x0) ⟨x1.code⟩ (b.getCount x2) (b.getCount x3)
  | .ChallengeIssued x0 x1 x2 x3 x4 => .ChallengeIssued (b.getSubject x0) ⟨x1.code⟩ ⟨x2.code⟩ ⟨x3.code⟩ ⟨x4.num⟩
  | .ChallengeInvalidated x0 x1 => .ChallengeInvalidated ⟨x0.code⟩ ⟨x1.code⟩
  | .LocalUV x0 x1 x2 x3 x4 => .LocalUV ⟨x0.code⟩ ⟨x1.code⟩ ⟨x2.code⟩ ⟨x3.code⟩ x4.result
  | .TokenAuthorized x0 x1 x2 x3 => .TokenAuthorized ⟨x0.code⟩ ⟨x1.code⟩ ⟨x2.code⟩ ⟨x3.num⟩
  | .AssertionIssued x0 x1 x2 x3 x4 x5 => .AssertionIssued (b.getSubject x0) ⟨x1.code⟩ ⟨x2.code⟩ (bytes b i "input" x3) x4.flag x5.flag
  | .AssertionAccepted x0 x1 x2 x3 x4 x5 x6 x7 x8 => .AssertionAccepted ⟨x0.num⟩ (b.getSubject x1) ⟨x2.code⟩ ⟨x3.code⟩ ⟨x4.code⟩ ⟨x5.code⟩ ⟨x6.code⟩ x7.flag x8.flag
  | .OobAuthorized x0 x1 x2 x3 x4 x5 => .OobAuthorized (b.getSlot x0) ⟨x1.code⟩ ⟨x2.code⟩ x3.change ⟨x4.code⟩ ⟨x5.num⟩
  | .ChangeClosed x0 x1 x2 x3 x4 => .ChangeClosed (b.getPeer x0) (b.getSlot x1) ⟨x2.code⟩ x3.change x4.result
  | .ChangeStarted x0 x1 x2 x3 x4 x5 => .ChangeStarted (b.getPeer x0) (b.getSlot x1) ⟨x2.code⟩ x3.change (optional x4 fun a => ⟨a.code⟩) (optional x5 fun a => (b.getAuthority a))
  | .GenerationChange x0 x1 x2 x3 x4 x5 x6 x7 => .GenerationChange (b.getPeer x0) (b.getSlot x1) ⟨x2.code⟩ x3.change (optional x4 fun a => ⟨a.code⟩) ⟨x5.code⟩ ⟨x6.code⟩ (b.getAuthority x7)
  | .LongTermExposure x0 x1 x2 x3 => .LongTermExposure ⟨x0.code⟩ (b.getTarget x1) (b.getSetKeyRef x2) (b.terms i)
  | .ExtractDevice x0 x1 => .ExtractDevice (b.getTarget x0) ⟨x1.code⟩
  | .SignAccess x0 x1 x2 x3 => .SignAccess (b.getTarget x0) ⟨x1.code⟩ ⟨x2.code⟩ ⟨x3.code⟩
  | .UVOp x0 x1 x2 x3 => .UVOp (b.getTarget x0) ⟨x1.code⟩ ⟨x2.code⟩ x3.result
  | .DepwdOp x0 x1 x2 x3 => .DepwdOp (b.getTarget x0) ⟨x1.code⟩ ⟨x2.code⟩ ⟨x3.code⟩
  | .LeakFactor x0 x1 => .LeakFactor (b.getTarget x0) ⟨x1.code⟩
  | .DBLeak x0 x1 => .DBLeak ⟨x0.code⟩ (b.terms i)
  | .ServerControl x0 x1 => .ServerControl ⟨x0.code⟩ ⟨x1.code⟩
  | .RevealSession x0 x1 x2 => .RevealSession ⟨⟨ctx.code⟩, x0.code⟩ ⟨x1.code⟩ (b.terms i)
  | .OobCompromise x0 x1 => .OobCompromise (b.getTarget x0) ⟨x1.code⟩
  | .AdminCompromise x0 x1 x2 => .AdminCompromise (b.getTarget x0) ⟨x1.code⟩ ⟨x2.code⟩
  | .ClientControl x0 x1 => .ClientControl (b.getTarget x0) ⟨x1.code⟩
  | .TrustLoss x0 x1 x2 => .TrustLoss ⟨x0.code⟩ ⟨x1.code⟩ ⟨x2.code⟩
  | .Erase x0 x1 x2 x3 => .Erase ⟨x0.code⟩ ⟨x1.code⟩ ⟨x2.code⟩ (optional x3 fun a => ⟨a.code⟩)
  | .TestSelected x0 x1 x2 x3 x4 x5 x6 x7 x8 => .TestSelected ⟨x0.code⟩ (b.getPeer x1) (if x2 == .s "request" then .request else .response) x3.mode (optional x4 fun a => ⟨⟨ctx.code⟩, a.code⟩) (bytes b i "left" x5) (bytes b i "right" x6) ⟨x7.code⟩ ⟨x8.code⟩
  | .TestBound x0 x1 => .TestBound ⟨x0.code⟩ ⟨x1.num⟩
  | .Observation x0 x1 x2 => .Observation ⟨x0.code⟩ ⟨x1.num⟩ (b.term i)

structure R where
  view : Nat
  stamp : Nat
  id : Nat
  p : Payload
  actor : String
  ctx : String
  outcome : String
  reason : V
  facts : Fields
  deriving Inhabited

def R.tag (r : R) := r.p.tag
def R.arg (r : R) (k : String) := (r.p.fields.lookup k).getD .z
def R.f (r : R) (k : String) := (r.facts.lookup k).getD .z
def R.row (b : Env) (r : R) : Row := ⟨⟨r.stamp⟩, ⟨r.id⟩, r.p.event b r.id (.s r.ctx)⟩
def history (b : Env) (rs : List R) : History := ⟨rs.map (R.row b)⟩
def gaps (rs : List R) := (rs.flatMap (·.p.gaps)).eraseDups
def shape (rs : List R) := rs.map fun r => (r.p.ref, r.p.fields.length)

-- Exact canonical preimage. This also pins field order and the trailing LF.
def quote (s : String) := "\"" ++ s ++ "\""
def V.json : V → String
  | .n val => toString val
  | .b true => "true"
  | .b false => "false"
  | .s val => quote val
  | .z => "null"
def obj (pairs : Fields) : String :=
  "{" ++ String.intercalate "," (pairs.map fun (k,v) => quote k ++ ":" ++ v.json) ++ "}"
def render (r : R) :=
  "{\"view\":" ++ toString r.view ++ ",\"internal\":{\"at\":" ++ toString r.stamp ++
  ",\"id\":" ++ toString r.id ++ ",\"event\":" ++ quote r.tag ++ ",\"actor\":" ++
  quote r.actor ++ ",\"ctx\":" ++ quote r.ctx ++ ",\"outcome\":" ++ quote r.outcome ++
  ",\"reason\":" ++ r.reason.json ++ ",\"fields\":" ++ obj r.p.fields ++
  ",\"facts\":" ++ obj r.facts ++ "}}"
def header (key : String) (layer := "L1") :=
  obj [("schema",.s "r2ps-trace-1"),("layer",.s layer),("case",.s key)]
def file (key : String) (rs : List R) :=
  header key ++ "\n" ++ String.join (rs.map fun r => render r ++ "\n")

end Replay
