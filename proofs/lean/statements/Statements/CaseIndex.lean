import Statements.Manifest
import Statements.TransportCases
import Statements.G5
import Statements.Privacy
import Statements.Change

/-! W1.7 per-key projections. These finite observations are inputs to a
    statement check, not an assertion of model-level reachability (L1250). -/
namespace Statements.Inventory

def samples (c : Case) : List History :=
  let has := c.values.contains
  let m : Mechanism := if has "opq" then .opq else .fido
  let mode : Mode := if has "one" then .one else .two
  let cl : ResponseClass := if has "error" then .error else .success
  let p : Privacy.Witness.Transport := if has "one" then .one else if has "opq"
    then .opaque else if has "platform" then .platform else .managed
  let dir : Privacy.Class := if has "response" then .response .success else .request
  let val := Privacy.Witness.field (has "right")
  let a : G5.Sample.ProfileChoice := if has "managed" then .managed else .platform
  let f : W789.Witness.Factor := if has "opq" then .opq else if has "platform"
    then .platform else .managed
  let opt := if has "one" then none else some f
  let k : ChangeKind := if has "first" then .first else if has "update" then .update else .recovery
  let mixed := has "mixed"
  match c.plan.name with
  | "G1a" => [Transport.Example.pair m]
  | "G1b" => [Transport.Example.single m]
  | "G1effect" => [Transport.Example.effectTrace]
  | "G2one" => [Transport.Example.one]
  | "G2two" => [Transport.Example.single m]
  | "G2unknown" => [Transport.Example.reject ⟨2⟩ Transport.Example.allowed]
  | "G2forbidden" => [Transport.Example.reject ⟨1⟩ Transport.Example.allowed]
  | "G3key" => [Privacy.Witness.flow p .request]
  | "G3cek" => [Privacy.Witness.flow p dir]
  | "G3term" => [Privacy.Witness.flow p dir]
  | "G3p" => [Privacy.Witness.world p dir .follow val]
  | "G3err" => [Privacy.Witness.world p (.response .error) .follow val]
  | "G3later1" => [Privacy.Witness.lateFlow p dir]
  | "G3later2" => [Privacy.Witness.lateFlow p dir]
  | "G3policy" => [Privacy.Witness.world .opaque .request .displace val]
  | "G3revoke" => [Privacy.Witness.world .opaque .request .revoke val]
  | "G4a" => [fixture (Transport.Example.reply mode cl)]
  | "G4b" => [fixture (Transport.Example.reply mode cl)]
  | "G4update" => [Transport.Example.finalReply m]
  | "G4transport" => [Transport.Example.loss.trace]
  | "G4expired" => [(Transport.Example.timeout mode).trace]
  | "G5o" => [G5.Sample.commits G5.Sample.account]
  | "G5p" => [G5.Sample.commits G5.Sample.account]
  | "G5free" => [G5.Sample.commits G5.Sample.free]
  | "G5unlock" => [G5.Sample.commits G5.Sample.admin]
  | "G5auto" => [G5.Sample.commits G5.Sample.auto]
  | "G5block" => [G5.Sample.commits G5.Sample.blocked]
  | "G5last" => [G5.Sample.commits G5.Sample.lastOk]
  | "G5cancel" => [G5.Sample.commits G5.Sample.cancelFirst]
  | "G5finish" => [G5.Sample.commits G5.Sample.finishFirst]
  | "G5down" => [G5.Sample.commits G5.Sample.down]
  | "G5other" => [G5.Sample.commits (if has "independent" then G5.Sample.independent else if has "charged" then G5.Sample.covered else G5.Sample.refusal)]
  | "G5f" => [G5.Sample.commits (G5.Sample.localCase a false)]
  | "G5token" => [G5.Sample.commits (G5.Sample.localCase a true)]
  | "G5expired" => [G5.Sample.commits (G5.Sample.expired a)]
  | "G6a" => [Privacy.Witness.snapshotTrace]
  | "G6b" => [Privacy.Witness.deviceTrace]
  | "G7first" => [W789.Witness.sampleChange f .first true]
  | "G7update" => [W789.Witness.sampleChange f .update true]
  | "G7recover" => [W789.Witness.sampleChange f .recovery true]
  | "G7fail" => [W789.Witness.sampleChange f k false]
  | "G7unlock" => [W789.Witness.unlockTrace]
  | "G7revoke" => [W789.Witness.terminal f false false]
  | "G7displace" => [W789.Witness.terminal f false true]
  | "G8a" => [fixture (W789.Witness.dual opt cl)]
  | "G8b" => [fixture (W789.Witness.dual (some f) .success ++ [(W789.Witness.target f .update).event])]
  | "G8revoke" => [W789.Witness.terminal f true false]
  | "G8displace" => [W789.Witness.terminal f true true]
  | "G9envelope" => [W789.Witness.envelope (W789.Witness.sel opt .response) cl mixed, W789.Witness.envelope (W789.Witness.sel opt .request) cl mixed]
  | "G9factor" => [W789.Witness.factorChecks f mixed false, W789.Witness.factorChecks f mixed true]
  | "G9reject" => [W789.Witness.mismatch]
  | _ => []

/-- The receiving role constrains the observation kind where specified.
    Policy and observation sources have no further W1.3 sum tag. -/
def link (e : Event) : Option (Occurrence × List Ref) :=
  match e with
  | .ServerResponseSent x .. | .ReplayRecorded x .. | .ServiceAccepted x ..
  | .ModeChecked x .. | .Dispatch x .. | .RegistrationVerified x .. | .AssertionAccepted x .. =>
    some (x, [.RequestReceived])
  | .ResponseAcceptedAndConsumed x .. => some (x, [.ResponseReceived])
  | .EnvelopeChecked x .. | .SigVerified x .. | .SuiteChecked x .. | .Rejected x .. =>
    some (x, [.RequestReceived, .ResponseReceived])
  | .Effect x .. => some (x, [.ServiceAccepted])
  | .PendingCreated p => some (p.sent, [.ClientSend])
  | .TestBound _ x => some (x, [.ClientSend, .ServerResponseSent])
  | .PolicyApplied _ _ x .. | .Observation _ x _ => some (x, [])
  | _ => none

def rowOK (t : History) (r : Row) : Bool :=
  match link r.event with
  | none => true
  | some (id, kinds) =>
    t.rows.any fun target => target.id == id && target.id != r.id &&
      decide (target.idx ≤ r.idx) &&
      (kinds.isEmpty || kinds.contains (signature target.event).1)

def traceOK (t : History) : Bool :=
  !t.rows.isEmpty && (t.rows.map (·.id)).eraseDups.length == t.rows.length &&
    (t.rows.zip (t.rows.drop 1)).all (fun (x,y) => decide (x.idx ≤ y.idx)) &&
    t.rows.all (rowOK t)

def caseOK (c : Case) : Bool := !(samples c).isEmpty && (samples c).all traceOK

set_option maxHeartbeats 12000000
set_option maxRecDepth 16384

/-- All 178 keys have nonempty projections. Each occurrence reference
    resolves at the same or an earlier commit, with the expected event sort. -/
theorem projections_checked : cases.all caseOK = true := by decide +kernel

theorem distinct_keys : (cases.map Case.key).Nodup := by decide +kernel

end Statements.Inventory
