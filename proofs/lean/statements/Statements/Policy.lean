import Statements.Base

/-!
W1.8 policy statement interface for GOALS e96dcb9, lines 266–420.
The records describe hypotheses on an implementation. They do not execute
the policy or derive state facts from the outcome of an experiment.
-/
namespace Statements

/-- A finite game interface. Branch weights are exact rational numbers.
    The adapter must supply each initial view and the fixed factor identity. -/
structure Trial where
  path : History
  view : Bytes
  factor : Term
  weight : Rat

/-- Projections that require pre/post state, provenance or an independent
    contract. Index arguments select whole commits. Scope and erasure checks
    use the actual affected records, including independent simultaneous effects.
    An adapter must justify these predicates independently of the claims. -/
structure PolicyFacts where
  currentChecks : History → Index → Occurrence → Prop
  policyPreservesGenerations : History → Index → Prop
  noReactivation : History → Index → Prop
  atomicAndCurrent : History → Index → Occurrence → Prop
  rejectedEffectsOnly : History → Index → Occurrence → Prop
  serverErasure : History → Index → Session → Prop
  permanentlyEnded : History → Index → Session → Prop
  installedKey : History → Index → Subject → KeyRef → Prop
  retainsCharge : History → Index → Charge → Prop
  starts : History → Index → Subject → Interval → Prop
  installed : History → Index → Subject → Prop
  intervalAt : History → Index → Subject → Interval → Prop
  total : History → Index → Subject → Interval → Nat
  lifts : History → Index → Subject → Interval → Nat
  additionalCapacity : History → Index → Subject → Prop
  randomFresh : History → Index → Challenge → Time → Prop
  liveUnusedBound : History → Index → Subject → Run → Challenge → Prop
  consumedPermanently : History → Index → Challenge → Prop
  boundFailure : History → Index → Subject → Run → Challenge → Prop
  ceremonyTerminated : History → Index → Subject → Run → Prop
  terminalUntilExpiry : History → Index → Challenge → Prop
  unlockAuthorized : History → Index → Subject → LockId → Authorization → Prop
  lockDue : History → Index → Subject → LockId → Time → Prop
  preservesBlockRevocationGeneration : History → Index → Subject → Prop
  revocationAuthorized : History → Index → Peer → Authorization → Prop
  entireRegistrationInvalidated : History → Index → Peer → Prop
  unrelatedRegistrationsPreserved : History → Index → Peer → Prop
  noNewRegistrationOrCredential : History → Index → Peer → Prop
  admissionAction : Action → Prop
  authorizedDisplacement : History → Index → Peer → Session → Prop
  noTransfer : History → Index → Prop
  failedAdmissionPreservesSessions : History → Index → Prop
  protectedObserver : Observer → Prop
  allowed : History → Observer → Occurrence → Term → Prop
  policyEffect : History → Occurrence → Prop
  independent : Slot → Run → KeyRef → Source → Prop
  serverIntegrity : History → Subject → Prop
  -- Trusted experiment and authenticator parameters, separate from WSCA policy.
  -- These predicates are interpreted by the experiment adapter, not the policy.
  c5Coverage : History → Subject → Nat → Nat → Index → List Trial → Rat → Prop
  authorized : Subject → Run → Bool
  -- L767. Scope follows the underlying key and factor, including aliases.
  exposure : Subject → Ctx → Finset Term → Option SnapshotClass
  factorAffected : Subject → Target → FactorKind → Bool
  controlAffected : Subject → Ctx → Scope → Bool
  unchargedInstalled : History → Subject → Row → Bool
  -- Independent pre-commit observations, including simultaneous charges.
  proposedTotal : History → Occurrence → Nat
  appliedUnlock : History → Occurrence → Option Occurrence
  serverTime : History → Occurrence → Time
  localTime : History → Occurrence → Time
  supportsToken : History → Occurrence → Occurrence → Prop
  verifiedInput : History → Occurrence → Prop
  expiryReason : Reason → Prop
  a8 : Device → Method → Window → Nat → Option Rat → Prop
  scopedAttempt : History → Occurrence → Occurrence → Prop
  scopedToken : History → Occurrence → Occurrence → Prop
  honestAssertion : History → Occurrence → Device → Method → Window → Prop
  boundAcceptance : History → Occurrence → Prop
  applicableLocal : History → Subject → Device → Method → Window → Prop
  unauthorizedAssertion : History → Subject → Device → Method → Window → Bool
  independentUsableToken : History → Subject → Device → Method → Window → Prop
  c6Coverage : History → Subject → Device → Method → Window → List Trial → Rat → Prop

/-- B is indexed by subject. H and the number of intervals are experiment
    inputs, never extra restrictions on which policies the goal quantifies over. -/
structure Policy where
  obs : PolicyFacts
  B : Subject → Nat → Nat
  opaqueEnabled : Subject → Bool
  fidoEnabled : Subject → Bool
  unlock : Bool
  automatic : Bool
  revoke : Bool
  displace : Bool
  recommendedLimits : Option (Nat × Nat)

namespace Policy

