import Spike.Goals
import Spike.Witness

/-!
GOALS 706–739. Keep the original byte algebra and every original
publication. A side list contains additional observations of that commit.
The model is newest first. DyLean receives the chronological array.
The local instances below do not change any V1 definition.
-/
namespace Spike.W19Privacy
open DY

abbrev Batch := Event × List Term
abbrev Tape := List Batch

theorem lift_v1 {h : History} {x} {b : Bytes → Prop}
    (step : ∀ y, Op (fun m => b (enc m)) y → b (enc y))
    (start : ∀ e ∈ h, ∀ y, Output e y → b (enc y))
    (k : Knows h x) : b (enc x) := by
  refine Bytes.AttackerKnows.induction b (enc x) (view h) ?_ ?_ k
  · rintro a ⟨y, rfl, hy⟩
    exact step y hy
  · intro a ha
    obtain ⟨e, he, y, rfl, hy⟩ := base_iff.mp ha
    exact start e he y hy

local instance : ExecTrace.Def where whole := Batch

def emits (r : Batch) (x : Term) : Prop := Output r.1 x ∨ x ∈ r.2

local instance : Trace.BaseAttackerKnows.Def where
  whole := { AttackerKnows := fun _ e => Image (emits e) }

def trace (t : Tape) : ExecTrace := ⟨t.reverse.toArray⟩
def sees (t : Tape) (x : Term) := Bytes.AttackerKnows (enc x) (trace t)
def events (t : Tape) : History := t.map Prod.fst

theorem base {t : Tape} {b : Bytes} :
    (trace t).BaseAttackerKnows b ↔ ∃ r ∈ t, Image (emits r) b := by
  change (∃ i : Nat, ∃ hi : i < t.reverse.toArray.size,
    Image (emits t.reverse.toArray[i]) b) ↔ _
  constructor
  · rintro ⟨i, hi, h⟩
    exact ⟨_, by simp, h⟩
  · rintro ⟨r, hr, h⟩
    obtain ⟨i, hi, eq⟩ := Array.getElem_of_mem (show r ∈ t.reverse.toArray by simpa)
    exact ⟨i, hi, eq.symm ▸ h⟩

theorem emitted {r t x} (hr : r ∈ (t : Tape)) (hx : emits r x) : sees t x :=
  Bytes.AttackerKnows.of_base _ _ (base.mpr ⟨r, hr, image_enc.mpr hx⟩)

theorem operate {t x} (h : Op (sees t) x) : sees t x :=
  Bytes.AttackerKnows.of_operation Bytes.AttackerKnows.Def.whole _ _ ⟨x, rfl, h⟩

/-- All knowledge persists, including knowledge gained before erasure. -/
theorem persistent {t : Tape} {x} (later : Tape) (h : sees t x) : sees (later ++ t) x := by
  refine Bytes.AttackerKnows.induction (fun b => Bytes.AttackerKnows b (trace (later ++ t)))
    (enc x) (trace t) ?_ ?_ h
  · rintro b ⟨y, rfl, hy⟩
    exact operate hy
  · intro b hb
    obtain ⟨r, hr, y, rfl, hy⟩ := base.mp hb
    exact emitted (List.mem_append_right _ hr) hy

/-- The extension is conservative in the direction required for secrecy. -/
theorem includes_v1 {t : Tape} {x} (h : Knows (events t) x) : sees t x := by
  refine lift_v1 (b := fun b => Bytes.AttackerKnows b (trace t)) ?_ ?_ h
  · exact fun _ hy => operate hy
  · intro e he y hy
    obtain ⟨r, hr, rfl⟩ := List.mem_map.mp he
    exact emitted hr (.inl hy)

/-- A session or a static recipient. The role map types fresh data
    references independently of adversarial success. No scope is silently
    relabelled when a service uses the same reference again. -/
abbrev Target := Sum Nat (Option Client)
abbrev Scope := Nat → Target
def session (s : Nat) : Target := .inl s
def server : Target := .inr none
def device (c : Client) : Target := .inr (some c)

def guard (ρ : Scope) (z : Target) : Term → Prop
  | .key s => z ≠ session s
  | .datum s _ => z ≠ ρ s
  | .serverDec => z ≠ server
  | .cak c => z ≠ device c
  | .pair x y => guard ρ z x ∧ guard ρ z y
  | .sig _ m | .ssig m | .kdf m => guard ρ z m
  | .aenc m => (z ≠ server → guard ρ z m)
  | .toClient c m => (z ≠ device c → guard ρ z m)
  | .aead k i a m =>
    guard ρ z i ∧ guard ρ z a ∧ (guard ρ z k → guard ρ z m)
  | _ => True

