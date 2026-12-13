import replay12.Reader
import Statements.W510b

open Statements Statements.Joint Replay Replay12

/- The .psv contains the same operation schedule as the ACL2 driver. Never
use a projected verdict or a projected check result to select an action. -/

def containsTag (rs : Rows12) (s : String) := rs.any (·.tag == s)

def tagged (rs : Rows12) (s : String) := rs.filter (·.tag == s)

def getInput (w : Store) (op option : String) (m : Mechanism) (i n run now : Nat) : Input :=
  let act := match op with
    | "reserve" => reserve
    | "open" | "replace" => finish
    | "decline" => decline
    | "close" => closeRun
    | "unlock" => unlock
    | "revoke" => revoke
    | "finalize" => install
    | "end" => terminate
    | _ => service
  let direct := ["private","end"].contains op || (op == "finalize" && option == "update")
  let q := Transport.Example.req (if direct then .two else .one) n
  let ty := if op == "unknown" then 2 else if op == "wrong" then 1 else q.type.val
  let q := { q with iat := ⟨now⟩, type := ⟨ty⟩,
                     session := if direct then w.sid.map Prod.fst else none }
  { sample act i run with
    q := q, mech := m, update := option == "update",
    delta := now - w.now.val, expected := (work w m).generation,
    allow := op != "decline", replaceOrdinary := op == "replace",
    checks := op != "mismatch", installAuthority := op == "finalize",
    admin := if op == "unlock" then (W510b.liftAt w i).admin else none,
    revoker := if op == "revoke" then some q.peer else none }

def whenTag (yes : Bool) (tag : String) := if yes then [tag] else []

-- Independent lowering from Joint decisions into the order of the 1.2
-- driver. Include private checks, unsuccessful decisions and client events.
def expectedTags (d : At) (send : Bool) (how : String) : List String :=
  let remote := !d.adminAction
  let accepted := remote && d.ok
  let delay := how == "delay"
  (if send then ["ClientSend","PendingCreated","Observation"] else []) ++
  whenTag remote "RequestReceived" ++
  whenTag (remote && !d.x.checks) "SuiteChecked" ++
  (if remote && d.x.checks then ["EnvelopeChecked","SigVerified","ModeChecked"] else []) ++
  whenTag d.replayCheck "ReplayRecorded" ++
  (if d.ending && d.old.isSome then ["SessionEnded","Erase"] else []) ++
  (if d.release then ["AttemptReserved","EvaluationReleased"] else []) ++
  whenTag (!d.opaqueSlot && d.issued) "ChallengeIssued" ++
  whenTag (d.opaqueSlot && d.success) "KE3Checked" ++
  whenTag (d.opaqueSlot && (d.success || d.closed || (d.freed && d.pre.held.isSome))) "AttemptSettled" ++
  whenTag (!d.opaqueSlot && d.success) "AssertionAccepted" ++
  whenTag d.success "FactorCompleted" ++ whenTag d.admitted "SessionCreated" ++
  (if d.freed then ["AdminUnlock","BudgetReopened"] else []) ++
  whenTag d.revoked "ClientRevoked" ++ whenTag d.installed "GenerationChange" ++
  whenTag d.blocked "Block" ++ whenTag (d.release && d.post.short == 2) "Lock" ++
  (if d.served then ["Dispatch","ServiceAccepted"] else []) ++
  whenTag (remote && !accepted) "Rejected" ++ ["TrustChecked"] ++
  (if accepted then ["ServerResponseSent","Observation"] ++ whenTag delay "TrustChecked" ++
     ["ResponseReceived",if delay then "Rejected" else "ResponseAcceptedAndConsumed"] else [])

def operationTag (d : At) : String :=
  if d.issued then if d.opaqueSlot then "RESERVE" else "ISSUE"
  else if d.success then
    if d.admitted then (if d.opaqueSlot then "OPEN" else "F-OPEN")
    else (if d.opaqueSlot then "DECLINE" else "F-DECLINE")
  else if d.closed then "CLOSE"
  else if d.freed then "UNLOCK"
  else if d.revoked then "REVOKE"
  else if d.installed then "INSTALL"
  else if d.served then if d.x.q.mode == .two then "PRIVATE" else "PUBLIC"
  else if d.ok then "END" else "NONE"

