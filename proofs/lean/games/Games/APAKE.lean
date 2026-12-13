/-
Copyright (c) 2026 The SIROS Foundation
SPDX-License-Identifier: Apache-2.0
-/
module

public import VCVio.CryptoFoundations.SymmEncAlg.INDCCA

/-! Ideal online part of aPAKE. No realization, offline phase or UC claim. -/
open OracleSpec OracleComp
open scoped ENNReal

@[expose] public section

namespace R2PS.APAKE

/-- A credential identifier includes its context and slot. -/
structure Scope where
  credential : ℕ
  generation : ℕ
  run : ℕ
  deriving DecidableEq

def next (s : Scope) : Scope := {s with generation := s.generation + 1}

/-- The selected run identifier stays with the credential on installation. -/
def candidate (s : Scope) (r : ℕ) : Scope := {next s with run := r}

inductive Call (W : Type) where
  | login (guess : W)
  | registration (guess : W)
  | exposeDB

inductive Reply (K : Type) where
  | miss
  | session (key : K)
  | registrationMatch
  | cutoff

/-- Private record of tests completed before exposure, newest first. -/
structure Ledger where
  tests : List (Scope × Bool) := []
  exposed : Bool := false

def charges (s : Scope) (t : Ledger) := (t.tests.map Prod.fst).count s

def hit (s : Scope) (t : Ledger) : Prop := (s, true) ∈ t.tests

variable {W K : Type} [DecidableEq W] (db : Scope → W) (active reg : Scope)

/-- One test, including misses and repeated trials, charged to the chosen scope. -/
def record (s : Scope) (w : W) (t : Ledger) : Ledger :=
  {t with tests := (s, decide (w = db s)) :: t.tests}

/-- After the first database exposure the prefix is frozen. -/
def step (t : Ledger) (c : Call W) : Ledger :=
  if t.exposed then t else
    match c with
    | .login w => record db active w t
    | .registration w => record db reg w t
    | .exposeDB => {t with exposed := true}

variable [SampleableType K]

/-- A successful login gives its participant a freshly sampled shared key.
A registration test reveals the match bit only. -/
def respond (t : Ledger) (c : Call W) : ProbComp (Reply K) :=
  if t.exposed then pure .cutoff else
    match c with
    | .login w => if w = db active then Reply.session <$> ($ᵗ K) else pure .miss
    | .registration w => pure (if w = db reg then .registrationMatch else .miss)
    | .exposeDB => pure .cutoff

abbrev Player (W K : Type) :=
  OracleComp (unifSpec + (Call W →ₒ Reply K)) Unit

def online : QueryImpl (Call W →ₒ Reply K) (StateT Ledger ProbComp) := fun c t => do
  let r ← respond db active reg t c
  return (r, step db active reg t c)

/-- The joint registration law is explicit. Distinct scopes need not have
statistically independent passwords. Only the player sees its query replies. -/
def game (setup : ProbComp (Scope → W)) (A : Player W K) : ProbComp Ledger := do
  let passwords ← setup
  let (_, t) ← (simulateQ (unifSpec.passthrough + online passwords active reg) A).run {}
  return t

noncomputable def success (setup : ProbComp (Scope → W)) (A : Player W K) : ℝ≥0∞ :=
  Pr{let t ← game active reg setup A}[hit active t]

theorem honest_key (t : Ledger) (h : t.exposed = false) :
    respond (K := K) db active reg t (.login (db active)) =
      Reply.session <$> ($ᵗ K) := by
  simp [respond, h]

theorem wrong_password (t : Ledger) (h : t.exposed = false) (w : W) (hw : w ≠ db active) :
    respond (K := K) db active reg t (.login w) = pure .miss := by
  simp [respond, h, hw]

theorem db_cutoff (t : Ledger) (c : Call W) :
    (online (K := K) db active reg c).run (step db active reg t .exposeDB) =
      pure (.cutoff, step db active reg t .exposeDB) := by
  unfold StateT.run online
  cases h : t.exposed <;> simp [respond, step, h]

theorem idle (setup : ProbComp (Scope → W)) :
    success active reg setup (pure (f := OracleComp _) () : Player W K) = 0 := by
  simp [success, game, hit, prEvent_norm]

/-- A single login through the actual oracle suffices when the password is known. -/
def oneLogin (w : W) : OracleComp (unifSpec + (Call W →ₒ Reply K)) Unit := do
  let _ ← ((unifSpec + (Call W →ₒ Reply K)).query (.inr (.login w)) :
    OracleComp (unifSpec + (Call W →ₒ Reply K)) (Reply K))
  return ()

