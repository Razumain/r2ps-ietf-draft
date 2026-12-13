import Statements.Transport
import Statements.Privacy
import Statements.G5
import Statements.Change

/-! Common quantifiers, GOALS L668. This is a signature for the future
    model adapter. In particular no default choice of reachable histories
    or institution-specific trust predicates is part of these claims. -/
namespace Statements

structure Variant where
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
  receiver : Policy → Adversary → History → Transport.View
  lookup : Policy → Adversary → History → W789.View
  symbolic : Policy → Adversary → Privacy.Symbolic
  device : Policy → Adversary → Privacy.DeviceBound
  privateGame : Policy → Adversary → Privacy.PrivacyGame → Prop
  deviceGame : Policy → Adversary → Privacy.DeviceGame → Prop

/-- Only legal histories enter the quantifier over policy behavior.
    Contracts and policy compliance are external hypotheses. -/
def Domain (s : Setup) (p : Policy) (a : Adversary) (t : History) : Prop :=
  t.WellFormed ∧ s.reachable p a t ∧ s.contracts p a t

def Conforming (s : Setup) (p : Policy) :=
  s.provisioned p ∧ ∀ a t, s.admissible p a → Domain s p a t → p.Conforms t

def Protected (s : Setup) (p : Policy) :=
  ∀ a t, s.admissible p a → Domain s p a t → p.Confidential t

def Receiver (s : Setup) (p : Policy) (a : Adversary) (t : History) : Transport.View :=
  { s.receiver p a t with
    config := s.config.versionAt
    modes := s.config.accepted
    handler := s.config.handler }

/-- Each conjunct can also be selected independently. Optional effects
    require their extra A2 contract. G4b always includes signed origin.
    The full same-request conclusion is enabled only with the binding premise. -/
def TraceClaims (s : Setup) (p : Policy) (a : Adversary) (t : History) : Prop :=
  let v := Receiver s p a t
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
