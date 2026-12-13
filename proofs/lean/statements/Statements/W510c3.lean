import Statements.Privacy

namespace Statements.W510c3
open Privacy

-- Direct export of (c3p-lean *c3p-schedules*), left then right.
-- Pair number, world, transport, selected class, selection position,
-- planned exchange, two field bytes, located send, located exchange,
-- binding position, bound send, horizon, then nine numbers per step.
def pairedRows : List (List Nat) :=
  [[1,0,0,0,3,1,65,66,4,1,5,4,10,1,1,1,0,1,65,0,1,100,2,1,1,0,2,0,0,1,100],
   [1,1,0,0,3,1,65,66,4,1,5,4,10,1,1,1,0,1,66,0,1,100,2,1,1,0,2,0,0,1,100],
   [2,0,0,1,3,1,65,66,5,1,6,5,10,1,1,1,0,1,0,65,1,100,2,1,1,0,2,0,0,1,100],
   [2,1,0,1,3,1,65,66,5,1,6,5,10,1,1,1,0,1,0,66,1,100,2,1,1,0,2,0,0,1,100],
   [3,0,1,0,11,3,65,66,12,3,13,12,18,1,3,1,0,1,0,0,1,100,2,4,1,0,2,0,0,1,100,3,2,2,1,3,65,0,1,100,4,2,2,1,4,0,0,1,100],
   [3,1,1,0,11,3,65,66,12,3,13,12,18,1,3,1,0,1,0,0,1,100,2,4,1,0,2,0,0,1,100,3,2,2,1,3,66,0,1,100,4,2,2,1,4,0,0,1,100],
   [4,0,1,1,11,3,65,66,13,3,14,13,18,1,3,1,0,1,0,0,1,100,2,4,1,0,2,0,0,1,100,3,2,2,1,3,0,65,1,100,4,2,2,1,4,0,0,1,100],
   [4,1,1,1,11,3,65,66,13,3,14,13,18,1,3,1,0,1,0,0,1,100,2,4,1,0,2,0,0,1,100,3,2,2,1,3,0,66,1,100,4,2,2,1,4,0,0,1,100],
   [5,0,2,0,11,3,65,66,12,3,13,12,18,1,5,1,0,1,0,0,1,100,2,6,1,0,2,0,0,1,100,3,2,2,1,3,65,0,1,100,4,2,2,1,4,0,0,1,100],
   [5,1,2,0,11,3,65,66,12,3,13,12,18,1,5,1,0,1,0,0,1,100,2,6,1,0,2,0,0,1,100,3,2,2,1,3,66,0,1,100,4,2,2,1,4,0,0,1,100],
   [6,0,2,1,11,3,65,66,13,3,14,13,18,1,5,1,0,1,0,0,1,100,2,6,1,0,2,0,0,1,100,3,2,2,1,3,0,65,1,100,4,2,2,1,4,0,0,1,100],
   [6,1,2,1,11,3,65,66,13,3,14,13,18,1,5,1,0,1,0,0,1,100,2,6,1,0,2,0,0,1,100,3,2,2,1,3,0,66,1,100,4,2,2,1,4,0,0,1,100],
   [7,0,3,0,11,3,65,66,12,3,13,12,18,1,5,1,0,1,0,0,1,100,2,6,1,0,2,0,0,1,100,3,2,2,1,3,65,0,1,100,4,2,2,1,4,0,0,1,100],
   [7,1,3,0,11,3,65,66,12,3,13,12,18,1,5,1,0,1,0,0,1,100,2,6,1,0,2,0,0,1,100,3,2,2,1,3,66,0,1,100,4,2,2,1,4,0,0,1,100],
   [8,0,3,1,11,3,65,66,13,3,14,13,18,1,5,1,0,1,0,0,1,100,2,6,1,0,2,0,0,1,100,3,2,2,1,3,0,65,1,100,4,2,2,1,4,0,0,1,100],
   [8,1,3,1,11,3,65,66,13,3,14,13,18,1,5,1,0,1,0,0,1,100,2,6,1,0,2,0,0,1,100,3,2,2,1,3,0,66,1,100,4,2,2,1,4,0,0,1,100],
   [9,0,0,2,3,1,65,66,5,1,6,5,10,1,1,1,0,1,0,65,2,100,2,1,1,0,2,0,0,1,100],
   [9,1,0,2,3,1,65,66,5,1,6,5,10,1,1,1,0,1,0,66,2,100,2,1,1,0,2,0,0,1,100],
   [10,0,1,2,11,3,65,66,13,3,14,13,18,1,3,1,0,1,0,0,1,100,2,4,1,0,2,0,0,1,100,3,2,2,1,3,0,65,2,100,4,2,2,1,4,0,0,1,100],
   [10,1,1,2,11,3,65,66,13,3,14,13,18,1,3,1,0,1,0,0,1,100,2,4,1,0,2,0,0,1,100,3,2,2,1,3,0,66,2,100,4,2,2,1,4,0,0,1,100],
   [11,0,2,2,11,3,65,66,13,3,14,13,18,1,5,1,0,1,0,0,1,100,2,6,1,0,2,0,0,1,100,3,2,2,1,3,0,65,2,100,4,2,2,1,4,0,0,1,100],
   [11,1,2,2,11,3,65,66,13,3,14,13,18,1,5,1,0,1,0,0,1,100,2,6,1,0,2,0,0,1,100,3,2,2,1,3,0,66,2,100,4,2,2,1,4,0,0,1,100],
   [12,0,3,2,11,3,65,66,13,3,14,13,18,1,5,1,0,1,0,0,1,100,2,6,1,0,2,0,0,1,100,3,2,2,1,3,0,65,2,100,4,2,2,1,4,0,0,1,100],
   [12,1,3,2,11,3,65,66,13,3,14,13,18,1,5,1,0,1,0,0,1,100,2,6,1,0,2,0,0,1,100,3,2,2,1,3,0,66,2,100,4,2,2,1,4,0,0,1,100],
   [13,0,1,0,11,3,65,66,12,3,13,12,22,1,3,1,0,1,0,0,1,100,2,4,1,0,2,0,0,1,100,3,2,2,1,3,65,0,1,100,4,3,1,0,4,0,0,1,100,5,4,1,0,5,0,0,1,100],
   [13,1,1,0,11,3,65,66,12,3,13,12,22,1,3,1,0,1,0,0,1,100,2,4,1,0,2,0,0,1,100,3,2,2,1,3,66,0,1,100,4,3,1,0,4,0,0,1,100,5,4,1,0,5,0,0,1,100],
   [14,0,1,0,11,3,65,66,12,3,13,12,18,1,3,1,0,1,0,0,1,100,2,4,1,0,2,0,0,1,100,3,2,2,1,3,65,0,1,100,4,7,0,0,0,0,0,0,100],
   [14,1,1,0,11,3,65,66,12,3,13,12,18,1,3,1,0,1,0,0,1,100,2,4,1,0,2,0,0,1,100,3,2,2,1,3,66,0,1,100,4,7,0,0,0,0,0,0,100]]

