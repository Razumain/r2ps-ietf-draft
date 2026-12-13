import replay510c2.G7

namespace Replay510c2.G7
open Statements Statements.W789 Replay Replay12

structure Entry where
  stamp : Nat
  factor : Mechanism
  op : String
  serial : Nat
  kind : String
  now : Nat
  tag : String
  preGen : Nat
  preBody : Nat
  postGen : Nat
  postBody : Nat
  preDead : Bool
  postDead : Bool
  preSession : Nat
  postSession : Nat
  siblingPreGen : Nat
  siblingPreBody : Nat
  siblingPostGen : Nat
  siblingPostBody : Nat
  admin : Bool
  replaceAllowed : Bool
  installAllowed : Bool
  replayInserted : Bool
  priorRetired : Bool
  budgetStable : Bool
  spentChanged : Bool
  offersEmpty : Bool
  recordEqual : Bool
  siblingEqual : Bool
  deriving Inhabited

def nat (s : String) : Read Nat := do
  let some n := s.toNat? | throw ("expected number: " ++ s)
  return n

def bit (s : String) : Read Bool :=
  if s == "0" then pure false else if s == "1" then pure true else throw "bad bit"

def readEntry (line : String) : Read Entry := do
  let cols := line.splitOn "|"
  require (cols.length == 50) "decision width"
  let [i,c,client,f,op,serial,k,now,tag,g0,b0,g1,b1,d0,d1,s0,s1,
       og0,ob0,og1,ob1,admin,repl,auth,replay,retire,budget,spent,offers] := cols.take 29
    | throw "decision fields"
  require (c == "c0" && client == "client0" && ["opaque","fido2"].contains f) "decision scope"
  return ⟨← nat i, if f == "opaque" then .opq else .fido, op, ← nat serial, k, ← nat now, tag,
    ← nat g0, ← nat b0, ← nat g1, ← nat b1, ← bit d0, ← bit d1, ← nat s0, ← nat s1,
    ← nat og0, ← nat ob0, ← nat og1, ← nat ob1, ← bit admin, ← bit repl, ← bit auth,
    ← bit replay, ← bit retire, ← bit budget, ← bit spent, ← bit offers,
    ← bit cols[46]!, ← bit cols[47]!⟩

def home : Peer := ⟨⟨0⟩,⟨0⟩,⟨0⟩,⟨0⟩⟩

def localSlot (f : Mechanism) : Slot := ⟨home.ctx,home.client,f⟩

def codedGen (n : Nat) : Generation := ⟨(V.n n).code⟩

def cred (g b r : Nat) : CredentialState :=
  ⟨if b == 0 then none else some (codedGen g, ⟨(V.n r).code⟩),
   ⟨[UInt8.ofNat b]⟩, ⟨b⟩⟩

def Entry.slot (s : Entry) := localSlot s.factor
def Entry.sibling (s : Entry) := localSlot (if s.factor == .opq then .fido else .opq)
def Entry.kindOf (s : Entry) := (V.s s.kind.toUpper).change
def Entry.run (s : Entry) : Run := ⟨(V.n s.serial).code⟩
def Entry.auth (s : Entry) : Authority :=
  if s.kind == "update" then .session ⟨home.ctx, (V.n s.preSession).code⟩
  else .grant ⟨(V.n s.serial).code⟩

def Entry.wrote (s : Entry) := s.preGen != s.postGen || !s.recordEqual

def Entry.write (s : Entry) : Write :=
  ⟨⟨s.stamp⟩, ⟨s.stamp⟩,
   ⟨home,s.slot,s.run,s.kindOf,if s.preBody == 0 then none else some (codedGen s.preGen),
    codedGen s.postGen,⟨(V.n s.stamp).code⟩,s.auth⟩⟩

def Entry.failureEffects (s : Entry) : Bool :=
  s.replayInserted && s.budgetStable && !s.spentChanged && s.offersEmpty &&
  (s.preSession == s.postSession || (s.postSession == 0 && s.priorRetired))

def Entry.decision (s : Entry) : Decision :=
  ⟨⟨s.stamp⟩,s.slot,cred s.preGen s.preBody s.preBody,
   cred s.postGen s.postBody (if s.wrote then s.stamp else s.postBody),
   s.failureEffects,!s.postDead⟩

def Entry.siblingDecision (s : Entry) : Decision :=
  ⟨⟨s.stamp⟩,s.sibling,cred s.siblingPreGen s.siblingPreBody s.siblingPreBody,
   cred s.siblingPostGen s.siblingPostBody s.siblingPostBody, false, !s.postDead⟩