theorem guarded_op {ρ : Scope} {z : Target} {x : Term}
    (trusted : z ≠ device .M) (h : Op (guard ρ z) x) : guard ρ z x := by
  cases h with
  | insiderCAK => exact trusted
  | pair a b => exact ⟨a,b⟩
  | left a => exact a.1
  | right a => exact a.2
  | signature _ a | visible a | serverSig _ a | serverVisible a | kdf a => exact a
  | aEnc a | toClient a => exact fun _ => a
  | aDec a b | clientOpen a b => exact a b
  | protect _ b c d => exact ⟨b, c, fun _ => d⟩
  | decrypt a b _ => exact a.2.2 b
  | iv a => exact a.1
  | aad a => exact a.2.1
  | _ => trivial


/-- 1FA symbolic ECDH-ES. The fresh public sender key occurs in h.
    ECDH derivation with the recipient's key is available to the observer.
    This is the honest-envelope interface, not a byte-level key schedule. -/
def reqKey (c : Client) (e : Nat) := Term.kdf (.pair .serverDec (hdr1 c e))
def ansKey (c : Client) (e : Nat) := Term.kdf (.pair (.cak c) (responseHdr c e))
def req1 (c : Client) (e u d n i : Nat) : Term :=
  .aead (reqKey c e) (.pub i) (hdr1 c e)
    (.sig c (body c 0 (.datum u d) n (hdr1 c e)))
def answer (u d n : Nat) : Term :=
  .ssig (.pair (.pub 21) (.pair (.datum u d) (.pub n)))
def ans1 (c : Client) (e u d n i : Nat) : Term :=
  .aead (ansKey c e) (.pub i) (responseHdr c e) (answer u d n)
def reverseHdr (s : Nat) : Term := .pair (.pub 11) (.pair (.pub 15) (.pub s))
def ans2 (s d n i : Nat) : Term :=
  .aead (cek s) (.pub i) (reverseHdr s) (answer s d n)

/-- Metadata and device publications are sorted before deduction.
    Role labels are protected KDF labels, no raw CAK operation.
    The public list records time, endpoint and service labels, lengths,
    public framing and status. Response presence is computed from out. -/
def publish (now : Nat) (labels : List Nat) (out : Option Term) : List Term :=
  .pub now :: .pub (if out.isSome then 1 else 0) :: (labels.map Term.pub ++ out.toList)

inductive Publication (ρ : Scope) : Term → Prop
  | metadata : Publication ρ (.pub n)
  | longTerm (sort : ρ u = device .M) : Publication ρ (.datum u part)
  | role : Publication ρ (.kdf (.pair (.pw c) (.pub point)))
  | request (sort : ρ u = server) : Publication ρ (req1 c e u d n i)
  | response (sort : ρ u = device c) : Publication ρ (ans1 c e u d n i)
  | service (sort : ρ s = session s) : Publication ρ (packet c s d n (.pub i))
  | result (sort : ρ s = session s) : Publication ρ (ans2 s d n i)
  | signer : Publication ρ (.csk c)
  | serverSigner : Publication ρ .serverSign
  | factor : Publication ρ (.pw c)

theorem publish_exact (now : Nat) (labels : List Nat) (out : Option Term) :
    (publish now labels out).drop (2 + labels.length) = out.toList ∧
    (publish now labels out)[1]? = some (.pub (if out.isSome then 1 else 0)) := by
  rw [Nat.add_comm]
  simp [publish]

theorem publish_typed {ρ : Scope} {now labels out}
    (h : ∀ x ∈ out, Publication ρ x) :
    ∀ x ∈ publish now labels out, Publication ρ x := by
  intro x hx
  simp [publish] at hx
  rcases hx with rfl | rfl | ⟨_,_,rfl⟩ | he
  · exact .metadata
  · exact .metadata
  · exact .metadata
  · exact h _ he

theorem guarded_output {ρ : Scope} {z : Target} {x} (trusted : z ≠ device .M)
    (h : Publication ρ x) : guard ρ z x := by
  cases h with
  | metadata | signer | serverSigner | factor => trivial
  | longTerm sort => exact fun e => trusted (e.trans sort)
  | role => exact ⟨trivial,trivial⟩
  | request sort =>
    simp [req1, reqKey, hdr1, body, guard, sort]
  | response sort =>
    simp [ans1, ansKey, responseHdr, answer, guard, sort]
  | service sort =>
    simp [packet, sign, body, hdr2, cek, guard, sort]
  | result sort =>
    simp [ans2, answer, reverseHdr, cek, guard, sort]