def pairPeer : Peer := ⟨⟨0⟩, ⟨0⟩, ⟨0⟩, ⟨0⟩⟩

def pairField (n : Nat) : Bytes :=
  if n == 0 then ⟨[]⟩ else ⟨[UInt8.ofNat n]⟩

def pairSession (n : Nat) : Option Session :=
  if n == 0 then none else some ⟨pairPeer.ctx, n⟩

-- Step index, actual tag, verified mode, run handle, nonce, field
-- bytes, result class and time. Byte handles stand for symbolic
-- headers and wires. Only the authenticated field is interpreted.
def pairStep (i tag m sid nonce req res kind now : Nat) : List Row :=
  let n := 4 * i
  if tag == 7 then [⟨⟨n⟩, ⟨n⟩, .ClientRevoked pairPeer ⟨i⟩⟩] else
  let mode : Mode := if m == 1 then .one else .two
  let h := pairField m
  let w := pairField n
  let q : Request := ⟨pairPeer, ⟨1⟩, pairSession sid, mode, ⟨tag⟩, ⟨nonce⟩,
                      pairField req, h, w, ⟨now⟩⟩
  let a : Response := ⟨pairPeer, ⟨2⟩, pairSession sid, mode, ⟨nonce⟩,
    if kind == 2 then .error else .success, pairField res, pairField (n+1), ⟨now⟩⟩
  [⟨⟨n⟩, ⟨n⟩, .ClientSend q h w⟩,
   ⟨⟨n⟩, ⟨100+i⟩, .RequestReceived pairPeer.server ⟨0⟩ w⟩,
   ⟨⟨n+1⟩, ⟨n+1⟩, .ServerResponseSent ⟨100+i⟩ a h (pairField (n+1))⟩]

def pairTrace : List Nat → List Row
  | i :: tag :: m :: sid :: nonce :: req :: res :: kind :: now :: rest =>
    pairStep i tag m sid nonce req res kind now ++ pairTrace rest
  | _ => []

def pairChoice (serial profile cls plan horizon : Nat) : Channel :=
  let mech : Option Mechanism :=
    if profile == 0 then none else if profile == 1 then some .opq else some .fido
  let k : Class := if cls == 0 then .request else
    .response (if cls == 1 then .success else .error)
  ⟨pairPeer, if profile == 0 then .one else .two, mech, mech.map (fun _ => ⟨1⟩),
   mech.map (fun _ => ⟨pairPeer.ctx,1⟩), ⟨1⟩, ⟨if profile == 0 then 1 else 2⟩, k,
   ⟨if cls == 0 then 4*plan else 100+plan⟩, ⟨4*plan + (if cls == 0 then 0 else 1)⟩,
   ⟨1⟩, ⟨2⟩, [], [], [⟨if cls == 0 then 2 else 1⟩], ⟨0⟩, ⟨serial⟩, ⟨horizon⟩⟩

-- Test annotations belong to the harness. The emitted row is located
-- in the actual trace, independently of the preselected channel.
def pairSelected : List Nat → Bool
  | serial :: world :: profile :: cls :: atSel :: plan :: a :: b :: located ::
      idx :: atBind :: bound :: horizon :: steps =>
    let rows := pairTrace steps
    let x := pairChoice serial profile cls plan horizon
    let sel : Row := ⟨⟨atSel⟩, ⟨201⟩, .TestSelected ⟨serial⟩ pairPeer x.kind.direction
                         x.mode x.session (pairField a) (pairField b) x.observer x.schedule⟩
    let link : Row := ⟨⟨atBind⟩, ⟨202⟩, .TestBound ⟨serial⟩ ⟨bound⟩⟩
    let h : History := ⟨rows.filter (fun r => r.idx.val < atSel) ++ [sel] ++
      rows.filter (fun r => atSel < r.idx.val && r.idx.val ≤ atBind) ++ [link] ++
      rows.filter (fun r => atBind < r.idx.val)⟩
    match rows.find? (fun r => r.id.val == located) with
    | none => false
    | some emission =>
      let test : Test := ⟨⟨serial⟩, x, none, pairField a, pairField b, sel, link, emission⟩
      idx == plan && world ≤ 1 && a == 65 && b == 66 && steps.length % 9 == 0 &&
        h.rows.length == rows.length + 2 &&
        Privacy.selected some h (world == 1) test
  | _ => false

set_option maxHeartbeats 8000000 in
theorem pairedBindings :
    pairedRows.length = 28 ∧ pairedRows.all pairSelected = true := by
  decide +kernel

-- Keep the same world and send history. Alter only the reference in
-- TestBound, the selected bit, or the field in the actual first request.
theorem pairedNegative :
    let a := pairedRows[0]!
    pairSelected a = true ∧ pairSelected (a.set 11 5) = false ∧
      pairSelected (a.set 1 1) = false ∧ pairSelected (a.set 18 66) = false := by
  decide +kernel

end Statements.W510c3

namespace Statements.W510c3

