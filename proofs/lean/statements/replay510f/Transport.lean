import replay12.Evidence
import Statements.W510f

/-! Replay the exact corrected W5.10b transport export. There is one client
    turn after the send and no server decision. The literal is external to
    the model. The serializer and the branch are both checked by Lean. -/
namespace Replay510f
open Replay Replay12 Statements

set_option maxHeartbeats 16000000
set_option maxRecDepth 32768

def rows : Rows12 := [
  ⟨0, 1, 1, .inl (.ClientSend (.n 1) .z .z), "client", "c0", "ok", .z,
   [("iat", .n 100)]⟩,
  ⟨0, 1, 2, .inl (.PendingCreated (.n 1)), "client", "c0", "ok", .z,
   [("sent", .n 1), ("live", .b true), ("expires", .n 102)]⟩,
  ⟨0, 2, 3, .inl (.TrustChecked (.s "client0") (.s "local-transport") (.n 1) (.n 1) (.b false)),
   "client", "c0", "local", .s "transport", [("closed", .b true), ("accepts", .n 0)]⟩]

theorem exactInput :
    String.join (tokens12 "G4transport/one" rows).flatten =
      include_str "../replay510/data/G4transport_one.jsonl" := by decide +kernel

theorem manifest :
    (Inventory.cases[87]?.map fun c => (c.plan.name, c.values, c.plan.antecedent, c.plan.check)) =
      some ("G4transport", ["one"], "transport-error", "no-accept") := by rfl

theorem projection :
    projected12 rows "G4transport" "one" "" "" = some ("transport-error", "no-accept") ∧
    erase12 rows = [] := by decide +kernel

theorem links (b : Env) : Inventory.traceOK (tr12 b rows) = true := by rfl

theorem evidence (b : Env) :
    let history := tr12 b rows
    let ctrl : Transport.Example.LocalControl :=
      ⟨history, (endRow (rows.filterMap R12.legacy)).reason == .s "transport", ⟨100⟩⟩
    ctrl.transportFailed ∧ Transport.Example.notConsumed history ∧
    Has history ⟨1⟩ ⟨1⟩ (.ClientSend (b.getRequest (.n 1)) (b.hidden 1 "header") (b.hidden 1 "wire")) ∧
    Has history ⟨1⟩ ⟨2⟩ (.PendingCreated
      {b.getPending (.n 1) with sent := ⟨1⟩, expires := some ⟨102⟩}) ∧
    (∀ i id client route wire, ¬Has history i id (.ResponseReceived client route wire)) ∧
    (∀ i id rx a h w, ¬Has history i id (.ServerResponseSent rx a h w)) := by
  refine ⟨rfl, rfl, List.mem_of_getElem? (i := 0) rfl, List.mem_of_getElem? (i := 1) rfl, ?_, ?_⟩
  all_goals
    intros
    simp [Has, tr12, rows, event12, Coverage.event11, Payload.event]


open Statements.Joint.Client
open Statements.Transport.Example (peer req ans pending)

/- The export carries handles, not the hidden request contents. Instantiate
   request 1 using the approved one-factor fixture. Keep both hidden byte
   strings arbitrary. Entry, send, trust target and evidence use distinct
   types, even though each has the numeric handle 1 in this schedule. -/
def bindings (b : Env) : Env :=
  { b with
    getRequest := fun v => req .one v.num
    getPending := fun v => { pending .one with entry := ⟨v.num⟩ }
    getTarget := fun v =>
      ⟨peer.ctx, some peer.client, some peer.reg, ⟨4⟩, none, none, ⟨v.num⟩⟩ }

-- Translate the local endpoint and contract names, and the numeric evidence
-- handle, to Replay.V codes. Leave the actual target and outcome untouched.
def encoded : Event → Event
  | .TrustChecked ⟨0⟩ ⟨4⟩ target ref ok =>
      .TrustChecked ⟨(V.s "client0").code⟩ ⟨(V.s "local-transport").code⟩
        target ⟨(V.n ref.val).code⟩ ok
  | e => e

def stamp (i : Index) (r : Result) : List Row :=
  r.events.map fun pair => ⟨i, pair.1, encoded pair.2⟩

def sent (h w : Bytes) := run {} (.send (req .one 1) h w ⟨102⟩)
def failed (h w : Bytes) := run (sent h w).post (.terminal ⟨1⟩)

def localTrace (h w : Bytes) : History :=
  ⟨stamp ⟨1⟩ (sent h w) ++ stamp ⟨2⟩ (failed h w)⟩

def entryStatus (s : State) (n : Nat) :=
  (s.client.lookup ⟨n⟩).map Record.status

theorem replay (b : Env) :
    let h := b.hidden 1 "header"
    let w := b.hidden 1 "wire"
    let pre := sent h w
    let post := failed h w
    localTrace h w = tr12 (bindings b) rows ∧
    pre.post.client.lookup ⟨1⟩ = some ⟨{pending .one with sent := ⟨1⟩}, .waiting⟩ ∧
    post.post.client.lookup ⟨1⟩ = some ⟨{pending .one with sent := ⟨1⟩}, .failed⟩ ∧
    post.post.client.now = pre.post.client.now ∧
    pre.serverEvents = [] ∧ post.serverEvents = [] ∧ post.post.server = ({} : Joint.Store) ∧
    Transport.Example.notConsumed (localTrace h w) := by
  exact ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩

/- Hold the response, checks and clock fixed when varying the client input.
   The fixture supplies verified checks. This is not a wire implementation. -/
