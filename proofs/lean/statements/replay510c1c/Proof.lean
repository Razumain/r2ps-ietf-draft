import replay510.C1
import Statements.Privacy

open Statements Replay Replay12 W789 W510c
namespace Axis

-- Separate operation slots even if the same key participates twice.
def slots : List (String × String) :=
  [("TRANSPORT-KA","SAK"), ("TRANSPORT-KA","REQUEST-EPK"), ("OPEN","SAK"),
   ("TRANSPORT-KA","CAK"), ("TRANSPORT-KA","RESPONSE-EPK"), ("OPEN","CAK"),
   ("OPEN","DIRECT"), ("VERIFY","CSK"), ("VERIFY","SSK"), ("DEVICE","CAK"),
   ("OPAQUE-CHECK","OPAQUE"), ("DERIVE","OPAQUE"), ("OPAQUE-RECORD","OPAQUE"),
   ("ASSERTION","CREDENTIAL"), ("FACTOR-KA","CLIENT-EPHEMERAL"),
   ("FACTOR-KA","SERVER-EPHEMERAL"), ("DERIVE","CLIENT-EPHEMERAL"),
   ("REGISTRATION","CREDENTIAL")]

def label : V → String | .s x => x | _ => ""
def slot (r : R12) : KeyRole :=
  ⟨slots.idxOf (label (r.f "operation"),label (r.arg "role"))⟩
def suite (k : KeyRole) (s : String) : Suite :=
  let a := match s with | "S384" => 384 | "S256" => 256 | "A256GCM" => 1 | _ => 0
  let direct := k.val == 6
  let derive := [11,16].contains k.val
  ⟨k,⟨a⟩,⟨if direct then 2 else 1⟩,if direct then none else some ⟨a⟩,
    if k.val ≤ 6 then some ⟨1⟩ else none, if derive then some ⟨a⟩ else none⟩
def target (mixed : Bool) (k : KeyRole) :=
  suite k (if k.val == 6 then "A256GCM" else
           if mixed && [7,13,17].contains k.val then "S256" else "S384")

-- 0 public, 1 reserve, 2 open, 3 private, 4 begin, 5 finalize.
def roles (s : Selection) (st : CheckStage) : Finset KeyRole :=
  let req := s.direction == .request
  let outer := if s.mode == .two then [6] else if req then [0,1,2] else [3,4,5]
  let inner := outer ++ [if req then 7 else 8]
  let factor := match s.service.val, s.mechanism with
    | 2, some .opq => [9,10,11]
    | 5, some .opq => [9,12]
    | 2, some .fido => [13,14,15,16]
    | 5, some .fido => [17]
    | _,_ => []
  ⟨(match st with | .envelope => outer | .inner => inner | _ => inner ++ factor).map KeyRole.mk⟩

def first (rs : Rows12) (tag : String) := (tagged rs tag).headD default
def isFactor (key : String) :=
  ["G9factor/opq/s384",
   "G9factor/platform/s384",
   "G9factor/managed/s384",
   "G9factor/opq/mixed",
   "G9factor/platform/mixed",
   "G9factor/managed/mixed"].contains key
def isOne (key : String) :=
  ["G9envelope/one/success/s384",
   "G9envelope/one/error/s384",
   "G9envelope/one/success/mixed",
   "G9envelope/one/error/mixed"].contains key
def isOpaque (key : String) :=
  ["G9envelope/opq/success/s384",
   "G9envelope/opq/error/s384",
   "G9factor/opq/s384",
   "G9envelope/opq/success/mixed",
   "G9envelope/opq/error/mixed",
   "G9factor/opq/mixed"].contains key
def isManaged (key : String) :=
  ["G9envelope/managed/success/s384",
   "G9envelope/managed/error/s384",
   "G9factor/managed/s384",
   "G9envelope/managed/success/mixed",
   "G9envelope/managed/error/mixed",
   "G9factor/managed/mixed"].contains key