-- Compare the native Joint event order separately. Only shared event
-- constructors enter this projection. No sorting or set conversion.
def commonEvent : Event → Option String
  | .RequestReceived .. => some "RequestReceived"
  | .ReplayRecorded .. => some "ReplayRecorded"
  | .AttemptReserved .. => some "AttemptReserved"
  | .EvaluationReleased .. => some "EvaluationReleased"
  | .AttemptSettled .. => some "AttemptSettled"
  | .FactorCompleted .. => some "FactorCompleted"
  | .ChallengeIssued .. => some "ChallengeIssued"
  | .AssertionAccepted .. => some "AssertionAccepted"
  | .ChallengeInvalidated .. => some "ChallengeInvalidated"
  | .AdminUnlock .. => some "AdminUnlock"
  | .BudgetReopened .. => some "BudgetReopened"
  | .ClientRevoked .. => some "ClientRevoked"
  | .Erase .. => some "Erase"
  | .SessionEnded .. => some "SessionEnded"
  | .SessionCreated .. => some "SessionCreated"
  | .ServiceAccepted .. => some "ServiceAccepted"
  | .Rejected .. => some "Rejected"
  | _ => none

def sharedSequence (d : At) (rs : Rows12) : Bool :=
  let native := d.events.filterMap fun item => commonEvent item.2
  let observed := (rs.filter fun r => r.actor == "server" &&
    ["RequestReceived","ReplayRecorded","AttemptReserved","EvaluationReleased",
     "AttemptSettled","FactorCompleted","ChallengeIssued","AssertionAccepted",
     "ChallengeInvalidated","AdminUnlock","BudgetReopened","ClientRevoked",
     "Erase","SessionEnded","SessionCreated","ServiceAccepted","Rejected"].contains r.tag).map (·.tag)
  native == observed

