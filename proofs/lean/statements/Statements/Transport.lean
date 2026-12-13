import Statements.Base

/-! W1.4 L670–702 and 741–751. Statements only. State, alias, local
    interpretation and trust projections belong to the selected variant.
    They are indexed by receipt or commit, never supplied by a delivery. -/
namespace Statements.Transport

structure View where
  receiver : Index → Occurrence → Server
  serverOK : Index → Server → Prop
  clientOK : Index → Client → Prop
  trusted : Index → Peer → Prop
  -- A2, A3a, A5 and A7a apply through the server decision.
  serverContracts : Index → Server → Prop
  trustedSigningPath : Index → Peer → KeyRef → Prop
  equivalentKey : KeyRef → KeyRef → Bool
  initiallyExposed : KeyRef → Bool  -- includes equivalent authority at setup
  duplicateFreeAtEveryDepth : Occurrence → Prop
  revalidated : Index → Occurrence → Version → Prop
  modeMapTrusted : Index → Ctx → Prop
  authenticatedHeader : Occurrence → Bytes → Prop
  owner : Index → Session → Peer
  ownerCSK : Index → Session → KeyRef
  distinctCredential : Subject → KeyRef → Prop
  atomicChallenge : Occurrence → Prop
  honestSend : Occurrence → Prop
  honestReply : Occurrence → Prop
  sskProtected : Index → Peer → KeyRef → Prop
  signerRole : Direction → KeyRole
  registered : Index → Peer → KeyRole → KeyRef
  digest : Bytes → Bytes
  W : Nat
  S : Nat
  live : Index → Peer → Session → Prop
  current : Index → Subject → Prop
  liveRun : Index → Subject → Run → Prop
  allows : Task → TypeId → Prop
  assertionProfile : Occurrence → Subject → Challenge → KeyRef → Origin → RpId → Prop
  record : Endpoint → Index → Session → Option Binding
  localClient : Peer → Endpoint
  localServer : Peer → Endpoint
  -- One decode of the authenticated bytes, independent of the decision index.
  decoded : Occurrence → Option Request := fun _ => none
  interpret : Index → Occurrence → Request → Prop
  config : Index → Ctx → Version
  modes : Version → Ctx → TypeId → Option (Finset Mode)
  handler : Version → Ctx → TypeId → Option HandlerId
  pending : Index → Pending → Prop
  responseSchema : TypeId → Response → Prop
  finalAllowed : Index → Pending → Response → Prop
  consumed : Index → Entry → Prop
  identifies : Occurrence → Pending → Prop
  binds : Occurrence → Occurrence → Prop
  effectContract : Occurrence → Operation → Prop
  deriving Inhabited

def AtOrBefore (t : History) (j : Index) (e : Event) :=
  ∃ i id, i ≤ j ∧ Has t i id e

structure Acceptance where
  idx : Index
  id : Occurrence
  rx : Occurrence
  q : Request
  task : Option Task
  now : Time
  deriving Inhabited, DecidableEq

def ServerAnte (v : View) (t : History) (a : Acceptance) :=
  Has t a.idx a.id (.ServiceAccepted a.rx a.q a.task a.now) ∧
  a.q.mode = .two ∧ v.serverOK a.idx a.q.peer.server ∧ v.trusted a.idx a.q.peer ∧
  v.serverContracts a.idx a.q.peer.server

/-- L138, L682. Test authority across all targets and operation scopes.
Neither a signing input nor a send appears in this inclusive cutoff. -/
def keyProtected (v : View) (t : History) (j : Index) (key : KeyRef) : Bool :=
  !v.initiallyExposed key && !(t.rows.any fun row =>
    decide (row.idx ≤ j) && match row.event with
    | .SignAccess _ k .. | .ExtractDevice _ k => k == key || v.equivalentKey key k
    | _ => false)

def OriginAnte (v : View) (t : History) (a : Acceptance) :=
  let target := v.registered a.idx a.q.peer (v.signerRole .request)
  ServerAnte v t a ∧ v.trustedSigningPath a.idx a.q.peer target ∧
  keyProtected v t a.idx target = true

/-- L674 omits iat as an independent field. The signed input fixes it.
    Present session is a conclusion, never a filter on acceptances. -/
