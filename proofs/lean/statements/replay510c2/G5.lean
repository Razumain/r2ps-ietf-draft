import Statements.G5
/- W1.9 G5o. The finite certificate checks the independent store snapshots
   and provider choices. The soundness proof has no bound on the index,
   interval or number of events. No generated history is assumed valid. -/
namespace C2
open Statements Statements.G5
def subj : Subject := { Sample.opq with generation := ⟨1⟩ }
structure Write where
  stamp : Nat
  pre : Count
  post : Count
  activeKey : Nat
  usedKey : Nat
  released : Bool
  runRef : Nat
  paid : Bool
  independent : Bool
  deriving Inhabited, DecidableEq, Repr
abbrev Log := List Write
def atStep (w : Log) (i : Index) := (w.find? (·.stamp == i.val)).getD default
def bucket (w : Log) (n : Nat) (a : Interval) : Count :=
  w.foldl (fun c z => if z.stamp > n then c else
    if z.post.interval == a then z.post else if z.pre.interval == a then z.pre else c)
    ⟨a,0,0⟩
def lost (w : Log) (row : Row) : Bool :=
  let z := atStep w row.idx
  z.released && z.activeKey == z.usedKey && !z.paid
def independentKey (w : Log) (r : Run) (k : KeyRef) (src : Source) : Bool :=
  w.any fun z => z.independent && z.released && z.activeKey != k.val &&
    z.usedKey == k.val && z.runRef == r.val && src == .registration
def mark (w : Log) (r : Row) : Option (Index × Interval) :=
  if closesRow subj r then some (r.idx,(atStep w r.idx).post.interval) else none
def marks (w : Log) (t : History) : List (Index × Interval) :=
  (⟨0⟩,⟨0⟩) :: t.rows.filterMap (mark w)
def policy (ext : PolicyFacts) (w : Log) (B : Nat → Nat) (auto : Bool) : Policy :=
  { recommended ext with
    obs := { ext with
      installedKey := fun _ i s k => s = subj ∧ k.val = (atStep w i).activeKey
      retainsCharge := fun t i ch => ∃ j o a b, j ≤ i ∧ Has t j o (.AttemptReserved ch a b)
      installed := fun _ i s => i = ⟨0⟩ ∧ s = subj
      starts := fun t i s a => s = subj ∧ (i,a) ∈ marks w t
      total := fun _ i _ a => (bucket w (min i.val w.length) a).charged
      lifts := fun _ i _ a => (bucket w (min i.val w.length) a).h
      independent := fun slot r k src => slot = subj.slot ∧ independentKey w r k src
      unchargedInstalled := fun _ _ r => lost w r }
    B := fun _ => B
    opaqueEnabled := (· == subj)
    automatic := auto
    unlock := !auto
    recommendedLimits := none }
def paired (i : Index) (ch : Charge) (r : Row) : Bool :=
  match r.event with
  | .AttemptReserved x _ _ => decide (r.idx ≤ i) && x == ch
  | _ => false
def sameOutput (ch : Charge) (out : Term) (r : Row) : Bool :=
  match r.event with
  | .EvaluationReleased x y => x.subject != subj || x.reservation != ch.reservation ||
                              (x == ch && y == out)
  | _ => true
def uniqueId (o : Occurrence) (ch : Charge) (r : Row) : Bool :=
  match r.event with
  | .AttemptReserved x _ _ => x.subject != subj || x.reservation != ch.reservation || r.id == o
  | _ => true
def entry (w : Log) (t : History) (r : Row) : Bool :=
  match r.event with
  | .EvaluationReleased ch out => ch.subject != subj ||
      (ch.key.val == (atStep w r.idx).activeKey && t.rows.any (paired r.idx ch) &&
       t.rows.all (sameOutput ch out))
  | .AttemptReserved ch _ _ => ch.subject != subj || t.rows.all (uniqueId r.id ch)
  | .IndependentEvaluation slot run k src => slot != subj.slot || independentKey w run k src
  | .BudgetReopened who _ a b => who != subj ||
      (a.interval == b.interval && decide (a.charged ≤ b.charged) && b.h == a.h + 1)
  | .AttemptSettled ch result a b => ch.subject != subj || result == .success ||
      (a.interval == b.interval && decide (a.charged ≤ b.charged))
  | _ => true
def markCheck (w : Log) (t : History) (x : Index × Interval) : Bool :=
  x.2 == activeAfter t subj x.1 &&
    (marks w t).all fun y => y.2 != x.2 || y.1 == x.1