structure Core (p : Policy) (t : History) : Prop where
  pi1 : ∀ i o peer act src affected,
    Has t i o (.PolicyApplied peer act src true affected) → p.obs.currentChecks t i src
  pi5 : ∀ i, p.obs.policyPreservesGenerations t i ∧ p.obs.noReactivation t i
  pi6 : ∀ i o peer act src ok affected, Has t i o (.PolicyApplied peer act src ok affected) →
    p.obs.atomicAndCurrent t i o ∧ (ok = false → p.obs.rejectedEffectsOnly t i o)
  pi7 : ∀ i o sid reason now, Has t i o (.SessionEnded sid reason now) →
    p.obs.serverErasure t i sid ∧ p.obs.permanentlyEnded t i sid ∧
    ∀ j r rx q task tm, i < j → Has t j r (.ServiceAccepted rx q task tm) →
      q.session ≠ some sid

structure Opaque (p : Policy) (t : History) (s : Subject) : Prop where
  pi2 : ∀ i o ch out, Has t i o (.EvaluationReleased ch out) → ch.subject = s →
    p.obs.installedKey t i s ch.key ∧
    ∃ j r a b, j ≤ i ∧ Has t j r (.AttemptReserved ch a b) ∧
      a.interval = ch.interval ∧ b.interval = ch.interval ∧ b.charged = a.charged + 1
  pi3 : ∀ i o ch out, Has t i o (.EvaluationReleased ch out) → ch.subject = s →
    ∀ j, i ≤ j → p.obs.retainsCharge t j ch
  pi3_start : ∀ i a, p.obs.starts t i s a ↔
    (p.obs.installed t i s ∨ ∃ o r task tr, Has t i o (.FactorCompleted s r task tr)) ∧
    p.obs.intervalAt t i s a
  pi3_total : ∀ i, (p.obs.installed t i s ∨ ∃ o r task tr, Has t i o (.FactorCompleted s r task tr)) →
    ∃ a, p.obs.starts t i s a
  pi3_fresh : ∀ i j a, p.obs.starts t i s a → p.obs.starts t j s a → i = j
  pi3_once : ∀ i a b, p.obs.starts t i s a → p.obs.starts t i s b → a = b
  pi3_reopen : ∀ i o reason a b, Has t i o (.BudgetReopened s reason a b) →
    a.interval = b.interval ∧ a.charged ≤ b.charged ∧ b.h = a.h + 1
  pi4_reopen : ∀ i o reason a b, Has t i o (.BudgetReopened s reason a b) →
    p.obs.proposedTotal t o = b.charged ∧ p.obs.proposedTotal t o ≤ p.B s (a.h + 1)
  pi4_close : ∀ i o ch result a b, Has t i o (.AttemptSettled ch result a b) →
    ch.subject = s → result ≠ .success →
    (¬ ∃ j reason x y, Has t i j (.BudgetReopened s reason x y)) → b.h = a.h
  pi4_charge : ∀ i o ch a b, Has t i o (.AttemptReserved ch a b) → ch.subject = s →
    a.interval = ch.interval ∧ b.interval = ch.interval ∧ b.charged = a.charged + 1
  pi4_capacity : ∀ i, p.obs.additionalCapacity t i s →
    ∃ o reason a b, Has t i o (.BudgetReopened s reason a b)
  pi4_bound : ∀ i a, p.obs.total t i s a ≤ p.B s (p.obs.lifts t i s a)

structure Fido (p : Policy) (t : History) (s : Subject) : Prop where
  piF1_issue : ∀ i o r ch tok exp, Has t i o (.ChallengeIssued s r ch tok exp) →
    p.obs.randomFresh t i ch exp
  piF1_accept : ∀ i o rx r ch k origin rp up uv,
    Has t i o (.AssertionAccepted rx s r ch k origin rp up uv) →
    p.obs.liveUnusedBound t i s r ch ∧ p.obs.consumedPermanently t i ch ∧
    p.obs.terminalUntilExpiry t i ch
  piF1_failure : ∀ i r ch, p.obs.boundFailure t i s r ch →
    p.obs.ceremonyTerminated t i s r ∧ p.obs.terminalUntilExpiry t i ch ∧
    ∃ o reason, Has t i o (.ChallengeInvalidated ch reason)

structure Unlock (p : Policy) (t : History) : Prop where
  -- L349–355, L541. Each observed form needs its own enabled feature.
  admin : ∀ i o s lock auth, Has t i o (.AdminUnlock s lock auth) →
    p.unlock = true ∧ p.obs.unlockAuthorized t i s lock auth
  timed : ∀ i o s lock now, Has t i o (.LockExpired s lock now) →
    p.automatic = true ∧ p.obs.lockDue t i s lock now
  -- Distinct applied unlocks cannot claim the same reopening.
  counted : ∀ i o s lock, p.opaqueEnabled s = true →
    ((∃ auth, Has t i o (.AdminUnlock s lock auth)) ∨
     (∃ now, Has t i o (.LockExpired s lock now))) →
    ∃ r reason a b, Has t i r (.BudgetReopened s reason a b) ∧
      p.obs.appliedUnlock t o = some r ∧
      ∀ o', p.obs.appliedUnlock t o' = some r → o' = o
  effect : ∀ i s,
    ((∃ o lock auth, Has t i o (.AdminUnlock s lock auth)) ∨
     (∃ o lock now, Has t i o (.LockExpired s lock now))) →
    p.obs.preservesBlockRevocationGeneration t i s ∧
    (p.opaqueEnabled s = true →
      ∃ o reason a b, Has t i o (.BudgetReopened s reason a b) ∧
        ∀ o' reason' a' b', Has t i o' (.BudgetReopened s reason' a' b') → o' = o)