/-- Every V1 packet's service data belongs to its session.
    The two kinds of V1 1FA messages have public payloads.
    Private 1FA envelopes use the explicit CEK interface above. -/
def Typed (ρ : Scope) (t : Tape) :=
  (∀ c s d n i, Event.send2 c s d n i ∈ events t → ρ s = session s) ∧
  (∀ r ∈ t, ∀ x ∈ r.2, Publication ρ x)

def Restricted (z : Target) (h : History) : Prop :=
  z ≠ device .M ∧ Event.control ∉ h ∧
  (∀ s, z = session s → ¬ Exposed h s)

theorem guarded_v1 {ρ : Scope} {t : Tape} {z : Target} {e x}
    (typed : Typed ρ t) (cut : Restricted z (events t))
    (he : e ∈ events t) (ho : Output e x) : guard ρ z x := by
  cases ho with
  | header => simp [hdr1, guard]
  | one => simp [first, body, guard]
  | responseHeader => simp [responseHdr, guard]
  | responseBody => simp [response, responseHdr, guard]
  | two => exact guarded_output cut.1 (.service (typed.1 _ _ _ _ _ he))
  | cap | extract | factor | hit => trivial
  | shared =>
    exact fun eq => cut.2.2 _ eq (.inr (.inr ⟨_, _, _, _, _, he⟩))
  | reveal => exact fun eq => cut.2.2 _ eq (.inr (.inl he))
  | control | serverDec | serverSign => exact (cut.2.1 he).elim

theorem invariant {ρ : Scope} {t : Tape} {z : Target} {x : Term}
    (typed : Typed ρ t) (cut : Restricted z (events t))
    (h : sees t x) : guard ρ z x := by
  apply image_enc.mp
  refine Bytes.AttackerKnows.induction (Image (guard ρ z)) (enc x) (trace t) ?_ ?_ h
  · rintro b ⟨y, rfl, hy⟩
    exact image_enc.mpr (guarded_op cut.1 (op_mono (fun _ => image_enc.mp) hy))
  · intro b hb
    obtain ⟨r, hr, y, rfl, hy⟩ := base.mp hb
    apply image_enc.mpr
    rcases hy with he | hp
    · exact guarded_v1 typed cut (List.mem_map_of_mem hr) he
    · exact guarded_output cut.1 (typed.2 r hr _ hp)


/-- The same compiled trace, truncated after i chronological batches. -/
def through (i : Nat) (t : Tape) := t.drop (t.length - i)
theorem horizon {i t x} (h : sees (through i t) x) : sees t x := by
  have hp := persistent (t.take (t.length - i)) h
  simpa [through] using hp

theorem matching {p : Policy} {pw : Client → Nat} {f : Bool} {h : History} {c s}
    (valid : Valid p pw f h) (clean : Ordinary h c s) : Restricted (session s) h := by
  refine ⟨by simp [session, device], clean.server, ?_⟩
  intro j eq
  have e : s = j := Sum.inl.inj eq
  exact e ▸ unexposed valid clean

theorem G3s {ρ t c s} {p : Policy} {pw : Client → Nat} {f : Bool}
    (typed : Typed ρ t) (valid : Valid p pw f (events t)) (clean : Ordinary (events t) c s)
    (i : Nat) :
    ¬ sees (through i t) (.key s) ∧ ¬ sees (through i t) (cek s) ∧
    ∀ u d, ρ u = session s → ¬ sees (through i t) (.datum u d) := by
  have g := matching valid clean
  exact ⟨fun h => invariant typed g (horizon h) rfl,
         fun h => invariant typed g (horizon h) rfl,
         fun _ _ sort h => invariant typed g (horizon h) sort.symm⟩

theorem private_service {ρ t c s d n iv} {p : Policy} {pw : Client → Nat} {f : Bool}
    (typed : Typed ρ t) (valid : Valid p pw f (events t)) (clean : Ordinary (events t) c s)
    (sent : Event.send2 c s d n iv ∈ events t) (i : Nat) :
    sees t (packet c s d n (.pub iv)) ∧ ¬ sees (through i t) (.datum s d) :=
  ⟨includes_v1 (know_output sent .two),
   (G3s typed valid clean i).2.2 _ _ (typed.1 _ _ _ _ _ sent)⟩

