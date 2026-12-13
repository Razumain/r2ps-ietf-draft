import Spike.Knowledge

/-! V1 slice only. Interleaved prefix semantics. Single context, authorized
    current generation, one sign task and logical server clock. -/
namespace Spike

inductive Mode | one | two deriving DecidableEq
inductive Handler | create | sign deriving DecidableEq

def route : Mode → Nat → Option Handler
  | .one, 0 => some .create
  | .two, 1 => some .sign
  | _, _ => none

inductive Pending
  | reserved (ep r n : Nat)
  | released (ep r n : Nat)
  | confirmed (ep r : Nat)
  | trial (ep r : Nat)
  deriving DecidableEq

/-- Only one continuation per slot. Terminal commits clear it. -/
def change : Event → Option (Client × Option Pending)
  | .reserve c ep r n => some (c, some (.reserved ep r n))
  | .reply c ep r n _ => some (c, some (.released ep r n))
  | .factor c ep r true => some (c, some (.confirmed ep r))
  | .trial c ep r => some (c, some (.trial ep r))
  | .establish c .. | .guess c .. | .manage c _ => some (c, none)
  | _ => none

def pending (c : Client) : History → Option Pending
  | [] => none
  | a :: t => match change a with
    | some (j, q) => if c = j then q else pending c t
    | none => pending c t

def pe (kind : PolicyKind) (ep r : Nat) : PolicyEvent := ⟨kind, ep, r, true⟩

def actions : Event → List (Client × PolicyEvent)
  | .reserve c ep r _ | .trial c ep r => [(c, pe .evaluate ep r)]
  | .reply c ep r .. => [(c, pe .release ep r)]
  | .establish c ep r .. => [(c, pe .success ep r)]
  | .guess c ep r _ ok =>
    [(c, pe .release ep r), (c, pe (if ok then .success else .fail) ep r)]
  | .manage c e => [(c, e)]
  | _ => []

def applyAll (p : Policy) (c : Client) (s : p.State) : List (Client × PolicyEvent) → p.State
  | [] => s
  | (j, e) :: es => applyAll p c (if c = j then p.step e s else s) es

def account (p : Policy) (c : Client) : History → p.State
  | [] => p.init
  | a :: t => applyAll p c (account p c t) (actions a)

theorem apply_ok {p : Policy} {c : Client} {s : p.State} (hs : p.Ok s) (es) :
    p.Ok (applyAll p c s es) := by
  induction es generalizing s with
  | nil => exact hs
  | cons a es ih =>
    rw [applyAll]
    apply ih
    split
    · exact p.step_ok _ hs
    · exact hs

theorem account_ok (p : Policy) (c : Client) (t : History) : p.Ok (account p c t) := by
  induction t with
  | nil => exact p.start
  | cons _ _ ih => exact apply_ok ih _

def Unused (t : History) (c : Client) (n : Nat) :=
  (∀ s d, Event.record s c d n ∉ t) ∧ (∀ ep r, Event.reserve c ep r n ∉ t)

/-- A successful A2 insertion issues one pending ticket. Acceptance
    consumes that ticket. The retained replay cache is separate (Unused). -/
def ticket (c : Client) (n : Nat) : History → Option (Nat × Nat)
  | [] => none
  | .record s j d x :: t => if c = j ∧ n = x then some (s, d) else ticket c n t
  | .accept _ j _ x :: t => if c = j ∧ n = x then none else ticket c n t
  | _ :: t => ticket c n t

def Fresh (t : History) (s : Nat) := ∀ j b, ¬ Opened t s j b

def Hit (t : History) (c : Client) := ∃ ep r v, Event.guess c ep r v true ∈ t

/-- Shared sessions overapproximate disclosure on prior online success.
    A matched honest exchange has a fresh key even after a password leak.
    Unmatched creation requires prior factor access under the ideal contract. -/
def Binding (t : History) (c : Client) (shared matched : Bool) :=
  (matched = false → Prior t c) ∧
  (shared = true ↔ c = .M ∨ matched = false ∨ Hit t c)

def Checked (fix1 : Bool) (t : History) (s : Nat) (c : Client) (d n : Nat) :=
  Live t s c ∧ route .two 1 = some .sign ∧
  ∃ signer iv, Knows t (packet signer s d n iv) ∧ (fix1 = true → signer = c)

/-- An attacker can present any derivable packet arbitrarily often.
    Rejected receives are stuttering steps on the security state. A2 retains
    entries over this slice's entire observation horizon. -/
inductive Enabled (p : Policy) (pw : Client → Nat) (fix1 : Bool) (t : History) : Event → Prop
  | send1 : Enabled p pw fix1 t (.send1 c t.length r n)
  | reserve (input : ∃ epk, Knows t (.aenc (.sig c (first c epk r n))))
      (dispatch : route .one 0 = some .create) (free : pending c t = none)
      (fresh : Unused t c n)
      (ok : p.admit (pe .evaluate ep r) (account p c t) = true) :
      Enabled p pw fix1 t (.reserve c ep r n)
  | reply (waiting : pending c t = some (.reserved ep r n))
      (ok : p.admit (pe .release ep r) (account p c t) = true) :
      Enabled p pw fix1 t (.reply c ep r n t.length)
  | factor (waiting : pending c t = some (.released ep r n))
      (ke3 : verified = true) : Enabled p pw fix1 t (.factor c ep r verified)
  | establish (waiting : pending c t = some (.confirmed ep r))
      (ok : p.admit (pe .success ep r) (account p c t) = true)
      (binding : Binding t c b m) (fresh : Fresh t s) (future : t.length < u) :
      Enabled p pw fix1 t (.establish c ep r s b m u)
  | trial (free : pending c t = none)
      (ok : p.admit (pe .evaluate ep r) (account p c t) = true) :
      Enabled p pw fix1 t (.trial c ep r)
  | guess (waiting : pending c t = some (.trial ep r))
      (release : p.admit (pe .release ep r) (account p c t) = true)
      (result : ok = decide (v = pw c))
      (finish : p.admit (pe (if ok then .success else .fail) ep r)
        (p.step (pe .release ep r) (account p c t)) = true) :
      Enabled p pw fix1 t (.guess c ep r v ok)
  | manage (lifecycle : (e.reopen = true ∧ pending c t = none) ∨
        e.kind = .cancel ∨ e.kind = .expire)
      (ok : p.admit e (account p c t) = true) : Enabled p pw fix1 t (.manage c e)
  | close : Enabled p pw fix1 t (.close s)
  | send2 (live : Live t s c) : Enabled p pw fix1 t (.send2 c s d n t.length)
  | record (check : Checked fix1 t s c d n) (fresh : Unused t c n) :
      Enabled p pw fix1 t (.record s c d n)
  | accept (check : Checked fix1 t s c d n) (waiting : ticket c n t = some (s, d)) :
      Enabled p pw fix1 t (.accept s c d n)
  | rejected : Enabled p pw fix1 t (.rejected raw)
  | access : Enabled p pw fix1 t (.access c)
  | extract : Enabled p pw fix1 t (.extract c)
  | leak : Enabled p pw fix1 t (.leak c)
  | reveal (live : Live t s c) : Enabled p pw fix1 t (.reveal s)
  | control : Enabled p pw fix1 t .control

inductive Valid (p : Policy) (pw : Client → Nat) (fix1 : Bool) : History → Prop
  | empty : Valid p pw fix1 []
  | next : Valid p pw fix1 t → Enabled p pw fix1 t a → Valid p pw fix1 (a :: t)

end Spike
