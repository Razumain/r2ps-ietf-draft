/-
Copyright (c) 2026 The SIROS Foundation
SPDX-License-Identifier: Apache-2.0
-/
module

public import G5p.Contracts

/-! G5p for one subject and fixed horizon. -/
@[expose] public section
open OracleComp OracleSpec
open scoped ENNReal

namespace R2PS.G5p
variable {α V T A : Type} {h : Horizon} {ε μ : ℝ≥0∞}
variable {E : Experiments A V T α h}

noncomputable def expectedMass (D : FactorLaw V α) (q : ℕ) : ℝ≥0∞ :=
  average D.view fun v => mass (D.givenView v) q

theorem conditional_le_mass (acc : A10 E) (ideal : C5 E ε)
    (a : A) (ha : E.allowed a) (v : V) :
    Pr{let z ← E.conditional a v}[E.success a z] ≤ mass ((E.law a).givenView v) h.cap := by
  unfold Experiments.conditional
  refine prEvent_bind_le_of_forall_le_of_support _ _ _ fun t ht => ?_
  rw [prEvent_map]
  refine le_trans ?_ (event_le_mass _ _ (covered_card (acc.rows_ok a ha v t ht)))
  apply prEvent_mono
  intro x hx
  obtain ⟨i, j, heq⟩ := ideal.coverage a ha v t ht x hx
  exact heq ▸ mem_covered (E.rows a v t) i j

theorem ideal_le_expected (acc : A10 E) (ideal : C5 E ε)
    (a : A) (ha : E.allowed a) :
    Pr{let z ← E.ideal a}[E.success a z] ≤ expectedMass (E.law a) h.cap := by
  unfold Experiments.ideal
  rw [prEvent_bind_eq_tsum]
  exact average_mono (E.law a).view (conditional_le_mass acc ideal a ha)

/-- GOALS bb150a6 lines 763–765. Average top-q conditional mass before
adding the single horizon-wide computational deviation. -/
theorem g5p (acc : A10 E) (ideal : C5 E ε) (a : A) (ha : E.allowed a) :
    E.risk a ≤ min 1 (expectedMass (E.law a) h.cap + ε) := by
  refine le_min (prEvent_le_one _) ((ideal.reduction a ha).trans ?_)
  exact add_le_add_left (ideal_le_expected acc ideal a ha) _

theorem expectedMass_le_mul {D : FactorLaw V α} (pb : PointBound D μ) (q : ℕ) :
    expectedMass D q ≤ q * μ := by
  apply le_trans _ (average_const D.view ((q : ℝ≥0∞) * μ)).le
  exact average_mono D.view fun v => mass_le_mul _ q (pb.bound v)

/-- Single-point corollary. No independence across intervals is assumed. -/
theorem g5p_point (acc : A10 E) (ideal : C5 E ε) (a : A) (ha : E.allowed a)
    (pb : PointBound (E.law a) μ) :
    E.risk a ≤ min 1 ((h.J : ℝ≥0∞) * maxB h.B h.H * μ + ε) := by
  refine le_trans (g5p acc ideal a ha) (min_le_min le_rfl ?_)
  have hmass := expectedMass_le_mul pb h.cap
  simp only [Horizon.cap, Nat.cast_mul] at hmass
  exact add_le_add_left hmass _

end R2PS.G5p
