import replay12.Reader
import replay11.Evidence

namespace Replay12
open Replay Statements

def tagged (rs : Rows12) (tag : String) := rs.filter (·.tag == tag)

def unlockPair (rs : Rows12) : Option (R12 × R12 × R12) := do
  let [lock] := tagged rs "Lock" | none
  let [admin] := tagged rs "AdminUnlock" | none
  let [reopen] := tagged rs "BudgetReopened" | none
  if lock.stamp < admin.stamp && admin.stamp == reopen.stamp &&
    lock.ctx == admin.ctx && admin.ctx == reopen.ctx &&
    lock.arg "subject" == admin.arg "subject" && admin.arg "subject" == reopen.arg "subject" &&
    lock.arg "lock" == admin.arg "lock" && reopen.arg "cause" == .s "admin"
  then some (lock, admin, reopen) else none

def blockPair (rs : Rows12) : Option (R12 × R12) := do
  let [blocked] := tagged rs "Block" | none
  let [expiry] := rs.filter (fun r => r.tag == "AttemptSettled" && r.arg "outcome" == .s "expiry") | none
  if blocked.stamp == expiry.stamp && blocked.ctx == expiry.ctx &&
    blocked.arg "reason" == .s "expiry" && expiry.f "blocked" == .b true &&
    !(rs.any fun r => blocked.stamp < r.stamp && r.ctx == blocked.ctx &&
      ["AttemptReserved", "EvaluationReleased", "FactorCompleted", "BudgetReopened"].contains r.tag)
  then some (expiry, blocked) else none

def cancellation (rs : Rows12) : Option R12 := do
  let (_, admin, reopen) ← unlockPair rs
  let [settled] := rs.filter (fun r => r.tag == "AttemptSettled" &&
    r.arg "outcome" == .s "cancel" && r.stamp == admin.stamp) | none
  let some previous := (rs.filter (fun r => r.tag == "EvaluationReleased" &&
    r.stamp < admin.stamp)).getLast? | none
  if settled.ctx == admin.ctx && settled.arg "charge" == previous.arg "charge" &&
    settled.arg "before" == reopen.arg "after" && settled.arg "after" == reopen.arg "after" &&
    settled.f "busy" == .b false &&
    ["interval", "charged", "lifts", "released", "short", "epoch"].all (fun k => settled.f k == reopen.f k)
  then some settled else none

def lateCase (g : String) := ["G5expired","G5cancel","G5finish"].contains g

def latePair (rs : Rows12) (g : String) : Option (R12 × R12) := do
  let [req] := tagged rs "RequestReceived" | none
  let [reject] := tagged rs "Rejected" | none
  let some previous := (rs.take (rs.length - 2)).getLast? | none
  let boundaryOK := if g == "G5expired" then previous.tag == "ChallengeInvalidated"
                    else if let some settle := cancellation rs then previous.id == settle.id
                    else previous.tag == "TrustChecked"
  let reasonOK := if g == "G5expired" then reject.reason == .s "expired"
                  else reject.reason == .s "closed"
  if boundaryOK && previous.stamp < req.stamp && req.stamp < reject.stamp &&
    req.id + 1 == reject.id && reject.id == rs.length && previous.ctx == req.ctx &&
    req.ctx == reject.ctx && reject.arg "rx" == .n req.id && reject.arg "stage" == .s "factor" &&
    reasonOK
  then some (req, reject) else none

def independentlyReleased (rs : Rows12) : Option R12 := do
  let [r] := rs | none
  if r.tag == "IndependentEvaluation" && r.arg "source" == .s "registration" &&
    r.view != 0 && r.f "next" == .b true && r.f "distinct" == .b true && r.f "charged" == .n 0
  then some r else none

def expiryObserved (rs : Rows12) : Bool :=
  match tagged rs "ChallengeIssued", tagged rs "ChallengeInvalidated" with
  | [issued], [invalidated] =>
    issued.stamp < invalidated.stamp && issued.ctx == invalidated.ctx &&
      issued.arg "challenge" == invalidated.arg "challenge" &&
      invalidated.arg "reason" == .s "expiry" && invalidated.f "now" == issued.arg "expires" &&
      invalidated.f "terminal" == .b true && invalidated.f "uses" == .n 0 &&
      (tagged rs "AssertionAccepted").isEmpty
  | _, _ => false

-- The old ledger check applies to the prior events and scalars. Negative
-- obligations about newly visible event classes are evaluated on every row.
def projected12 (rs : Rows12) (g mode axis profile : String) :=
  if g == "G5other" && axis == "independent" && (independentlyReleased rs).isSome then
    labels g
  else if (!(tagged rs "AdminUnlock").isEmpty && (unlockPair rs).isNone) ||
    (!(tagged rs "Block").isEmpty && (blockPair rs).isNone) ||
    (g == "G5expired" && !expiryObserved rs) then none
  else
    let hasLate := lateCase g && (latePair rs g).isSome
    if lateCase g && !hasLate && !(tagged rs "RequestReceived" ++ tagged rs "Rejected").isEmpty
      then none
    else
      let base := if hasLate then rs.take (rs.length - 2) else rs
      let baseline := if g == "G5cancel" then
          match cancellation rs with | some row => base.filter (·.id != row.id) | none => base
        else base
      Coverage.projected (baseline.filterMap R12.legacy) g mode axis profile

