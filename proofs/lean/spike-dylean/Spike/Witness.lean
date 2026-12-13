import Spike.Goals

/-! V1 slice only. Kernel-reduced witnesses with the recommended policy.
    No native execution, extra axioms or abstract existence assumptions. -/
namespace Spike.Example
open Client

def p := recommended 3 6
def password : Client → Nat | .C1 => 11 | .C2 => 22 | .M => 33

def request : History := [.send1 C1 0 1 4]
def reservedRun : History := .reserve C1 0 1 4 :: request
def responseSent : History := .reply C1 0 1 4 2 :: reservedRun
def confirmedRun : History := .factor C1 0 1 true :: responseSent
def created : History := .establish C1 0 1 7 false true 40 :: confirmedRun
def mixed : History := .rejected [] :: .send1 M 6 1 12 :: .send1 C2 5 1 11 :: created
def sent : History := .send2 C1 7 9 10 8 :: mixed
def cached : History := .record 7 C1 9 10 :: sent
def run : History := .accept 7 C1 9 10 :: cached

theorem setup (f : Bool) : Valid p password f created := by
  have v1 : Valid p password f request := .next .empty .send1
  have v2 : Valid p password f reservedRun := .next v1
    (.reserve ⟨0, know_output (e := .send1 C1 0 1 4) (by simp [request]) .one⟩
      rfl rfl (by simp [Unused, request]) rfl)
  have v3 : Valid p password f responseSent := .next v2 (.reply rfl rfl)
  have v4 : Valid p password f confirmedRun := .next v3 (.factor (n := 4) rfl rfl)
  apply Valid.next v4
  apply Enabled.establish rfl rfl
  · simp [Binding, Hit, confirmedRun, responseSent, reservedRun, request]
  · simp [Fresh, Opened, confirmedRun, responseSent, reservedRun, request]
  · decide

theorem witness_live : Live mixed 7 C1 ∧ Live sent 7 C1 ∧ Live cached 7 C1 := by
  refine ⟨⟨⟨0, 1, false, true, 40, ?_, by decide⟩, by decide⟩,
          ⟨⟨0, 1, false, true, 40, ?_, by decide⟩, by decide⟩,
          ⟨⟨0, 1, false, true, 40, ?_, by decide⟩, by decide⟩⟩ <;> decide

theorem witness_checked {t : History} (f : Bool)
    (live : Live t 7 C1) (hm : Event.send2 C1 7 9 10 8 ∈ t) :
    Checked f t 7 C1 9 10 :=
  ⟨live, rfl, C1, .pub 8, know_output hm .two, fun _ => rfl⟩

theorem honest_run (f : Bool) : Valid p password f run := by
  have vm : Valid p password f mixed :=
    .next (.next (.next (setup f) .send1) .send1) .rejected
  have vs : Valid p password f sent := .next vm (.send2 witness_live.1)
  have vr : Valid p password f cached := .next vs
    (.record (witness_checked f witness_live.2.1 (by decide))
      (by simp [Unused, sent, mixed, created, confirmedRun, responseSent, reservedRun, request]))
  exact .next vr (.accept (witness_checked f witness_live.2.2 (by decide)) rfl)

def accepted : Acceptance run :=
  ⟨cached, C1, 7, 9, 10, ⟨[], rfl⟩, by simp [CanSign, Device]; decide, by decide⟩

theorem ordinary : Ordinary run C1 7 := by
  refine ⟨by decide, by decide, by decide, 0, 1, false, 40, confirmedRun,
    ⟨[.accept 7 C1 9 10, .record 7 C1 9 10, .send2 C1 7 9 10 8, .rejected [],
      .send1 M 6 1 12, .send1 C2 5 1 11], rfl⟩, ?_⟩
  simp [Hit, confirmedRun, responseSent, reservedRun, request]

theorem nonvacuity :
    (∃ x : Acceptance run, ∃ y : Emission run, Corresponds x y) ∧
    Event.reserve C1 0 1 4 ∈ run ∧ Event.reply C1 0 1 4 2 ∈ run ∧
    Event.factor C1 0 1 true ∈ run ∧ Event.establish C1 0 1 7 false true 40 ∈ run ∧
    Event.record 7 C1 9 10 ∈ run ∧ Event.accept 7 C1 9 10 ∈ run ∧
    ¬ Knows run (.key 7) ∧ ¬ Knows run (cek 7) ∧ ¬ Knows run (.datum 7 9) :=
  ⟨⟨accepted, earlier_send (honest_run true) accepted⟩, by decide, by decide, by decide,
    by decide, by decide, by decide, (G3s (honest_run true) ordinary).1,
    (G3s (honest_run true) ordinary).2, private_data (honest_run true) ordinary _⟩

