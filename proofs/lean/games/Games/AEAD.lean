/-
Copyright (c) 2026 The SIROS Foundation
SPDX-License-Identifier: Apache-2.0
-/
module

public import VCVio.CryptoFoundations.SymmEncAlg.INDCCA

/-! Single-key, nonce-respecting AEAD for compact JWE. See REUSE.md for conventions. -/
open OracleSpec OracleComp
open scoped ENNReal

@[expose] public section

namespace R2PS.AEAD

abbrev Bytes := List UInt8
abbrev Packet (N C : Type) := N × Bytes × C

/-- Valid input domains. The ciphertext includes the authentication tag.
The AD is the exact ASCII protected segment. -/
structure Scheme (K N C : Type) where
  keygen : ProbComp K
  enc : K → N → Bytes → Bytes → C
  dec : K → N → Bytes → C → Option Bytes

variable {K N C : Type} (S : Scheme K N C)

def Correct : Prop :=
  ∀ k n ad m, S.dec k n ad (S.enc k n ad m) = some m

theorem honest_accepts (h : Correct S) (k : K) (n : N) (ad m : Bytes) :
    (S.dec k n ad (S.enc k n ad m)).isSome = true := by
  rw [h k n ad m]
  rfl

variable [DecidableEq N]

abbrev LR (N : Type) := N × Bytes × Bytes × Bytes
abbrev Distinguisher (N C : Type) :=
  OracleComp (unifSpec + (LR N →ₒ Option C)) Bool

def PrivacyBound (A : Distinguisher N C) (q : ℕ) : Prop :=
  IsQueryBoundP A (· matches .inr _) q

/-- Only successful queries consume a nonce. The same AD and nonce apply to both sides. -/
def challenge (k : K) (b : Bool) :
    QueryImpl (LR N →ₒ Option C) (StateT (List N) ProbComp) := fun q => do
  let (n, ad, msgs) := q
  if n ∈ (← get) then return none
  let reply ← (LeftOrRight.oracle (fun m => pure (S.enc k n ad m))
    List.length b msgs : ProbComp (Option C))
  if reply.isSome then modify (n :: ·)
  return reply

def indCPA (A : Distinguisher N C) (b : Bool) : ProbComp Bool := do
  let k ← S.keygen
  (simulateQ (unifSpec.passthrough + challenge S k b) A).run' []

noncomputable def privacyAdv (A : Distinguisher N C) : ℝ≥0∞ :=
  𝒟[indCPA S A true].boolDist 𝒟[indCPA S A false]

theorem constant_adv (b : Bool) :
    privacyAdv S (pure (f := OracleComp _) b) = 0 := by
  simp [privacyAdv, indCPA, MeasureTheory.Measure.boolDist_self]

theorem repeat_rejected (k : K) (b : Bool) (n : N) (ad l r : Bytes)
    (used : List N) (h : n ∈ used) :
    (challenge S k b (n, ad, l, r)).run used = pure (none, used) := by
  simp [challenge, h]

theorem length_rejected (k : K) (b : Bool) (n : N) (ad l r : Bytes)
    (h : l.length ≠ r.length) :
    (challenge S k b (n, ad, l, r)).run [] = pure (none, []) := by
  simp [challenge, LeftOrRight.oracle, h]

theorem fresh_reply (k : K) (b : Bool) (n : N) (ad l r : Bytes)
    (used : List N) (hn : n ∉ used) (h : l.length = r.length) :
    (challenge S k b (n, ad, l, r)).run used =
      pure (some (S.enc k n ad (if b then r else l)), n :: used) := by
  simp [challenge, LeftOrRight.oracle, hn, h]

/-- Successful encryption replies and successful verifications, newest first. -/
abbrev History (N C : Type) := List (Packet N C ⊕ Packet N C)

def issued (t : History N C) : List (Packet N C) := t.filterMap Sum.getLeft?

/-- A verification may refer only to a packet already issued at that instant. -/
def NoAEADForgery : History N C → Prop
  | [] => True
  | .inl _ :: t => NoAEADForgery t
  | .inr p :: t => p ∈ issued t ∧ NoAEADForgery t