def isError (key : String) :=
  ["G9envelope/one/error/s384",
   "G9envelope/opq/error/s384",
   "G9envelope/platform/error/s384",
   "G9envelope/managed/error/s384",
   "G9envelope/one/error/mixed",
   "G9envelope/opq/error/mixed",
   "G9envelope/platform/error/mixed",
   "G9envelope/managed/error/mixed"].contains key
def isMixed (key : String) :=
  ["G9envelope/one/success/mixed",
   "G9envelope/one/error/mixed",
   "G9envelope/opq/success/mixed",
   "G9envelope/opq/error/mixed",
   "G9envelope/platform/success/mixed",
   "G9envelope/platform/error/mixed",
   "G9envelope/managed/success/mixed",
   "G9envelope/managed/error/mixed",
   "G9factor/opq/mixed",
   "G9factor/platform/mixed",
   "G9factor/managed/mixed"].contains key

def plan (key : String) : List Nat :=
  if isFactor key then [4,5,1,2,3]
  else if isOne key then [0] else [1,2,3]
def mechanism (key : String) := if isOpaque key then Mechanism.opq else .fido
def choose (key : String) (op : Nat) (m : Mode) (d : Direction) (v : Nat) : Selection :=
  ⟨⟨(d == .response).toNat⟩,⟨v⟩,⟨0⟩,m,d,⟨op⟩,
    if [1,2,4,5].contains op then some (mechanism key) else none⟩
def selection (key : String) (rs : Rows12) (rx : Occurrence) :=
  let op := (plan key)[(rs.headD default).stamp - 1]?.getD 99
  choose key op (if op == 3 then .two else .one)
    (if rx.val == (first rs "RequestReceived").id then .request else .response) 1
def applied (key : String) (rs : Rows12) (rx : Occurrence) :=
  let m := first rs "ModeChecked"
  let op := ["PUBLIC","RESERVE","OPEN","PRIVATE","BEGIN","FINALIZE"].idxOf (label (m.arg "type"))
  let env := first (rs.filter (·.arg "rx" == .n rx.val)) "EnvelopeChecked"
  choose key op (m.arg "actual").mode (if env.actor == "server" then .request else .response)
    (env.arg "version").num

def logs (rs : Rows12) (rx : Occurrence) :=
  (tagged rs "SuiteChecked").filter (·.arg "rx" == .n rx.val)
def observation (rs : Rows12) (rx : Occurrence) (k : KeyRole) :=
  ((logs rs rx).find? (fun r => slot r == k)).getD default
def fact (rs : Rows12) (rx : Occurrence) (k : KeyRole) (name : String) :=
  (observation rs rx k).f name == .b true
def agreementSlot (k : KeyRole) := [0,1,3,4,14,15].contains k.val
def keyRef (k : KeyRole) : KeyRef :=
  ⟨[0,1,0,3,4,3,6,7,8,3,10,10,10,13,14,15,14,13][k.val]?.getD 99⟩
def mate (k : KeyRole) : KeyRef := ⟨[1,0,99,4,3][k.val]?.getD (29-k.val)⟩
def unique (rs : Rows12) (rx : Occurrence) :=
  ((logs rs rx).map slot).Nodup ∧ (tagged rs "ModeChecked").length = 1

def adapter (key : String) (rs : Rows12) : W789.View :=
  { Witness.view (if isOpaque key then .opq else if isManaged key then .managed else .platform) .first false with suite :=
    { Witness.suiteView default true false [] with
      stageRoles := fun _ => roles
      required := fun _ s => roles s .acceptance
      configured := fun _ s => s.version.val = 1 ∧ s.service.val < 6
      expected := fun _ _ k => some (target (isMixed key) k)
      trustedKey := fun _ _ k => keyRef k
      trustedPartner := fun _ _ k => some (mate k)
      agreement := fun _ k => agreementSlot k
      versionAt := fun _ _ => ⟨1⟩
      exchange := selection key rs
      authenticatedThrough := fun _ _ _ v => v.val = 1
      honest := fun _ _ _ => True
      applied := fun _ => applied key rs
      actual := fun rx k => some (suite k (label ((observation rs rx k).arg "actual")))
      uniqueInterpretation := fun rx _ => unique rs rx
      headerType := fun rx k => fact rs rx k "ready"
      contentType := fun rx k => fact rs rx k "ready"
      identifier := fun rx k => fact rs rx k "bound"
      protectedMode := fun rx k m => fact rs rx k "ready" ∧ (applied key rs rx).mode = m
      parameters := fun rx k => fact rs rx k "selected"
      resolvedKey := fun rx k => if fact rs rx k "bound" then keyRef k else ⟨99⟩
      partner := fun rx k => if fact rs rx k "matches" then some (mate k) else none
      compatible := fun rx k => fact rs rx k "matches"
      pointValid := fun rx k => fact rs rx k "verified"
      ke3Receipt := fun _ => ⟨(first rs "RequestReceived").id⟩ } }

