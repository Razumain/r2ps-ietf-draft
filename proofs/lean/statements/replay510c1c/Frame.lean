import replay510c1c.Proof
open Statements Replay Replay12 W789 W510c
namespace Scoped

-- Inputs are the original joint events and the observer's finite
-- alphabet. Slot numbers are local to the observation, never event IDs.
abbrev Log := List (List Nat)
def num (xs : List Nat) (i : Nat) := xs[i]?.getD 99
def ctx (r : R12) := if r.ctx == "c0" then 0 else if r.ctx == "c1" then 1 else 99
def address (c : Nat) : Peer := { Flight.peer with ctx := ⟨c⟩ }
def recv (rs : Rows12) (n : Nat) (name arg : String) : R12 :=
  ((tagged rs name).find? fun r => r.arg arg == .n n).getD default
def rep (rs : Rows12) (r : R12) := Axis.first (rs.filter (·.stamp == r.stamp)) "ReplayRecorded"
def serial (rs : Rows12) (r : R12) :=
  match r.tag with
  | "ClientSend" | "ServiceAccepted" => (r.arg "q").num
  | "PendingCreated" => (r.arg "p").num
  | "ResponseAcceptedAndConsumed" => (r.arg "a").num
  | _ => ((rep rs r).arg "nonce").num
def mode (n : Nat) := if n ≥ 5 then Mode.two else .one
def session (c n : Nat) : Option Session := if n ≥ 5 then some ⟨⟨c⟩,1⟩ else none
def ty (two : Bool) (n : Nat) : Nat :=
  if !two then 0 else if n ≥ 5 then 3 else if n % 2 == 1 then 1 else 2
def q (two : Bool) (c n : Nat) : Request :=
  { Flight.request (0,0,n,ty two n,mode n,.success) with
    peer := address c, session := session c n, csk := ⟨4*c⟩ }
def ans (c n : Nat) (cl : ResponseClass) : Response :=
  { Flight.response (0,0,n,0,mode n,cl) with
    peer := address c, session := session c n, ssk := ⟨4*c+1⟩ }
def ticket (two : Bool) (c n sent : Nat) : Pending :=
  ⟨⟨n⟩,⟨sent⟩,address c,mode n,session c n,⟨n⟩,⟨ty two n⟩,some ⟨102⟩⟩
def binding (c : Nat) : Binding :=
  { Auth.binding with subject := { Auth.owner with peer := address c, slot := { Auth.owner.slot with ctx := ⟨c⟩ } } }

def project (two : Bool) (rs : Rows12) (r : R12) : Option Row := do
  let c := ctx r
  let n := serial rs r
  let v := r.arg
  let rx : Occurrence := ⟨(v "rx").num⟩
  let cl := if r.f "class" == .s "SUCCESS" then ResponseClass.success else .error
  let e ← match r.tag with
    | "ClientSend" => some (Event.ClientSend (q two c n) (Flight.atom 6 r.id) (Flight.atom 7 r.id))
    | "PendingCreated" => some (.PendingCreated (ticket two c n (r.f "sent").num))
    | "RequestReceived" => some (.RequestReceived ⟨0⟩ ⟨c⟩ default)
    | "ResponseReceived" => some (.ResponseReceived ⟨0⟩ ⟨c⟩ default)
    | "ReplayRecorded" => some (.ReplayRecorded rx ⟨c⟩ ⟨0⟩ ⟨(v "nonce").num⟩
        ⟨(v "iat").num⟩ ⟨(v "now").num⟩)
    | "SessionCreated" => some (.SessionCreated ⟨⟨c⟩,(v "session").num⟩ (binding c))
    | "ServiceAccepted" => some (.ServiceAccepted rx (q two c n)
        (optional (v "task") fun task => ⟨task.num⟩) ⟨(v "now").num⟩)
    | "ResponseAcceptedAndConsumed" =>
        some (.ResponseAcceptedAndConsumed rx ⟨(v "entry").num⟩ (ans c n cl) ⟨(v "now").num⟩)
    | _ => none
  return Flight.row r.id e