def idx (n : Nat) : String := "⟨" ++ toString n ++ "⟩"
def code (v : V) := idx v.code
def get (field : String) (v : V) := "(b.get" ++ field ++ " " ++ v.src ++ ")"

def typedTerm (r : R12) : String :=
  let v := r.arg
  match r.tag with
  | "IndependentEvaluation" =>
    "(.IndependentEvaluation " ++ get "Slot" (v "slot") ++ " " ++ code (v "run") ++
      " " ++ code (v "key") ++ " .registration)"
  | "Lock" =>
    let due := if v "until" == .z then "none" else "(some " ++ idx (v "until").num ++ ")"
    "(.Lock " ++ get "Subject" (v "subject") ++ " " ++ code (v "lock") ++ " " ++ due ++ ")"
  | "AdminUnlock" => "(.AdminUnlock " ++ get "Subject" (v "subject") ++ " " ++
    code (v "lock") ++ " " ++ code (v "authorization") ++ ")"
  | "BudgetReopened" => "(.BudgetReopened " ++ get "Subject" (v "subject") ++ " " ++
    code (v "cause") ++ " " ++ get "Count" (v "before") ++ " " ++ get "Count" (v "after") ++ ")"
  | "Block" => "(.Block " ++ get "Subject" (v "subject") ++ " " ++ code (v "reason") ++ ")"
  | "AttemptReserved" => "(.AttemptReserved " ++ get "Charge" (v "charge") ++ " " ++
    get "Count" (v "before") ++ " " ++ get "Count" (v "after") ++ ")"
  | "EvaluationReleased" => "(.EvaluationReleased " ++ get "Charge" (v "charge") ++
    " (b.term " ++ toString r.id ++ "))"
  | "AttemptSettled" => "(.AttemptSettled " ++ get "Charge" (v "charge") ++ " (V.result " ++
    (v "outcome").src ++ ") " ++ get "Count" (v "before") ++ " " ++ get "Count" (v "after") ++ ")"
  | "ChallengeIssued" => "(.ChallengeIssued " ++ get "Subject" (v "subject") ++ " " ++
    code (v "run") ++ " " ++ code (v "challenge") ++ " " ++ code (v "token") ++ " " ++ idx (v "expires").num ++ ")"
  | "ChallengeInvalidated" => "(.ChallengeInvalidated " ++ code (v "challenge") ++ " " ++ code (v "reason") ++ ")"
  | "RequestReceived" => "(.RequestReceived " ++ code (v "server") ++ " " ++ code (v "route") ++
    " (bytes b " ++ toString r.id ++ " \"wire\" " ++ (v "wire").src ++ "))"
  | "Rejected" => "(.Rejected " ++ idx (v "rx").num ++ " " ++ code (v "stage") ++ " " ++ code (v "reason") ++ ")"
  | _ => "(event12 b (fun n => ⟨n⟩) rs12 " ++ r.src ++ ")"

def rowProof (r : R12) :=
  "List.mem_of_getElem? (i := " ++ toString (r.id - 1) ++ ") rfl"

def verifyRows (rs : Rows12) (premises : String := "") (extra : List (String × String) := []) :=
  let typed := rs.map fun r => ("Has (tr12 b rs12) " ++ idx r.stamp ++ " " ++ idx r.id ++
    " " ++ typedTerm r, rowProof r)
  let clauses := typed ++ extra
  "(b : Env)" ++ premises ++ " :\n  " ++ String.intercalate " ∧\n  " (clauses.map Prod.fst) ++
    " :=\n  ⟨" ++ String.intercalate ",\n   " (clauses.map Prod.snd) ++ "⟩"

def unlockAuthorization (admin : R12) :=
  "p.obs.unlockAuthorized (tr12 b rs12) " ++ idx admin.stamp ++ " " ++
    get "Subject" (admin.arg "subject") ++ " " ++ code (admin.arg "lock") ++ " " ++ code (admin.arg "authorization")

