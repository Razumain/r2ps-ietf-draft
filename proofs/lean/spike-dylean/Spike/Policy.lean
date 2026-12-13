import Std

/-!
# V1 slice only. Single-slot OPAQUE accounting interface

This projection follows ACL2 pkg9 at b26f0d5 and GOALS at a1137cc.
The caller supplies events for one slot and generation in atomic commit order.
The checked bit represents current protocol checks, including administrator
authorization on an unlock. It is an input premise, not a verification
algorithm. Replacement ends the enclosing generation trace.
-/

namespace Spike

inductive PolicyKind where
  | evaluate | release | success | fail | cancel | expire
  | reopenAdmin | reopenAuto | register | install
  deriving DecidableEq, Repr, Inhabited

structure PolicyEvent where
  kind : PolicyKind
  epoch : Nat
  run : Nat
  checked : Bool
  deriving DecidableEq, Repr, Inhabited

def PolicyEvent.reopen (e : PolicyEvent) : Bool :=
  e.kind == .reopenAdmin || e.kind == .reopenAuto

/-- Only the private data are selected by the policy. The other fields are
    the shared projection of the protocol's atomic accounting transitions. -/
structure Account (α : Type) where
  interval : Nat
  h : Nat
  charged : Nat
  unreleased : Nat
  data : α
  deriving DecidableEq, Repr

def Account.start {α : Type} (data : α) : Account α := ⟨0, 0, 0, 0, data⟩

def Account.Shape {α : Type} (s : Account α) : Prop := s.unreleased ≤ s.charged

/-- PI-2 and PI-3. Charge at reservation, spend a credit on release.
    Reopening preserves charges. Only success starts a fresh interval. -/
def Account.move {α : Type} (s : Account α) (e : PolicyEvent) (d : α) : Account α :=
  match e.kind with
  | .success => ⟨s.interval + 1, 0, 0, 0, d⟩
  | .evaluate => { s with data := d, charged := s.charged + 1, unreleased := s.unreleased + 1 }
  | .release => { s with data := d, unreleased := s.unreleased - 1 }
  | .reopenAdmin | .reopenAuto => { s with data := d, h := s.h + 1 }
  | _ => { s with data := d }

theorem Account.shape_move {α : Type} {s : Account α} (hs : s.Shape)
    (e : PolicyEvent) (d : α) : (s.move e d).Shape := by
  unfold Shape at *
  cases hk : e.kind <;> simp [move, hk] <;> omega

/-- PI-1 and PI-5. The policy can only filter a checked operation, with
    no access to the caller's slot identity or generation. No policy step
    installs a credential. PI-6 is built into the single transition below. -/
structure Core where
  Data : Type
  initial : Data
  admit : PolicyEvent → Account Data → Bool
  update : PolicyEvent → Account Data → Data
  filterOnly : ∀ e s, admit e s = true → e.checked = true
  noInstall : ∀ e s, e.kind = .install → admit e s = false

/-- The extra invariant and local admission obligations mirror po-aux-ok,
    po-preserve-aux and po-admission. No interval bound is postulated. -/
structure Policy extends Core where
  B : Nat → Nat
  aux : Account Data → Prop
  initialAux : aux (Account.start initial)
  preserve : ∀ e s, s.Shape → aux s → admit e s = true → aux (s.move e (update e s))
  admission : ∀ e s, s.Shape → aux s → admit e s = true →
    (e.kind = .release → 0 < s.unreleased) ∧
    (e.kind = .evaluate → s.charged < B s.h) ∧
    (e.reopen = true → s.charged ≤ B (s.h + 1))

namespace Policy

abbrev State (p : Policy) := Account p.Data

variable (p : Policy)

def init : p.State := Account.start p.initial

/-- PI-6. Check and update at the same state. Rejection preserves this
    projection and cannot undo independent prior protocol effects. -/