theorem one_request {ρ t} (typed : Typed ρ t) (ok : Event.control ∉ events t)
    (c : Client) (e i : Nat) :
    ¬ sees (through i t) (reqKey c e) ∧
    ∀ u d, ρ u = server → ¬ sees (through i t) (.datum u d) := by
  have cut : Restricted server (events t) :=
    ⟨by simp [server, device], ok, fun _ eq => by cases eq⟩
  exact ⟨fun h => (invariant typed cut (horizon h)).1 rfl,
    fun _ _ sort h => invariant typed cut (horizon h) sort.symm⟩

theorem one_response {ρ t c} (typed : Typed ρ t) (ok : Event.control ∉ events t)
    (honest : c ≠ Client.M) (e i : Nat) :
    ¬ sees (through i t) (ansKey c e) ∧
    ∀ u d, ρ u = device c → ¬ sees (through i t) (.datum u d) := by
  have cut : Restricted (device c) (events t) :=
    ⟨by simp [device, honest], ok, fun _ eq => by cases eq⟩
  exact ⟨fun h => (invariant typed cut (horizon h)).1 rfl,
    fun _ _ sort h => invariant typed cut (horizon h) sort.symm⟩

/-- The 1FA recipient private key is deliberately indispensable. -/
theorem recipient_boundary {t c e u d n i}
    (wire : sees t (ans1 c e u d n i)) (lost : sees t (.cak c)) :
    sees t (ansKey c e) ∧ sees t (.datum u d) := by
  have hdr := operate (Op.aad wire)
  have key := operate (Op.kdf (operate (Op.pair lost hdr)))
  have clear := operate (Op.serverVisible (operate (Op.decrypt wire key hdr)))
  exact ⟨key, operate (Op.left (operate (Op.right clear)))⟩

theorem request_boundary {t c e u d n i}
    (wire : sees t (req1 c e u d n i)) (lost : sees t .serverDec) :
    sees t (reqKey c e) ∧ sees t (.datum u d) := by
  have hdr := operate (Op.aad wire)
  have key := operate (Op.kdf (operate (Op.pair lost hdr)))
  have clear := operate (Op.visible (operate (Op.decrypt wire key hdr)))
  exact ⟨key, operate (Op.left (operate (Op.right (operate (Op.right clear)))))⟩


/- GOALS 724–733. A6a/A6b annotations are a projection, separate from
   protocol events. The key identifies a session, or an exact 1FA
   recipient, sender and fresh public ephemeral. Each kind of material
   below denotes the complete bundle, including all retained aliases.
   Supplying the faithful endpoint projection and effective cleanup are
   interface obligations. The recognizer does not inspect deduction. -/
abbrev Object := Target × Client × Nat

inductive End where
  | client | wsca
  deriving DecidableEq

inductive Stage where
  | matched | completed | use | finalReply | abandoned | timeout | erased
  deriving DecidableEq

abbrev Ledger := List ((Object × End) × Stage)
def activity (o : Object) (side : End) (l : Ledger) : List Stage :=
  (l.filter (fun a => decide (a.1 = (o,side)))).map Prod.snd
def disposition (f : Stage) : Bool :=
  f == .finalReply || f == .abandoned || f == .timeout
def afterLastUse : List Stage → Bool
  | .erased :: f :: rest =>
    disposition f && (rest.dropWhile (· == .use)).take 2 == [.completed, .matched]
  | _ => false
def clean (o : Object) (l : Ledger) : Bool :=
  afterLastUse (activity o .client l) && afterLastUse (activity o .wsca l)

theorem final_order {o l} (h : clean o l = true) (side : End) :
    ∃ f rest, activity o side l = .erased :: f :: rest ∧
      (f = .finalReply ∨ f = .abandoned ∨ f = .timeout) ∧
      (rest.dropWhile (· == .use)).take 2 = [.completed, .matched] := by
  have yes : afterLastUse (activity o side l) = true := by
    cases side
    · exact (Bool.and_eq_true_iff.mp h).1
    · exact (Bool.and_eq_true_iff.mp h).2
  unfold afterLastUse at yes
  split at yes
  · rename_i f rest eq
    refine ⟨f, rest, eq, ?_⟩
    simpa [disposition, or_assoc] using yes
  · contradiction

theorem erase_occurrence {o l} (h : clean o l = true) (side : End) :
    ∃ i : Nat, l[i]? = some ((o,side),Stage.erased) := by
  obtain ⟨f, rest, eq, _⟩ := final_order h side
  have mem : Stage.erased ∈ activity o side l := by simp [eq]
  obtain ⟨⟨k, a⟩, hp, ha⟩ := List.mem_map.mp mem
  obtain ⟨hm,hk⟩ := List.mem_filter.mp hp
  have eqk : k = (o,side) := of_decide_eq_true hk
  have eqa : a = .erased := ha
  subst k a
  obtain ⟨i, hi⟩ := List.mem_iff_getElem?.mp hm
  exact ⟨i,hi⟩