def hist (two : Bool) (rs : Rows12) : History := ⟨rs.filterMap (project two rs)⟩
def raw (rs : Rows12) (id : Occurrence) := rs[id.val-1]?.getD default
def endpoint (r : R12) := (r.tag == "ResponseAcceptedAndConsumed").toNat
def here (rs : Rows12) (id : Occurrence) : Local :=
  let r := raw rs id
  let rx := if r.tag == "SessionCreated" then (rep rs r).arg "rx" else r.arg "rx"
  ⟨⟨endpoint r⟩,address (ctx r),⟨rx.num⟩,⟨1⟩⟩
def audit (rs : Rows12) (log : Log) (id : Occurrence) : List Nat :=
  let r := raw rs id
  (log.find? fun l => num l 0 == serial rs r && num l 1 == endpoint r).getD []

-- Independent provisioning: one registration in each namespace.
-- Client 0 and registration 1 deliberately overlap across contexts.
def family : Nat → LookupFamily
  | 1 => .peer | 2 => .policy | 3 => .replay | 4 => .pending | 5 => .session | _ => .credential
def answer (l : List Nat) (offset : Nat) : Lookup × Resolution :=
  let c : Ctx := ⟨num l offset⟩
  let reg : Registration := ⟨num l (offset+1)⟩
  (⟨⟨offset⟩,family (num l (offset+2)),⟨num l (offset+3)⟩,c,reg⟩,
   ⟨c,reg,⟨num l (offset+4)⟩⟩)
def entries (l : List Nat) :=
  (if l.length == 27 then [7,12,17,22] else [7,12,17]).map (answer l)
def value (c : Nat) : LookupFamily → Nat
  | .peer => c+1 | .policy => 3 | .replay => 0 | .pending => 4 | .session => 5 | _ => 99
def keys (l : List Nat) : List (KeyRole × KeyRef) :=
  let side := num l 1
  [(⟨side⟩,⟨num l 4⟩),(⟨if num l 3 == 2 then 4 else 2+side⟩,⟨num l 5⟩)] ++
    (if num l 3 == 2 then [] else [(⟨5+side⟩,⟨num l 6⟩)])
def provision (l : Local) (role : KeyRole) (key : KeyRef) :=
  if role.val == 4 then key.val = 8+l.peer.ctx.val
  else if role.val ≥ 5 then 0 < key.val ∧ key.val ≤ 4
  else key.val = 4*l.peer.ctx.val+role.val
instance (l role key) : Decidable (provision l role key) := by
  unfold provision
  split <;> try split
  all_goals infer_instance

def iso (rs : Rows12) (log : Log) (v : Transport.View) : IsolationView :=
  { Witness.isolation false false with
    transport := v
    trusted := fun _ _ _ _ => True
    inForce := fun _ _ _ => ⟨1⟩
    localOf := here rs
    oneFAAddressBinding := fun id c => num (audit rs log id) 2 = c.val
    invoked := fun id k => ∃ a ∈ entries (audit rs log id), a.1 = k
    calls := fun id => (entries (audit rs log id)).map Prod.fst
    resolved := fun id k r => (k,r) ∈ entries (audit rs log id)
    functional := fun _ _ => True
    configuredResult := fun l k z => z.val = value l.peer.ctx.val k.family
    actualKey := fun id k z => (k,z) ∈ keys (audit rs log id)
    configuredKey := provision
    bound := fun id l => num (audit rs log id) 2 = l.peer.ctx.val ∧
      num (audit rs log id) 1 = l.endpoint.val
    reliesSolelyOn := fun id c => num (audit rs log id) 2 = c.val }
-- The registration authority provisions long term and session keys,
-- independently of the values returned by CX. Ephemeral points are
-- constrained separately by nonce, direction and full packet checks.
def assigned (c : Ctx) (role : KeyRole) : KeyRef :=
  ⟨if role.val == 4 then 8+c.val else 4*c.val+role.val⟩
def provisioning (cfg : Ctx → KeyRole → KeyRef) :=
  ∀ c k, cfg c k = assigned c k