def step (e : PolicyEvent) (s : p.State) : p.State :=
  if p.admit e s then s.move e (p.update e s) else s

structure Ok (s : p.State) : Prop where
  shape : s.Shape
  aux : p.aux s
  bound : s.charged ≤ p.B s.h

theorem start : p.Ok p.init :=
  ⟨Nat.le_refl 0, p.initialAux, Nat.zero_le _⟩

theorem rejected {e : PolicyEvent} {s : p.State} (ha : p.admit e s = false) :
    p.step e s = s := by simp [step, ha]

theorem eval_lt {s : p.State} (hs : p.Ok s) (e : PolicyEvent)
    (hk : e.kind = .evaluate) (ha : p.admit e s = true) : s.charged < p.B s.h :=
  (p.admission e s hs.shape hs.aux ha).2.1 hk

theorem eval_charged {s : p.State} (e : PolicyEvent) (hk : e.kind = .evaluate)
    (ha : p.admit e s = true) : (p.step e s).charged = s.charged + 1 := by
  simp [step, ha, Account.move, hk]

theorem release_credit {s : p.State} (hs : p.Ok s) (e : PolicyEvent)
    (hk : e.kind = .release) (ha : p.admit e s = true) : 0 < s.unreleased :=
  (p.admission e s hs.shape hs.aux ha).1 hk

theorem step_ok (e : PolicyEvent) {s : p.State} (hs : p.Ok s) : p.Ok (p.step e s) := by
  by_cases ha : p.admit e s = true
  · rw [step, ite_eq_left ha]
    refine ⟨Account.shape_move hs.shape e _, p.preserve e s hs.shape hs.aux ha, ?_⟩
    have hr := (p.admission e s hs.shape hs.aux ha).2.2
    cases hk : e.kind <;> simp [Account.move, hk]
    all_goals first
      | exact hs.bound
      | exact p.eval_lt hs e hk ha
      | exact hr (by simp [PolicyEvent.reopen, hk])
  · simpa [step, ha] using hs

theorem release_spends {s : p.State} (hs : p.Ok s) (e : PolicyEvent)
    (hk : e.kind = .release) (ha : p.admit e s = true) :
    (p.step e s).unreleased + 1 = s.unreleased := by
  have hc := p.release_credit hs e hk ha
  simp [step, ha, Account.move, hk]
  omega

theorem no_refund {s : p.State} (e : PolicyEvent) (hk : e.kind ≠ .success) :
    (p.step e s).interval = s.interval ∧ s.charged ≤ (p.step e s).charged := by
  unfold step
  split
  · cases h : e.kind <;> simp [h, Account.move] <;> contradiction
  · exact ⟨rfl, Nat.le_refl _⟩

theorem reopen_counted {s : p.State} (e : PolicyEvent) (hr : e.reopen = true)
    (ha : p.admit e s = true) :
    (p.step e s).h = s.h + 1 ∧ (p.step e s).interval = s.interval ∧
    (p.step e s).charged = s.charged := by
  simp [PolicyEvent.reopen] at hr
  rcases hr with hk | hk <;> simp [step, ha, Account.move, hk]

theorem success_interval {s : p.State} (e : PolicyEvent) (hk : e.kind = .success)
    (ha : p.admit e s = true) :
    (p.step e s).interval = s.interval + 1 ∧ (p.step e s).h = 0 ∧
    (p.step e s).charged = 0 ∧ (p.step e s).unreleased = 0 := by
  simp [step, ha, Account.move, hk]

end Policy

namespace NK

inductive Phase where
  | idle | reserved | released
  deriving DecidableEq, Repr

structure Data where
  short : Nat
  epoch : Nat
  serial : Nat
  phase : Phase
  deriving DecidableEq, Repr

def initial : Data := ⟨0, 0, 0, .idle⟩

def budget (N K h : Nat) : Nat := min K (N * (h + 1))

