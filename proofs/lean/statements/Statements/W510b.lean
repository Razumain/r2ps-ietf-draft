import Statements.Joint
import Statements.Change

/-! W5.10b. Run the existing candidate independently on concrete inputs.
The agreement checks in replay510 operate on the shared projections. -/
namespace Statements.W510b
open Joint

def liftAt (w : Store) (i : Nat) : Input :=
  { sample unlock i with admin := some (subj w .opq, w.count.interval, ⟨w.epoch⟩) }

def race (liftFirst : Bool) : Nat → Input
  | 0 => sample reserve 1
  | 1 => sample closeRun 2 1
  | 2 => sample reserve 3
  | 3 => if liftFirst then liftAt (retry free.post).post 4 else sample finish 4 3
  | _ => if liftFirst then sample finish 5 3 else liftAt (retry free.post).post 5

theorem cancelFirst :
    (step (race true) 4).freed ∧ (step (race true) 5).success = false ∧
    (state (race true) 5).count = ⟨⟨0⟩,2,1⟩ ∧ (state (race true) 5).sid = none := by
  decide +kernel

theorem finishFirst :
    (step (race false) 4).admitted ∧ (step (race false) 5).freed = false ∧
    (state (race false) 5).count = ⟨⟨4⟩,0,0⟩ ∧
    (state (race false) 5).sid = (state (race false) 4).sid := by
  decide +kernel

/-- After Phase 4 P, Joint emits a receipt only for network inputs. A local
administrator command (unlock or revoke) records its A3 trust check instead,
matching the ACL2 histories, where neither local command has a wire receipt. -/
theorem localProjection (d : At) (h : d.adminAction = false) :
    (0, Event.RequestReceived Transport.Example.peer.server default default) ∈ d.events := by
  simp [At.events,emit,h]

theorem adminProjection (d : At) (h : d.adminAction = true) :
    (0, Event.RequestReceived Transport.Example.peer.server default default) ∉ d.events := by
  simp [At.events,emit,h]

theorem racePrefixes (ext : PolicyFacts) (order : Bool) (n : Nat) :
    Policy.Conforms (candidate ext (race order) n) (history (race order) n) ∧
    Policy.Confidential (candidate ext (race order) n) (history (race order) n) :=
  recommended_conformance ext (race order) n

/-- A single allocation table supplies the names for every occurrence.
A fresh name may not merge two different references. -/
theorem preserveAliases {α β : Type} (f : α → β) (inj : Function.Injective f)
    (a b : α) : f a = f b ↔ a = b :=
  ⟨fun h => inj h, congrArg f⟩

end Statements.W510b


namespace Statements.W510c
open Transport

/- The response projection preserves original occurrence numbers. The two
private check results are supplied by the receiver at the receipt index.
Bytes are distinct symbolic atoms in this projection, never compact JOSE. -/
abbrev Flight := Nat × Nat × Nat × Nat × Mode × ResponseClass
namespace Flight
def send (x : Flight) := x.1
def reply (x : Flight) := x.2.1
def serial (x : Flight) := x.2.2.1
def service (x : Flight) := x.2.2.2.1
def mode (x : Flight) := x.2.2.2.2.1
def result (x : Flight) := x.2.2.2.2.2
def session (x : Flight) : Option Session :=
  if mode x = .two then some ⟨⟨0⟩,1⟩ else none
def peer : Peer := ⟨⟨0⟩,⟨0⟩,⟨0⟩,⟨1⟩⟩
def atom (k n : Nat) : Bytes := ⟨[UInt8.ofNat k, UInt8.ofNat n]⟩
def request (x : Flight) : Request :=
  ⟨peer,⟨1⟩,session x,mode x,⟨service x⟩,⟨serial x⟩,atom 1 (serial x),
    atom 2 (serial x),atom 3 (serial x),⟨100⟩⟩
def response (x : Flight) : Response :=
  ⟨peer,⟨2⟩,session x,mode x,⟨serial x⟩,result x,atom 4 (serial x),atom 5 (serial x),⟨100⟩⟩