def adapter (cfg : Ctx → KeyRole → KeyRef) (rs : Rows12) (log : Log) (v : Transport.View) : W789.View :=
  { Witness.view .opq .first false with isolation :=
    { iso rs log v with configuredKey := fun l k z =>
        if k.val ≥ 5 then provision l k z else z = cfg l.peer.ctx k } }

def localChecks (l : Local) (a : List Nat) :=
  num a 2 = l.peer.ctx.val ∧ num a 1 = l.endpoint.val ∧
  (∀ p ∈ entries a, p.1.ctx = l.peer.ctx ∧ p.1.reg = l.peer.reg ∧
      p.2.ctx = l.peer.ctx ∧ p.2.reg = l.peer.reg ∧ p.2.value.val = value l.peer.ctx.val p.1.family ∧
      ∀ z ∈ entries a, z.1 = p.1 → z.2 = p.2) ∧
  ∀ p ∈ keys a, provision l p.1 p.2
instance (l a) : Decidable (localChecks l a) := by unfold localChecks; infer_instance

theorem lookups {rs log id} (v : Transport.View)
    (h : localChecks (here rs id) (audit rs log id)) :
    LookupChecks (iso rs log v) id (here rs id) := by
  refine ⟨fun k => List.mem_map.symm,?_,?_⟩
  · intro k hk
    obtain ⟨p,hp,rfl⟩ := List.mem_map.mp hk
    have ok := h.2.2.1 p hp
    exact ⟨ok.1,ok.2.1,p.2,hp⟩
  · intro k r hr
    have ok := h.2.2.1 (k,r) hr
    exact ⟨List.mem_map.mpr ⟨(k,r),hr,rfl⟩,ok.2.2.1,ok.2.2.2.1,ok.2.2.2.2.1,
      fun _ other ho => ok.2.2.2.2.2 (k,other) ho rfl⟩

-- The two OPAQUE clients are provisioned independently of the wire.
-- At each planned private delivery the store still contains the original
-- send and session. No acceptance, lookup correctness or replay is assumed.
def frame (v : Transport.View) :=
  ∀ c n send i, (c,n,send,i) ∈ ([(0,5,65,94),(1,6,68,82)] : List (Nat × Nat × Nat × Nat)) →
    v.pending ⟨i⟩ (ticket true c n send) ∧
    v.record ⟨1⟩ ⟨i⟩ ⟨⟨c⟩,1⟩ = some (binding c) ∧
    ∀ cl, v.responseSchema ⟨3⟩ (ans c n cl) ∧
      v.finalAllowed ⟨i⟩ (ticket true c n send) (ans c n cl)

def stores : Transport.View :=
  { Auth.config with
    pending := fun i p => (i.val = 94 ∧ p = ticket true 0 5 65) ∨
      (i.val = 82 ∧ p = ticket true 1 6 68)
    record := fun ep _ s => if ep.val == 1 && s.id == 1 then some (binding s.ctx.val) else none
    responseSchema := fun ty _ => ty.val = 3
    finalAllowed := fun _ p _ => p.type.val = 3 }

theorem available : frame stores ∧ provisioning assigned := by
  refine ⟨?_,fun _ _ => rfl⟩
  intro c n s i mem
  simp only [List.mem_cons,List.not_mem_nil,or_false,Prod.mk.injEq] at mem
  rcases mem with ⟨rfl,rfl,rfl,rfl⟩ | ⟨rfl,rfl,rfl,rfl⟩
  · exact ⟨.inl ⟨rfl,rfl⟩,rfl,fun _ => ⟨rfl,rfl⟩⟩
  · exact ⟨.inr ⟨rfl,rfl⟩,rfl,fun _ => ⟨rfl,rfl⟩⟩

def replayCell (req : Request) (id : Occurrence) (r : Row) : Prop :=
  match r.event with
  | .ReplayRecorded _ c x n .. =>
    c = req.peer.ctx → x = req.peer.client → n = req.nonce → id = r.id
  | _ => True
instance (req id r) : Decidable (replayCell req id r) := by
  unfold replayCell
  split <;> infer_instance
