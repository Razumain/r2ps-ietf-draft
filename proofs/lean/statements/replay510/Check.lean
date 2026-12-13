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

def replayJoint (key plan : String) (rs : Rows12) : Read String := do
  let mut stores : List (String × Store) := []
  let mut runs : List ((String × Nat) × Nat) := []
  let mut sessions : List ((String × Nat) × Nat) := []
  let mut held := 0
  let mut priorAdmin : Option (Subject × Interval × LockId) := none
  let mut matched := 0
  let mut localOnly := 0
  let mut omitted := 0
  let mut scopes := 0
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
        require ((tagged same "ServiceAccepted").length + ((tagged same "Rejected").filter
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
          answered == containsTag same "ServiceAccepted") "answer pairing"
        require (consumed.length == (answered && how != "delay").toNat &&
          consumed.all (fun z => z.arg "entry" == .n n && z.arg "a" == .n n &&
            z.f "class" == .s (if how.endsWith "error" then "ERROR" else "SUCCESS"))) "consumption"
        if how == "delay" then
          let some timeout := same.find? (fun y => y.reason == .s "timeout") | throw "timeout"
          require (timeout.f "now" == timeout.f "expires" && same.any
            (fun y => y.tag == "ResponseReceived" && timeout.id < y.id)) "delivery before timeout"
      if ["begin","cancel","timeout","block"].contains op then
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
        require (d.events.any (fun a => a.1 == 0) && !containsTag same "RequestReceived")
          "local projection changed"
        localOnly := localOnly + 1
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
      let agree := d.release == containsTag same "EvaluationReleased" &&
        d.admitted == containsTag same "SessionCreated" && d.freed == containsTag same "BudgetReopened" &&
        d.revoked == containsTag same "ClientRevoked" && d.installed == containsTag same "GenerationChange" &&
        d.served == containsTag same "Dispatch" && d.replayCheck == !replayed.isEmpty &&
        (!received || d.ok == containsTag same "ServiceAccepted") &&
        (m != .opq || d.revoked || (row.f "charged" == .n d.post.count.charged &&
          row.f "lifts" == .n d.post.count.h && row.f "short" == .n d.post.short))
      if agree then matched := matched + 1 else details := (toString i ++ "-" ++ op) :: details
      stores := (who,d.post) :: stores
  require (held == 0) "unsettled held send"
  let handles := erase12 rs
  require (handles == (List.range handles.length).map (· + 1)) "publication order or alias"
  return String.intercalate "|" [key,toString rs.length,toString matched,toString localOnly,
    toString omitted,toString scopes,String.intercalate "," details.reverse]

def main (args : List String) : IO Unit := do
  let [dir] := args | throw (IO.userError "trace directory required")
  let mut keys : List String := []
  let mut count := 0
  IO.println "key|events|matched|local_receipt_difference|unmodeled|session_refs|differences"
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
