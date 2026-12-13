-- Copyright (c) 2026 The SIROS Foundation
-- SPDX-License-Identifier: Apache-2.0
module

public import Mathlib.Algebra.Order.BigOperators.Group.Finset
public import Mathlib.Data.Finset.Lattice.Fold
public import Mathlib.Data.Fintype.Card

/-! Policy arithmetic for the fixed reopening and interval limits of G5p. -/

@[expose] public section

namespace R2PS.G5p

/-- Maximum budget over all allowed reopening counts, including zero. -/
def maxB (B : ℕ → ℕ) (H : ℕ) : ℕ :=
  (Finset.range (H + 1)).sup B

theorem le_maxB {B : ℕ → ℕ} {h H : ℕ} (hh : h ≤ H) : B h ≤ maxB B H :=
  Finset.le_sup (f := B) (Finset.mem_range.mpr (Nat.lt_succ_of_le hh))

def nk (N K h : ℕ) : ℕ := min K (N * (h + 1))

theorem maxB_nk (N K H : ℕ) : maxB (nk N K) H = min K (N * (H + 1)) := by
  apply le_antisymm
  · apply Finset.sup_le_iff.mpr
    intro h hh
    exact min_le_min le_rfl (Nat.mul_le_mul_left N
      (Nat.succ_le_succ (Nat.le_of_lt_succ (Finset.mem_range.mp hh))))
  · exact le_maxB (B := nk N K) (h := H) le_rfl

/-- Sum over at most J intervals by assigning zero charges to unused slots. -/
theorem interval_cap {B : ℕ → ℕ} {J H : ℕ} (charges reopen : Fin J → ℕ)
    (hc : ∀ i, charges i ≤ B (reopen i)) (hh : ∀ i, reopen i ≤ H) :
    (∑ i, charges i) ≤ J * maxB B H := by
  calc
    (∑ i, charges i) ≤ ∑ _i : Fin J, maxB B H :=
      Finset.sum_le_sum fun i _ => (hc i).trans (le_maxB (hh i))
    _ = J * maxB B H := by simp

/-- A decreasing schedule can attain its maximum before H. -/
theorem decreasing_example :
    maxB (fun h => 2 - h) 1 = 2 ∧ (2 - 1 : ℕ) < 2 := by
  refine ⟨le_antisymm ?_ (le_maxB (B := fun h => 2 - h) (h := 0) (by decide)), by decide⟩
  exact Finset.sup_le_iff.mpr fun _ _ => Nat.sub_le _ _

end R2PS.G5p
