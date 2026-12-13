import replay12.Reader
import Statements.W510b

open Statements Statements.Joint Replay Replay12

namespace Replay510d

-- The fixed W5.10b input schedule supplies commands. Event and commit rows
-- are read only as observations to compare after advancing the Joint model.
def tagged (rs : Rows12) (tag : String) := rs.filter (·.tag == tag)
def containsTag (rs : Rows12) (tag : String) := rs.any (·.tag == tag)

def changeAction (op : String) := ["begin", "cancel", "finalize"].contains op

def getInput (w : Store) (op option : String) (m : Mechanism) (n run now : Nat) : Input :=
  let act := match op with
    | "reserve" => reserve
    | "open" | "replace" => finish
    | "decline" => decline
    | "close" => closeRun
    | "unlock" => unlock
    | "revoke" => revoke
    | "begin" => beginChange
    | "cancel" => cancelChange
    | "finalize" => install
    | "timeout" => timeout
    | "block" => block
    | "end" => terminate
    | _ => service
  let direct := ["private", "end"].contains op || (changeAction op && option == "update")
  let q := Transport.Example.req (if direct then .two else .one) n
  let ty := if op == "unknown" then 2 else if op == "wrong" then 1 else q.type.val
  let q := { q with iat := ⟨now⟩, type := ⟨ty⟩,
                     session := if direct then w.sid.map Prod.fst else none }
  { sample act n run with
    q := q, mech := m, update := option == "update",
    delta := now - w.now.val, expected := (work w m).generation,
    allow := op != "decline", replaceOrdinary := op == "replace",
    checks := op != "mismatch", installAuthority := op == "finalize",
    admin := if op == "unlock" then some (subj w m, w.count.interval, ⟨w.epoch⟩) else none,
    revoker := if op == "revoke" then some q.peer else none,
    changeKind := if option == "update" then .update else if option == "recover" then .recovery else .first,
    blockPermit := op == "block", aligned := true }

def whenTag (yes : Bool) (tag : String) := if yes then [tag] else []

-- Lower decisions to the full driver order, independently of Joint.events.
-- The driver also emits client activity, protection checks and commit facts.
def expectedTags (d : At) (send : Bool) (how : String) : List String :=
  let remote := !d.adminAction
  let accepted := remote && d.ok
  let delay := how == "delay"
  (if send then ["ClientSend", "PendingCreated", "Observation"] else []) ++
  whenTag remote "RequestReceived" ++
  whenTag (remote && !d.x.checks) "SuiteChecked" ++
  (if remote && d.x.checks then ["EnvelopeChecked", "SigVerified", "ModeChecked"] else []) ++
  whenTag d.replayCheck "ReplayRecorded" ++
  (if d.ending && d.old.isSome then ["SessionEnded", "Erase"] else []) ++
  (if d.release then ["AttemptReserved", "EvaluationReleased"] else []) ++
  whenTag (!d.opaqueSlot && d.issued) "ChallengeIssued" ++
  whenTag (d.opaqueSlot && d.success) "KE3Checked" ++
  whenTag (d.opaqueSlot && (d.success || d.closed || d.timedOut || (d.freed && d.pre.held.isSome)))
    "AttemptSettled" ++
  whenTag (!d.opaqueSlot && d.success) "AssertionAccepted" ++
  whenTag (!d.opaqueSlot && (d.closed || d.timedOut)) "ChallengeInvalidated" ++
  whenTag d.success "FactorCompleted" ++ whenTag d.admitted "SessionCreated" ++
  (if d.freed then ["AdminUnlock", "BudgetReopened"] else []) ++
  whenTag d.revoked "ClientRevoked" ++
  whenTag d.begun "ChangeStarted" ++ whenTag d.cancelled "ChangeClosed" ++
  whenTag d.installed "GenerationChange" ++
  whenTag (!d.slot.blocked && (work d.post d.x.mech).blocked) "Block" ++
  whenTag (d.release && d.post.short == 2 && !(work d.post d.x.mech).blocked) "Lock" ++
  (if d.served then ["Dispatch", "ServiceAccepted"] else []) ++
  whenTag (remote && !accepted) "Rejected" ++ ["TrustChecked"] ++
  (if accepted then ["ServerResponseSent", "Observation"] ++ whenTag delay "TrustChecked" ++
     ["ResponseReceived", if delay then "Rejected" else "ResponseAcceptedAndConsumed"] else [])

