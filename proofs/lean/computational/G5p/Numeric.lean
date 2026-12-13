/-
Copyright (c) 2026 The SIROS Foundation
SPDX-License-Identifier: Apache-2.0
-/
module

public import G5p.Theorem
public import G5p.Uniform
import Mathlib.Tactic.NormNum

/-! Instantiation for the recommended policy shape and a uniform factor.
Only N = 3 is suggested by PLAN. K, H and J below are illustrative. -/
@[expose] public section
open OracleComp OracleSpec
open scoped ENNReal

namespace R2PS.G5p

variable {V A T : Type} {h : Horizon} {n : ℕ} {ε : ℝ≥0∞}

/-- Every initial view has the same uniform conditional factor law. -/
structure UniformGiven (D : FactorLaw V (Fin (n + 1))) : Prop where
  independent : ∀ v, D.givenView v = ($ᵗ (Fin (n + 1)) : ProbComp _)

theorem expected_uniform {D : FactorLaw V (Fin (n + 1))} (u : UniformGiven D) (q : ℕ) :
    expectedMass D q = min 1 ((q : ℝ≥0∞) / ↑(n + 1 : ℕ)) := by
  unfold expectedMass
  simp only [u.independent, mass_uniform, average_const]

theorem uniform_bound {D : FactorLaw V (Fin (n + 1))} (u : UniformGiven D) :
    PointBound D (↑(n + 1 : ℕ) : ℝ≥0∞)⁻¹ := by
  constructor
  intro v a
  rw [u.independent, uniform_point]

theorem g5p_uniform {E : Experiments A V T (Fin (n + 1)) h}
    (acc : A10 E) (ideal : C5 E ε) (a : A) (ha : E.allowed a)
    (u : UniformGiven (E.law a)) :
    E.risk a ≤ min 1 (min 1 ((h.cap : ℝ≥0∞) / ↑(n + 1 : ℕ)) + ε) := by
  rw [← expected_uniform u]
  exact g5p acc ideal a ha

def nkHorizon (s : Subject) (N K H J : ℕ) : Horizon :=
  ⟨s, nk N K, J, H⟩

theorem nk_cap (s : Subject) (N K H J : ℕ) :
    (nkHorizon s N K H J).cap = J * min K (N * (H + 1)) := by
  simp only [Horizon.cap, nkHorizon, maxB_nk]

abbrev Pin := Fin (999999 + 1)

def demo (s : Subject) := nkHorizon s 3 10 3 2

theorem demo_cap (s : Subject) : (demo s).cap = 20 := by
  rw [demo, nk_cap]
  decide

theorem demo_fraction : (20 : ℝ≥0∞) / 1000000 = 1 / 50000 := by
  rw [ENNReal.div_eq_div_iff (by norm_num) (by simp) (by norm_num) (by simp)]
  norm_num

/-- Two accounting intervals, each capped at ten releases, with the
computational deviation retained as a parameter. -/
theorem six_digit {s : Subject} {E : Experiments A V T Pin (demo s)}
    (acc : A10 E) (ideal : C5 E ε) (a : A) (ha : E.allowed a)
    (u : UniformGiven (n := 999999) (E.law a)) :
    E.risk a ≤ min 1 (1 / 50000 + ε) := by
  have hp := g5p_uniform acc ideal a ha u
  rw [demo_cap] at hp
  have he : ((20 : ℕ) : ℝ≥0∞) / ↑(999999 + 1 : ℕ) = 1 / 50000 := by
    simpa only [Nat.cast_ofNat, Nat.cast_add, Nat.cast_one, show (999999 : ℝ≥0∞) + 1 = 1000000 by norm_num] using demo_fraction
  rw [he] at hp
  exact hp.trans (min_le_min le_rfl (add_le_add_left (min_le_right _ _) _))

end R2PS.G5p
