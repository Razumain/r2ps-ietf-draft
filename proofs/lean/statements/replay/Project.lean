import replay.Types

/-! Independent finite W5.9 observations. This module has no access to the
    witness index, sample histories, reference results or model adapters. -/
namespace Replay

abbrev Rows := List R
def pick (es : Rows) (tag : String) := (es.find? (·.tag == tag)).getD default
def count (es : Rows) (tag : String) := es.countP (·.tag == tag)
def yes (r : R) (k : String) := r.f k == .b true
def no (r : R) (k : String) := r.f k == .b false
def one (es : Rows) (k : String) := count es k == 1
def endRow (es : Rows) := es.getLast?.getD default
def isWire (x : V) := match x with | .s _ => true | _ => false
def route (es : Rows) (two : Bool) :=
  let m := pick es "ModeChecked"
  let d := pick es "Dispatch"
  one es "ModeChecked" && one es "Dispatch" && m.arg "ok" == .b true &&
  m.arg "rx" == d.arg "rx" && m.arg "allowed" == m.arg "actual" &&
  m.arg "actual" == .s (if two then "2fa" else "1fa") &&
  d.arg "handler" == .s (if two then "SIGN" else "PUBLIC") && m.arg "type" == d.arg "handler"

def factor (es : Rows) (mode : String) :=
  let ch := pick es "ChallengeIssued"
  let a := pick es "AssertionAccepted"
  let uv := pick es "LocalUV"
  let s := pick es "SessionCreated"
  if mode == "one" then count es "SessionCreated" == 0 else
  one es "SessionCreated" && s.f "expires" == .n 140 && no (pick es "FactorCompleted") "pending" &&
  (if mode == "opq" then (pick es "KE3Checked").arg "ok" == .b true else
    yes ch "live" && ch.f "direct" == .b (mode == "platform") && ch.arg "expires" == .n 110 &&
    a.arg "challenge" == ch.arg "challenge" && a.f "uses" == .n 1 && yes a "verified" &&
    yes a "distinct" && a.arg "up" == .b true && a.arg "uv" == .b true &&
    uv.arg "outcome" == .s "success" && uv.f "attempts" == .n 1 && uv.f "limit" == .n 3 &&
    ch.id < a.id && a.id < s.id)

def suites (es : Rows) := es.filter (·.tag == "SuiteChecked")
def suiteOK (r : R) :=
  yes r "bound" && r.arg "ok" == .b true && r.arg "required" == r.arg "actual"
def suiteOrder (two : Bool) (client : String) : List (String × String × String) :=
  let half := fun k e => if two then [("OPEN","DIRECT","A256GCM")] else
    [("TRANSPORT-KA",k,"S384"),("TRANSPORT-KA",e,"S384"),("OPEN",k,"S384")]
  half "SAK" "REQUEST-EPK" ++ [("VERIFY","CSK",client)] ++
  half "CAK" "RESPONSE-EPK" ++ [("VERIFY","SSK","S384")]

def control (es : Rows) (g : String) :=
  let m := pick es "ModeChecked"
  let r := pick es "Rejected"
  let ss := suites es
  one es "RequestReceived" && isWire (es.headD default |>.arg "wire") &&
  one es "ModeChecked" && m.arg "actual" == .s "1fa" && ss.all suiteOK &&
  (if g == "G2one" then count es "Rejected" == 0 && route es false && ss.length == 4 else
    one es "Rejected" && count es "Dispatch" == 0 && r.arg "rx" == m.arg "rx" &&
    (if g == "G9reject" then ss.length == 3 && r.reason == .s "algorithm" &&
       r.f "offered" == .s "ES256" && r.f "expected" == .s "ES384"
     else m.arg "ok" == .b false && (if g == "G2unknown" then
       m.arg "allowed" == .z && m.arg "type" == .s "UNSET" && r.reason == .s "unset"
     else m.arg "allowed" == .s "2fa" && m.arg "type" == .s "SIGN" && r.reason == .s "wrong-mode")))