theorem both_erased {o l} (h : clean o l = true) :
    ∃ i j : Nat, i ≠ j ∧ l[i]? = some ((o,End.client),Stage.erased) ∧
       l[j]? = some ((o,End.wsca),Stage.erased) := by
  obtain ⟨i, hi⟩ := erase_occurrence h .client
  obtain ⟨j, hj⟩ := erase_occurrence h .wsca
  refine ⟨i, j, ?_, hi, hj⟩
  intro eq
  subst j
  simp [hi] at hj

theorem used_again (o : Object) (side : End) (l : Ledger) :
    clean o (((o,side),Stage.use) :: l) = false := by
  cases side <;> simp [clean, activity, afterLastUse]

def wrapping : Object → Term
  | (.inl s, _, _) => cek s
  | (.inr none, c, e) => reqKey c e
  | (.inr (some c), _, e) => ansKey c e

/-- Only honest sender signing material in each 1FA branch. For
    OPAQUE the three symbolic atoms represent client and server AKE
    material and the credential database. The selected C5 contract
    provides independence from the session key after cleanup. -/
def exposedMaterial (db : Nat) : Object → List Term
  | (.inr none, c, _) => [.csk c]
  | (.inr (some _), _, _) => [.serverSign]
  | (.inl _, _, _) => [.datum db 0, .datum db 1, .datum db 2]

def retained (o : Object) : List Term :=
  wrapping o :: match o.1 with
    | .inl s => [.key s]
    | .inr _ => []

def snapshot (db : Nat) (o : Object) (l : Ledger) : List Term :=
  exposedMaterial db o ++ if clean o l then [] else retained o

/-- A late snapshot is taken immediately before this commit's network
    observation. It is never removed later. -/
def attach (db : Nat) (o : Object) (l : Ledger) (r : Batch) : Batch :=
  (r.1, snapshot db o l ++ r.2)

theorem missing_cleanup {o : Object} {l : Ledger} {r : Batch} {db t}
    (cut : attach db o l r ∈ (t : Tape)) (miss : clean o l = false) :
    sees t (wrapping o) := by
  apply emitted cut
  right
  simp [attach, snapshot, miss, retained]

theorem snapshot_typed {ρ : Scope} {db o l} (dbRole : ρ db = device .M)
    (erased : clean o l = true) :
    ∀ x ∈ snapshot db o l, Publication ρ x := by
  intro x hx
  simp [snapshot, erased] at hx
  rcases o with ⟨z,c,e⟩
  cases z with
  | inl s =>
    simp [exposedMaterial] at hx
    rcases hx with rfl | rfl | rfl <;> exact .longTerm dbRole
  | inr rec =>
    cases rec <;> simp [exposedMaterial] at hx <;> subst x
    · exact .signer
    · exact .serverSigner

theorem cleanup_preserves {ρ : Scope} {db o l r} {later earlier : Tape}
    (typed : Typed ρ (later ++ r :: earlier))
    (dbRole : ρ db = device .M) (erased : clean o l = true) :
    Typed ρ (later ++ attach db o l r :: earlier) := by
  refine ⟨by simpa [events, attach] using typed.1, ?_⟩
  intro b mem x hx
  rcases List.mem_append.mp mem with left | right
  · exact typed.2 b (List.mem_append_left _ left) _ hx
  rcases List.mem_cons.mp right with rfl | tail
  · rcases List.mem_append.mp hx with snap | old
    · exact snapshot_typed dbRole erased _ snap
    · exact typed.2 r (by simp) _ old
  · exact typed.2 b (by simp [tail]) _ hx


theorem same_protocol (later earlier : Tape) (db o l r) :
    events (later ++ attach db o l r :: earlier) = events (later ++ r :: earlier) := by
  simp [events, attach]