def recorded (t : History) (i : Index) (id : Occurrence) (rx : Occurrence) (req : Request) :=
  let j : Index := ⟨id.val⟩
  j ≤ i ∧ Has t j id (.ReplayRecorded rx req.peer.ctx req.peer.client req.nonce req.iat req.iat) ∧
  ∀ r ∈ t.rows, replayCell req id r
instance (t i id rx req) : Decidable (recorded t i id rx req) := by
  unfold recorded
  dsimp only
  infer_instance

def issued (t : History) (l : Local) (i : Index) (a : Response) (entry : Entry)
    (now : Time) (sent : Nat) :=
  let c := l.peer.ctx.val
  let n := entry.val
  (c,n,sent,i.val) ∈ ([(0,5,65,94),(1,6,68,82)] : List (Nat × Nat × Nat × Nat)) ∧
  5 ≤ n ∧ l.endpoint = ⟨1⟩ ∧ l.peer = address c ∧
  a = ans c n a.class ∧ now < (⟨102⟩ : Time) ∧ sent+1 < i.val ∧
  Has t ⟨sent+1⟩ ⟨sent+1⟩ (.PendingCreated (ticket true c n sent)) ∧
  Has t ⟨sent⟩ ⟨sent⟩ (.ClientSend (q true c n) (Flight.atom 6 sent) (Flight.atom 7 sent))
instance (t l i a entry now sent) : Decidable (issued t l i a entry now sent) := by
  unfold issued
  dsimp only
  infer_instance

def freshInput (two : Bool) (rs : Rows12) (t : History) (i : Index) (id : Occurrence) : Event → Prop
  | .ServiceAccepted rx req .. => req.mode = .one ∨
      recorded t i ⟨(rep rs (raw rs id)).id⟩ rx req
  | .ResponseAcceptedAndConsumed _ entry a now => a.mode = .one ∨ two = true ∧
      issued t (here rs id) i a entry now (recv rs entry.val "ClientSend" "q").id
  | _ => True
instance (two rs t i id e) : Decidable (freshInput two rs t i id e) := by
  unfold freshInput
  split <;> infer_instance

theorem privateReply {t l i a entry now sent} {v : Transport.View} (ext : frame v)
    (h : issued t l i a entry now sent) (rx id : Occurrence) :
    ∃ p : Pending, ∃ s b, p.entry = entry ∧
      Transport.Eligible v t ⟨i,id,rx,entry,a,now⟩ p ∧
      a.session = some s ∧ s.ctx = l.peer.ctx ∧
      v.record l.endpoint i s = some b ∧ b.subject.peer = l.peer := by
  obtain ⟨site,n,ep,peer,eq,lt,order,pending,send⟩ := h
  let c := l.peer.ctx.val
  have cfg := ext c entry.val sent i.val site
  have sess : a.session = some ⟨⟨c⟩,1⟩ := by
    conv => lhs; rw [eq]
    simp [ans,session,n,c]
  have fields := cfg.2.2 a.class
  refine ⟨ticket true c entry.val sent,⟨⟨c⟩,1⟩,binding c,rfl,
    ⟨cfg.1,?_,?_,?_,?_,?_,?_,?_,⟨sent+1⟩,⟨sent+1⟩,⟨sent⟩,q true c entry.val,
      Flight.atom 6 sent,Flight.atom 7 sent,order,pending,Nat.le_succ _,send,rfl,rfl,rfl,rfl,rfl⟩,
    sess,rfl,by rw [ep]; exact cfg.2.1,peer.symm⟩
  · exact (congrArg Response.peer eq).symm
  · exact (congrArg Response.mode eq).symm
  · exact (congrArg Response.session eq).symm
  · exact (congrArg Response.nonce eq).symm
  · intro j hj
    cases hj
    exact lt
  · change v.responseSchema ⟨ty true entry.val⟩ a
    rw [eq]
    simpa [ty,n] using fields.1
  · exact (congrArg (v.finalAllowed i (ticket true c entry.val sent)) eq).mpr fields.2

