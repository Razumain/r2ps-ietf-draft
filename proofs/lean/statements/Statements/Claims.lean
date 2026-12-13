import Statements.TransportCases
import Statements.Privacy
import Statements.G5
import Statements.Change
import Statements.Unlock

/-! Common quantifiers, GOALS L658. This is a signature for the future
    model adapter. In particular no default choice of reachable histories
    or institution-specific trust predicates is part of these claims. -/
namespace Statements

inductive SigningProfile where
  | platform | managed

/-- L620–624. Observations from the invocation, independent of validation.
The relation permits missing or ambiguous links as inputs to the check. -/
structure Provenance where
  fromReceipt : Occurrence → Occurrence → Prop
  authenticatedFinal : Occurrence → Peer → Slot → Run → Option Generation → Prop
  authenticatedChange : Occurrence → Peer → Slot → Run → Option Generation → Generation → Prop
  reservedRun : Occurrence → Subject → Run → Prop

def UniqueRequest (p : Provenance) (t : History) (i : Index)
    (id rx : Occurrence) (server : Server) :=
  p.fromReceipt id rx ∧ Transport.Receipt t i rx server ∧
  ∀ other, p.fromReceipt id other → other = rx

/-- No additional suite decision is made at the store commit. Its final
request must have been accepted on this same causal receipt. -/
def FinalAcceptance (t : History) (i : Index) (rx : Occurrence) (peer : Peer) :=
  ∃ j id q task now, j ≤ i ∧ Has t j id (.ServiceAccepted rx q task now) ∧ q.peer = peer

def DecisionLinks (p : Provenance) (v : W789.View) (t : History) : Prop :=
  (∀ i id s r ok, Has t i id (.KE3Checked s r ok) →
    let rx := v.suite.ke3Receipt id
    UniqueRequest p t i id rx s.peer.server ∧ p.reservedRun rx s r ∧
    (ok = true → p.authenticatedFinal rx s.peer s.slot r (some s.generation))) ∧
  (∀ i id sess b, Has t i id (.SessionCreated sess b) →
    let rx := (v.isolation.localOf id).rx
    UniqueRequest p t i id rx b.subject.peer.server ∧
    p.authenticatedFinal rx b.subject.peer b.subject.slot b.run (some b.subject.generation) ∧
    FinalAcceptance t i rx b.subject.peer ∧
    (b.subject.slot.mechanism = .opq → ∃ j k, j ≤ i ∧
      Has t j k (.KE3Checked b.subject b.run true) ∧ v.suite.ke3Receipt k = rx)) ∧
  (∀ i id peer slot run op old new recId auth,
    Has t i id (.GenerationChange peer slot run op old new recId auth) →
    let rx := v.change.concludingReceipt id
    UniqueRequest p t i id rx peer.server ∧ (v.isolation.localOf id).rx = rx ∧
    p.authenticatedChange rx peer slot run old new ∧ FinalAcceptance t i rx peer)

/-- L620–622. The actual acceptance determines the check time and version.
The trust condition here is the same one as for that acceptance in G9. -/
def Inherited (v : W789.View) (t : History) (i : Index) (rx : Occurrence) (peer : Peer) :=
  ∃ j id q task now, j ≤ i ∧ Has t j id (.ServiceAccepted rx q task now) ∧
    q.peer = peer ∧ (W789.TrustedStage v j rx → W789.Checked v t j rx .acceptance)

theorem finalChecks {v : W789.View} {t : History} {i rx peer}
    (h : W789.G9 v t) (a : FinalAcceptance t i rx peer) : Inherited v t i rx peer := by
  obtain ⟨j,id,q,task,now,le,e,hp⟩ := a
  exact ⟨j,id,q,task,now,le,e,hp,fun tr => (h j id rx _ e rfl tr).2⟩

theorem sessionChecks {p : Provenance} {v : W789.View} {t : History}
    (links : DecisionLinks p v t) (checks : W789.G9 v t)
    {i id sess b} (e : Has t i id (.SessionCreated sess b)) :
    Inherited v t i (v.isolation.localOf id).rx b.subject.peer :=
  finalChecks checks (links.2.1 i id sess b e).2.2.1

