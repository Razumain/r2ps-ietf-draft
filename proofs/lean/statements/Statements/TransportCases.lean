import Statements.Transport

/-! Concrete statement antecedents, including controls. All observations
    here are literal finite data. No transition semantics are assumed. -/
namespace Statements.Transport.Example

def peer : Peer := ⟨⟨0⟩, ⟨0⟩, ⟨0⟩, ⟨0⟩⟩
def sid : Session := ⟨peer.ctx, 1⟩
def subject (m : Mechanism) : Subject := ⟨peer, ⟨peer.ctx, peer.client, m⟩, ⟨0⟩⟩
def bind (m : Mechanism) : Binding :=
  ⟨subject m, ⟨1⟩, ⟨0⟩, ⟨0⟩, ⟨100⟩, ⟨140⟩, ⟨1⟩, ⟨7⟩⟩

def bytes (n : Nat) : Bytes := ⟨[UInt8.ofNat n]⟩
def sess : Mode → Option Session | .one => none | .two => some sid
def req (m : Mode) (n : Nat) : Request :=
  ⟨peer, ⟨1⟩, sess m, m, if m = .two then ⟨1⟩ else ⟨0⟩, ⟨n⟩, bytes n,
    bytes 7, bytes (10+n), ⟨100⟩⟩
def ans (m : Mode) (cl : ResponseClass) : Response :=
  ⟨peer, ⟨2⟩, sess m, m, ⟨1⟩, cl, bytes 65, bytes 77, ⟨100⟩⟩

def pending (m : Mode) : Pending :=
  ⟨⟨1⟩, ⟨0⟩, peer, m, sess m, ⟨1⟩, (req m 1).type, some ⟨102⟩⟩

def allowed (ty : TypeId) : Option (Finset Mode) :=
  match ty.val with
  | 0 => some ⟨[.one]⟩
  | 1 => some ⟨[.two]⟩
  | _ => none

def view (q : Request) : View where
  receiver _ _ := peer.server
  serverOK _ server := server = peer.server
  clientOK _ client := client = peer.client
  trusted _ p := p = peer
  serverContracts _ _ := True
  trustedSigningPath _ p key := p = peer ∧ key = ⟨1⟩
  equivalentKey k a := k == ⟨1⟩ && a == ⟨91⟩
  initiallyExposed _ := false
  duplicateFreeAtEveryDepth _ := True
  revalidated _ _ ver := ver = ⟨0⟩
  modeMapTrusted _ _ := True
  authenticatedHeader _ hdr := hdr = bytes 7
  owner _ _ := peer
  ownerCSK _ _ := ⟨1⟩
  distinctCredential _ k := k ≠ ⟨1⟩
  atomicChallenge _ := True
  honestSend _ := True
  honestReply _ := True
  sskProtected _ p k := p = peer ∧ k = ⟨2⟩
  signerRole d := if d = .request then ⟨1⟩ else ⟨2⟩
  registered _ _ role := ⟨role.val⟩
  digest := id
  W := 20
  S := 0
  live _ p s := p = peer ∧ s = sid
  current _ sub := sub.generation = ⟨0⟩
  liveRun _ _ r := r = ⟨1⟩
  allows _ ty := ty = ⟨1⟩
  assertionProfile _ _ _ _ _ _ := True
  record _ _ _ := some (bind .opq)
  localClient _ := ⟨0⟩
  localServer _ := ⟨1⟩
  interpret _ _ z := z = q
  config _ _ := ⟨0⟩
  modes _ _ := allowed
  handler _ _ ty := (allowed ty).map fun _ => ⟨ty.val⟩
  pending _ p := p = pending q.mode
  responseSchema ty a := ty = q.type ∧ a.mode = q.mode
  finalAllowed _ _ _ := True
  consumed _ entry := entry = ⟨1⟩
  identifies _ p := p.entry = ⟨1⟩
  binds r send := r = ⟨2⟩ ∧ send = ⟨0⟩
  effectContract _ op := op = ⟨1⟩

def beginRun (m : Mechanism) : List Event :=
  let b := bind m
  let s := subject m
  [.RunOpened s b.run b.purpose b.task ⟨110⟩, .RequestReceived peer.server default (bytes 8),
   (if m = .opq then .KE3Checked s b.run true
    else .ChallengeIssued s b.run ⟨2⟩ ⟨3⟩ ⟨110⟩),
   (if m = .opq then .TrustChecked default default default default true
    else .AssertionAccepted ⟨1⟩ s b.run ⟨2⟩ ⟨4⟩ ⟨0⟩ ⟨0⟩ true true),
   .FactorCompleted s b.run b.task b.transcript, .SessionCreated sid b]