def ticket (x : Flight) : Pending :=
  ⟨⟨serial x⟩,⟨send x⟩,peer,mode x,session x,⟨serial x⟩,⟨service x⟩,some ⟨102⟩⟩
def commit (x : Flight) : Consumption :=
  ⟨⟨reply x+3⟩,⟨reply x+3⟩,⟨reply x+2⟩,⟨serial x⟩,response x,⟨100⟩⟩
def row (n : Nat) (e : Event) : Row := ⟨⟨n⟩,⟨n⟩,e⟩
def withChecks (check : Occurrence → Bool × Bool) (x : Flight) : List Row :=
  let s := send x
  let r := reply x
  [row s (.ClientSend (request x) (atom 6 s) (atom 7 s)),
   row (s+1) (.PendingCreated (ticket x)),
   row (s+3) (.RequestReceived peer.server ⟨0⟩ (atom 7 s)),
   row r (.ServerResponseSent ⟨s+3⟩ (response x) (atom 8 r) (atom 9 r)),
   row (r+2) (.ResponseReceived peer.client ⟨0⟩ (atom 9 r)),
   ⟨⟨r+2⟩,⟨100+2*r⟩,.EnvelopeChecked ⟨r+2⟩ ⟨1⟩ (some peer) (some (mode x)) (session x) (atom 8 r) (check ⟨r+2⟩).1⟩,
   ⟨⟨r+2⟩,⟨101+2*r⟩,.SigVerified ⟨r+2⟩ peer ⟨2⟩ ⟨2⟩ (atom 5 (serial x)) (check ⟨r+2⟩).2⟩,
   row (r+3) (.ResponseAcceptedAndConsumed ⟨r+2⟩ ⟨serial x⟩ (response x) ⟨100⟩)]
-- Normal form for the proof of the successful branch only.
def block := withChecks (fun _ => (true,true))
def verified (xs : List Flight) (check : Occurrence → Bool × Bool) :=
  ∀ x ∈ xs, check ⟨reply x + 2⟩ = (true,true)
def observed (xs : List Flight) (check : Occurrence → Bool × Bool) : History :=
  ⟨xs.flatMap (withChecks check)⟩
def trace (xs : List Flight) : History := ⟨xs.flatMap block⟩

-- In these schedules the client has a single outstanding request.
-- Locate the latest send strictly before the decision. Expiry is local.
def prior (xs : List Flight) (i : Index) :=
  xs.reverse.find? fun x => decide (send x + 1 < i.val)
def view (xs : List Flight) : View :=
  { (default : View) with
    clientOK := fun _ c => c = peer.client
    serverOK := fun _ s => s = peer.server
    trusted := fun _ p => p = peer
    sskProtected := fun _ p k => p = peer ∧ k = ⟨2⟩
    signerRole := fun d => if d = .request then ⟨1⟩ else ⟨2⟩
    registered := fun _ _ role => ⟨role.val⟩
    config := fun _ _ => ⟨1⟩
    pending := fun i p => ∃ x, prior xs i = some x ∧ i.val ≤ reply x + 3 ∧ ticket x = p
    responseSchema := fun ty a => ty.val ≤ 5 ∧ a.iat.val = 100
    finalAllowed := fun _ p a => p.type.val = 5 → a.class = .success ∧ p.mode = .two
    consumed := fun i e => ∃ x ∈ xs, serial x = e.val ∧ reply x + 3 ≤ i.val
    authenticatedHeader := fun rx h => ∃ x ∈ xs, rx.val = reply x + 2 ∧ h = atom 8 (reply x)
    honestReply := fun id => ∃ x ∈ xs, id.val = reply x
    identifies := fun rx p => ∃ x ∈ xs, rx.val = reply x + 2 ∧ p.nonce.val = serial x
    binds := fun rx s => ∃ x ∈ xs, rx.val = send x + 3 ∧ s.val = send x }

def well (xs : List Flight) : Bool :=
  xs.all fun x => decide (send x + 3 ≤ reply x ∧ service x ≤ 5 ∧
    (service x = 5 → result x = .success ∧ mode x = .two) ∧
    prior xs (commit x).idx = some x) &&
    xs.all fun y => decide (serial y = serial x → y = x)