theorem freshness {two rs log t i id e} {v : Transport.View}
    (ext : two = true → frame v) (addr : num (audit rs log id) 2 = (here rs id).peer.ctx.val)
    (h : freshInput two rs t i id e) :
    Fresh (iso rs log v) t i id (here rs id) e := by
  cases e <;> try exact True.intro
  case ServiceAccepted rx req task now =>
    simp only [Fresh]
    split
    · exact addr
    · rename_i hn
      obtain ⟨le,mem,all⟩ := Or.resolve_left h hn
      refine ⟨_,_,_,le,mem,Nat.le_add_right _ _,Nat.le_add_right _ _,?_,?_⟩
      · intro j oid iat stamp seen
        exact all ⟨j,oid,_⟩ seen rfl rfl rfl
      · intro j oid rid iat stamp _ _ seen
        exact all ⟨j,oid,_⟩ seen rfl rfl rfl
  case ResponseAcceptedAndConsumed rx entry a now =>
    simp only [Fresh]
    split
    · exact addr
    · rename_i hn
      have use := Or.resolve_left h hn
      exact privateReply (ext use.1) use.2 rx id

def accepted (two : Bool) (rs : Rows12) (log : Log) (t : History) (r : Row) :=
  let l := here rs r.id
  let i : Index := ⟨l.rx.val⟩
  i ≤ r.idx ∧
  (Has t i l.rx (.RequestReceived ⟨0⟩ ⟨l.peer.ctx.val⟩ default) ∨
   Has t i l.rx (.ResponseReceived ⟨0⟩ ⟨l.peer.ctx.val⟩ default)) ∧
  boundPeer r.event = some l.peer ∧ decisionRx l r.event = l.rx ∧
  localChecks l (audit rs log r.id) ∧ freshInput two rs t r.idx r.id r.event

instance (two rs log t r) : Decidable (accepted two rs log t r) := by
  unfold accepted
  dsimp only
  infer_instance

def certify (two : Bool) (rs : Rows12) (log : Log) :=
  let t := hist two rs
  t.rows.all fun r => !(boundPeer r.event).isSome || decide (accepted two rs log t r)

theorem separation {two rs log} (h : certify two rs log) (cfg : Ctx → KeyRole → KeyRef) (prov : provisioning cfg)
    (v : Transport.View)
    (ext : two = true → frame v) :
    G8a (adapter cfg rs log v) (hist two rs) := by
  rintro i id e l d ⟨rfl,ne,_,mem,hit⟩
  have take := List.all_eq_true.mp h ⟨i,id,e⟩ mem
  simp only [hit,Bool.not_true,Bool.false_or,decide_eq_true_eq] at take
  obtain ⟨le,got,peer,rx,loc,input⟩ := take
  refine ⟨rfl,?_,peer,rx,⟨_,le,?_⟩,lookups v loc,
    ?_,⟨loc.1,loc.2.1⟩,?_⟩
  · exact freshness ext loc.1 input
  · rcases got with req|resp
    · exact .inl ⟨_,_,_,req⟩
    · exact .inr ⟨_,_,_,resp⟩
  · intro k z hk
    have ok : provision (here rs id) k z := loc.2.2.2 (k,z) hk
    change (if k.val ≥ 5 then provision (here rs id) k z else z = cfg (here rs id).peer.ctx k)
    split
    · exact ok
    · rename_i small
      rw [prov]
      cases z
      by_cases special : (k.val == 4) = true <;>
        simpa [assigned,provision,small,special] using ok
  · intro other
    exact ne (congrArg Ctx.mk (loc.1.symm.trans other))

-- The invocation plan is fixed before seeing the lookup results.
def schedule (two : Bool) : List (Nat × Nat) :=
  if two then [(1,0),(2,0),(3,1),(4,1),(6,1),(5,0)] else [(2,1),(1,0)]
def planned (n c dir : Nat) :=
  let direct := n ≥ 5
  [n,dir,c,if direct then 2 else 1,4*c+dir,
    if direct then 8+c else 4*c+2+dir,if direct then 0 else n,
    c,1,1,1,c+1,c,1,2,1,3,c,1,3+dir,n,4*dir] ++
    (if direct then [c,1,5,1,5] else [])
def expected (two : Bool) : Log :=
  (schedule two).flatMap fun (n,c) => [planned n c 0,planned n c 1]

