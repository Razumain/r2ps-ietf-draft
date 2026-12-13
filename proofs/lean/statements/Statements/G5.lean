import Statements.Policy

/-! W1.8 G5 statements and typed witnesses. GOALS 246c21e:753–778, 1343–1355.
    History validity, context, variant and adversary quantification are supplied
    by the common wrapper. No transition relation or probability proof here. -/
namespace Statements.G5

/-- Prefix u includes the whole commit at u. The empty prefix has zero
    counts and is checked separately in the fixtures. -/
def through (t : History) (u : Index) : History :=
  ⟨t.rows.filter fun r => decide (r.idx ≤ u)⟩

def reserved (t : History) (s : Subject) (a : Interval) : List Charge :=
  (t.rows.filterMap fun row => match row.event with
    | .AttemptReserved ch _ _ =>
      if ch.subject == s && ch.interval == a then some ch else none
    | _ => none).eraseDups

/-- A retransmission of the same output on the same charge counts once,
    even if its delivery occurs during a later interval. -/
def released (t : History) (s : Subject) (a : Interval) : List (Charge × Term) :=
  (t.rows.filterMap fun row => match row.event with
    | .EvaluationReleased ch out =>
      if ch.subject == s && ch.interval == a then some (ch, out) else none
    | _ => none).eraseDups

def h (t : History) (s : Subject) (a : Interval) : Nat :=
  (t.rows.filter fun row => match row.event with
    | .BudgetReopened who _ before _ => who == s && before.interval == a
    | _ => false).length

def c (t : History) (s : Subject) (a : Interval) := (reserved t s a).length
def r (t : History) (s : Subject) (a : Interval) := (released t s a).length

/-- A charge is identified by its scoped reservation. Every release has a
    prior or simultaneous matching charge. One reservation cannot justify
    two distinct results. All release sources participate. -/