def good : Delivery :=
  { entry := ⟨1⟩, response := ans .one .success, registeredSSK := ⟨2⟩,
    envelopeOK := true, headerOK := true, signatureOK := true,
    schemaOK := fun ty cl => ty == ⟨0⟩ && cl == .success,
    finalAllowed := fun _ => true }

def start := (sent default default).post
def clock (s : State) (t : Nat) := (run s (.tick ⟨t⟩)).post
def withheld := clock start 101
def expired := clock withheld 102
def stopped := (failed default default).post

def denies (s : State) (d : Delivery) : Prop :=
  let rx := s.client.occurrence
  (run s (.deliver d)).events =
    [(⟨rx⟩, .ResponseReceived d.response.peer.client d.route d.wire),
     (⟨rx+1⟩, .Rejected ⟨rx⟩ default default)]

-- At 101 the same valid reply is timely when the network was silent,
-- but is rejected after a terminal indication. At 102 the deadline wins.
theorem timing :
    entryStatus stopped 1 = some .failed ∧
    (run stopped (.terminal ⟨1⟩)).events = [] ∧
    denies (clock stopped 101) good ∧
    (run start (.tick ⟨101⟩)).events = [] ∧
    entryStatus withheld 1 = some .waiting ∧
    (run withheld (.deliver good)).events =
      [(⟨3⟩, receipt good), (⟨4⟩, .ResponseAcceptedAndConsumed ⟨3⟩ ⟨1⟩ good.response ⟨101⟩)] ∧
    entryStatus (run withheld (.deliver good)).post 1 = some .consumed ∧
    denies (run withheld (.deliver good)).post good ∧
    (run withheld (.tick ⟨102⟩)).events = [] ∧
    entryStatus expired 1 = some .expired ∧ denies expired good ∧
    (clock expired 100).client.now = ⟨102⟩ ∧ denies (clock expired 100) good := by
  repeat' first | exact rfl | apply And.intro

def second := (run start (.send (req .one 2) default default ⟨106⟩)).post
def oneClosed := (run second (.terminal ⟨1⟩)).post
def other := {good with entry := ⟨2⟩, response := {good.response with nonce := ⟨2⟩}}

theorem isolation :
    entryStatus oneClosed 1 = some .failed ∧ entryStatus oneClosed 2 = some .waiting ∧
    entryStatus (clock second 102) 1 = some .expired ∧
    entryStatus (clock second 102) 2 = some .waiting ∧
    entryStatus (run oneClosed (.deliver other)).post 2 = some .consumed ∧
    denies oneClosed good ∧ denies second {good with entry := ⟨2⟩} ∧
    (run second (.terminal ⟨3⟩)).events = [] := by
  repeat' first | exact rfl | apply And.intro

theorem verification :
    denies withheld {good with envelopeOK := false} ∧
    denies withheld {good with headerOK := false} ∧
    denies withheld {good with signatureOK := false} ∧
    denies withheld {good with registeredSSK := ⟨3⟩} ∧
    denies withheld {good with schemaOK := fun _ _ => false} ∧
    denies withheld {good with finalAllowed := fun _ => false} ∧
    denies withheld {good with response := {good.response with nonce := ⟨9⟩}} ∧
    denies withheld {good with response := {good.response with mode := .two}} ∧
    denies withheld {good with response := {good.response with session := some Transport.Example.sid}} ∧
    denies withheld {good with response :=
      {good.response with peer := {peer with reg := ⟨9⟩}}} := by
  repeat' first | exact rfl | apply And.intro

-- The request may already have reached the server. A later client failure
-- cannot undo its decision. Conversely failure alone makes no such decision.
def processed := run start (.server (Joint.sample Joint.service 1))
theorem independence :
    (Joint.publicCall Joint.modes).served ∧
    processed.serverEvents = (Joint.publicCall Joint.modes).events ∧
    processed.post.server.replay = [⟨1⟩] ∧
    (run processed.post (.terminal ⟨1⟩)).post.server = processed.post.server ∧
    entryStatus (run processed.post (.terminal ⟨1⟩)).post 1 = some .failed ∧
    stopped.server.replay = [] := by
  exact ⟨by decide +kernel, rfl, rfl, rfl, rfl, rfl⟩


def protectedError : Delivery :=
  {good with response := ans .one .error,
             schemaOK := fun (ty : TypeId) (cl : ResponseClass) => ty.val == 0 && cl == ResponseClass.error}

-- A verified service error has a real receipt and can consume an eligible
-- entry. A local error input neither consumes it as a reply nor proves origin.
theorem protectedErrorControl :
    (run withheld (.deliver protectedError)).events =
      [(⟨3⟩, receipt protectedError),
       (⟨4⟩, .ResponseAcceptedAndConsumed ⟨3⟩ ⟨1⟩ protectedError.response ⟨101⟩)] ∧
    denies stopped protectedError ∧ denies expired protectedError ∧
    denies withheld {protectedError with signatureOK := false} :=
  ⟨rfl, rfl, rfl, rfl⟩

-- A new entry cannot revive the old entry, even with repeated symbolic
-- request contents. No claim is made about binding a wire to a new entry.
theorem freshEntry :
    let again := (run stopped (.send (req .one 1) default default ⟨106⟩)).post
    entryStatus again 1 = some .failed ∧ entryStatus again 2 = some .waiting ∧
    denies again good ∧
    entryStatus (run again (.terminal ⟨1⟩)).post 2 = some .waiting := by
  exact ⟨rfl, rfl, rfl, rfl⟩

#print axioms exactInput
#print axioms manifest
#print axioms projection
#print axioms links
#print axioms evidence
#print axioms replay
#print axioms timing
#print axioms isolation
#print axioms verification
#print axioms independence
#print axioms protectedErrorControl
#print axioms freshEntry
end Replay510f
