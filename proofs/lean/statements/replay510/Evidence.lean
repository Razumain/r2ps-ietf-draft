import replay12.Evidence

namespace JointReplay
open Replay Replay12 Statements

-- Resolve only hidden fields read by these branch predicates. Unused
-- sorts remain parametric in b. Visible handles retain Replay.V.code.
def party : Peer :=
  ⟨⟨(V.s "c0").code⟩,⟨(V.s "client0").code⟩,⟨(V.s "server0").code⟩,⟨(V.n 1).code⟩⟩
def session : Session := ⟨party.ctx,(V.n 1).code⟩
def privateType : TypeId := ⟨(V.s "PRIVATE").code⟩
def decoded (kind : String) (n : Nat) : Request :=
  let two := kind == "G2two" && n == 3
  let typ := if two || kind == "G2forbidden" then privateType else
    if kind == "G2unknown" then ⟨2⟩ else if kind == "G2two" then
      ⟨(V.s (if n == 1 then "RESERVE" else "OPEN")).code⟩ else ⟨0⟩
  ⟨party,⟨(V.n 1).code⟩,if two then some session else none,
   if two then .two else .one,typ,⟨(V.n n).code⟩,⟨[UInt8.ofNat n]⟩,
   ⟨[1, UInt8.ofNat n]⟩,⟨[2, UInt8.ofNat n]⟩,⟨100⟩⟩

def policyModes (ty : TypeId) : Option (Finset Mode) :=
  if ty = privateType then some ⟨[.two]⟩ else if ty.val = 0 then some ⟨[.one]⟩ else none

def modeView (kind : String) (rx : Occurrence) (n : Nat) : Transport.View :=
  let parse := fun r => if r = rx then some (decoded kind n) else none
  { (default : Transport.View) with
    receiver := fun _ _ => party.server
    serverOK := fun _ s => s = party.server
    modeMapTrusted := fun _ c => c = party.ctx
    config := fun _ _ => ⟨(V.n 1).code⟩
    revalidated := fun _ r v => r = rx ∧ v = ⟨(V.n 1).code⟩
    decoded := parse
    interpret := fun _ r q => parse r = some q
    duplicateFreeAtEveryDepth := fun r => r = rx
    signerRole := fun _ => ⟨(V.s "CSK").code⟩
    registered := fun _ _ _ => ⟨(V.n 1).code⟩
    digest := id
    modes := fun _ _ => policyModes
    handler := fun _ _ ty => (policyModes ty).map fun _ => ⟨ty.val⟩
    live := fun i p s => i.val = 3 ∧ p = party ∧ s = session }

def interpret (b : Env) (kind : String) (rs : Rows12) : Env :=
  { b with
    getPeer := fun _ => party
    getRequest := fun v => decoded kind v.num
    hidden := fun id k =>
      let n := (rs[id-1]?.getD default).stamp
      if k = "header" then ⟨[1,UInt8.ofNat n]⟩ else
      if k = "signingInput" then ⟨[2,UInt8.ofNat n]⟩ else b.hidden id k }

-- Charge identifiers are allocated on reservation. Prefix counts are
-- recomputed by G5 from release and reservation events, not from the facts.
def ledger (b : Env) (rs : Rows12) : Env :=
  { b with
    getSubject := fun _ => G5.Sample.opq
    term := fun id => ⟨id⟩
    getCharge := fun k =>
      let r := (rs.find? fun x => x.tag == "AttemptReserved" && x.arg "charge" == k).getD default
      G5.Sample.charge k.num (r.f "interval").num (r.f "epoch").num
    getCount := fun k =>
      let r := (rs.find? fun x => x.tag == "TrustChecked" && x.stamp == k.num).getD default
      G5.Sample.cnt (r.f "interval").num (r.f "charged").num (r.f "lifts").num }

-- Only the budget observer uses this closed environment. None of the
-- default projections enters reserved, released or h.
def blank : Env where
  getPeer := fun _ => default
  getRequest := fun _ => default
  getResponse := fun _ => default
  getModeMap := fun _ => default
  getSuite := fun _ => default
  getPending := fun _ => default
  getSlot := fun _ => default
  getSubject := fun _ => default
  getBinding := fun _ => default
  getCharge := fun _ => default
  getCount := fun _ => default
  getAuthority := fun _ => default
  getTarget := fun _ => default
  getSetKeyRef := fun _ => default
  getSetSuite := fun _ => default
  getSetSession := fun _ => default
  hidden := fun _ _ => default
  term := fun _ => default
  terms := fun _ => default

end JointReplay