theorem late {ρ : Scope} {db o l r} {later earlier : Tape}
    (typed : Typed ρ (later ++ r :: earlier)) (dbRole : ρ db = device .M)
    (protectedRecipient : Restricted o.1 (events (later ++ r :: earlier))) :
    let t := later ++ attach db o l r :: earlier
    (∀ x ∈ exposedMaterial db o, sees t x) ∧
    (sees t (wrapping o) ↔ clean o l = false) ∧
    (clean o l = true →
      ∀ i u d, ρ u = o.1 → ¬ sees (through i t) (.datum u d)) := by
  intro t
  have observed : attach db o l r ∈ t := by simp [t]
  have cut : Restricted o.1 (events t) := by
    rw [show events t = _ from same_protocol later earlier db o l r]
    exact protectedRecipient
  refine ⟨?_, ⟨?_, missing_cleanup observed⟩, ?_⟩
  · intro x hx
    exact emitted observed (.inr (List.mem_append_left _ (List.mem_append_left _ hx)))
  · intro h
    cases e : clean o l with
    | false => rfl
    | true =>
      have g := invariant (cleanup_preserves typed dbRole e) cut h
      rcases o with ⟨z,c,k⟩
      cases z with
      | inl => exact (g rfl).elim
      | inr rec => cases rec <;> exact (g.1 rfl).elim
  · intro e i u d sort h
    exact invariant (cleanup_preserves typed dbRole e) cut (horizon h) sort.symm

theorem late_opaque {ρ : Scope} {db l r s c run} {later earlier : Tape}
    {p : Policy} {pw : Client → Nat} {f : Bool}
    (typed : Typed ρ (later ++ r :: earlier)) (dbRole : ρ db = device .M)
    (valid : Valid p pw f (events (later ++ r :: earlier)))
    (ordinary : Ordinary (events (later ++ r :: earlier)) c s)
    (erased : clean (session s,c,run) l = true) :
    let o : Object := (session s,c,run)
    let t := later ++ attach db o l r :: earlier
    (∀ x ∈ exposedMaterial db o, sees t x) ∧
    ∀ i, ¬ sees (through i t) (.key s) ∧ ¬ sees (through i t) (cek s) ∧
    ∀ u d, ρ u = session s → ¬ sees (through i t) (.datum u d) := by
  intro o t
  have eq : events t = events (later ++ r :: earlier) := same_protocol _ _ _ _ _ _
  refine ⟨(late (o := o) (l := l) typed dbRole (matching valid ordinary)).1, ?_⟩
  apply G3s (p := p) (pw := pw) (f := f) (c := c) (cleanup_preserves typed dbRole erased)
  · rw [eq]; exact valid
  · rw [eq]; exact ordinary


/- 1FA material-level erasure tags. Each tag's key reference includes
   the complete object and endpoint via the surrounding tuple. Only
   an erase step can supply evidence. A failed cleanup counts as a
   touch, so an earlier successful cleanup cannot conceal it. -/
inductive Material where
  | cek | shared | ephemeral | sessionKey
  deriving DecidableEq

def bundle (o : Object) (side : End) (marks : List Material) : Bool :=
  marks.contains .cek &&
    match o.1 with
    | .inl _ => marks.contains .sessionKey
    | .inr recipient =>
      marks.contains .shared &&
        (if side == (if recipient.isSome then End.wsca else .client)
         then marks.contains .ephemeral else true)

abbrev Annotated := (Object × End) × Stage × List Material

def checkMark (a : Annotated) : (Object × End) × Stage :=
  (a.1, if a.2.1 == .erased && !bundle a.1.1 a.1.2 a.2.2 then .use else a.2.1)

theorem required_request {c e side marks} :
    bundle (server,c,e) side marks = true ↔
      Material.cek ∈ marks ∧ Material.shared ∈ marks ∧
        (side = End.client → Material.ephemeral ∈ marks) := by
  cases side <;> simp [bundle, server]

theorem required_response {c e side marks} :
    bundle (device c,c,e) side marks = true ↔
      Material.cek ∈ marks ∧ Material.shared ∈ marks ∧
        (side = End.wsca → Material.ephemeral ∈ marks) := by
  cases side <;> simp [bundle, device]

theorem checked_erase {o : Object} {a : List Annotated}
    (h : clean o (a.map checkMark) = true) (side : End) :
    ∃ (i : Nat) (marks : List Material), a[i]? = some ((o,side),Stage.erased,marks) ∧ bundle o side marks = true := by
  obtain ⟨i, hi⟩ := erase_occurrence h side
  rw [List.getElem?_map] at hi
  cases hx : a[i]? with
  | none => simp [hx] at hi
  | some item =>
    rcases item with ⟨⟨obj,who⟩,act,marks⟩
    simp [hx, checkMark] at hi
    obtain ⟨⟨rfl,rfl⟩, he⟩ := hi
    cases act <;> simp at he
    exact ⟨i, marks, hx, he⟩

