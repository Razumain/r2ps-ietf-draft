import Spike.Goals
import Spike.Witness

/-! W1.9 G2, GOALS 690–703. The local receiver in Spike's fixed
    context takes arbitrary DY.Bytes, including malformed inputs.
    Each receipt owns one position and a single cached parser result.
    The parser and the verifier are external, independently of routing. -/
namespace Spike.W19Mode
open DY

inductive Request where
  | one (owner : Client) (ty epk d nonce : Nat)
  | two (owner : Client) (ty sid d nonce : Nat) (iv : Term)

def Request.mode : Request → Mode
  | .one .. => .one
  | .two .. => .two

def Request.service : Request → Nat
  | .one _ ty .. | .two _ ty .. => ty

def Request.wire : Request → Bytes
  | .one c ty epk d n =>
    enc (.aenc (.sig c (body c ty (.pub d) n (hdr1 c epk))))
  | .two c ty s d n iv =>
    enc (.aead (cek s) iv (hdr2 s) (.sig c (body c ty (.datum s d) n (hdr2 s))))

theorem packet_wire (c s d n iv) :
    (Request.two c 1 s d n iv).wire = enc (packet c s d n iv) := rfl

theorem create_wire (c k d n) :
    (Request.one c 0 k d n).wire = enc (.aenc (.sig c (first c k d n))) := rfl

/-- Two independent successful decoders cannot disagree on any field
    of the exact signed contents, the service or the envelope mode. -/
theorem wire_injective {q p : Request} (h : q.wire = p.wire) : q = p := by
  cases q <;> cases p <;> simp only [Request.wire] at h
  all_goals
    have e := enc_inj h
    simp [body, hdr1, hdr2, cek] at e ⊢ <;> grind

/-- The parser lists the member names in *each* object, including
    nested ones. Completeness of this traversal is a parser contract. -/
structure Parse where
  objects : List (List Nat)
  candidates : List Request

abbrev Parser := Bytes → Parse

structure Delivery where
  atTime : Nat
  raw : Bytes

def decode (parse : Parser) (raw : Bytes) : Option Request :=
  let obs := parse raw
  match obs.candidates with
  | [q] => if obs.objects.all (fun names => decide names.Nodup) && decide (q.wire = raw)
           then some q else none
  | _ => none

theorem decode_iff {parse raw q} :
    decode parse raw = some q ↔
      (parse raw).candidates = [q] ∧ (∀ names ∈ (parse raw).objects, names.Nodup) ∧
      q.wire = raw := by
  unfold decode
  dsimp only
  cases (parse raw).candidates with
  | nil => simp
  | cons p tail =>
    cases tail with
    | nil =>
      simp only [Bool.and_eq_true, List.all_eq_true, decide_eq_true_eq]
      split <;> simp_all <;> grind
    | cons => simp

/-- A list position is the receipt occurrence, including on failure.
    Later inputs extend the list without assigning that occurrence again. -/
def inbox (parse : Parser) (xs : List Delivery) :=
  xs.map fun x => (x, decode parse x.raw)

theorem stored {parse xs} {r : Nat} {x : Delivery} {q : Option Request} :
    (inbox parse xs)[r]? = some (x, q) ↔
    xs[r]? = some x ∧ decode parse x.raw = q := by
  simp [inbox, Option.map_eq_some_iff]
  grind

theorem stable {parse xs} {r : Nat} {x : Delivery} {q : Option Request} (later : List Delivery)
    (h : (inbox parse xs)[r]? = some (x, q)) :
    (inbox parse (xs ++ later))[r]? = some (x, q) := by
  have b := (List.getElem?_eq_some_iff.mp h).choose
  unfold inbox at *
  rw [List.map_append, List.getElem?_append_left b, h]

structure Session where
  owner : Client
  gen : Nat
  sid : Nat
  expires : Nat
  tasks : List Nat

/-- Trusted configuration observed at the decision index. A terminated
    session has been removed. Disabled registrations have no generation. -/