def transport (es : Rows) (g mode axis profile : String) :=
  let d := mode != "one"
  let cl := if axis == "error" then "error" else "success"
  let client := if profile == "s384" then "S384" else "S256"
  let ss := suites es
  let st := pick es "TrustChecked"
  let q := pick es "ClientSend"
  let sent := pick es "ServerResponseSent"
  let m := pick es "ModeChecked"
  let rx := pick es "ResponseReceived"
  let p := pick es "PendingCreated"
  let env := pick es "EnvelopeChecked"
  let a := pick es "ResponseAcceptedAndConsumed"
  let req := es[(m.arg "rx").num - 1]?.getD default
  factor es mode && route es d && ss.all suiteOK &&
  ss.map (fun x => (x.f "operation", x.arg "role", x.arg "actual")) ==
    (suiteOrder d client).map (fun (op,k,t) => (V.s op, V.s k, V.s t)) &&
  (!d || (st.arg "contract" == .s "open-roles" && st.arg "ok" == .b true &&
    yes st "firstRequest" && yes st "firstReply" && yes st "finalReply" &&
    st.f "derivation" == .s "S384" && st.f "rows" == .n (if mode == "opq" then 7 else 8) &&
    st.f "factorSuite" == .s (if mode == "opq" then "S384" else client))) &&
  ["ClientSend","ServerResponseSent","PendingCreated","ResponseReceived","EnvelopeChecked"].all (one es) &&
  isWire (q.arg "wire") && q.arg "wire" == req.arg "wire" && isWire (sent.arg "wire") &&
  sent.arg "request" == m.arg "rx" && sent.arg "wire" == rx.arg "wire" && yes env "sameWire" &&
  sent.f "class" == .s cl && env.arg "rx" == .n rx.id && p.id < sent.id && sent.id < rx.id &&
  env.arg "ok" == .b true && yes p "live" && p.f "expires" == .n 102 &&
  (if g == "G4expired" then
    let timeout := endRow (es.filter (·.tag == "TrustChecked"))
    one es "Rejected" && count es "ResponseAcceptedAndConsumed" == 0 &&
    (pick es "Rejected").reason == .s "expired" && timeout.reason == .s "timeout" &&
    timeout.f "now" == p.f "expires" && yes timeout "closed" && timeout.id < rx.id &&
    no env "pending" && env.f "eligible" == .n 0 && env.f "accepts" == .n 0
  else count es "Rejected" == 0 && one es "ResponseAcceptedAndConsumed" &&
    a.arg "rx" == .n rx.id && a.arg "now" == .n 100 && yes env "pending" &&
    env.f "eligible" == .n 1 && a.arg "entry" == p.arg "p" && env.f "accepts" == .n 1 &&
    yes a "closed" && no a "pending" && a.f "origin" != .z && a.f "origin" == sent.f "source" &&
    a.arg "a" == sent.arg "a" && yes a "matches" && yes a "requestBound" && a.f "class" == .s cl)

def prefixes (selected : Nat) : Rows → Nat → Bool
  | [], i => i == 13
  | [ _ ], _ => false
  | x :: r :: rest, i =>
    let req := i % 4 == 1 || i % 4 == 2
    x.f "depth" == .n i && no x "derivable" && yes x "known" &&
    x.f "selected" == .b (i == selected) && x.ctx == r.ctx &&
    x.tag == (if req then "ClientSend" else "ServerResponseSent") &&
    r.tag == (if req then "RequestReceived" else "ResponseReceived") && prefixes selected rest (i+1)

def erase (es : Rows) := (es.map (·.view)).filter (· != 0)
def flow (es : Rows) (g mode axis : String) :=
  let x := es.headD default
  x.tag == "ConfigBound" && no x "derivable" && x.f "depth" == .n 0 &&
  x.f "direction" == .s axis && x.f "targetClass" == .s (if g == "G3cek" then "cek" else "data") &&
  erase es == [12,11,10,9,8,7,6,5] ++ (if mode == "opq" then [4,3,2,1] else [16,15,14,13]) &&
  prefixes (if axis == "request" then 9 else 12) es.tail 1