theorem known_password :
    success active reg (pure db) (oneLogin (K := K) (db active)) = 1 := by
  simp [success, game, oneLogin, hit, prEvent_norm]
  unfold StateT.run online
  simp [respond, step, record, prEvent_norm]

theorem login_charge (t : Ledger) (h : t.exposed = false) (w : W) :
    charges active (step db active reg t (.login w)) = charges active t + 1 := by
  simp [charges, step, record, h]

theorem registration_charge (t : Ledger) (h : t.exposed = false) (w : W) :
    charges reg (step db active reg t (.registration w)) = charges reg t + 1 := by
  simp [charges, step, record, h]

theorem registration_hit (t : Ledger) (h : t.exposed = false) (w : W) :
    hit active (step db active reg t (.registration w)) ↔
      (active = reg ∧ w = db reg) ∨ hit active t := by
  simp [hit, step, record, h]

/-- Apply any sequence of registration trials, counting duplicates separately. -/
def registrations (t : Ledger) (ws : List W) : Ledger :=
  ws.foldl (fun u w => step db active reg u (.registration w)) t

theorem separated_of_ne (hn : reg ≠ active) (ws : List W) (t : Ledger) :
    charges active (registrations db active reg t ws) = charges active t ∧
    (hit active (registrations db active reg t ws) ↔ hit active t) := by
  induction ws generalizing t with
  | nil => simp [registrations]
  | cons w ws ih =>
    let u := step db active reg t (.registration w)
    change charges active (registrations db active reg u ws) = _ ∧
      (hit active (registrations db active reg u ws) ↔ _)
    rw [(ih u).1, (ih u).2]
    cases h : t.exposed <;>
      simp [u, step, record, charges, hit, h, hn, Ne.symm hn]

theorem separated (ws : List W) (t : Ledger) :
    charges active (registrations db active (next active) t ws) = charges active t ∧
    (hit active (registrations db active (next active) t ws) ↔ hit active t) := by
  apply separated_of_ne
  intro he
  exact Nat.succ_ne_self _ (congrArg Scope.generation he)

theorem other_run (r r' : ℕ) (hne : r' ≠ r) (ws : List W) (t : Ledger) :
    let s := candidate active r
    let u := registrations db s (candidate active r') t ws
    charges s u = charges s t ∧ (hit s u ↔ hit s t) := by
  exact separated_of_ne db _ _ (fun he => hne (congrArg Scope.run he)) ws t

/-- Registration calls for the same next generation, in chronological order.
Installation selects a scope in the existing ledger, without resetting it. -/
def interleaved (t : Ledger) (xs : List (ℕ × W)) : Ledger :=
  xs.foldl (fun u x => step db active (candidate active x.1) u (.registration x.2)) t

/-- Before exposure, installing run r adds exactly its own trials to its prior
record. Starting from the empty ledger, only r's guesses can cause a hit. -/
theorem installed_run (r : ℕ) (xs : List (ℕ × W)) (t : Ledger) (h : t.exposed = false) :
    let s := candidate active r
    let u := interleaved db active t xs
    charges s u = charges s t + (xs.map Prod.fst).count r ∧
      (hit s u ↔ hit s t ∨ (r, db s) ∈ xs) := by
  induction xs generalizing t with
  | nil => simp [interleaved]
  | cons x xs ih =>
    obtain ⟨j, w⟩ := x
    let u := step db active (candidate active j) t (.registration w)
    have hu : u.exposed = false := by simp [u, step, record, h]
    specialize ih u hu
    dsimp only [interleaved, List.foldl] at ih ⊢
    rw [ih.1, ih.2]
    by_cases hj : j = r
    · subst j
      simp [u, step, record, charges, hit, h, or_assoc, or_left_comm, eq_comm]
      omega
    · have ne : candidate active j ≠ candidate active r :=
        fun he => hj (congrArg Scope.run he)
      simp [u, step, record, charges, hit, h, ne, Ne.symm ne, hj, Ne.symm hj]

theorem shared (ws : List W) (t : Ledger) (h : t.exposed = false) :
    charges active (registrations db active active t ws) = charges active t + ws.length := by
  induction ws generalizing t with
  | nil => simp [registrations]
  | cons w ws ih =>
    let u := step db active active t (.registration w)
    change charges active (registrations db active active u ws) = _
    have hu : u.exposed = false := by simp [u, step, record, h]
    rw [ih u hu, registration_charge db active active t h w, List.length_cons]
    omega

end R2PS.APAKE