theorem budget_mono (N K : Nat) {h h' : Nat} (hle : h ≤ h') :
    budget N K h ≤ budget N K h' := by
  have hmul := Nat.mul_le_mul_left N (Nat.add_le_add_right hle 1)
  unfold budget
  omega

/-- Server serials are fresh within this generation. The protocol is
    responsible for matching a checked event to the live run. This instance
    refuses registration evaluation and automatic unlock. The final pending
    run can still complete when a limit has already been reached. -/
def admit (N K : Nat) (e : PolicyEvent) (s : Account Data) : Bool :=
  e.checked && e.epoch == s.data.epoch &&
    match e.kind with
    | .evaluate => s.data.phase == .idle && decide (s.data.serial < e.run) &&
                    decide (s.data.short < N) && decide (s.charged < K)
    | .reopenAdmin => decide (N ≤ s.data.short) && decide (s.charged < K)
    | .release => e.run == s.data.serial && s.data.phase == .reserved && decide (0 < s.unreleased)
    | .success | .fail => e.run == s.data.serial && s.data.phase == .released
    | .cancel | .expire => e.run == s.data.serial && s.data.phase != .idle
    | _ => false

def update (e : PolicyEvent) (s : Account Data) : Data :=
  match e.kind with
  | .evaluate => { s.data with short := s.data.short + 1, serial := e.run, phase := .reserved }
  | .release => { s.data with phase := .released }
  | .success => { s.data with short := 0, phase := .idle }
  | .reopenAdmin => { s.data with short := 0, epoch := s.data.epoch + 1, phase := .idle }
  | _ => { s.data with phase := .idle }

/-- Charges from earlier epochs fit in the preceding h tranches.
    Neither the operational admission test nor this invariant calls budget. -/
def aux (N : Nat) (s : Account Data) : Prop :=
  s.data.short ≤ N ∧ s.charged ≤ s.data.short + N * s.h

theorem preserves {N K : Nat} {s : Account Data} {e : PolicyEvent}
    (hs : aux N s) (ha : admit N K e s = true) :
    aux N (s.move e (update e s)) := by
  unfold aux at *
  cases hk : e.kind <;> simp [admit, hk] at ha <;>
    simp [Account.move, update, hk, Nat.mul_succ] <;> omega

theorem permits {N K : Nat} {s : Account Data} {e : PolicyEvent}
    (hs : aux N s) (ha : admit N K e s = true) :
    (e.kind = .release → 0 < s.unreleased) ∧
    (e.kind = .evaluate → s.charged < budget N K s.h) ∧
    (e.reopen = true → s.charged ≤ budget N K (s.h + 1)) := by
  unfold aux at hs
  cases hk : e.kind <;> simp [admit, hk] at ha <;>
    simp [PolicyEvent.reopen, hk, budget, Nat.mul_succ] <;> omega

def core (N K : Nat) : Core where
  Data := Data
  initial := initial
  admit := admit N K
  update := update
  filterOnly := by
    intro e s ha
    simp [admit] at ha
    exact ha.1.1
  noInstall := by
    intro e s hk
    simp [admit, hk]

def policy (N K : Nat) : Policy where
  toCore := core N K
  B := budget N K
  aux := aux N
  initialAux := by simp [core, aux, Account.start, initial]
  preserve := fun _ _ _ hs ha => preserves hs ha
  admission := fun _ _ _ hs ha => permits hs ha

/-- A closed run at K leaves the slot permanently blocked. -/
def blocked (K : Nat) (s : Account Data) : Prop :=
  s.data.phase = .idle ∧ K ≤ s.charged

variable {N K : Nat} {s : Account Data} {e : PolicyEvent}

theorem permanent_block (hb : blocked K s) (N : Nat) (e : PolicyEvent) :
    admit N K e s = false ∧ (policy N K).step e s = s := by
  have ha : admit N K e s = false := by
    have hc := Nat.not_lt_of_le hb.2
    cases hk : e.kind <;> simp [admit, hk, hb.1, hc]
  exact ⟨ha, (policy N K).rejected ha⟩