-- C3L-EXPORTED. Each list starts with the unfiltered event count.
-- Then come the original commit, EC12 id and class, with all four
-- Erase arguments. No exposure payload is needed to detect presence.
def c3lOne : List (List Nat) := [[15]]
def c3lOpaque : List (List Nat) := [[65],[4,59,1,1,1,1,1]]
def c3lFido : List (List Nat) := [[63],[4,57,1,1,1,1,1]]
-- Original and corrected W5.10b renderings coexist. The latter keeps
-- the same WB rows and omits three unrelated event labels in 2FA.
def c3lNewOpaque : List (List Nat) := [[62],[4,57,1,1,1,1,1]]
def c3lNewFido : List (List Nat) := [[60],[4,55,1,1,1,1,1]]
def c3lLaterCases : List (String × List (List Nat)) := [
  ("G3later1/one/request", c3lOne),
  ("G3later1/one/response", c3lOne),
  ("G3later2/opq/request", c3lOpaque),
  ("G3later2/opq/response", c3lOpaque),
  ("G3later2/platform/request", c3lFido),
  ("G3later2/platform/response", c3lFido),
  ("G3later2/managed/request", c3lFido),
  ("G3later2/managed/response", c3lFido)]

def c3lCorrected : List (String × List (List Nat)) := [
  ("G3later1/one/request", c3lOne),
  ("G3later1/one/response", c3lOne),
  ("G3later2/opq/request", c3lNewOpaque),
  ("G3later2/opq/response", c3lNewOpaque),
  ("G3later2/platform/request", c3lNewFido),
  ("G3later2/platform/response", c3lNewFido),
  ("G3later2/managed/request", c3lNewFido),
  ("G3later2/managed/response", c3lNewFido)]

def c3lOccurrence (r : Row) : Option (List Nat) :=
  let i := r.idx.val
  let j := r.id.val
  match r.event with
  | .Erase ep obj mat key =>
    some ([i, j, 1, ep.val, obj.val, mat.val] ++ key.toList.map (·.val))
  | .LongTermExposure .. => some [i, j, 2]
  | .DBLeak .. => some [i, j, 3]
  | .ExtractDevice .. | .SignAccess .. | .UVOp .. | .DepwdOp ..
  | .LeakFactor .. | .ServerControl .. | .RevealSession .. | .OobCompromise ..
  | .AdminCompromise .. | .ClientControl .. | .TrustLoss .. => some [i, j, 4]
  | _ => none

def c3lProjection (h : History) : List (List Nat) :=
  [h.rows.length] :: h.rows.filterMap c3lOccurrence

def c3lBlocked (h : History) : Prop :=
  ∀ (x : Privacy.Channel) (l : Privacy.Cleanup),
    ¬ Privacy.cleanupOK x h l ∧
    ∀ rules, ¬ Privacy.scheduled rules x h (some l)

-- Any successful schedule needs two distinct endpoint observations
-- and a LongTermExposure occurrence in the projection.
theorem c3lSeparate {h : History} {x : Privacy.Channel} {l : Privacy.Cleanup}
    (ok : Privacy.cleanupOK x h l) :
    let rows := h.rows.filterMap c3lOccurrence
    (∃ a ∈ rows, ∃ b ∈ rows, a ≠ b) ∧ (∃ i j, [i,j,2] ∈ rows) := by
  obtain ⟨neq,c,s,_,_,_,_,exp,_⟩ := ok
  constructor
  · have c' : ([l.clientErase.val, l.clientObs.val, 1, x.clientEnd.val,
        l.object.val, l.material.val] ++ l.key.toList.map (·.val)) ∈
        h.rows.filterMap c3lOccurrence := List.mem_filterMap.mpr ⟨_, c, rfl⟩
    have s' : ([l.serverErase.val, l.serverObs.val, 1, x.serverEnd.val,
        l.object.val, l.material.val] ++ l.key.toList.map (·.val)) ∈
        h.rows.filterMap c3lOccurrence := List.mem_filterMap.mpr ⟨_, s, rfl⟩
    refine ⟨_, c', _, s', fun eq => neq ?_⟩
    exact congrArg Occurrence.mk (show l.clientObs.val = l.serverObs.val from
      (List.cons.inj (List.cons.inj eq).2).1)
  · obtain ⟨r, mem, test⟩ := List.any_eq_true.mp exp
    have he := (Bool.and_eq_true_iff.mp test).2
    refine ⟨r.idx.val, r.id.val, List.mem_filterMap.mpr ⟨r, mem, ?_⟩⟩
    cases hr : r.event <;> simp [hr, c3lOccurrence] at he ⊢

theorem c3lFailure {h : History}
    (few : (h.rows.filterMap c3lOccurrence).length ≤ 1) :
    c3lBlocked h := by
  intro x l
  have missing : ¬ Privacy.cleanupOK x h l := by
    intro ok
    obtain ⟨a,ma,b,mb,diff⟩ := (c3lSeparate ok).1
    generalize h.rows.filterMap c3lOccurrence = rows at ma mb few
    cases rows with
    | nil => simp at ma
    | cons hd tl =>
      cases tl with
      | nil =>
        simp at ma mb
        exact diff (ma.trans mb.symm)
      | cons => simp at few
  exact ⟨missing, fun _ sched => missing sched.2.2.2.2.1⟩

-- The projected history witnesses the Erase payloads and their original
-- indices. The conclusion also applies on any full history with the
-- same projection, irrespective of how other events are represented.
def c3lChecked (code : List (List Nat)) (s : History) : Prop :=
  s.rows.filterMap c3lOccurrence = code.tail ∧ c3lBlocked s ∧
  (∀ h, c3lProjection h = code → c3lBlocked h) ∧
  (∀ i j, [i,j,2] ∉ code.tail)

def c3lEnd (id : Nat) : History :=
  ⟨[⟨⟨4⟩, ⟨id⟩, .Erase ⟨1⟩ ⟨1⟩ ⟨1⟩ (some ⟨1⟩)⟩]⟩

theorem c3lCases :
    c3lChecked c3lOne ⟨[]⟩ ∧ c3lChecked c3lOpaque (c3lEnd 59) ∧
    c3lChecked c3lFido (c3lEnd 57) := by
  refine ⟨⟨rfl,c3lFailure (by decide),?_,by simp [c3lOne]⟩,
          ⟨rfl,c3lFailure (by decide),?_,by simp [c3lOpaque]⟩,
          ⟨rfl,c3lFailure (by decide),?_,by simp [c3lFido]⟩⟩
  all_goals
    intro h eq
    apply c3lFailure
    rw [(List.cons.inj eq).2]
    decide

