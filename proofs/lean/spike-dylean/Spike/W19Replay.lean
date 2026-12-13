import Spike.Goals

/-! W1.9, GOALS L154–164 and L680. The one-context replay cache uses
    the V1 ACL2 example's W=100 and S=2 in whole seconds. A2 orders
    checking and insertion atomically. A5 provides nondecreasing time. -/
namespace Spike.W19

structure Stamp where
  rid : Client × Nat
  iat : Nat
  deriving DecidableEq

def current (now : Nat) (k : Stamp) : Prop :=
  k.iat ≤ now + 2 ∧ now ≤ k.iat + 100

instance (now : Nat) (k : Stamp) : Decidable (current now k) := by
  unfold current
  infer_instance

/-- Entries do not disappear at the last eligible second. -/
def prune (now : Nat) (past : List Stamp) : List Stamp :=
  past.filter fun e => decide (now ≤ e.iat + 100)

/-- Only the original timestamp determines retention. The replay
    identity does not contain the timestamp, session or payload. -/
def active (now : Nat) (k : Stamp) (past : List Stamp) : List Stamp :=
  (prune now past).filter fun e => decide (e.rid = k.rid)

def vacant (now : Nat) (k : Stamp) (past : List Stamp) : Prop :=
  (active now k past).length = 0

instance (now : Nat) (k : Stamp) (past : List Stamp) :
    Decidable (vacant now k past) := by
  unfold vacant
  infer_instance

variable {now later : Nat} {k e : Stamp} {past : List Stamp}

theorem active_iff :
    e ∈ active now k past ↔ e ∈ past ∧ now ≤ e.iat + 100 ∧ e.rid = k.rid := by
  simp [active, prune]
  intro _
  exact and_comm

theorem conflict (win : current now k) (fresh : vacant now k past)
    (seen : k ∈ past) : False := by
  have kept : k ∈ active now k past := active_iff.mpr ⟨seen, win.2, rfl⟩
  have empty : active now k past = [] := List.length_eq_zero_iff.mp fresh
  simp [empty] at kept

theorem insertion (win : current now k) (fresh : vacant now k past) :
    (active now k past).length = 0 ∧ active now k (k :: past) = [k] ∧
    (active now k (k :: past)).length = 1 := by
  have empty : active now k past = [] := List.length_eq_zero_iff.mp fresh
  have first : active now k (k :: past) = k :: active now k past := by
    simp [active, prune, win.2]
  exact ⟨fresh, by rw [first, empty], by rw [first, empty]; rfl⟩

/-- Pruning in an earlier decision preserves the entire later hit
    list, including multiplicity even for an arbitrary starting cache. -/
theorem prune_preserves (monotone : now ≤ later) :
    active later k (prune now past) = active later k past := by
  suffices h : prune later (prune now past) = prune later past by
    unfold active
    rw [h]
  induction past with
  | nil => rfl
  | cons e past ih =>
    by_cases keep : now ≤ e.iat + 100
    · simp [prune] at ih
      simp [prune, keep, List.filter_cons, ih]
    · have gone : ¬ later ≤ e.iat + 100 := fun h => keep (Nat.le_trans monotone h)
      simpa [prune, keep, gone] using ih

theorem replay_boundary :
    let a : Stamp := ⟨(.C1, 7), 12⟩
    let b : Stamp := ⟨(.C1, 7), 113⟩
    ¬ current 9 a ∧ current 10 a ∧ current 112 a ∧ ¬ current 113 a ∧
    current 112 b ∧ ¬ vacant 112 b [a] ∧ current 113 b ∧ vacant 113 b [a] ∧
    vacant 112 ⟨(.C2, 7), 112⟩ [a] := by decide

end Spike.W19