theorem locate {xs : List Flight} {a : Consumption} (h : LocalAnte (view xs) (trace xs) a) :
    ∃ x ∈ xs, a = commit x := by
  rcases a with ⟨i,id,rx,e,r,t⟩
  have he := h.1
  change (⟨i,id,.ResponseAcceptedAndConsumed rx e r t⟩ : Row) ∈ xs.flatMap block at he
  obtain ⟨x,hx,he⟩ := List.mem_flatMap.mp he
  simp [block,withChecks,row] at he
  obtain ⟨rfl,rfl,rfl,rfl,rfl,rfl⟩ := he
  exact ⟨x,hx,rfl⟩

theorem member {xs : List Flight} {x : Flight} (hx : x ∈ xs) {i id e}
    (h : (⟨i,id,e⟩ : Row) ∈ block x) : Has (trace xs) i id e :=
  List.mem_flatMap.mpr ⟨x,hx,h⟩

theorem eligible {xs : List Flight} (hw : well xs) {x : Flight} (hx : x ∈ xs) :
    Eligible (view xs) (trace xs) (commit x) (ticket x) := by
  have h := List.all_eq_true.mp hw x hx
  simp only [Bool.and_eq_true, decide_eq_true_eq] at h
  obtain ⟨⟨le,ty,fin,prev⟩,_⟩ := h
  refine ⟨⟨x,prev,Nat.le_refl _,rfl⟩,rfl,rfl,rfl,rfl,?_,⟨ty,rfl⟩,fin,
          ⟨send x + 1⟩,⟨send x + 1⟩,⟨send x⟩,request x,atom 6 (send x),atom 7 (send x),
          ?_,member hx ?_,Nat.le_succ _,member hx ?_,rfl,rfl,rfl,rfl,rfl⟩
  · intro t h
    cases h
    exact (by decide : (⟨100⟩ : Time) < ⟨102⟩)
  · change send x + 1 < reply x + 3
    omega
  · simp [block,withChecks,row]
  · simp [block,withChecks,row,ticket]

theorem localGoal {xs : List Flight} (hw : well xs) : G4a (view xs) (trace xs) := by
  intro a ha
  obtain ⟨x,hx,rfl⟩ := locate ha
  have h := List.all_eq_true.mp hw x hx
  simp only [Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true] at h
  refine ⟨⟨⟨reply x + 2⟩,⟨0⟩,atom 9 (reply x),Nat.le_succ _,member hx ?_⟩,
    ⟨ticket x,eligible hw hx,rfl,?_⟩,rfl,
    ⟨atom 8 (reply x),⟨⟨reply x + 2⟩,⟨100+2*reply x⟩,Nat.le_succ _,member hx ?_⟩,x,hx,rfl,rfl⟩,
    ⟨⟨reply x + 2⟩,⟨101+2*reply x⟩,Nat.le_succ _,member hx ?_⟩,
    ⟨x,hx,rfl,Nat.le_refl _⟩,?_⟩
  · simp [block,withChecks,row,commit,response] <;> rfl
  · intro p hp
    obtain ⟨y,prev,_,rfl⟩ := hp.1
    exact congrArg ticket (Option.some.inj (h.1.2.2.2.symm.trans prev))
  · simp [block,withChecks,row,commit,response] <;> rfl
  · simp [block,withChecks,row,commit,response] <;> rfl
  · intro b hb he
    obtain ⟨y,hy,rfl⟩ := locate hb
    rw [h.2 y hy (congrArg Entry.val he)]

theorem fullOrigin {xs : List Flight} (hw : well xs) : G4b (view xs) (trace xs) true := by
  intro a ha
  obtain ⟨x,hx,rfl⟩ := locate ha.1
  have h := List.all_eq_true.mp hw x hx
  simp only [Bool.and_eq_true, decide_eq_true_eq] at h
  refine ⟨⟨reply x⟩,⟨reply x⟩,⟨send x+3⟩,atom 8 (reply x),atom 9 (reply x),
    Nat.lt_add_of_pos_right (by decide),⟨x,hx,rfl⟩,member hx ?_,
    ⟨⟨send x+3⟩,⟨0⟩,atom 7 (send x),h.1.1,member hx ?_⟩,?_,
    fun _ => ⟨ticket x,eligible hw hx,rfl,⟨x,hx,rfl,rfl⟩,x,hx,rfl,rfl⟩⟩
  · simp [block,withChecks,row,commit]
  · simp [block,withChecks,row,commit,response] <;> rfl
  · have le := h.1.1
    simp [commit]
    omega