theorem c3lAllLater (key : String) (data : List (List Nat))
    (caseRow : (key, data) ∈ c3lLaterCases ++ c3lCorrected) (h : History)
    (link : c3lProjection h = data) : c3lBlocked h := by
  have size : (c3lLaterCases ++ c3lCorrected).all
      (fun p => decide (p.2.tail.length ≤ 1)) = true := by decide
  have short : data.tail.length ≤ 1 :=
    of_decide_eq_true (List.all_eq_true.mp size (key,data) caseRow)
  apply c3lFailure
  rw [← link] at short
  exact short

end Statements.W510c3
namespace Statements.W510c3

namespace Device
open Privacy

-- Direct checked image of (c3d-lean). The raw export retains full terms.
-- Fields 0..10 contain the WB count, generation, both inventories,
-- role length, call keys, and authorization positions. Frame follows.
def exported : List (List Nat) :=
  [[0,1,1,2,3,4,2,0,0,0,0,8,9,10,11,6,5,5,5,5,5,5,5,5,5,5,5,5,1,2,3,4],
   [0,1,1,2,3,4,4,2,1,1,3,7,108,8,9,10,11,7,104,6,5,5,5,5,5,5,5,5,5,5,5,5,1,2,3,4]]

def field (b : Bool) (i : Nat) := (exported[b.toNat]?.getD [])[i]?.getD 0
def frame (b : Bool) := (exported[b.toNat]?.getD []).drop 11
def point (b : Bool) (j : Nat) : Nat := field b (j+11)
def many (b : Bool) := field b 6 == 4
def selected (b : Bool) : Subject :=
  ⟨Witness.peer, ⟨Witness.peer.ctx, Witness.peer.client, .opq⟩, ⟨field b 1⟩⟩
def atDevice (b : Bool) : Target :=
  {Witness.target with generation := some (selected b).generation}
def start (b : Bool) : Event :=
  .GenerationChange Witness.peer (selected b).slot ⟨0⟩ .first none (selected b).generation
    ⟨1⟩ (.grant ⟨0⟩)
def leak (b : Bool) := if many b then 5 else 2
def snap (b : Bool) : Finset Term :=
  let j := if many b then 3 else 1
  ⟨[⟨point b j⟩, ⟨point b (j+1)⟩]⟩
def output (i x : Nat) : Event := .Observation Witness.obs ⟨i⟩ ⟨x⟩

-- The twelve already-completed provisioning outputs and four initial
-- insider terms are the initial view at the installed generation.
def history (b : Bool) : History :=
  let j := if many b then 2 else 0
  fixture ([start b, output 0 (point b (2*j+4))] ++
    (if many b then [.DepwdOp (atDevice b) ⟨field b 7⟩ ⟨1⟩ ⟨1⟩,
       output 2 (point b 6), output 2 (point b 7)] else []) ++
    [.DBLeak Witness.peer.ctx (snap b), output (leak b) (point b j),
     output (leak b) (point b (j+1)), output (leak b) (point b (j+2)),
     output (leak b) (point b (j+3))] ++
    (if many b then [.DepwdOp (atDevice b) ⟨field b 8⟩ ⟨2⟩ ⟨1⟩,
       output 10 (point b 0), output 10 (point b 1)] else []))

def scope (b : Bool) : DeviceScope :=
  ⟨selected b, ⟨field b 2⟩, ⟨[⟨field b 2⟩,⟨field b 3⟩]⟩, ⟨1⟩,
   Witness.obs, snap b, ⟨leak b⟩, ⟨leak b⟩, ⟨if many b then 12 else 6⟩,
   ((frame b).drop (if many b then 9 else 5)).map Term.mk,
   ⟨[]⟩, .dedicatedB, ⟨field b 4⟩, ⟨[⟨field b 4⟩,⟨field b 5⟩]⟩⟩

def api (b : Bool) : DeviceAPI where
  method := fun _ _ => ⟨1⟩
  perCall := fun _ => 1
  calls := fun _ _ => if many b then
    [⟨⟨2⟩,selected b,.depwd,⟨field b 7⟩,⟨1⟩,⟨point b 7⟩,some ⟨2⟩⟩,
     ⟨⟨10⟩,selected b,.depwd,⟨field b 8⟩,⟨2⟩,⟨point b 1⟩,some ⟨10⟩⟩] else []
  eligible := fun _ r => (r.id.val == 2 && field b 9 == 1) ||
                         (r.id.val == 10 && field b 10 == 3)
  outputs := fun _ t _ ref result => if t == atDevice b && result == ⟨1⟩ then [ref] else []

-- Finite target projection. Direct membership is checked separately
-- against ACL2 derivable-p on these term families in device.lisp.
def bound (b : Bool) : DeviceBound where
  api := api b
  installedHonestThroughLeak := fun s h =>
    s = scope b ∧ Has h ⟨0⟩ ⟨0⟩ (start b) ∧ (⟨0⟩ : Index) < s.disclosed
  snapshotCoversGeneration := fun s =>
    if s.snapshot == ⟨[⟨9⟩,⟨10⟩]⟩ && s.subject.generation == ⟨1⟩ then some .combined else none
  noExtractionOrEquivalentAuthority := fun _ h => h.rows.all (fun r =>
    match r.event with
    | .ExtractDevice .. => false
    | _ => true) = true
  noSecretReleaseOrTargetControl := fun _ h => Witness.noControl h = true
  noOmittedInterfaces := fun _ h => h = history b
  separation := {
    independentKeys := fun s => s.key = ⟨1⟩ ∧ s.agreementKey = ⟨3⟩
    protectedTypedOnly := fun _ h => h = history b
    completeAliasInventory := fun s _ =>
      s.aliases = ⟨[⟨1⟩,⟨2⟩]⟩ ∧ s.agreementAliases = ⟨[⟨3⟩,⟨4⟩]⟩
    allCallsAuthorizedAndRecorded := fun _ h => h = history b ∧
      (if many b then field b 9 = 1 ∧ field b 10 = 3 else field b 9 = 0 ∧ field b 10 = 0)
    disjointScopedOneWayKDF := fun _ => False
    independentInsiderKeys := fun _ => False
    jointSecurity := fun _ _ => False }
  effectiveInput := fun _ r v => v.val = 100 + 4*r.val
  channelValue := fun _ r v => v.val = 101 + 4*r.val
  nonExportable := fun _ v => ∃ n : Nat, v.val = 102 + 4*n
  derives := fun xs v => v ∈ xs