def SameQ (q q' : Request) :=
  q.peer = q'.peer ∧ q.csk = q'.csk ∧ (∃ s, q.session = some s ∧ q'.session = some s) ∧
  q.mode = q'.mode ∧ q.type = q'.type ∧ q.nonce = q'.nonce ∧ q.data = q'.data ∧
  q.headerHash = q'.headerHash ∧ q.signingInput = q'.signingInput

def Verified (v : View) (t : History) (a : Acceptance) :=
  let q := a.q
  let ver := v.config a.idx q.peer.ctx
  (∃ i route wire, i ≤ a.idx ∧ Has t i a.rx (.RequestReceived q.peer.server route wire)) ∧
  (∃ header, AtOrBefore t a.idx (.EnvelopeChecked a.rx ver (some q.peer)
    (some q.mode) q.session header true) ∧ v.digest header = q.headerHash) ∧
  q.csk = v.registered a.idx q.peer (v.signerRole .request) ∧
  AtOrBefore t a.idx (.SigVerified a.rx q.peer (v.signerRole .request) q.csk q.signingInput true)

def G1a (v : View) (t : History) : Prop :=
  ∃ f : {a : Acceptance // OriginAnte v t a} → Occurrence,
    (∀ x y, f x = f y → x = y) ∧
    ∀ x, let a := x.val
         Verified v t a ∧ v.honestSend (f x) ∧
         ∃ i q hdr wire s b, i < a.idx ∧ Has t i (f x) (.ClientSend q hdr wire) ∧
           SameQ q a.q ∧ q.session = some s ∧
           v.record (v.localClient q.peer) i s = some b ∧
           v.record (v.localServer a.q.peer) a.idx s = some b

def Factor (v : View) (t : History) (i : Index) (b : Binding) : Prop :=
  ∃ j id, j ≤ i ∧ Has t j id (.FactorCompleted b.subject b.run b.task b.transcript) ∧
  v.liveRun j b.subject b.run ∧
  match b.subject.slot.mechanism with
  | .opq => AtOrBefore t j (.KE3Checked b.subject b.run true)
  | .fido => ∃ rx ch key origin rp tok expiry,
      AtOrBefore t j (.ChallengeIssued b.subject b.run ch tok expiry) ∧
      AtOrBefore t j (.AssertionAccepted rx b.subject b.run ch key origin rp true true) ∧
      v.assertionProfile rx b.subject ch key origin rp ∧
      v.distinctCredential b.subject key ∧ v.atomicChallenge rx

def Replay (v : View) (t : History) (a : Acceptance) :=
  let q := a.q
  ∃ i id now, i ≤ a.idx ∧
    Has t i id (.ReplayRecorded a.rx q.peer.ctx q.peer.client q.nonce q.iat now) ∧
    now.val ≤ q.iat.val + v.W ∧ q.iat.val ≤ now.val + v.S ∧
    (∀ j oid iat stamp, Has t j oid (.ReplayRecorded a.rx q.peer.ctx q.peer.client
      q.nonce iat stamp) → id = oid) ∧
    (∀ j oid rx iat stamp, i ≤ j → stamp.val ≤ q.iat.val + v.W →
      Has t j oid (.ReplayRecorded rx q.peer.ctx q.peer.client q.nonce iat stamp) → id = oid)

def G1b (v : View) (t : History) : Prop :=
  ∀ a, ServerAnte v t a → Verified v t a ∧ Replay v t a ∧
    (∃ s i id b, a.q.session = some s ∧ s.ctx = a.q.peer.ctx ∧
      i < a.idx ∧ Has t i id (.SessionCreated s b) ∧ b.subject.peer = a.q.peer ∧
      b.subject.slot.ctx = a.q.peer.ctx ∧ b.subject.slot.client = a.q.peer.client ∧
      v.owner a.idx s = a.q.peer ∧ v.ownerCSK a.idx s = a.q.csk ∧
      v.record (v.localServer a.q.peer) a.idx s = some b ∧ Factor v t i b ∧
      v.live a.idx a.q.peer s ∧ v.current a.idx b.subject ∧ a.now < b.expires ∧
      a.task = some b.task ∧ v.allows b.task a.q.type ∧
      ∃ modes, v.modes (v.config a.idx a.q.peer.ctx) a.q.peer.ctx a.q.type = some modes ∧
        Mode.two ∈ modes) ∧
    ∀ other, ServerAnte v t other → a.q.peer = other.q.peer →
      a.q.signingInput = other.q.signingInput → a.id = other.id

/-- Optional A2 extension (L598, L680, L1275). Existence is separate
    from the at-most-once property. -/
def G1effect (v : View) (t : History) : Prop :=
  ∀ a op, ServerAnte v t a → v.effectContract a.id op →
    ∀ i j x y e e', Has t i x (.Effect a.id op e) → Has t j y (.Effect a.id op e') → x = y

def Permitted (v : View) (t : History) (j : Index) (rx : Occurrence)
    (ctx : Ctx) (h : HandlerId) : Prop :=
  let ver := v.config j ctx
  ∃ q modes, v.interpret j rx q ∧ (∀ q', v.interpret j rx q' → q = q') ∧
    q.peer.ctx = ctx ∧ q.peer.server = v.receiver j rx ∧ v.handler ver ctx q.type = some h ∧
    v.modes ver ctx q.type = some modes ∧ q.mode ∈ modes ∧
    AtOrBefore t j (.ModeChecked rx ctx ver q.type (some modes) q.mode true) ∧
    (∃ hdr, AtOrBefore t j (.EnvelopeChecked rx ver (some q.peer)
      (some q.mode) q.session hdr true)) ∧
    (q.mode = .two → ∃ s, q.session = some s ∧ v.live j q.peer s)

def Receipt (t : History) (j : Index) (r : Occurrence) (server : Server) :=
  ∃ i route wire, i ≤ j ∧ Has t i r (.RequestReceived server route wire)

/-- L694–698. Revalidate at each actual decision, even if a check for
the same receipt already succeeded under an earlier configuration. -/
def AtDecision (v : View) (j : Index) (rx : Occurrence) (ctx : Ctx) :=
  v.duplicateFreeAtEveryDepth rx ∧ v.revalidated j rx (v.config j ctx)

/-- L694–696. The immutable parse includes the identity, mode, session and
all signed fields. Even a dispatch without acceptance needs both checks. -/
def AuthenticatedAt (v : View) (t : History) (j : Index) (rx : Occurrence) (q : Request) :=
  v.decoded rx = some q ∧ v.interpret j rx q ∧
  Receipt t j rx q.peer.server ∧
  (∃ hdr, AtOrBefore t j (.EnvelopeChecked rx (v.config j q.peer.ctx)
    (some q.peer) (some q.mode) q.session hdr true) ∧ v.digest hdr = q.headerHash) ∧
  q.csk = v.registered j q.peer (v.signerRole .request) ∧
  AtOrBefore t j (.SigVerified rx q.peer (v.signerRole .request) q.csk q.signingInput true)

def DecisionOK (v : View) (t : History) (j : Index) (rx : Occurrence)
    (c : Ctx) (h : HandlerId) (q : Request) :=
  AuthenticatedAt v t j rx q ∧ AtDecision v j rx c ∧ Permitted v t j rx c h

def G2 (v : View) (t : History) : Prop :=
  (∀ j id rx c h, Has t j id (.Dispatch rx c h) →
    v.serverOK j (v.receiver j rx) → v.modeMapTrusted j c →
      ∃ q, DecisionOK v t j rx c h q) ∧
  (∀ j id rx q task now, Has t j id (.ServiceAccepted rx q task now) →
    v.serverOK j (v.receiver j rx) → v.modeMapTrusted j q.peer.ctx →
      ∃ h, DecisionOK v t j rx q.peer.ctx h q)

/-- pointwiseVsStable fails for these decisions even across rotations. -/
theorem sameInterpretation {v : View} {t : History} {i j rx c d f g q r}
    (a : DecisionOK v t i rx c f q) (b : DecisionOK v t j rx d g r) : q = r :=
  Option.some.inj (a.1.1.symm.trans b.1.1)

/-! Symbolic consequences on any projected history. The hypotheses here
are the W1.9 adapter contracts, not a decision procedure for the trace. -/
section
variable {v : View} {t : History}

theorem currentMap {j rx c h q} (ok : DecisionOK v t j rx c h q) :
    q.peer.ctx = c ∧ v.handler (v.config j c) c q.type = some h ∧
    ∃ ms, v.modes (v.config j c) c q.type = some ms ∧ q.mode ∈ ms ∧
      AtOrBefore t j (.ModeChecked rx c (v.config j c) q.type (some ms) q.mode true) ∧
      (q.mode = .two → ∃ s, q.session = some s ∧ v.live j q.peer s) := by
  obtain ⟨r,ms,_,unique,ctx,_,handler,modes,allowed,checked,_,live⟩ := ok.2.2
  obtain rfl := unique q ok.1.2.1
  exact ⟨ctx,handler,ms,modes,allowed,checked,live⟩

theorem deferredDecisions (g : G2 v t) {i j first last rx c h q task now}
    (dispatch : Has t i first (.Dispatch rx c h))
    (accept : Has t j last (.ServiceAccepted rx q task now))
    (si : v.serverOK i (v.receiver i rx)) (sj : v.serverOK j (v.receiver j rx))
    (mi : v.modeMapTrusted i c) (mj : v.modeMapTrusted j q.peer.ctx) :
    c = q.peer.ctx ∧ DecisionOK v t i rx c h q ∧ ∃ k, DecisionOK v t j rx c k q := by
  obtain ⟨r,di⟩ := g.1 i first rx c h dispatch si mi
  obtain ⟨k,dj⟩ := g.2 j last rx q task now accept sj mj
  obtain rfl := sameInterpretation di dj
  have ctx := (currentMap di).1
  exact ⟨ctx.symm,di,k,ctx ▸ dj⟩

theorem blockedAt (g : G2 v t) {j rx q}
    (decoded : v.decoded rx = some q) (server : v.serverOK j (v.receiver j rx))
    (trust : v.modeMapTrusted j q.peer.ctx)
    (bad : v.handler (v.config j q.peer.ctx) q.peer.ctx q.type = none ∨
      ∀ ms, v.modes (v.config j q.peer.ctx) q.peer.ctx q.type = some ms → q.mode ∉ ms) :
    (∀ id h, ¬ Has t j id (.Dispatch rx q.peer.ctx h)) ∧
    ∀ id task now, ¬ Has t j id (.ServiceAccepted rx q task now) := by
  have deny (h) (ok : DecisionOK v t j rx q.peer.ctx h q) : False := by
    obtain ⟨_,handler,ms,modes,allowed,_⟩ := currentMap ok
    rcases bad with absent | forbidden
    · rw [absent] at handler
      contradiction
    · exact forbidden ms modes allowed
  constructor
  · intro id h event
    obtain ⟨r,ok⟩ := g.1 j id rx _ h event server trust
    have eq := Option.some.inj (ok.1.1.symm.trans decoded)
    subst r
    exact deny h ok
  · intro id task now event
    obtain ⟨h,ok⟩ := g.2 j id rx q task now event server trust
    exact deny h ok

/-- Two distinct acceptances on a shared session still need two sends.
The signing key cutoff is queried separately at each acceptance. -/
theorem repeatedSends (g : G1a v t) (a b : Acceptance)
    (ha : OriginAnte v t a) (hb : OriginAnte v t b) (ne : a.id ≠ b.id) :
    ∃ u w, u ≠ w ∧ v.honestSend u ∧ v.honestSend w ∧
      (∃ i q hdr wire, i < a.idx ∧ Has t i u (.ClientSend q hdr wire) ∧ SameQ q a.q) ∧
      (∃ i q hdr wire, i < b.idx ∧ Has t i w (.ClientSend q hdr wire) ∧ SameQ q b.q) := by
  obtain ⟨f,inj,send⟩ := g
  obtain ⟨_,hu,i,q,h,r,_,_,lt,ev,same,_⟩ := send ⟨a,ha⟩
  obtain ⟨_,hw,j,p,k,s,_,_,lt',ev',same',_⟩ := send ⟨b,hb⟩
  exact ⟨f ⟨a,ha⟩,f ⟨b,hb⟩,fun eq => ne (congrArg (fun x => x.val.id) (inj _ _ eq)),
    hu,hw,⟨i,q,h,r,lt,ev,same⟩,⟨j,p,k,s,lt',ev',same'⟩⟩

/-- The immutable decode links both deferred decisions even for an insider.
Neither key protection nor an honest send is assumed. -/
theorem onePerReceipt (g : G2 v t) (server : G1b v t) (a b : Acceptance)
    (ha : ServerAnte v t a) (hb : ServerAnte v t b) (rx : a.rx = b.rx)
    (sa : v.serverOK a.idx (v.receiver a.idx a.rx)) (sb : v.serverOK b.idx (v.receiver b.idx b.rx))
    (ma : v.modeMapTrusted a.idx a.q.peer.ctx) (mb : v.modeMapTrusted b.idx b.q.peer.ctx) :
    Replay v t a ∧ Replay v t b ∧ a.id = b.id := by
  obtain ⟨_,da⟩ := g.2 _ _ _ _ _ _ ha.1 sa ma
  obtain ⟨_,db⟩ := g.2 _ _ _ _ _ _ hb.1 sb mb
  have eq := da.1.1
  rw [rx] at eq
  have same := Option.some.inj (eq.symm.trans db.1.1)
  exact ⟨(server a ha).2.1,(server b hb).2.1,
    (server a ha).2.2.2 b hb (congrArg Request.peer same) (congrArg Request.signingInput same)⟩
end

/-- G4 antecedents do not assume there was a pending entry. -/
structure Consumption where
  idx : Index
  id : Occurrence
  rx : Occurrence
  entry : Entry
  a : Response
  now : Time
  deriving Inhabited, DecidableEq

def LocalAnte (v : View) (t : History) (x : Consumption) :=
  Has t x.idx x.id (.ResponseAcceptedAndConsumed x.rx x.entry x.a x.now) ∧
  v.clientOK x.idx x.a.peer.client ∧ v.trusted x.idx x.a.peer

def Eligible (v : View) (t : History) (x : Consumption) (p : Pending) :=
  v.pending x.idx p ∧ p.peer = x.a.peer ∧ p.mode = x.a.mode ∧ p.session = x.a.session ∧
  p.nonce = x.a.nonce ∧ (∀ expiry, p.expires = some expiry → x.now < expiry) ∧
  v.responseSchema p.type x.a ∧ v.finalAllowed x.idx p x.a ∧
  ∃ i id j q hdr wire, i < x.idx ∧ Has t i id (.PendingCreated p) ∧
    j ≤ i ∧ Has t j p.sent (.ClientSend q hdr wire) ∧
    q.peer = p.peer ∧ q.mode = p.mode ∧ q.session = p.session ∧
    q.nonce = p.nonce ∧ q.type = p.type

def G4a (v : View) (t : History) : Prop :=
  ∀ x, LocalAnte v t x →
    (∃ i route wire, i ≤ x.idx ∧ Has t i x.rx (.ResponseReceived x.a.peer.client route wire)) ∧
    (∃ p, Eligible v t x p ∧ x.entry = p.entry ∧ (∀ q, Eligible v t x q → p = q)) ∧
    x.a.ssk = v.registered x.idx x.a.peer (v.signerRole .response) ∧
    (∃ hdr, AtOrBefore t x.idx (.EnvelopeChecked x.rx (v.config x.idx x.a.peer.ctx)
      (some x.a.peer) (some x.a.mode) x.a.session hdr true) ∧ v.authenticatedHeader x.rx hdr) ∧
    AtOrBefore t x.idx (.SigVerified x.rx x.a.peer (v.signerRole .response)
      x.a.ssk x.a.signingInput true) ∧ v.consumed x.idx x.entry ∧
    ∀ y, LocalAnte v t y → y.entry = x.entry → y.id = x.id

def PeerAnte (v : View) (t : History) (x : Consumption) :=
  LocalAnte v t x ∧ v.serverOK x.idx x.a.peer.server ∧ v.sskProtected x.idx x.a.peer x.a.ssk

def G4b (v : View) (t : History) (full : Bool) : Prop :=
  ∀ x, PeerAnte v t x →
    ∃ i id request hdr wire, i < x.idx ∧ v.honestReply id ∧
      Has t i id (.ServerResponseSent request x.a hdr wire) ∧
      Receipt t i request x.a.peer.server ∧ request ≠ x.rx ∧
      (full = true → ∃ p, Eligible v t x p ∧ p.entry = x.entry ∧
        v.identifies x.rx p ∧ v.binds request p.sent)

end Statements.Transport