def complete (xs : List Flight) :=
  ∀ check, verified xs check →
    G4a (view xs) (observed xs check) ∧ G4b (view xs) (observed xs check) true ∧
    ∃ x, PeerAnte (view xs) (observed xs check) x

theorem certify {xs : List Flight} (hw : well xs) {x : Flight} (hx : x ∈ xs) :
    complete xs := by
  intro check ok
  have eq : observed xs check = trace xs := by
    unfold observed trace
    congr 1
    rw [List.flatMap_def, List.flatMap_def]
    congr 1
    apply List.map_congr_left
    intro y hy
    simp [block,withChecks,ok y hy]
  rw [eq]
  refine ⟨localGoal hw,fullOrigin hw,commit x,⟨member hx ?_,rfl,rfl⟩,rfl,rfl,rfl⟩
  simp [block,withChecks,row,commit]

end Flight

open Flight

-- Independent sink retries key (accept, operation) after a lost ack.
def sinkView : View :=
  { view [] with
    serverContracts := fun _ s => s = peer.server
    effectContract := fun _ op => op = ⟨3⟩ }
def serviceRow (id rx : Nat) (x : Flight) :=
  row id (.ServiceAccepted ⟨rx⟩ (request x) (if mode x = .two then some ⟨1⟩ else none) ⟨100⟩)
-- The external durable table stores the committing occurrence for each
-- (acceptance, operation). A failed retry emits no second commit.
def sinkFrame (tail : List Row) (db : Occurrence → Operation → Option Occurrence) :=
  ∀ i id a op e, Has ⟨tail⟩ i id (.Effect a op e) → db a op = some id

theorem externalCommit (v : View) (t : History)
    (clean : ∀ i id a op e, ¬ Has t i id (.Effect a op e))
    (tail : List Row) (db : Occurrence → Operation → Option Occurrence)
    (frame : sinkFrame tail db) : G1effect v ⟨t.rows ++ tail⟩ := by
  intro a op _ _ i j x y e f h g
  have left := (List.mem_append.mp h).resolve_left (clean i x a.id op e)
  have right := (List.mem_append.mp g).resolve_left (clean j y a.id op f)
  exact Option.some.inj ((frame i x a.id op e left).symm.trans (frame j y a.id op f right))

namespace Reject
open W789

-- Original receipt 4, local terminal commit 6. The CX signer is ES256.
-- The wire operation reports an unsupported algorithm.
def selected : Selection := ⟨⟨0⟩,⟨1⟩,⟨0⟩,.one,.request,⟨0⟩,none⟩
def terminal : Completion := ⟨⟨6⟩,⟨1⟩,.inner⟩
def observed : SuiteView :=
  { Witness.suiteView selected true false [⟨0⟩,⟨2⟩,⟨3⟩] with
    stageRoles := fun _ _ st => if st = .envelope then ⟨[⟨2⟩,⟨3⟩]⟩ else ⟨[⟨0⟩,⟨2⟩,⟨3⟩]⟩
    actual := fun rx k => if rx.val = 4 ∧ k.val = 0 then
      some { Witness.suiteFor true k with alg := ⟨999⟩ } else none
    processed := fun rx f => rx = ⟨4⟩ ∧ f = terminal
    finish := fun rx => if rx = ⟨4⟩ then some terminal else none
    attempted := fun i rx st => rx = ⟨4⟩ ∧ i = ⟨6⟩ ∧ (st = .envelope ∨ st = .inner) }
def adapter : W789.View :=
  { Witness.view .opq .first false with suite := observed }