def operationTag (d : At) : String :=
  if d.issued then if d.opaqueSlot then "RESERVE" else "ISSUE"
  else if d.success then
    if d.admitted then (if d.opaqueSlot then "OPEN" else "F-OPEN")
    else (if d.opaqueSlot then "DECLINE" else "F-DECLINE")
  else if d.sessionTimedOut then "END"
  else if d.timedOut then if d.opaqueSlot then "CLOSE" else "F-EXPIRE"
  else if d.closed then
    if d.x.act == closeRun then if d.opaqueSlot then "CLOSE" else "F-CANCEL"
    else if d.opaqueSlot then "FAILED-KE3" else "FAIL"
  else if d.freed then "UNLOCK"
  else if d.revoked then "REVOKE"
  else if d.explicitBlock then "BLOCK"
  else if d.begun then "BEGIN"
  else if d.cancelled then "ABORT"
  else if d.installed then "INSTALL"
  else if d.served then if d.x.q.mode == .two then "PRIVATE" else "PUBLIC"
  else if d.ok && d.x.act == terminate then "END" else "NONE"

def changeLabel : ChangeKind → String
  | .first => "ENROL"
  | .update => "UPDATE"
  | .recovery => "RECOVER"

def outcomeLabel : Outcome → String
  | .success => "success"
  | .cancel => "cancel"
  | .expiry => "expiry"
  | .failure => "failure"
  | .other n => toString n

def slotLabel (s : Slot) : V := .n (if s.mechanism == .opq then 1 else 2)

def generationLabel (generation offset : Nat) : V :=
  if generation + offset == 0 then .z else .n (generation + offset)