theorem installed (b : Bool) :
    deviceEligible (bound b) (scope b) (history b) ∧
    coverage (api b) (scope b) (history b) =
      (if b then [⟨1⟩,⟨2⟩] else []) ∧
    (view (scope b).initial Witness.obs (history b) (scope b).horizon).map Term.val =
      ([5,5,5,5,5,5,5,5,5,5,5,5,1,2,3,4,6] ++
       (if b then [7,104,8,9,10,11,7,108] else [8,9,10,11])) := by
  unfold deviceEligible disclosedAt rolePremises
  simp only [bound, scope, eq_self, true_and]
  cases b <;> decide +kernel


theorem callEvidence :
    matchingCall (bound true) (scope true) (history true) .depwd ⟨1⟩ ⟨104⟩ ∧
    matchingCall (bound true) (scope true) (history true) .depwd ⟨2⟩ ⟨108⟩ := by
  refine ⟨⟨⟨⟨2⟩,selected true,.depwd,⟨2⟩,⟨1⟩,⟨104⟩,some ⟨2⟩⟩, ?_, rfl, ?_, rfl, rfl, ?_,
             ⟨2⟩, atDevice true, ⟨1⟩, rfl, ?_, ?_⟩,
          ⟨⟨⟨10⟩,selected true,.depwd,⟨1⟩,⟨2⟩,⟨108⟩,some ⟨10⟩⟩, ?_, rfl, ?_, rfl, rfl, ?_,
             ⟨10⟩, atDevice true, ⟨1⟩, rfl, ?_, ?_⟩⟩
  all_goals decide +kernel

theorem snapshot : G6a (bound false) (history false) := by
  intro s ok
  have hs : s = scope false := ok.2.1.1
  subst s
  have small : ∀ v ∈ view (scope false).initial (scope false).observer
      (history false) (scope false).horizon, v.val < 100 := by
    intro v h
    have le : (view (scope false).initial (scope false).observer
        (history false) (scope false).horizon).all (fun t => decide (t.val < 100)) := by
      decide +kernel
    exact of_decide_eq_true (List.all_eq_true.mp le v h)
  constructor
  · intro ref v eq h
    change v.val = 100 + 4*ref.val at eq
    have := small v h
    omega
  constructor
  · intro ref v eq h
    change v.val = 101 + 4*ref.val at eq
    have := small v h
    omega
  · intro v sec h
    obtain ⟨n,eq⟩ := sec
    have := small v h
    omega


-- Symbolic only. No probability statement follows for G6b.
theorem twoOutputs : G6a (bound true) (history true) := by
  intro s ok
  have hs : s = scope true := ok.2.1.1
  subst s
  have bounds : ∀ v ∈ view (scope true).initial (scope true).observer
      (history true) (scope true).horizon, v.val < 100 ∨ v.val = 104 ∨ v.val = 108 := by
    intro v h
    have le : (view (scope true).initial (scope true).observer
        (history true) (scope true).horizon).all
        (fun t => decide (t.val < 100 ∨ t.val = 104 ∨ t.val = 108)) := by
      decide +kernel
    exact of_decide_eq_true (List.all_eq_true.mp le v h)
  constructor
  · intro ref v eq h
    change v.val = 100 + 4*ref.val at eq
    have inRange := bounds v h
    rcases ref with ⟨r⟩
    rcases v with ⟨n⟩
    dsimp only at eq inRange
    have two : (r = 1 ∧ n = 104) ∨ (r = 2 ∧ n = 108) := by omega
    rcases two with ⟨rfl,rfl⟩ | ⟨rfl,rfl⟩
    · exact ⟨by decide +kernel, Or.inr callEvidence.1⟩
    · exact ⟨by decide +kernel, Or.inr callEvidence.2⟩
  constructor
  · intro ref v eq h
    change v.val = 101 + 4*ref.val at eq
    have := bounds v h
    omega
  · intro v sec h
    obtain ⟨n,eq⟩ := sec
    have := bounds v h
    omega

end Device

end Statements.W510c3

namespace Statements.W510c3.Ordinary
open Privacy
set_option maxRecDepth 8192
set_option maxHeartbeats 8000000