def project (rs : Rows12) (r : R12) : Option Row := do
  let a := r.arg
  let rx : Occurrence := ⟨(a "rx").num⟩
  let v : Version := ⟨(a "version").num⟩
  let k := slot r
  let p := Flight.peer
  let ok := a "ok" == .b true
  let m := first rs "ModeChecked"
  let ty := ["PUBLIC","RESERVE","OPEN","PRIVATE","BEGIN","FINALIZE"].idxOf (label (m.arg "type"))
  let cl := if r.f "class" == .s "SUCCESS" then ResponseClass.success else .error
  let x : Flight := (0,0,r.stamp,ty,(m.arg "actual").mode,cl)
  let who : Mechanism → Subject := fun mech => ⟨p,⟨p.ctx,p.client,mech⟩,default⟩
  let e ← match r.tag with
    | "RequestReceived" => some (Event.RequestReceived p.server ⟨0⟩ default)
    | "ResponseReceived" => some (.ResponseReceived p.client ⟨0⟩ default)
    | "SuiteChecked" => some (.SuiteChecked rx v k (suite k (label (a "actual")))
        (suite k (label (a "required"))) ok)
    | "EnvelopeChecked" => some (.EnvelopeChecked rx v (some p) (some (a "mode").mode)
        (if a "session" == .n 1 then some ⟨p.ctx,1⟩ else none) default ok)
    | "SigVerified" => some (.SigVerified rx p ⟨if a "role" == .s "CSK" then 7 else 8⟩
        ⟨(a "key").num⟩ default ok)
    | "ServiceAccepted" => some (.ServiceAccepted rx (Flight.request x)
        (if a "task" == .n 1 then some ⟨1⟩ else none) ⟨(a "now").num⟩)
    | "ResponseAcceptedAndConsumed" => some (.ResponseAcceptedAndConsumed rx
        ⟨(a "entry").num⟩ (Flight.response x) ⟨(a "now").num⟩)
    | "KE3Checked" => some (.KE3Checked (who .opq) ⟨(a "run").num⟩ ok)
    | "AssertionAccepted" => some (.AssertionAccepted rx (who .fido) ⟨(a "run").num⟩
        ⟨(a "challenge").num⟩ ⟨(a "credential").num⟩ ⟨(a "origin").num⟩ ⟨(a "rp").num⟩
        (a "up" == .b true) (a "uv" == .b true))
    | "RegistrationVerified" => some (.RegistrationVerified rx p (who .fido).slot
        ⟨(a "run").num⟩ ⟨(a "challenge").num⟩ ⟨(a "key").num⟩ ok)
    | _ => none
  return Flight.row r.id e

def history (rs : Rows12) : History := ⟨rs.filterMap (project rs)⟩

def agrees (s : Selection) : Event → Prop
  | .EnvelopeChecked _ ver (some p) (some m) .. =>
      ver = s.version ∧ p.ctx = s.ctx ∧ m = s.mode
  | .EnvelopeChecked .. => False
  | .SigVerified _ p .. => p.ctx = s.ctx
  | .ServiceAccepted _ q .. =>
    s.direction = .request ∧ q.peer.ctx = s.ctx ∧ q.type = s.service ∧ q.mode = s.mode
  | .ResponseAcceptedAndConsumed _ _ r _ =>
    s.direction = .response ∧ r.peer.ctx = s.ctx ∧ r.mode = s.mode
  | .AssertionAccepted _ who .. | .KE3Checked who .. =>
    s.direction = .request ∧ who.peer.ctx = s.ctx ∧ s.mechanism = some who.slot.mechanism
  | .RegistrationVerified _ p sl .. =>
    s.direction = .request ∧ p.ctx = s.ctx ∧ s.mechanism = some sl.mechanism
  | _ => True