def Entry.connected (a b : Entry) : Bool :=
  a.factor == b.factor && a.postGen == b.preGen && a.postBody == b.preBody &&
  a.postDead == b.preDead && a.postSession == b.preSession &&
  a.siblingPostGen == b.siblingPreGen && a.siblingPostBody == b.siblingPreBody

def env (es : List Entry) : Env where
  getPeer := fun _ => home
  getSlot := fun k => localSlot (if k == .n 1 then .opq else .fido)
  getSubject := fun k => ⟨home,localSlot (if k == .n 1 then .opq else .fido),
    codedGen (es.head?.getD default).preGen⟩
  getAuthority := fun k =>
    match es.find? (fun s => s.op == "finalize" && k == .n s.serial) with
    | some s => s.auth
    | none => .grant ⟨k.code⟩
  getRequest := fun _ => default
  getResponse := fun _ => default
  getModeMap := fun _ => default
  getSuite := fun _ => default
  getPending := fun _ => default
  getBinding := fun _ => default
  getCharge := fun _ => default
  getCount := fun _ => default
  getTarget := fun _ => default
  getSetKeyRef := fun _ => ⟨[]⟩
  getSetSuite := fun _ => ⟨[]⟩
  getSetSession := fun _ => ⟨[]⟩
  hidden := fun _ _ => default
  term := fun n => ⟨n⟩
  terms := fun _ => ⟨[]⟩

def Entry.displaces (s : Entry) :=
  s.replaceAllowed && s.kind == "nil" && ["open","f-open"].contains s.tag &&
  s.preSession != 0 && s.postSession != 0 && s.preSession != s.postSession && s.priorRetired

/-- None is produced when this command did not displace a session. The
affected session comes from the actual retired pre-state row. -/
def Entry.admission (s : Entry) (rs : Rows12) : Read (Option (Occurrence × Slot × Row)) := do
  if !s.displaces then return none
  let [rx] := rs.filter fun r => r.stamp == s.stamp && r.tag == "RequestReceived"
    | throw "displacement receipt"
  let [ended] := rs.filter fun r => r.stamp == s.stamp && r.tag == "SessionEnded"
    | throw "displacement end"
  require (ended.arg "session" == .n s.preSession) "retired session"
  let affected : Finset Session := ⟨[⟨home.ctx,(V.n s.preSession).code⟩]⟩
  return some (⟨rx.id⟩,s.slot,⟨⟨s.stamp⟩,⟨rs.length + s.stamp⟩,
    .PolicyApplied home ⟨1⟩ ⟨rx.id⟩ true affected⟩)

def Entry.matches (d : Entry) (rs : Rows12) : Bool :=
  let has := fun name => rs.any (fun r => r.stamp == d.stamp && r.tag == name)
  let sy := rs.filter fun r => r.stamp == d.stamp && r.arg "contract" == .s "joint"
  sy.length == 1 && sy.all (fun r => r.ctx == "c0" && r.f "now" == .n d.now) &&
  (d.wrote == has "GenerationChange") &&
  ((d.tag == "abort") == has "ChangeClosed") &&
  ((d.tag == "unlock") == has "AdminUnlock") &&
  ((d.tag == "revoke") == has "ClientRevoked") &&
  (!["unlock","revoke"].contains d.tag || d.admin) &&
  (!d.wrote || (d.op == "finalize" && d.installAllowed && d.postGen == d.preGen + 1)) &&
  (d.preBody <= 2 && d.postBody <= 2 && d.siblingPreBody <= 2 && d.siblingPostBody <= 2) &&
  d.siblingEqual && d.siblingPreGen == d.siblingPostGen

structure CheckedHistory where
  log : Log
  trace : History

def storeLog (es : List Entry) (rows : List Row) (admissions : List (Occurrence × Slot)) : Log :=
  let first := es.head?.getD default
  let last := es.getLast?.getD default
  let powers := rows.filterMap fun row =>
    let life := lifeOf row.event
    let d := es[row.idx.val - 1]?.getD default
    if life.isSome && (d.installAllowed || !d.offersEmpty ||
      (d.kind == "update" && d.preSession != d.postSession && d.postSession != 0))
    then some row.id else none
  ⟨home,first.slot,es.flatMap (fun e => [e.decision,e.siblingDecision]),
      (es.filter Entry.wrote).map Entry.write,powers,admissions,
      ⟨last.stamp⟩,!last.postDead⟩