def checked (w : Log) (t : History) : Bool :=
  t.rows.all (fun r => !lost w r && entry w t r) && (marks w t).all (markCheck w t) &&
  owned t subj
set_option maxHeartbeats 1500000
theorem laws (ext : PolicyFacts) (w : Log) (B : Nat → Nat) (auto : Bool) (t : History)
    (ok : checked w t = true) :
    let p := policy ext w B auto
    Associated p t subj ∧ Intervals p t subj ∧ owned t subj = true ∧
    ∀ i a, p.obs.starts t i subj a → a = activeAfter t subj i := by
  simp only [checked, Bool.and_eq_true, List.all_eq_true, Bool.not_eq_true'] at ok
  obtain ⟨⟨rows, ms⟩, own⟩ := ok
  have release (i o ch out) (h : Has t i o (.EvaluationReleased ch out)) (hs : ch.subject = subj) :
      ch.key.val = (atStep w i).activeKey ∧
      (∃ j oid a b, j ≤ i ∧ Has t j oid (.AttemptReserved ch a b)) ∧
      ∀ j oid ch' out', Has t j oid (.EvaluationReleased ch' out') → ch'.subject = subj →
        ch'.reservation = ch.reservation → ch' = ch ∧ out' = out := by
    have hh := (rows _ h).2
    simp [entry, hs, List.any_eq_true, List.all_eq_true, Bool.and_assoc] at hh
    obtain ⟨key, ⟨⟨j,o',e⟩, mem, pr⟩, rest⟩ := hh
    refine ⟨key, ?_, ?_⟩
    · cases e <;> simp [paired] at pr
      obtain ⟨le, rfl⟩ := pr
      exact ⟨j,o',_,_,le,mem⟩
    · intro k oid ch' out' seen scope eq
      simpa [sameOutput,scope,eq] using rest _ seen
  have mk (i a) (hm : (i,a) ∈ marks w t) :
      a = activeAfter t subj i ∧ ∀ j, (j,a) ∈ marks w t → j = i := by
    have h := ms _ hm
    simp [markCheck,List.all_eq_true] at h
    exact ⟨h.1,fun j hj => by simpa using h.2 j a hj⟩
  refine ⟨⟨?_,?_,?_,?_⟩,⟨?_,?_,?_,?_,?_,?_⟩,own, fun i a h => (mk i a h.2).1⟩
  · intro r hr
    simpa [policy] using (rows _ hr).1
  · intro i o ch out hh hs
    have hr := release i o ch out hh hs
    exact ⟨⟨rfl,hr.1⟩,hr.2⟩
  · intro i o ch a b j oid ch' a' b' h h' hs hs' eq
    have x := (rows _ h).2
    simp [entry,hs,List.all_eq_true] at x
    simpa [uniqueId,hs',eq] using x _ h'
  · intro i o r k src h
    exact ⟨rfl, by simpa [entry] using (rows _ h).2⟩
  · intro i
    constructor
    · rintro (⟨rfl,_⟩|⟨o,r,task,tr,h⟩)
      · exact ⟨⟨0⟩,rfl,List.mem_cons_self⟩
      · exact ⟨(atStep w i).post.interval,rfl,List.mem_cons_of_mem _ (List.mem_filterMap.mpr
          ⟨_, h, by simp [mark,closesRow]⟩)⟩
    · rintro ⟨a, _, hm⟩
      rcases List.mem_cons.mp hm with eq|seen
      · exact Or.inl ⟨(Prod.mk.inj eq).1,rfl⟩
      obtain ⟨⟨j,o,e⟩,mem,h⟩ := List.mem_filterMap.mp seen
      cases e <;> simp [mark,closesRow] at h
      obtain ⟨rfl,rfl,_⟩ := h
      exact Or.inr ⟨o,_,_,_,mem⟩
  · intro i a b x y
    exact (mk i a x.2).1.trans (mk i b y.2).1.symm
  · intro i j a x y
    exact (mk j a y.2).2 i x.2
  · intro i o reason a b h
    simpa [entry, Bool.and_assoc] using (rows _ h).2
  · intro i o ch result a b h he hn
    simpa [entry, he, hn] using (rows _ h).2
  · intro i o ch out h he j le
    obtain ⟨k,id,a,b,kl,mem⟩ := (release i o ch out h he).2.1
    exact ⟨k,id,a,b,Nat.le_trans kl le,mem⟩

def within (r : Row) : Bool :=
  match r.event with
  | .AttemptReserved ch _ _ | .EvaluationReleased ch _ => decide (ch.interval.val ≤ 1)
  | .BudgetReopened _ _ c _ => decide (c.interval.val ≤ 1)
  | _ => true

theorem absent (t : History) (a : Interval) (large : 1 < a.val) (sm : t.rows.all within) :
    r t subj a = 0 ∧ c t subj a = 0 ∧ h t subj a = 0 := by
  have res : reserved t subj a = [] := by
    unfold reserved
    rw [List.filterMap_eq_nil_iff.mpr]
    · rfl
    intro x hx
    have hh := List.all_eq_true.mp sm x hx
    cases x with
    | mk i o e =>
      cases e <;> simp [within] at hh ⊢
      intro _ eq
      subst a
      omega
  have rel : released t subj a = [] := by
    unfold released
    rw [List.filterMap_eq_nil_iff.mpr]
    · rfl
    intro x hx
    have hh := List.all_eq_true.mp sm x hx
    cases x with
    | mk i o e =>
      cases e <;> simp [within] at hh ⊢
      intro _ eq
      subst a
      omega
  simp only [r,c,h,res,rel,List.length_nil, List.length_eq_zero_iff, true_and]
  apply List.filter_eq_nil_iff.mpr
  intro x hx
  have hh := List.all_eq_true.mp sm x hx
  cases x with
  | mk i o e =>
    cases e <;> simp [within] at hh ⊢
    intro _ eq
    subst a
    omega

def counts (w : Log) (B : Nat → Nat) (t : History) (n : Nat) (a : Interval) : Bool :=
  decide (r t subj a ≤ c t subj a) && decide (c t subj a ≤ B (h t subj a)) &&
    (bucket w n a).charged == c t subj a && (bucket w n a).h == h t subj a
def certificate (w : Log) (B : Nat → Nat) (t : History) : Bool :=
  t.rows.all (fun r => decide (r.idx.val ≤ w.length)) &&
  w.all (fun z => decide (z.pre.interval.val ≤ 1) && decide (z.post.interval.val ≤ 1)) &&
  (List.range (w.length+1)).all fun n =>
    let u := through t ⟨n⟩
    checked w u && u.rows.all within && counts w B u n ⟨0⟩ && counts w B u n ⟨1⟩

theorem emptyBucket (w : Log) (a : Interval) (n : Nat) (large : 1 < a.val)
    (sm : ∀ z ∈ w, z.pre.interval.val ≤ 1 ∧ z.post.interval.val ≤ 1) :
    bucket w n a = ⟨a,0,0⟩ := by
  induction w with
  | nil => rfl
  | cons z zs ih =>
    obtain ⟨pre,post⟩ := sm z (by simp)
    have h₁ : z.pre.interval ≠ a := by intro e; rw [e] at pre; omega
    have h₂ : z.post.interval ≠ a := by intro e; rw [e] at post; omega
    simpa [bucket,h₁,h₂] using ih (fun y hy => sm y (by simp [hy]))

theorem account (ext : PolicyFacts) (w : Log) (B : Nat → Nat) (auto : Bool) (t : History)
    (ok : certificate w B t = true) : accounting (policy ext w B auto) t := by
  intro s _ enabled u _
  have eq : s = subj := by simpa [policy] using enabled
  subst s
  simp only [certificate,Bool.and_eq_true, List.all_eq_true, decide_eq_true_eq] at ok
  obtain ⟨⟨bound, small⟩, all⟩ := ok
  let n := min u.val w.length
  have same : through t u = through t ⟨n⟩ := by
    unfold through
    congr 1
    apply List.filter_congr
    intro x hx
    have h := bound x hx
    change decide (x.idx.val ≤ u.val) = decide (x.idx.val ≤ min u.val w.length)
    simp only [decide_eq_decide]; omega
  obtain ⟨⟨⟨check,sm⟩,zero⟩,one⟩ := all n (List.mem_range.mpr (by unfold n; omega))
  rw [same]
  obtain ⟨assoc,ints,own,starts⟩ := laws ext w B auto _ check
  refine ⟨assoc,ints,own,starts,?_⟩
  intro a
  change r _ _ _ ≤ c _ _ _ ∧ c _ _ _ ≤ B (h _ _ _) ∧
     (bucket w n a).charged = c _ _ _ ∧ (bucket w n a).h = h _ _ _
  by_cases big : 1 < a.val
  · obtain ⟨hr,hc,hl⟩ := absent _ a big (List.all_eq_true.mpr sm)
    simp [hr,hc,hl,emptyBucket w a n big small]
  have cases : a = ⟨0⟩ ∨ a = ⟨1⟩ := by cases a; simp_all only [Interval.mk.injEq]; omega
  rcases cases with rfl|rfl
  · simpa [counts,Bool.and_assoc] using zero
  · simpa [counts,Bool.and_assoc] using one

#print axioms C2.laws
#print axioms C2.absent
#print axioms C2.emptyBucket
#print axioms C2.account

def fid : Subject := { Sample.fid with generation := ⟨1⟩ }
structure Receipt where
  id : Nat
  now : Nat
  live : Bool
  protectedInput : Bool
  verified : Bool
  spent : Bool
  deriving Inhabited
def receiptAt (xs : List Receipt) (o : Occurrence) : Receipt :=
  (xs.find? (·.id == o.val)).getD default
def web (ext : PolicyFacts) (xs : List Receipt) : Policy :=
  { recommended ext with obs := { ext with
    expiryReason := fun why => why.val = 1
    serverTime := fun _ o => ⟨(receiptAt xs o).now⟩
    verifiedInput := fun _ o => (receiptAt xs o).verified
    boundAcceptance := fun _ o => let z := receiptAt xs o
                                  z.live && z.protectedInput && z.spent } }

def issued (i : Index) (run : Run) (ch : Challenge) (now : Nat) (r : Row) : Bool :=
  match r.event with
  | .ChallengeIssued who run' ch' _ exp => who == fid && run' == run && ch' == ch &&
      decide (r.idx < i) && decide (now < exp.val)
  | _ => false
def once (ch : Challenge) (id : Occurrence) (r : Row) : Bool :=
  match r.event with
  | .AssertionAccepted _ who _ ch' _ _ _ _ _ => who != fid || ch' != ch || r.id == id
  | _ => true
def overdue (i : Index) (ch : Challenge) (now : Nat) (r : Row) : Bool :=
  match r.event with
  | .ChallengeIssued who _ ch' _ exp => who != fid || ch' != ch || decide (i < r.idx) ||
      decide (exp.val ≤ now)
  | _ => true
def serverCheck (xs : List Receipt) (t : History) (r : Row) : Bool :=
  let z := receiptAt xs r.id
  match r.event with
  | .ChallengeInvalidated ch _ => t.rows.all (overdue r.idx ch z.now)
  | .AssertionAccepted _ _ run ch _ _ _ up uv => up && uv &&
      (z.live && z.protectedInput && z.spent) && z.verified &&
      t.rows.any (issued r.idx run ch z.now) && t.rows.all (once ch r.id)
  | _ => true

theorem challenge (ext : PolicyFacts) (xs : List Receipt) (t : History)
    (ok : t.rows.all (serverCheck xs t)) : Challenges (web ext xs) t fid := by
  constructor
  · intro i o ch why h _ j a run tok exp before found
    have hh := List.all_eq_true.mp ok _ h
    simp [serverCheck,List.all_eq_true] at hh
    have later : ¬ i < j := Nat.not_lt_of_le before
    simpa [overdue,later,web,show ∀ x y : Time, (x ≤ y) = (x.val ≤ y.val) from fun _ _ => rfl]
      using hh _ found
  · intro i o rx run ch key origin rp up uv h
    have hh := List.all_eq_true.mp ok _ h
    simp only [serverCheck,Bool.and_eq_true,List.all_eq_true,List.any_eq_true] at hh
    obtain ⟨⟨⟨⟨⟨u,v⟩,⟨⟨l,p⟩,s⟩⟩,verified⟩,⟨⟨j,a,e⟩,seen,issue⟩⟩,other⟩ := hh
    refine ⟨u,v,?_,verified,?_,?_⟩
    · simp [web,l,p,s]
    · cases e <;> simp [issued] at issue
      obtain ⟨⟨⟨⟨rfl,rfl⟩,rfl⟩,lt⟩,time⟩ := issue
      exact ⟨j,a,_,_,lt,seen,time⟩
    · intro k b rx' run' key' origin' rp' up' uv' h'
      simpa [once] using other _ h'

#print axioms C2.challenge
end C2
