/-
Copyright (c) 2026 The SIROS Foundation
SPDX-License-Identifier: Apache-2.0
-/
module

public import G5p.Numeric
import Mathlib.Tactic.NormNum

/-! A nonempty ideal instance attaining the numerical bound. Its twenty
distinct atoms are an arbitrary embedding, with no concrete values chosen. -/
@[expose] public section
open OracleComp OracleSpec
open scoped ENNReal

namespace R2PS.G5p.Witness

abbrev Index := Fin 2 × Fin 10

theorem labels_exist : Nonempty (Index ↪ Pin) := by
  apply Function.Embedding.nonempty_of_card_le
  rw [Fintype.card_prod, Fintype.card_fin, Fintype.card_fin, Fintype.card_fin]
  decide

noncomputable def labels : Index ↪ Pin := Classical.choice labels_exist

noncomputable def atoms : Finset Pin := Finset.univ.image labels

theorem atoms_card : atoms.card = 20 := by
  rw [atoms, Finset.card_image_of_injective _ labels.injective, Finset.card_univ,
    Fintype.card_prod, Fintype.card_fin, Fintype.card_fin]

noncomputable def row (i : Fin 2) : Row Pin where
  charges := 10
  releases := 10
  reopen := 3
  chargeOf := id
  point := fun j => labels (i, j)

/-- An exact ideal comparison with no computational deviation. -/
noncomputable def model (s : Subject) : Experiments Unit Unit Unit Pin (demo s) where
  allowed := fun _ => True
  law := fun _ => ⟨pure (), fun _ => $ᵗ Pin⟩
  tape := fun _ _ => pure ()
  rows := fun _ _ _ => row
  win := fun _ _ _ x => x ∈ atoms
  real := fun _ => (fun x => decide (x ∈ atoms)) <$> ($ᵗ Pin : ProbComp Pin)

theorem bridge (s : Subject) : A10 (model s) := by
  constructor
  intro _ _ _ _ _
  constructor
  · intro _
    exact Function.injective_id
  · intro _
    change 10 ≤ nk 3 10 3
    decide
  · intro _
    exact le_rfl

theorem law (s : Subject) :
    UniformGiven (n := 999999) ((model s).law ()) := ⟨fun _ => rfl⟩

theorem risk_eq (s : Subject) :
    (model s).risk () = Pr{let x ← $ᵗ Pin}[x ∈ atoms] := by
  unfold Experiments.risk model
  rw [prEvent_map]
  exact prEvent_congr _ _ _ fun _ => decide_eq_true_iff

theorem reduction (s : Subject) : C5 (model s) 0 := by
  constructor
  · intro a _
    cases a
    rw [risk_eq, add_zero]
    simp only [Experiments.ideal, Experiments.conditional, model, pure_bind,
      prEvent_map, Experiments.success, le_refl]
  · intro _ _ _ _ _ x hx
    obtain ⟨⟨i, j⟩, _, he⟩ := Finset.mem_image.mp (show x ∈ atoms from hx)
    exact ⟨i, j, he⟩

/-- Apply the general theorem to the explicit contract witness. -/
theorem numeric_bound (s : Subject) : (model s).risk () ≤ 1 / 50000 := by
  have h := six_digit (bridge s) (reduction s) () trivial (law s)
  rw [add_zero] at h
  exact h.trans (min_le_right _ _)

/-- The chosen ideal instance has positive probability and attains the cap. -/
theorem attained (s : Subject) : (model s).risk () = 1 / 50000 := by
  rw [risk_eq, SampleableType.prEvent_uniformSample, Finset.filter_mem_eq_inter,
    Finset.univ_inter, atoms_card, Fintype.card_fin]
  simpa only [Nat.cast_ofNat, Nat.cast_add, Nat.cast_one,
    show (999999 : ℝ≥0∞) + 1 = 1000000 by norm_num] using demo_fraction

theorem positive (s : Subject) : 0 < (model s).risk () := by
  rw [attained]
  exact ENNReal.div_pos one_ne_zero (by simp)

end R2PS.G5p.Witness