theorem changeChecks {p : Provenance} {v : W789.View} {t : History}
    (links : DecisionLinks p v t) (checks : W789.G9 v t)
    {i id peer slot run op old new recId auth}
    (e : Has t i id (.GenerationChange peer slot run op old new recId auth)) :
    Inherited v t i (v.isolation.localOf id).rx peer := by
  obtain ⟨_,eq,_,ha⟩ := links.2.2 i id peer slot run op old new recId auth e
  rw [eq]
  exact finalChecks checks ha

structure Variant where
  signing : SigningProfile
  placement : W789.Placement
  perRunIdentifier : Bool
  id : Nat
  fullResponseBinding : Bool
  externalEffects : Bool

structure Configuration where
  roles : W789.RoleMap
  versionAt : Index → Ctx → Version
  profile : Profile
  accepted : Version → Ctx → TypeId → Option (Finset Mode)
  handler : Version → Ctx → TypeId → Option HandlerId

structure Adversary where
  id : Nat
  observer : Observer

structure Setup where
  variant : Variant
  config : Configuration
  resources : Privacy.Resources
  provisioned : Policy → Prop
  admissible : Policy → Adversary → Prop
  reachable : Policy → Adversary → History → Prop
  contracts : Policy → Adversary → History → Prop
  provenance : Policy → Adversary → History → Provenance
  continuousHistory : History → Prop
  managedCallLog : History → Occurrence → KeyRef → Bytes → Prop
  liveAttempt : History → Index → Slot → Run → Prop
  receiver : Policy → Adversary → History → Transport.View
  lookup : Policy → Adversary → History → W789.View
  symbolic : Policy → Adversary → Privacy.Symbolic
  device : Policy → Adversary → Privacy.DeviceBound
  privateGame : Policy → Adversary → Privacy.PrivacyGame → Prop
  deviceGame : Policy → Adversary → Privacy.DeviceGame → Prop

/-- Only legal histories enter the quantifier over policy behavior.
    Contracts and policy compliance are external hypotheses. -/
def Domain (s : Setup) (p : Policy) (a : Adversary) (t : History) : Prop :=
  t.WellFormed ∧ s.continuousHistory t ∧ s.reachable p a t ∧ s.contracts p a t

def Conforming (s : Setup) (p : Policy) :=
  s.provisioned p ∧ ∀ a t, s.admissible p a → Domain s p a t → p.Conforms t

def Protected (s : Setup) (p : Policy) :=
  ∀ a t, s.admissible p a → Domain s p a t → p.Confidential t

def Receiver (s : Setup) (p : Policy) (a : Adversary) (t : History) : Transport.View :=
  { s.receiver p a t with
    config := s.config.versionAt
    modes := s.config.accepted
    handler := s.config.handler }

/-- L585, L622, L832, L844. Keep actual calls, selections and keys as
observations. Supply expectations from the same configuration as G2. -/
def Lookup (s : Setup) (p : Policy) (a : Adversary) (t : History) : W789.View :=
  let w := s.lookup p a t
  { w with
    suite := { w.suite with toRoleMap := s.config.roles, versionAt := s.config.versionAt }
    isolation := { w.isolation with
      inForce := fun i _ c => s.config.versionAt i c
      isAdmission := p.obs.admissionAction
      mayRevoke := p.obs.revocationAuthorized t
      mayDisplace := p.obs.authorizedDisplacement t
      transport := Receiver s p a t } }

/-- suiteProjection only describes the raw observations. The evaluated
view takes its version and full role map from the replacement configuration. -/
theorem sharedConfiguration (s : Setup) (cfg : Configuration) (p : Policy)
    (a : Adversary) (t : History) (i : Index) (ep : Endpoint) (c : Ctx) :
    let u := {s with config := cfg}
    let w := Lookup u p a t
    w.suite.toRoleMap = cfg.roles ∧
    w.suite.versionAt i c = (Receiver u p a t).config i c ∧
    w.isolation.inForce i ep c = w.suite.versionAt i c :=
  ⟨rfl,rfl,rfl⟩

def RequestFields (v : Transport.View) (x : W789.Selection) (q : Request) :=
  x.direction = .request ∧ x.receiver = v.localServer q.peer ∧ x.ctx = q.peer.ctx ∧
  x.mode = q.mode ∧ x.service = q.type