/-- Shared native event shape and payload fields with matching names. Session
and reservation identifiers are lowered through the schedule allocations.
Abstract terms, evidence handles and the ACL2 commit stamp are separate. -/
def nativeEvent (runName sessionName : Nat → Nat) (generationOffset : Nat) :
    Event → Option (String × Fields)
  | .RequestReceived .. => some ("RequestReceived", [])
  | .ReplayRecorded _ _ _ n t now =>
      some ("ReplayRecorded", [("nonce", .n n.val), ("iat", .n t.val), ("now", .n now.val)])
  | .AttemptReserved charge _ _ => some ("AttemptReserved", [("charge", .n (runName charge.run.val))])
  | .EvaluationReleased charge _ => some ("EvaluationReleased", [("charge", .n (runName charge.run.val))])
  | .AttemptSettled charge outcome _ _ => some ("AttemptSettled",
      [("charge", .n (runName charge.run.val)), ("outcome", .s (outcomeLabel outcome))])
  | .FactorCompleted s r _ t => some ("FactorCompleted",
      [("subject", slotLabel s.slot), ("run", .n (runName r.val)), ("transcript", .n t.val)])
  | .ChallengeIssued s r c tok exp => some ("ChallengeIssued",
      [("subject", slotLabel s.slot), ("run", .n (runName r.val)), ("challenge", .n (runName c.val)),
       ("token", .n (runName tok.val)), ("expires", .n exp.val)])
  | .KE3Checked s r ok => some ("KE3Checked",
      [("subject", slotLabel s.slot), ("run", .n (runName r.val)), ("ok", .b ok)])
  | .AssertionAccepted _ s r ch _ _ _ up uv => some ("AssertionAccepted",
      [("subject", slotLabel s.slot), ("run", .n (runName r.val)),
       ("challenge", .n (runName ch.val)), ("up", .b up), ("uv", .b uv)])
  | .ChallengeInvalidated ch _ =>
      some ("ChallengeInvalidated", [("challenge", .n (runName ch.val))])
  | .AdminUnlock s l a => some ("AdminUnlock",
      [("subject", slotLabel s.slot), ("lock", .n (l.val + 1)), ("authorization", .n a.val)])
  | .BudgetReopened s _ _ _ => some ("BudgetReopened", [("subject", slotLabel s.slot)])
  | .ClientRevoked _ a => some ("ClientRevoked", [("authorization", .n a.val)])
  | .Erase _ o m k => some ("Erase", [("object", .n (sessionName o.val)),
      ("material", .n m.val), ("key", (k.map fun key => V.n (sessionName key.val)).getD .z)])
  | .SessionEnded sid _ t =>
      some ("SessionEnded", [("session", .n (sessionName sid.id)), ("now", .n t.val)])
  | .SessionCreated sid binding => some ("SessionCreated",
      [("session", .n (sessionName sid.id)), ("binding", .n (runName binding.run.val))])
  | .ServiceAccepted _ q _ now =>
      some ("ServiceAccepted", [("q", .n q.nonce.val), ("now", .n now.val)])
  | .Rejected .. => some ("Rejected", [])
  | .ChangeStarted _ s r k g authority => some ("ChangeStarted",
      [("slot", slotLabel s), ("run", .n r.val), ("operation", .s (changeLabel k)),
       ("expected", (g.map fun gen => generationLabel gen.val generationOffset).getD .z),
       ("hasAuthority", .b authority.isSome)])
  | .ChangeClosed _ s r k outcome => some ("ChangeClosed",
      [("slot", slotLabel s), ("run", .n r.val), ("operation", .s (changeLabel k)),
       ("outcome", .s (outcomeLabel outcome))])
  | .GenerationChange _ s r k g h record _ => some ("GenerationChange",
      [("slot", slotLabel s), ("run", .n r.val), ("operation", .s (changeLabel k)),
       ("old", (g.map fun gen => generationLabel gen.val generationOffset).getD .z),
       ("new", .n (h.val + generationOffset)), ("record", .n record.val)])
  | .Lock s l deadline => some ("Lock", [("subject", slotLabel s.slot),
      ("lock", .n (l.val + 1)), ("until", (deadline.map fun t => V.n t.val).getD .z)])
  | .LockExpired s l t => some ("LockExpired",
      [("subject", slotLabel s.slot), ("lock", .n (l.val + 1)), ("now", .n t.val)])
  | .Block s _ => some ("Block", [("subject", slotLabel s.slot)])
  | _ => none

def sharedTags :=
  ["RequestReceived", "ReplayRecorded", "AttemptReserved", "EvaluationReleased", "AttemptSettled",
   "FactorCompleted", "ChallengeIssued", "KE3Checked", "AssertionAccepted", "ChallengeInvalidated",
   "AdminUnlock", "BudgetReopened", "ClientRevoked", "Erase", "SessionEnded", "SessionCreated",
   "ServiceAccepted", "Rejected", "ChangeStarted", "ChangeClosed", "GenerationChange", "Lock",
   "LockExpired", "Block"]

def diff (name : String) (expected observed : V) : List String :=
  if expected == observed then [] else [name ++ "[lean=" ++ expected.json ++ ",acl2=" ++ observed.json ++ "]"]

def sequenceDiff (name : String) (expected observed : List String) : List String :=
  if expected == observed then [] else
    [name ++ "[lean=" ++ String.intercalate ">" expected ++ ",acl2=" ++ String.intercalate ">" observed ++ "]"]

def nativeDifferences (d : At) (rs : Rows12) (runName sessionName : Nat → Nat)
    (generationOffset : Nat) : List String :=
  let expected := d.events.filterMap fun item => nativeEvent runName sessionName generationOffset item.2
  let observed := rs.filter fun r => r.actor == "server" && sharedTags.contains r.tag
  let names := sequenceDiff "events" (expected.map Prod.fst) (observed.map (·.tag))
  names ++ expected.zipIdx.flatMap fun ((tag, fields), i) =>
    let occurrence := ((expected.take i).filter (·.1 == tag)).length
    match (tagged observed tag)[occurrence]? with
    | none => []
    | some row => fields.flatMap fun (k, v) =>
      let actual := if k == "hasAuthority" then V.b (row.arg "authority" != .z) else row.arg k
      diff (toString (i + 1) ++ "." ++ tag ++ "." ++ k) v actual