def exchange (two err : Bool) (rs : Rows12) (n c : Nat) : Bool :=
  let s := recv rs n "ClientSend" "q"
  let p := recv rs n "PendingCreated" "p"
  let replay := recv rs n "ReplayRecorded" "nonce"
  let i := (replay.arg "rx").num
  let group := rs.filter (·.stamp == replay.stamp)
  let r := Axis.first group "RequestReceived"
  let env := Axis.first group "EnvelopeChecked"
  let sig := Axis.first group "SigVerified"
  let m := Axis.first group "ModeChecked"
  let reply := Axis.first group "ServerResponseSent"
  let recd := Axis.first group "ResponseReceived"
  let a := Axis.first group "ResponseAcceptedAndConsumed"
  let kind := ["PUBLIC","RESERVE","OPEN","PRIVATE"][ty two n]?.getD ""
  let md := if n ≥ 5 then V.s "2fa" else .s "1fa"
  let service := kind == "PRIVATE" || kind == "PUBLIC"
  let creation := kind == "OPEN"
  let ns := if c == 0 then V.s "c0" else .s "c1"
  let linked := fun (x : R12) => x.arg "rx" == .n i
  ctx s == c && ctx p == c && p.id == s.id+1 && p.f "sent" == .n s.id &&
  p.f "expires" == .n 102 && p.f "live" == .b true && decide (p.id < i) &&
  group.all (fun t => ctx t == c) &&
  ["ReplayRecorded","RequestReceived","EnvelopeChecked","SigVerified","ModeChecked",
   "ServerResponseSent","ResponseReceived","ResponseAcceptedAndConsumed"].all
    (fun name => (tagged group name).length == 1) &&
  r.id == i && r.arg "server" == .s "server0" && r.arg "route" == ns &&
  env.arg "peer" == .n 1 && env.arg "mode" == md && env.arg "version" == .n 1 &&
  linked env && env.arg "ok" == .b true && linked sig && sig.arg "ok" == .b true &&
  sig.arg "peer" == .n 1 && sig.arg "key" == .n 1 && sig.arg "role" == .s "CSK" &&
  linked m && m.arg "type" == .s kind && m.arg "version" == .n 1 && m.arg "ctx" == ns &&
  m.arg "ok" == .b true && m.arg "actual" == md && m.arg "allowed" == md &&
  replay.arg "ctx" == ns && replay.arg "client" == .s "client0" &&
  reply.arg "request" == .n i && reply.arg "a" == .n n && recd.id == reply.id+2 &&
  recd.arg "route" == ns && recd.arg "client" == .s "client0" &&
  a.arg "rx" == .n recd.id && a.arg "entry" == .n n && a.arg "a" == .n n &&
  a.f "class" == .s (if err && service then "ERROR" else "SUCCESS") &&
  (tagged group "ServiceAccepted").length == service.toNat &&
  (tagged group "ServiceAccepted").all (fun t => linked t && t.arg "q" == .n n) &&
  (tagged group "SessionCreated").length == creation.toNat &&
  (tagged group "SessionCreated").all (fun t => t.arg "session" == .n 1 &&
    t.arg "binding" == .n 1 && t.f "expires" == .n 140)

def consistent (two err : Bool) (rs : Rows12) (log : Log) : Bool :=
  log == expected two && (rs.map R12.id) == List.range' 1 rs.length &&
  (tagged rs "ReplayRecorded").map (fun r => (r.arg "nonce").num) == (schedule two).map Prod.fst &&
  ["ClientSend","PendingCreated","RequestReceived","ServerResponseSent",
   "ResponseReceived","ResponseAcceptedAndConsumed"].all
     (fun name => (tagged rs name).length == (schedule two).length) &&
  (tagged rs "ServiceAccepted").length == 2 &&
  (tagged rs "SessionCreated").length == (if two then 2 else 0) &&
  (tagged rs "GenerationChange").isEmpty &&
  (schedule two).all (fun p => exchange two err rs p.1 p.2)

def render (log : Log) := String.join (log.map fun l => String.join (l.map toString) ++ "\n")

end Scoped