/-- Check the exchange projection against the actual dispatch and acceptance.
For responses the service comes from the pending request, never a response type. -/
def ExchangeLinks (v : Transport.View) (w : W789.View) (t : History) :=
  (∀ i id rx c h, Has t i id (.Dispatch rx c h) →
    v.serverOK i (v.receiver i rx) → v.modeMapTrusted i c →
    ∃ q, v.decoded rx = some q ∧ RequestFields v (w.suite.selected i rx) q) ∧
  (∀ i id rx q task now, Has t i id (.ServiceAccepted rx q task now) →
    W789.TrustedStage w i rx →
    v.decoded rx = some q ∧ RequestFields v (w.suite.selected i rx) q ∧
    (w.isolation.localOf id).rx = rx ∧
    (w.isolation.localOf id).endpoint = v.localServer q.peer) ∧
  (∀ i id rx entry r now, Has t i id (.ResponseAcceptedAndConsumed rx entry r now) →
    W789.TrustedStage w i rx →
    let x := w.suite.selected i rx
    x.direction = .response ∧ x.receiver = v.localClient r.peer ∧ x.ctx = r.peer.ctx ∧
    x.mode = r.mode ∧ (w.isolation.localOf id).rx = rx ∧
    (w.isolation.localOf id).endpoint = x.receiver ∧
    ∃ p : Pending, p.entry = entry ∧ v.pending i p ∧ p.peer = r.peer ∧
      p.mode = r.mode ∧ p.session = r.session ∧ p.nonce = r.nonce ∧ p.type = x.service)

/-- L620–622. Both store decisions inherit the version at the causal
acceptance, even when a later commit sees another configuration. -/
theorem storeDecision {s : Setup} {p : Policy} {a : Adversary} {t : History}
    {i id peer}
    (links : DecisionLinks (s.provenance p a t) (Lookup s p a t) t)
    (fields : ExchangeLinks (Receiver s p a t) (Lookup s p a t) t)
    (modes : Transport.G2 (Receiver s p a t) t)
    (roles : W789.G9 (Lookup s p a t) t)
    (decision : (∃ sess b, Has t i id (.SessionCreated sess b) ∧ b.subject.peer = peer) ∨
      ∃ slot run op old new recId auth,
        Has t i id (.GenerationChange peer slot run op old new recId auth)) :
    let w := Lookup s p a t
    let v := Receiver s p a t
    let rx := (w.isolation.localOf id).rx
    UniqueRequest (s.provenance p a t) t i id rx peer.server ∧
    ∃ j oid q task now, j ≤ i ∧ Has t j oid (.ServiceAccepted rx q task now) ∧ q.peer = peer ∧
      (W789.TrustedStage w j rx → v.serverOK j (v.receiver j rx) → v.modeMapTrusted j q.peer.ctx →
        (w.suite.selected j rx).version = v.config j q.peer.ctx ∧
        W789.Checked w t j rx .acceptance ∧ ∃ h, Transport.DecisionOK v t j rx q.peer.ctx h q) := by
  intro w v rx
  have previous : UniqueRequest (s.provenance p a t) t i id rx peer.server ∧
      FinalAcceptance t i rx peer := by
    rcases decision with ⟨sess,b,event,rfl⟩ | ⟨slot,run,op,old,new,recId,auth,event⟩
    · obtain ⟨unique,_,accept,_⟩ := links.2.1 i id sess b event
      exact ⟨unique,accept⟩
    · obtain ⟨unique,eq,_,accept⟩ := links.2.2 i id peer slot run op old new recId auth event
      change rx = _ at eq
      rw [eq]
      exact ⟨unique,accept⟩
  obtain ⟨unique,j,oid,q,task,now,le,event,agree⟩ := previous
  refine ⟨unique,j,oid,q,task,now,le,event,agree,?_⟩
  intro trusted server map
  have ctx : (w.suite.exchange rx).ctx = q.peer.ctx :=
    (fields.2.1 j oid rx q task now event trusted).2.1.2.2.1
  refine ⟨?_,(roles j oid rx _ event rfl trusted).2,
          modes.2 j oid rx q task now event server map⟩
  exact congrArg (v.config j) ctx

