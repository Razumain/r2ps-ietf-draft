import Statements.Change
import Statements.Policy

/-! W1.9 fix (2), PI-O1 at GOALS 246c21e L349–355 and L541. Positive and
    negative witnesses for one temporary unlock and its budget reopening.
    The adapter values below are fixed for these finite histories only. -/
namespace Statements.UnlockWitness

open W789 W789.Witness

def lockOpq : Event := .Lock (subject .opq) ⟨1⟩ none
def reopen : Event := .BudgetReopened (subject .opq) ⟨0⟩ ⟨⟨0⟩,2,0⟩ ⟨⟨0⟩,2,1⟩
def expire : Event := .LockExpired (subject .opq) ⟨1⟩ ⟨102⟩

/-- The unlock and its reopening are distinct occurrences in one commit. -/
def atomic : History :=
  ⟨[⟨⟨0⟩, ⟨0⟩, lockOpq⟩, ⟨⟨1⟩, ⟨1⟩, (lift .opq).event⟩, ⟨⟨1⟩, ⟨2⟩, reopen⟩]⟩

/-- Expiry with no reopening. -/
def expiredOnly : History := ⟨[⟨⟨0⟩, ⟨0⟩, lockOpq⟩, ⟨⟨1⟩, ⟨1⟩, expire⟩]⟩

def facts (ext : PolicyFacts) : PolicyFacts :=
  { ext with
    unlockAuthorized := fun _ i s l a => i = ⟨1⟩ ∧ s = subject .opq ∧ l = ⟨1⟩ ∧ a = ⟨7⟩
    appliedUnlock := fun _ o => if o = ⟨1⟩ then some ⟨2⟩ else none
    preservesBlockRevocationGeneration := fun _ _ _ => True }

/-- Administrator unlock only, as in the recommended policy. -/
def adminPolicy (ext : PolicyFacts) : Policy := recommended (facts ext)
/-- Automatic expiry only. -/
def expiryPolicy (ext : PolicyFacts) : Policy :=
  { recommended (facts ext) with unlock := false, automatic := true }

private theorem rows_atomic {i o e} (h : Has atomic i o e) :
    (i = ⟨0⟩ ∧ o = ⟨0⟩ ∧ e = lockOpq) ∨ (i = ⟨1⟩ ∧ o = ⟨1⟩ ∧ e = (lift .opq).event) ∨
    (i = ⟨1⟩ ∧ o = ⟨2⟩ ∧ e = reopen) := by
  simp only [Has, atomic, List.mem_cons, List.mem_nil_iff, or_false] at h
  rcases h with h | h | h <;> cases h <;> simp

/-- Positive witness. The same history satisfies the G7 lifecycle antecedent
    and the PI-O1 obligations, with the reopening in the unlock's own commit. -/