instance (s e) : Decidable (agrees s e) := by
  unfold agrees
  split <;> infer_instance

theorem agrees_sound {s e} (h : agrees s e) : EventSelection s e := by
  unfold agrees at h
  split at h <;> simp_all [EventSelection]

def evidenceAt (key : String) (rs : Rows12) (i : Index) (rx : Occurrence) (k : KeyRole) :=
  let u := target (isMixed key) k
  let r := observation rs rx k
  let j : Index := ⟨r.id⟩
  suite k (label (r.arg "actual")) = u ∧
  fact rs rx k "ready" ∧ fact rs rx k "bound" ∧ fact rs rx k "selected" ∧
  fact rs rx k "matches" ∧ fact rs rx k "verified" ∧ j ≤ i ∧
  Has (history rs) j ⟨r.id⟩ (.SuiteChecked rx ⟨1⟩ k u u true)

instance (key rs i rx k) : Decidable (evidenceAt key rs i rx k) := by
  unfold evidenceAt
  dsimp only
  infer_instance

def valid (key : String) (rs : Rows12) (i : Index) (rx : Occurrence) (e : Event) :=
  let s := selection key rs rx
  let j : Index := ⟨rx.val⟩
  agrees s e ∧ j ≤ i ∧
  (Has (history rs) j rx (.RequestReceived Flight.peer.server ⟨0⟩ default) ∨
   Has (history rs) j rx (.ResponseReceived Flight.peer.client ⟨0⟩ default)) ∧
  applied key rs rx = s ∧ s.service.val < 6 ∧ unique rs rx ∧
  ∀ k ∈ (roles s (stage e)).items, evidenceAt key rs i rx k

instance (rs rx) : Decidable (unique rs rx) := by unfold unique; infer_instance
instance (key rs i rx e) : Decidable (valid key rs i rx e) := by
  unfold valid
  dsimp only
  infer_instance

def inspectRow (key : String) (rs : Rows12) (r : Row) : Bool :=
  match acceptanceRx (adapter key rs).suite r.id r.event with
  | none => true
  | some rx => decide (valid key rs r.idx rx r.event)

theorem stages {key rs} (h : (history rs).rows.all (inspectRow key rs)) :
    G9 (adapter key rs) (history rs) := by
  intro i id rx e mem succ _
  have ok := List.all_eq_true.mp h ⟨i,id,e⟩ mem
  simp only [inspectRow,succ,decide_eq_true_eq] at ok
  obtain ⟨ag,le,receipt,app,cfg,one,all⟩ := ok
  have eq : rolesAt (adapter key rs).suite i ((adapter key rs).suite.selected i rx) (stage e) =
      roles (selection key rs rx) (stage e) := by
    unfold rolesAt
    split
    · rename_i hst
      rw [hst]
      rfl
    · rfl
  refine ⟨agrees_sound ag,⟨⟨rx.val⟩,le,?_⟩,⟨app,⟨rfl,cfg⟩,one,?_⟩,?_⟩
  · rcases receipt with req|resp
    · exact .inl ⟨_,_,_,req⟩
    · exact .inr ⟨_,_,_,resp⟩
  · intro k hk
    rw [eq] at hk
    obtain ⟨actual,ready,bound,params,paired,point,_,_⟩ := all k hk
    refine ⟨target (isMixed key) k,rfl,rfl,congrArg some actual,
      ready,ready,bound,⟨ready,congrArg Selection.mode app⟩,params,?_,fun _ => ⟨paired,point,?_,?_⟩⟩
    · exact ite_eq_left bound
    · change (if fact rs rx k "matches" then some (mate k) else none) ≠ none
      simp [paired]
    · exact ite_eq_left paired
  · intro k hk
    rw [eq] at hk
    obtain ⟨_,_,_,_,_,_,before,seen⟩ := all k hk
    exact ⟨_,_,_,before,rfl,seen⟩