structure Snapshot where
  version : Nat
  handler : Nat → Option Handler
  modes : Nat → Option (List Mode)
  current : Client → Option Nat
  sessions : List Session

def active (cfg : Snapshot) (j : Nat) : Request → Bool
  | .one .. => true
  | .two c ty sid .. => cfg.sessions.any fun z =>
      z.owner == c && z.sid == sid && cfg.current c == some z.gen &&
      decide (j < z.expires) && z.tasks.contains ty

theorem active_two {cfg j c ty sid d n iv} :
    active cfg j (.two c ty sid d n iv) = true ↔
    ∃ z ∈ cfg.sessions, z.owner = c ∧ z.sid = sid ∧ cfg.current c = some z.gen ∧
      j < z.expires ∧ ty ∈ z.tasks := by
  simp [active, List.any_eq_true, and_assoc]

inductive Phase | dispatch | accept

structure Receiver where
  parse : Parser
  schedule : Nat → Option Snapshot
  verify : Nat → Nat → Nat → Request → Bool

/-- A successful service path emits the mode check with the service
    operation at the same commit. A policy veto is still possible.
    A delayed acceptance invokes this step at its own current index. -/
structure Result where
  phase : Phase
  receipt : Nat
  time : Nat
  version : Nat
  request : Request
  allowed : List Mode
  handler : Handler

def run (srv : Receiver) (xs : List Delivery) (kind : Phase) (r j : Nat)
    (proceed : Bool) : Option Result := do
  let (x, decoded) ← (inbox srv.parse xs)[r]?
  let q ← decoded
  let cfg ← srv.schedule j
  let h ← cfg.handler q.service
  let ms ← cfg.modes q.service
  if decide (x.atTime ≤ j) && srv.verify j r cfg.version q &&
     active cfg j q && ms.contains q.mode && proceed then
    some ⟨kind, r, j, cfg.version, q, ms, h⟩
  else none

/-- The gate's entire successful decision reduces to observable
    inputs. No caller proposes a handler, service, mode or proof. -/
theorem run_iff {srv xs kind r j proceed out} :
    run srv xs kind r j proceed = some out ↔
    ∃ x q cfg h ms,
      (inbox srv.parse xs)[r]? = some (x, some q) ∧ srv.schedule j = some cfg ∧
      cfg.handler q.service = some h ∧ cfg.modes q.service = some ms ∧
      x.atTime ≤ j ∧ srv.verify j r cfg.version q = true ∧
      active cfg j q = true ∧ q.mode ∈ ms ∧ proceed = true ∧
      out = ⟨kind, r, j, cfg.version, q, ms, h⟩ := by
  simp [run, Option.bind_eq_some_iff, and_assoc]
  constructor
  · rintro ⟨x, _, h, q, rfl, cfg, k, f, u, ms, w, a, b, c, d, e, rfl⟩
    exact ⟨x, q, h, cfg, k, f, u, ms, w, a, b, c, d, e, rfl⟩
  · rintro ⟨x, q, h, cfg, k, f, u, ms, w, a, b, c, d, e, rfl⟩
    exact ⟨x, _, h, q, rfl, cfg, k, f, u, ms, w, a, b, c, d, e, rfl⟩

/-- An authentication consumes the actual receipt and the current
    verification result. It mentions no dispatch or allowed mode. -/
def Authenticated (srv : Receiver) (xs : List Delivery) (r j : Nat) (q : Request) :=
  ∃ x cfg, xs[r]? = some x ∧ x.atTime ≤ j ∧
    decode srv.parse x.raw = some q ∧ srv.schedule j = some cfg ∧
    srv.verify j r cfg.version q = true

theorem single {srv xs r i j q p later}
    (a : Authenticated srv xs r i q) (b : Authenticated srv (xs ++ later) r j p) :
    q = p := by
  obtain ⟨x, _, h, _, hx, _⟩ := a
  obtain ⟨y, _, k, _, hy, _⟩ := b
  have eq := stable later (stored.mpr ⟨h, hx⟩)
  have he := eq.symm.trans (stored.mpr ⟨k, hy⟩)
  exact Option.some.inj (Prod.mk.inj (Option.some.inj he)).2

