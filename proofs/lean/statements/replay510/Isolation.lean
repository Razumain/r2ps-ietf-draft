import replay510.C1

open Statements W789 W510c W510c.Flight Replay Replay12
namespace Paired

-- Both registrations deliberately have the same local label. A held
-- request in the first context is processed last.
def address (c : Nat) : Peer := { peer with ctx := ⟨c⟩ }
def site (id : Occurrence) : Local :=
  let c := if id.val < 19 then 1 else 0
  let response := id.val == 18 || id.val == 30
  ⟨⟨response.toNat⟩,address c,⟨id.val - (if response then 1 else 6)⟩,⟨1⟩⟩
def cell (id : Occurrence) (f : LookupFamily) (k : Nat) : Lookup :=
  let p := (site id).peer
  ⟨⟨3*id.val+k⟩,f,⟨k⟩,p.ctx,p.reg⟩
def third (id : Occurrence) :=
  if (site id).endpoint.val = 0 then LookupFamily.replay else .pending
def calls (id : Occurrence) :=
  [cell id .peer 0,cell id .policy 1,cell id (third id) 2]

-- Object 0 is the completed replay miss. The other cells resolve to
-- configured registration, policy or pending objects in this context.
def value (c : Ctx) (k : Lookup) : ObjectRef :=
  if k.family = .replay then ⟨0⟩ else ⟨1 + 4*c.val + k.key.val⟩
def answer (id : Occurrence) (k : Lookup) : Resolution :=
  let p := (site id).peer
  ⟨p.ctx,p.reg,value p.ctx k⟩
def iso : IsolationView :=
  { Witness.isolation false false with
    localOf := site
    inForce := fun _ _ _ => ⟨1⟩
    oneFAAddressBinding := fun id c => (site id).peer.ctx = c
    invoked := fun id k =>
      k = cell id .peer 0 ∨ k = cell id .policy 1 ∨ k = cell id (third id) 2
    calls := calls
    resolved := fun id k r => k ∈ calls id ∧ r = answer id k
    configuredResult := fun l k v => v = value l.peer.ctx k
    actualKey := fun id role key =>
      role.val ∈ (if (site id).endpoint.val = 0 then [0,2,4] else [1,3,5]) ∧
        key.val = (if id.val < 19 then 8 else 0) + role.val
    configuredKey := fun l role key => key.val = 8*l.peer.ctx.val + role.val
    bound := fun id l => l.rx = (site id).rx ∧ l.peer.ctx = (site id).peer.ctx
    reliesSolelyOn := fun id d => (site id).peer.ctx = d }
def adapter : W789.View :=
  { Witness.view .opq .first false with isolation := iso }

theorem lookup (id : Occurrence) : LookupChecks iso id (site id) := by
  refine ⟨?_,?_,?_⟩
  · intro k
    simp [iso,calls]
  · intro k h
    refine ⟨?_,?_,answer id k,h,rfl⟩
    all_goals
      change k ∈ calls id at h
      simp [calls] at h
      rcases h with rfl|rfl|rfl <;> rfl
  · rintro k r ⟨h,rfl⟩
    exact ⟨h,rfl,rfl,rfl,fun _ _ h' => h'.2⟩

def inbox (n c : Nat) (cl : ResponseClass) : List Row :=
  let p := address c
  let serial := if c = 1 then 2 else 1
  let x : Flight := (n-3,n+8,serial,0,.one,cl)
  [row n (.RequestReceived p.server ⟨c⟩ (atom 7 serial)),
   row (n+6) (.ServiceAccepted ⟨n⟩ { request x with peer := p, csk := ⟨8*c⟩ } none ⟨100⟩),
   row (n+10) (.ResponseReceived p.client ⟨c⟩ (atom 9 serial)),
   row (n+11) (.ResponseAcceptedAndConsumed ⟨n+10⟩ ⟨serial⟩
      { response x with peer := p, ssk := ⟨8*c+1⟩ } ⟨100⟩)]