-- Partition by exchange, retaining both directions and the original
-- occurrence order. The generator proves concatenation equals the input.
def groups (rs : Rows12) :=
  (tagged rs "ClientSend").map fun r => rs.filter (·.stamp == r.stamp)

def shape (key : String) (rs : Rows12) : Bool :=
  let req := first rs "RequestReceived"
  let reply := first rs "ResponseReceived"
  let m := first rs "ModeChecked"
  let s := selection key rs ⟨req.id⟩
  let a := first rs "ResponseAcceptedAndConsumed"
  let t := first rs "ServerResponseSent"
  let kind := if s.service.val == 0 || s.service.val == 3 then 1 else 0
  rs.all (·.ctx == "c0") &&
  ["ClientSend","RequestReceived","ResponseReceived","ServerResponseSent",
   "ResponseAcceptedAndConsumed","ModeChecked"].all (fun n => (tagged rs n).length == 1) &&
  req.arg "route" == .s "c0" && reply.arg "route" == .s "c0" &&
  req.arg "server" == .s "server0" && reply.arg "client" == .s "client0" &&
  m.arg "rx" == .n req.id && m.arg "ctx" == .s "c0" && m.arg "ok" == .b true &&
  m.arg "version" == .n 1 && m.arg "actual" == m.arg "allowed" &&
  t.arg "request" == .n req.id && t.arg "a" == .n req.stamp &&
  a.arg "rx" == .n reply.id && a.arg "a" == .n req.stamp &&
  a.f "class" == .s (if isError key && kind == 1 then "ERROR" else "SUCCESS") &&
  (tagged rs "KE3Checked").length == (s.service.val == 2 && isOpaque key).toNat &&
  (tagged rs "KE3Checked").all (fun r => r.arg "ok" == .b true && r.arg "subject" == .n 1) &&
  (tagged rs "AssertionAccepted").length == (s.service.val == 2 && !isOpaque key).toNat &&
  (tagged rs "ServiceAccepted").length == kind &&
  (tagged rs "ServiceAccepted").all (fun r => r.arg "rx" == .n req.id && r.arg "q" == .n req.stamp) &&
  (tagged rs "EnvelopeChecked").length == 2 && (tagged rs "SigVerified").length == 2 &&
  [req,reply].all fun r =>
    let rows := rs.filter (·.arg "rx" == .n r.id)
    let env := first rows "EnvelopeChecked"
    let sig := first rows "SigVerified"
    let server := r.id == req.id
    let sel := selection key rs ⟨r.id⟩
    decide (r.id < env.id ∧ env.id < sig.id ∧ sig.id < (if server then t.id else a.id)) &&
    env.actor == (if server then "server" else "client") && env.arg "peer" == .n 1 &&
    env.arg "ok" == .b true && sig.arg "ok" == .b true && sig.arg "peer" == .n 1 &&
    sig.arg "role" == .s (if server then "CSK" else "SSK") &&
    sig.arg "key" == .n (if server then 1 else 2) &&
    ((logs rs ⟨r.id⟩).map slot) == (roles sel .acceptance).items

def check (key : String) (rs : Rows12) :=
  ((groups rs).map fun g => (g.headD default).stamp) == (List.range' 1 (plan key).length) &&
  (groups rs).all (fun g => shape key g && (history g).rows.all (inspectRow key g))

theorem allStages {key rs} (h : check key rs) :
    ∀ g ∈ groups rs, shape key g = true ∧ G9 (adapter key g) (history g) := by
  intro g hg
  simp only [check,Bool.and_eq_true,List.all_eq_true] at h
  have p := h.2 g hg
  exact ⟨p.1,stages (List.all_eq_true.mpr p.2)⟩

end Axis
