import Spike.Trace

/-! V1 slice only. G1a. A single trusted registration binds each CSK, with
    no aliases. The send path and server follow their respective transitions.
    Only the CSK access exclusions are used in the fixed verifier proof. -/
namespace Spike
variable {p : Policy} {pw : Client → Nat} {f : Bool} {t b : History}
  {c j : Client} {s d n : Nat} {iv : Term}

theorem signed_sign (h : Signed t c (sign c s d n)) :
    ∃ k, Event.send2 c s d n k ∈ t := by
  rcases h with ⟨_, _, _, _, eq⟩ | ⟨a, x, y, k, hm, eq⟩
  · simp [sign, first, body] at eq
  · simp [sign, body] at eq
    exact ⟨k, by grind⟩

theorem origin_sign (h : Origin t (cek s) iv (hdr2 s) (.sig c (sign c s d n))) :
    ∃ k, Event.send2 c s d n k ∈ t := by
  obtain ⟨j, a, x, y, k, hm, _, _, _, eq⟩ := h
  simp [sign, body] at eq
  exact ⟨k, by grind⟩

theorem fixed_origin (h : Checked true t s c d n) (honest : ¬ CanSign t c) :
    ∃ k, Event.send2 c s d n k ∈ t := by
  obtain ⟨_, _, j, i, known, bind⟩ := h
  have eq := bind rfl
  subst j
  have safe := invariant known
  rcases safe.2.2.2 with exposed | orig
  · exact signed_sign ((safe.2.2.1 exposed).1.resolve_left honest)
  · exact origin_sign orig

/-- In the unfixed variant a protected session still authenticates the
    originating send. No CSK protection premise is needed in this branch. -/
theorem protected_origin (v : Valid p pw f t) (h : Checked f t s c d n)
    (protectedKey : ¬ Exposed t s) : ∃ k, Event.send2 c s d n k ∈ t := by
  obtain ⟨⟨⟨_, _, _, _, _, sc, _⟩, _⟩, _, j, i, known, _⟩ := h
  have safe := invariant known
  obtain ⟨k, sent⟩ := origin_sign (safe.2.2.2.resolve_left protectedKey)
  obtain ⟨_, o⟩ := locate sent
  cases (o.step v).2 with
  | send2 live =>
    obtain ⟨_, _, _, _, _, sj, _⟩ := live.1
    have eq := (unique_session v sc (o.sub sj)).1
    subst j
    exact ⟨_, sent⟩

/-- Flag off, honest owner. In the absence of listed exposures the only
    remaining possibility is an earlier matching send. This is a necessary
    condition, with no assertion of sufficiency for any exposure. -/
theorem gap1_cases (v : Valid p pw false t) (o : Occurs t (.accept s c d n) b)
    (honest : c ≠ .M) :
    (∃ k, Event.send2 c s d n k ∈ b) ∨ Event.control ∈ b ∨ Event.reveal s ∈ b ∨
    ∃ ep r m u a, Occurs b (.establish c ep r s true m u) a ∧
      (Event.leak c ∈ a ∨ Hit a c) := by
  obtain ⟨vb, step⟩ := o.step v
  cases step with
  | accept check _ =>
    by_cases h : Exposed b s
    · right
      rcases h with ctrl | reveal | ⟨j, ep, r, m, u, created⟩
      · exact .inl ctrl
      · exact .inr (.inl reveal)
      obtain ⟨_, _, _, _, _, sc, _⟩ := check.1.1
      have eq := (unique_session vb sc created).1
      subst j
      obtain ⟨a, start⟩ := locate created
      refine .inr (.inr ⟨ep, r, m, u, a, start, ?_⟩)
      cases (start.step vb).2 with
      | establish _ _ binding _ _ =>
        rcases binding.2.mp rfl with ins | noMatch | hit
        · exact False.elim (honest ins)
        · exact (binding.1 noMatch).resolve_left honest
        · exact .inr hit
    · exact .inl (protected_origin vb check h)

/-- Evidence for the complete agreement tuple in this singleton context.
    Exact input means the canonical symbolic projection, not ECDSA bytes. -/
structure Tuple where
  context : Nat
  client : Client
  server : Nat
  registration : Client × Nat
  csk : Term
  session : Nat
  mode : Mode
  service : Nat
  nonce : Nat
  data : Term
  headerHash : Term
  signingInput : Term

def tuple (c : Client) (s d n : Nat) : Tuple :=
  ⟨13, c, 12, (c, 0), .csk c, s, .two, 1, n, .datum s d, .hash (hdr2 s), sign c s d n⟩

structure Acceptance (t : History) where
  pre : History
  c : Client
  s : Nat
  d : Nat
  n : Nat
  atIndex : Occurs t (.accept s c d n) pre
  honest : ¬ CanSign pre c
  server : Event.control ∉ pre

structure Emission (t : History) where
  pre : History
  c : Client
  s : Nat
  d : Nat
  n : Nat
  iv : Nat
  atIndex : Occurs t (.send2 c s d n iv) pre

def Corresponds (x : Acceptance t) (y : Emission t) :=
  Occurs x.pre (.send2 y.c y.s y.d y.n y.iv) y.pre ∧
  y.pre.length < x.pre.length ∧
  tuple y.c y.s y.d y.n = tuple x.c x.s x.d x.n ∧
  (∃ i, Knows x.pre (packet x.c x.s x.d x.n i)) ∧
  ∃ ep r sh m u, Event.establish y.c ep r y.s sh m u ∈ y.pre ∧
    Event.establish x.c ep r x.s sh m u ∈ x.pre ∧ x.pre.length < u

theorem earlier_send (v : Valid p pw true t) (x : Acceptance t) :
    ∃ y : Emission t, Corresponds x y := by
  cases (x.atIndex.step v).2 with
  | accept h _ =>
    obtain ⟨k, m⟩ := fixed_origin h x.honest
    obtain ⟨a, o⟩ := locate m
    refine ⟨⟨a, x.c, x.s, x.d, x.n, k, x.atIndex.trans o⟩, o, o.before, rfl, ?_, ?_⟩
    · obtain ⟨j, i, input, bind⟩ := h.2.2
      exact ⟨i, bind rfl ▸ input⟩
    · obtain ⟨ep, r, sh, m, u, server, deadline⟩ := h.1.1
      have validPre := (x.atIndex.step v).1
      cases (o.step validPre).2 with
      | send2 live =>
        obtain ⟨_, _, _, _, _, client, _⟩ := live.1
        obtain ⟨_, rfl, rfl, rfl, rfl, rfl⟩ := unique_session validPre server (o.sub client)
        exact ⟨_, _, _, _, _, client, server, deadline⟩

theorem G1a (v : Valid p pw true t) :
    ∃ f : Acceptance t → Emission t, (∀ x y, f x = f y → x = y) ∧
      ∀ x, Corresponds x (f x) := by
  let f := fun x => Classical.choose (earlier_send v x)
  have matched : ∀ x, Corresponds x (f x) := fun x => Classical.choose_spec (earlier_send v x)
  refine ⟨f, ?_, matched⟩
  intro x y heq
  have hx := (matched x).2.2.1
  rw [heq] at hx
  have eq := hx.symm.trans (matched y).2.2.1
  have hc := congrArg Tuple.client eq
  have hn := congrArg Tuple.nonce eq
  rcases x with ⟨a, ca, sa, da, na, xa, _, _⟩
  rcases y with ⟨b, cb, sb, db, nb, yb, _, _⟩
  dsimp [tuple] at hc hn
  cases hc; cases hn
  obtain ⟨rfl, rfl, rfl⟩ := unique_accept v xa yb
  rfl

end Spike
