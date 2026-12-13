import Spike.W19Agreement
import Spike.W19Mode

/-! Link the accepted 2FA path to the general G2 receiver.
    Local receipt identifiers count deliveries rather than all commits. -/
namespace Spike.W19
open DY
abbrev delivery := W19Mode.Delivery

def inbox : Log → List delivery
  | [] => []
  | .receive w :: b => inbox b ++ [⟨b.length,w⟩]
  | _ :: b => inbox b

theorem inbox_grows (b l : Log) : ∃ later, inbox (l ++ b) = inbox b ++ later := by
  induction l with
  | nil => exact ⟨[],by simp⟩
  | cons e l ih =>
    obtain ⟨xs,h⟩ := ih
    cases e <;> simp only [List.cons_append,inbox,h] <;> try exact ⟨xs,rfl⟩
    rename_i w
    exact ⟨xs ++ [⟨(l ++ b).length,w⟩],by simp⟩

theorem delivered {t b w} (o : At t (.receive w) b) :
    (inbox t)[(inbox b).length]? = some ⟨b.length,w⟩ := by
  obtain ⟨l,rfl⟩ := o
  obtain ⟨more,h⟩ := inbox_grows (.receive w :: b) l
  rw [h,inbox,List.append_assoc,List.getElem?_append_right (Nat.le_refl _)]
  simp

def atTime (t : Log) (j : Nat) := t.drop (t.length - j)
theorem before_commit {t b e} (o : At t e b) : atTime t b.length = b := by
  obtain ⟨l,rfl⟩ := o
  have eq : (l ++ e :: b).length - b.length = l.length + 1 := by simp; omega
  rw [atTime,eq]
  clear eq
  induction l with
  | nil => rfl
  | cons _ l ih => exact ih

def lookup (h : History) : Event → Option W19Mode.Session
  | .establish c _ _ s _ _ u =>
    if Event.close s ∈ h then none else some ⟨c,0,s,u,[1]⟩
  | _ => none

-- This map depends only on trusted configuration and the current
-- session table. There is no input request in either lookup.
def snapshot (cfg : Config) (t : Log) (j : Nat) : W19Mode.Snapshot where
  version := j
  current := fun _ => some 0
  handler := fun ty => if ty = 0 then some .create else if ty = 1 then some .sign else none
  modes := fun ty => if ty = 0 then some [.one]
    else if ty = 1 ∧ cfg.permitsSign j then some [.two] else none
  sessions := let h := hist cfg (atTime t j)
              h.filterMap (lookup h)

def receiver (cfg : Config) (t : Log) (parse : W19Mode.Parser) : W19Mode.Receiver where
  parse := parse
  schedule := fun j => some (snapshot cfg t j)
  -- Signed packet equality is part of decode. Reject a stale version.
  verify := fun j _ version _ => version == j

def Ask.request (q : Ask) (i : Term) :=
  W19Mode.Request.two q.client 1 q.sid q.data q.code i

theorem gate_live {t b e cfg q i} (o : At t e b) (ok : Eligible cfg b q) :
    W19Mode.active (snapshot cfg t b.length) b.length (q.request i) = true := by
  obtain ⟨ep,r,sh,m,u,h,lt⟩ := ok.1.1
  apply W19Mode.active_two.mpr
  refine ⟨⟨q.client,0,q.sid,u,[1]⟩,?_,rfl,rfl,rfl,by simpa [hist] using lt,by simp⟩
  simp only [snapshot,before_commit o]
  exact List.mem_filterMap.mpr ⟨_,h,by simp [lookup,ok.1.2]⟩

/-- A parser contract at the actual wire, including all object depths.
    No verifier, table or dispatch outcome is assumed. -/
def Canonical (parse : W19Mode.Parser) (q : Ask) (i : Term) :=
  (parse (q.wire i)).candidates = [q.request i] ∧
  ∀ names ∈ (parse (q.wire i)).objects, names.Nodup

theorem service_gate {t b rx q i cfg parse} (v : Run cfg t) (o : At t (.commit rx q i) b)
    (parser : Canonical parse q i) :
    ∃ a, At b (.receive (q.wire i)) a ∧ a.length = rx ∧
      ∀ phase, W19Mode.run (receiver cfg t parse) (inbox t) phase (inbox a).length b.length true =
        some ⟨phase,(inbox a).length,b.length,b.length,q.request i,[.two],.sign⟩ := by
  cases (o.step v).2 with
  | commit src ok =>
    obtain ⟨a,u,rfl⟩ := src
    refine ⟨a,u,rfl,fun phase => W19Mode.run_iff.mpr ?_⟩
    have single : W19Mode.decode parse (q.wire i) = some (q.request i) :=
      W19Mode.decode_iff.mpr ⟨parser.1,parser.2,rfl⟩
    exact ⟨_,_,snapshot cfg t b.length,.sign,[.two],
      W19Mode.stored.mpr ⟨delivered (o.trans u),single⟩,rfl,rfl,
      by simp [snapshot,Ask.request,W19Mode.Request.service,ok.2.1],Nat.le_of_lt u.lt,
      by simp [receiver,snapshot],gate_live o ok,by simp [Ask.request,W19Mode.Request.mode],rfl,rfl⟩

end Spike.W19