def receive (base n : Nat) : List Event :=
  let q := req .two n
  let rx : Occurrence := ⟨base⟩
  [.RequestReceived peer.server default (bytes (30+n)),
   .EnvelopeChecked rx ⟨0⟩ (some peer) (some .two) (some sid) (bytes 7) true,
   .SigVerified rx peer ⟨1⟩ q.csk q.signingInput true,
   .ModeChecked rx peer.ctx ⟨0⟩ q.type (allowed q.type) .two true,
   .ReplayRecorded rx peer.ctx peer.client q.nonce q.iat ⟨100⟩,
   .ServiceAccepted rx q (some ⟨0⟩) ⟨100⟩, .Dispatch rx peer.ctx ⟨1⟩]

def sentinel : Request :=
  { req .one 3 with peer := {peer with client := ⟨1⟩, reg := ⟨1⟩}, csk := ⟨3⟩ }

def pair (m : Mechanism) : History :=
  fixture (beginRun m ++
    [.ClientSend (req .two 1) (bytes 7) (bytes 31),
     .ClientSend sentinel (bytes 7) (bytes 33), .RequestReceived peer.server default (bytes 33),
     .ServiceAccepted ⟨8⟩ sentinel none ⟨100⟩,
     .ClientSend (req .two 2) (bytes 7) (bytes 32)] ++
    receive 11 2 ++ receive 18 1)

def acc (base n : Nat) : Acceptance :=
  ⟨⟨base+5⟩, ⟨base+5⟩, ⟨base⟩, req .two n, some ⟨0⟩, ⟨100⟩⟩

def serverView (m : Mechanism) : View :=
  {view (req .two 1) with record := fun _ _ _ => some (bind m)}

theorem pairAnte (m : Mechanism) :
    OriginAnte (serverView m) (pair m) (acc 11 2) ∧
    OriginAnte (serverView m) (pair m) (acc 18 1) ∧
    (acc 11 2).id ≠ (acc 18 1).id ∧
    Has (pair m) ⟨6⟩ ⟨6⟩ (.ClientSend (req .two 1) (bytes 7) (bytes 31)) ∧
    Has (pair m) ⟨10⟩ ⟨10⟩ (.ClientSend (req .two 2) (bytes 7) (bytes 32)) := by
  cases m <;> unfold OriginAnte ServerAnte <;> simp only [serverView, view] <;> decide

theorem keyWideControl :
    let v := view (req .two 1)
    let e := Event.SignAccess default ⟨91⟩ ⟨8⟩ ⟨2⟩
    keyProtected v (fixture [e]) ⟨0⟩ ⟨1⟩ = false ∧
    keyProtected v (fixture [.ExtractDevice default ⟨1⟩]) ⟨0⟩ ⟨1⟩ = false ∧
    keyProtected v (fixture [.RequestReceived peer.server default (bytes 33), e]) ⟨0⟩ ⟨1⟩ = true ∧
    keyProtected v (fixture [e]) ⟨1⟩ ⟨3⟩ = true := by decide +kernel

theorem decisionControl :
    let v := { view (req .two 1) with
      config := fun i _ => if i.val = 12 then ⟨0⟩ else ⟨1⟩ }
    AtDecision v ⟨12⟩ ⟨7⟩ peer.ctx ∧ ¬ AtDecision v ⟨13⟩ ⟨7⟩ peer.ctx := by
  simp [AtDecision, view]

def single (m : Mechanism) : History := fixture
  (beginRun m ++ [.ClientSend (req .two 1) (bytes 7) (bytes 31)] ++ receive 7 1)

def effectTrace := fixture (beginRun .opq ++
  [.ClientSend (req .two 1) (bytes 7) (bytes 31)] ++ receive 7 1 ++ [.Effect ⟨12⟩ ⟨1⟩ ⟨1⟩])

theorem serverAnte (m : Mechanism) :
    ServerAnte (serverView m) (single m) (acc 7 1) ∧
    Has (single m) ⟨5⟩ ⟨5⟩ (.SessionCreated sid (bind m)) ∧
    Has (single m) ⟨13⟩ ⟨13⟩ (.Dispatch ⟨7⟩ peer.ctx ⟨1⟩) ∧
    (serverView m).serverOK ⟨13⟩ ((serverView m).receiver ⟨13⟩ ⟨7⟩) := by
  cases m <;> unfold ServerAnte <;> simp only [serverView, view] <;> decide

theorem effectAnte :
    ServerAnte (serverView .opq) effectTrace (acc 7 1) ∧
    (serverView .opq).effectContract (acc 7 1).id ⟨1⟩ ∧
    Has effectTrace ⟨14⟩ ⟨14⟩ (.Effect (acc 7 1).id ⟨1⟩ ⟨1⟩) := by
  unfold ServerAnte
  simp only [serverView, view]
  decide

