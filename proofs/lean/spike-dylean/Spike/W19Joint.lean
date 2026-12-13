import Spike.W19Receiver
import Spike.W19Examples
import Spike.W19Privacy

/-! Agreement and privacy on one log. The view retains every DyLean
    output, adds time and service effects, and exposes the optional
    protected server reply at the commit that produces it. -/
namespace Spike.W19
open W19Privacy

-- A service commit reports its public status, receipt index and time.
-- The symbolic service result is an independent private data handle.
def serviceOutput (result : Nat → Option Nat) (now : Nat) (e : Row) : List Term :=
  match e with
  | .commit rx q _ =>
    publish now [1,rx] ((result now).map (fun d => ans2 q.sid d q.code now))
  | _ => [.pub now]

def tape (cfg : Config) (result : Nat → Option Nat) : Log → Tape
  | [] => []
  | e :: b => (project cfg e, serviceOutput result b.length e) :: tape cfg result b

theorem tape_events (cfg result t) : events (tape cfg result t) = hist cfg t := by
  induction t <;> simp_all [events,tape,hist]

theorem tape_publications (cfg result t) : Typed session (tape cfg result t) := by
  refine ⟨fun _ _ _ _ _ _ => rfl,?_⟩
  induction t with
  | nil => simp [tape]
  | cons e b ih =>
    intro r hr x hx
    rcases List.mem_cons.mp hr with rfl | m
    · change x ∈ serviceOutput result b.length e at hx
      cases e <;> simp only [serviceOutput,List.mem_singleton] at hx
      all_goals try exact hx.symm ▸ Publication.metadata
      apply publish_typed _ _ hx
      intro y hy
      simp only [Option.mem_def,Option.map_eq_some_iff] at hy
      obtain ⟨_,_,rfl⟩ := hy
      exact .result rfl
    · exact ih r m x hx

theorem tape_source {t e b} (o : At t e b) (cfg result) :
    (project cfg e, serviceOutput result b.length e) ∈ tape cfg result t := by
  obtain ⟨l,rfl⟩ := o
  induction l with
  | nil => exact List.Mem.head _
  | cons _ l ih => exact List.Mem.tail _ ih

theorem actual_reply {t b rx q iv result d} (o : At t (.commit rx q iv) b)
    (out : result b.length = some d) (cfg : Config) :
    sees (tape cfg result t) (ans2 q.sid d q.code b.length) := by
  apply emitted (tape_source o cfg result)
  right
  simp [serviceOutput,publish,out]

theorem actual_request {t b c s d n i} (o : At t (.core (.send2 c s d n i)) b)
    (cfg result) : sees (tape cfg result t) (packet c s d n (.pub i)) := by
  exact emitted (tape_source o cfg result) (.inl .two)

structure Matched (cfg : Config) (t : Log) (c : Client) (s : Nat) : Prop where
  honest : c ≠ .M
  serverOK : Event.control ∉ hist cfg t
  endpoints : Event.reveal s ∉ hist cfg t
  established : ∃ row pre ep r sh u, At t row pre ∧
    project cfg row = .establish c ep r s sh true u ∧ ¬ Hit (hist cfg pre) c

theorem independent {cfg t c s} (v : Run cfg t) (ok : Matched cfg t c s) :
    ¬ Exposed (hist cfg t) s := by
  rintro (ctrl | rev | ⟨j,ep,r,m,u,openJ⟩)
  · exact ok.serverOK ctrl
  · exact ok.endpoints rev
  obtain ⟨e,b,o,h⟩ := projected openJ
  obtain ⟨g,z,_,_,_,_,a,k,miss⟩ := ok.established
  obtain ⟨rfl,rfl⟩ := same_record v o a h k
  have eq := h.symm.trans k
  simp only [Event.establish.injEq] at eq
  obtain ⟨rfl,rfl,rfl,_,_,rfl,rfl⟩ := eq
  have honest := ok.honest
  cases (o.step v).2 with
  | core st =>
    simp only [project] at h
    subst_vars
    cases st with
    | establish _ _ binding =>
      rcases binding.2.mp rfl with bad | bad | hit
      · contradiction
      · contradiction
      · exact miss hit
  | assertion => simp [project] at h; grind
  | aliasUse => simp [project] at h; split at h <;> contradiction
  | _ => contradiction

theorem service_secrecy {cfg t c s} (v : Run cfg t) (ok : Matched cfg t c s)
    (result : Nat → Option Nat) (i : Nat) :
    let obs := through i (tape cfg result t)
    ¬ sees obs (.key s) ∧ ¬ sees obs (cek s) ∧
      ∀ d n, ¬ sees obs (.datum s d) ∧ ¬ sees obs (sign c s d n) ∧
        ¬ sees obs (answer s d n) := by
  intro obs
  have cut : Restricted (session s) (events (tape cfg result t)) := by
    rw [tape_events]
    refine ⟨by simp [session,device],ok.serverOK,fun j eq => ?_⟩
    exact (Sum.inl.inj eq : s = j) ▸ independent v ok
  have safe : ∀ {x}, sees obs x → guard session (session s) x :=
    fun h => W19Privacy.invariant (tape_publications cfg result t) cut (horizon h)
  exact ⟨fun h => safe h rfl,fun h => safe h rfl,
    fun _ _ => ⟨fun h => safe h rfl,fun h => (safe h).2.2.1 rfl,fun h => (safe h).2.1 rfl⟩⟩