/-- The same receiver can process arbitrary network-supplied bytes.
    A DyLean adversary delivering a known wire therefore lies inside
    the quantified domain, independent of any signing cutoff. -/
theorem available {srv xs r j q} (a : Authenticated srv xs r j q)
    (trace : ExecTrace)
    (sent : ∀ x, xs[r]? = some x → Bytes.AttackerKnows x.raw trace) :
    Bytes.AttackerKnows q.wire trace := by
  obtain ⟨x, _, h, _, hx, _⟩ := a
  rw [(decode_iff.mp hx).2.2]
  exact sent x h

/-- Evidence projected from the successful check at the commit.
    The independent trusted tables are looked up at this index. -/
def ModeChecked (srv : Receiver) (j r : Nat) (out : Result) : Prop :=
  out.receipt = r ∧ out.time = j ∧
  ∃ cfg, srv.schedule j = some cfg ∧ cfg.version = out.version ∧
    cfg.handler out.request.service = some out.handler ∧
    cfg.modes out.request.service = some out.allowed ∧
    out.request.mode ∈ out.allowed ∧ active cfg j out.request = true

theorem G2 {srv xs kind r j proceed out}
    (h : run srv xs kind r j proceed = some out) :
    out.phase = kind ∧ ModeChecked srv j r out ∧
    Authenticated srv xs r j out.request ∧
    (∀ q, Authenticated srv xs r j q → q = out.request) ∧
    ∃ x, xs[r]? = some x ∧ x.raw = out.request.wire ∧
      (srv.parse x.raw).candidates = [out.request] ∧
      ∀ names ∈ (srv.parse x.raw).objects, names.Nodup := by
  obtain ⟨x, q, cfg, f, ms, hx, hc, hf, hm, ht, hv, hl, ok, _, rfl⟩ := run_iff.mp h
  obtain ⟨seen, parse⟩ := stored.mp hx
  obtain ⟨sole, keys, bytes⟩ := decode_iff.mp parse
  have auth : Authenticated srv xs r j q := ⟨x, cfg, seen, ht, parse, hc, hv⟩
  refine ⟨rfl, ⟨rfl, rfl, cfg, hc, rfl, hf, hm, ok, hl⟩, auth, ?_, x, seen, bytes.symm, sole, keys⟩
  exact fun _ ha => single (later := []) ha (by simpa using auth)

/-- Rechecking an earlier receipt can change the handler or map at
    the later commit. It cannot change the underlying request. -/