def commitFacts (d : At) (interval generationOffset : Nat) : Fields :=
  let slot := work d.post d.x.mech
  let counters := d.opaqueSlot && !d.revoked
  [("beforeGeneration", .n (d.slot.generation.val + generationOffset)),
   ("generation", .n (slot.generation.val + generationOffset)),
   ("sameRecord", .b (!d.installed)),
   ("busy", .b (d.opaqueSlot && slot.pending.isSome)), ("blocked", .b slot.blocked),
   ("interval", .n (if counters then interval else 0)),
   ("epoch", .n (if counters then d.post.epoch else 0)),
   ("charged", .n (if counters then d.post.count.charged else 0)),
   ("lifts", .n (if counters then d.post.count.h else 0)),
   ("short", .n (if counters then d.post.short else 0)), ("now", .n d.now.val)]

def decisionFacts (d : At) (rs : Rows12) : List String :=
  [("EvaluationReleased", d.release), ("SessionCreated", d.admitted),
   ("BudgetReopened", d.freed), ("ClientRevoked", d.revoked), ("GenerationChange", d.installed),
   ("Dispatch", d.served), ("ReplayRecorded", d.replayCheck), ("ServiceAccepted", d.served),
   ("ChangeStarted", d.begun), ("ChangeClosed", d.cancelled)].flatMap fun (tag, yes) =>
      diff tag (.b yes) (.b (containsTag rs tag))

def keepDifferences (i : Nat) (op : String) (details : List String) : List String :=
  if details.isEmpty then [] else
    [toString i ++ "-" ++ op ++ ":" ++ String.intercalate "~" details]