def one : History := fixture
  [.ClientSend (req .one 1) (bytes 7) (bytes 31), .RequestReceived peer.server default (bytes 31),
   .EnvelopeChecked ⟨1⟩ ⟨0⟩ (some peer) (some .one) none (bytes 7) true,
   .ModeChecked ⟨1⟩ peer.ctx ⟨0⟩ ⟨0⟩ (allowed ⟨0⟩) .one true, .Dispatch ⟨1⟩ peer.ctx ⟨0⟩]

theorem publicAnte :
    Has one ⟨4⟩ ⟨4⟩ (.Dispatch ⟨1⟩ peer.ctx ⟨0⟩) ∧
    (view (req .one 1)).serverOK ⟨4⟩ ((view (req .one 1)).receiver ⟨4⟩ ⟨1⟩) ∧
    Permitted (view (req .one 1)) one ⟨4⟩ ⟨1⟩ peer.ctx ⟨0⟩ := by
  refine ⟨by decide, rfl, req .one 1, ⟨[.one]⟩, rfl, fun _ e => e.symm,
    rfl, rfl, rfl, rfl, by decide, ⟨⟨3⟩,⟨3⟩,by decide,by decide⟩,
    ⟨bytes 7, ⟨2⟩, ⟨2⟩, by decide, by decide⟩, ?_⟩
  intro h; contradiction

theorem privateMode (m : Mechanism) :
    Permitted (serverView m) (single m) ⟨13⟩ ⟨7⟩ peer.ctx ⟨1⟩ := by
  refine ⟨req .two 1, ⟨[.two]⟩, rfl, fun _ e => e.symm, rfl, rfl, rfl, rfl, by decide,
    ⟨⟨10⟩, ⟨10⟩, by decide, ?_⟩, ⟨bytes 7, ⟨8⟩, ⟨8⟩, by decide, ?_⟩,
    fun _ => ⟨sid, rfl, rfl, rfl⟩⟩ <;> cases m <;> decide

def reject (ty : TypeId) (config : TypeId → Option (Finset Mode)) := fixture
  [.RequestReceived peer.server default (bytes 71),
   .ModeChecked ⟨0⟩ peer.ctx ⟨0⟩ ty (config ty) .one false, .Rejected ⟨0⟩ default default]

def blocked (h : History) : Bool := h.rows.all fun row => match row.event with
  | .Dispatch .. | .ServiceAccepted .. => false
  | _ => true

theorem modeControls :
    allowed ⟨2⟩ = none ∧ allowed ⟨1⟩ = some ⟨[.two]⟩ ∧
    blocked (reject ⟨2⟩ allowed) ∧ blocked (reject ⟨1⟩ allowed) ∧
    blocked (reject ⟨0⟩ (fun _ => none)) ∧
    Has (reject ⟨1⟩ allowed) ⟨2⟩ ⟨2⟩ (.Rejected ⟨0⟩ default default) := by decide

def reply (m : Mode) (cl : ResponseClass) : List Event :=
  let q := req m 1
  let a := ans m cl
  [.ClientSend q (bytes 7) (bytes 31), .PendingCreated (pending m),
   .RequestReceived peer.server default (bytes 31), .ServerResponseSent ⟨2⟩ a (bytes 9) (bytes 32),
   .ResponseReceived peer.client default (bytes 32),
   .EnvelopeChecked ⟨4⟩ ⟨0⟩ (some peer) (some m) a.session (bytes 9) true,
   .SigVerified ⟨4⟩ peer ⟨2⟩ a.ssk a.signingInput true,
   .ResponseAcceptedAndConsumed ⟨4⟩ ⟨1⟩ a ⟨100⟩]

def consume (m : Mode) (cl : ResponseClass) : Consumption :=
  ⟨⟨7⟩, ⟨7⟩, ⟨4⟩, ⟨1⟩, ans m cl, ⟨100⟩⟩

theorem replyAnte (m : Mode) (cl : ResponseClass) :
    let t := fixture (reply m cl)
    let v := view (req m 1)
    let x := consume m cl
    PeerAnte v t x ∧ Eligible v t x (pending m) ∧ v.identifies x.rx (pending m) ∧
    Has t ⟨3⟩ ⟨3⟩ (.ServerResponseSent ⟨2⟩ x.a (bytes 9) (bytes 32)) ∧
    v.binds ⟨2⟩ (pending m).sent := by
  dsimp only
  refine ⟨?_, ?_, rfl, ?_, ?_⟩
  · cases m <;> cases cl <;> unfold PeerAnte LocalAnte <;> simp only [view] <;> decide
  · refine ⟨rfl, rfl, rfl, rfl, rfl, ?_, ⟨rfl,rfl⟩, trivial, ⟨1⟩, ⟨1⟩, ⟨0⟩,
      req m 1, bytes 7, bytes 31, ?_, ?_, ?_, ?_, rfl, rfl, rfl, rfl, rfl⟩
    · intro u eq
      have hu : (⟨102⟩ : Time) = u := Option.some.inj eq
      rw [← hu]
      exact Nat.lt_succ_of_le (Nat.le_succ 100)
    all_goals cases m <;> cases cl <;> decide
  · cases m <;> cases cl <;> decide
  · exact ⟨rfl, rfl⟩

