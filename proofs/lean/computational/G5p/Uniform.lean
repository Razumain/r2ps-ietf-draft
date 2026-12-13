/-
Copyright (c) 2026 The SIROS Foundation
SPDX-License-Identifier: Apache-2.0
-/
module

public import G5p.Mass
public import VCVio.OracleComp.Constructions.SampleableType.Measure

/-! Exact uniform probabilities for the G5p mass bound. -/

public section

open scoped ENNReal

namespace R2PS.G5p

/-- Each point in a nonempty uniform space has the reciprocal cardinality mass. -/
theorem uniform_point (n : ℕ) (x : Fin (n + 1)) :
    Pr{let y ← $ᵗ (Fin (n + 1))}[y = x] = (↑(n + 1 : ℕ) : ℝ≥0∞)⁻¹ := by
  rw [SampleableType.prEvent_uniformSample_eq_singleton, Fintype.card_fin]

/-- A set of size `min q (n + 1)` attains the largest mass allowed by the budget. -/
theorem mass_uniform (n q : ℕ) :
    mass ($ᵗ (Fin (n + 1)) : ProbComp (Fin (n + 1))) q =
      min 1 ((q : ℝ≥0∞) / ↑(n + 1 : ℕ)) := by
  have count (s : Finset (Fin (n + 1))) :
      Pr{let x ← $ᵗ (Fin (n + 1))}[x ∈ s] = (s.card : ℝ≥0∞) / ↑(n + 1 : ℕ) := by
    rw [SampleableType.prEvent_uniformSample, Finset.filter_mem_eq_inter,
        Finset.univ_inter, Fintype.card_fin]
  apply le_antisymm
  · refine le_min (mass_le_one _ _) ?_
    rw [div_eq_mul_inv]
    exact mass_le_mul _ _ (fun x => (uniform_point n x).le)
  · have hsize : min q (n + 1) ≤ (Finset.univ : Finset (Fin (n + 1))).card := by
      rw [Finset.card_univ, Fintype.card_fin]
      exact min_le_right _ _
    obtain ⟨s, _, hs⟩ := Finset.exists_subset_card_eq hsize
    refine le_trans ?_ (event_le_mass _ s (hs.le.trans (min_le_left _ _)))
    rw [count, hs]
    rcases le_total q (n + 1) with h | h
    · rw [min_eq_left h]
      exact min_le_right _ _
    · rw [min_eq_right h, ENNReal.div_self (by simp) (by simp)]
      exact min_le_left _ _

end R2PS.G5p