def replayJoint (key plan : String) (rs : Rows12) : Read String := do
  let mut stores : List (String × Store) := []
  let mut runs : List ((String × Mechanism × Nat) × Nat) := []
  let mut sessions : List ((String × Nat) × Nat) := []
  let mut held : Option (String × Input) := none
  let mut priorAdmin : Option Input := none
  let mut matched := 0
  let mut omitted := 0
  let mut scopes := 0
  let mut receiptDifferences := 0
  let mut intervals : List (String × Nat) := []
  let mut ordering : List String := []
  let mut details : List String := []
  let steps := if plan.isEmpty then [] else (plan.splitOn ";").map (·.splitOn ",")
  for cmd in steps.zipIdx 1 do
    let i := cmd.2
    let [who,factor,op,serial,opt,clock,how,_] := cmd.1 | throw "bad schedule"
    let some now := clock.toNat? | throw "bad time"
    let some ref := serial.toNat? | throw "bad reference"
    require (["home", "other", "sentinel"].contains who && ["opaque", "fido2"].contains factor &&
      ["reserve", "open", "replace", "decline", "close", "unlock", "revoke", "begin",
       "cancel", "finalize", "timeout", "block", "end", "public", "private", "wrong", "unknown",
       "mismatch", "transport"].contains op) "unknown schedule command"
    let m := if factor == "opaque" then Mechanism.opq else .fido
    -- First enrollment is the driver provision exception for this slot.
    let first (family : String) := steps.any fun step => match step with
      | [peer, kind, "begin", _, "enrol", _, _, _] => peer == who && kind == family
      | _ => false
    let initial : Store := {
      opq := { enrolled := !(first "opaque") }
      fido := { enrolled := !(first "fido2") } }
    let generationOffset := (work initial m).enrolled.toNat
    let w := (stores.lookup who).getD initial
    let c := if who == "other" then "c1" else "c0"
    let same := rs.filter (·.stamp == i)
    require (same.all (·.ctx == c)) "wrong scoped commit"
    if op == "transport" then
      require (!containsTag rs "ResponseReceived" && !containsTag rs "ResponseAcceptedAndConsumed"
        && rs.any (fun r => r.reason == .s "transport")) "transport consumption"
      omitted := omitted + 1
      continue
    let admin := ["unlock", "revoke", "block", "timeout"].contains op
    let send := !admin && !how.startsWith "deliver"
    let received := !admin && how != "hold"
    require ((tagged same "ClientSend").length == send.toNat &&
      (tagged same "PendingCreated").length == send.toNat) "send count"
    let receipts := tagged same "RequestReceived"
    let receiptDiff := diff "RequestReceived.count" (.n received.toNat) (.n receipts.length)
    if send then
      require ((tagged same "ClientSend").all (fun r => r.arg "q" == .n i)) "send allocation"
    if op == "reserve" then
      require ((runs.lookup (who,m,ref)).isNone) "reused run"
      runs := ((who,m,ref),i) :: runs
    let run := if changeAction op then ref else (runs.lookup (who,m,ref)).getD 0
    let fresh := getInput w op opt m i run now
    if how == "hold" then
      require (same.map (·.tag) == ["ClientSend", "PendingCreated", "Observation"]) "hold events"
      require held.isNone "second outstanding hold"
      held := some (who, fresh)
      continue
    let mut x := fresh
    if how.startsWith "deliver" then
      let some (owner, saved) := held | throw "missing pending request"
      require (owner == who && saved.act == fresh.act && saved.mech == m) "held command scope"
      x := { saved with delta := fresh.delta }
      held := none
    let n := x.q.nonce.val
    let some row := same.find? (fun r => r.arg "contract" == .s "joint") | throw "no commit"
    require ((same.filter fun r => r.arg "contract" == .s "joint").length == 1) "commit count"
    let replayed := tagged same "ReplayRecorded"
    if received && receipts.length == 1 then
      let some r := receipts.head? | throw "receipt"
      require ((tagged same "ServerResponseSent").length + ((tagged same "Rejected").filter
        (fun y => y.actor == "server")).length == 1) "terminal count"
      for y in same do
        if y.actor == "server" && y.arg "rx" != .z then
          require (y.arg "rx" == .n r.id && r.id < y.id) "receipt identity"
        if y.tag == "ServiceAccepted" then
          require (y.arg "q" == .n n && replayed.any (fun z => z.id < y.id && z.arg "nonce" == .n n))
            "acceptance without its replay insertion"
          for name in ["EnvelopeChecked", "SigVerified", "ModeChecked"] do
            require (same.any (fun z => z.tag == name && z.id < y.id && z.arg "ok" == .b true))
              "missing protection check"
      let answered := containsTag same "ServerResponseSent"
      let consumed := tagged same "ResponseAcceptedAndConsumed"
      require (answered == containsTag same "ResponseReceived" &&
        containsTag same "Dispatch" == containsTag same "ServiceAccepted") "answer pairing"
      require (consumed.length == (answered && how != "delay").toNat &&
        consumed.all (fun z => z.arg "entry" == .n n && z.arg "a" == .n n &&
          z.f "class" == .s (if how.endsWith "error" then "ERROR" else "SUCCESS"))) "consumption"
      if how == "delay" then
        let some timed := same.find? (fun y => y.reason == .s "timeout") | throw "timeout"
        require (timed.f "now" == timed.f "expires" && same.any
          (fun y => y.tag == "ResponseReceived" && timed.id < y.id)) "delivery before timeout"
    if how == "save-admin" then priorAdmin := some (getInput w "unlock" "nil" .opq i 0 now)
    if how == "saved-admin" then
      let some saved := priorAdmin | throw "missing saved admin command"
      x := { saved with delta := fresh.delta }
      priorAdmin := none
    let d : At := ⟨w,x,i⟩
    let mut delta := receiptDiff ++ diff "prefixInvariant" (.b true) (row.arg "ok") ++
      diff "otherStable" (.b true) (row.f "otherStable")
    if admin then
      let trust := d.events.countP fun a => match a.2 with | .TrustChecked .. => true | _ => false
      delta := delta ++ (if trust == 1 then [] else ["Joint.TrustChecked.count[lean=" ++ toString trust ++ "]"])
      let receipt := d.events.any fun a => match a.2 with | .RequestReceived .. => true | _ => false
      if receipt || !receiptDiff.isEmpty then receiptDifferences := receiptDifferences + 1
    if d.admitted then
      require ((sessions.lookup (who,ref)).isNone) "reused session"
      sessions := ((who,ref),i) :: sessions
      let created := (tagged same "SessionCreated").headD default
      delta := delta ++ diff "SessionCreated.session" (.n ref) (created.arg "session")
    for y in tagged same "EnvelopeChecked" do
      let sessionRef := (d.x.q.session.map fun sid =>
        ((sessions.find? fun entry => entry.1.1 == who && entry.2 == sid.id).map
          fun entry => V.n entry.1.2).getD .z).getD .z
      delta := delta ++ diff "EnvelopeChecked.session" sessionRef (y.arg "session")
      if let .n sid := y.arg "session" then
        let observed := sessions.lookup (who,sid)
        if observed == (w.sid.map (·.1.id)) && observed.isSome then scopes := scopes + 1
        else delta := delta ++ ["EnvelopeChecked.sessionScope[acl2=" ++ toString sid ++ "]"]
    for y in tagged same "SessionCreated" do
      let exp := (d.post.sid.map fun (_,b) => V.n b.expires.val).getD .z
      delta := delta ++ diff "SessionCreated.expires" exp (y.f "expires")
    -- ACL2 uses an ordinal within the generation, Joint a reset commit.
    let interval := if d.installed && d.opaqueSlot then 0
      else (intervals.lookup who).getD 0 + d.rotate.toNat
    intervals := (who,interval) :: intervals
    let runName (k : Nat) :=
      ((runs.find? fun entry => entry.1.1 == who && entry.1.2.1 == m && entry.2 == k).map
        fun entry => entry.1.2.2).getD 0
    let sessionName (k : Nat) :=
      ((sessions.find? fun entry => entry.1.1 == who && entry.2 == k).map fun entry => entry.1.2).getD 0
    let native := nativeDifferences d same runName sessionName generationOffset
    ordering := ordering ++ keepDifferences i op native
    let facts := commitFacts d interval generationOffset
    delta := delta ++ decisionFacts d same ++ sequenceDiff "driver" (expectedTags d send how) (same.map (·.tag)) ++
      diff "operation" (.s (operationTag d)) (row.f "operation") ++
      (facts.flatMap fun (name, value) => diff name value (row.f name))
    for event in same do
      if event.id != row.id && event.f "generation" != .z then
        delta := delta ++ (facts.flatMap fun (name, value) => diff (event.tag ++ "." ++ name) value (event.f name))
    if delta.isEmpty then matched := matched + 1
    details := details ++ keepDifferences i op delta
    stores := (who,d.post) :: stores
  require (rs.all (fun r => key == "G4transport/one" || plan.isEmpty ||
    (r.stamp > 0 && r.stamp ≤ steps.length))) "extra step"
  require held.isNone "unsettled held send"
  let handles := erase12 rs
  require (handles == (List.range handles.length).map (· + 1)) "publication order or alias"
  return String.intercalate "|" [key,toString rs.length,toString matched,toString receiptDifferences,
    toString omitted,toString scopes,String.intercalate ";" ordering,String.intercalate ";" details]

end Replay510d

def main (args : List String) : IO Unit := do
  let [dir] := args | throw (IO.userError "trace directory required")
  let mut keys : List String := []
  let mut count := 0
  IO.println "key|events|matched|local_receipt_difference|unmodeled|session_refs|native_sequence_gaps|differences"
  for line in (← IO.FS.readFile "replay510/inputs.psv").splitOn "\n" do
    if line.isEmpty then continue
    let [key, variant, plan] := line.splitOn "|" | throw (IO.userError "bad input")
    if keys.contains key then throw (IO.userError "duplicate")
    keys := key :: keys
    if variant != "joint" then continue
    let bytes ← IO.FS.readFile (dir ++ "/" ++ key.replace "/" "_" ++ ".jsonl")
    let result := do
      let rs ← read12 key bytes
      require (String.join (tokens12 key rs).flatten == bytes) "round trip"
      Replay510d.replayJoint key plan rs
    match result with
    | .error msg => throw (IO.userError (key ++ " " ++ msg))
    | .ok summary => IO.println summary
    count := count + 1
  unless keys.length == 178 && count == 173 do throw (IO.userError "inventory")