theorem stale_epoch_rejected (h : e.epoch ≠ s.data.epoch) (N K : Nat) :
    admit N K e s = false := by
  simp [admit, h]

theorem unlock (hr : e.reopen = true) (ha : admit N K e s = true) :
    let next : Account Data := (policy N K).step e s
    e.kind = .reopenAdmin ∧ e.checked = true ∧ next.data.epoch = s.data.epoch + 1 ∧
    next.h = s.h + 1 ∧ next.interval = s.interval ∧ next.charged = s.charged ∧
    next.data.short = 0 ∧ next.data.phase = .idle := by
  simp only [Policy.step, policy, core, ha, ite_true]
  simp [PolicyEvent.reopen] at hr
  rcases hr with hk | hk
  · have hc := (policy N K).filterOnly e s ha
    simp [hk, hc, Account.move, update]
  · simp [admit, hk] at ha

theorem close_once_no_refund
    (hk : e.kind = .fail ∨ e.kind = .expire ∨ e.kind = .cancel)
    (ha : admit N K e s = true) :
    let next : Account Data := (policy N K).step e s
    next.charged = s.charged ∧ next.data.short = s.data.short ∧
    next.data.phase = .idle ∧ admit N K e next = false ∧
    (K ≤ s.charged → blocked K next) := by
  simp only [Policy.step, policy, core, ha, ite_true]
  rcases hk with h | h | h <;> simp [h, admit, blocked, Account.move, update]

theorem last_can_finalize (N K : Nat) (h : s.data.phase = .released) :
    let finish : PolicyEvent := ⟨.success, s.data.epoch, s.data.serial, true⟩
    let next : Account Data := (policy N K).step finish s
    admit N K finish s = true ∧ next.interval = s.interval + 1 ∧
    next.h = 0 ∧ next.charged = 0 ∧ next.data.short = 0 ∧ next.data.phase = .idle ∧
    admit N K finish next = false := by
  simp [policy, core, Policy.step, admit, h, Account.move, update]

theorem charge_idempotent (hk : e.kind = .evaluate) (ha : admit N K e s = true) :
    let next : Account Data := (policy N K).step e s
    next.charged = s.charged + 1 ∧ next.data.short = s.data.short + 1 ∧
    admit N K e next = false := by
  simp only [Policy.step, policy, core, ha, ite_true]
  simp [hk, admit, Account.move, update]

theorem release_once (hk : e.kind = .release) (ha : admit N K e s = true) :
    s.data.phase = .reserved ∧ s.data.serial = e.run ∧
    admit N K e ((policy N K).step e s) = false := by
  simp only [Policy.step, policy, core, ha, ite_true]
  simp [admit, hk] at ha
  exact ⟨ha.2.1.2, ha.2.1.1.symm, by simp [hk, admit, Account.move, update]⟩

end NK

/-- As in pkg9, a zero configuration entry defaults to one. -/
def recommended (n k : Nat) : Policy := NK.policy (max 1 n) (max 1 k)

theorem recommended_budget {n k : Nat} (hn : 0 < n) (hk : 0 < k) (h : Nat) :
    (recommended n k).B h = min k (n * (h + 1)) := by
  simp [recommended, NK.policy, NK.budget, Nat.max_eq_right hn, Nat.max_eq_right hk]

theorem recommended_mono (n k : Nat) {h h' : Nat} (hle : h ≤ h') :
    (recommended n k).B h ≤ (recommended n k).B h' :=
  NK.budget_mono _ _ hle

theorem recommended_admits :
    let p := recommended 3 6
    let reserve : PolicyEvent := ⟨.evaluate, 0, 1, true⟩
    let release : PolicyEvent := ⟨.release, 0, 1, true⟩
    p.admit reserve p.init = true ∧ p.admit release (p.step reserve p.init) = true := by
  decide

end Spike