def StateChecks (s : Setup) (t : History) : Prop :=
  (∀ i slot r r', s.liveAttempt t i slot r → s.liveAttempt t i slot r' → r = r') ∧
  (∀ i (slot slot' : Slot) r r', slot.mechanism = .opq → slot'.mechanism = .opq →
    slot.ctx = slot'.ctx → slot.client = slot'.client →
    s.liveAttempt t i slot r → s.liveAttempt t i slot' r' → r = r')

def ManagedEvidence (s : Setup) (v : Transport.View) (t : History) : Prop :=
  s.variant.signing = .managed → ∀ i id q header wire,
    Has t i id (.ClientSend q header wire) → v.honestSend id →
      s.managedCallLog t id q.csk q.signingInput

/-- Each conjunct can also be selected independently. Optional effects
    require their extra A2 contract. G4b always includes signed origin.
    The full same-request conclusion is enabled only with the binding premise. -/
def TraceClaims (s : Setup) (p : Policy) (a : Adversary) (t : History) : Prop :=
  let v := Receiver s p a t
  let w := Lookup s p a t
  ExchangeLinks v w t ∧ StateChecks s t ∧ DecisionLinks (s.provenance p a t) w t ∧ ManagedEvidence s v t ∧
  (∀ peer, w.change.continuation.agreed peer = s.variant.placement) ∧
  w.change.continuation.freshPerRun = s.variant.perRunIdentifier ∧
  Transport.G1a v t ∧ Transport.G1b v t ∧
  (s.variant.externalEffects = true → Transport.G1effect v t) ∧
  Transport.G2 v t ∧
  (Protected s p → G3s (s.symbolic p a) t) ∧
  Transport.G4a v t ∧ Transport.G4b v t s.variant.fullResponseBinding ∧
  G5.accounting p t ∧ G5.conditional p t ∧ G5.localVerification p t ∧
  G5.windowComposition p t ∧ G6a (s.device p a) t ∧ W789.Goals w t

/-- Quantify over all designated experiments, including all legal choices.
    The policy quantifier is outside any single history, including for games. -/
def GameClaims (s : Setup) (p : Policy) (a : Adversary) : Prop :=
  (Protected s p → ∀ g, s.privateGame p a g → g.resources = s.resources →
    g.observer = a.observer → g.profile = s.config.profile → G3p g) ∧
  (∀ g, s.deviceGame p a g → g.resources = s.resources →
    g.target.observer = a.observer → G6b g)

def Goals (s : Setup) : Prop :=
  ∀ p, Conforming s p → ∀ a, s.admissible p a →
    (∀ t, Domain s p a t → TraceClaims s p a t) ∧ GameClaims s p a

namespace BindingWitness
open Transport Transport.Example

def msg := req .two 1
def grants (ver : Version) : Finset Mode :=
  if ver = ⟨0⟩ then ⟨[.two]⟩ else ⟨[.one,.two]⟩

def policyChange (drift : Bool) : Transport.View :=
  { view msg with
    decoded := fun _ => some msg
    interpret := fun i _ q =>
      q = if drift && i.val == 7 then req .two 2 else msg
    config := fun i _ => if i.val ≤ 4 then ⟨0⟩ else ⟨1⟩
    revalidated := fun i _ ver => ver = if i.val ≤ 4 then ⟨0⟩ else ⟨1⟩
    modes := fun ver _ _ => some (grants ver) }

def dispatchThenAccept := fixture [
  .RequestReceived peer.server default (bytes 8),
  .EnvelopeChecked ⟨0⟩ ⟨0⟩ (some peer) (some .two) (some sid) (bytes 7) true,
  .SigVerified ⟨0⟩ peer ⟨1⟩ msg.csk msg.signingInput true,
  .ModeChecked ⟨0⟩ peer.ctx ⟨0⟩ msg.type (some (grants ⟨0⟩)) .two true,
  .Dispatch ⟨0⟩ peer.ctx ⟨1⟩,
  .EnvelopeChecked ⟨0⟩ ⟨1⟩ (some peer) (some .two) (some sid) (bytes 7) true,
  .ModeChecked ⟨0⟩ peer.ctx ⟨1⟩ msg.type (some (grants ⟨1⟩)) .two true,
  .ServiceAccepted ⟨0⟩ msg none ⟨100⟩]

theorem permissionRotation :
    grants ⟨0⟩ ≠ grants ⟨1⟩ ∧
    Has dispatchThenAccept ⟨4⟩ ⟨4⟩ (.Dispatch ⟨0⟩ peer.ctx ⟨1⟩) ∧
    Has dispatchThenAccept ⟨7⟩ ⟨7⟩ (.ServiceAccepted ⟨0⟩ msg none ⟨100⟩) ∧
    DecisionOK (policyChange false) dispatchThenAccept ⟨4⟩ ⟨0⟩ peer.ctx ⟨1⟩ msg ∧
    DecisionOK (policyChange false) dispatchThenAccept ⟨7⟩ ⟨0⟩ peer.ctx ⟨1⟩ msg := by
  refine ⟨by decide, by decide +kernel, by decide +kernel, ?_, ?_⟩
  · have env : AtOrBefore dispatchThenAccept ⟨4⟩
        (.EnvelopeChecked ⟨0⟩ ⟨0⟩ (some peer) (some .two) (some sid) (bytes 7) true) :=
      ⟨⟨1⟩,⟨1⟩,by decide,by decide +kernel⟩
    exact ⟨⟨rfl,rfl,⟨⟨0⟩,default,bytes 8,by decide,by decide +kernel⟩,
      ⟨bytes 7,env,rfl⟩,rfl,⟨2⟩,⟨2⟩,by decide,by decide +kernel⟩, ⟨trivial,rfl⟩,
      msg,grants ⟨0⟩,rfl,(fun _ h => h.symm),rfl,rfl,rfl,rfl,by decide,
      ⟨⟨3⟩,⟨3⟩,by decide,by decide +kernel⟩,⟨bytes 7,env⟩,fun _ => ⟨sid,rfl,rfl,rfl⟩⟩
  · have env : AtOrBefore dispatchThenAccept ⟨7⟩
        (.EnvelopeChecked ⟨0⟩ ⟨1⟩ (some peer) (some .two) (some sid) (bytes 7) true) :=
      ⟨⟨5⟩,⟨5⟩,by decide,by decide +kernel⟩
    exact ⟨⟨rfl,rfl,⟨⟨0⟩,default,bytes 8,by decide,by decide +kernel⟩,
      ⟨bytes 7,env,rfl⟩,rfl,⟨2⟩,⟨2⟩,by decide,by decide +kernel⟩, ⟨trivial,rfl⟩,
      msg,grants ⟨1⟩,rfl,(fun _ h => h.symm),rfl,rfl,rfl,rfl,by decide,
      ⟨⟨6⟩,⟨6⟩,by decide,by decide +kernel⟩,⟨bytes 7,env⟩,fun _ => ⟨sid,rfl,rfl,rfl⟩⟩

theorem admittedRotation : G2 (policyChange false) dispatchThenAccept := by
  constructor
  · intro i id rx c h evt _ _
    simp [Has,dispatchThenAccept,fixture,List.zipIdx] at evt
    obtain ⟨rfl,rfl,rfl,rfl,rfl⟩ := evt
    exact ⟨msg,permissionRotation.2.2.2.1⟩
  · intro i id rx q task now evt _ _
    simp [Has,dispatchThenAccept,fixture,List.zipIdx] at evt
    obtain ⟨rfl,rfl,rfl,rfl,rfl,rfl⟩ := evt
    exact ⟨⟨1⟩,permissionRotation.2.2.2.2⟩

theorem changedInterpretation :
    (policyChange true).interpret ⟨4⟩ ⟨0⟩ msg ∧
    (policyChange true).interpret ⟨7⟩ ⟨0⟩ (req .two 2) ∧
    ¬ G2 (policyChange true) dispatchThenAccept := by
  refine ⟨rfl,rfl,?_⟩
  intro h
  obtain ⟨_,ok⟩ := h.2 ⟨7⟩ ⟨7⟩ ⟨0⟩ msg none ⟨100⟩ (by decide +kernel) rfl trivial
  have wrong : msg = req .two 2 := ok.1.2.1
  exact (by decide : msg ≠ req .two 2) wrong

/-- L749, L838. Reuse the 2FA pending entry, send and reply. The server
checks its replay history. The client checks its own pending and session state. -/
def twoFAView : W789.IsolationView :=
  { W789.Witness.isolation false false with transport := serverView .opq }

def serverStep := Event.ServiceAccepted ⟨0⟩ msg (some ⟨0⟩) ⟨100⟩
def clientStep := Event.ResponseAcceptedAndConsumed ⟨4⟩ ⟨1⟩ (ans .two .success) ⟨100⟩
def serverLocal : W789.Local := ⟨⟨1⟩,peer,⟨0⟩,⟨0⟩⟩
def clientLocal : W789.Local := ⟨⟨0⟩,peer,⟨4⟩,⟨0⟩⟩

theorem twoFAFresh :
    let request := fixture (receive 0 1)
    let response := fixture (reply .two .success)
    Has request ⟨5⟩ ⟨5⟩ serverStep ∧
    W789.Fresh twoFAView request ⟨5⟩ ⟨5⟩ serverLocal serverStep ∧
    Has response ⟨7⟩ ⟨7⟩ clientStep ∧
    W789.Fresh twoFAView response ⟨7⟩ ⟨7⟩ clientLocal clientStep := by
  dsimp only
  refine ⟨by decide +kernel,?_,by decide +kernel,?_⟩
  · change Replay (serverView .opq) (fixture (receive 0 1)) (acc 0 1)
    refine ⟨⟨4⟩,⟨4⟩,⟨100⟩,by decide,by decide +kernel,by decide,by decide,?_,?_⟩
    · intro j oid iat stamp evt
      simp [Has,fixture,receive,List.zipIdx,acc] at evt
      exact evt.2.1.symm
    · intro j oid rx iat stamp _ _ evt
      simp [Has,fixture,receive,List.zipIdx,acc] at evt
      exact evt.2.1.symm
  · exact ⟨pending .two,sid,bind .opq,rfl,(replyAnte .two .success).2.1,rfl,rfl,rfl,rfl⟩

theorem twoFAControls :
    let noRecord := {twoFAView with transport := {twoFAView.transport with
      record := fun _ _ _ => none}}
    (¬ W789.Fresh twoFAView (fixture [.RequestReceived peer.server default (bytes 31),
      serverStep]) ⟨1⟩ ⟨1⟩ serverLocal serverStep) ∧
    ¬ W789.Fresh noRecord (fixture (reply .two .success)) ⟨7⟩ ⟨7⟩ clientLocal clientStep := by
  intro noRecord
  constructor
  · rintro ⟨i,id,now,_,evt,_⟩
    simp [Has,fixture,List.zipIdx,serverStep] at evt
  · rintro ⟨p,s,b,_,_,_,_,record,_⟩
    contradiction

end BindingWitness
namespace CredentialControls
open W789 W789.Witness UnlockWitness

/-- Only the unlock is a lifecycle event in the atomic PI-O1 example.
The credential-store log is independent of that event. -/
def observed (bytes : Bytes) (writer : Option Occurrence) : W789.View :=
  let v := view .opq .update false
  {v with change := {v.change with
    storedBytes := fun _ _ => bytes
    otherCause := fun _ _ => writer.isSome = true
    otherAuthorized := fun _ _ => writer.isSome = true
    writeAt := fun i w x => i = ⟨1⟩ ∧ writer = some w ∧ x = target .opq .update
    authorizedAtCommit := fun i auth => i = ⟨1⟩ ∧ auth = authority .update }}

theorem unlockOnly (bytes writer i id p s l)
    (h : LifeAt (observed bytes writer) atomic i id p s l) :
    i = ⟨1⟩ ∧ id = ⟨1⟩ ∧ s = slot .opq ∧ l = lift .opq := by
  obtain ⟨_,_,hs,evt⟩ := h
  change s = slot .opq at hs
  cases l <;> simp [Has,atomic,lockOpq,reopen,lift,Life.event] at evt
  obtain ⟨rfl,rfl,rfl,rfl,rfl⟩ := evt
  exact ⟨rfl,rfl,hs,rfl⟩

theorem pureUnlock (ext : PolicyFacts) :
    Policy.Unlock (adminPolicy ext) atomic ∧ G7optional (observed ⟨[9]⟩ none) atomic := by
  refine ⟨(atomicUnlock ext).2,?_⟩
  intro i id p s l h
  obtain ⟨rfl,rfl,rfl,rfl⟩ := unlockOnly _ _ _ _ _ _ _ h
  exact ⟨fun h => h,.inr ⟨rfl,fun _ _ _ => ⟨rfl,rfl⟩⟩⟩

theorem changedBytesIff (writer : Option Occurrence) :
    G7optional (observed ⟨[10]⟩ writer) atomic ↔
      ∃ w, writer = some w ∧ w ≠ ⟨1⟩ := by
  constructor
  · intro h
    have result := (h ⟨1⟩ ⟨1⟩ (peer 0) (slot .opq) (lift .opq)
      ⟨rfl,trivial,rfl,by decide +kernel⟩).2
    rcases result with ⟨_,_,w,x,ne,⟨_,hw,_⟩,_⟩ | ⟨_,keep⟩
    · exact ⟨w,hw,ne⟩
    · exact ((by decide : (⟨[10]⟩ : Bytes) ≠ ⟨[9]⟩) (keep ⟨0⟩ ⟨8⟩ rfl).1).elim
  · rintro ⟨w,rfl,ne⟩ i id p s l h
    obtain ⟨rfl,rfl,rfl,rfl⟩ := unlockOnly _ _ _ _ _ _ _ h
    exact ⟨fun h => h,.inl ⟨rfl,rfl,w,target .opq .update,ne,⟨rfl,rfl,rfl⟩,rfl,rfl,rfl,rfl⟩⟩

theorem unlockControls :
    (¬ G7optional (observed ⟨[10]⟩ none) atomic) ∧
    G7optional (observed ⟨[10]⟩ (some ⟨3⟩)) atomic ∧
    ¬ G7optional (observed ⟨[10]⟩ (some ⟨1⟩)) atomic := by
  simp [changedBytesIff]

theorem changedIdOnly :
    let a := observed ⟨[9]⟩ none
    ¬ G7optional {a with change := {a.change with installedCredentialId := fun _ _ => ⟨13⟩}} atomic := by
  intro a h
  have result := (h ⟨1⟩ ⟨1⟩ (peer 0) (slot .opq) (lift .opq)
    ⟨rfl,trivial,rfl,by decide +kernel⟩).2
  rcases result with ⟨impossible,_⟩ | ⟨_,keep⟩
  · cases impossible
  · exact (by decide : (⟨13⟩ : ObjectRef) ≠ ⟨12⟩) (keep ⟨0⟩ ⟨8⟩ rfl).2

def writerView (owner : Peer) (auth : Bool) : W789.View :=
  let a := observed ⟨[10]⟩ (some ⟨3⟩)
  {a with change := {a.change with
    writeAt := fun (i : Index) (w : Occurrence) x => i = ⟨1⟩ ∧ w = ⟨3⟩ ∧ x = {target .opq .update with peer := owner}
    authorizedAtCommit := fun i k => auth = true ∧ a.change.authorizedAtCommit i k }}

theorem writerRequired (owner auth) (h : G7optional (writerView owner auth) atomic) :
    owner = peer 0 ∧ auth = true := by
  have result := (h ⟨1⟩ ⟨1⟩ (peer 0) (slot .opq) (lift .opq)
    ⟨rfl,trivial,rfl,by decide +kernel⟩).2
  rcases result with ⟨_,_,w,x,_,⟨_,_,rfl⟩,_,honest,ok,_⟩ | ⟨_,keep⟩
  · exact ⟨honest,ok⟩
  · exact ((by decide : (⟨[10]⟩ : Bytes) ≠ ⟨[9]⟩) (keep ⟨0⟩ ⟨8⟩ rfl).1).elim

theorem writerControls :
    (¬ G7optional (writerView ⟨⟨0⟩, ⟨0⟩, ⟨0⟩, ⟨1⟩⟩ true) atomic) ∧
    ¬ G7optional (writerView (peer 0) false) atomic := by
  exact ⟨fun h => (by decide : (⟨⟨0⟩, ⟨0⟩, ⟨0⟩, ⟨1⟩⟩ : Peer) ≠ peer 0)
    (writerRequired _ _ h).1,fun h => Bool.false_ne_true (writerRequired _ _ h).2⟩

end CredentialControls

end Statements