def ledger : Rows → Nat → Nat → Nat → Nat → Nat → Nat → Nat → Nat → Bool
  | [], _, _, _, _, _, _, _, _ => false
  | [x], _, _, _, _, _, _, run, phase =>
    x.tag == "TrustChecked" && x.arg "ok" == .b true && x.f "history" == .n run && phase == 0
  | x :: y :: xs, i, c, h, r, short, epoch, run, phase =>
    let reserve := x.tag == "AttemptReserved"
    let release := x.tag == "EvaluationReleased"
    let settle := x.tag == "AttemptSettled"
    let reset := settle && x.arg "outcome" == .s "success"
    let lift := x.tag == "BudgetReopened"
    let ii := if reset then i+1 else i
    let cc := if reserve then c+1 else if reset then 0 else c
    let hh := if lift then h+1 else if reset then 0 else h
    let rr := if release then r+1 else if reset then 0 else r
    let ss := if reserve then short+1 else if reset || lift then 0 else short
    let ep := if lift then epoch+1 else epoch
    let next := if reserve then run+1 else run
    let st := if reserve then 1 else if release then 2 else 0
    (if reserve then phase == 0 && x.arg "charge" == .n next
     else if release then phase == 1 && x.arg "charge" == .n run
     else if settle then phase == 2 && x.arg "charge" == .n run
     else lift && short == 2 && h == 0) &&
    x.f "interval" == .n ii && x.f "charged" == .n cc && x.f "lifts" == .n hh &&
    x.f "released" == .n rr && x.f "short" == .n ss && x.f "epoch" == .n ep &&
    x.f "busy" == .b (st != 0) && rr ≤ cc && cc ≤ min 4 (2*(1+hh)) && ss ≤ 2 && hh ≤ 1 &&
    ledger (y :: xs) ii cc hh rr ss ep next st

def tupleOK (x : R) (i c h : Nat) :=
  x.f "interval" == .n i && x.f "charged" == .n c && x.f "lifts" == .n h
def account (es : Rows) (g : String) :=
  let rev := es.reverse
  let s := rev.headD default
  let last := rev[1]?.getD default
  let post := tupleOK last
  let pre := tupleOK (rev[2]?.getD default)
  ledger es 0 0 0 0 0 0 0 0 && s.f "beforeGeneration" != .z &&
  s.f "beforeGeneration" == s.f "generation" && yes s "sameRecord" &&
  match g with
  | "G5free" => pre 0 1 0 && post 0 1 0 && yes s "nextAllowed"
  | "G5unlock" | "G7unlock" =>
    pre 0 2 0 && post 0 2 1 && last.f "epoch" == .n 1 && one es "BudgetReopened"
  | "G5o" | "G5p" =>
    tupleOK (es[8]?.getD default) 0 3 1 && tupleOK (es[9]?.getD default) 1 0 0 &&
    post 1 1 0 && s.f "history" == .n 4 && s.f "cap" == .n 8 && s.f "population" == .n 16
  | "G5block" => pre 0 4 1 && post 0 4 1 && yes last "blocked" &&
    s.f "now" == .n 110 && no s "nextAllowed"
  | "G5last" => pre 0 4 1 && post 1 0 0 && no last "blocked"
  | "G5cancel" | "G5finish" => pre 0 2 0 && yes s "bothEnabled" && no s "lateAllowed" &&
    no s "lateChanged" && (if g == "G5cancel" then post 0 2 1 else post 1 0 0)
  | _ => false

def changeOK (es : Rows) (g axis : String) :=
  let first := g == "G7first" || axis == "first"
  let update := g == "G7update" || axis == "update"
  let old := if first then 0 else 1
  let a := es.headD default
  let b := endRow es
  es.length == 2 && a.tag == "ChangeStarted" &&
  a.arg "operation" == .s (if first then "ENROL" else if update then "UPDATE" else "RECOVER") &&
  ["peer","slot","run","operation"].all (fun k => a.arg k == b.arg k) &&
  a.f "mode" == .s (if update then "2fa" else "1fa") && a.f "task" == .b update &&
  a.f "blocked" == .b (!update && !first) && a.f "generation" == .n old && yes a "offer" &&
  no b "offer" && yes b "otherStable" && a.f "now" != .z &&
  a.f "expires" == .n ((a.f "now").num + if update then 5 else 10) &&
  (if g == "G7fail" then b.tag == "ChangeClosed" && no b "notice" && no b "write" &&
    yes b "sameBudget" && yes b "sameRecord" && b.f "generation" == .n old && b.f "consumed" == .n 0
  else b.tag == "GenerationChange" && yes b "authorized" && yes b "notice" && yes b "write" &&
    no b "sameRecord" && b.f "consumed" == .n 1 && b.f "generation" == .n (old+1) && b.arg "new" == .n (old+1))

def contexts (es : Rows) (g mode axis : String) :=
  let t := endRow es
  let order := [("c0",true),("c1",true),("c1",false),("c0",false)]
  (es.zip order).all (fun (x,c,req) =>
    x.ctx == c && x.tag == (if req then "RequestReceived" else "ResponseReceived") &&
    x.f "class" == .s (if req then "REQUEST" else if axis == "error" then "ERROR" else "SUCCESS") &&
    x.f "mode" == .s (if mode == "one" then "1fa" else "2fa") &&
    ["ready","distinct","pendingBefore","otherStable","replay"].all (yes x) &&
    x.f "pendingAfter" == .b req) &&
  (if g == "G8a" then es.length == 4 else es.length == 5 && t.tag == "GenerationChange" &&
    yes t "otherStable" && yes t "targetChanged" && yes t "taskBefore" && no t "taskAfter")