theorem atomicUnlock (ext : PolicyFacts) :
    LifeAt (view .opq .update false) atomic ⟨1⟩ ⟨1⟩ (peer 0) (slot .opq) (lift .opq) ∧
    Policy.Unlock (adminPolicy ext) atomic := by
  refine ⟨⟨rfl, trivial, rfl, by simp [Has, atomic, lift, Life.event]⟩, ⟨?_, ?_, ?_, ?_⟩⟩
  · intro i o s lock auth h
    rcases rows_atomic h with ⟨-, -, e⟩ | ⟨hi, -, e⟩ | ⟨-, -, e⟩
    · simp [lockOpq] at e
    · simp only [lift, Life.event, Event.AdminUnlock.injEq] at e
      obtain ⟨rfl, rfl, rfl⟩ := e
      exact ⟨rfl, hi, rfl, rfl, rfl⟩
    · simp [reopen] at e
  · intro i o s lock now h
    rcases rows_atomic h with ⟨-, -, e⟩ | ⟨-, -, e⟩ | ⟨-, -, e⟩ <;>
      simp [lockOpq, lift, Life.event, reopen] at e
  · intro i o s lock _ h
    rcases h with ⟨auth, h⟩ | ⟨now, h⟩
    · rcases rows_atomic h with ⟨-, -, e⟩ | ⟨hi, ho, e⟩ | ⟨-, -, e⟩
      · simp [lockOpq] at e
      · simp only [lift, Life.event, Event.AdminUnlock.injEq] at e
        obtain ⟨rfl, rfl, rfl⟩ := e
        subst hi; subst ho
        refine ⟨⟨2⟩, ⟨0⟩, ⟨⟨0⟩,2,0⟩, ⟨⟨0⟩,2,1⟩, by simp [Has, atomic, reopen], by
          simp [adminPolicy, facts, recommended], ?_⟩
        intro o' h'
        simp only [adminPolicy, facts, recommended] at h'
        split at h' <;> simp_all
      · simp [reopen] at e
    · rcases rows_atomic h with ⟨-, -, e⟩ | ⟨-, -, e⟩ | ⟨-, -, e⟩ <;>
        simp [lockOpq, lift, Life.event, reopen] at e
  · intro i s h
    refine ⟨trivial, fun _ => ?_⟩
    rcases h with ⟨o, lock, auth, h⟩ | ⟨o, lock, now, h⟩
    · rcases rows_atomic h with ⟨-, -, e⟩ | ⟨hi, -, e⟩ | ⟨-, -, e⟩
      · simp [lockOpq] at e
      · simp only [lift, Life.event, Event.AdminUnlock.injEq] at e
        obtain ⟨rfl, -, -⟩ := e
        subst hi
        refine ⟨⟨2⟩, ⟨0⟩, ⟨⟨0⟩,2,0⟩, ⟨⟨0⟩,2,1⟩, by simp [Has, atomic, reopen], ?_⟩
        intro o' r' a' b' h'
        rcases rows_atomic h' with ⟨-, -, e⟩ | ⟨-, -, e⟩ | ⟨-, ho, -⟩
        · simp [lockOpq] at e
        · simp [lift, Life.event] at e
        · exact ho
      · simp [reopen] at e
    · rcases rows_atomic h with ⟨-, -, e⟩ | ⟨-, -, e⟩ | ⟨-, -, e⟩ <;>
        simp [lockOpq, lift, Life.event, reopen] at e

/-- Negative control. The earlier fixture puts the reopening in a later
    commit, so PI-O1 fails for any policy with that OPAQUE subject enabled. -/
theorem splitUnlockFails (p : Policy) (on : p.opaqueEnabled (subject .opq) = true) :
    ¬ Policy.Unlock p unlockTrace := by
  intro u
  obtain ⟨r, reason, a, b, h, -⟩ := u.counted ⟨1⟩ ⟨1⟩ (subject .opq) ⟨1⟩ on
    (.inl ⟨⟨7⟩, by simp [Has, unlockTrace, fixture, lift, Life.event]⟩)
  simp [Has, unlockTrace, fixture, lift, Life.event] at h

/-- An expiry-only policy is in the PI-O1 layer: an expiry without its
    reopening makes the history nonconforming. -/
theorem expiryOnlyCovered (ext : PolicyFacts) :
    ¬ Policy.Conforms (expiryPolicy ext) expiredOnly := by
  intro c
  have u := c.unlockLayer
  obtain ⟨r, reason, a, b, h, -⟩ := u.counted ⟨1⟩ ⟨1⟩ (subject .opq) ⟨1⟩ rfl
    (.inr ⟨⟨102⟩, by simp [Has, expiredOnly, expire]⟩)
  simp [Has, expiredOnly, lockOpq, expire] at h

/-- Neither form offered: an observed expiry alone makes the history
    nonconforming, before any question of reopening. -/
theorem noFormRejectsExpiry (ext : PolicyFacts) :
    ¬ Policy.Conforms { expiryPolicy ext with automatic := false } expiredOnly := by
  intro c
  have := (c.unlockLayer.timed ⟨1⟩ ⟨1⟩ (subject .opq) ⟨1⟩ ⟨102⟩
    (by simp [Has, expiredOnly, expire])).1
  simp at this

/-- An administrator unlock needs the administrator feature, even when
    expiry is offered. -/
theorem adminNeedsFeature (ext : PolicyFacts) :
    ¬ Policy.Unlock (expiryPolicy ext) atomic := by
  intro u
  have := (u.admin ⟨1⟩ ⟨1⟩ (subject .opq) ⟨1⟩ ⟨7⟩ (by simp [Has, atomic, lift, Life.event])).1
  simp [expiryPolicy, recommended] at this

end Statements.UnlockWitness