theorem both_modes :
    (∃ e ∈ run, dispatch e = some (.one, 0, .create)) ∧
    (∃ e ∈ run, dispatch e = some (.two, 1, .sign)) ∧ route .one 1 = none :=
  ⟨⟨.reserve C1 0 1 4, by decide, rfl⟩, ⟨.accept 7 C1 9 10, by decide, rfl⟩, rfl⟩

theorem wire_received :
    ∃ x, HandlerStep wireFixture wireInput = some x ∧ Knows sent x :=
  ⟨_, wire_nonempty.2, know_output (e := .send2 C1 7 9 10 8) (by decide) .two⟩

/-- An eligible honest send is present even in the flag-off witness. -/
theorem unfixed_protected :
    Valid p password false run ∧ ∃ k, Event.send2 C1 7 9 10 k ∈ cached := by
  have v := honest_run false
  have vb := (accepted.atIndex.step v).1
  refine ⟨v, protected_origin vb (witness_checked false witness_live.2.2 (by decide)) ?_⟩
  intro h
  exact unexposed v ordinary (by
    rcases h with ctrl | rev | ⟨j, ep, r, m, u, hm⟩
    · exact .inl (List.mem_cons_of_mem _ ctrl)
    · exact .inr (.inl (List.mem_cons_of_mem _ rev))
    · exact .inr (.inr ⟨j, ep, r, m, u, List.mem_cons_of_mem _ hm⟩))

/-- The insider uses its own registered ideal credential. -/
theorem policy_witness :
    Valid p password true [.guess M 0 1 33 true, .trial M 0 1] ∧
    (account p M [.trial M 0 1]).charged = 1 :=
  ⟨.next (.next .empty (.trial rfl rfl)) (.guess rfl rfl rfl rfl), rfl⟩

/-- The fixed correspondence includes a qualifying acceptance even with a
    disclosed key and an interleaving between insertion and acceptance. -/
def disclosed := Event.reveal 7 :: cached
def retained := Event.accept 7 C1 9 10 :: disclosed

theorem disclosed_witness :
    Valid p password true retained ∧ Knows disclosed (cek 7) ∧
      (∃ a : Acceptance retained, a.pre = disclosed) := by
  have vc : Valid p password true cached := (accepted.atIndex.step (honest_run true)).1
  have vd : Valid p password true disclosed := .next vc (.reveal witness_live.2.2)
  have live : Live disclosed 7 C1 :=
    ⟨⟨0, 1, false, true, 40, by decide, by decide⟩, by decide⟩
  exact ⟨.next vd (.accept (witness_checked true live (by decide)) rfl),
    know_op (.kdf (know_output (e := .reveal 7) (by decide) .reveal)),
    ⟨⟨disclosed, C1, 7, 9, 10, ⟨[], rfl⟩, by simp [CanSign, Device]; decide, by decide⟩, rfl⟩⟩

/-- Server-side acceptance is reachable for the registered insider's
    own session, with both policy and replay checks active. -/
def own : History :=
  [.establish M 0 1 17 true true 40, .factor M 0 1 true, .reply M 0 1 4 2,
   .reserve M 0 1 4, .send1 M 0 1 4]
def ownSent := Event.send2 M 17 9 10 5 :: own
def ownCached := Event.record 17 M 9 10 :: ownSent

theorem insider_run (f : Bool) : Valid p password f (.accept 17 M 9 10 :: ownCached) := by
  have v1 : Valid p password f [.send1 M 0 1 4] := .next .empty .send1
  have v2 := Valid.next v1 (Enabled.reserve (c := M) (ep := 0) (r := 1) (n := 4)
    ⟨0, know_output (e := .send1 M 0 1 4) (by simp) .one⟩ rfl rfl (by simp [Unused]) rfl)
  have v3 := Valid.next v2 (Enabled.reply (c := M) (ep := 0) (r := 1) (n := 4) rfl rfl)
  have v4 := Valid.next v3 (Enabled.factor (c := M) (ep := 0) (r := 1) (n := 4) rfl rfl)
  have vo : Valid p password f own := .next v4
    (.establish rfl rfl (by simp [Binding]) (by simp [Fresh, Opened]) (by decide))
  have vs : Valid p password f ownSent := .next vo
    (.send2 ⟨⟨0, 1, true, true, 40, by decide, by decide⟩, by decide⟩)
  have check : ∀ t : History, Live t 17 M → Event.send2 M 17 9 10 5 ∈ t →
      Checked f t 17 M 9 10 :=
    fun _ h hm => ⟨h, rfl, M, .pub 5, know_output hm .two, fun _ => rfl⟩
  have vr : Valid p password f ownCached := .next vs
    (.record (check _ ⟨⟨0, 1, true, true, 40, by decide, by decide⟩, by decide⟩ (by decide))
      (by simp [Unused, ownSent, own]))
  exact .next vr (.accept
    (check _ ⟨⟨0, 1, true, true, 40, by decide, by decide⟩, by decide⟩ (by decide)) rfl)

end Spike.Example