def proof12 (g mode : String) (rs : Rows12) :=
  let legacy := rs.filterMap R12.legacy
  let inherited := fun () => (Coverage.proof11 g mode legacy)
    |>.replace "tr b rs" "tr12 b rs12"
    |>.replace "tr b' rs" "tr12 b' rs12"
  if let some evaluation := independentlyReleased rs then
    let claim := "p.obs.independent " ++ get "Slot" (evaluation.arg "slot") ++ " " ++
      code (evaluation.arg "run") ++ " " ++ code (evaluation.arg "key") ++ " .registration"
    verifyRows [evaluation] (" (p : Policy) (supported : " ++ claim ++ ")") [(claim,"supported")]
  else if g == "G5block" then
    match blockPair rs with
    | some (expiry, blocked) =>
      let chargeSubject := get "Charge" (expiry.arg "charge") ++ ".subject"
      let subject := get "Subject" (blocked.arg "subject")
      let aligned := chargeSubject ++ " = " ++ subject
      verifyRows [expiry,blocked] (" (sameSubject : " ++ aligned ++ ")") [(aligned,"sameSubject")]
    | none => inherited ()
  else if g == "G5unlock" || g == "G7unlock" then
    match unlockPair rs with
    | some (lock, admin, reopen) =>
      let authorized := unlockAuthorization admin
      verifyRows [lock,admin,reopen] (" (p : Policy) (authorized : " ++ authorized ++ ")")
        [(authorized,"authorized")]
    | none => inherited ()
  else if g == "G5cancel" && (cancellation rs).isSome then
    match unlockPair rs, cancellation rs, latePair rs g with
    | some (lock, admin, reopen), some settled, some (req, reject) =>
      let pending := ((tagged rs "EvaluationReleased").filter (fun (r : R12) => r.stamp < admin.stamp)).getLast?.toList
      let aligned := get "Charge" (settled.arg "charge") ++ ".subject = " ++ get "Subject" (lock.arg "subject")
      let authorized := unlockAuthorization admin
      verifyRows (lock :: pending ++ [admin,reopen,settled,req,reject])
        (" (p : Policy) (authorized : " ++ authorized ++ ") (sameSubject : " ++ aligned ++ ")")
        [(authorized,"authorized"), (aligned,"sameSubject")]
    | _, _, _ => inherited ()
  else if lateCase g then
    let earlier := if g == "G5expired" then tagged rs "ChallengeIssued" ++ tagged rs "ChallengeInvalidated"
                   else tagged rs "Lock" ++ tagged rs "AdminUnlock" ++ tagged rs "BudgetReopened" ++
                     (tagged rs "AttemptSettled").getLast?.toList
    let later := match latePair rs g with | some (req, reject) => [req, reject] | none => []
    if earlier.isEmpty then inherited ()
    else
      let noAccept := if g == "G5expired" then
        [("((tr12 b rs12).rows.all fun r => match r.event with | .AssertionAccepted .. => false | _ => true) = true","rfl")]
        else []
      verifyRows (earlier ++ later) "" noAccept
  else if ["G5o","G5p","G5last"].contains g && !(tagged rs "Lock").isEmpty then
    verifyRows ((tagged rs "AttemptReserved").take 1 ++ (tagged rs "EvaluationReleased").take 1 ++
      tagged rs "Lock" ++ tagged rs "AdminUnlock" ++ tagged rs "BudgetReopened")
  else inherited ()

def status12 (g : String) (rs : Rows12) : String :=
  if ["G2unknown","G2forbidden","G4expired","G4transport"].contains g then "unconditional"
  else if g == "G5expired" && (latePair rs g).isSome then "unconditional"
  else if (g == "G5cancel" && (cancellation rs).isSome && (latePair rs g).isSome) ||
      (g == "G5other" && (independentlyReleased rs).isSome) ||
      (g == "G5block" && (blockPair rs).isSome) ||
      (["G5unlock","G7unlock"].contains g && (unlockPair rs).isSome) then "conditional"
  else if ["G5o","G5p","G5free","G5unlock","G7unlock","G5block","G5last","G5finish","G5cancel","G5other","G5expired"].contains g then
    "incomplete"
  else "conditional"

def assessment12 (g : String) (rs : Rows12) : String :=
  match g with
  | "G5unlock" | "G7unlock" =>
    if (unlockPair rs).isSome then "matching lock, applied admin unlock and one atomic reopening; authorization and record interpretation external"
    else "matching lock or applied unlock absent"
  | "G5block" =>
    if (blockPair rs).isSome then "atomic expiry settlement and permanent block; subject-to-charge interpretation external"
    else "Block absent"
  | "G5other" =>
    if (independentlyReleased rs).isSome then "independent registration evaluation; provider key independence external"
    else "IndependentEvaluation absent"
  | "G5expired" =>
    if (latePair rs g).isSome then "deadline and terminal invalidation, linked late receipt and rejection, no assertion acceptance"
    else "invalidation present, later receipt or rejection absent"
  | "G5cancel" =>
    if (latePair rs g).isSome then
      if (cancellation rs).isSome then "matched lock and atomic unlock/reopening/cancellation, linked late receipt and rejection; authorization and scope external"
      else "applied unlock and linked late receipt and rejection; typed pending-attempt cancellation absent"
    else "later receipt or rejection absent"
  | "G5finish" =>
    if (latePair rs g).isSome then "successful settlement and linked late receipt and rejection; typed factor completion absent"
    else "later receipt or rejection absent; typed factor completion absent"
  | "G5o" => "scalar ledger checks; typed charge and count interpretation, completion and policy application absent"
  | "G5p" => "scalar ledger checks; experiment law and coverage absent"
  | "G5free" | "G5last" => "scalar ledger checks; typed charge, count and policy interpretation external"
  | _ => Coverage.assessment11 g

end Replay12
