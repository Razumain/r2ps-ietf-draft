import Spike.Agreement
import Spike.Wire

/-! V1 slice only. G1b, G2, G3s. The sole session task permits sign.
    Server behavior is asserted only through honest processing. -/
namespace Spike
variable {p : Policy} {pw : Client → Nat} {f : Bool} {t b : History}
  {c : Client} {s d n ep r : Nat}

theorem released (h : pending c t = some (.released ep r n)) :
    ∃ k, Event.reply c ep r n k ∈ t := by
  obtain ⟨e, he, hc⟩ := continuation h
  cases e <;> simp [change] at hc
  all_goals first | (split at hc <;> simp_all) | (obtain ⟨rfl, rfl, rfl, rfl⟩ := hc; exact ⟨_, he⟩)

theorem reserved (h : pending c t = some (.reserved ep r n)) :
    Event.reserve c ep r n ∈ t := by
  obtain ⟨e, he, hc⟩ := continuation h
  cases e <;> simp [change] at hc
  all_goals first | (split at hc <;> simp_all) | (obtain ⟨rfl, rfl, rfl, rfl⟩ := hc; exact he)

/-- KE3 follows the same slot's response and matching 1FA request. The
    response echoes n and is signed by S under the CAK wrap. -/
theorem handshake (v : Valid p pw f t) (o : Occurs t (.factor c ep r true) b) :
    ∃ n k a, Occurs b (.reply c ep r n k) a ∧
      Event.reserve c ep r n ∈ a ∧ Knows b (response c k r n) := by
  obtain ⟨vb, step⟩ := o.step v
  cases step with
  | factor wait _ =>
    obtain ⟨k, hm⟩ := released wait
    obtain ⟨a, resp⟩ := locate hm
    cases (resp.step vb).2 with
    | reply h _ => exact ⟨_, _, a, resp, reserved h, know_output hm .responseBody⟩

/-- Server-side evidence, including for M. Fixed generation and slot follow
    from c. The same record must be used even at deferred acceptance. -/
theorem G1b (v : Valid p pw f t) (o : Occurs t (.accept s c d n) b) :
    Checked f b s c d n ∧ Event.close s ∉ b ∧ route .two 1 = some .sign ∧
    (∃ ep r sh matched u a, Occurs b (.establish c ep r s sh matched u) a ∧
      b.length < u ∧ Event.factor c ep r true ∈ a) ∧
    (∃ a, Occurs b (.record s c d n) a ∧ Checked f a s c d n ∧
      (∀ ep r, Event.reserve c ep r n ∉ t) ∧
      ∀ s' d' z, Occurs t (.record s' c d' n) z → s = s' ∧ d = d' ∧ a = z) ∧
    (∀ s' d' z, Occurs t (.accept s' c d' n) z → s = s' ∧ d = d' ∧ b = z) := by
  obtain ⟨vb, step⟩ := o.step v
  cases step with
  | accept h waiting =>
    have recorded := ticket_recorded waiting
    obtain ⟨ep, r, sh, m, u, created, time⟩ := h.1.1
    obtain ⟨a, start⟩ := locate created
    obtain ⟨z, recd⟩ := locate recorded
    refine ⟨h, h.1.2, h.2.1, ⟨ep, r, sh, m, u, a, start, time, ?_⟩,
      ⟨z, recd, ?_, no_cross_reuse v (o.trans recd), fun _ _ _ => unique_record v (o.trans recd)⟩,
      fun _ _ _ => unique_accept v o⟩
    · cases (start.step vb).2 with
      | establish waiting _ _ _ _ => exact confirmed waiting
    · cases (recd.step vb).2 with
      | record check _ => exact check

/-- Projection from actual handler commits independent of the trusted table. -/
def dispatch : Event → Option (Mode × Nat × Handler)
  | .reserve .. => some (.one, 0, .create)
  | .accept .. => some (.two, 1, .sign)
  | _ => none

def Verified (t : History) (f : Bool) : Event → Prop
  | .reserve j _ run nonce => ∃ k, Knows t (.aenc (.sig j (first j k run nonce)))
  | .accept sid j x nonce => Checked f t sid j x nonce
  | _ => False

