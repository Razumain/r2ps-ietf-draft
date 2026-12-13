import replay12.Reader

namespace Replay510c2.G7
open Statements Statements.W789

deriving instance Repr for Change

/-- Body equality uses the export's injective representation of symbolic records. -/
structure CredentialState where
  record : Credential := none
  body : Bytes := default
  identifier : ObjectRef := default
  deriving DecidableEq, Inhabited, Repr

structure Decision where
  idx : Index
  slot : Slot
  pre : CredentialState
  post : CredentialState
  independent : Bool
  eligible : Bool
  deriving Inhabited, DecidableEq, Repr

structure Write where
  idx : Index
  id : Occurrence
  change : Change
  deriving DecidableEq, Inhabited, Repr

structure Log where
  peer : Peer
  slot : Slot
  decisions : List Decision
  writes : List Write
  replacementPowers : List Occurrence
  admissions : List (Occurrence × Slot)
  last : Index
  terminalEligible : Bool
  deriving DecidableEq, Repr

/-- A finite replay repeats its terminal state after its last decision. -/
def Log.eligibleAfter (l : Log) (i : Index) (p : Peer) : Prop :=
  p = l.peer ∧ ((∃ d ∈ l.decisions, d.idx = i ∧ d.eligible = true) ∨
    (l.last < i ∧ l.terminalEligible = true))

def Log.lookup (l : Log) (i : Index) (s : Slot) : Option Decision :=
  l.decisions.find? fun d => decide (d.idx = i ∧ d.slot = s)

def Log.scope (l : Log) : Life → Option Slot
  | .lift s .. | .elapsed s .. => some s.slot
  | .revoke p _ => if p = l.peer then some l.slot else none
  | .admitNew _ _ rx _ => l.admissions.lookup rx

def Log.appliesTo (l : Log) (life : Life) (s : Slot) : Prop :=
  match life with
  | .revoke p _ => p = l.peer ∧ s.ctx = p.ctx ∧ s.client = p.client
  | _ => l.scope life = some s

/-- Contract fields that the log does not observe remain parameters. -/
def view (l : Log) (outside : View) : View :=
  let snap := fun i s => (l.lookup i s).getD default
  { outside with change := { outside.change with
      honest := fun _ p => p = l.peer
      writeAt := fun i w x => (⟨i,w,x⟩ : Write) ∈ l.writes
      before := fun i s => (snap i s).pre.record
      after := fun i s => (snap i s).post.record
      priorBytes := fun i s => (snap i s).pre.body
      storedBytes := fun i s => (snap i s).post.body
      priorCredentialId := fun i s => (snap i s).pre.identifier
      installedCredentialId := fun i s => (snap i s).post.identifier
      independentEffects := fun i _ s _ => (snap i s).independent = true
      optional := fun life => (l.scope life).isSome = true
      appliesTo := l.appliesTo
      replacementPower := fun id => id ∈ l.replacementPowers
      eligibleAfter := l.eligibleAfter } }

def changeAt : Event → Option Change
  | .GenerationChange p s r k old new rec auth => some ⟨p,s,r,k,old,new,rec,auth⟩
  | _ => none

@[simp] theorem changeAt_event (x : Change) : changeAt x.event = some x := by
  cases x <;> rfl

def sameRun (r : Row) (p : Peer) (s : Slot) (run : Run) (k : ChangeKind) : Bool :=
  (changeAt r.event).any fun x => decide (x.peer = p ∧ x.slot = s ∧ x.run = run ∧ x.kind = k)

def sameAttempt (w : Write) (p : Peer) (s : Slot) (r : Run) (k : ChangeKind) : Bool :=
  decide (w.change.peer = p ∧ w.change.slot = s ∧ w.change.run = r ∧ w.change.kind = k)

def failureRow (l : Log) (t : History) (r : Row) : Bool :=
  match r.event with
  | .ChangeClosed p s run k out =>
    if p = l.peer ∧ out ≠ .success then
      !(t.rows.any fun row => sameRun row p s run k) &&
      !(l.writes.any fun w => sameAttempt w p s run k) &&
      ((l.lookup r.idx s).any fun d => decide (d.post = d.pre) && d.independent)
    else true
  | _ => true

def failureCheck (l : Log) (t : History) : Bool := t.rows.all (failureRow l t)

