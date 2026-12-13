import Spike.Protocol

/-! V1 slice only. Occurrences are identified by their strict history.
    The index of an occurrence with history b is b.length. -/
namespace Spike
variable {p : Policy} {pw : Client → Nat} {f : Bool} {t b a : History} {e g : Event}

def Occurs (t : History) (e : Event) (b : History) : Prop := ∃ later, t = later ++ e :: b

theorem locate (h : e ∈ t) : ∃ b, Occurs t e b := by
  obtain ⟨l, r, h⟩ := List.append_of_mem h
  exact ⟨r, l, h⟩

theorem Occurs.member (o : Occurs t e b) : e ∈ t := by
  obtain ⟨l, rfl⟩ := o
  simp

theorem Occurs.sub (o : Occurs t e b) (h : g ∈ b) : g ∈ t := by
  obtain ⟨l, rfl⟩ := o
  simp [h]

theorem Occurs.before (o : Occurs t e b) : b.length < t.length := by
  obtain ⟨l, rfl⟩ := o
  simp; omega

theorem Occurs.trans (o : Occurs t e b) (i : Occurs b g a) : Occurs t g a := by
  obtain ⟨l, rfl⟩ := o
  obtain ⟨m, rfl⟩ := i
  exact ⟨l ++ e :: m, by simp⟩

theorem Occurs.step (o : Occurs t e b) (h : Valid p pw f t) :
    Valid p pw f b ∧ Enabled p pw f b e := by
  obtain ⟨l, rfl⟩ := o
  induction l with
  | nil => cases h with | next v s => exact ⟨v, s⟩
  | cons _ _ ih => cases h with | next v _ => exact ih v

theorem Occurs.order (o : Occurs t e b) (i : Occurs t g a) :
    e ∈ a ∨ g ∈ b ∨ (e = g ∧ b = a) := by
  obtain ⟨l, rfl⟩ := o
  obtain ⟨m, eq⟩ := i
  induction l generalizing m with
  | nil =>
    cases m with
    | nil => exact .inr (.inr (List.cons.inj eq))
    | cons x xs =>
      have h := (List.cons.inj eq).2
      right; left; simp [h]
  | cons x xs ih =>
    cases m with
    | nil =>
      have h := (List.cons.inj eq).2
      left; simp [← h]
    | cons _ _ => exact ih _ (List.cons.inj eq).2

