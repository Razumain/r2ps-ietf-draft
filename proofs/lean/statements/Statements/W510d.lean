import Statements.W510b

/-! W5.10d kernel controls. These run Joint directly, independently of
the exported case table and the comparison program. -/
namespace Statements.W510d
open Joint
open Transport.Example (peer req)
set_option maxRecDepth 8192
set_option maxHeartbeats 2400000

def input (a : Action) (n r : Nat) : Input :=
  { sample a n r with aligned := true }

def first (w : Store) (a : Action) (i r : Nat) : At :=
  ⟨w, { input a i r with installAuthority := true }, i⟩

def one := first {opq := {enrolled := false}} beginChange 1 11
def two := first one.post beginChange 2 12
def dropOne := first two.post cancelChange 3 11
def complete := first dropOne.post install 4 12

-- A closed run cannot be started again or installed. A sibling offer
-- remains eligible. Installation retires all offers for the old generation.
example : one.begun ∧ two.begun ∧ dropOne.cancelled ∧ !dropOne.ok ∧
    (first dropOne.post beginChange 4 11).begun = false ∧
    (first dropOne.post install 4 11).installed = false ∧
    complete.installed ∧ complete.post.opq.generation = ⟨1⟩ ∧
    complete.post.opq.enrolled ∧ complete.post.opq.offers = [] ∧
    complete.post.count = ⟨⟨4⟩,0,0⟩ ∧
    (first complete.post install 5 12).installed = false := by decide +kernel

def updateRun (a : Action) (permit : Bool) : Nat → Input
  | 0 => {input reserve 1 0 with update := true}
  | 1 => input finish 2 1
  | n => { input (if n == 2 then beginChange else a) (n+1) 23 with
            q := {req .two (n+1) with session := some ⟨peer.ctx,2⟩},
            changeKind := .update, installAuthority := permit }

-- A bound update is terminal on cancellation or unsuccessful validation.
-- A stale authorization cannot close another run or install a record.
example : (step (updateRun cancelChange false) 3).begun ∧
    (step (updateRun cancelChange false) 4).cancelled ∧
    (state (updateRun cancelChange false) 4).sid = none ∧
    (state (updateRun cancelChange false) 4).opq.generation = ⟨0⟩ ∧
    (step (updateRun install false) 4).cancelled ∧
    (state (updateRun install false) 4).sid = none ∧
    (step (updateRun install true) 4).installed ∧
    (state (updateRun install true) 4).opq.generation = ⟨1⟩ ∧
    (state (updateRun install true) 4).dead = [⟨peer.ctx,2⟩] ∧
    (step (updateRun install true) 5).installed = false := by decide +kernel

def expire (m : Mechanism) (delta r : Nat) : At :=
  let start : At := ⟨{}, {input reserve 1 0 with mech := m}, 1⟩
  ⟨start.post, {input timeout 2 r with mech := m, delta}, 2⟩

example : (expire .opq 9 1).timedOut = false ∧ (expire .opq 10 2).timedOut = false ∧
    (expire .opq 10 1).timedOut ∧ (expire .opq 10 1).post.count = ⟨⟨0⟩,1,0⟩ ∧
    (expire .opq 10 1).post.held = none ∧ (expire .fido 10 1).invalid ∧
    (expire .fido 10 1).post.spent = [⟨1⟩] ∧ (expire .fido 10 1).post.fido.pending = none := by
  decide +kernel

def stop (permit : Bool) (generation : Nat) : At :=
  ⟨(expire .fido 0 1).pre, {input block 2 0 with
    blockPermit := permit, expected := ⟨generation⟩, mech := .fido}, 2⟩

example : (stop false 0).ok = false ∧ (stop true 1).ok = false ∧
    (stop true 0).explicitBlock ∧ (stop true 0).post.fido.blocked ∧
    (stop true 0).post.spent = [⟨1⟩] ∧ (stop true 0).post.replay = (stop true 0).pre.replay ∧
    (({stop true 0 with x := {input block 2 0 with blockPermit := true}} : At).ok = false) := by
  decide +kernel

def endUpdate : At :=
  let d := step (updateRun install true) 4
  { d with x := { d.x with act := timeout, delta := 5 } }

example : endUpdate.sessionTimedOut ∧ endUpdate.post.sid = none ∧
    endUpdate.post.opq.offers = [] ∧ endUpdate.post.dead = [⟨peer.ctx,2⟩] ∧
    endUpdate.post.opq.generation = ⟨0⟩ := by decide +kernel

-- Occurrence offsets stay stable. Sequence is the native list order.
example : ((step (fun n => { Joint.P4.fidoRun true n with aligned := true }) 2).events.map Prod.fst)
      = [0,1,2,9,7,16,18] ∧
    ((step (fun n => { Joint.P4.unlockRun n with aligned := true }) 4).events.map Prod.fst)
      = [0,1,20,11,12,18] ∧
    ((step (fun n => { Joint.P4.switchRun n with aligned := true }) 4).events.map Prod.fst)
      = [0,1,2,15,14,21,6,7,16,18] := by decide +kernel

end Statements.W510d