def history : History :=
  ⟨[row 4 (.RequestReceived ⟨0⟩ ⟨0⟩ (atom 7 1)),
    row 5 (.SuiteChecked ⟨4⟩ ⟨1⟩ ⟨0⟩ { Witness.suiteFor true ⟨0⟩ with alg := ⟨999⟩ }
      (Witness.suiteFor true ⟨0⟩) false),
    row 6 (.Rejected ⟨4⟩ ⟨1⟩ ⟨1⟩)]⟩

theorem received : Received history ⟨4⟩ ⟨6⟩ :=
  ⟨⟨4⟩,by decide,.inl ⟨⟨0⟩,⟨0⟩,atom 7 1,by decide⟩⟩

theorem invalid : MustReject adapter history ⟨6⟩ ⟨4⟩ := by
  refine ⟨rfl,received,⟨⟨rfl,rfl⟩,rfl⟩,.inl (fun h => ?_)⟩
  have bad := h.2.1.2.2.2 ⟨0⟩ (by decide +kernel)
  obtain ⟨s,h,_,g,_⟩ := bad
  change some (Witness.suiteFor true ⟨0⟩) = some s at h
  cases h
  exact (by decide : (some { Witness.suiteFor true ⟨0⟩ with alg := ⟨999⟩ }) ≠
    some (Witness.suiteFor true ⟨0⟩)) g

theorem noCommit : G9reject adapter history := by
  have done (i rx) (h : adapter.suite.completed i rx) :
      rx = ⟨4⟩ ∧ i = ⟨6⟩ := by
    change (if rx = (⟨4⟩ : Occurrence) then some terminal else none).map Completion.index = some i at h
    split at h
    · exact ⟨by assumption,(Option.some.inj h).symm⟩
    · contradiction
  constructor
  · refine ⟨?_,?_,?_,?_,?_⟩
    · intro rx f
      change (rx = ⟨4⟩ ∧ f = terminal) ↔ (if rx = ⟨4⟩ then some terminal else none) = some f
      split <;> simp_all [eq_comm]
    · intro rx f h
      change (if rx = (⟨4⟩ : Occurrence) then some terminal else none) = some f at h
      split at h
      · subst rx
        cases h
        exact ⟨received,rfl,rfl,rfl,.inr rfl⟩
      · contradiction
    · intro i id rx s reason h
      simp [Has,history,row] at h
      obtain ⟨rfl,_,rfl,_,_⟩ := h
      rfl
    · intro i rx st f a h
      obtain ⟨rfl,rfl,_⟩ := a
      change some terminal = some f at h
      cases h
      exact Nat.le_refl _
    · intro i id rx e h a
      simp [Has,history,row] at h
      rcases h with ⟨_,_,rfl⟩ | ⟨_,_,rfl⟩ | ⟨_,_,rfl⟩ <;> contradiction
  · intro i rx h
    obtain ⟨rfl,rfl⟩ := done i rx h.1
    refine ⟨⟨⟨6⟩,⟨1⟩,⟨1⟩,by decide⟩,?_,?_⟩
    · intro j id e he _
      simp [Has,history,row] at he
      rcases he with ⟨_,_,rfl⟩ | ⟨_,_,rfl⟩ | ⟨_,_,rfl⟩ <;> simp [acceptanceRx]
    · intro j id c h
      simp [Has,history,row]

end Reject


namespace Auth
-- OPAQUE login and service. Public fields use local aliases.
def first : Flight := (1,12,1,1,.one,.success)
def finish : Flight := (16,29,2,2,.one,.success)
def use : Flight := (33,44,3,3,.two,.success)
def sid : Session := ⟨peer.ctx,1⟩
def owner : Subject := ⟨peer,⟨peer.ctx,peer.client,.opq⟩,⟨1⟩⟩
def binding : Binding := ⟨owner,⟨1⟩,⟨1⟩,⟨0⟩,⟨100⟩,⟨140⟩,⟨2⟩,⟨7⟩⟩
def choices (ty : TypeId) : Option (Finset Mode) :=
  match ty.val with
  | 1 | 2 => some ⟨[.one]⟩
  | 3 => some ⟨[.two]⟩
  | _ => none