abbrev Request (N : Type) := N × Bytes × Bytes
abbrev Forger (N C : Type) :=
  OracleComp (unifSpec + (Request N →ₒ Option C) + (Packet N C →ₒ Bool)) Unit

/-- Both directions share these per-key budgets. Rejected calls count as well. -/
def IntegrityBound (A : Forger N C) (qEnc qVerify : ℕ) : Prop :=
  IsQueryBoundP A (· matches .inl (.inr _)) qEnc ∧
  IsQueryBoundP A (· matches .inr _) qVerify

def encrypt (k : K) :
    QueryImpl (Request N →ₒ Option C) (StateT (History N C) ProbComp) := fun q => do
  let (n, ad, m) := q
  if n ∈ (issued (← get)).map Prod.fst then return none
  let c := S.enc k n ad m
  modify (.inl (n, ad, c) :: ·)
  return some c

def verify (k : K) :
    QueryImpl (Packet N C →ₒ Bool) (StateT (History N C) ProbComp) := fun p => do
  let ok := (S.dec k p.1 p.2.1 p.2.2).isSome
  if ok then modify (.inr p :: ·)
  return ok

def intCTXT (A : Forger N C) : ProbComp (History N C) := do
  let k ← S.keygen
  let (_, t) ← (simulateQ (unifSpec.passthrough + encrypt S k + verify S k) A).run []
  return t

noncomputable def integrityAdv (A : Forger N C) : ℝ≥0∞ :=
  Pr{let t ← intCTXT S A}[¬ NoAEADForgery t]

theorem repeat_encrypt_rejected (k : K) (n : N) (ad ad' m : Bytes)
    (c : C) (t : History N C) :
    (encrypt S k (n, ad', m)).run (.inl (n, ad, c) :: t) =
      pure (none, .inl (n, ad, c) :: t) := by
  simp [encrypt, issued]

omit [DecidableEq N] in
theorem verify_records_success (k : K) (n : N) (ad m : Bytes)
    (c : C) (t : History N C) (h : S.dec k n ad c = some m) :
    (verify S k (n, ad, c)).run t = pure (true, .inr (n, ad, c) :: t) := by
  simp [verify, h]

section
omit [DecidableEq N]

theorem copy_safe (p : Packet N C) (t : History N C) :
    NoAEADForgery (.inr p :: .inl p :: t) ↔ NoAEADForgery t := by
  simp [NoAEADForgery, issued]

theorem accepted_fresh (p : Packet N C) (t : History N C) (h : p ∉ issued t) :
    ¬ NoAEADForgery (.inr p :: t) := fun hg => h hg.1

theorem later_issue_cannot_repair (p : Packet N C) (t : History N C)
    (h : ¬ NoAEADForgery t) : ¬ NoAEADForgery (.inl p :: t) := h

theorem changed_ad (n : N) (ad ad' : Bytes) (c : C) (h : ad' ≠ ad) :
    ¬ NoAEADForgery [.inr (n, ad', c), .inl (n, ad, c)] := by
  simp [NoAEADForgery, issued, h]

end

theorem idle_integrity : integrityAdv S (pure (f := OracleComp _) ()) = 0 := by
  simp [integrityAdv, intCTXT, NoAEADForgery, prEvent_norm]

/-- Conditional bridge for a protocol projection coupled to this game.
The reduction must supply the law and the implication for the specific trace semantics. -/
theorem failure_le_integrity {T : Type} (run : ProbComp T) (good : T → Prop)
    (view : T → History N C) (A : Forger N C)
    (law : ∀ E : History N C → Prop,
      Pr{let x ← run}[E (view x)] = Pr{let t ← intCTXT S A}[E t])
    (transfer : ∀ x, NoAEADForgery (view x) → good x) :
    Pr{let x ← run}[¬ good x] ≤ integrityAdv S A := by
  refine le_trans (prEvent_mono run _ (fun x => ¬ NoAEADForgery (view x))
    fun x hx h => hx (transfer x h)) ?_
  exact (law (fun t => ¬ NoAEADForgery t)).le

end R2PS.AEAD
