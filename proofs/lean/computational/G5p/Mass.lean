/-
Copyright (c) 2026 The SIROS Foundation
SPDX-License-Identifier: Apache-2.0
-/
module

public import VCVio.OracleComp.EvalDist.Sum
public import VCVio.OracleComp.ProbComp.Basic
public import VCVio.EvalDist.ProbabilityBounds

/-! Conditional factor mass for the G5p horizon in GOALS bb150a6. -/
open OracleComp OracleSpec
open scoped ENNReal

@[expose] public section

namespace R2PS.G5p
variable {α : Type}

/-- The greatest mass of at most q distinct atoms, including the empty set. -/
noncomputable def mass (D : ProbComp α) (q : ℕ) : ℝ≥0∞ :=
  ⨆ (s : Finset α) (_ : s.card ≤ q), Pr{let x ← D}[x ∈ s]

theorem event_le_mass (D : ProbComp α) (s : Finset α) {q : ℕ} (h : s.card ≤ q) :
    Pr{let x ← D}[x ∈ s] ≤ mass D q :=
  le_iSup_of_le s (le_iSup_of_le h le_rfl)

theorem mass_le_one (D : ProbComp α) (q : ℕ) : mass D q ≤ 1 := by
  refine iSup_le fun s => iSup_le fun _ => ?_
  exact prEvent_le_one _

theorem mass_le_mul (D : ProbComp α) (q : ℕ) {μ : ℝ≥0∞}
    (h : ∀ a, Pr{let x ← D}[x = a] ≤ μ) :
    mass D q ≤ q * μ := by
  classical
  refine iSup_le fun s => iSup_le fun hs => ?_
  have hu := prEvent_exists_finset_le_card_mul s D (fun a x => x = a)
    (ε := μ) (fun a _ => h a)
  have he : Pr{let x ← D}[x ∈ s] ≤ s.card * μ := by
    refine le_trans (le_of_eq ?_) hu
    exact prEvent_congr _ _ _ fun x => ⟨fun hx => ⟨x, hx, rfl⟩,
      fun ⟨i, hi, hxi⟩ => hxi.symm ▸ hi⟩
  refine he.trans ?_
  gcongr

/-- The variational top-q formula in GOALS. A set counts a point only once. -/
theorem mass_eq_top_sum (D : ProbComp α) (q : ℕ) :
    mass D q = ⨆ (s : Finset α) (_ : s.card ≤ q),
      ∑ a ∈ s, Pr{let x ← D}[x = a] := by
  classical
  unfold mass
  refine iSup_congr fun s => iSup_congr fun _ => ?_
  rw [prEvent_eq_tsum_ite, tsum_eq_sum (s := s) (fun a ha => ite_eq_right ha)]
  exact Finset.sum_congr rfl fun _ ha => ite_eq_left ha

/-- VCVio computations have finite reachable support, so the supremum
is attained even if the ambient type has infinitely many elements. -/
theorem mass_attained (D : ProbComp α) (q : ℕ) :
    ∃ s : Finset α, s.card ≤ q ∧ mass D q = Pr{let x ← D}[x ∈ s] := by
  classical
  let U := (support_finite D).toFinset
  let choices := U.powerset.filter fun s => s.card ≤ q
  have hn : choices.Nonempty := ⟨∅, by simp [choices]⟩
  obtain ⟨s, hs, hmax⟩ := choices.exists_max_image (fun s => Pr{let x ← D}[x ∈ s]) hn
  have hq := (Finset.mem_filter.mp hs).2
  refine ⟨s, hq, le_antisymm ?_ (event_le_mass D s hq)⟩
  refine iSup_le fun t => iSup_le fun ht => ?_
  have hi : t ∩ U ∈ choices := Finset.mem_filter.mpr
    ⟨Finset.mem_powerset.mpr Finset.inter_subset_right,
     (Finset.card_le_card Finset.inter_subset_left).trans ht⟩
  refine le_trans ?_ (hmax _ hi)
  apply prEvent_mono_of_support
  exact fun x hx hxt => Finset.mem_inter.mpr ⟨hxt, (support_finite D).mem_toFinset.mpr hx⟩

/-- Average a conditional bound over the initial view, before any charges. -/
noncomputable def average (V : ProbComp α) (f : α → ℝ≥0∞) : ℝ≥0∞ :=
  ∑' v, Pr{let w ← V}[w = v] * f v

theorem average_const (V : ProbComp α) (c : ℝ≥0∞) :
    average V (fun _ => c) = c := by
  unfold average
  rw [ENNReal.tsum_mul_right, tsum_prEvent_eq_one, one_mul]

theorem average_mono (V : ProbComp α) {f g : α → ℝ≥0∞} (h : ∀ a, f a ≤ g a) :
    average V f ≤ average V g :=
  tsum_le_tsum fun a => mul_le_mul_right (h a) _

end R2PS.G5p
