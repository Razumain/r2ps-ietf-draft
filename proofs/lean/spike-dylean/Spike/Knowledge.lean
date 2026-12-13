import Spike.Model

/-! V1 slice only. DyLean observations and closure invariant. -/
namespace Spike
open DY

instance : ExecTrace.Def where whole := Event

def view (t : History) : ExecTrace := ⟨t.reverse.toArray⟩

def Image (p : Term → Prop) (b : Bytes) := ∃ x, b = enc x ∧ p x

theorem image_enc {p : Term → Prop} {x : Term} : Image p (enc x) ↔ p x := by
  constructor
  · rintro ⟨y, eq, hy⟩
    exact enc_inj eq ▸ hy
  · exact fun h => ⟨x, rfl, h⟩

instance : Trace.BaseAttackerKnows.Def where
  whole := { AttackerKnows := fun _ e => Image (Output e) }

theorem op_mono {p q : Term → Prop} (h : ∀ x, p x → q x) {x} (hx : Op p x) : Op q x := by
  cases hx with
  | publicNum => exact .publicNum
  | insiderCSK => exact .insiderCSK
  | insiderCAK => exact .insiderCAK
  | insiderPW => exact .insiderPW
  | capability a => exact .capability (h _ a)
  | pair a b => exact .pair (h _ a) (h _ b)
  | left a => exact .left (h _ a)
  | right a => exact .right (h _ a)
  | signature a b => exact .signature (h _ a) (h _ b)
  | visible a => exact .visible (h _ a)
  | aEnc a => exact .aEnc (h _ a)
  | aDec a b => exact .aDec (h _ a) (h _ b)
  | protect a b c d => exact .protect (h _ a) (h _ b) (h _ c) (h _ d)
  | decrypt a b c => exact .decrypt (h _ a) (h _ b) (h _ c)
  | iv a => exact .iv (h _ a)
  | aad a => exact .aad (h _ a)
  | serverSig a b => exact .serverSig (h _ a) (h _ b)
  | serverVisible a => exact .serverVisible (h _ a)
  | toClient a => exact .toClient (h _ a)
  | clientOpen a b => exact .clientOpen (h _ a) (h _ b)
  | hash a => exact .hash (h _ a)
  | kdf a => exact .kdf (h _ a)

instance : Bytes.AttackerKnows.Def where
  whole := {
    Pred := fun p => Image (Op (fun x => p (enc x)))
    pred_monotone := by
      rintro p q h b ⟨x, rfl, hx⟩
      exact ⟨x, rfl, op_mono (fun _ => h _) hx⟩
  }

def Knows (t : History) (x : Term) : Prop := Bytes.AttackerKnows (enc x) (view t)

theorem base_iff {t : History} {b : Bytes} :
    (view t).BaseAttackerKnows b ↔ ∃ e ∈ t, Image (Output e) b := by
  change (∃ i : Nat, ∃ hi : i < t.reverse.toArray.size,
    Image (Output t.reverse.toArray[i]) b) ↔ _
  constructor
  · rintro ⟨i, hi, h⟩
    exact ⟨_, by simp, h⟩
  · rintro ⟨e, he, h⟩
    obtain ⟨i, hi, eq⟩ := Array.getElem_of_mem (show e ∈ t.reverse.toArray by simpa)
    exact ⟨i, hi, eq.symm ▸ h⟩

theorem know_output {e t x} (he : e ∈ (t : History)) (ho : Output e x) : Knows t x :=
  Bytes.AttackerKnows.of_base _ _ (base_iff.mpr ⟨e, he, image_enc.mpr ho⟩)

theorem know_op {t x} (h : Op (Knows t) x) : Knows t x :=
  Bytes.AttackerKnows.of_operation Bytes.AttackerKnows.Def.whole _ _ ⟨x, rfl, h⟩

/-- A ciphertext of unknown key must originate at a send. Regardless of
    provenance, decryption with a known key must preserve the invariant. -/
def Origin (t : History) (k i h m : Term) : Prop :=
  ∃ c sid d n iv, Event.send2 c sid d n iv ∈ t ∧ k = cek sid ∧ i = .pub iv ∧
    h = hdr2 sid ∧ m = .sig c (sign c sid d n)

def Safe (t : History) : Term → Prop
  | .pub _ => True
  | .csk c => Device t c
  | .cap c => CanSign t c
  | .cak c => c = .M
  | .pw c => Prior t c
  | .serverSign | .serverDec => .control ∈ t
  | .key s | .datum s _ => Exposed t s
  | .pair x y => Safe t x ∧ Safe t y
  | .sig c m => (CanSign t c ∨ Signed t c m) ∧ Safe t m
  | .aenc m => Safe t m
  | .aead k i h m =>
    Safe t i ∧ Safe t h ∧ (Safe t k → Safe t m) ∧ (Safe t k ∨ Origin t k i h m)
  | .ssig m | .toClient _ m | .kdf m => Safe t m
  | .hash _ => True

theorem safe_op {t x} (h : Op (Safe t) x) : Safe t x := by
  cases h with
  | publicNum | hash => exact trivial
  | insiderCSK | insiderPW => exact Or.inl rfl
  | insiderCAK => rfl
  | capability a => exact Or.inl a
  | pair a b => exact ⟨a, b⟩
  | left a => exact a.1
  | right a => exact a.2
  | signature a b => exact ⟨.inl a, b⟩
  | visible a => exact a.2
  | aEnc a | aDec a _ | serverSig _ a | serverVisible a | toClient a | clientOpen a _ | kdf a => exact a
  | protect a b c d => exact ⟨b, c, fun _ => d, .inl a⟩
  | decrypt a b _ => exact a.2.2.1 b
  | iv a => exact a.1
  | aad a => exact a.2.1

theorem safe_output {t : History} {e x} (he : e ∈ t) (ho : Output e x) : Safe t x := by
  cases ho with
  | header => simp [hdr1, Safe]
  | one =>
    refine ⟨Or.inr (.inl ⟨_, _, _, he, rfl⟩), ?_⟩
    simp [first, body, Safe]
  | responseHeader => simp [responseHdr, Safe]
  | responseBody => simp [response, responseHdr, Safe]
  | two =>
    refine ⟨trivial, by simp [hdr2, Safe], ?_, Or.inr ⟨_, _, _, _, _, he, rfl, rfl, rfl, rfl⟩⟩
    intro hk
    exact ⟨Or.inr (.inr ⟨_, _, _, _, he, rfl⟩), ⟨trivial, trivial⟩, trivial, hk, trivial, trivial⟩
  | cap | extract => exact Or.inr he
  | factor => exact Or.inr (.inl he)
  | hit => exact Or.inr (.inr ⟨_, _, _, he⟩)
  | shared => exact Or.inr (.inr ⟨_, _, _, _, _, he⟩)
  | reveal => exact Or.inr (.inl he)
  | control => exact Or.inl he
  | serverDec | serverSign => exact he

/-- The induction is DyLean's least-fixed-point principle on the actual
    chronological execution trace, including arbitrarily nested operations. -/
theorem invariant {t x} (h : Knows t x) : Safe t x := by
  apply image_enc.mp
  refine Bytes.AttackerKnows.induction (Image (Safe t)) (enc x) (view t) ?_ ?_ h
  · rintro b ⟨y, rfl, hy⟩
    exact image_enc.mpr (safe_op (op_mono (fun _ => image_enc.mp) hy))
  · intro b hb
    obtain ⟨e, he, y, rfl, hy⟩ := base_iff.mp hb
    exact image_enc.mpr (safe_output he hy)

end Spike