structure Revocation (p : Policy) (t : History) : Prop where
  piO2 : ∀ i o peer auth, Has t i o (.ClientRevoked peer auth) →
    p.obs.revocationAuthorized t i peer auth ∧
    p.obs.entireRegistrationInvalidated t i peer ∧
    p.obs.unrelatedRegistrationsPreserved t i peer ∧
    p.obs.noNewRegistrationOrCredential t i peer ∧
    ∀ j r rx q task tm, i < j → Has t j r (.ServiceAccepted rx q task tm) → q.peer ≠ peer

structure Displacement (p : Policy) (t : History) : Prop where
  piO3 : ∀ i o peer act src ok affected, Has t i o (.PolicyApplied peer act src ok affected) →
    p.obs.admissionAction act → p.obs.noTransfer t i ∧
    (ok = false → p.obs.failedAdmissionPreservesSessions t i) ∧
    (ok = true → ∀ sid ∈ affected.items, p.obs.authorizedDisplacement t i peer sid ∧
      ∃ r reason now, Has t i r (.SessionEnded sid reason now))

/-- PI-8 is a separate G3 hypothesis. The adapter must include subsequent
    disclosures from retained state and all affected protocol effects. -/
structure Confidential (p : Policy) (t : History) : Prop where
  pi8 : ∀ i o who src val, Has t i o (.Observation who src val) →
    p.obs.protectedObserver who → p.obs.policyEffect t src → p.obs.allowed t who src val

structure Conforms (p : Policy) (t : History) : Prop where
  core : Core p t
  opaqueLayer : ∀ s, p.opaqueEnabled s = true → Opaque p t s
  fidoLayer : ∀ s, p.fidoEnabled s = true → Fido p t s
  -- PI-O1 holds unconditionally. Every obligation has an unlock or expiry
  -- event as premise, so it is vacuous without them. An event whose form is
  -- not offered fails admin or timed, covering expiry-only policies and
  -- policies offering neither form.
  unlockLayer : Unlock p t
  revocationLayer : p.revoke = true → Revocation p t
  displacementLayer : p.displace = true → Displacement p t

/-- Each slot's positive limits are inputs. Arithmetic does not establish
    operational conformance. -/
structure Limits where
  N : Nat
  K : Nat
  positiveN : 0 < N
  positiveK : 0 < K

def nk (limits : Limits) (h : Nat) : Nat := min limits.K (limits.N * (h + 1))

theorem nk_positive (l : Limits) (h : Nat) : 0 < nk l h := by
  have hn := l.positiveN
  have hk := l.positiveK
  unfold nk
  rw [Nat.mul_succ]
  omega

theorem nk_mono (l : Limits) {h h' : Nat} (le : h ≤ h') : nk l h ≤ nk l h' := by
  have hm := Nat.mul_le_mul_left l.N (Nat.add_le_add_right le 1)
  unfold nk
  omega

theorem nk_ceiling (l : Limits) (h : Nat) : nk l h ≤ l.K := by
  unfold nk
  omega

def experimentLimits : Limits := ⟨2, 4, by decide, by decide⟩

end Policy

def recommended (obs : PolicyFacts) : Policy where
  obs := obs
  B _ := Policy.nk Policy.experimentLimits
  opaqueEnabled s := s.slot.mechanism == .opq
  fidoEnabled s := s.slot.mechanism == .fido
  unlock := true
  automatic := false
  revoke := true
  displace := true
  recommendedLimits := some (2, 4)

/-- Exactly the obligations left for the recommended implementation. This
    theorem wires the layers together, with no premise discharged implicitly. -/
theorem recommended_conformance (obs : PolicyFacts) (t : History)
    (c : Policy.Core (recommended obs) t)
    (o : ∀ s, (recommended obs).opaqueEnabled s = true → Policy.Opaque (recommended obs) t s)
    (f : ∀ s, (recommended obs).fidoEnabled s = true → Policy.Fido (recommended obs) t s)
    (u : Policy.Unlock (recommended obs) t)
    (r : Policy.Revocation (recommended obs) t)
    (d : Policy.Displacement (recommended obs) t)
    (g : Policy.Confidential (recommended obs) t) :
    (recommended obs).Conforms t ∧ (recommended obs).Confidential t :=
  ⟨⟨c, o, f, u, fun _ => r, fun _ => d⟩, g⟩

end Statements