/-- Distinct endpoint evidence after each local final use.
    The extra client use may be a timeout or local abandonment. -/
def retirement (o : Object) (client serverMarks : List Material) (final : Stage) :
    List Annotated :=
  [((o,.client),.erased,client), ((o,.client),final,[]),
   ((o,.wsca),.erased,serverMarks), ((o,.wsca),.finalReply,[]),
   ((o,.client),.use,[]), ((o,.wsca),.use,[]),
   ((o,.client),.completed,[]), ((o,.wsca),.completed,[]),
   ((o,.wsca),.matched,[]), ((o,.client),.matched,[])]

theorem retire_iff (o client serverMarks final) :
    clean o ((retirement o client serverMarks final).map checkMark) = true ↔
      bundle o .client client = true ∧ bundle o .wsca serverMarks = true ∧
      disposition final = true := by
  have empty : bundle o .client [] = false := by simp [bundle]
  cases a : bundle o .client client <;> cases b : bundle o .wsca serverMarks <;>
    cases final <;> simp [retirement, clean, activity, checkMark, afterLastUse, disposition, a, b, empty]

theorem missing_sender_ephemeral :
    let both := [Material.cek, .shared]
    let all := Material.ephemeral :: both
    let req : Object := (server,.C1,9)
    let ans : Object := (device .C1,.C1,10)
    clean req ((retirement req all both .finalReply).map checkMark) = true ∧
    clean ans ((retirement ans both all .finalReply).map checkMark) = true ∧
    clean req ((retirement req both all .finalReply).map checkMark) = false ∧
    clean ans ((retirement ans all both .finalReply).map checkMark) = false := by
  decide +kernel


/-- Bind a C5 disclosure to an actual earlier matching establishment
    in the projected service trace. The cleanup ledger is the supplied
    local-history projection for this run, including client disposal.
    Server close alone cannot discharge the ledger premises. -/
theorem late_session {ρ : Scope} {db s epoch run untilTime : Nat} {r : Batch} {c : Client}
    {later earlier : Tape} {p : Policy} {pw : Client → Nat} {f : Bool}
    {ledger : List Annotated} {sh : Bool} {pre atClose : History}
    (typed : Typed ρ (later ++ r :: earlier)) (dbRole : ρ db = device .M)
    (valid : Valid p pw f (events (later ++ r :: earlier)))
    (honest : c ≠ Client.M)
    (integrity : Event.control ∉ events (later ++ r :: earlier))
    (noReveal : Event.reveal s ∉ events (later ++ r :: earlier))
    (started : Occurs atClose (.establish c epoch run s sh true untilTime) pre)
    (noHit : ¬ Hit pre c)
    (closed : Occurs (events earlier) (.close s) atClose)
    (erased : clean (session s,c,run) (ledger.map checkMark) = true) :
    let o : Object := (session s,c,run)
    let t := later ++ attach db o (ledger.map checkMark) r :: earlier
    pre.length < atClose.length ∧ atClose.length < earlier.length ∧
    Occurs (events t) (.close s) atClose ∧
    (∀ x ∈ exposedMaterial db o, sees t x) ∧
    ∀ i, ¬ sees (through i t) (.key s) ∧ ¬ sees (through i t) (cek s) ∧
    ∀ u d, ρ u = session s → ¬ sees (through i t) (.datum u d) := by
  intro o t
  have ordinary : Ordinary (events (later ++ r :: earlier)) c s := by
    refine ⟨honest, integrity, noReveal, epoch, run, sh, untilTime, pre, ?_, noHit⟩
    obtain ⟨middle, eq⟩ := closed.trans started
    exact ⟨events later ++ r.1 :: middle, by
      simp only [events, List.map_append, List.map_cons, List.append_assoc, List.cons_append]
      rw [show List.map Prod.fst earlier = _ from eq]⟩
  have bound : atClose.length < earlier.length := by
    simpa [events] using closed.before
  refine ⟨started.before, bound, ?_, late_opaque typed dbRole valid ordinary erased⟩
  have cut : Occurs (events t) r.1 (events earlier) :=
    ⟨events later, by simp [t, events, attach]⟩
  exact cut.trans closed

/-- Per-message 1FA disclosure. The selected envelope must have been
    published before the snapshot. Its addressed CEK remains protected
    exactly when both endpoint projections pass the coverage check. -/