def updateRequest := {req .two 1 with type := ⟨3⟩}
def updatePending := {pending .two with type := ⟨3⟩, sent := ⟨2⟩}

def finalReply (m : Mechanism) : History :=
  let b := {(bind m) with task := ⟨3⟩, expires := ⟨105⟩}
  let a := ans .two .success
  let t := fixture [
    .FactorCompleted (subject m) b.run b.task b.transcript, .SessionCreated sid b,
    .ClientSend updateRequest (bytes 7) (bytes 31), .PendingCreated updatePending,
    .RequestReceived peer.server default (bytes 31),
    .ServiceAccepted ⟨4⟩ updateRequest (some b.task) ⟨100⟩,
    .GenerationChange peer (subject m).slot ⟨2⟩ .update (some ⟨0⟩) ⟨1⟩ ⟨7⟩ (.session sid),
    .SessionEnded sid ⟨0⟩ ⟨100⟩, .ServerResponseSent ⟨4⟩ a (bytes 9) (bytes 32),
    .Erase ⟨1⟩ ⟨1⟩ ⟨1⟩ (some ⟨7⟩), .ResponseReceived peer.client default (bytes 32),
    .EnvelopeChecked ⟨10⟩ ⟨0⟩ (some peer) (some .two) (some sid) (bytes 9) true,
    .SigVerified ⟨10⟩ peer ⟨2⟩ a.ssk a.signingInput true,
    .ResponseAcceptedAndConsumed ⟨10⟩ ⟨1⟩ a ⟨100⟩,
    .Erase ⟨0⟩ ⟨1⟩ ⟨1⟩ (some ⟨7⟩)]
  ⟨t.rows.map fun r => if r.id.val = 7 then {r with idx := ⟨6⟩} else r⟩

def updateView : View := {view updateRequest with
  pending := fun _ p => p = updatePending
  finalAllowed := fun (i : Index) (p : Pending) (a : Response) => i = ⟨13⟩ ∧ p.session = some sid ∧ a.session = some sid}

def finalConsumption : Consumption :=
  ⟨⟨13⟩, ⟨13⟩, ⟨10⟩, ⟨1⟩, ans .two .success, ⟨100⟩⟩

theorem finalAnte (m : Mechanism) :
    LocalAnte updateView (finalReply m) finalConsumption ∧
    Has (finalReply m) ⟨3⟩ ⟨3⟩ (.PendingCreated updatePending) ∧
    Has (finalReply m) ⟨6⟩ ⟨7⟩ (.SessionEnded sid ⟨0⟩ ⟨100⟩) ∧
    updateView.finalAllowed finalConsumption.idx updatePending finalConsumption.a ∧
    Has (finalReply m) ⟨9⟩ ⟨9⟩ (.Erase ⟨1⟩ ⟨1⟩ ⟨1⟩ (some ⟨7⟩)) ∧
    Has (finalReply m) ⟨14⟩ ⟨14⟩ (.Erase ⟨0⟩ ⟨1⟩ ⟨1⟩ (some ⟨7⟩)) := by
  cases m <;> unfold LocalAnte <;> simp only [updateView, view] <;> decide

def delayed (m : Mode) := fixture ((reply m .success).take 5 ++ [.Rejected ⟨4⟩ default default])
def transport := fixture ((reply .one .success).take 2)
def notConsumed (t : History) := t.rows.all fun row => match row.event with
  | .ResponseAcceptedAndConsumed .. => false
  | _ => true

/-- Transport failure and local timeout are inputs to this projection.
    W1.3 has no dedicated events for either of them. -/
structure LocalControl where
  trace : History
  transportFailed : Bool
  localTime : Time

def loss : LocalControl := ⟨transport, true, ⟨100⟩⟩
def timeout (m : Mode) : LocalControl := ⟨delayed m, false, ⟨102⟩⟩
theorem controls (m : Mode) :
    loss.transportFailed ∧ notConsumed loss.trace ∧
    (pending m).expires = some (timeout m).localTime ∧
    Has (timeout m).trace ⟨1⟩ ⟨1⟩ (.PendingCreated (pending m)) ∧
    Has (timeout m).trace ⟨4⟩ ⟨4⟩ (.ResponseReceived peer.client default (bytes 32)) ∧
    Has (timeout m).trace ⟨5⟩ ⟨5⟩ (.Rejected ⟨4⟩ default default) ∧
    notConsumed (timeout m).trace := by cases m <;> decide

end Statements.Transport.Example