-- Each row contains the transport, sort, direction and command count,
-- eight dictionary references, the initial view, nine fields per WB step,
-- nine observations per step, then the two-query answers for all cuts.
def ordinaryRows : List (List Nat) :=
  [[1,0,0,3,43,37,43,44,44,46,47,48,0,1,2,3,4,4,4,4,4,4,4,4,4,4,4,4,1,3,1,0,1,100,1,0,0,2,4,1,0,2,100,1,1,140,3,2,2,1,3,100,1,1,140,16,17,18,19,4,21,22,23,24,25,26,27,28,4,21,31,32,33,34,35,36,37,4,21,35,41,42,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2,2,2,2,2,2],
   [2,0,0,3,43,37,43,44,44,46,47,48,0,1,2,3,4,4,4,4,4,4,4,4,4,4,4,4,1,5,1,0,1,100,1,0,0,2,6,1,0,2,100,1,1,140,3,2,2,1,3,100,1,1,140,16,17,18,19,4,21,22,23,24,25,26,27,28,4,21,31,32,33,34,35,36,37,4,21,35,41,42,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2,2,2,2,2,2],
   [3,0,0,3,43,37,43,44,44,46,47,48,0,1,2,3,4,4,4,4,4,4,4,4,4,4,4,4,1,5,1,0,1,100,1,0,0,2,6,1,0,2,100,1,1,140,3,2,2,1,3,100,1,1,140,16,17,18,19,4,21,22,23,24,25,26,27,28,4,21,31,32,33,34,35,36,37,4,21,35,41,42,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2,2,2,2,2,2],
   [0,1,0,1,26,19,25,26,27,28,29,30,0,1,2,3,4,4,4,4,4,4,4,4,4,4,4,4,1,1,1,0,1,100,1,0,0,16,17,18,19,4,21,22,23,24,0,0,0,0,2,2,2,2,2,2],
   [0,1,1,1,27,24,25,26,27,28,29,30,0,1,2,3,4,4,4,4,4,4,4,4,4,4,4,4,1,1,1,0,1,100,1,0,0,16,17,18,19,4,21,22,23,24,0,0,0,0,0,0,0,0,0,2],
   [1,1,0,3,44,37,43,44,44,46,47,48,0,1,2,3,4,4,4,4,4,4,4,4,4,4,4,4,1,3,1,0,1,100,1,0,0,2,4,1,0,2,100,1,1,140,3,2,2,1,3,100,1,1,140,16,17,18,19,4,21,22,23,24,25,26,27,28,4,21,31,32,33,34,35,36,37,4,21,35,41,42,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2,2,2,2,2,2],
   [1,1,1,3,44,42,43,44,44,46,47,48,0,1,2,3,4,4,4,4,4,4,4,4,4,4,4,4,1,3,1,0,1,100,1,0,0,2,4,1,0,2,100,1,1,140,3,2,2,1,3,100,1,1,140,16,17,18,19,4,21,22,23,24,25,26,27,28,4,21,31,32,33,34,35,36,37,4,21,35,41,42,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2],
   [2,1,0,3,44,37,43,44,44,46,47,48,0,1,2,3,4,4,4,4,4,4,4,4,4,4,4,4,1,5,1,0,1,100,1,0,0,2,6,1,0,2,100,1,1,140,3,2,2,1,3,100,1,1,140,16,17,18,19,4,21,22,23,24,25,26,27,28,4,21,31,32,33,34,35,36,37,4,21,35,41,42,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2,2,2,2,2,2],
   [2,1,1,3,44,42,43,44,44,46,47,48,0,1,2,3,4,4,4,4,4,4,4,4,4,4,4,4,1,5,1,0,1,100,1,0,0,2,6,1,0,2,100,1,1,140,3,2,2,1,3,100,1,1,140,16,17,18,19,4,21,22,23,24,25,26,27,28,4,21,31,32,33,34,35,36,37,4,21,35,41,42,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2],
   [3,1,0,3,44,37,43,44,44,46,47,48,0,1,2,3,4,4,4,4,4,4,4,4,4,4,4,4,1,5,1,0,1,100,1,0,0,2,6,1,0,2,100,1,1,140,3,2,2,1,3,100,1,1,140,16,17,18,19,4,21,22,23,24,25,26,27,28,4,21,31,32,33,34,35,36,37,4,21,35,41,42,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2,2,2,2,2,2],
   [3,1,1,3,44,42,43,44,44,46,47,48,0,1,2,3,4,4,4,4,4,4,4,4,4,4,4,4,1,5,1,0,1,100,1,0,0,2,6,1,0,2,100,1,1,140,3,2,2,1,3,100,1,1,140,16,17,18,19,4,21,22,23,24,25,26,27,28,4,21,31,32,33,34,35,36,37,4,21,35,41,42,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2],
   [0,2,0,1,28,19,25,26,27,28,29,30,0,1,2,3,4,4,4,4,4,4,4,4,4,4,4,4,1,1,1,0,1,100,1,0,0,16,17,18,19,4,21,22,23,24,0,0,0,0,2,2,2,2,2,2],
   [0,2,1,1,29,24,25,26,27,28,29,30,0,1,2,3,4,4,4,4,4,4,4,4,4,4,4,4,1,1,1,0,1,100,1,0,0,16,17,18,19,4,21,22,23,24,0,0,0,0,0,0,0,0,0,2],
   [1,2,0,3,46,37,43,44,44,46,47,48,0,1,2,3,4,4,4,4,4,4,4,4,4,4,4,4,1,3,1,0,1,100,1,0,0,2,4,1,0,2,100,1,1,140,3,2,2,1,3,100,1,1,140,16,17,18,19,4,21,22,23,24,25,26,27,28,4,21,31,32,33,34,35,36,37,4,21,35,41,42,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2,2,2,2,2,2],
   [1,2,1,3,47,42,43,44,44,46,47,48,0,1,2,3,4,4,4,4,4,4,4,4,4,4,4,4,1,3,1,0,1,100,1,0,0,2,4,1,0,2,100,1,1,140,3,2,2,1,3,100,1,1,140,16,17,18,19,4,21,22,23,24,25,26,27,28,4,21,31,32,33,34,35,36,37,4,21,35,41,42,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2],
   [2,2,0,3,46,37,43,44,44,46,47,48,0,1,2,3,4,4,4,4,4,4,4,4,4,4,4,4,1,5,1,0,1,100,1,0,0,2,6,1,0,2,100,1,1,140,3,2,2,1,3,100,1,1,140,16,17,18,19,4,21,22,23,24,25,26,27,28,4,21,31,32,33,34,35,36,37,4,21,35,41,42,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2,2,2,2,2,2],
   [2,2,1,3,47,42,43,44,44,46,47,48,0,1,2,3,4,4,4,4,4,4,4,4,4,4,4,4,1,5,1,0,1,100,1,0,0,2,6,1,0,2,100,1,1,140,3,2,2,1,3,100,1,1,140,16,17,18,19,4,21,22,23,24,25,26,27,28,4,21,31,32,33,34,35,36,37,4,21,35,41,42,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2],
   [3,2,0,3,46,37,43,44,44,46,47,48,0,1,2,3,4,4,4,4,4,4,4,4,4,4,4,4,1,5,1,0,1,100,1,0,0,2,6,1,0,2,100,1,1,140,3,2,2,1,3,100,1,1,140,16,17,18,19,4,21,22,23,24,25,26,27,28,4,21,31,32,33,34,35,36,37,4,21,35,41,42,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2,2,2,2,2,2],
   [3,2,1,3,47,42,43,44,44,46,47,48,0,1,2,3,4,4,4,4,4,4,4,4,4,4,4,4,1,5,1,0,1,100,1,0,0,2,6,1,0,2,100,1,1,140,3,2,2,1,3,100,1,1,140,16,17,18,19,4,21,22,23,24,25,26,27,28,4,21,31,32,33,34,35,36,37,4,21,35,41,42,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2]]