def parse (r : Occurrence) : Option Request :=
  match r.val with
  | 4 => some (request first)
  | 19 => some (request finish)
  | 36 => some (request use)
  | _ => none
def config : View :=
  { sinkView with
    receiver := fun _ _ => peer.server
    equivalentKey := fun k j => k == j
    initiallyExposed := fun _ => false
    trustedSigningPath := fun _ p k => p = peer ∧ k = ⟨1⟩
    honestSend := fun id => id.val ∈ [1,16,33,51]
    digest := id
    W := 20
    S := 0
    decoded := parse
    interpret := fun _ r q => parse r = some q
    modeMapTrusted := fun _ c => c = peer.ctx
    duplicateFreeAtEveryDepth := fun r => (parse r).isSome
    revalidated := fun _ r v => (parse r).isSome ∧ v = ⟨1⟩
    handler := fun _ _ ty => (choices ty).map fun _ => ⟨ty.val⟩
    modes := fun _ _ => choices
    owner := fun _ _ => peer
    ownerCSK := fun _ _ => ⟨1⟩
    localClient := fun _ => ⟨1⟩
    localServer := fun _ => ⟨0⟩
    record := fun ep i s =>
      if s = sid ∧ (if ep.val = 0 then 27 else 32) ≤ i.val then some binding else none
    live := fun i p s => 27 ≤ i.val ∧ p = peer ∧ s = sid
    current := fun _ sub => sub = owner
    liveRun := fun i sub run => i.val ≤ 26 ∧ sub = owner ∧ run = ⟨1⟩
    allows := fun task ty => task = ⟨1⟩ ∧ ty = ⟨3⟩
    atomicChallenge := fun _ => False }

def checks (r : Nat) (x : Flight) : List Row :=
  [row r (.RequestReceived peer.server ⟨0⟩ (atom 7 (send x))),
   row (r+1) (.EnvelopeChecked ⟨r⟩ ⟨1⟩ (some peer) (some (mode x)) (session x)
     (atom 2 (serial x)) true),
   row (r+2) (.SigVerified ⟨r⟩ peer ⟨1⟩ ⟨1⟩ (atom 3 (serial x)) true),
   row (r+3) (.ModeChecked ⟨r⟩ peer.ctx ⟨1⟩ ⟨service x⟩ (choices ⟨service x⟩) (mode x) true),
   row (r+4) (.ReplayRecorded ⟨r⟩ peer.ctx peer.client ⟨serial x⟩ ⟨100⟩ ⟨100⟩)]

def login : List Row :=
  checks 4 first ++ checks 19 finish ++ [
    row 24 (.KE3Checked owner ⟨1⟩ true),
    row 26 (.FactorCompleted owner ⟨1⟩ ⟨1⟩ ⟨2⟩),
    row 27 (.SessionCreated sid binding)]
def received : History :=
  ⟨login ++ checks 36 use ++ [row 41 (.Dispatch ⟨36⟩ peer.ctx ⟨3⟩),serviceRow 42 36 use]⟩
def accepted : Acceptance := ⟨⟨42⟩,⟨42⟩,⟨36⟩,request use,some ⟨1⟩,⟨100⟩⟩
theorem reached : ServerAnte config received accepted :=
  ⟨by decide +kernel,rfl,rfl,rfl,rfl⟩

theorem only (a : Acceptance) (h : ServerAnte config received a) : a = accepted := by
  rcases a with ⟨i,id,r,q,task,t⟩
  obtain ⟨ev,m,_⟩ := h
  simp [Has,received,login,checks,row,serviceRow] at ev
  obtain ⟨rfl,rfl,rfl,rfl,rfl,rfl⟩ := ev
  rfl