theorem unique_session (v : Valid p pw f t)
    (x : Event.establish c ep r s sh m u ∈ t)
    (y : Event.establish j ep' r' s sh' m' u' ∈ t) :
    c = j ∧ ep = ep' ∧ r = r' ∧ sh = sh' ∧ m = m' ∧ u = u' := by
  obtain ⟨_, a⟩ := locate x
  obtain ⟨_, b⟩ := locate y
  rcases a.order b with h | h | ⟨eq, _⟩
  · cases (b.step v).2 with
    | establish _ _ _ fresh _ => exact False.elim (fresh _ _ ⟨_, _, _, _, h⟩)
  · cases (a.step v).2 with
    | establish _ _ _ fresh _ => exact False.elim (fresh _ _ ⟨_, _, _, _, h⟩)
  · simpa using eq

theorem unique_record (v : Valid p pw f t) (x : Occurs t (.record s c d n) b)
    (y : Occurs t (.record s' c d' n) a) : s = s' ∧ d = d' ∧ b = a := by
  rcases x.order y with h | h | ⟨eq, same⟩
  · cases (y.step v).2 with
    | record _ fresh => exact False.elim (fresh.1 _ _ h)
  · cases (x.step v).2 with
    | record _ fresh => exact False.elim (fresh.1 _ _ h)
  · simp_all

theorem no_cross_reuse (v : Valid p pw f t) (x : Occurs t (.record s c d n) b)
    (ep r : Nat) : Event.reserve c ep r n ∉ t := by
  intro hm
  obtain ⟨_, y⟩ := locate hm
  rcases x.order y with h | h | ⟨eq, _⟩
  · cases (y.step v).2 with
    | reserve _ _ _ fresh _ => exact fresh.1 _ _ h
  · cases (x.step v).2 with
    | record _ fresh => exact fresh.2 _ _ h
  · contradiction

theorem ticket_recorded (h : ticket c n t = some (s, d)) :
    Event.record s c d n ∈ t := by
  induction t with
  | nil => contradiction
  | cons a t ih =>
    cases a <;> simp only [ticket] at h
    all_goals try exact List.mem_cons_of_mem _ (ih h)
    all_goals split at h <;> simp_all <;> grind

theorem ticket_unspent (v : Valid p pw f t) (h : ticket c n t = some (s, d)) :
    ∀ x y, Event.accept x c y n ∉ t := by
  induction v with
  | empty => contradiction
  | @next t e v step ih =>
    intro x y mem
    rcases List.mem_cons.mp mem with eq | hm
    · subst e
      simp [ticket] at h
    cases e <;> simp only [ticket] at h
    all_goals try exact ih h x y hm
    case record =>
      split at h
      · rename_i eq
        obtain ⟨rfl, rfl⟩ := eq
        obtain ⟨_, o⟩ := locate hm
        cases step with
        | record _ fresh =>
          cases (o.step v).2 with
          | accept _ wait => exact fresh.1 _ _ (o.sub (ticket_recorded wait))
      · exact ih h x y hm
    case accept =>
      split at h
      · contradiction
      · exact ih h x y hm

theorem unique_accept (v : Valid p pw f t) (x : Occurs t (.accept s c d n) b)
    (y : Occurs t (.accept s' c d' n) a) : s = s' ∧ d = d' ∧ b = a := by
  rcases x.order y with h | h | ⟨eq, same⟩
  · cases (y.step v).2 with
    | accept _ wait => exact False.elim (ticket_unspent (y.step v).1 wait _ _ h)
  · cases (x.step v).2 with
    | accept _ wait => exact False.elim (ticket_unspent (x.step v).1 wait _ _ h)
  · simp_all

theorem continuation {q : Pending} (h : pending c t = some q) :
    ∃ a ∈ t, change a = some (c, some q) := by
  induction t with
  | nil => contradiction
  | cons e t ih =>
    rw [pending] at h
    cases he : change e with
    | none =>
      simp only [he] at h
      obtain ⟨a, ha, hc⟩ := ih h
      exact ⟨a, List.mem_cons_of_mem _ ha, hc⟩
    | some a =>
      obtain ⟨j, o⟩ := a
      by_cases hj : c = j
      · subst j
        simp [he] at h
        exact ⟨e, by simp, by rw [he, h]⟩
      · simp [he, hj] at h
        obtain ⟨a, ha, hc⟩ := ih h
        exact ⟨a, List.mem_cons_of_mem _ ha, hc⟩

theorem confirmed (h : pending c t = some (.confirmed ep r)) :
    Event.factor c ep r true ∈ t := by
  obtain ⟨e, he, hc⟩ := continuation h
  cases e <;> simp [change] at hc
  split at hc <;> simp_all

theorem trial_pending (h : pending c t = some (.trial ep r)) :
    Event.trial c ep r ∈ t := by
  obtain ⟨e, he, hc⟩ := continuation h
  cases e <;> simp [change] at hc
  all_goals first | (split at hc <;> simp_all) | (obtain ⟨rfl, rfl, rfl⟩ := hc; exact he)

/-- Every ideal evaluation is charged earlier and spends a credit
    at release. The limit is computed from this policy's reopening history. -/
theorem charged_guess (v : Valid p pw f t) (o : Occurs t (.guess c ep r x ok) b) :
    (ok = true ↔ x = pw c) ∧ 0 < (account p c b).unreleased ∧
    ∃ a, Occurs b (.trial c ep r) a ∧
      (account p c a).charged < p.B (account p c a).h ∧
      (account p c (.trial c ep r :: a)).charged = (account p c a).charged + 1 := by
  obtain ⟨vb, step⟩ := o.step v
  cases step with
  | guess waiting release result _ =>
    obtain ⟨a, earlier⟩ := locate (trial_pending waiting)
    refine ⟨by simp [result], p.release_credit (account_ok p c b) _ rfl release,
      a, earlier, ?_⟩
    cases (earlier.step vb).2 with
    | trial _ ok =>
      refine ⟨p.eval_lt (account_ok p c a) _ rfl ok, ?_⟩
      simpa [account, actions, applyAll] using p.eval_charged _ rfl ok

end Spike