def replayJoint (key plan : String) (rs : Rows12) : Read String := do
  let mut stores : List (String × Store) := []
  let mut runs : List ((String × Nat) × Nat) := []
  let mut sessions : List ((String × Nat) × Nat) := []
  let mut held := 0
  let mut priorAdmin : Option (Subject × Interval × LockId) := none
  let mut matched := 0
  let mut omitted := 0
  let mut scopes := 0
  let mut continuous := true
  let mut intervals : List (String × Nat) := []
  let mut ordering : List String := []
  let mut details : List String := []
  if !plan.isEmpty then
    for cmd in (plan.splitOn ";").zipIdx 1 do
      let i := cmd.2
      let [who,factor,op,serial,opt,clock,how,_] := cmd.1.splitOn "," | throw "bad schedule"
      let some now := clock.toNat? | throw "bad time"
      let some ref := serial.toNat? | throw "bad reference"
      let m := if factor == "opaque" then Mechanism.opq else .fido
      let w := (stores.lookup who).getD {}
      let c := if who == "other" then "c1" else "c0"
      let same := rs.filter (·.stamp == i)
      require (same.all (·.ctx == c)) "wrong scoped commit"
      if !continuous then
        omitted := omitted + 1
        continue
      if op == "transport" then
        require (!containsTag rs "ResponseReceived" && !containsTag rs "ResponseAcceptedAndConsumed"
          && rs.any (fun r => r.reason == .s "transport")) "transport consumption"
        omitted := omitted + 1
        continue
      let admin := ["unlock","revoke","block","timeout"].contains op
      let send := !admin && !how.startsWith "deliver"
      let received := !admin && how != "hold"
      require ((tagged same "ClientSend").length == send.toNat &&
        (tagged same "PendingCreated").length == send.toNat &&
        (tagged same "RequestReceived").length == received.toNat) "send or receipt count"
      if send then
        require ((tagged same "ClientSend").all (fun r => r.arg "q" == .n i)) "send allocation"
      if how == "hold" then
        require (same.map (·.tag) == ["ClientSend","PendingCreated","Observation"]) "hold events"
        require (held == 0) "second outstanding hold"
        held := i
        continue
      let n := if how.startsWith "deliver" then held else i
      if how.startsWith "deliver" then
        require (n > 0) "missing pending request"
        held := 0
      let some row := same.find? (fun r => r.arg "contract" == .s "joint") | throw "no commit"
      require (row.arg "ok" == .b true && row.f "otherStable" == .b true) "prefix invariant"
      let replayed := tagged same "ReplayRecorded"
      if received then
        let some r := (tagged same "RequestReceived").head? | throw "receipt"
        require ((tagged same "ServerResponseSent").length + ((tagged same "Rejected").filter
          (fun y => y.actor == "server")).length == 1) "terminal count"
        for y in same do
          if y.actor == "server" && y.arg "rx" != .z then
            require (y.arg "rx" == .n r.id && r.id < y.id) "receipt identity"
          if y.tag == "ServiceAccepted" then
            require (y.arg "q" == .n n && replayed.any (fun z => z.id < y.id && z.arg "nonce" == .n n))
              "acceptance without its replay insertion"
            for name in ["EnvelopeChecked","SigVerified","ModeChecked"] do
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
          let some timeout := same.find? (fun y => y.reason == .s "timeout") | throw "timeout"
          require (timeout.f "now" == timeout.f "expires" && same.any
            (fun y => y.tag == "ResponseReceived" && timeout.id < y.id)) "delivery before timeout"
      -- Stop at the first unsupported edit. No later comparison can
      -- start from the stale pre-state, even after a context switch.
      if ["begin","cancel","timeout","block"].contains op then
        continuous := false
        omitted := omitted + 1
        continue
      if op == "reserve" then
        require ((runs.lookup (who,ref)).isNone) "reused run"
        runs := ((who,ref), i) :: runs
      let run := (runs.lookup (who,ref)).getD 0
      let x := getInput w op opt m i n run now
      if how == "save-admin" then priorAdmin := (W510b.liftAt w i).admin
      let x := if how == "saved-admin" then { x with admin := priorAdmin } else x
      let d : At := ⟨w,x,i⟩
      if admin then
        require (d.events.any (fun a => match a.2 with | .TrustChecked .. => true | _ => false)
          && !containsTag same "RequestReceived") "local authority projection"
      if d.admitted then
        require ((sessions.lookup (who,ref)).isNone) "reused session"
        sessions := ((who,ref),i) :: sessions
        require (same.any (fun r => r.tag == "SessionCreated" && r.arg "session" == .n ref))
          "session allocation"
      for y in tagged same "EnvelopeChecked" do
        if let .n sid := y.arg "session" then
          require (sessions.lookup (who,sid) == (w.sid.map (·.1.id)) &&
            (sessions.lookup (who,sid)).isSome) "session reference"
          scopes := scopes + 1
      let slot := work d.post m
      -- ACL2 provisioned generation 1 corresponds to Joint's initial 0.
      -- ACL2 names an interval by its ordinal, Joint by its reset commit.
      let interval := (intervals.lookup who).getD 0 + d.rotate.toNat
      intervals := (who,interval) :: intervals
      let counters := d.opaqueSlot && !d.revoked
      if !sharedSequence d same then ordering := toString i :: ordering
      let agree := d.release == containsTag same "EvaluationReleased" &&
        d.admitted == containsTag same "SessionCreated" && d.freed == containsTag same "BudgetReopened" &&
        d.revoked == containsTag same "ClientRevoked" && d.installed == containsTag same "GenerationChange" &&
        d.served == containsTag same "Dispatch" && d.replayCheck == !replayed.isEmpty &&
        d.served == containsTag same "ServiceAccepted" &&
        (same.map (·.tag)) == expectedTags d send how &&
        row.f "operation" == .s (operationTag d) &&
        row.f "beforeGeneration" == .n (d.slot.generation.val + 1) &&
        row.f "generation" == .n (slot.generation.val + 1) &&
        row.f "sameRecord" == .b (!d.installed) &&
        row.f "busy" == .b (d.opaqueSlot && slot.pending.isSome) &&
        row.f "blocked" == .b slot.blocked &&
        row.f "interval" == .n (if counters then interval else 0) &&
        row.f "epoch" == .n (if counters then d.post.epoch else 0) &&
        row.f "charged" == .n (if counters then d.post.count.charged else 0) &&
        row.f "lifts" == .n (if counters then d.post.count.h else 0) &&
        row.f "short" == .n (if counters then d.post.short else 0)
      if agree then matched := matched + 1 else
        details := (toString i ++ "-" ++ op) :: details
        continuous := false
      stores := (who,d.post) :: stores
  require (rs.all (fun r => key == "G4transport/one" || plan.isEmpty || (r.stamp > 0 && r.stamp ≤ (plan.splitOn ";").length))) "extra step"
  require (!continuous || held == 0) "unsettled held send"
  let handles := erase12 rs
  require (handles == (List.range handles.length).map (· + 1)) "publication order or alias"
  return String.intercalate "|" [key,toString rs.length,toString matched,"0",
    toString omitted,toString scopes,String.intercalate "," ordering.reverse,String.intercalate "," details.reverse]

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
      replayJoint key plan rs
    match result with
    | .error msg => throw (IO.userError (key ++ " " ++ msg))
    | .ok summary => IO.println summary
    count := count + 1
  unless keys.length == 178 && count == 173 do throw (IO.userError "inventory")