theorem liveFactor : G1b config received := by
  intro a ha
  obtain rfl := only a ha
  refine ⟨⟨⟨⟨36⟩,⟨0⟩,atom 7 33,by decide,by decide +kernel⟩,
    ⟨atom 2 3,⟨⟨37⟩,⟨37⟩,by decide,by decide +kernel⟩,rfl⟩,rfl,
    ⟨⟨38⟩,⟨38⟩,by decide,by decide +kernel⟩⟩,
    ⟨⟨40⟩,⟨40⟩,⟨100⟩,by decide,by decide +kernel,by decide,by decide,?_,?_⟩,
    ⟨sid,⟨27⟩,⟨27⟩,binding,rfl,rfl,by decide,by decide +kernel,rfl,rfl,rfl,rfl,rfl,rfl,
      ⟨⟨26⟩,⟨26⟩,by decide,by decide +kernel,⟨by decide,rfl,rfl⟩,?_⟩,
      ⟨by decide,rfl,rfl⟩,rfl,by decide,rfl,⟨rfl,rfl⟩,⟨⟨[.two]⟩,rfl,by decide⟩⟩,?_⟩
  · intro j id iat t e
    simp [Has,received,login,checks,row,serviceRow,accepted,request,first,finish,use,serial] at e
    exact e.2.1.symm
  · intro j id rx iat t _ _ e
    simp [Has,received,login,checks,row,serviceRow,accepted,request,first,finish,use,serial] at e
    exact e.2.1.symm
  · exact ⟨⟨24⟩,⟨24⟩,by decide,by decide +kernel⟩
  · intro b hb _ _
    rw [only b hb]


theorem mode41 :
    DecisionOK config received ⟨41⟩ ⟨36⟩ peer.ctx ⟨3⟩ (request use) := by
  refine ⟨⟨rfl,rfl,⟨⟨36⟩,⟨0⟩,atom 7 33,by decide,by decide +kernel⟩,
      ⟨atom 2 3,⟨⟨37⟩,⟨37⟩,by decide,by decide +kernel⟩,rfl⟩,rfl,
      ⟨⟨38⟩,⟨38⟩,by decide,by decide +kernel⟩⟩,⟨rfl,rfl,rfl⟩,
      request use,⟨[.two]⟩,rfl,(fun _ h => Option.some.inj h),rfl,rfl,rfl,rfl,by decide,
      ⟨⟨39⟩,⟨39⟩,by decide,by decide +kernel⟩,
      ⟨atom 2 3,⟨37⟩,⟨37⟩,by decide,by decide +kernel⟩,?_⟩
  exact fun _ => ⟨sid,rfl,by decide,rfl,rfl⟩

theorem mode42 :
    DecisionOK config received ⟨42⟩ ⟨36⟩ peer.ctx ⟨3⟩ (request use) := by
  refine ⟨⟨rfl,rfl,⟨⟨36⟩,⟨0⟩,atom 7 33,by decide,by decide +kernel⟩,
      ⟨atom 2 3,⟨⟨37⟩,⟨37⟩,by decide,by decide +kernel⟩,rfl⟩,rfl,
      ⟨⟨38⟩,⟨38⟩,by decide,by decide +kernel⟩⟩,⟨rfl,rfl,rfl⟩,
      request use,⟨[.two]⟩,rfl,(fun _ h => Option.some.inj h),rfl,rfl,rfl,rfl,by decide,
      ⟨⟨39⟩,⟨39⟩,by decide,by decide +kernel⟩,
      ⟨atom 2 3,⟨37⟩,⟨37⟩,by decide,by decide +kernel⟩,?_⟩
  exact fun _ => ⟨sid,rfl,by decide,rfl,rfl⟩

theorem modeDecisions : G2 config received := by
  constructor
  · intro j id rx c h ev _ _
    simp [Has,received,login,checks,row,serviceRow] at ev
    obtain ⟨rfl,rfl,rfl,rfl,rfl⟩ := ev
    exact ⟨_,mode41⟩
  · intro j id rx q task now ev _ _
    simp [Has,received,login,checks,row,serviceRow] at ev
    obtain ⟨rfl,rfl,rfl,rfl,rfl,rfl⟩ := ev
    exact ⟨_,mode42⟩


-- The first request waits across a separate public call. No SignAccess
-- or ExtractDevice occurs in this execution (checked by c1.py).
def later : Flight := (51,62,5,3,.two,.success)
def sendRow (x : Flight) :=
  row (send x) (.ClientSend (request x) (atom 6 (send x)) (atom 7 (send x)))