/-- Check the close event, both state snapshots, and the absence of a store
write separately on every decision of the execution. -/
theorem failedChanges (l : Log) (t : History) (outside : View)
    (checked : failureCheck l t = true) : G7b (view l outside) t := by
  intro i id p s run k out h
  obtain ⟨honest,failed,closed⟩ := h
  have hrow := List.all_eq_true.mp checked _ closed
  change p = l.peer at honest
  have active : p = l.peer ∧ out ≠ .success := ⟨honest,failed⟩
  simp only [failureRow, ite_eq_left active, Bool.and_eq_true,
    Bool.not_eq_true'] at hrow
  rcases hrow with ⟨⟨noCommit,_⟩,delta⟩
  have noNotice : ¬ ∃ j oid old new recId a,
      Has t j oid (.GenerationChange p s run k old new recId a) := by
    rintro ⟨j,oid,old,new,recId,a,e⟩
    have yes : (t.rows.any fun row => sameRun row p s run k) = true :=
      List.any_eq_true.mpr ⟨_, e, by simp [sameRun, changeAt]⟩
    rw [noCommit] at yes
    contradiction
  refine ⟨noNotice, ?_⟩
  cases hd : l.lookup i s with
  | none => simp [hd] at delta
  | some d =>
    simp [hd] at delta
    obtain ⟨eq,ok⟩ := delta
    simpa [view, hd] using And.intro (congrArg CredentialState.record eq) ok

def lifeOf : Event → Option Life
  | .AdminUnlock s lock auth => some (.lift s lock auth)
  | .LockExpired s lock now => some (.elapsed s lock now)
  | .ClientRevoked p auth => some (.revoke p auth)
  | .PolicyApplied p a rx true affected => some (.admitNew p a rx affected)
  | _ => none

@[simp] theorem lifeOf_event (life : Life) : lifeOf life.event = some life := by
  cases life <;> rfl

def revokedCheck (l : Log) (i : Index) : Bool :=
  !l.terminalEligible && l.decisions.all (fun d => decide (i ≤ d.idx → d.eligible = false))

def lifeRow (l : Log) (r : Row) : Bool :=
  match lifeOf r.event with
  | none => true
  | some life =>
    match l.scope life with
    | none => true
    | some s =>
      !l.replacementPowers.contains r.id &&
      match life with
      | .revoke _ _ => revokedCheck l r.idx
      | _ => (l.lookup r.idx s).any fun d => decide (d.post = d.pre)

def optionalCheck (l : Log) (t : History) : Bool := t.rows.all (lifeRow l)

theorem lifecycle (l : Log) (t : History) (outside : View)
    (checked : optionalCheck l t = true) : G7optional (view l outside) t := by
  intro i id p s life h
  obtain ⟨_,active,scope,event⟩ := h
  change (l.scope life).isSome = true at active
  have ⟨target, selected⟩ : ∃ target, l.scope life = some target := by
    cases hs : l.scope life with
    | none => simp [hs] at active
    | some target => exact ⟨target,rfl⟩
  have hrow := List.all_eq_true.mp checked _ event
  simp only [lifeRow, lifeOf_event, selected, Bool.and_eq_true, Bool.not_eq_true'] at hrow
  obtain ⟨power,row⟩ := hrow
  have noPower : ¬ (view l outside).change.replacementPower id := by
    intro mem
    change id ∈ l.replacementPowers at mem
    have yes : l.replacementPowers.contains id = true := List.contains_iff_mem.mpr mem
    rw [power] at yes
    contradiction
  refine ⟨noPower,?_⟩
  cases life with
  | revoke revoked _ =>
    simp only [revokedCheck, Bool.and_eq_true, Bool.not_eq_true'] at row
    obtain ⟨terminal,all⟩ := row
    intro j ge eligible
    change l.eligibleAfter j revoked at eligible
    rcases eligible.2 with ⟨d,mem,rfl,yes⟩ | ⟨_,yes⟩
    · have h := List.all_eq_true.mp all d mem
      have no := (of_decide_eq_true h) ge
      simp [yes] at no
    · rw [terminal] at yes
      contradiction
  | lift | elapsed | admitNew =>
    have eqSlot : target = s := Option.some.inj (selected.symm.trans scope)
    subst target
    apply Or.inr
    cases hd : l.lookup i s with
    | none => simp [hd] at row
    | some d =>
      have eq : d.post = d.pre := by simpa [hd] using row
      simp [view, hd, eq]

/-- Two independent finite tests compare all writes with the complete
change-event inventory, including scope and a unique occurrence per slot. -/
def writeRow (l : Log) (t : History) (w : Write) : Bool :=
  if w.change.peer = l.peer then
    (t.rows.any fun r => decide (r.idx = w.idx ∧ r.event = w.change.event)) &&
    l.writes.all (fun u => decide (u.idx = w.idx ∧ u.change.slot = w.change.slot → u = w))
  else true

def commitRow (l : Log) (t : History) (r : Row) : Bool :=
  match changeAt r.event with
  | none => true
  | some x =>
    if x.peer = l.peer then
      (l.writes.any fun w => decide (w.idx = r.idx ∧ w.change = x)) &&
      decide (x.peer.ctx = x.slot.ctx ∧ x.peer.client = x.slot.client) &&
      t.rows.all (fun u => (changeAt u.event).all fun y =>
        decide (u.idx = r.idx ∧ y.slot = x.slot → u.id = r.id ∧ y = x))
    else true

def writeCheck (l : Log) (t : History) : Bool :=
  l.writes.all (writeRow l t) && t.rows.all (commitRow l t)


theorem writeHasUniqueCommit (l : Log) (t : History) (outside : View)
    (checked : writeCheck l t = true) {i id x}
    (honest : (view l outside).change.honest i x.peer)
    (write : (view l outside).change.writeAt i id x) :
    (∃ o, Has t i o x.event) ∧
    (∀ w y, (view l outside).change.writeAt i w y → y.slot = x.slot → w = id ∧ y = x) := by
  simp only [writeCheck, Bool.and_eq_true] at checked
  have h := List.all_eq_true.mp checked.1 _ write
  change x.peer = l.peer at honest
  simp only [writeRow, ite_eq_left honest, Bool.and_eq_true, List.any_eq_true] at h
  obtain ⟨⟨r,mem,matched⟩,unique⟩ := h
  obtain ⟨idx,evt⟩ := of_decide_eq_true matched
  constructor
  · exact ⟨r.id, by cases r; cases idx; cases evt; exact mem⟩
  · intro w y wy scope
    have eq := List.all_eq_true.mp unique _ wy
    have written : (⟨i,w,y⟩ : Write) = ⟨i,id,x⟩ :=
      of_decide_eq_true eq ⟨rfl,scope⟩
    injection written with _ wid changeEq
    exact ⟨wid,changeEq⟩

theorem commitHasUniqueWrite (l : Log) (t : History) (outside : View)
    (checked : writeCheck l t = true) {i id x}
    (commit : CommitAt (view l outside) t i id x) :
    (∃ w, (view l outside).change.writeAt i w x) ∧
    (x.peer.ctx = x.slot.ctx ∧ x.peer.client = x.slot.client) ∧
    (∀ id' y, Has t i id' y.event → y.slot = x.slot → id' = id ∧ y = x) := by
  obtain ⟨honest,logged⟩ := commit
  change x.peer = l.peer at honest
  simp only [writeCheck, Bool.and_eq_true] at checked
  have h := List.all_eq_true.mp checked.2 _ logged
  simp only [commitRow, changeAt_event, ite_eq_left honest, Bool.and_eq_true,
    List.any_eq_true] at h
  rcases h with ⟨⟨⟨w,mem,matched⟩,scope⟩,unique⟩
  obtain ⟨idx,changeEq⟩ := of_decide_eq_true matched
  refine ⟨⟨w.id,?_⟩,of_decide_eq_true scope,?_⟩
  · cases w
    cases idx
    cases changeEq
    exact mem
  · intro oid y hy ys
    have eq := List.all_eq_true.mp unique _ hy
    simp only [changeAt_event, Option.all_some] at eq
    exact of_decide_eq_true eq ⟨trivial,ys⟩

end Replay510c2.G7

#print axioms Replay510c2.G7.changeAt_event
#print axioms Replay510c2.G7.failedChanges
#print axioms Replay510c2.G7.lifeOf_event
#print axioms Replay510c2.G7.lifecycle
#print axioms Replay510c2.G7.writeHasUniqueCommit
#print axioms Replay510c2.G7.commitHasUniqueWrite