theorem late_1fa {ρ : Scope} {db r} {later earlier : Tape} {c : Client}
    {e u d n i : Nat} {ledger : List Annotated} (reply : Bool)
    (typed : Typed ρ (later ++ r :: earlier)) (dbRole : ρ db = device .M)
    (ok : Event.control ∉ events (later ++ r :: earlier)) (honest : c ≠ Client.M)
    (sort : ρ u = if reply then device c else server)
    (sent : ∃ b ∈ earlier, (if reply then ans1 c e u d n i else req1 c e u d n i) ∈ b.2) :
    let o : Object := (if reply then device c else server,c,e)
    let l := ledger.map checkMark
    let t := later ++ attach db o l r :: earlier
    sees t (if reply then ans1 c e u d n i else req1 c e u d n i) ∧
    (∀ x ∈ exposedMaterial db o, sees t x) ∧
    (sees t (wrapping o) ↔ clean o l = false) ∧
    (clean o l = true → ∀ j, ¬ sees (through j t) (.datum u d)) := by
  intro o l t
  have cut : Restricted o.1 (events (later ++ r :: earlier)) := by
    cases reply <;> simp [Restricted, o, session, server, device, honest, ok]
  obtain ⟨b,hb,hx⟩ := sent
  have mem : b ∈ t := by simp [t,hb]
  obtain ⟨shown, iffKey, hidden⟩ := late (l := l) (o := o) typed dbRole cut
  exact ⟨emitted mem (.inr hx), shown, iffKey, fun h j => hidden h j u d sort⟩


/- Concrete nonvacuity controls. Public identifiers 100 and 101
    index the additional private-envelope slots. Slot 102 denotes
    unrelated secret material allowed in the C5 snapshot. -/
namespace Sample
open Client

def scope : Scope
  | 100 => server
  | 101 => device C1
  | 102 => device .M
  | s => session s

def req := req1 C1 9 100 48 10 5
def ans := ans1 C1 10 101 49 10 6
def result := ans2 7 11 10 15
def decorate (e : Event) : Batch :=
  (e, match e with
  | .send1 .C1 .. => publish 0 [1,9,38] (some req)
  | .reply .C1 .. => publish 2 [2,10,39] (some ans)
  | .accept .. => publish 10 [3,7,40] (some result)
  | _ => [])
def history : Tape := Example.run.map decorate
def endRow : Batch := (.close 7, publish 11 [4] none)
def notifyRow : Batch := (.rejected [], publish 12 [5] (some (.kdf (.pair (.pw .C1) (.pub 8)))))
def before := endRow :: history
def allRows := notifyRow :: before

theorem typed_sample : Typed scope allRows := by
  constructor
  · intro c s d n i he
    change Event.send2 c s d n i ∈ .rejected [] :: .close 7 :: Example.run at he
    simp [Example.run, Example.cached, Example.sent, Example.mixed, Example.created,
      Example.confirmedRun, Example.responseSent, Example.reservedRun, Example.request] at he
    rcases he with ⟨_,rfl,_,_,_⟩
    rfl
  · intro b hb
    rcases List.mem_cons.mp hb with rfl | rest
    · apply publish_typed
      intro x hx
      simp at hx
      subst x
      exact .role
    rcases List.mem_cons.mp rest with rfl | rest
    · apply publish_typed
      simp
    obtain ⟨e, _, rfl⟩ := List.mem_map.mp rest
    simp only [decorate]
    split
    · apply publish_typed
      intro x hx
      simp at hx
      subst x
      exact .request rfl
    · apply publish_typed
      intro x hx
      simp at hx
      subst x
      exact .response rfl
    · apply publish_typed
      intro x hx
      simp at hx
      subst x
      exact .result rfl
    · simp

theorem sample_valid : Valid Example.p Example.password true (events allRows) :=
  .next (.next (Example.honest_run true) .close) .rejected

def receiveLedger :=
  retirement (device .C1,.C1,10) [.cek,.shared] [.cek,.shared,.ephemeral] .finalReply
def incomplete :=
  retirement (device .C1,.C1,10) [.cek,.shared] [.cek,.shared] .finalReply

theorem observed_wires :
    (∃ b ∈ before, req ∈ b.2) ∧ (∃ b ∈ before, ans ∈ b.2) ∧
    (∃ b ∈ before, result ∈ b.2) := by
  refine ⟨⟨decorate (.send1 .C1 0 1 4), ?_, ?_⟩,
          ⟨decorate (.reply .C1 0 1 4 2), ?_, ?_⟩,
          ⟨decorate (.accept 7 .C1 9 10), ?_, ?_⟩⟩
  all_goals first | (apply List.mem_cons_of_mem; apply List.mem_map_of_mem; decide) | simp [decorate, publish]

end Sample
end Spike.W19Privacy