def keys : List String :=
  ["G3key/opq",
   "G3key/platform",
   "G3key/managed",
   "G3cek/one/request",
   "G3cek/one/response",
   "G3cek/opq/request",
   "G3cek/opq/response",
   "G3cek/platform/request",
   "G3cek/platform/response",
   "G3cek/managed/request",
   "G3cek/managed/response",
   "G3term/one/request",
   "G3term/one/response",
   "G3term/opq/request",
   "G3term/opq/response",
   "G3term/platform/request",
   "G3term/platform/response",
   "G3term/managed/request",
   "G3term/managed/response"]
abbrev Data := List Nat
def get (d : Data) (n : Nat) := d[n]?.getD 0
def count (d : Data) := get d 3
def horizon (d : Data) := count d * 9
def field (d : Data) (j k : Nat) := get d (28 + 9 * (j-1) + k)
def initial (d : Data) := ((d.drop 12).take 16).map Term.mk
def releases (d : Data) := ((d.drop (28 + horizon d)).take (horizon d)).map Term.mk
def replies (d : Data) := d.drop (28 + 2 * horizon d)
def target (d : Data) : Term := ⟨get d 4⟩
def packet (d : Data) : Term := ⟨get d 5⟩
def root (d : Data) : Term := ⟨get d 6⟩
def used (d : Data) : Term := ⟨get d (7 + get d 2)⟩
def datum (d : Data) : Term := ⟨get d (9 + get d 2)⟩
def exportedKey (d : Data) : Term := ⟨get d 11⟩
def profile (d : Data) : Option Mechanism :=
  match get d 0 with
  | 0 => none
  | 1 => some .opq
  | _ => some .fido
def sort (d : Data) : SecretSort :=
  match get d 1 with
  | 0 => .established
  | 1 => if get d 0 == 0 then .oneCek else .derivedCek
  | _ => .serviceData
def emitAt (d : Data) := if get d 2 == 0 then horizon d - 5 else horizon d
def born (d : Data) : Index :=
  ⟨if get d 0 != 0 && get d 1 != 2 then 14 else emitAt d⟩

def channel (d : Data) : Channel :=
  let j := count d
  let k := if get d 2 == 0 then Class.request else .response .success
  let m := if field d j 2 == 1 then Mode.one else .two
  ⟨pairPeer, m, profile d, (profile d).map (fun _ => ⟨field d 2 7⟩),
   pairSession (field d j 3), ⟨1⟩, ⟨field d j 1⟩, k,
   ⟨if get d 2 == 0 then 4*j else 100+j⟩, ⟨4*j + get d 2⟩, ⟨1⟩, ⟨2⟩,
   [⟨(used d).val⟩], [], [⟨if get d 2 == 0 then 2 else 1⟩], ⟨0⟩, ⟨0⟩, ⟨horizon d⟩⟩

def establishment (d : Data) (m : Mechanism) : List Row :=
  let who : Subject := ⟨pairPeer, ⟨pairPeer.ctx, pairPeer.client, m⟩, ⟨field d 2 6⟩⟩
  let run : Run := ⟨field d 2 7⟩
  let b : Binding := ⟨who,run,⟨1⟩,⟨0⟩,⟨field d 2 5⟩,⟨field d 2 8⟩,⟨2⟩,⟨(root d).val⟩⟩
  [⟨⟨14⟩,⟨201⟩,.FactorCompleted who run ⟨1⟩ ⟨2⟩⟩,
   ⟨⟨14⟩,⟨202⟩,.SessionCreated ⟨pairPeer.ctx,run.val⟩ b⟩]

-- The WB service body is represented by its local data reference. Step
-- labels, mode, session and nonces come from each verified exchange.
def perCut (d : Data) (i : Nat) (v : Term) : List Row :=
  let j := (i-1)/9 + 1
  let h := (i-1)%9
  let step := pairStep j (field d j 1) (field d j 2) (field d j 3) (field d j 4)
    (if j == count d then get d 9 else 0) (if j == count d then get d 10 else 0)
    1 (field d j 5)
  let send := if h == 3 then step.take 2 else if h == 8 then step.drop 2 else []
  let creation := if i == 14 && (field d j 1 == 4 || field d j 1 == 6) then
      (profile d).toList.flatMap (establishment d) else []
  let wire := pairField v.val
  let header := pairField ((releases d)[i-3]?.getD default).val
  let posted := send.map fun r =>
    let e := match r.event with
      | .ClientSend q _ _ => Event.ClientSend q header wire
      | .RequestReceived who route _ => .RequestReceived who route wire
      | .ServerResponseSent rx a _ _ => .ServerResponseSent rx a header wire
      | other => other
    {r with idx := ⟨i⟩, event := e}
  posted ++ creation ++
    [⟨⟨i⟩,⟨300+i⟩,.Observation ⟨0⟩ ⟨300+i⟩ v⟩]

def history (d : Data) : History :=
  ⟨((releases d).zipIdx 1).flatMap (fun x => perCut d x.2 x.1)⟩

-- C3-ANSWERS-EXACT and P4G-CORRESPONDENCE justify the answer table on
-- the ACL2 side. Require the exact frame, including repeated terms.
-- Unknown queries and unrepresented frames conservatively return true.
def query (d : Data) (xs : List Term) (v : Term) : Bool :=
  let i := xs.length - (initial d).length
  if xs != initial d ++ (releases d).take i then true else
    match (replies d)[i]? with
    | none => true
    | some code =>
      if v == target d then code % 2 == 1
      else if v == packet d then code ≥ 2
      else true

def cutOK (d : Data) (i : Nat) : Bool :=
  let v := view (initial d) (channel d).observer (history d) ⟨i⟩
  v == initial d ++ (releases d).take i &&
    !query d v (target d) && (query d v (packet d) == decide (emitAt d ≤ i))

def matched (d : Data) (h : History) : Bool :=
  match profile d with
  | none => count d == 1
  | some m => count d == 3 && field d 2 7 == field d 3 3 &&
      field d 2 6 == field d 3 6 && field d 3 5 < field d 2 8 &&
      (establishment d m).all h.rows.contains