def publicQ : Request :=
  { request (36,47,4,0,.one,.success) with peer := ⟨⟨0⟩,⟨1⟩,⟨0⟩,⟨2⟩⟩, csk := ⟨3⟩ }
def pair : History :=
  ⟨login ++ [sendRow use,row 45 (.ServiceAccepted ⟨39⟩ publicQ none ⟨100⟩),sendRow later] ++
    checks 54 later ++ [serviceRow 60 54 later] ++ checks 66 use ++ [serviceRow 72 66 use]⟩
def early : Acceptance := ⟨⟨60⟩,⟨60⟩,⟨54⟩,request later,some ⟨1⟩,⟨100⟩⟩
def late : Acceptance := ⟨⟨72⟩,⟨72⟩,⟨66⟩,request use,some ⟨1⟩,⟨100⟩⟩

theorem pairAnte : OriginAnte config pair early ∧ OriginAnte config pair late :=
  ⟨⟨⟨by decide +kernel,rfl,rfl,rfl,rfl⟩,⟨rfl,rfl⟩,by decide +kernel⟩,
   ⟨⟨by decide +kernel,rfl,rfl,rfl,rfl⟩,⟨rfl,rfl⟩,by decide +kernel⟩⟩

theorem pairCases (a : Acceptance) (h : OriginAnte config pair a) :
    a = early ∨ a = late := by
  rcases a with ⟨i,id,r,q,task,t⟩
  obtain ⟨ev,m,_⟩ := h.1
  simp [Has,pair,login,checks,row,sendRow,serviceRow] at ev
  rcases ev with ⟨rfl,rfl,rfl,rfl,rfl,rfl⟩ | ⟨rfl,rfl,rfl,rfl,rfl,rfl⟩ |
    ⟨rfl,rfl,rfl,rfl,rfl,rfl⟩
  · contradiction
  · exact .inl rfl
  · exact .inr rfl

def source (a : Acceptance) : Occurrence := if a.rx.val = 54 then ⟨51⟩ else ⟨33⟩
theorem origin : G1a config pair := by
  refine ⟨fun x => source x.val,?_,?_⟩
  · intro x y he
    apply Subtype.ext
    change source x.val = source y.val at he
    rcases pairCases _ x.property with h|h <;> rcases pairCases _ y.property with k|k <;>
      rw [h,k] at he ⊢ <;> first | rfl | contradiction
  · rintro ⟨a,ha⟩
    dsimp only
    rcases pairCases _ ha with rfl|rfl
    · exact ⟨⟨⟨⟨54⟩,⟨0⟩,atom 7 51,by decide,by decide +kernel⟩,
        ⟨atom 2 5,⟨⟨55⟩,⟨55⟩,by decide,by decide +kernel⟩,rfl⟩,rfl,
        ⟨⟨56⟩,⟨56⟩,by decide,by decide +kernel⟩⟩,
        (by decide : 51 ∈ [1,16,33,51]),⟨51⟩,request later,atom 6 51,atom 7 51,sid,binding,
        by decide,by decide +kernel,⟨rfl,rfl,⟨sid,rfl,rfl⟩,rfl,rfl,rfl,rfl,rfl,rfl⟩,rfl,rfl,rfl⟩
    · exact ⟨⟨⟨⟨66⟩,⟨0⟩,atom 7 33,by decide,by decide +kernel⟩,
        ⟨atom 2 3,⟨⟨67⟩,⟨67⟩,by decide,by decide +kernel⟩,rfl⟩,rfl,
        ⟨⟨68⟩,⟨68⟩,by decide,by decide +kernel⟩⟩,
        (by decide : 33 ∈ [1,16,33,51]),⟨33⟩,request use,atom 6 33,atom 7 33,sid,binding,
        by decide,by decide +kernel,⟨rfl,rfl,⟨sid,rfl,rfl⟩,rfl,rfl,rfl,rfl,rfl,rfl⟩,rfl,rfl,rfl⟩

end Auth
end Statements.W510c