theorem G2 (v : Valid p pw f t) (o : Occurs t e b)
    (h : dispatch e = some (m, ty, handler)) :
    Verified b f e ∧ route m ty = some handler := by
  cases (o.step v).2 <;> simp [dispatch] at h
  · obtain ⟨rfl, rfl, rfl⟩ := h
    exact ⟨by assumption, by assumption⟩
  · obtain ⟨rfl, rfl, rfl⟩ := h
    rename_i check _
    exact ⟨check, check.2.1⟩

theorem forbidden_mode (v : Valid p pw f t) (o : Occurs t e b) :
    dispatch e ≠ some (.one, 1, handler) := by
  intro h
  have contra := (G2 v o h).2
  contradiction

theorem map_cases : route .one 0 = some .create ∧ route .two 1 = some .sign ∧
    route .one 1 = none ∧ route .two 0 = none ∧
    (∀ m x, 1 < x → route m x = none) ∧ (∀ raw, dispatch (.rejected raw) = none) := by
  refine ⟨rfl, rfl, rfl, rfl, ?_, fun _ => rfl⟩
  intro m x hx
  cases m <;> unfold route <;> split <;> first | rfl | omega

/-- Ideal-interface premise excludes successful guesses before creation.
    Matching is aPAKE contract evidence. A reveal at either end uses the
    same session reference. No post-erasure branch is claimed. -/
structure Ordinary (t : History) (c : Client) (s : Nat) : Prop where
  honest : c ≠ .M
  server : Event.control ∉ t
  endpoints : Event.reveal s ∉ t
  matching : ∃ ep r sh u a, Occurs t (.establish c ep r s sh true u) a ∧ ¬ Hit a c

theorem unexposed (v : Valid p pw f t) (clean : Ordinary t c s) : ¬ Exposed t s := by
  obtain ⟨ep, r, sh, u, a, start, miss⟩ := clean.matching
  rintro (ctrl | rev | ⟨_, _, _, _, _, other⟩)
  · exact clean.server ctrl
  · exact clean.endpoints rev
  · have eq := (unique_session v start.member other).2.2.2.1
    cases (start.step v).2 with
    | establish _ _ binding _ _ =>
      rcases binding.2.mp eq with h | h | h
      · exact clean.honest h
      · contradiction
      · exact miss h

theorem G3s (v : Valid p pw f t) (clean : Ordinary t c s) :
    ¬ Knows t (.key s) ∧ ¬ Knows t (cek s) :=
  ⟨fun h => unexposed v clean (invariant h), fun h => unexposed v clean (invariant h)⟩

theorem G3s_prefix (v : Valid p pw f (later ++ t)) (clean : Ordinary t c s) :
    ¬ Knows t (.key s) ∧ ¬ Knows t (cek s) := by
  apply G3s (p := p) (pw := pw) (f := f) _ clean
  induction later with
  | nil => exact v
  | cons _ _ ih => cases v with | next prev _ => exact ih prev

/-- Separate extension for a designated private service atom only. -/
theorem private_data (v : Valid p pw f t) (clean : Ordinary t c s) (d : Nat) :
    ¬ Knows t (.datum s d) := fun h => unexposed v clean (invariant h)

/-- The sole cross-layer premise concerns reception in the symbolic view.
    Concrete checks are those supplied to HandlerStep. -/
theorem wire_to_record {w : WireChecks} {raw : Octets} {x : Term}
    (ok : HandlerStep w raw = some x) (received : Knows t x) :
    ∃ j s d n i, x = packet j s d n i ∧
      ∀ c, Live t s c → (f = true → j = c) → Unused t c n →
      Enabled p pw f t (.record s c d n) := by
  obtain ⟨j, s, d, n, i, _, _, _, _, _, _, _, _, rfl, _⟩ := HandlerStep.sound ok
  exact ⟨j, s, d, n, i, rfl, fun _ live bind fresh =>
    .record ⟨live, rfl, j, i, received, bind⟩ fresh⟩

end Spike
