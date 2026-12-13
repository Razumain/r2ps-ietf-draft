import Spike.W19Replay
import Spike.Witness

/-! W1.9 L670–689. Fixed context, current registration and generation zero.
Delivery records a DyLean byte string before validation. Atomic service
processing compares it to the entire authenticated packet, checks the live
binding and inserts into the same clocked cache as OPAQUE reservation. -/
namespace Spike.W19
open DY

structure Ask where
  client : Client
  sid : Nat
  data : Nat
  code : Nat
  deriving DecidableEq

-- The signed scalar represents (issue time, nonce). Fixed radix in this
-- finite-nonce profile. Comparison always uses the entire signed scalar.
def stamp (c : Client) (code : Nat) : Stamp := ⟨(c, code % 256), code / 256⟩
def Ask.key (q : Ask) := stamp q.client q.code
def Ask.input (q : Ask) := sign q.client q.sid q.data q.code
def Ask.wire (q : Ask) (iv : Term) := enc (packet q.client q.sid q.data q.code iv)
def Ask.fields (q : Ask) := tuple q.client q.sid q.data q.code

theorem signed_fields {q r : Ask} (h : q.input = r.input) : q = r := by
  cases q; cases r
  simp [Ask.input, sign, body, hdr2] at h
  have inj : ∀ a b, clientId a = clientId b → a = b := by
    intro a b; cases a <;> cases b <;> simp [clientId]
  grind

theorem wire_fields {q r : Ask} {i j : Term} (h : q.wire i = r.wire j) :
    q = r ∧ i = j := by
  have e := enc_inj h
  simp only [packet, Term.aead.injEq, Term.sig.injEq] at e
  exact ⟨signed_fields e.2.2.2.2, e.2.1⟩

structure Assertion where
  owner : Client
  challenge : Nat
  credential : Client
  origin : Nat
  rp : Nat
  kind : Nat
  up : Bool
  uv : Bool
  verified : Bool
  deriving DecidableEq

structure Config where
  policy : Policy
  pw : Client → Nat
  alias : Nat → Client
  permitsSign : Nat → Bool

-- The credential is a different key sort from CSK. The verifier bit
-- abstracts an authenticated assertion and fi-ka covers key agreement.
def Verified (a : Assertion) : Prop :=
  a.credential = a.owner ∧ a.origin = 13 ∧ a.rp = 12 ∧ a.kind = 2 ∧
  a.up = true ∧ a.uv = true ∧ a.verified = true

inductive Disposition | failed | declined | cancelled

inductive Row where
  | core (e : Event)
  | aliasUse (ref : Nat) (extract : Bool)
  | receive (w : Bytes)
  | commit (rx : Nat) (q : Ask) (iv : Term)
  | challenge (c : Client) (id expires : Nat)
  | retire (a : Assertion) (reason : Disposition)
  | assertion (a : Assertion) (sid expires : Nat)

abbrev Log := List Row
def project (cfg : Config) : Row → Event
  | .core e => e
  | .aliasUse ref ext => if ext then .extract (cfg.alias ref) else .access (cfg.alias ref)
  | .assertion a s u => .establish a.owner 0 a.challenge s (a.owner == .M) true u
  | _ => .rejected []
def hist (cfg : Config) (b : Log) : History := b.map (project cfg)

def cacheRow : Row → Option Stamp
  | .commit _ q _ => some q.key
  | .core (.reserve c _ _ n) => some (stamp c n)
  | _ => none
def cache (t : Log) := t.filterMap cacheRow

def At (t : Log) (e : Row) (b : Log) : Prop := ∃ l, t = l ++ e :: b

def Receipt (b : Log) (rx : Nat) (w : Bytes) :=
  ∃ a, At b (.receive w) a ∧ a.length = rx

def Eligible (cfg : Config) (b : Log) (q : Ask) : Prop :=
  Live (hist cfg b) q.sid q.client ∧ cfg.permitsSign b.length = true ∧
  current b.length q.key ∧ vacant b.length q.key (cache b)