/-- Verify coverage and alignment before building the typed history. The
decision log covers every stamp, including local actions. -/
def build (key traceText decisionText : String) : Read CheckedHistory := do
  let rs ← read12 key traceText
  let es ← ((decisionText.splitOn "\n").filter (!·.isEmpty)).mapM readEntry
  let some last := es.getLast? | throw "no last decision"
  require (es.map Entry.stamp == (List.range es.length).map (·+1)) "decision gap"
  require ((es.zip es.tail).all (fun (a,b) => a.connected b)) "disconnected observations"
  require (rs.all (fun r => r.ctx == "c0" && 0 < r.stamp && r.stamp <= last.stamp)) "trace scope"
  require (es.all (·.matches rs)) "decision/trace correspondence"
  let admissions ← es.mapM (·.admission rs)
  let aa := admissions.filterMap id
  let typed := tr12 (env es) rs
  let trace : History := ⟨(typed.rows ++ aa.map (·.2.2)).mergeSort
    (fun a b => a.idx.val < b.idx.val || (a.idx == b.idx && a.id.val <= b.id.val))⟩
  return ⟨storeLog es trace.rows (aa.map (fun x => (x.1,x.2.1))), trace⟩


inductive Branch where
  | commit | failed | unlock | revoke | displace

def Branch.activates (b : Branch) (d : CheckedHistory) : Bool :=
  d.trace.rows.any fun row =>
    match b, row.event with
    | .commit, .GenerationChange .. => true
    | .failed, .ChangeClosed p _ _ _ out => p == d.log.peer && out != .success
    | .unlock, .AdminUnlock .. => true
    | .revoke, .ClientRevoked p _ => p == d.log.peer
    | .displace, .PolicyApplied p _ rx true affected =>
      p == d.log.peer && (d.log.admissions.lookup rx).isSome && !affected.items.isEmpty
    | _, _ => false

def Branch.test (b : Branch) (d : CheckedHistory) : Bool :=
  b.activates d &&
  match b with
  | .commit => !d.log.writes.isEmpty && writeCheck d.log d.trace
  | .failed => failureCheck d.log d.trace
  | _ => optionalCheck d.log d.trace

def certified (b : Branch) (d : Read CheckedHistory) : Bool :=
  match d with
  | .error _ => false
  | .ok c => b.test c

/-- Write and announcement parts of G7a. Full G7a also needs commit evidence. -/
def CommitProjection (l : Log) (v : View) (t : History) : Prop :=
  (∀ i w x, v.change.honest i x.peer → v.change.writeAt i w x →
    (∃ o, Has t i o x.event) ∧
    ∀ w' y, v.change.writeAt i w' y → y.slot = x.slot → w' = w ∧ y = x) ∧
  (∀ i id x, CommitAt v t i id x →
    (∃ w, v.change.writeAt i w x) ∧
    (x.peer.ctx = x.slot.ctx ∧ x.peer.client = x.slot.client) ∧
    ∀ id' y, Has t i id' y.event → y.slot = x.slot → id' = id ∧ y = x) ∧
  l.writes ≠ []

def Branch.statement (b : Branch) (outside : View) (d : CheckedHistory) : Prop :=
  let v := view d.log outside
  match b with
  | .commit => CommitProjection d.log v d.trace
  | .failed => G7b v d.trace
  | _ => G7optional v d.trace

theorem certifiedStatement (b : Branch) (d : Read CheckedHistory) (outside : View)
    (ok : certified b d = true) :
    ∃ c, d = .ok c ∧ b.activates c = true ∧ b.statement outside c := by
  cases d with
  | error msg => simp [certified] at ok
  | ok c =>
    simp only [certified, Branch.test, Bool.and_eq_true] at ok
    refine ⟨c,rfl,ok.1,?_⟩
    cases b with
    | commit =>
      have h := ok.2
      simp only [Bool.and_eq_true, Bool.not_eq_true'] at h
      exact ⟨fun _ _ _ => writeHasUniqueCommit _ _ _ h.2,
        fun _ _ _ => commitHasUniqueWrite _ _ _ h.2,
        fun eq => by simp [eq] at h⟩
    | failed => exact failedChanges _ _ _ ok.2
    | unlock | revoke | displace => exact lifecycle _ _ _ ok.2

end Replay510c2.G7

#print axioms Replay510c2.G7.certifiedStatement
