/-
Copyright (c) 2026 The SIROS Foundation
SPDX-License-Identifier: Apache-2.0
-/
module

public import Mathlib.Algebra.Field.ZMod
public import VCVio.CryptoFoundations.HardnessAssumptions.DiffieHellman
public import VCVio.OracleComp.SimSemantics.Append.Core

/-! Gap-CDH with a fixed generator and unrestricted adaptive DDH triples. -/
open OracleSpec OracleComp
open scoped ENNReal

@[expose] public section

namespace R2PS.GapCDH

variable {p : ℕ} [Fact p.Prime] {G : Type} [AddCommGroup G] [Module (ZMod p) G]

/-- Every group element has a unique exponent modulo the prime p. -/
structure Generator (p : ℕ) [Fact p.Prime] (G : Type) [AddCommGroup G] [Module (ZMod p) G] where
  g : G
  bij : Function.Bijective (fun a : ZMod p => a • g)

variable (P : Generator p G)

abbrev DDH (G : Type) := G × G × G →ₒ Bool
abbrev Adversary (G : Type) := G → G → G → OracleComp (unifSpec + DDH G) G

def QueryBound (A : Adversary G) (q : ℕ) : Prop :=
  ∀ g x y, IsQueryBoundP (A g x y) (· matches .inr _) q

/-- The ideal decision predicate has no computational cost claim. -/
def Related (x y z : G) : Prop :=
  ∃ a b : ZMod p, x = a • P.g ∧ y = b • P.g ∧ z = (a * b) • P.g

noncomputable def ddhOracle : QueryImpl (DDH G) ProbComp := by
  classical
  exact fun q => pure (decide (Related P q.1 q.2.1 q.2.2))

theorem related_iff (a b : ZMod p) (z : G) :
    Related P (a • P.g) (b • P.g) z ↔ z = (a * b) • P.g := by
  constructor
  · rintro ⟨x, y, hx, hy, hz⟩
    rw [P.bij.injective hx, P.bij.injective hy]
    exact hz
  · exact fun hz => ⟨a, b, rfl, rfl, hz⟩

variable [DecidableEq G]

theorem ddh_answer (a b : ZMod p) (z : G) :
    ddhOracle P (a • P.g, b • P.g, z) = pure (decide (z = (a * b) • P.g)) := by
  classical
  simp [ddhOracle, related_iff]

/-- Only the challenger runs the ideal decision procedure. -/
noncomputable def run (A : Adversary G) : DiffieHellman.CDHAdversary (ZMod p) G :=
  fun g x y => simulateQ (HasQuery.toQueryImpl (spec := unifSpec) (m := ProbComp) +
    ddhOracle P) (A g x y)

/-- Both exponents are uniform on the full field, including zero, as in VCVio. -/
noncomputable def game (A : Adversary G) : ProbComp Bool :=
  DiffieHellman.cdhExperiment P.g (run P A)

noncomputable def advantage (A : Adversary G) : ℝ≥0∞ :=
  𝒟[game P A] {true}

def ignoreDDH (B : DiffieHellman.CDHAdversary (ZMod p) G) : Adversary G :=
  fun g x y => liftM (B g x y)

theorem without_ddh (B : DiffieHellman.CDHAdversary (ZMod p) G) :
    game P (ignoreDDH B) = DiffieHellman.cdhExperiment P.g B := by
  simp [game, DiffieHellman.cdhExperiment, run, ignoreDDH,
    QueryImpl.simulateQ_add_liftM_left, QueryImpl.simulateQ_toQueryImpl]

/-- A random scalar multiple, independent of both shares. -/
def guess (p : ℕ) [Fact p.Prime] [Module (ZMod p) G] :
    DiffieHellman.CDHAdversary (ZMod p) G :=
  fun g _ _ => do
    let c ← $ᵗ (ZMod p)
    return c • g

theorem guess_success :
    advantage P (ignoreDDH (guess p)) = (p : ℝ≥0∞)⁻¹ := by
  rw [advantage, without_ddh, ← prEvent_eq_evalDist_singleton _ true]
  unfold DiffieHellman.cdhExperiment guess
  refine prEvent_bind_eq_of_forall_eq _ (prEvent_true_eq_one _) _ _ fun a => ?_
  refine prEvent_bind_eq_of_forall_eq _ (prEvent_true_eq_one _) _ _ fun b => ?_
  simp only [prEvent_norm, decide_eq_true_eq]
  rw [prEvent_congr _ _ (· = a * b) fun c => ⟨fun h => P.bij.injective h, fun h => h ▸ rfl⟩]
  simpa only [ZMod.card] using SampleableType.prEvent_uniformSample_eq_singleton (a * b)

end R2PS.GapCDH