def dual (cl : ResponseClass) : History := ⟨inbox 7 1 cl ++ inbox 19 0 cl⟩

theorem separation (cl : ResponseClass) : G8a adapter (dual cl) := by
  rintro i id e l d ⟨rfl,ne,_,ev,somePeer⟩
  change (site id).peer.ctx ≠ d at ne
  simp [Has,dual,inbox,row] at ev
  rcases ev with h|h|h|h|h|h|h|h <;> obtain ⟨rfl,rfl,rfl⟩ := h <;>
    try contradiction
  all_goals
    refine ⟨rfl,?_,rfl,rfl,?_,lookup _,fun _ _ h => h.2,⟨rfl,rfl⟩,ne⟩
  · exact (rfl : (site ⟨13⟩).peer.ctx = (site ⟨13⟩).peer.ctx)
  · exact ⟨⟨7⟩,by decide,.inl ⟨⟨0⟩,⟨1⟩,atom 7 2,List.mem_of_getElem? (i := 0) rfl⟩⟩
  · exact (rfl : (site ⟨18⟩).peer.ctx = (site ⟨18⟩).peer.ctx)
  · exact ⟨⟨17⟩,by decide,.inr ⟨⟨0⟩,⟨1⟩,atom 9 2,List.mem_of_getElem? (i := 2) rfl⟩⟩
  · exact (rfl : (site ⟨25⟩).peer.ctx = (site ⟨25⟩).peer.ctx)
  · exact ⟨⟨19⟩,by decide,.inl ⟨⟨0⟩,⟨0⟩,atom 7 1,List.mem_of_getElem? (i := 4) rfl⟩⟩
  · exact (rfl : (site ⟨30⟩).peer.ctx = (site ⟨30⟩).peer.ctx)
  · exact ⟨⟨29⟩,by decide,.inr ⟨⟨0⟩,⟨0⟩,atom 9 1,List.mem_of_getElem? (i := 6) rfl⟩⟩

def project (rs : Rows12) : Option History := do
  let actual := rs.filter fun r => ["RequestReceived","ServiceAccepted","ResponseReceived",
     "ResponseAcceptedAndConsumed","SessionCreated","GenerationChange"].contains r.tag
  let rows ← actual.mapM fun r => do
    let c ← match r.ctx with
      | "c0" => some 0
      | "c1" => some 1
      | _ => none
    let p := address c
    let n := if c = 1 then 2 else 1
    let x : Flight := (0,0,n,0,.one,.success)
    let v := r.arg
    let rx : Occurrence := ⟨(v "rx").num⟩
    guard (v "route" == .z || v "route" == .s r.ctx)
    let event ← match r.tag with
      | "RequestReceived" => some (Event.RequestReceived p.server ⟨c⟩ (atom 7 n))
      | "ResponseReceived" => some (.ResponseReceived p.client ⟨c⟩ (atom 9 n))
      | "ServiceAccepted" => do
        guard (v "q" == .n n && v "task" == .z)
        pure (.ServiceAccepted rx { request x with peer := p, csk := ⟨8*c⟩ } none ⟨(v "now").num⟩)
      | "ResponseAcceptedAndConsumed" => do
        guard (v "a" == .n n)
        let cl ← match r.f "class" with
          | .s "SUCCESS" => some ResponseClass.success
          | .s "ERROR" => some ResponseClass.error
          | _ => none
        pure (.ResponseAcceptedAndConsumed rx ⟨(v "entry").num⟩
             { response x with peer := p, ssk := ⟨8*c+1⟩, «class» := cl } ⟨(v "now").num⟩)
      | _ => none
    pure (row r.id event)
  guard ((tagged rs "EnvelopeChecked").all (fun r => r.arg "mode" == .s "1fa"))
  pure ⟨rows⟩

#print axioms lookup
#print axioms separation
end Paired