-- PLAN §7.3. The export-key family is distinct by its KDF input tag.
-- These lemmas inspect the operation, without using any future cutoff.
def exportKey (run : Nat) := Term.kdf (.pair (.pub 99) (.pub run))
def keyOf : Term → Option Term
  | .aead key .. => some key
  | _ => none

def Wrapped (wire : Term) (s : Nat) :=
  keyOf wire = some (cek s) ∧ cek s ≠ .key s ∧ ∀ run, cek s ≠ exportKey run

theorem send_wrap {cfg t b c s d n i} (v : Run cfg t)
    (o : At t (.core (.send2 c s d n i)) b) (result) :
    Live (hist cfg b) s c ∧ sees (tape cfg result t) (packet c s d n (.pub i)) ∧
      Wrapped (packet c s d n (.pub i)) s := by
  cases (o.step v).2 with
  | core st =>
    cases st with
    | send2 live => exact ⟨live,actual_request o cfg result,rfl,by simp [cek],
        by simp [cek,exportKey]⟩

theorem reply_wrap {cfg t b rx q iv result d} (v : Run cfg t)
    (o : At t (.commit rx q iv) b) (out : result b.length = some d) :
    ServerEvidence cfg b rx q iv ∧ sees (tape cfg result t) (ans2 q.sid d q.code b.length) ∧
      Wrapped (ans2 q.sid d q.code b.length) q.sid :=
  ⟨(G1b v o).1,actual_reply o out cfg,rfl,by simp [cek],by simp [cek,exportKey]⟩

theorem first_wrap (c e u d n i run) :
    keyOf (req1 c e u d n i) = some (reqKey c e) ∧
    keyOf (ans1 c e u d n i) = some (ansKey c e) ∧
    reqKey c e ≠ exportKey run ∧ ansKey c e ≠ exportKey run := by
  simp [req1,ans1,keyOf,reqKey,ansKey,exportKey]

namespace Examples

theorem both_private :
    Matched cfg late .C1 7 ∧ Matched cfg late .C2 8 := by
  constructor
  · refine ⟨by decide,by decide,by decide,_,second,0,1,false,40,
      ⟨[.aliasUse 50 true,.commit 10 a (.pub 7),.commit 12 c (.pub 9),.commit 11 b (.pub 8),
        .receive (c.wire (.pub 9)),.receive (b.wire (.pub 8)),.receive (a.wire (.pub 7)),
        .core (.send2 .C2 8 1 10 9),.core (.send2 .C1 7 9 11 8),.core (.send2 .C1 7 9 10 7)],
        rfl⟩,rfl,?_⟩
    simp [Hit,hist,second,factor,reply,challenge,opened,start,project]
  · refine ⟨by decide,by decide,by decide,_,factor,0,37,false,41,
      ⟨[.aliasUse 50 true,.commit 10 a (.pub 7),.commit 12 c (.pub 9),.commit 11 b (.pub 8),
        .receive (c.wire (.pub 9)),.receive (b.wire (.pub 8)),.receive (a.wire (.pub 7)),
        .core (.send2 .C2 8 1 10 9),.core (.send2 .C1 7 9 11 8),.core (.send2 .C1 7 9 10 7),
        .core (.establish .C1 0 1 7 false true 40)],rfl⟩,rfl,?_⟩
    simp [Hit,hist,factor,reply,challenge,opened,start,project]

-- Late extraction is visible and the two independent session keys
-- remain outside the observer's closure for this trace.
theorem after_alias (i : Nat) :
    let obs := tape cfg (fun _ => some 15) late
    sees obs (.csk .C1) ∧ sees obs (ans2 7 15 10 doneC.length) ∧
    ¬ sees (through i obs) (.key 7) ∧ ¬ sees (through i obs) (.key 8) := by
  intro obs
  have aok : At late (.commit 10 a (.pub 7)) doneC := ⟨[.aliasUse 50 true],rfl⟩
  have seen : At late (.aliasUse 50 true) doneA := ⟨[],rfl⟩
  exact ⟨emitted (tape_source seen cfg (fun _ => some 15)) (.inl .extract),
    actual_reply (result := fun _ => some 15) aok rfl cfg,
    (service_secrecy overlap both_private.1 _ i).1,
    (service_secrecy overlap both_private.2 _ i).1⟩

end Examples
end Spike.W19