def observed (es : Rows) (g mode axis profile : String) : Bool :=
  let x := endRow es
  match g with
  | "G2one" | "G2unknown" | "G2forbidden" | "G9reject" => control es g
  | "G3cek" | "G3term" => flow es g mode axis
  | "G4transport" => es.map R.tag == ["PendingCreated","TrustChecked"] &&
    x.reason == .s "transport" && yes x "closed" && x.f "accepts" == .n 0
  | "G2two" => if mode == "opq" then factor es mode && route es true else transport es g mode axis profile
  | "G4a" | "G4b" | "G4expired" | "G5f" | "G9envelope" => transport es g mode axis profile
  | "G5token" =>
    let a := pick es "TokenAuthorized"
    factor es mode && yes a "bound" && yes a "used" && a.f "now" != .z &&
    (a.f "now").num < (a.arg "expires").num && a.f "attempts" == .n 1
  | "G5expired" =>
    let a := es.headD default
    es.map R.tag == ["ChallengeIssued","ChallengeInvalidated"] && yes a "live" &&
    x.f "now" == a.arg "expires" && yes x "terminal" && yes x "closed" && x.f "uses" == .n 0
  | "G5other" => axis == "independent" && one es "EvaluationReleased" &&
    yes x "next" && yes x "distinct" && x.f "charged" == .n 0
  | "G6a" | "G6b" =>
    let two := g == "G6b"
    one es "DBLeak" && yes x "passive" && no x "extraction" && no x "keyKnown" &&
    count es "DepwdOp" == (if two then 2 else 0) &&
    x.f "before" == .n (if two then 1 else 0) && x.f "at" == .n (if two then 1 else 0) &&
    x.f "after" == .n (if two then 2 else 0) && (if two then yes x "aliasEqual" else no x "targetKnown")
  | "G7first" | "G7fail" | "G7recover" | "G7update" => changeOK es g axis
  | "G8a" | "G8b" => contexts es g mode axis
  | _ => account es g

-- Emit labels only after checking the corresponding observations.
def labels : String → Option (String × String)
  | "G2one" => some ("dispatch", "mode-1")
  | "G2two" => some ("dispatch", "mode-2")
  | "G2unknown" => some ("receipt", "no-dispatch")
  | "G2forbidden" => some ("receipt", "no-dispatch")
  | "G3cek" => some ("protected", "secret-cek")
  | "G3term" => some ("protected", "secret-data")
  | "G4a" => some ("response-accepted", "one-entry")
  | "G4b" => some ("response-accepted", "server-origin")
  | "G4transport" => some ("transport-error", "no-accept")
  | "G4expired" => some ("expired-pending", "no-accept")
  | "G5o" => some ("charged", "all-prefixes")
  | "G5p" => some ("intervals", "mass-input")
  | "G5free" => some ("closed", "budget-stable")
  | "G5unlock" => some ("reopened", "one-lift")
  | "G5block" => some ("blocked", "final-closed")
  | "G5last" => some ("at-limit", "reset-once")
  | "G5cancel" => some ("pending-limit", "cancelled")
  | "G5finish" => some ("pending-limit", "reset-once")
  | "G5other" => some ("registration-decision", "key-scope")
  | "G5f" => some ("assertion", "local-bound")
  | "G5token" => some ("scoped-authorization", "token-scope")
  | "G5expired" => some ("expired", "terminal-challenge")
  | "G6a" => some ("passive-disclosure", "device-scope")
  | "G6b" => some ("passive-disclosure", "device-bound-input")
  | "G7first" => some ("first-commit", "install")
  | "G7update" => some ("update-commit", "replace")
  | "G7recover" => some ("recovery-commit", "replace")
  | "G7fail" => some ("no-commit", "unchanged")
  | "G7unlock" => some ("reopened", "same-generation")
  | "G8a" => some ("paired-contexts", "scoped-lookups")
  | "G8b" => some ("update-commit", "other-unchanged")
  | "G9envelope" => some ("response-accepted", "role-map")
  | "G9reject" => some ("receipt", "no-dispatch")
  | _ => none

def project (es : Rows) (g mode axis profile : String) :=
  if observed es g mode axis profile then labels g else none

end Replay