def wrap (d : Data) := wrapOK (used d) (root d) (exportedKey d) (some (used d))
def operations (d : Data) : Prop :=
  (get d 0 = 0 ∨ (get d 7 = get d 8 ∧ wrap d)) ∧
  (target d = match sort d with
    | .established => root d
    | .serviceData => datum d
    | _ => used d) ∧ packet d ≠ target d

def emitted (d : Data) : Bool :=
  (history d).rows.any fun r => r.id == (channel d).send && r.idx.val == emitAt d &&
    match r.event with
    | .ClientSend q _ wire => wire == pairField (packet d).val &&
        q.data == pairField (datum d).val
    | .ServerResponseSent _ a _ wire => wire == pairField (packet d).val &&
        a.data == pairField (datum d).val
    | _ => false

def checks (d : Data) : Prop :=
  let x := channel d
  let h := history d
  emitted d = true ∧ shape x = true ∧ Witness.noControl h = true ∧ Witness.emission x h = true ∧
  matched d h = true ∧
  h.rows.all (fun r => match r.event with
    | .RevealSession .. | .LongTermExposure .. | .DBLeak .. => false
    | _ => true) = true ∧
  (x.mode = .two ↔ get d 0 ≠ 0) ∧
  (releases d).length = horizon d ∧ (replies d).length = horizon d + 1 ∧
  born d ≤ x.horizon ∧ target d ∉ initial d ∧
  (match sort d with
   | .oneCek => x.mode = .one
   | .established | .derivedCek => x.mode = .two
   | .serviceData => True) ∧ operations d ∧
  (List.range (horizon d + 1)).all (cutOK d) = true

instance (d : Data) : Decidable (checks d) := by
  unfold checks operations wrap wrapOK
  dsimp only
  cases sort d <;> infer_instance

def interpretation (d : Data) : Symbolic where
  rules := { Witness.rules with
    honestThroughExchange := fun x h =>
      Witness.noControl h = true ∧ Witness.emission x h = true
    noMatchingRevealOrDirectReturn := fun _ h => h.rows.all (fun r =>
      match r.event with
      | .RevealSession .. | .LongTermExposure .. | .DBLeak .. => false
      | _ => true) = true
    admittedHistory := fun x h => h = history d ∧ x = channel d ∧ matched d h = true }
  initial := fun _ => initial d
  derives := fun xs v => query d xs v = true
  freshKeyOrPrivateData := fun _ _ k v b =>
    k = sort d ∧ v = target d ∧ b = born d
  honestMatchingEstablishment := fun _ h => matched d h = true
  eligibleFactorHistory := fun _ h => Witness.noControl h = true
  -- The service contract designates the receiving endpoint alone.
  -- All actual observer terms are still checked, independently.
  noExplicitExport := fun x _ => x.recipients = [⟨if get d 2 == 0 then 2 else 1⟩]
  honestWrapAt := fun x h => Witness.emission x h = true ∧ Witness.noControl h = true
  opaqueWrap := fun x _ k rootKey exported derived =>
    x = channel d ∧ k = used d ∧ rootKey = root d ∧ exported = exportedKey d ∧
    derived = some (used d)

theorem instantiate (d : Data) (ok : checks d) :
    secretEligible (interpretation d) (history d) (channel d) none (sort d) (target d) (born d) ∧
    G3s (interpretation d) (history d) ∧
    (interpretation d).derives
      (view (initial d) (channel d).observer (history d) (channel d).horizon) (packet d) := by
  obtain ⟨_,sh,hon,sent,auth,clear,mode,_,_,bound,fresh,kind,ops,cuts⟩ := ok
  have observed (i : Index) (le : i ≤ (channel d).horizon) :
      query d (view (initial d) (channel d).observer (history d) i) (target d) = false ∧
      query d (view (initial d) (channel d).observer (history d) i) (packet d) =
        decide (emitAt d ≤ i.val) := by
    have mem : i.val ∈ List.range (horizon d + 1) :=
      List.mem_range.mpr (Nat.lt_succ_of_le le)
    have h := List.all_eq_true.mp cuts i.val mem
    simp only [cutOK,Bool.and_eq_true,Bool.not_eq_true',beq_iff_eq] at h
    exact ⟨h.1.2,h.2⟩
  refine ⟨⟨⟨sh,⟨hon,sent⟩,clear,⟨rfl,rfl,auth⟩,trivial⟩,?_,bound,
      ⟨rfl,rfl,rfl⟩,fresh,rfl,fun _ => ⟨auth,hon⟩⟩,⟨?_,?_⟩,?_⟩
  · cases e : sort d <;> simp [e,sortOK] at kind ⊢ <;> assumption
  · intro x k a b opt mech _ h
    obtain ⟨rfl,rfl,rfl,rfl,rfl⟩ := h
    rcases ops.1 with one | two
    · simp [channel,profile,one] at mech
    · exact two.2
  · intro x l k v b elig i _ hi
    have eq : x = channel d := elig.1.2.2.2.1.2.1
    have ev : v = target d := elig.2.2.2.1.2.1
    subst x v
    exact fun h => Bool.false_ne_true ((observed i hi).1.symm.trans h)
  · change query _ _ _ = true
    rw [(observed (channel d).horizon (Nat.le_refl _)).2]
    apply decide_eq_true
    change emitAt d ≤ horizon d
    unfold emitAt
    split <;> omega

theorem controls :
    let d := ordinaryRows[0]!
    let v := initial d ++ releases d
    query d v (target d) = false ∧ query d v (packet d) = true ∧
    query d (target d :: v) (target d) = true ∧
    query d (v.reverse) (target d) = true ∧
    query (d.set (d.length - 1) 3) v (target d) = true := by
  decide +kernel

theorem concrete : ordinaryRows.length = 19 ∧
    ordinaryRows.all (fun d => decide (checks d)) = true := by
  decide +kernel

theorem allKeys (key : String) (d : Data) (row : (key,d) ∈ keys.zip ordinaryRows) :
    secretEligible (interpretation d) (history d) (channel d) none (sort d) (target d) (born d) ∧
    G3s (interpretation d) (history d) := by
  have m := List.of_mem_zip row
  have ok := of_decide_eq_true (List.all_eq_true.mp concrete.2 d m.2)
  exact ⟨(instantiate d ok).1,(instantiate d ok).2.1⟩

end Statements.W510c3.Ordinary
