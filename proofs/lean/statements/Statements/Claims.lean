import Statements.Transport
import Statements.Privacy
import Statements.G5
import Statements.Change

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

def DecisionLinks (p : Provenance) (v : W789.View) (t : History) : Prop :=
  (∀ i id s r ok, Has t i id (.KE3Checked s r ok) →
    let rx := v.suite.ke3Receipt id
    UniqueRequest p t i id rx s.peer.server ∧ p.reservedRun rx s r ∧
    (ok = true → p.authenticatedFinal rx s.peer s.slot r (some s.generation))) ∧
  (∀ i id sess b, Has t i id (.SessionCreated sess b) →
    let rx := (v.isolation.localOf id).rx
    UniqueRequest p t i id rx b.subject.peer.server ∧
    p.authenticatedFinal rx b.subject.peer b.subject.slot b.run (some b.subject.generation) ∧
    (b.subject.slot.mechanism = .opq → ∃ j k, j ≤ i ∧
      Has t j k (.KE3Checked b.subject b.run true) ∧ v.suite.ke3Receipt k = rx)) ∧
  (∀ i id peer slot run op old new recId auth,
    Has t i id (.GenerationChange peer slot run op old new recId auth) →
    let rx := v.change.concludingReceipt id
    UniqueRequest p t i id rx peer.server ∧ (v.isolation.localOf id).rx = rx ∧
    p.authenticatedChange rx peer slot run old new)

structure Variant where
  signing : SigningProfile
  placement : W789.Placement
  perRunIdentifier : Bool
  id : Nat
  fullResponseBinding : Bool
  externalEffects : Bool

structure Configuration where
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
  let w := s.lookup p a t
  StateChecks s t ∧ DecisionLinks (s.provenance p a t) w t ∧ ManagedEvidence s v t ∧
  (∀ peer, w.change.continuation.agreed peer = s.variant.placement) ∧
  w.change.continuation.freshPerRun = s.variant.perRunIdentifier ∧
  Transport.G1a v t ∧ Transport.G1b v t ∧
  (s.variant.externalEffects = true → Transport.G1effect v t) ∧
  Transport.G2 v t ∧
  (Protected s p → G3s (s.symbolic p a) t) ∧
  Transport.G4a v t ∧ Transport.G4b v t s.variant.fullResponseBinding ∧
  G5.accounting p t ∧ G5.conditional p t ∧ G5.localVerification p t ∧
  G5.windowComposition p t ∧ G6a (s.device p a) t ∧ W789.Goals (s.lookup p a t) t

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

end Statements