def CoreOK (b : Log) : Event → Prop
  | .record .. | .accept .. => False
  | .reserve c _ _ n => current b.length (stamp c n) ∧ vacant b.length (stamp c n) (cache b)
  | _ => True

def ActiveChallenge (b : Log) (a : Assertion) : Prop :=
  (∃ u, Row.challenge a.owner a.challenge u ∈ b ∧ b.length < u) ∧
  (∀ a' s u, Row.assertion a' s u ∈ b → a'.challenge ≠ a.challenge) ∧
  ∀ a' why, Row.retire a' why ∈ b → a'.challenge ≠ a.challenge

-- A bound attempt has already passed outer authentication and token
-- matching. An unmatched network input is only a receive, never a retire.
def Terminal (a : Assertion) : Disposition → Prop
  | .failed => ¬ Verified a
  | .declined => Verified a
  | .cancelled => True

inductive Step (cfg : Config) (b : Log) : Row → Prop
  | core (h : Enabled cfg.policy cfg.pw true (hist cfg b) e) (allowed : CoreOK b e) :
      Step cfg b (.core e)
  | aliasUse : Step cfg b (.aliasUse ref ext)
  | receive (input : Bytes.AttackerKnows w (view (hist cfg b))) : Step cfg b (.receive w)
  | commit (source : Receipt b rx (q.wire iv)) (ok : Eligible cfg b q) :
      Step cfg b (.commit rx q iv)
  | challenge (unused : ∀ j v, Row.challenge j serial v ∉ b) (future : b.length < u) :
      Step cfg b (.challenge c serial u)
  | retire (issued : ActiveChallenge b a) (cause : Terminal a why) :
      Step cfg b (.retire a why)
  | assertion (issued : ActiveChallenge b a) (checks : Verified a)
      (free : pending a.owner (hist cfg b) = none) (fresh : Fresh (hist cfg b) s)
      (future : b.length < u) : Step cfg b (.assertion a s u)

inductive Run (cfg : Config) : Log → Prop
  | empty : Run cfg []
  | next : Run cfg b → Step cfg b e → Run cfg (e :: b)

variable {cfg : Config} {t b z : Log} {e g : Row} {q r : Ask} {i j : Term} {rx ry : Nat}

theorem At.step (o : At t e b) (v : Run cfg t) : Run cfg b ∧ Step cfg b e := by
  obtain ⟨l,rfl⟩ := o
  induction l with
  | nil => cases v with | next v s => exact ⟨v,s⟩
  | cons _ _ ih => cases v with | next v _ => exact ih v

theorem At.mem (o : At t e b) : e ∈ t := by obtain ⟨_, rfl⟩ := o; simp
theorem At.lt (o : At t e b) : b.length < t.length := by obtain ⟨_,rfl⟩ := o; simp; omega
theorem At.trans (o : At t e b) (u : At b g z) : At t g z := by
  obtain ⟨l,rfl⟩ := o
  obtain ⟨m,rfl⟩ := u
  exact ⟨l ++ e :: m, by simp⟩

theorem At.sub (o : At t e b) : b ⊆ t := by
  obtain ⟨l,rfl⟩ := o
  intro a ha; simp [ha]

theorem At.order (o : At t e b) (u : At t g z) :
    At z e b ∨ At b g z ∨ (e = g ∧ b = z) := by
  obtain ⟨l,rfl⟩ := o
  obtain ⟨m,h⟩ := u
  induction l generalizing m with
  | nil =>
    cases m with
    | nil => exact .inr (.inr (List.cons.inj h))
    | cons x xs => exact .inr (.inl ⟨xs,(List.cons.inj h).2⟩)
  | cons x xs ih =>
    cases m with
    | nil => exact .inl ⟨xs,(List.cons.inj h).2.symm⟩
    | cons _ _ => exact ih _ (List.cons.inj h).2

theorem locateRow (h : e ∈ t) : ∃ b, At t e b := by
  obtain ⟨l,r,h⟩ := List.append_of_mem h
  exact ⟨r,l,h⟩

theorem receipt_unique {w w' : Bytes} (a : Receipt t rx w) (b' : Receipt t rx w') :
    w = w' := by
  obtain ⟨_,o,ho⟩ := a
  obtain ⟨_,u,hu⟩ := b'
  rcases o.order u with prior | prior | ⟨eq,_⟩
  · have := prior.lt; omega
  · have := prior.lt; omega
  · exact Row.receive.inj eq

theorem committed (v : Run cfg t) (o : At t (.commit rx q i) b) :
    Receipt t rx (q.wire i) ∧ Eligible cfg b q := by
  cases (o.step v).2 with
  | commit source ok =>
    obtain ⟨_,u,h⟩ := source
    exact ⟨⟨_,o.trans u,h⟩,ok⟩

theorem cache_gate (v : Run cfg t) (o : At t e b) (h : cacheRow e = some k) :
    current b.length k ∧ vacant b.length k (cache b) := by
  cases (o.step v).2 with
  | core st ok =>
    cases st <;> simp [cacheRow] at h
    subst k; exact ok
  | commit _ ok =>
    simp [cacheRow] at h
    subst k; exact ok.2.2
  | _ => contradiction

-- A later insertion with the same replay identity cannot pass before
-- the earlier entry has expired, even with a different signed timestamp.
theorem exclusive_window (v : Run cfg t) (o : At t e b) (u : At t g z)
    (x : cacheRow e = some k) (y : cacheRow g = some k')
    (rid : k.rid = k'.rid) (ord : b.length ≤ z.length) (time : z.length ≤ k.iat + 100) :
    e = g ∧ b = z := by
  rcases o.order u with prior | prior | eq
  · have empty := List.length_eq_zero_iff.mp (cache_gate v u y).2
    have mem : k ∈ active z.length k' (cache z) :=
      active_iff.mpr ⟨List.mem_filterMap.mpr ⟨_,prior.mem,x⟩,time,rid⟩
    simp [empty] at mem
  · exact False.elim (Nat.not_lt.mpr ord prior.lt)
  · exact eq

theorem same_input (v : Run cfg t) (o : At t (.commit rx q i) b)
    (u : At t (.commit ry r j) z) (eq : q.input = r.input) :
    rx = ry ∧ q = r ∧ i = j ∧ b = z := by
  obtain rfl := signed_fields eq
  rcases o.order u with a | a | ⟨h,h'⟩
  · have k := (committed v u).2
    exact False.elim (conflict k.2.2.1 k.2.2.2
      (List.mem_filterMap.mpr ⟨_,a.mem,rfl⟩))
  · have k := (committed v o).2
    exact False.elim (conflict k.2.2.1 k.2.2.2
      (List.mem_filterMap.mpr ⟨_,a.mem,rfl⟩))
  · simp_all

theorem one_per_receipt (v : Run cfg t) (o : At t (.commit rx q i) b)
    (u : At t (.commit rx r j) z) : q = r ∧ i = j ∧ b = z := by
  obtain ⟨rfl,rfl⟩ := wire_fields (receipt_unique (committed v o).1 (committed v u).1)
  exact (same_input v o u rfl).2

theorem projected {x : Event} (m : x ∈ hist cfg t) :
    ∃ row a, At t row a ∧ project cfg row = x := by
  obtain ⟨row,hm,h⟩ := List.mem_map.mp m
  obtain ⟨a,o⟩ := locateRow hm
  exact ⟨row,a,o,h⟩

theorem At.hist_sub (o : At t e b) (cfg : Config) : hist cfg b ⊆ hist cfg t := by
  exact List.map_subset _ o.sub

theorem At.output (o : At t e b) (cfg : Config) : project cfg e ∈ hist cfg t :=
  List.mem_map.mpr ⟨_,o.mem,rfl⟩

variable {c : Client} {ep run s u : Nat} {sh matched : Bool}

theorem fresh_creation (v : Run cfg t) (o : At t e b)
    (h : project cfg e = .establish c ep run s sh matched u) :
    Fresh (hist cfg b) s := by
  cases (o.step v).2 with
  | core st =>
    simp only [project] at h
    subst_vars
    cases st with | establish _ _ _ fresh _ => exact fresh
  | assertion _ _ _ fresh =>
    simp [project] at h; grind
  | aliasUse => simp [project] at h; split at h <;> contradiction
  | _ => contradiction

theorem same_record (v : Run cfg t) (o : At t e b) (a : At t g z)
    (h : project cfg e = .establish c ep run s sh matched u)
    (k : project cfg g = .establish c' ep' run' s sh' matched' u') :
    e = g ∧ b = z := by
  rcases o.order a with m | m | eq
  · exact False.elim (fresh_creation v a k c sh ⟨_,_,_,_,h ▸ m.output cfg⟩)
  · exact False.elim (fresh_creation v o h c' sh' ⟨_,_,_,_,k ▸ m.output cfg⟩)
  · exact eq

theorem challenge_once (v : Run cfg t)
    (o : At t (.assertion a s u) b) (k : At t (.assertion a' s' u') z)
    (eq : a.challenge = a'.challenge) : b = z ∧ a = a' ∧ s = s' := by
  rcases o.order k with m | m | ⟨h,h'⟩
  · cases (k.step v).2 with
    | assertion issued => exact False.elim (issued.2.1 _ _ _ m.mem eq)
  · cases (o.step v).2 with
    | assertion issued => exact False.elim (issued.2.1 _ _ _ m.mem eq.symm)
  · simp_all

theorem no_reactivation (o : At t (.retire a why) b) (later : Log)
    (same : a'.challenge = a.challenge) :
    ¬ Step cfg (later ++ t) (.assertion a' s u) := by
  intro step
  cases step with
  | assertion issued => exact issued.2.2 _ _ (List.mem_append_right _ o.mem) same.symm

-- KE3 must be for the pending run that received the charged response.
-- FIDO2 completion and creation are subevents of one assertion commit.
def FactorEvidence (cfg : Config) (row : Row) (pre : Log) (c : Client) (s : Nat) : Prop :=
  (∃ ep r sh matched u a n, row = .core (.establish c ep r s sh matched u) ∧
    At pre (.core (.factor c ep r true)) a ∧
    pending c (hist cfg a) = some (.released ep r n) ∧
    ∃ k, Event.reply c ep r n k ∈ hist cfg a) ∨
  (∃ a u, row = .assertion a s u ∧ a.owner = c ∧ Verified a ∧ ActiveChallenge pre a)

theorem factor_proof (v : Run cfg t) (o : At t e b)
    (h : project cfg e = .establish c ep run s sh matched u) :
    FactorEvidence cfg e b c s := by
  obtain ⟨vb,st⟩ := o.step v
  cases st with
  | core en =>
    simp only [project] at h
    subst_vars
    cases en with
    | establish wait =>
      obtain ⟨row,a,occ,hp⟩ := projected (confirmed wait)
      have er : row = .core (.factor c ep run true) := by
        cases row <;> simp [project] at hp
        · exact congrArg Row.core hp
        · split at hp <;> contradiction
      subst row
      cases (occ.step vb).2 with
      | core en =>
        cases en with
        | factor waiting => exact .inl ⟨_,_,_,_,_,_,_,rfl,occ,waiting,released waiting⟩
  | assertion issued checks =>
    simp [project] at h
    exact .inr ⟨_,_,by rw [← h.2.2.2.1],h.1,checks,issued⟩
  | aliasUse => simp [project] at h; split at h <;> contradiction
  | _ => contradiction

def Authenticated (b : Log) (rx : Nat) (q : Ask) (i : Term) :=
  Receipt b rx (enc (.aead (cek q.sid) i (hdr2 q.sid) (.sig q.client q.input))) ∧
  q.fields.headerHash = .hash (hdr2 q.sid) ∧
  q.fields.csk = .csk q.client ∧ q.fields.signingInput = q.input

def ServerEvidence (cfg : Config) (b : Log) (rx : Nat) (q : Ask) (i : Term) :=
  Authenticated b rx q i ∧ Eligible cfg b q ∧
  (∃ row pre ep r sh m expiry, At b row pre ∧
    project cfg row = .establish q.client ep r q.sid sh m expiry ∧
    b.length < expiry ∧ FactorEvidence cfg row pre q.client q.sid) ∧
  (active b.length q.key (cache b)).length = 0 ∧
  active b.length q.key (cache (.commit rx q i :: b)) = [q.key]

-- Atomic commit has envelope and signature check, then A2 insertion,
-- then service execution. No key cutoff in this theorem.
theorem G1b (v : Run cfg t) (o : At t (.commit rx q i) b) :
    ServerEvidence cfg b rx q i ∧
    (∀ y p a, At t (.commit rx y p) a → y = q ∧ p = i ∧ a = b) ∧
    (∀ id' y p a, At t (.commit id' y p) a → y.input = q.input → a = b) := by
  refine ⟨?_,fun _ _ _ k => one_per_receipt v k o,
    fun _ _ _ _ k eq => (same_input v k o eq).2.2.2⟩
  obtain ⟨vb,st⟩ := o.step v
  cases st with
  | commit src ok =>
    obtain ⟨ep,r,sh,m,u,h,lt⟩ := ok.1.1
    obtain ⟨row,pre,a,eq⟩ := projected h
    have hits := insertion ok.2.2.1 ok.2.2.2
    exact ⟨⟨src,rfl,rfl,rfl⟩,ok,⟨row,pre,_,_,_,_,_,a,eq,by simpa [hist] using lt,
      factor_proof vb a eq⟩,hits.1,hits.2.1⟩

-- A trusted resolver maps every capability or extraction alias to its
-- canonical key, regardless of caller or intended signing scope.
def Protected (cfg : Config) (b : Log) (c : Client) :=
  c ≠ .M ∧ Row.core (.access c) ∉ b ∧ Row.core (.extract c) ∉ b ∧
  ∀ ref ext, cfg.alias ref = c → Row.aliasUse ref ext ∉ b

theorem protected_key (h : Protected cfg b c) : ¬ CanSign (hist cfg b) c := by
  obtain ⟨client,access,extract,alias⟩ := h
  rintro ((insider | m) | m)
  · contradiction
  · obtain ⟨row,hm,hp⟩ := List.mem_map.mp m
    cases row with
    | core e => exact extract ((congrArg Row.core (show e = .extract c from hp)) ▸ hm)
    | aliasUse ref ext => cases ext <;> simp [project] at hp; exact alias _ _ hp hm
    | _ => contradiction
  · obtain ⟨row,hm,hp⟩ := List.mem_map.mp m
    cases row with
    | core e => exact access ((congrArg Row.core (show e = .access c from hp)) ▸ hm)
    | aliasUse ref ext => cases ext <;> simp [project] at hp; exact alias _ _ hp hm
    | _ => contradiction

theorem received_origin (v : Run cfg b) (src : Receipt b rx (q.wire i))
    (h : Protected cfg b q.client) :
    ∃ k z, At b (.core (.send2 q.client q.sid q.data q.code k)) z ∧ z.length < rx := by
  obtain ⟨a,u,rfl⟩ := src
  cases (u.step v).2 with
  | receive input =>
    have known : Knows (hist cfg a) (packet q.client q.sid q.data q.code i) := input
    have clean : ¬ CanSign (hist cfg a) q.client := by
      apply protected_key
      exact ⟨h.1,fun e => h.2.1 (u.sub e),fun e => h.2.2.1 (u.sub e),
        fun ref ext eq e => h.2.2.2 ref ext eq (u.sub e)⟩
    have safe := invariant known
    have sent : ∃ k, Event.send2 q.client q.sid q.data q.code k ∈ hist cfg a := by
      rcases safe.2.2.2 with exposed | orig
      · exact signed_sign ((safe.2.2.1 exposed).1.resolve_left clean)
      · exact origin_sign orig
    obtain ⟨k,hm⟩ := sent
    obtain ⟨row,z,o,hp⟩ := projected hm
    have er : row = .core (.send2 q.client q.sid q.data q.code k) := by
      cases row <;> simp [project] at hp
      · exact congrArg Row.core hp
      · split at hp <;> contradiction
    subst row
    exact ⟨k,z,u.trans o,o.lt⟩

structure Target (cfg : Config) (t : Log) where
  pre : Log
  rx : Nat
  ask : Ask
  iv : Term
  accepted : At t (.commit rx ask iv) pre
  trusted : Protected cfg pre ask.client
  server : Event.control ∉ hist cfg pre

structure Send (t : Log) where
  pre : Log
  ask : Ask
  iv : Nat
  sent : At t (.core (.send2 ask.client ask.sid ask.data ask.code iv)) pre

-- The session occurrence (including its factor mechanism, run and
-- immutable key handle) must be identical at emission and acceptance.
def Matches (x : Target cfg t) (y : Send t) :=
  y.pre.length < x.rx ∧ x.rx < x.pre.length ∧
  y.ask.fields = x.ask.fields ∧ y.ask.input = x.ask.input ∧
  Authenticated x.pre x.rx x.ask x.iv ∧
  ∃ e a ep r sh m u, At y.pre e a ∧ At x.pre e a ∧
    project cfg e = .establish y.ask.client ep r y.ask.sid sh m u ∧
    project cfg e = .establish x.ask.client ep r x.ask.sid sh m u ∧
    x.pre.length < u

theorem origin (v : Run cfg t) (x : Target cfg t) : ∃ y : Send t, Matches x y := by
  obtain ⟨vb,st⟩ := x.accepted.step v
  cases st with
  | commit src ok =>
    obtain ⟨k,z,o,lt⟩ := received_origin vb src x.trusted
    obtain ⟨a,rx,hr⟩ := src
    refine ⟨⟨z,x.ask,k,x.accepted.trans o⟩,lt,hr ▸ rx.lt,rfl,rfl,
      (G1b v x.accepted).1.1,?_⟩
    cases (o.step vb).2 with
    | core en =>
      cases en with
      | send2 live =>
        obtain ⟨ep,r,sh,m,u,h,_⟩ := live.1
        obtain ⟨row,pre,p,eq⟩ := projected h
        obtain ⟨ep',r',sh',m',u',g,exp⟩ := ok.1.1
        obtain ⟨row',pre',p',eq'⟩ := projected g
        obtain ⟨rfl,rfl⟩ := same_record vb (o.trans p) p' eq eq'
        have hu : u = u' := by have z' := eq.symm.trans eq'; simp at z'; exact z'.2.2.2.2
        exact ⟨row,pre,ep,r,sh,m,u,p,o.trans p,eq,eq,by simpa [hist,hu] using exp⟩

theorem G1a (v : Run cfg t) :
    ∃ f : Target cfg t → Send t,
      (∀ x y, (f x).pre.length = (f y).pre.length → x = y) ∧
      ∀ x, Matches x (f x) := by
  let f := fun x => Classical.choose (origin v x)
  have link : ∀ x, Matches x (f x) := fun x => Classical.choose_spec (origin v x)
  refine ⟨f,?_,link⟩
  intro x y heq
  have eq : (f x).ask = (f y).ask := by
    rcases (f x).sent.order (f y).sent with a | a | ⟨e,_⟩
    · have := a.lt; omega
    · have := a.lt; omega
    · simp at e; cases hx : (f x).ask; cases hy : (f y).ask; simp [hx,hy] at e; grind
  have signed := (link x).2.2.2.1.symm.trans
    ((congrArg Ask.input eq).trans (link y).2.2.2.1)
  have inj := same_input v x.accepted y.accepted signed
  cases x; cases y
  simp only at inj
  obtain ⟨rfl,rfl,rfl,rfl⟩ := inj
  rfl

end Spike.W19