theorem deferred {srv xs later r i j first last go go'}
    (dispatch : run srv xs .dispatch r i go = some first)
    (accepted : run srv (xs ++ later) .accept r j go' = some last) :
    first.request = last.request ∧ ModeChecked srv i r first ∧
    ModeChecked srv j r last := by
  have a := G2 dispatch
  have b := G2 accepted
  exact ⟨single a.2.2.1 b.2.2.1, a.2.1, b.2.1⟩

theorem malformed {srv xs r x} (seen : xs[r]? = some (x : Delivery))
    (bad : (¬ ∃ q, (srv.parse x.raw).candidates = [q]) ∨
      (∃ names ∈ (srv.parse x.raw).objects, ¬ names.Nodup) ∨
      (∀ q ∈ (srv.parse x.raw).candidates, q.wire ≠ x.raw)) (j kind go) :
    run srv xs kind r j go = none := by
  cases h : run srv xs kind r j go with
  | none => rfl
  | some out =>
    obtain ⟨y, hy, bytes, only, keys⟩ := (G2 h).2.2.2.2
    have eq := Option.some.inj (hy.symm.trans seen)
    subst y
    exfalso
    rcases bad with bad | ⟨ns, mem, dup⟩ | bad
    · exact bad ⟨_, only⟩
    · exact dup (keys ns mem)
    · exact bad out.request (by rw [only]; simp) bytes.symm

theorem blocked {srv xs r j x q cfg} (seen : xs[r]? = some (x : Delivery))
    (ok : decode srv.parse x.raw = some q) (atJ : srv.schedule j = some cfg)
    (bad : cfg.handler q.service = none ∨ cfg.modes q.service = none ∨
      cfg.modes q.service = some [] ∨
      (∀ ms, cfg.modes q.service = some ms → q.mode ∉ ms) ∨
      srv.verify j r cfg.version q = false ∨ active cfg j q = false) (kind go) :
    run srv xs kind r j go = none := by
  cases h : run srv xs kind r j go with
  | none => rfl
  | some out =>
    obtain ⟨y, _, _, _, _, hy, hc, hh, hm, _, hv, hl, allow, _⟩ := run_iff.mp h
    obtain ⟨ry, dy⟩ := stored.mp hy
    grind

theorem no_configuration {srv : Receiver} {j} (h : srv.schedule j = none) (xs r kind go) :
    run srv xs kind r j go = none := by
  simp [run, h]



/-- Instantiation for the 2FA packet model. In particular a parser
    cannot turn this ciphertext into a 1FA interpretation. -/
theorem service_packet {srv xs kind r j proceed out t c s d n iv}
    (seen : xs[r]? = some (Delivery.mk t (enc (packet c s d n iv))))
    (h : run srv xs kind r j proceed = some out) :
    out.request = .two c 1 s d n iv ∧ .two ∈ out.allowed ∧
    ∃ cfg z, srv.schedule j = some cfg ∧ z ∈ cfg.sessions ∧
      z.owner = c ∧ z.sid = s ∧ cfg.current c = some z.gen ∧
      j < z.expires ∧ 1 ∈ z.tasks := by
  obtain ⟨_, ⟨_, _, cfg, hc, _, _, _, hm, hl⟩, _, _, x, hx, hw, _⟩ := G2 h
  have eq := Option.some.inj (hx.symm.trans seen)
  subst x
  have q : out.request = .two c 1 s d n iv := wire_injective hw.symm
  rw [q] at hm hl
  obtain ⟨z, hz, ok⟩ := active_two.mp hl
  exact ⟨q, hm, cfg, z, hc, hz, ok⟩

namespace Control

def ask := Request.one .M 0 11 2 7
def use := Request.two .C1 1 7 9 10 (.pub 8)
def forbidden := Request.one .M 1 11 2 7
def unknown := Request.one .M 9 11 2 7

def arrive (q : Request) : List Delivery := [⟨9, q.wire⟩]

/-- The trusted version changes at 11. At 12 the allowed set is
    empty and at 14 the map entry is missing. In the baseline the
    session expires at 40. Revocation and generation changes are
    independent branches of the schedule.
    Type 9 has a mode entry but no handler. -/
def config (j : Nat) : Snapshot where
  version := if j < 11 then 1 else j - 9
  handler := fun t => if t = 0 then some .create else if t = 1 then some .sign else none
  modes := fun t =>
    if j = 12 then some [] else if j = 14 then none
    else if t = 1 then some [.two] else some [.one]
  current := fun _ => some 1
  sessions := [⟨.C1, 1, 7, 40, [1]⟩]

def plain (q : Request) : Parse := ⟨[[0,1],[1,2]], [q]⟩

/-- Focus on one proposed parse. The canonical byte test in decode
    still checks the proposal against the actual delivery. -/
def sample (obs : Parse) (stale : Bool := false) : Receiver where
  parse := fun _ => obs
  schedule := fun j => some (config j)
  verify := fun j r v _ => r == 0 && v == (if stale then 1 else (config j).version)

def ended : Receiver :=
  { sample (plain use) with
    schedule := fun j => some { config j with sessions := if j < 13 then (config j).sessions else [] } }

def rotated : Receiver :=
  { sample (plain use) with
    schedule := fun j => some { config j with current := fun _ => if j < 15 then some 1 else some 2 } }

theorem canonical (q : Request) (stale : Bool) :
    decode (sample (plain q) stale).parse q.wire = some q := by
  simp [decode, sample, plain]

theorem allowed :
    run (sample (plain ask)) (arrive ask) .dispatch 0 10 true =
      some ⟨.dispatch, 0, 10, 1, ask, [.one], .create⟩ ∧
    run (sample (plain use)) (arrive use) .dispatch 0 10 true =
      some ⟨.dispatch, 0, 10, 1, use, [.two], .sign⟩ ∧
    run (sample (plain use)) (arrive use ++ arrive ask) .accept 0 11 true =
      some ⟨.accept, 0, 11, 2, use, [.two], .sign⟩ ∧
    run (sample (plain use)) (arrive use) .accept 0 11 false = none := by
  simp only [run, inbox, arrive, List.map_cons, List.map_nil, List.cons_append, List.nil_append,
             List.getElem?_cons_zero, canonical]
  exact ⟨rfl, rfl, rfl, rfl⟩

theorem rejected (kind : Phase) :
    run (sample (plain forbidden)) (arrive forbidden) kind 0 10 true = none ∧
    run (sample (plain unknown)) (arrive unknown) kind 0 10 true = none ∧
    run (sample (plain use) true) (arrive use) kind 0 11 true = none ∧
    run (sample (plain use)) (arrive use) kind 0 12 true = none ∧
    run ended (arrive use) kind 0 13 true = none ∧
    run (sample (plain use)) (arrive use) kind 0 14 true = none ∧
    run rotated (arrive use) kind 0 15 true = none ∧
    run (sample (plain use)) (arrive use) kind 0 40 true = none := by
  simp only [ended, rotated, run, inbox, arrive, List.map_cons, List.map_nil,
             List.getElem?_cons_zero, canonical]
  exact ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩

theorem ambiguous (kind : Phase) :
    run (sample ⟨[], [use, ask]⟩) (arrive use) kind 0 10 true = none ∧
    run (sample ⟨[[0,1],[2,2]], [use]⟩) (arrive use) kind 0 10 true = none ∧
    run (sample (plain ask)) (arrive use) kind 0 10 true = none := by
  have ne : ask.wire ≠ use.wire := fun h => by cases wire_injective h
  simp [run, inbox, arrive, sample, plain, decode, ne]

/-- The first control and both negative service probes are all
    constructible by the registered insider, for every DY history. -/
theorem insider (ty : Nat) (t : History) :
    Bytes.AttackerKnows (Request.one .M ty 11 2 7).wire (view t) := by
  have pub (i : Nat) : Knows t (.pub i) := know_op .publicNum
  have pair {x y} (a : Knows t x) (b : Knows t y) : Knows t (.pair x y) :=
    know_op (.pair a b)
  have hdr : Knows t (hdr1 .M 11) :=
    pair (pub _) (pair (pub _) (pair (pub _) (pair (pub _) (pub _))))
  have msg : Knows t (body .M ty (.pub 2) 7 (hdr1 .M 11)) :=
    pair (pair (pub _) (pub _)) (pair (pub _) (pair (pub _) (pair (pub _) (know_op (.hash hdr)))))
  exact know_op (.aEnc (know_op (.signature (know_op (.capability (know_op .insiderCSK))) msg)))

/-- The two-factor decision control consumes the actual V1 emission.
    The new map schedule is an independent G2 fixture. -/
theorem delivered :
    Valid Example.p Example.password true Example.sent ∧
    Bytes.AttackerKnows use.wire (view Example.sent) := by
  have v := Example.honest_run true
  have sent : Valid Example.p Example.password true Example.sent := by
    cases v with
    | next prev _ => cases prev with | next pre _ => exact pre
  exact ⟨sent, know_output (t := Example.sent) (e := .send2 .C1 7 9 10 8)
    (by decide) .two⟩

end Control
end Spike.W19Mode
