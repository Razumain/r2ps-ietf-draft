/-
Copyright (c) 2026 The SIROS Foundation
SPDX-License-Identifier: Apache-2.0
-/
module

public import G5p.Policy
public import G5p.Mass

/-! LN-G interfaces. No aPAKE implementation or OPAQUE reduction is assumed proved. -/
@[expose] public section
open OracleComp OracleSpec
open scoped ENNReal

namespace R2PS.G5p

/-- One installed scope. Each natural number represents a typed opaque identifier. -/
structure Subject where
  context : ℕ
  slot : ℕ
  credential : ℕ
  generation : ℕ

/-- W4.9 variant b. The generation forms part of the credential namespace.
Cryptographic independence of the corresponding keys is still a C5 obligation. -/
def Subject.identifier (s : Subject) (g : ℕ) := (s.context, s.slot, s.credential, g)

theorem replacement_separate (s : Subject) :
    s.identifier (s.generation + 1) ≠ s.identifier s.generation := by
  simp [Subject.identifier]

/-- Chosen before observing a run. Pad unused accounting intervals with empty rows. -/
structure Horizon where
  subject : Subject
  B : ℕ → ℕ
  J : ℕ
  H : ℕ

def Horizon.cap (h : Horizon) := h.J * maxB h.B h.H

/-- One release index per distinct (charge, output) pair, attributed to the
charging interval. Retransmissions have the same index. Each index can cover
one point. Different indices may cover the same point. -/
structure Row (α : Type) where
  reopen : ℕ
  charges : ℕ
  releases : ℕ
  chargeOf : Fin releases → Fin charges
  point : Fin releases → α

/-- A10 translation obligation, for every interval including the unfinished one.
The first two fields are the content needed from ACL2 oa-g5o-at. The cutoff
is an additional experiment restriction, not a conclusion of that book. -/
structure Accounted {α : Type} (h : Horizon) (r : Fin h.J → Row α) : Prop where
  injective : ∀ i, Function.Injective (r i).chargeOf
  budget : ∀ i, (r i).charges ≤ h.B (r i).reopen
  cutoff : ∀ i, (r i).reopen ≤ h.H

variable {α V T A : Type}

/-- Set of covered points for a fixed transcript, with overlaps removed. -/
noncomputable def covered {J : ℕ} (r : Fin J → Row α) : Finset α := by
  classical
  exact Finset.univ.biUnion fun i => Finset.univ.image (r i).point

theorem mem_covered {J : ℕ} (r : Fin J → Row α) (i : Fin J) (j : Fin (r i).releases) :
    (r i).point j ∈ covered r := by
  classical
  exact Finset.mem_biUnion.mpr ⟨i, Finset.mem_univ _, Finset.mem_image_of_mem _
    (Finset.mem_univ j)⟩

theorem covered_card {h : Horizon} {r : Fin h.J → Row α} (e : Accounted h r) :
    (covered r).card ≤ h.cap := by
  classical
  unfold covered
  refine Finset.card_biUnion_le.trans ?_
  refine le_trans ?_ (interval_cap (B := h.B) (H := h.H)
    (fun i => (r i).charges) (fun i => (r i).reopen) e.budget e.cutoff)
  refine Finset.sum_le_sum fun i _ => Finset.card_image_le.trans ?_
  simpa using Fintype.card_le_of_injective (r i).chargeOf (e.injective i)

/-- Initial view and conditional factor law. All earlier information belongs here. -/
structure FactorLaw (V α : Type) where
  view : ProbComp V
  givenView : V → ProbComp α

/-- A uniform upper bound on the conditional single-point masses. -/
structure PointBound (D : FactorLaw V α) (μ : ℝ≥0∞) : Prop where
  bound : ∀ v a, Pr{let x ← D.givenView v}[x = a] ≤ μ

/-- An abstract resource-bounded participant. The predicate specifies the
resource class, including the scope of the supplied reduction. -/
structure Experiments (A V T α : Type) (h : Horizon) where
  allowed : A → Prop
  law : A → FactorLaw V α
  real : A → ProbComp Bool
  /-- Conditional on the initial view, this draws the ideal transcript
  up to the cutoff on the path with no prior unauthorized success.
  No hidden factor is supplied to this draw. -/
  tape : A → V → ProbComp T
  rows : A → V → T → Fin h.J → Row α
  /-- First unauthorized factor completion, irrespective of later admission. -/
  win : A → V → T → α → Prop

variable {h : Horizon} (E : Experiments A V T α h)

/-- The counterfactual path and hidden factor are conditionally independent.
This representation of the stopped experiment is a C5 obligation. -/
def Experiments.conditional (a : A) (v : V) : ProbComp (V × T × α) :=
  E.tape a v >>= fun t => (fun x => (v, t, x)) <$> (E.law a).givenView v

def Experiments.ideal (a : A) : ProbComp (V × T × α) :=
  (E.law a).view >>= E.conditional a

def Experiments.success (a : A) (z : V × T × α) : Prop :=
  E.win a z.1 z.2.1 z.2.2

noncomputable def Experiments.risk (a : A) : ℝ≥0∞ :=
  Pr{let ok ← E.real a}[ok = true]

/-- The accounting link only concerns reachable tapes. In particular it must
apply to the ideal continuation used for the stopped-path coupling. -/
structure A10 : Prop where
  rows_ok : ∀ a, E.allowed a → ∀ v t, t ∈ support (E.tape a v) →
    Accounted h (E.rows a v t)

/-- The real-to-ideal loss includes all deviations (including establishment,
independence of generation-specific registration and other interfaces).
The second clause is pointwise coverage, not a probability inequality. -/
structure C5 (ε : ℝ≥0∞) : Prop where
  reduction : ∀ a, E.allowed a →
    E.risk a ≤ Pr{let z ← E.ideal a}[E.success a z] + ε
  coverage : ∀ a, E.allowed a → ∀ v t, t ∈ support (E.tape a v) →
    ∀ x, E.win a v t x → ∃ i, ∃ j, (E.rows a v t i).point j = x

end R2PS.G5p