def Associated (p : Policy) (t : History) (s : Subject) : Prop :=
  (∀ row ∈ t.rows, p.obs.unchargedInstalled t s row = false) ∧
  (∀ i o ch out, Has t i o (.EvaluationReleased ch out) → ch.subject = s →
    p.obs.installedKey t i s ch.key ∧
    (∃ j oid a b, j ≤ i ∧ Has t j oid (.AttemptReserved ch a b)) ∧
    ∀ j oid ch' out', Has t j oid (.EvaluationReleased ch' out') → ch'.subject = s →
      ch'.reservation = ch.reservation → ch' = ch ∧ out' = out) ∧
  (∀ i o ch a b j oid ch' a' b', Has t i o (.AttemptReserved ch a b) →
    Has t j oid (.AttemptReserved ch' a' b') → ch.subject = s → ch'.subject = s →
    ch'.reservation = ch.reservation → oid = o) ∧
  (∀ i o run key src, Has t i o (.IndependentEvaluation s.slot run key src) →
    p.obs.independent s.slot run key src)

/-- Success creates one fresh interval regardless of subsequent session
    admission. The starting generation may be in the trusted initial state. -/
def Intervals (p : Policy) (t : History) (s : Subject) : Prop :=
  (∀ i, (p.obs.installed t i s ∨ ∃ o run task tr, Has t i o (.FactorCompleted s run task tr))
    ↔ ∃ a, p.obs.starts t i s a) ∧
  (∀ i a b, p.obs.starts t i s a → p.obs.starts t i s b → a = b) ∧
  (∀ i j a, p.obs.starts t i s a → p.obs.starts t j s a → i = j) ∧
  (∀ i o reason a b, Has t i o (.BudgetReopened s reason a b) →
    a.interval = b.interval ∧ a.charged ≤ b.charged ∧ b.h = a.h + 1) ∧
  (∀ i o ch result a b, Has t i o (.AttemptSettled ch result a b) →
    ch.subject = s → result ≠ .success →
    a.interval = b.interval ∧ a.charged ≤ b.charged) ∧
  (∀ i o ch out, Has t i o (.EvaluationReleased ch out) → ch.subject = s →
    ∀ j, i ≤ j → p.obs.retainsCharge t j ch)

/-- L757–763. The active interval is derived from the ordered commits, not
    from labels on charges. Interval 0 starts at installation of the subject's
    generation, and the history covers that generation under A7a. Each commit
    with a completion of the subject closes the current interval, whatever the
    authorization label. -/
def closesRow (s : Subject) (r : Row) : Bool :=
  match r.event with
  | .FactorCompleted who _ _ _ => who == s
  | _ => false

def closesAt (t : History) (s : Subject) (i : Index) : Bool :=
  t.rows.any fun r => r.idx == i && closesRow s r

def activeBefore (t : History) (s : Subject) (i : Index) : Interval :=
  ⟨((t.rows.filter fun r => decide (r.idx < i) && closesRow s r).map (·.idx)).eraseDups.length⟩

def activeAfter (t : History) (s : Subject) (i : Index) : Interval :=
  ⟨((t.rows.filter fun r => decide (r.idx ≤ i) && closesRow s r).map (·.idx)).eraseDups.length⟩

def completedRun (t : History) (s : Subject) (i : Index) (run : Run) : Bool :=
  t.rows.any fun r => r.idx == i && match r.event with
    | .FactorCompleted who run' _ _ => who == s && run' == run
    | _ => false

/-- Ownership under 30A (per-slot serialization). A reservation or reopening
    shares no commit with a completion and carries the interval in force. A
    reopening stays in its interval. The successful settlement belongs to the
    completing run of its charge and moves from the closing to the next
    interval. Other settlements and every release keep the interval of their
    original charge, so a delayed release is still counted there. -/
def ownedRow (t : History) (s : Subject) (r : Row) : Bool :=
  match r.event with
  | .AttemptReserved ch a _ => ch.subject != s ||
      (ch.interval == activeBefore t s r.idx && a.interval == ch.interval && !closesAt t s r.idx)
  | .BudgetReopened who _ a b => who != s ||
      (a.interval == activeBefore t s r.idx && b.interval == a.interval && !closesAt t s r.idx)
  | .AttemptSettled ch .success a b => ch.subject != s ||
      (a.interval == ch.interval && ch.interval == activeBefore t s r.idx &&
       b.interval == activeAfter t s r.idx && completedRun t s r.idx ch.run)
  | .AttemptSettled ch _ a b => ch.subject != s ||
      (a.interval == ch.interval && b.interval == ch.interval)
  | _ => true

def owned (t : History) (s : Subject) : Bool := t.rows.all (ownedRow t s)

/-- One completion row per subject and commit. Per-slot serialization and
    observation completeness have to justify this condition in an adapter. -/
def UniqueCompletion (t : History) (s : Subject) : Prop :=
  ((t.rows.filter (closesRow s)).map (·.idx)).Nodup

theorem eraseDups_of_nodup [BEq α] [LawfulBEq α] {xs : List α} (distinct : xs.Nodup) :
    xs.eraseDups = xs := by
  induction xs with
  | nil => rfl
  | cons x xs ih =>
    obtain ⟨absent, tail⟩ := List.nodup_cons.mp distinct
    have unchanged : xs.filter (fun y => !(y == x)) = xs := by
      apply List.filter_eq_self.mpr
      intro y hy
      have ne : y ≠ x := fun eq => absent (eq ▸ hy)
      simp [ne]
    rw [List.eraseDups_cons, unchanged, ih tail]

theorem activeBefore_count (t : History) (s : Subject) (i : Index)
    (serialized : UniqueCompletion t s) :
    (activeBefore t s i).val = (t.rows.filter (fun row =>
      decide (row.idx < i) && closesRow s row)).length := by
  have filtered : (((t.rows.filter (closesRow s)).filter
      (fun row => decide (row.idx < i))).map (·.idx)).Nodup := by
    have nd := (List.filter_sublist (p := fun j : Index => decide (j < i))).nodup serialized
    simpa [List.filter_map, Function.comp_def] using nd
  unfold activeBefore
  rw [← List.filter_filter, eraseDups_of_nodup filtered, List.length_map]

theorem activeAfter_count (t : History) (s : Subject) (i : Index)
    (serialized : UniqueCompletion t s) :
    (activeAfter t s i).val = (t.rows.filter (fun row =>
      decide (row.idx ≤ i) && closesRow s row)).length := by
  have filtered : (((t.rows.filter (closesRow s)).filter
      (fun row => decide (row.idx ≤ i))).map (·.idx)).Nodup := by
    have nd := (List.filter_sublist (p := fun j : Index => decide (j ≤ i))).nodup serialized
    simpa [List.filter_map, Function.comp_def] using nd
  unfold activeAfter
  rw [← List.filter_filter, eraseDups_of_nodup filtered, List.length_map]

/-- The active interval just before a successor commit is the interval
    at the preceding whole commit, even if that index has no observations. -/
theorem activeBefore_at_previous_index (t : History) (s : Subject) (i : Nat) :
    activeBefore t s ⟨i + 1⟩ = activeAfter (through t ⟨i⟩) s ⟨i⟩ := by
  have same : (t.rows.filter fun row => decide (row.idx < ⟨i + 1⟩) && closesRow s row) =
      ((through t ⟨i⟩).rows.filter fun row => decide (row.idx ≤ ⟨i⟩) && closesRow s row) := by
    unfold through
    rw [List.filter_filter]
    apply List.filter_congr
    intro row _
    change (decide (row.idx.val < i + 1) && closesRow s row) =
      ((decide (row.idx.val ≤ i) && closesRow s row) && decide (row.idx.val ≤ i))
    simp only [Nat.lt_succ_iff]
    cases (decide (row.idx.val ≤ i)) <;> simp
  simp only [activeBefore, activeAfter, same]

theorem owned_reservation {t : History} {s : Subject} {i : Index} {o : Occurrence}
    {ch : Charge} {a b : Count} (valid : owned t s = true)
    (row : Has t i o (.AttemptReserved ch a b)) (subjectEq : ch.subject = s) :
    ch.interval = activeBefore t s i ∧ a.interval = ch.interval ∧ closesAt t s i = false := by
  have observed := List.all_eq_true.mp valid _ row
  simpa [ownedRow, subjectEq, Bool.and_assoc, beq_iff_eq] using observed

theorem owned_reopening {t : History} {s : Subject} {i : Index} {o : Occurrence}
    {reason : Reason} {a b : Count} (valid : owned t s = true)
    (row : Has t i o (.BudgetReopened s reason a b)) :
    a.interval = activeBefore t s i ∧ b.interval = a.interval ∧ closesAt t s i = false := by
  have observed := List.all_eq_true.mp valid _ row
  simpa [ownedRow, Bool.and_assoc, beq_iff_eq] using observed

theorem owned_successful_settlement {t : History} {s : Subject} {i : Index} {o : Occurrence}
    {ch : Charge} {a b : Count} (valid : owned t s = true)
    (row : Has t i o (.AttemptSettled ch .success a b)) (subjectEq : ch.subject = s) :
    a.interval = ch.interval ∧ ch.interval = activeBefore t s i ∧
      b.interval = activeAfter t s i ∧ completedRun t s i ch.run = true := by
  have observed := List.all_eq_true.mp valid _ row
  simpa [ownedRow, subjectEq, Bool.and_assoc, beq_iff_eq] using observed

theorem release_owned_reservation {p : Policy} {t : History} {s : Subject}
    {i : Index} {o : Occurrence} {ch : Charge} {out : Term}
    (assoc : Associated p t s) (valid : owned t s = true)
    (row : Has t i o (.EvaluationReleased ch out)) (subjectEq : ch.subject = s) :
    ∃ j oid a b, j ≤ i ∧ Has t j oid (.AttemptReserved ch a b) ∧
      ch.interval = activeBefore t s j := by
  obtain ⟨j, oid, a, b, order, reservation⟩ := (assoc.2.1 i o ch out row subjectEq).2.1
  exact ⟨j, oid, a, b, order, reservation, (owned_reservation valid reservation subjectEq).1⟩

/-- Count actual scoped reopenings by the derived interval of their commit.
    This is the unlock component of the prefix projection. -/
def derivedReopenings (t : History) (s : Subject) (a : Interval) : List Row :=
  t.rows.filter fun row => match row.event with
    | .BudgetReopened who _ _ _ => who == s && activeBefore t s row.idx == a
    | _ => false

theorem h_eq_derived (t : History) (s : Subject) (a : Interval) (valid : owned t s = true) :
    h t s a = (derivedReopenings t s a).length := by
  unfold h derivedReopenings
  congr 1
  apply List.filter_congr
  intro row mem
  obtain ⟨idx, id, event⟩ := row
  cases event <;> try rfl
  rename_i who reason before after
  by_cases subject : who = s
  · subst who
    have eq := (owned_reopening valid (show Has t idx id (.BudgetReopened s reason before after)
      from mem)).1
    simp [eq]
  · have other : (who == s) = false := by simp [subject]
    simp [other]

/-- Count actual scoped reservations by the derived interval of their commit,
    deduplicating charge identities exactly as the accounting statement does. -/
def derivedReservations (t : History) (s : Subject) (a : Interval) : List Charge :=
  (t.rows.filterMap fun row => match row.event with
    | .AttemptReserved ch _ _ =>
      if ch.subject == s && activeBefore t s row.idx == a then some ch else none
    | _ => none).eraseDups

theorem filterMap_eq_of_mem_eq {xs : List α} {f g : α → Option β}
    (align : ∀ x ∈ xs, f x = g x) : xs.filterMap f = xs.filterMap g := by
  induction xs with
  | nil => rfl
  | cons x xs ih =>
    simp only [List.filterMap_cons]
    rw [align x (by simp), ih (fun y mem => align y (List.mem_cons_of_mem _ mem))]

theorem reserved_eq_derived (t : History) (s : Subject) (a : Interval)
    (valid : owned t s = true) : reserved t s a = derivedReservations t s a := by
  unfold reserved derivedReservations
  congr 1
  apply filterMap_eq_of_mem_eq
  intro row mem
  obtain ⟨idx, id, event⟩ := row
  cases event <;> try rfl
  rename_i ch before after
  by_cases subject : ch.subject = s
  · have eq := (owned_reservation valid (show Has t idx id (.AttemptReserved ch before after)
      from mem) subject).1
    simp [eq]
  · simp [beq_iff_eq, subject]

/-- Testing for no completion at or after the operation's commit is the
    time-indexed form of the ACL2 scan up to the latest success. -/
def sinceLatestCompletion (t : History) (s : Subject) (i : Index) : Bool :=
  !(t.rows.any fun row => closesRow s row && !decide (row.idx < i))

theorem activeBefore_eq_activeAfter_iff {t : History} {s : Subject} {i u : Index}
    (serialized : UniqueCompletion t s) (bounded : ∀ row ∈ t.rows, row.idx ≤ u) :
    activeBefore t s i = activeAfter t s u ↔ sinceLatestCompletion t s i = true := by
  have within : (t.rows.filter fun row => decide (row.idx ≤ u) && closesRow s row) =
      t.rows.filter (closesRow s) := by
    apply List.filter_congr
    intro row mem
    simp [bounded row mem]
  constructor <;> intro given
  · have counts := congrArg Interval.val given
    rw [activeBefore_count _ _ _ serialized, activeAfter_count _ _ _ serialized,
      within, ← List.filter_filter] at counts
    have old := List.length_filter_eq_length_iff.mp counts
    simp only [sinceLatestCompletion, Bool.not_eq_true', List.any_eq_false,
      Bool.and_eq_true, Bool.not_eq_true', decide_eq_false_iff_not]
    intro row mem both
    have strictlyEarlier : row.idx < i :=
      of_decide_eq_true (old row (List.mem_filter.mpr ⟨mem, both.1⟩))
    exact both.2 strictlyEarlier
  · have allOld : ∀ row ∈ t.rows.filter (closesRow s), decide (row.idx < i) = true := by
      intro row mem
      obtain ⟨observed, closes⟩ := List.mem_filter.mp mem
      have noneLater : (t.rows.any fun row => closesRow s row && !decide (row.idx < i)) = false :=
        by simpa only [sinceLatestCompletion, Bool.not_eq_true'] using given
      by_cases earlier : row.idx < i
      · simp [earlier]
      · exact False.elim (List.any_eq_false.mp noneLater row observed (by simp [closes, earlier]))
    have counts := List.length_filter_eq_length_iff.mpr allOld
    rw [List.filter_filter] at counts
    have v : (activeBefore t s i).val = (activeAfter t s u).val := by
      rwa [activeBefore_count _ _ _ serialized, activeAfter_count _ _ _ serialized, within]
    exact congrArg Interval.mk v

/-- Event alignment for a single subject at a cut. Newest-first ACL2 success
    events correspond to completion commits, and the active ACL2 segment
    corresponds to the scoped reopenings and reservations after the latest
    completion. Reservations are translated to full Lean charge identities.
    The projection contains no counter labels. -/
def CounterCorrespondence (t : History) (s : Subject)
    (completed : List Index) (reopened : List Index) (charged : List Charge) : Prop :=
  completed = ((t.rows.filter (closesRow s)).map (·.idx)).reverse ∧
  reopened = ((t.rows.filter fun row => match row.event with
    | .BudgetReopened who _ _ _ => who == s && sinceLatestCompletion t s row.idx
    | _ => false).map (·.idx)).reverse ∧
  charged = (t.rows.filterMap fun row => match row.event with
    | .AttemptReserved ch _ _ =>
      if ch.subject == s && sinceLatestCompletion t s row.idx then some ch else none
    | _ => none).reverse

/-- The order of the triple is the order in ACL2's wc-tally and wc-public.
    The ACL2 projection is supplied by the adapter for each cut (represented
    by nthcdr on the newest-first ACL2 history). Its event alignment, the
    30A ownership and serialization conditions, and charge uniqueness are
    premises. The active interval and its two counts are derived. -/
theorem counters_correspond_at {t : History} {s : Subject} {u : Index}
    {completed reopened : List Index} {charged : List Charge}
    (projected : CounterCorrespondence (through t u) s completed reopened charged)
    (serialized : UniqueCompletion (through t u) s) (valid : owned (through t u) s = true)
    (distinct : charged.Nodup) :
    let pre := through t u
    let current := activeAfter pre s u
    (current.val, h pre s current, c pre s current) =
      (completed.length, reopened.length, charged.length) := by
  dsimp only
  let pre := through t u
  let current := activeAfter pre s u
  change (current.val, h pre s current, c pre s current) = _
  have bounded : ∀ row ∈ pre.rows, row.idx ≤ u := by
    intro row mem
    exact of_decide_eq_true (List.mem_filter.mp mem).2
  have align (i : Index) : (activeBefore (through t u) s i == current) =
      sinceLatestCompletion (through t u) s i := by
    apply Bool.eq_iff_iff.mpr
    simpa only [beq_iff_eq] using
      (activeBefore_eq_activeAfter_iff (i := i) serialized bounded)
  obtain ⟨comp, lift, reserve⟩ := projected
  have intervals : current.val = completed.length := by
    rw [show current.val = _ from activeAfter_count _ _ _ serialized, comp]
    simp only [List.length_reverse, List.length_map]
    congr 1
    apply List.filter_congr
    intro row mem
    simp [bounded row mem]
  have lifts : h pre s current = reopened.length := by
    rw [h_eq_derived _ _ _ valid, lift]
    simp only [derivedReopenings, List.length_reverse, List.length_map]
    congr 1
    apply List.filter_congr
    intro row _
    cases row.event <;> simp only [align] <;> rfl
  have reserves : c pre s current = charged.length := by
    unfold c
    rw [reserved_eq_derived _ _ _ valid]
    have ledger : derivedReservations pre s current = charged.reverse.eraseDups := by
      unfold derivedReservations
      rw [reserve, List.reverse_reverse]
      congr 2
      funext row
      have eq : (activeBefore pre s row.idx == current) =
          sinceLatestCompletion (through t u) s row.idx := align row.idx
      cases row.event <;> try rfl
      rw [eq]
    have nd : charged.reverse.Nodup := by
      rw [List.nodup_iff_pairwise_ne, List.pairwise_reverse]
      exact distinct.imp (fun ne eq => ne eq.symm)
    rw [ledger, eraseDups_of_nodup nd, List.length_reverse]
  rw [intervals, lifts, reserves]

/-- The modeled charges in the current OA segment, obtained by matching
    the full charge identity to an observed reservation. -/
def reservationInCurrentInterval (t : History) (s : Subject) (ch : Charge) : Bool :=
  t.rows.any fun row => match row.event with
    | .AttemptReserved charge _ _ => charge == ch && sinceLatestCompletion t s row.idx
    | _ => false

/-- Distinct released pairs from the current segment in newest-first order.
    A redelivery maps to the release's original pair. The adapter supplies the
    ACL2 ticket and result translation and its scope. -/
def ReleaseCorrespondence (t : History) (s : Subject) (outputs : List (Charge × Term)) : Prop :=
  outputs = ((t.rows.filterMap fun row => match row.event with
    | .EvaluationReleased ch out =>
      if ch.subject == s && reservationInCurrentInterval t s ch then some (ch, out) else none
    | _ => none).eraseDups).reverse

theorem releases_correspond_at {p : Policy} {t : History} {s : Subject} {u : Index}
    {outputs : List (Charge × Term)}
    (projected : ReleaseCorrespondence (through t u) s outputs)
    (serialized : UniqueCompletion (through t u) s) (valid : owned (through t u) s = true)
    (associated : Associated p (through t u) s) :
    let pre := through t u
    r pre s (activeAfter pre s u) = outputs.length := by
  dsimp only
  let pre := through t u
  let current := activeAfter pre s u
  change r pre s current = _
  have bounded : ∀ row ∈ pre.rows, row.idx ≤ u := by
    intro row mem
    exact of_decide_eq_true (List.mem_filter.mp mem).2
  have align (ch : Charge) (j : Index) (oid : Occurrence) (a b : Count)
      (scopedCharge : ch.subject = s) (observed : Has pre j oid (.AttemptReserved ch a b)) :
      ch.interval = current ↔ sinceLatestCompletion pre s j = true := by
    rw [(owned_reservation valid observed scopedCharge).1]
    exact activeBefore_eq_activeAfter_iff serialized bounded
  change outputs = ((pre.rows.filterMap _).eraseDups).reverse at projected
  unfold r released
  rw [projected, List.length_reverse]
  congr 2
  apply filterMap_eq_of_mem_eq
  intro row mem
  obtain ⟨i, id, event⟩ := row
  cases event <;> try rfl
  rename_i ch out
  by_cases subject : ch.subject = s
  · have releaseRow : Has pre i id (.EvaluationReleased ch out) := mem
    have same : (ch.interval == current) = reservationInCurrentInterval pre s ch := by
      apply Bool.eq_iff_iff.mpr
      simp only [beq_iff_eq, reservationInCurrentInterval, List.any_eq_true]
      constructor
      · intro sameInterval
        obtain ⟨j, oid, a, b, _, reserved, _⟩ :=
          release_owned_reservation associated valid releaseRow subject
        exact ⟨⟨j, oid, .AttemptReserved ch a b⟩, reserved, by
          simp [(align ch j oid a b subject reserved).mp sameInterval]⟩
      · rintro ⟨⟨j, oid, event⟩, seen, chosen⟩
        cases event <;> try contradiction
        rename_i charged a b
        have both : charged = ch ∧ sinceLatestCompletion pre s j = true := by
          simpa [beq_iff_eq, Bool.and_eq_true] using chosen
        obtain ⟨rfl, currentCharge⟩ := both
        exact (align _ _ _ _ _ subject seen).mpr currentCharge
    change (if ch.subject == s && ch.interval == current then some (ch, out) else none) =
      (if ch.subject == s && reservationInCurrentInterval pre s ch then some (ch, out) else none)
    rw [same]
  · have different : (ch.subject == s) = false := by simp [subject]
    simp [different]

/-- The accounting subject of a row that changes a derived G5o count. -/
def counterSubject : Event → Option Subject
  | .FactorCompleted who _ _ _ | .BudgetReopened who _ _ _ => some who
  | .AttemptReserved ch _ _ | .EvaluationReleased ch _ => some ch.subject
  | _ => none

/-- An unrelated slot or generation can advance independently, even within
    the same commit. A block, disclosure or generation-change notice is
    likewise neutral for the old subject's derived accounting counts. -/
theorem counters_append_neutral {t : History} {s : Subject} {row : Row}
    (other : counterSubject row.event ≠ some s) (i : Index) (a : Interval) :
    let next : History := ⟨t.rows ++ [row]⟩
    activeBefore next s i = activeBefore t s i ∧ activeAfter next s i = activeAfter t s i ∧
      c next s a = c t s a ∧ r next s a = r t s a ∧ h next s a = h t s a := by
  obtain ⟨idx, id, event⟩ := row
  cases event <;> simp_all [counterSubject, activeBefore, activeAfter, closesRow,
    c, r, h, reserved, released, List.filter_append, List.filterMap_append]

/-- A freshly installed subject has no previous accounting effects for
    its generation, regardless of earlier events for the same slot. -/
theorem fresh_generation_counters {t : History} {s : Subject}
    (fresh : ∀ row ∈ t.rows, counterSubject row.event ≠ some s) (i : Index) :
    activeAfter t s i = ⟨0⟩ ∧ c t s ⟨0⟩ = 0 ∧ r t s ⟨0⟩ = 0 ∧ h t s ⟨0⟩ = 0 := by
  have empty (rev : List Row) (included : ∀ row ∈ rev, row ∈ t.rows) :
      activeAfter (⟨rev.reverse⟩ : History) s i = ⟨0⟩ ∧ c (⟨rev.reverse⟩ : History) s ⟨0⟩ = 0 ∧
        r (⟨rev.reverse⟩ : History) s ⟨0⟩ = 0 ∧ h (⟨rev.reverse⟩ : History) s ⟨0⟩ = 0 := by
    induction rev with
    | nil => exact ⟨rfl, rfl, rfl, rfl⟩
    | cons row xs ih =>
      have tail := ih (fun r mem => included r (List.mem_cons_of_mem _ mem))
      have neutral := counters_append_neutral (t := (⟨xs.reverse⟩ : History))
        (fresh row (included row (by simp))) i ⟨0⟩
      simp only [List.reverse_cons]
      exact ⟨neutral.2.1.trans tail.1, neutral.2.2.1.trans tail.2.1,
        neutral.2.2.2.1.trans tail.2.2.1, neutral.2.2.2.2.trans tail.2.2.2⟩
  have result := empty t.rows.reverse (fun _ mem => List.mem_reverse.mp mem)
  cases t
  simpa only [List.reverse_reverse] using result

/-- G5o: accounting is not stopped at an unauthorized authentication or a
    factor disclosure. The adapter supplies the scope of honest enforcement.
    Counts by charge label are meaningful only together with `owned`. -/
def accounting (p : Policy) (t : History) : Prop :=
  ∀ s, s.slot.mechanism = .opq → p.opaqueEnabled s = true →
    ∀ u, p.obs.serverIntegrity (through t u) s →
      Associated p (through t u) s ∧ Intervals p (through t u) s ∧
      owned (through t u) s = true ∧
      (∀ i a, p.obs.starts (through t u) i s a → a = activeAfter (through t u) s i) ∧
      ∀ a, let pre := through t u
           r pre s a ≤ c pre s a ∧ c pre s a ≤ p.B s (h pre s a) ∧
           p.obs.total t u s a = c pre s a ∧ p.obs.lifts t u s a = h pre s a

/-- Maximize the budget on the finite prefix, even for a decreasing B. -/
def Q (B : Nat → Nat) : Nat → Nat
  | 0 => B 0
  | n + 1 => max (Q B n) (B (n + 1))

theorem Q_mono_specialization (B : Nat → Nat) (rising : ∀ i, B i ≤ B (i+1)) (H : Nat) :
    Q B H = B H := by
  induction H with
  | zero => rfl
  | succ i ih => rw [Q, ih, Nat.max_eq_right (rising i)]

/-- Nonnegative finite rational distributions. No measurement of a
    concrete cryptographic experiment is asserted by these interfaces. -/
def Law (xs : List Trial) : Prop :=
  (∀ x ∈ xs, 0 ≤ x.weight) ∧ (xs.map (·.weight)).sum = 1

def probability (xs : List Trial) (test : Trial → Bool) : Rat :=
  ((xs.filter test).map (·.weight)).sum

def viewWeight (xs : List Trial) (v : Bytes) : Rat := probability xs (·.view == v)

def insertMass (x : Rat) : List Rat → List Rat
  | [] => [x]
  | y :: ys => if y ≤ x then x :: y :: ys else y :: insertMass x ys

def mass (xs : List Trial) (v : Bytes) (q : Nat) : Rat :=
  let atoms := ((xs.filter (·.view == v)).map (·.factor)).eraseDups
  let masses := atoms.map fun f =>
    probability xs (fun x => x.view == v && x.factor == f) / viewWeight xs v
  ((masses.foldr insertMass []).take q).sum

def expectedMass (xs : List Trial) (q : Nat) : Rat :=
  (((xs.map (·.view)).eraseDups).map fun v =>
     if 0 < viewWeight xs v then viewWeight xs v * mass xs v q else 0).sum

def uniformMass (q M : Nat) : Rat := min 1 ((q : Rat) / (M : Rat))

/-- The authorization label is fixed per subject and run independently of
    acceptance. Neither session admission nor a service call enters the test. -/
def success (p : Policy) (s : Subject) (row : Row) : Bool :=
  match row.event with
  | .FactorCompleted who run _ _ => who == s && !p.obs.authorized s run
  | _ => false

/-- L120, L142, L767–769. AKE-only and device-key-only losses have
no branch here. An uncharged evaluation is independent of disclosure. -/
def disclosure (p : Policy) (s : Subject) : Event → Bool
  | .DBLeak ctx snapshot => (p.obs.exposure s ctx snapshot).isSome
  | .LeakFactor target kind => p.obs.factorAffected s target kind
  | .ServerControl ctx scope => p.obs.controlAffected s ctx scope
  | _ => false

def stops (p : Policy) (t : History) (s : Subject) (row : Row) : Bool :=
  success p s row || disclosure p s row.event || p.obs.unchargedInstalled t s row ||
    match row.event with
    | .GenerationChange peer sl _ _ old .. =>
      peer == s.peer && sl == s.slot && old == some s.generation
    | _ => false

/-- L767, rule A. For commit separation every completion of the subject is a
    success, authorized or not. No disclosure or server control shares a commit
    with one. An uncharged evaluation may share a commit with a success, and
    `measured` then keeps that success, since it stops only at later commits. -/
def completion (s : Subject) (row : Row) : Bool :=
  match row.event with
  | .FactorCompleted who _ _ _ => who == s
  | _ => false

def separated (p : Policy) (s : Subject) (t : History) : Bool :=
  t.rows.all fun row => !disclosure p s row.event ||
    t.rows.all fun other => !completion s other || other.idx != row.idx

def measured (p : Policy) (s : Subject) (t : History) (horizon : Index) : History :=
  ⟨t.rows.filter fun row => decide (row.idx ≤ horizon) &&
    !(t.rows.any fun other => decide (other.idx < row.idx) && stops p t s other)⟩

theorem db_disclosure_of_class {p : Policy} {s : Subject} {ctx : Ctx} {snapshot : Finset Term}
    {kind : SnapshotClass} (affected : p.obs.exposure s ctx snapshot = some kind) :
    disclosure p s (.DBLeak ctx snapshot) = true := by
  simp [disclosure, affected]

/-- A cutoff commit is retained and excludes all strictly later commits.
    Requiring no earlier cutoff gives a statement about the first cutoff. -/
theorem measured_cutoff {p : Policy} {s : Subject} {t : History} {horizon : Index}
    {cut row : Row} (present : cut ∈ t.rows) (stopping : stops p t s cut = true)
    (first : ∀ r ∈ t.rows, r.idx < cut.idx → stops p t s r = false) :
    row ∈ (measured p s t horizon).rows ↔
      row ∈ t.rows ∧ row.idx ≤ horizon ∧ row.idx ≤ cut.idx := by
  simp only [measured, List.mem_filter, Bool.and_eq_true, decide_eq_true_eq, Bool.not_eq_true',
    List.any_eq_false]
  constructor
  · rintro ⟨mem, horizonOrder, earlier⟩
    refine ⟨mem, horizonOrder, ?_⟩
    have notSooner : ¬ cut.idx < row.idx := fun lt =>
      earlier cut present (by simp [lt, stopping])
    exact Nat.le_of_not_gt notSooner
  · rintro ⟨mem, horizonOrder, cutoffOrder⟩
    refine ⟨mem, horizonOrder, ?_⟩
    intro r rmem both
    obtain ⟨lt, stop⟩ := both
    have ltCut : r.idx < cut.idx := Nat.lt_of_lt_of_le lt cutoffOrder
    rw [first r rmem ltCut] at stop
    contradiction

theorem db_disclosure_stops {p : Policy} {s : Subject} {t : History} {row : Row}
    {ctx : Ctx} {snapshot : Finset Term} {kind : SnapshotClass}
    (observed : row.event = .DBLeak ctx snapshot)
    (affected : p.obs.exposure s ctx snapshot = some kind) :
    stops p t s row = true := by
  simp [stops, observed, db_disclosure_of_class affected]

theorem generation_change_stops {p : Policy} {t : History} {s : Subject} {row : Row}
    {run : Run} {kind : ChangeKind} {next : Generation} {record : RecordId} {auth : Authority}
    (observed : row.event = .GenerationChange s.peer s.slot run kind
      (some s.generation) next record auth) : stops p t s row = true := by
  simp [stops, observed]

theorem uncharged_stops {p : Policy} {t : History} {s : Subject} {row : Row}
    (uncharged : p.obs.unchargedInstalled t s row = true) :
    stops p t s row = true := by
  simp [stops, uncharged]

theorem uncharged_violates_accounting {p : Policy} {t : History} {s : Subject}
    {u : Index} {row : Row} (isOpaque : s.slot.mechanism = .opq)
    (enabled : p.opaqueEnabled s = true) (integrity : p.obs.serverIntegrity (through t u) s)
    (observed : row ∈ (through t u).rows)
    (uncharged : p.obs.unchargedInstalled (through t u) s row = true) :
    ¬ accounting p t := by
  intro holds
  have charged := (holds s isOpaque enabled u integrity).1.1 row observed
  rw [uncharged] at charged
  contradiction

def authorizedCompletion (p : Policy) (s : Subject) (row : Row) : Bool :=
  match row.event with
  | .FactorCompleted who run _ _ => who == s && p.obs.authorized s run
  | _ => false

theorem completion_split (p : Policy) (s : Subject) (row : Row) :
    closesRow s row = (authorizedCompletion p s row || success p s row) ∧
    (authorizedCompletion p s row && success p s row) = false := by
  obtain ⟨idx, id, event⟩ := row
  cases event <;> try exact ⟨rfl, rfl⟩
  rename_i who run task tr
  change (who == s) = (((who == s) && p.obs.authorized s run) ||
    ((who == s) && !p.obs.authorized s run)) ∧
    (((who == s) && p.obs.authorized s run) && ((who == s) && !p.obs.authorized s run)) = false
  cases (who == s) <;> cases (p.obs.authorized s run) <;> decide

theorem uniqueCompletion_rows {t : History} {s : Subject} {left right : Row}
    (serialized : UniqueCompletion t s)
    (leftMem : left ∈ t.rows) (leftCloses : closesRow s left = true)
    (rightMem : right ∈ t.rows) (rightCloses : closesRow s right = true)
    (same : left.idx = right.idx) : left = right := by
  have pairwise : (t.rows.filter (closesRow s)).Pairwise (fun a b => a.idx ≠ b.idx) :=
    List.pairwise_map.mp serialized
  let rel := fun (a b : Row) => a.idx = b.idx → a = b
  have forward : (t.rows.filter (closesRow s)).Pairwise rel :=
    pairwise.imp (fun ne eq => False.elim (ne eq))
  have backward : (t.rows.filter (closesRow s)).Pairwise (flip rel) :=
    pairwise.imp (fun ne eq => False.elim (ne eq.symm))
  exact forward.forall_of_forall_of_flip (fun _ _ _ => rfl) backward
    (List.mem_filter.mpr ⟨leftMem, leftCloses⟩)
    (List.mem_filter.mpr ⟨rightMem, rightCloses⟩) same

theorem measured_mem {p : Policy} {s : Subject} {t : History} {horizon : Index} {row : Row}
    (measuredRow : row ∈ (measured p s t horizon).rows) :
    row ∈ t.rows ∧ row.idx ≤ horizon ∧
      ∀ r ∈ t.rows, r.idx < row.idx → stops p t s r = false := by
  simpa only [measured, List.mem_filter, Bool.and_eq_true, decide_eq_true_eq,
    Bool.not_eq_true', List.any_eq_false, not_and, Bool.not_eq_true] using measuredRow

theorem measured_uniqueCompletion {p : Policy} {s : Subject} {t : History} {horizon : Index}
    (serialized : UniqueCompletion t s) : UniqueCompletion (measured p s t horizon) s := by
  unfold UniqueCompletion at *
  apply List.Sublist.nodup _ serialized
  apply List.Sublist.map
  let inWindow := fun row : Row => decide (row.idx ≤ horizon) &&
    !(t.rows.any fun other => decide (other.idx < row.idx) && stops p t s other)
  change ((t.rows.filter inWindow).filter (closesRow s)).Sublist _
  have commute : (t.rows.filter inWindow).filter (closesRow s) =
      (t.rows.filter (closesRow s)).filter inWindow := by
    simp only [List.filter_filter, Bool.and_comm]
  rw [commute]
  exact List.filter_sublist

theorem authorized_count_without_success {p : Policy} {s : Subject} {t : History}
    {horizon : Index} (serialized : UniqueCompletion t s)
    (noSuccess : ∀ row ∈ (measured p s t horizon).rows, success p s row = false) :
    ((measured p s t horizon).rows.filter (authorizedCompletion p s)).length =
      (activeAfter (measured p s t horizon) s horizon).val := by
  rw [activeAfter_count _ _ _ (measured_uniqueCompletion serialized)]
  congr 1
  apply List.filter_congr
  intro row mem
  have within := (measured_mem mem).2.1
  rw [(completion_split p s row).1, noSuccess row mem]
  simp [within]

/-- At the first unauthorized completion, the measured history still contains
    the closing commit. The interval after that completion is outside the game. -/
theorem authorized_count_at_success {p : Policy} {s : Subject} {t : History}
    {horizon : Index} {cut : Row} (serialized : UniqueCompletion t s)
    (present : cut ∈ (measured p s t horizon).rows) (unauthorized : success p s cut = true) :
    ((measured p s t horizon).rows.filter (authorizedCompletion p s)).length =
      (activeBefore (measured p s t horizon) s cut.idx).val := by
  rw [activeBefore_count _ _ _ (measured_uniqueCompletion serialized)]
  congr 1
  apply List.filter_congr
  intro row mem
  have stop : stops p t s cut = true := by simp [stops, unauthorized]
  have cutoff := measured_cutoff (horizon := horizon) (row := row)
    (measured_mem present).1 stop (measured_mem present).2.2
  have beforeOrEqual : row.idx ≤ cut.idx := (cutoff.mp mem).2.2
  by_cases earlier : row.idx < cut.idx
  · have noStop := (measured_mem present).2.2 row (measured_mem mem).1 earlier
    have noSuccess : success p s row = false := by
      by_cases yes : success p s row = true
      · simp [stops, yes] at noStop
      · exact Bool.eq_false_iff.mpr yes
    rw [(completion_split p s row).1, noSuccess]
    simp [earlier]
  · have same : row.idx = cut.idx := by
      have vals : row.idx.val = cut.idx.val := Nat.le_antisymm beforeOrEqual (Nat.le_of_not_gt earlier)
      exact congrArg Index.mk vals
    have cutCloses : closesRow s cut = true := by
      simp [(completion_split p s cut).1, unauthorized]
    have noAuthorized : authorizedCompletion p s row = false := by
      by_cases yes : authorizedCompletion p s row = true
      · have rowCloses : closesRow s row = true := by simp [(completion_split p s row).1, yes]
        have sameRow := uniqueCompletion_rows serialized (measured_mem mem).1 rowCloses
          (measured_mem present).1 cutCloses same
        have exclusive := (completion_split p s row).2
        rw [yes, sameRow, unauthorized] at exclusive
        contradiction
      · exact Bool.eq_false_iff.mpr yes
    simp [earlier, noAuthorized]

/-- This branch requires the predeclared reopening limit. An experiment
    exceeding H needs a separate crossing term and is not admitted here. -/
def Budgeted (p : Policy) (s : Subject) (t : History) (H J : Nat) : Prop :=
  (∀ a, h t s a ≤ H) ∧
  1 + (t.rows.filter (authorizedCompletion p s)).length ≤ J

theorem budgeted_without_success {p : Policy} {s : Subject} {t : History}
    {horizon : Index} {H J : Nat} (serialized : UniqueCompletion t s)
    (noSuccess : ∀ row ∈ (measured p s t horizon).rows, success p s row = false) :
    Budgeted p s (measured p s t horizon) H J ↔
      (∀ a, h (measured p s t horizon) s a ≤ H) ∧
        1 + (activeAfter (measured p s t horizon) s horizon).val ≤ J := by
  unfold Budgeted
  rw [authorized_count_without_success serialized noSuccess]

theorem budgeted_at_success {p : Policy} {s : Subject} {t : History}
    {horizon : Index} {H J : Nat} {cut : Row} (serialized : UniqueCompletion t s)
    (present : cut ∈ (measured p s t horizon).rows) (unauthorized : success p s cut = true) :
    Budgeted p s (measured p s t horizon) H J ↔
      (∀ a, h (measured p s t horizon) s a ≤ H) ∧
        1 + (activeBefore (measured p s t horizon) s cut.idx).val ≤ J := by
  unfold Budgeted
  rw [authorized_count_at_success serialized present unauthorized]

/-- G5p. The adapter must supply the law of the specified game, initial
    information completeness, one effective test per covered evaluation,
    the independent authorization labels and a reduction for epsilon.
    Losing the sole-interface premise includes passive DB disclosure,
    active control and loss of the secret. Additional information is charged
    in epsilon or excluded by C5 coverage. The cutoff commit is included. -/
def conditional (p : Policy) (t : History) : Prop :=
  ∀ s, s.slot.mechanism = .opq → p.opaqueEnabled s = true →
  ∀ H J horizon xs ε, Law xs → 0 ≤ ε →
    p.obs.c5Coverage t s H J horizon xs ε →
    (∀ x ∈ xs, Budgeted p s (measured p s x.path horizon) H J) →
    (∀ x ∈ xs, separated p s x.path = true) →
    let q := J * Q (p.B s) H
    probability xs (fun x => (measured p s x.path horizon).rows.any (success p s))
      ≤ min 1 (expectedMass xs q + ε)

def localCount (t : History) (dev : Device) (m : Method) (w : Window) : Nat :=
  (t.rows.filter fun row => match row.event with
    | .LocalUV d m' w' _ _ => d == dev && m == m' && w == w'
    | _ => false).length

/-- Earlier evidence is tied to the exact assertion occurrence. Permitted
    token use is separate from fresh local verification. -/
def Supported (p : Policy) (t : History) (i : Index) (o : Occurrence)
    (dev : Device) (m : Method) (w : Window) : Prop :=
  (∃ j a attempt, j ≤ i ∧ Has t j a (.LocalUV dev m w attempt .success) ∧
    p.obs.scopedAttempt t a o) ∨
  (∃ j a tok scope exp, j ≤ i ∧ Has t j a (.TokenAuthorized dev tok scope exp) ∧
    p.obs.scopedToken t a o)

/-- L613, L771. The coarse Supported projection is retained for LN4.
A token must itself link to a successful local attempt and be live at use. -/
def LocalEvidence (p : Policy) (t : History) (i : Index) (o : Occurrence)
    (dev : Device) (m : Method) (w : Window) : Prop :=
  (∃ j a attempt, j ≤ i ∧ Has t j a (.LocalUV dev m w attempt .success) ∧
    p.obs.scopedAttempt t a o) ∨
  (∃ j a tok scope exp k b attempt, j ≤ i ∧
    Has t j a (.TokenAuthorized dev tok scope exp) ∧ p.obs.scopedToken t a o ∧
    p.obs.localTime t o < exp ∧ k ≤ j ∧
    Has t k b (.LocalUV dev m w attempt .success) ∧ p.obs.supportsToken t b a)

def Challenges (p : Policy) (t : History) (s : Subject) : Prop :=
  (∀ i o ch why, Has t i o (.ChallengeInvalidated ch why) → p.obs.expiryReason why →
    ∀ j a run tok exp, j ≤ i → Has t j a (.ChallengeIssued s run ch tok exp) →
      exp ≤ p.obs.serverTime t o) ∧
  ∀ i o rx run ch key origin rp up uv,
    Has t i o (.AssertionAccepted rx s run ch key origin rp up uv) →
    up = true ∧ uv = true ∧ p.obs.boundAcceptance t o ∧ p.obs.verifiedInput t o ∧
    (∃ j a tok exp, j < i ∧ Has t j a (.ChallengeIssued s run ch tok exp) ∧
      p.obs.serverTime t o < exp) ∧
    (∀ j a rx' run' key' origin' rp' up' uv',
      Has t j a (.AssertionAccepted rx' s run' ch key' origin' rp' up' uv') → a = o)

/-- G5f, including the no-probability variant of A8. A8 describes the
    method, window, reset and recovery conditions separately from PI-F1.
    The local counter is independent of every server-side request. -/
def localVerification (p : Policy) (t : History) : Prop :=
  ∀ s, s.slot.mechanism = .fido → p.fidoEnabled s = true →
    p.obs.serverIntegrity t s → Challenges p t s ∧
    ∀ dev m w R U, p.obs.applicableLocal t s dev m w → p.obs.a8 dev m w R U →
      localCount t dev m w ≤ R ∧
      (∀ i o ch k input up uv, Has t i o (.AssertionIssued s ch k input up uv) →
       p.obs.honestAssertion t o dev m w → LocalEvidence p t i o dev m w) ∧
      (∀ u, U = some u → ∀ xs ε, Law xs → 0 ≤ ε →
       p.obs.c6Coverage t s dev m w xs ε →
       (∀ x ∈ xs, ¬p.obs.independentUsableToken x.path s dev m w) →
       probability xs (fun x => p.obs.unauthorizedAssertion x.path s dev m w) ≤ min 1 (u + ε))

/-- Explicit multi-window union bound. One law and a fixed list of windows,
    each with its own local bound and deviation. -/
def windowComposition (p : Policy) (t : History) : Prop :=
  ∀ s, s.slot.mechanism = .fido → p.fidoEnabled s = true →
  ∀ dev m (windows : List (Window × Rat × Rat)) xs, Law xs →
    (∀ x ∈ windows, ∃ R, p.obs.a8 dev m x.1 R (some x.2.1) ∧
      0 ≤ x.2.2 ∧ p.obs.c6Coverage t s dev m x.1 xs x.2.2 ∧
      ∀ trial ∈ xs, ¬p.obs.independentUsableToken trial.path s dev m x.1) →
    probability xs (fun trial =>
      windows.any fun x => p.obs.unauthorizedAssertion trial.path s dev m x.1)
      ≤ min 1 ((windows.map fun x => x.2.1 + x.2.2).sum)

/-! W1.7 adapter fixtures. These are projected observations, not generated
    executions. Each inner list is a single commit. IDs are assigned in order.
    Tests below inspect the data, not a purported reachability relation. -/
namespace Sample

def commits (es : List (List Event)) : History :=
  let tagged := es.zipIdx.flatMap fun (events, i) => events.map fun e => (i, e)
  ⟨tagged.zipIdx.map fun ((i, e), j) => ⟨⟨i⟩, ⟨j⟩, e⟩⟩

def peer : Peer := ⟨⟨0⟩, ⟨0⟩, ⟨0⟩, ⟨0⟩⟩
def opq : Subject := ⟨peer, ⟨peer.ctx, peer.client, .opq⟩, ⟨0⟩⟩
def fid : Subject := ⟨peer, ⟨peer.ctx, peer.client, .fido⟩, ⟨0⟩⟩

def cnt (a c h : Nat) : Count := ⟨⟨a⟩, c, h⟩
def charge (run a epoch : Nat) (src : Source := .login) : Charge :=
  ⟨opq, ⟨a⟩, ⟨run⟩, src, ⟨3⟩, ⟨run⟩, some ⟨epoch⟩, ⟨110⟩⟩

def pending (ch : Charge) (before after : Count) : List (List Event) :=
  [[.AttemptReserved ch before after], [.EvaluationReleased ch ⟨ch.run.val⟩]]

def close (ch : Charge) (before after : Count) : List (List Event) :=
  pending ch before after ++ [[.AttemptSettled ch .cancel after after]]

def finish (ch : Charge) (a : Count) : List Event :=
  [.KE3Checked opq ch.run true, .FactorCompleted opq ch.run ⟨0⟩ ⟨ch.run.val⟩,
   .AttemptSettled ch .success a (cnt 1 0 0)]

def free := close (charge 0 0 0) (cnt 0 0 0) (cnt 0 1 0)

def locked (deadline : Option Time) := free ++
  pending (charge 1 0 0) (cnt 0 1 0) (cnt 0 2 0) ++
  [[.AttemptSettled (charge 1 0 0) .cancel (cnt 0 2 0) (cnt 0 2 0),
    .Lock opq ⟨0⟩ deadline]]

def liftAdmin : List Event :=
  [.AdminUnlock opq ⟨0⟩ ⟨0⟩, .BudgetReopened opq ⟨1⟩ (cnt 0 2 0) (cnt 0 2 1)]

def admin := locked none ++ [liftAdmin]

def auto : List (List Event) := locked (some ⟨102⟩) ++
  [[.LockExpired opq ⟨0⟩ ⟨102⟩, .BudgetReopened opq ⟨2⟩ (cnt 0 2 0) (cnt 0 2 1)]]

def account := admin ++ pending (charge 2 0 1) (cnt 0 2 1) (cnt 0 3 1) ++
  [finish (charge 2 0 1) (cnt 0 3 1) ++ [.PolicyApplied peer ⟨1⟩ ⟨12⟩ false ⟨[]⟩]] ++
  close (charge 3 1 1) (cnt 1 0 0) (cnt 1 1 0)

def finalPending := admin ++ close (charge 2 0 1) (cnt 0 2 1) (cnt 0 3 1) ++
  pending (charge 3 0 1) (cnt 0 3 1) (cnt 0 4 1)

def blocked := finalPending ++
  [[.AttemptSettled (charge 3 0 1) .expiry (cnt 0 4 1) (cnt 0 4 1), .Block opq ⟨4⟩]]
def lastOk := finalPending ++ [finish (charge 3 0 1) (cnt 0 4 1)]

def race := free ++ pending (charge 1 0 0) (cnt 0 1 0) (cnt 0 2 0) ++ [[.Lock opq ⟨0⟩ none]]
def refusal : List (List Event) :=
  [[.RequestReceived peer.server ⟨0⟩ ⟨[65]⟩],
   [.Rejected ⟨0⟩ ⟨0⟩ ⟨0⟩, .PolicyApplied peer ⟨2⟩ ⟨0⟩ false ⟨[]⟩]]
def stale : List (List Event) :=
  [[.RequestReceived peer.server ⟨0⟩ ⟨[66]⟩], [.Rejected ⟨9⟩ ⟨0⟩ ⟨0⟩]]
def cancelFirst := race ++
  [liftAdmin ++ [.AttemptSettled (charge 1 0 0) .cancel (cnt 0 2 1) (cnt 0 2 1)]] ++ stale
def finishFirst := race ++ [finish (charge 1 0 0) (cnt 0 2 0)] ++ stale
def down : List (List Event) := locked none ++
  [[.RequestReceived peer.server ⟨0⟩ ⟨[67]⟩],
   [.Rejected ⟨7⟩ ⟨0⟩ ⟨0⟩, .PolicyApplied peer ⟨3⟩ ⟨7⟩ false ⟨[]⟩]]
def decreasing (i : Nat) := if i = 0 then 2 else 1

def independent : List (List Event) := [[.IndependentEvaluation opq.slot ⟨0⟩ ⟨4⟩ .registration]]
def covered := pending (charge 0 0 0 .registration) (cnt 0 0 0) (cnt 0 1 0)

def budget := Policy.nk Policy.experimentLimits

/-- Count by charge interval. Match each distinct released result to a
    reservation by the same subject, run, source, key and reservation ID. -/
def prefixCheck (t : History) (a : Interval) (B : Nat → Nat) : Bool :=
  let cs := reserved t opq a
  let rs := released t opq a
  decide (rs.length ≤ cs.length ∧ cs.length ≤ B (h t opq a)) &&
  rs.all (fun z => cs.contains z.1) &&
  decide ((rs.map (·.1.reservation)).Nodup) &&
  decide ((cs.map (·.reservation)).Nodup)

/-- Only intervals 0 and 1 occur in these fixtures. Check every distinct
    commit boundary (including the empty prefix), without splitting commits. -/
def allPrefixes (t : History) (B : Nat → Nat) : Bool :=
  let check := fun u => prefixCheck u ⟨0⟩ B && prefixCheck u ⟨1⟩ B
  check ⟨[]⟩ && t.rows.all fun row => check (through t row.idx)

def projection (es : List (List Event)) (i a : Nat) : Count :=
  let pre := through (commits es) ⟨i⟩
  cnt a (c pre opq ⟨a⟩) (h pre opq ⟨a⟩)

def eventAt (es : List (List Event)) (i : Nat) (e : Event) : Bool :=
  (commits es).rows.any fun row => row.idx == ⟨i⟩ && row.event == e

set_option maxHeartbeats 1500000 in
theorem G5o :
    Has (commits account) ⟨0⟩ ⟨0⟩ (.AttemptReserved (charge 0 0 0) (cnt 0 0 0) (cnt 0 1 0)) ∧
    Has (commits account) ⟨1⟩ ⟨1⟩ (.EvaluationReleased (charge 0 0 0) ⟨0⟩) ∧
    allPrefixes (commits account) budget = true ∧
    projection account 8 0 = cnt 0 3 1 ∧ projection account 9 1 = cnt 1 0 0 ∧
    projection account 12 1 = cnt 1 1 0 ∧
    eventAt account 9 (.FactorCompleted opq ⟨2⟩ ⟨0⟩ ⟨2⟩) = true ∧
    eventAt account 9 (.PolicyApplied peer ⟨1⟩ ⟨12⟩ false ⟨[]⟩) = true ∧
    owned (commits account) opq = true := by
  decide +kernel

/-- Instantiate the newest-first projection before and at the success
    in the existing reopened-account witness. -/
theorem countersCorrespondAccount :
    let t := commits account
    let before := through t ⟨8⟩
    let after := through t ⟨9⟩
    let old := activeAfter before opq ⟨8⟩
    let fresh := activeAfter after opq ⟨9⟩
    (old.val, h before opq old, c before opq old) = (0, 1, 3) ∧
      (fresh.val, h after opq fresh, c after opq fresh) = (1, 0, 0) := by
  constructor
  · exact counters_correspond_at (t := commits account) (s := opq) (u := ⟨8⟩)
      (completed := []) (reopened := [⟨6⟩]) (charged := [charge 2 0 1, charge 1 0 0, charge 0 0 0])
      ⟨rfl, rfl, rfl⟩ (by unfold UniqueCompletion; decide +kernel) rfl (by decide +kernel)
  · exact counters_correspond_at (t := commits account) (s := opq) (u := ⟨9⟩)
      (completed := [⟨9⟩]) (reopened := []) (charged := [])
      ⟨rfl, rfl, rfl⟩ (by unfold UniqueCompletion; decide +kernel) rfl (by decide +kernel)

/-- A reservation after the success, still labelled with the closed interval.
    Every recorded counter agrees, yet ownership fails. -/
def staleLabel := account ++ close (charge 4 0 1) (cnt 0 3 1) (cnt 0 4 1)
/-- A retransmitted release of an earlier charge after the success. -/
def lateRelease := account ++ [[.EvaluationReleased (charge 2 0 1) ⟨2⟩]]
/-- 30A: a reservation in the same commit as a completion of the subject. -/
def sharedReserve : List (List Event) :=
  [[.AttemptReserved (charge 1 0 0) (cnt 0 0 0) (cnt 0 1 0), .FactorCompleted opq ⟨5⟩ ⟨0⟩ ⟨5⟩]]

set_option maxHeartbeats 1500000 in
theorem G5owned :
    allPrefixes (commits staleLabel) budget = true ∧ owned (commits staleLabel) opq = false ∧
    owned (commits lateRelease) opq = true ∧
    r (commits lateRelease) opq ⟨0⟩ = r (commits account) opq ⟨0⟩ ∧
    r (commits lateRelease) opq ⟨1⟩ = r (commits account) opq ⟨1⟩ ∧
    owned (commits sharedReserve) opq = false ∧
    activeBefore (commits account) opq ⟨9⟩ = ⟨0⟩ ∧ activeAfter (commits account) opq ⟨9⟩ = ⟨1⟩ := by
  decide +kernel

attribute [local semireducible] Rat.add Rat.mul Rat.inv

def law16 : List Trial :=
  (List.range 16).map fun i => ⟨commits account, ⟨[]⟩, ⟨i⟩, (1 : Rat) / 16⟩

set_option maxHeartbeats 1500000 in
theorem G5p :
    (law16.map (·.weight)).sum = 1 ∧
    (law16.map (·.factor)).eraseDups.length = 16 ∧
    (law16.map (·.view)).eraseDups.length = 1 ∧
    Q budget 1 = 4 ∧ 2 * Q budget 1 = 8 ∧
    uniformMass 8 16 = (1 : Rat) / 2 ∧
    expectedMass law16 8 = (1 : Rat) / 2 := by
  decide +kernel

theorem G5free :
    eventAt free 2 (.AttemptSettled (charge 0 0 0) .cancel (cnt 0 1 0) (cnt 0 1 0)) = true ∧
    projection free 1 0 = cnt 0 1 0 ∧ projection free 2 0 = cnt 0 1 0 ∧
    allPrefixes (commits free) budget = true := by decide +kernel

theorem G5unlock :
    eventAt admin 5 (.Lock opq ⟨0⟩ none) = true ∧
    eventAt admin 6 (.AdminUnlock opq ⟨0⟩ ⟨0⟩) = true ∧
    projection admin 5 0 = cnt 0 2 0 ∧ projection admin 6 0 = cnt 0 2 1 ∧
    allPrefixes (commits admin) budget = true := by decide +kernel

theorem G5auto :
    eventAt auto 5 (.Lock opq ⟨0⟩ (some ⟨102⟩)) = true ∧
    eventAt auto 6 (.LockExpired opq ⟨0⟩ ⟨102⟩) = true ∧
    (commits auto).rows.any (fun row => match row.event with
      | .AdminUnlock .. => true | _ => false) = false ∧
    projection auto 6 0 = cnt 0 2 1 ∧ allPrefixes (commits auto) budget = true := by
  decide +kernel

theorem G5block :
    projection blocked 11 0 = cnt 0 4 1 ∧ projection blocked 12 0 = cnt 0 4 1 ∧
    eventAt blocked 12 (.Block opq ⟨4⟩) = true ∧
    eventAt blocked 12 (.AttemptSettled (charge 3 0 1) .expiry (cnt 0 4 1) (cnt 0 4 1)) = true ∧
    allPrefixes (commits blocked) budget = true := by decide +kernel

theorem G5last :
    projection lastOk 11 0 = cnt 0 4 1 ∧ projection lastOk 12 1 = cnt 1 0 0 ∧
    eventAt lastOk 12 (.AttemptSettled (charge 3 0 1) .success (cnt 0 4 1) (cnt 1 0 0)) = true ∧
    allPrefixes (commits lastOk) budget = true := by decide +kernel

theorem G5cancel :
    projection cancelFirst 5 0 = cnt 0 2 0 ∧ projection cancelFirst 8 0 = cnt 0 2 1 ∧
    eventAt cancelFirst 6 (.AttemptSettled (charge 1 0 0) .cancel (cnt 0 2 1) (cnt 0 2 1)) = true ∧
    eventAt cancelFirst 7 (.RequestReceived peer.server ⟨0⟩ ⟨[66]⟩) = true ∧
    eventAt cancelFirst 8 (.Rejected ⟨9⟩ ⟨0⟩ ⟨0⟩) = true ∧
    allPrefixes (commits cancelFirst) budget = true := by decide +kernel

theorem G5finish :
    projection finishFirst 5 0 = cnt 0 2 0 ∧ projection finishFirst 8 1 = cnt 1 0 0 ∧
    eventAt finishFirst 6 (.AttemptSettled (charge 1 0 0) .success (cnt 0 2 0) (cnt 1 0 0)) = true ∧
    eventAt finishFirst 7 (.RequestReceived peer.server ⟨0⟩ ⟨[66]⟩) = true ∧
    eventAt finishFirst 8 (.Rejected ⟨9⟩ ⟨0⟩ ⟨0⟩) = true ∧
    allPrefixes (commits finishFirst) budget = true := by decide +kernel

theorem G5down :
    projection down 5 0 = cnt 0 2 0 ∧ decreasing 1 < (projection down 5 0).charged ∧
    eventAt down 6 (.RequestReceived peer.server ⟨0⟩ ⟨[67]⟩) = true ∧
    eventAt down 7 (.Rejected ⟨7⟩ ⟨0⟩ ⟨0⟩) = true ∧
    projection down 7 0 = cnt 0 2 0 ∧ Q decreasing 1 = 2 ∧
    allPrefixes (commits down) decreasing = true := by decide +kernel

/-- Different references do not establish key independence. The external
    independence certificate is still required by Associated. -/
theorem G5other :
    eventAt independent 0 (.IndependentEvaluation opq.slot ⟨0⟩ ⟨4⟩ .registration) = true ∧
    (charge 0 0 0).key ≠ ⟨4⟩ ∧
    eventAt covered 1 (.EvaluationReleased (charge 0 0 0 .registration) ⟨0⟩) = true ∧
    projection covered 1 0 = cnt 0 1 0 ∧ allPrefixes (commits covered) budget = true ∧
    eventAt refusal 0 (.RequestReceived peer.server ⟨0⟩ ⟨[65]⟩) = true ∧
    eventAt refusal 1 (.Rejected ⟨0⟩ ⟨0⟩ ⟨0⟩) = true ∧
    r (commits refusal) opq ⟨0⟩ = 0 := by decide +kernel

/-- Two separate A-axis fixtures. The assertion key, signing key and
    session key are distinct, including in the authenticator-managed profile. -/
inductive ProfileChoice where
  | platform | managed

def device : ProfileChoice → Device
  | .platform => ⟨0⟩
  | .managed => ⟨1⟩

def csk : ProfileChoice → KeyRef
  | .platform => ⟨1⟩
  | .managed => ⟨2⟩

def assertionKey : KeyRef := ⟨3⟩
def sess : Session := ⟨peer.ctx, 1⟩
def binding : Binding := ⟨fid, ⟨0⟩, ⟨0⟩, ⟨0⟩, ⟨100⟩, ⟨140⟩, ⟨0⟩, ⟨4⟩⟩
def one (a : ProfileChoice) : Request :=
  ⟨peer, csk a, some sess, .two, ⟨1⟩, ⟨1⟩, ⟨[65]⟩, ⟨[66]⟩, ⟨[67]⟩, ⟨100⟩⟩

def issue : Event := .ChallengeIssued fid ⟨0⟩ ⟨1⟩ ⟨2⟩ ⟨110⟩
def uv (a : ProfileChoice) : Event := .LocalUV (device a) ⟨0⟩ ⟨0⟩ ⟨0⟩ .success
def assertion : Event := .AssertionIssued fid ⟨1⟩ assertionKey ⟨[75]⟩ true true
def acceptAssertion (id : Nat) : Event :=
  .AssertionAccepted ⟨id⟩ fid ⟨0⟩ ⟨1⟩ assertionKey ⟨0⟩ ⟨0⟩ true true

def localCase (a : ProfileChoice) (reuse : Bool) : List (List Event) :=
  [[issue], [uv a]] ++
  (if reuse then [[.TokenAuthorized (device a) ⟨3⟩ ⟨0⟩ ⟨105⟩]] else []) ++
  [[assertion], [.RequestReceived peer.server ⟨0⟩ ⟨[70]⟩],
   [acceptAssertion (if reuse then 4 else 3), .FactorCompleted fid ⟨0⟩ ⟨0⟩ ⟨0⟩,
    .SessionCreated sess binding]] ++
  (if reuse then [] else
    [[.ClientSend (one a) ⟨[72]⟩ ⟨[71]⟩], [.RequestReceived peer.server ⟨0⟩ ⟨[71]⟩],
     [.ServiceAccepted ⟨8⟩ (one a) (some ⟨0⟩) ⟨100⟩]])

def expired (_a : ProfileChoice) : List (List Event) :=
  [[.RunOpened fid ⟨0⟩ ⟨0⟩ ⟨0⟩ ⟨110⟩, issue],
   [.ChallengeInvalidated ⟨1⟩ ⟨0⟩],
   [.RequestReceived peer.server ⟨0⟩ ⟨[73]⟩],
   [.Rejected ⟨3⟩ ⟨0⟩ ⟨0⟩]]

def acceptCount (t : History) : Nat :=
  (t.rows.filter fun row => match row.event with
    | .AssertionAccepted _ who _ ch .. => who == fid && ch == ⟨1⟩
    | _ => false).length

def localChecks (a : ProfileChoice) (reuse : Bool) : Bool :=
  let es := localCase a reuse
  let t := commits es
  let base := if reuse then 3 else 2
  decide (assertionKey ≠ csk a ∧ assertionKey ≠ binding.key) &&
    eventAt es 0 issue && eventAt es 1 (uv a) && eventAt es base assertion &&
    eventAt es (base + 2) (acceptAssertion (base + 1)) &&
    eventAt es (base + 2) (.SessionCreated sess binding) &&
    decide (localCount t (device a) ⟨0⟩ ⟨0⟩ = 1 ∧ localCount t (device a) ⟨0⟩ ⟨0⟩ ≤ 3) &&
    decide (acceptCount t = 1)

theorem G5f (a : ProfileChoice) :
    localChecks a false = true ∧
    Has (commits (localCase a false)) ⟨2⟩ ⟨2⟩ assertion ∧
    Has (commits (localCase a false)) ⟨4⟩ ⟨4⟩ (acceptAssertion 3) ∧
    eventAt (localCase a false) 7 (.ServiceAccepted ⟨8⟩ (one a) (some ⟨0⟩) ⟨100⟩) = true := by
  cases a <;> decide +kernel

theorem G5token (a : ProfileChoice) :
    localChecks a true = true ∧
    Has (commits (localCase a true)) ⟨2⟩ ⟨2⟩ (.TokenAuthorized (device a) ⟨3⟩ ⟨0⟩ ⟨105⟩) ∧
    Has (commits (localCase a true)) ⟨3⟩ ⟨3⟩ assertion ∧
    Has (commits (localCase a true)) ⟨5⟩ ⟨5⟩ (acceptAssertion 4) := by
  cases a <;> decide +kernel

theorem G5expired (a : ProfileChoice) :
    eventAt (expired a) 0 issue = true ∧ eventAt (expired a) 1 (.ChallengeInvalidated ⟨1⟩ ⟨0⟩) = true ∧
    eventAt (expired a) 2 (.RequestReceived peer.server ⟨0⟩ ⟨[73]⟩) = true ∧
    eventAt (expired a) 3 (.Rejected ⟨3⟩ ⟨0⟩ ⟨0⟩) = true ∧
    acceptCount (commits (expired a)) = 0 := by
  cases a <;> decide +kernel

theorem local_without_request (a : ProfileChoice) :
    localCount (fixture [uv a]) (device a) ⟨0⟩ ⟨0⟩ = 1 := by cases a <;> decide +kernel

/-- A finite input contract for the witness only. This design fixes the
    authorization labels, exposure schedule and law before selection.
    It witnesses the C5 interface shape on a synthetic experiment, without
    asserting that any implementation realizes C5 or a zero reduction loss.
    Other semantic fields remain external and are never assumed conforming. -/
def inputs (ext : PolicyFacts) : Policy :=
  recommended { ext with
    authorized := fun _ _ => true
    exposure := fun s ctx snap =>
      if s != opq || ctx != peer.ctx then none else
      match snap.items.contains ⟨70⟩, snap.items.contains ⟨71⟩ with
      | true, true => some .combined
      | true, false => some .records
      | false, true => some .oprf
      | false, false => none
    factorAffected := fun s target _ => target.ctx == s.peer.ctx
    controlAffected := fun s ctx _ => ctx == s.peer.ctx
    unchargedInstalled := fun _ _ _ => false
    localTime := fun _ _ => ⟨100⟩
    supportsToken := fun _ b a => b = ⟨1⟩ ∧ a = ⟨2⟩
    c5Coverage := fun _ s H J horizon xs ε =>
      s = opq ∧ H = 1 ∧ J = 2 ∧ horizon = ⟨12⟩ ∧ xs = law16 ∧ ε = 0
    serverIntegrity := fun t _ => t.rows.all (fun row =>
      match row.event with | .ServerControl .. => false | _ => true) = true
    applicableLocal := fun _ s _ m w => s = fid ∧ m = ⟨0⟩ ∧ w = ⟨0⟩
    a8 := fun _ m w R U => m = ⟨0⟩ ∧ w = ⟨0⟩ ∧ R = 3 ∧ U = none
    scopedAttempt := fun _ src assertionId => src = ⟨1⟩ ∧ assertionId = ⟨2⟩
    scopedToken := fun _ src assertionId => src = ⟨2⟩ ∧ assertionId = ⟨3⟩ ∧ (100 : Nat) < 105
    honestAssertion := fun _ id _ m w => (id = ⟨2⟩ ∨ id = ⟨3⟩) ∧ m = ⟨0⟩ ∧ w = ⟨0⟩ }

theorem disclosureClasses (ext : PolicyFacts) :
    let p := inputs ext
    let leak := fun xs => Event.DBLeak peer.ctx ⟨xs⟩
    p.obs.exposure opq peer.ctx ⟨[⟨70⟩]⟩ = some .records ∧
    p.obs.exposure opq peer.ctx ⟨[⟨71⟩]⟩ = some .oprf ∧
    p.obs.exposure opq peer.ctx ⟨[⟨70⟩, ⟨71⟩]⟩ = some .combined ∧
    [leak [⟨70⟩], leak [⟨71⟩], leak [⟨70⟩, ⟨71⟩],
     .LeakFactor default default, .ServerControl peer.ctx default].all
      (disclosure p opq) = true ∧
    disclosure p opq (.LongTermExposure default default ⟨[⟨81⟩]⟩ ⟨[]⟩) = false ∧
    disclosure p opq (.ExtractDevice default ⟨50⟩) = false := by
  exact ⟨rfl,rfl,rfl,rfl,rfl,rfl⟩

theorem unchargedCut (ext : PolicyFacts) :
    let p := inputs ext
    let bad := {p with obs := {p.obs with unchargedInstalled := fun _ _ row => row.id == ⟨0⟩}}
    let t := fixture [.EvaluationReleased (charge 0 0 0) ⟨0⟩, .ServerControl peer.ctx default]
    (measured bad opq t ⟨1⟩).rows.length = 1 ∧
    (measured p opq t ⟨1⟩).rows.length = 2 := by exact ⟨rfl,rfl⟩

def isLift (x : Row) : Bool :=
  match x.event with | .BudgetReopened .. => true | _ => false

theorem h_le_lifts (t : History) (s : Subject) (a : Interval) :
    h t s a ≤ (t.rows.filter isLift).length := by
  unfold h
  induction t.rows with
  | nil => exact Nat.le_refl _
  | cons x xs ih =>
    rw [List.filter_cons, List.filter_cons]
    split
    · rename_i who reason before after heq
      have lift : isLift x = true := by simp [isLift, heq]
      rw [ite_eq_left lift]
      split
      · exact Nat.succ_le_succ ih
      · exact Nat.le_succ_of_le ih
    · simp only [Bool.false_eq_true, ite_false]
      split
      · exact Nat.le_succ_of_le ih
      · exact ih

theorem G5o_antecedent (ext : PolicyFacts) :
    let p := inputs ext
    opq.slot.mechanism = .opq ∧ p.opaqueEnabled opq = true ∧
    p.obs.serverIntegrity (through (commits account) ⟨12⟩) opq ∧
    Has (through (commits account) ⟨12⟩) ⟨1⟩ ⟨1⟩ (.EvaluationReleased (charge 0 0 0) ⟨0⟩) ∧
    r (commits account) opq ⟨0⟩ = 3 ∧ r (commits account) opq ⟨1⟩ = 1 ∧
    allPrefixes (commits account) budget = true :=
  ⟨rfl, rfl, rfl, by decide +kernel, rfl, rfl, G5o.2.2.1⟩

theorem G5p_antecedent (ext : PolicyFacts) :
    let p := inputs ext
    opq.slot.mechanism = .opq ∧ p.opaqueEnabled opq = true ∧
    Law law16 ∧ (0 : Rat) ≤ 0 ∧
    p.obs.c5Coverage (commits account) opq 1 2 ⟨12⟩ law16 0 ∧
    (∀ x ∈ law16, Budgeted p opq (measured p opq x.path ⟨12⟩) 1 2) ∧
    (∀ x ∈ law16, separated p opq x.path = true) ∧
    expectedMass law16 (2 * Q (p.B opq) 1) = (1 : Rat) / 2 := by
  refine ⟨rfl, rfl, ⟨?_, G5p.1⟩, by decide +kernel,
          ⟨rfl, rfl, rfl, rfl, rfl, rfl⟩, ?_, ?_, G5p.2.2.2.2.2.2⟩
  · intro x hx
    obtain ⟨_, _, rfl⟩ := List.mem_map.mp hx
    exact (by decide +kernel : (0 : Rat) ≤ 1 / 16)
  · intro x hx
    obtain ⟨_, _, rfl⟩ := List.mem_map.mp hx
    constructor
    · intro a
      exact Nat.le_trans (h_le_lifts _ _ _) (Nat.le_refl 1)
    · exact Nat.le_refl 2
  · intro x hx
    obtain ⟨_, _, rfl⟩ := List.mem_map.mp hx
    rfl

theorem G5f_antecedent (ext : PolicyFacts) (a : ProfileChoice) (reuse : Bool) :
    let p := inputs ext
    let t := commits (localCase a reuse)
    let id := if reuse then 3 else 2
    fid.slot.mechanism = .fido ∧ p.fidoEnabled fid = true ∧
    p.obs.serverIntegrity t fid ∧ p.obs.applicableLocal t fid (device a) ⟨0⟩ ⟨0⟩ ∧
    p.obs.a8 (device a) ⟨0⟩ ⟨0⟩ 3 none ∧
    Has t ⟨id⟩ ⟨id⟩ assertion ∧ p.obs.honestAssertion t ⟨id⟩ (device a) ⟨0⟩ ⟨0⟩ ∧
    LocalEvidence p t ⟨id⟩ ⟨id⟩ (device a) ⟨0⟩ ⟨0⟩ ∧ localCount t (device a) ⟨0⟩ ⟨0⟩ ≤ 3 := by
  cases reuse
  · refine ⟨rfl, rfl, rfl, ⟨rfl,rfl,rfl⟩, ⟨rfl,rfl,rfl,rfl⟩,
            (G5f a).2.1, ⟨.inl rfl,rfl,rfl⟩, .inl ?_, ?_⟩
    · exact ⟨⟨1⟩, ⟨1⟩, ⟨0⟩, by decide, by cases a <;> decide +kernel, rfl, rfl⟩
    · cases a <;> decide +kernel
  · refine ⟨rfl, rfl, rfl, ⟨rfl,rfl,rfl⟩, ⟨rfl,rfl,rfl,rfl⟩,
            (G5token a).2.2.1, ⟨.inr rfl,rfl,rfl⟩, .inr ?_, ?_⟩
    · exact ⟨⟨2⟩, ⟨2⟩, ⟨3⟩, ⟨0⟩, ⟨105⟩, ⟨1⟩, ⟨1⟩, ⟨0⟩, by decide, (G5token a).2.1,
        ⟨rfl, rfl, by decide⟩, (by decide : 100 < 105), by decide,
        by cases a <;> decide +kernel, rfl, rfl⟩
    · cases a <;> decide +kernel

/-- L767 rule A, first case. An unauthorized success in the same commit as an
    uncharged evaluation under the installed key stays in the measured history. -/
theorem sharedUncharged (ext : PolicyFacts) :
    let p := inputs ext
    let o := {p.obs with authorized := fun _ _ => false}
    let bad := {p with obs := {o with unchargedInstalled := fun _ _ row => row.id == ⟨0⟩}}
    let t := commits [[.EvaluationReleased (charge 0 0 0) ⟨0⟩,
      .FactorCompleted opq ⟨0⟩ ⟨0⟩ ⟨0⟩]]
    separated bad opq t = true ∧
    (measured bad opq t ⟨0⟩).rows.any (success bad opq) = true := by
  exact ⟨rfl, rfl⟩

/-- The shared uncharged cutoff witness measures one interval, including
    the commit that contains the unauthorized completion. -/
theorem budgetedSharedUncharged (ext : PolicyFacts) (J : Nat) :
    let p := inputs ext
    let o := {p.obs with authorized := fun _ _ => false}
    let bad : Policy := {p with obs := {o with unchargedInstalled := fun _ _ row => row.id == ⟨0⟩}}
    let t := commits [[.EvaluationReleased (charge 0 0 0) ⟨0⟩,
      .FactorCompleted opq ⟨0⟩ ⟨0⟩ ⟨0⟩]]
    Budgeted bad opq (measured bad opq t ⟨0⟩) 0 J ↔ 1 ≤ J := by
  dsimp only
  let p := inputs ext
  let o := {p.obs with authorized := fun _ _ => false}
  let bad : Policy := {p with obs := {o with unchargedInstalled := fun _ _ row => row.id == ⟨0⟩}}
  let release : Event := .EvaluationReleased (charge 0 0 0) ⟨0⟩
  let done : Event := .FactorCompleted opq ⟨0⟩ ⟨0⟩ ⟨0⟩
  let t := commits [[release, done]]
  let cut : Row := ⟨⟨0⟩, ⟨1⟩, done⟩
  have observed : cut ∈ (measured bad opq t ⟨0⟩).rows := by
    change cut ∈ [⟨⟨0⟩, ⟨0⟩, release⟩, cut]
    simp
  change Budgeted bad opq (measured bad opq t ⟨0⟩) 0 J ↔ 1 ≤ J
  rw [budgeted_at_success (by unfold UniqueCompletion; decide +kernel : UniqueCompletion t opq) observed rfl]
  exact ⟨And.right, fun bound => ⟨fun _ => Nat.le_refl 0, bound⟩⟩

/-- L767 rule A, second case. Server control and factor disclosure never share a
    commit with a completion, authorized or not. In an earlier commit of its own,
    server control ends the measured history before the success. -/
theorem separatedDisclosure (ext : PolicyFacts) :
    let p := inputs ext
    let bad := {p with obs := {p.obs with authorized := fun _ _ => false}}
    let done : Event := .FactorCompleted opq ⟨0⟩ ⟨0⟩ ⟨0⟩
    let ctl : Event := .ServerControl peer.ctx default
    let leak : Event := .LeakFactor default default
    separated bad opq (commits [[ctl, done]]) = false ∧
    separated p opq (commits [[ctl, done]]) = false ∧
    separated bad opq (commits [[leak, done]]) = false ∧
    separated bad opq (commits [[ctl], [done]]) = true ∧
    (measured bad opq (commits [[ctl], [done]]) ⟨1⟩).rows.any (success bad opq) = false ∧
    (measured bad opq (commits [[ctl, done]]) ⟨0⟩).rows.any (success bad opq) = true := by
  exact ⟨rfl, rfl, rfl, rfl, rfl, rfl⟩

end Sample
end Statements.G5
