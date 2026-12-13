import Statements.Base

/-! W1.7 inventory at e96dcb9, lines 1250–1365. Step names denote actions,
    not event constructors. References here check types and arities only.
    No expected verdict is used to produce a protocol execution. -/
namespace Statements.Inventory

inductive Axis where
  | N | O | A | F | T | D | B | C | K | S | U
  deriving Repr, DecidableEq

def choices : Axis → List String
  | .N => ["one"]
  | .O => ["opq"]
  | .A => ["platform","managed"]
  | .F => ["opq","platform","managed"]
  | .T => ["one","opq","platform","managed"]
  | .D => ["request","response"]
  | .B => ["left","right"]
  | .C => ["success","error"]
  | .K => ["first","update","recovery"]
  | .S => ["independent","charged","refused"]
  | .U => ["s384","mixed"]

inductive Step where
  | OPEN | PAIR | ONE | EFFECT | PUBLIC | UNKNOWN | WRONGMODE | START | FLOW | SELECT | FOLLOW | ERROR | ERASE | LATE1 | END | LATE2 | DISPLACE | REVOKE | REPLY | UPDATE | TRANSPORT | DELAY | ACCOUNT | FREE | ADMIN | AUTO | BLOCK | LASTOK | CANCELFIRST | FINISHFIRST | DOWN | OTHER | TOKEN | EXPIRE | SNAPSHOT | DEVICEVIEW | ENROL | RECOVER | ABANDON | DUAL | CHANGE | MISMATCH
  deriving Repr, DecidableEq

structure Plan where
  name : String
  axes : List Axis
  steps : List Step
  antecedent : String
  check : String
  deriving Repr

def plans : List Plan := [
  ⟨"G1a", [.F], [.OPEN, .PAIR], "two-accepts", "distinct-sends"⟩,
  ⟨"G1b", [.F], [.OPEN, .ONE], "accepted", "live-factor"⟩,
  ⟨"G1effect", [.O], [.OPEN, .ONE, .EFFECT], "external-commit", "one-effect"⟩,
  ⟨"G2one", [.N], [.PUBLIC], "dispatch", "mode-1"⟩,
  ⟨"G2two", [.F], [.OPEN, .ONE], "dispatch", "mode-2"⟩,
  ⟨"G2unknown", [.N], [.UNKNOWN], "receipt", "no-dispatch"⟩,
  ⟨"G2forbidden", [.N], [.WRONGMODE], "receipt", "no-dispatch"⟩,
  ⟨"G3key", [.F], [.OPEN, .ONE], "matched", "secret-session"⟩,
  ⟨"G3cek", [.T, .D], [.START, .FLOW], "protected", "secret-cek"⟩,
  ⟨"G3term", [.T, .D], [.START, .FLOW], "protected", "secret-data"⟩,
  ⟨"G3p", [.T, .D, .B], [.START, .SELECT, .FLOW, .FOLLOW], "challenge-sent", "paired-view"⟩,
  ⟨"G3err", [.T, .B], [.START, .SELECT, .ERROR, .FOLLOW], "challenge-sent", "paired-error"⟩,
  ⟨"G3later1", [.N, .D], [.START, .FLOW, .ERASE, .LATE1], "erased", "secret-data"⟩,
  ⟨"G3later2", [.F, .D], [.START, .FLOW, .END, .ERASE, .LATE2], "erased", "secret-data"⟩,
  ⟨"G3policy", [.O, .B], [.OPEN, .SELECT, .ONE, .DISPLACE, .ERASE], "displaced", "terminal-view"⟩,
  ⟨"G3revoke", [.O, .B], [.OPEN, .SELECT, .ONE, .REVOKE, .ERASE], "revoked", "terminal-view"⟩,
  ⟨"G4a", [.T, .C], [.START, .REPLY], "response-accepted", "one-entry"⟩,
  ⟨"G4b", [.T, .C], [.START, .REPLY], "response-accepted", "server-origin"⟩,
  ⟨"G4update", [.F], [.UPDATE], "final-response", "one-entry"⟩,
  ⟨"G4transport", [.N], [.TRANSPORT], "transport-error", "no-accept"⟩,
  ⟨"G4expired", [.T], [.START, .DELAY], "expired-pending", "no-accept"⟩,
  ⟨"G5o", [.O], [.ACCOUNT], "charged", "all-prefixes"⟩,
  ⟨"G5p", [.O], [.ACCOUNT], "intervals", "mass-input"⟩,
  ⟨"G5free", [.O], [.FREE], "closed", "budget-stable"⟩,
  ⟨"G5unlock", [.O], [.ADMIN], "reopened", "one-lift"⟩,
  ⟨"G5auto", [.O], [.AUTO], "reopened", "one-lift"⟩,
  ⟨"G5block", [.O], [.BLOCK], "blocked", "final-closed"⟩,
  ⟨"G5last", [.O], [.LASTOK], "at-limit", "reset-once"⟩,
  ⟨"G5cancel", [.O], [.CANCELFIRST], "pending-limit", "cancelled"⟩,
  ⟨"G5finish", [.O], [.FINISHFIRST], "pending-limit", "reset-once"⟩,
  ⟨"G5down", [.O], [.DOWN], "reopen-request", "limit-preserved"⟩,
  ⟨"G5other", [.O, .S], [.OTHER], "registration-decision", "key-scope"⟩,
  ⟨"G5f", [.A], [.OPEN, .ONE], "assertion", "local-bound"⟩,
  ⟨"G5token", [.A], [.TOKEN], "scoped-authorization", "token-scope"⟩,
  ⟨"G5expired", [.A], [.EXPIRE], "expired", "terminal-challenge"⟩,
  ⟨"G6a", [.O], [.SNAPSHOT], "passive-disclosure", "device-scope"⟩,
  ⟨"G6b", [.O], [.DEVICEVIEW], "passive-disclosure", "device-bound-input"⟩,
  ⟨"G7first", [.F], [.ENROL], "first-commit", "install"⟩,
  ⟨"G7update", [.F], [.UPDATE], "update-commit", "replace"⟩,
  ⟨"G7recover", [.F], [.RECOVER], "recovery-commit", "replace"⟩,
  ⟨"G7fail", [.F, .K], [.ABANDON], "no-commit", "unchanged"⟩,
  ⟨"G7unlock", [.O], [.ADMIN], "reopened", "same-generation"⟩,
  ⟨"G7revoke", [.F], [.OPEN, .REVOKE], "revoked", "registration-ended"⟩,
  ⟨"G7displace", [.F], [.OPEN, .DISPLACE], "displaced", "same-generation"⟩,
  ⟨"G8a", [.T, .C], [.DUAL], "paired-contexts", "scoped-lookups"⟩,
  ⟨"G8b", [.F], [.DUAL, .CHANGE], "update-commit", "other-unchanged"⟩,
  ⟨"G8revoke", [.F], [.DUAL, .REVOKE], "revoked", "other-unchanged"⟩,
  ⟨"G8displace", [.F], [.DUAL, .DISPLACE], "displaced", "other-unchanged"⟩,
  ⟨"G9envelope", [.T, .C, .U], [.START, .REPLY], "response-accepted", "role-map"⟩,
  ⟨"G9factor", [.F, .U], [.ENROL, .OPEN, .ONE], "accepted", "role-map"⟩,
  ⟨"G9reject", [.N], [.MISMATCH], "receipt", "no-dispatch"⟩]

def product : List Axis → List (List String)
  | [] => [[]]
  | x :: xs => (choices x).flatMap fun y => (product xs).map (y :: ·)

structure Case where
  plan : Plan
  values : List String
  deriving Repr

def Case.key (c : Case) := String.intercalate "/" (c.plan.name :: c.values)
def cases : List Case := plans.flatMap fun p => (product p.axes).map (Case.mk p)

/-- Each constructor is applied at its exact arity. These are type probes
    only. Neither data values nor referenced occurrences are run witnesses. -/
inductive Ref where
  | ConfigBound | TrustChecked | ClientSend | RequestReceived | ServerResponseSent | ResponseReceived | EnvelopeChecked | SigVerified | SuiteChecked | ModeChecked | ReplayRecorded | ServiceAccepted | Dispatch | Rejected | Effect | PendingCreated | ResponseAcceptedAndConsumed | RegistrationChallenge | RegistrationVerified | RunOpened | FactorCompleted | SessionCreated | SessionEnded | PolicyApplied | AttemptReserved | EvaluationReleased | IndependentEvaluation | KE3Checked | AttemptSettled | BudgetReopened | ChallengeIssued | ChallengeInvalidated | LocalUV | TokenAuthorized | AssertionIssued | AssertionAccepted | OobAuthorized | ChangeClosed | ChangeStarted | GenerationChange | Lock | AdminUnlock | LockExpired | Block | ClientRevoked | LongTermExposure | ExtractDevice | SignAccess | UVOp | DepwdOp | LeakFactor | DBLeak | ServerControl | RevealSession | OobCompromise | AdminCompromise | ClientControl | TrustLoss | Erase | TestSelected | TestBound | Observation
  deriving Repr, DecidableEq

def probe : Ref → Event
  | .ConfigBound => .ConfigBound default default default default default default
  | .TrustChecked => .TrustChecked default default default default default
  | .ClientSend => .ClientSend default default default
  | .RequestReceived => .RequestReceived default default default
  | .ServerResponseSent => .ServerResponseSent default default default default
  | .ResponseReceived => .ResponseReceived default default default
  | .EnvelopeChecked => .EnvelopeChecked default default default default default default default
  | .SigVerified => .SigVerified default default default default default default
  | .SuiteChecked => .SuiteChecked default default default default default default
  | .ModeChecked => .ModeChecked default default default default default default default
  | .ReplayRecorded => .ReplayRecorded default default default default default default
  | .ServiceAccepted => .ServiceAccepted default default default default
  | .Dispatch => .Dispatch default default default
  | .Rejected => .Rejected default default default
  | .Effect => .Effect default default default
  | .PendingCreated => .PendingCreated default
  | .ResponseAcceptedAndConsumed => .ResponseAcceptedAndConsumed default default default default
  | .RegistrationChallenge => .RegistrationChallenge default default default default default
  | .RegistrationVerified => .RegistrationVerified default default default default default default default
  | .RunOpened => .RunOpened default default default default default
  | .FactorCompleted => .FactorCompleted default default default default
  | .SessionCreated => .SessionCreated default default
  | .SessionEnded => .SessionEnded default default default
  | .PolicyApplied => .PolicyApplied default default default default default
  | .AttemptReserved => .AttemptReserved default default default
  | .EvaluationReleased => .EvaluationReleased default default
  | .IndependentEvaluation => .IndependentEvaluation default default default default
  | .KE3Checked => .KE3Checked default default default
  | .AttemptSettled => .AttemptSettled default default default default
  | .BudgetReopened => .BudgetReopened default default default default
  | .ChallengeIssued => .ChallengeIssued default default default default default
  | .ChallengeInvalidated => .ChallengeInvalidated default default
  | .LocalUV => .LocalUV default default default default default
  | .TokenAuthorized => .TokenAuthorized default default default default
  | .AssertionIssued => .AssertionIssued default default default default default default
  | .AssertionAccepted => .AssertionAccepted default default default default default default default default default
  | .OobAuthorized => .OobAuthorized default default default default default default
  | .ChangeClosed => .ChangeClosed default default default default default
  | .ChangeStarted => .ChangeStarted default default default default default default
  | .GenerationChange => .GenerationChange default default default default default default default default
  | .Lock => .Lock default default default
  | .AdminUnlock => .AdminUnlock default default default
  | .LockExpired => .LockExpired default default default
  | .Block => .Block default default
  | .ClientRevoked => .ClientRevoked default default
  | .LongTermExposure => .LongTermExposure default default default default
  | .ExtractDevice => .ExtractDevice default default
  | .SignAccess => .SignAccess default default default default
  | .UVOp => .UVOp default default default default
  | .DepwdOp => .DepwdOp default default default default
  | .LeakFactor => .LeakFactor default default
  | .DBLeak => .DBLeak default default
  | .ServerControl => .ServerControl default default
  | .RevealSession => .RevealSession default default default
  | .OobCompromise => .OobCompromise default default
  | .AdminCompromise => .AdminCompromise default default default
  | .ClientControl => .ClientControl default default
  | .TrustLoss => .TrustLoss default default default
  | .Erase => .Erase default default default default
  | .TestSelected => .TestSelected default default default default default default default default default
  | .TestBound => .TestBound default default
  | .Observation => .Observation default default default

def signature : Event → Ref × Nat
  | .ConfigBound _ _ _ _ _ _ => (.ConfigBound, 6)
  | .TrustChecked _ _ _ _ _ => (.TrustChecked, 5)
  | .ClientSend _ _ _ => (.ClientSend, 3)
  | .RequestReceived _ _ _ => (.RequestReceived, 3)
  | .ServerResponseSent _ _ _ _ => (.ServerResponseSent, 4)
  | .ResponseReceived _ _ _ => (.ResponseReceived, 3)
  | .EnvelopeChecked _ _ _ _ _ _ _ => (.EnvelopeChecked, 7)
  | .SigVerified _ _ _ _ _ _ => (.SigVerified, 6)
  | .SuiteChecked _ _ _ _ _ _ => (.SuiteChecked, 6)
  | .ModeChecked _ _ _ _ _ _ _ => (.ModeChecked, 7)
  | .ReplayRecorded _ _ _ _ _ _ => (.ReplayRecorded, 6)
  | .ServiceAccepted _ _ _ _ => (.ServiceAccepted, 4)
  | .Dispatch _ _ _ => (.Dispatch, 3)
  | .Rejected _ _ _ => (.Rejected, 3)
  | .Effect _ _ _ => (.Effect, 3)
  | .PendingCreated _ => (.PendingCreated, 1)
  | .ResponseAcceptedAndConsumed _ _ _ _ => (.ResponseAcceptedAndConsumed, 4)
  | .RegistrationChallenge _ _ _ _ _ => (.RegistrationChallenge, 5)
  | .RegistrationVerified _ _ _ _ _ _ _ => (.RegistrationVerified, 7)
  | .RunOpened _ _ _ _ _ => (.RunOpened, 5)
  | .FactorCompleted _ _ _ _ => (.FactorCompleted, 4)
  | .SessionCreated _ _ => (.SessionCreated, 2)
  | .SessionEnded _ _ _ => (.SessionEnded, 3)
  | .PolicyApplied _ _ _ _ _ => (.PolicyApplied, 5)
  | .AttemptReserved _ _ _ => (.AttemptReserved, 3)
  | .EvaluationReleased _ _ => (.EvaluationReleased, 2)
  | .IndependentEvaluation _ _ _ _ => (.IndependentEvaluation, 4)
  | .KE3Checked _ _ _ => (.KE3Checked, 3)
  | .AttemptSettled _ _ _ _ => (.AttemptSettled, 4)
  | .BudgetReopened _ _ _ _ => (.BudgetReopened, 4)
  | .ChallengeIssued _ _ _ _ _ => (.ChallengeIssued, 5)
  | .ChallengeInvalidated _ _ => (.ChallengeInvalidated, 2)
  | .LocalUV _ _ _ _ _ => (.LocalUV, 5)
  | .TokenAuthorized _ _ _ _ => (.TokenAuthorized, 4)
  | .AssertionIssued _ _ _ _ _ _ => (.AssertionIssued, 6)
  | .AssertionAccepted _ _ _ _ _ _ _ _ _ => (.AssertionAccepted, 9)
  | .OobAuthorized _ _ _ _ _ _ => (.OobAuthorized, 6)
  | .ChangeClosed _ _ _ _ _ => (.ChangeClosed, 5)
  | .ChangeStarted _ _ _ _ _ _ => (.ChangeStarted, 6)
  | .GenerationChange _ _ _ _ _ _ _ _ => (.GenerationChange, 8)
  | .Lock _ _ _ => (.Lock, 3)
  | .AdminUnlock _ _ _ => (.AdminUnlock, 3)
  | .LockExpired _ _ _ => (.LockExpired, 3)
  | .Block _ _ => (.Block, 2)
  | .ClientRevoked _ _ => (.ClientRevoked, 2)
  | .LongTermExposure _ _ _ _ => (.LongTermExposure, 4)
  | .ExtractDevice _ _ => (.ExtractDevice, 2)
  | .SignAccess _ _ _ _ => (.SignAccess, 4)
  | .UVOp _ _ _ _ => (.UVOp, 4)
  | .DepwdOp _ _ _ _ => (.DepwdOp, 4)
  | .LeakFactor _ _ => (.LeakFactor, 2)
  | .DBLeak _ _ => (.DBLeak, 2)
  | .ServerControl _ _ => (.ServerControl, 2)
  | .RevealSession _ _ _ => (.RevealSession, 3)
  | .OobCompromise _ _ => (.OobCompromise, 2)
  | .AdminCompromise _ _ _ => (.AdminCompromise, 3)
  | .ClientControl _ _ => (.ClientControl, 2)
  | .TrustLoss _ _ _ => (.TrustLoss, 3)
  | .Erase _ _ _ _ => (.Erase, 4)
  | .TestSelected _ _ _ _ _ _ _ _ _ => (.TestSelected, 9)
  | .TestBound _ _ => (.TestBound, 2)
  | .Observation _ _ _ => (.Observation, 3)

def expectedArity : Ref → Nat
  | .ConfigBound => 6
  | .TrustChecked => 5
  | .ClientSend => 3
  | .RequestReceived => 3
  | .ServerResponseSent => 4
  | .ResponseReceived => 3
  | .EnvelopeChecked => 7
  | .SigVerified => 6
  | .SuiteChecked => 6
  | .ModeChecked => 7
  | .ReplayRecorded => 6
  | .ServiceAccepted => 4
  | .Dispatch => 3
  | .Rejected => 3
  | .Effect => 3
  | .PendingCreated => 1
  | .ResponseAcceptedAndConsumed => 4
  | .RegistrationChallenge => 5
  | .RegistrationVerified => 7
  | .RunOpened => 5
  | .FactorCompleted => 4
  | .SessionCreated => 2
  | .SessionEnded => 3
  | .PolicyApplied => 5
  | .AttemptReserved => 3
  | .EvaluationReleased => 2
  | .IndependentEvaluation => 4
  | .KE3Checked => 3
  | .AttemptSettled => 4
  | .BudgetReopened => 4
  | .ChallengeIssued => 5
  | .ChallengeInvalidated => 2
  | .LocalUV => 5
  | .TokenAuthorized => 4
  | .AssertionIssued => 6
  | .AssertionAccepted => 9
  | .OobAuthorized => 6
  | .ChangeClosed => 5
  | .ChangeStarted => 6
  | .GenerationChange => 8
  | .Lock => 3
  | .AdminUnlock => 3
  | .LockExpired => 3
  | .Block => 2
  | .ClientRevoked => 2
  | .LongTermExposure => 4
  | .ExtractDevice => 2
  | .SignAccess => 4
  | .UVOp => 4
  | .DepwdOp => 4
  | .LeakFactor => 2
  | .DBLeak => 2
  | .ServerControl => 2
  | .RevealSession => 3
  | .OobCompromise => 2
  | .AdminCompromise => 3
  | .ClientControl => 2
  | .TrustLoss => 3
  | .Erase => 4
  | .TestSelected => 9
  | .TestBound => 2
  | .Observation => 3

def exchange : List Ref :=
  [.ClientSend, .PendingCreated, .RequestReceived, .EnvelopeChecked, .SigVerified,
   .SuiteChecked, .ModeChecked, .ReplayRecorded, .ServiceAccepted, .Dispatch,
   .ServerResponseSent, .ResponseReceived, .EnvelopeChecked, .SigVerified,
   .SuiteChecked, .ResponseAcceptedAndConsumed]

def openRefs (c : Case) : List Ref :=
  [.RunOpened] ++ exchange ++
  (if c.values.contains "opq" then
    [.AttemptReserved, .EvaluationReleased, .KE3Checked, .AttemptSettled]
   else [.ChallengeIssued, .LocalUV, .AssertionIssued, .AssertionAccepted]) ++
  [.FactorCompleted, .PolicyApplied, .SessionCreated]

def startRefs (c : Case) := if c.values.contains "one" then [] else openRefs c
def accounting : List Ref := [.AttemptReserved, .EvaluationReleased, .AttemptSettled]
def admin : List Ref := accounting ++ [.Lock, .AdminUnlock, .BudgetReopened]
def enrol (c : Case) : List Ref :=
  [.ChangeStarted, .OobAuthorized] ++
  (if c.values.contains "opq" then [] else [.RegistrationChallenge, .RegistrationVerified]) ++
  [.GenerationChange, .ChangeClosed]

/-- Dictionary references are the vocabulary used by a step, not a required
    sequence. Several inputs (timeouts, transport, dispositions) live outside W1.3. -/
def refs (c : Case) : Step → List Ref
  | .START => startRefs c
  | .OPEN => openRefs c
  | .PAIR | .ONE | .PUBLIC | .REPLY | .FLOW | .ERROR | .FOLLOW => exchange
  | .EFFECT => [.Effect]
  | .UNKNOWN | .WRONGMODE => [.RequestReceived, .ModeChecked, .Rejected]
  | .MISMATCH => [.RequestReceived, .SuiteChecked, .Rejected]
  | .SELECT => [.TestSelected, .TestBound, .Observation]
  | .ERASE => [.Erase]
  | .LATE1 => [.LongTermExposure]
  | .LATE2 => [.LongTermExposure] ++ (if c.values.contains "opq" then [.DBLeak] else [])
  | .END => [.SessionEnded]
  | .DISPLACE => openRefs c ++ [.SessionEnded, .Erase]
  | .REVOKE => [.ClientRevoked, .SessionEnded, .Erase]
  | .UPDATE | .CHANGE => openRefs c ++ exchange ++
      [.ChangeStarted, .GenerationChange, .ChangeClosed, .Erase]
  | .TRANSPORT => [.ClientSend, .PendingCreated]
  | .DELAY => [.ClientSend, .PendingCreated, .RequestReceived, .ServerResponseSent,
      .ResponseReceived, .Rejected]
  | .ACCOUNT => admin ++ [.KE3Checked, .FactorCompleted, .PolicyApplied]
  | .FREE => accounting
  | .ADMIN => admin
  | .AUTO => accounting ++ [.Lock, .LockExpired, .BudgetReopened]
  | .BLOCK => admin ++ [.Block]
  | .LASTOK => admin ++ [.KE3Checked, .FactorCompleted]
  | .CANCELFIRST => admin
  | .FINISHFIRST => accounting ++ [.Lock, .KE3Checked, .FactorCompleted]
  | .DOWN => accounting ++ [.RequestReceived, .Rejected]
  | .OTHER => if c.values.contains "independent" then [.IndependentEvaluation]
      else if c.values.contains "charged" then [.AttemptReserved, .EvaluationReleased]
      else [.RequestReceived, .Rejected]
  | .TOKEN => [.LocalUV, .TokenAuthorized, .ChallengeIssued, .AssertionIssued]
  | .EXPIRE => [.ChallengeIssued, .ChallengeInvalidated]
  | .SNAPSHOT => [.DBLeak]
  | .DEVICEVIEW => [.DepwdOp, .DBLeak]
  | .ENROL => enrol c ++ exchange
  | .RECOVER => [.Block] ++ enrol c ++ exchange
  | .ABANDON => [.ChangeStarted, .ChangeClosed]
  | .DUAL => startRefs c ++ exchange

def refOK (r : Ref) := decide (signature (probe r) = (r, expectedArity r))
def validCase (c : Case) : Bool :=
  c.plan.axes.length == c.values.length && !c.plan.steps.isEmpty &&
  c.plan.steps.all fun s => (s == .START || !(refs c s).isEmpty) && (refs c s).all refOK

set_option maxRecDepth 8192
set_option maxHeartbeats 8000000
theorem inventory_checked :
    plans.length = 51 ∧ cases.length = 178 ∧ cases.all validCase = true := by decide

theorem all_signatures : ∀ r : Ref, signature (probe r) = (r, expectedArity r) := by
  intro r
  cases r <;> rfl

def axisName : Axis → String
  | .N => "N"
  | .O => "O"
  | .A => "A"
  | .F => "F"
  | .T => "T"
  | .D => "D"
  | .B => "B"
  | .C => "C"
  | .K => "K"
  | .S => "S"
  | .U => "U"
def stepName : Step → String
  | .OPEN => "OPEN"
  | .PAIR => "PAIR"
  | .ONE => "ONE"
  | .EFFECT => "EFFECT"
  | .PUBLIC => "PUBLIC"
  | .UNKNOWN => "UNKNOWN"
  | .WRONGMODE => "WRONGMODE"
  | .START => "START"
  | .FLOW => "FLOW"
  | .SELECT => "SELECT"
  | .FOLLOW => "FOLLOW"
  | .ERROR => "ERROR"
  | .ERASE => "ERASE"
  | .LATE1 => "LATE1"
  | .END => "END"
  | .LATE2 => "LATE2"
  | .DISPLACE => "DISPLACE"
  | .REVOKE => "REVOKE"
  | .REPLY => "REPLY"
  | .UPDATE => "UPDATE"
  | .TRANSPORT => "TRANSPORT"
  | .DELAY => "DELAY"
  | .ACCOUNT => "ACCOUNT"
  | .FREE => "FREE"
  | .ADMIN => "ADMIN"
  | .AUTO => "AUTO"
  | .BLOCK => "BLOCK"
  | .LASTOK => "LASTOK"
  | .CANCELFIRST => "CANCELFIRST"
  | .FINISHFIRST => "FINISHFIRST"
  | .DOWN => "DOWN"
  | .OTHER => "OTHER"
  | .TOKEN => "TOKEN"
  | .EXPIRE => "EXPIRE"
  | .SNAPSHOT => "SNAPSHOT"
  | .DEVICEVIEW => "DEVICEVIEW"
  | .ENROL => "ENROL"
  | .RECOVER => "RECOVER"
  | .ABANDON => "ABANDON"
  | .DUAL => "DUAL"
  | .CHANGE => "CHANGE"
  | .MISMATCH => "MISMATCH"

def render (p : Plan) := String.intercalate "|"
  [p.name, String.intercalate " " (p.axes.map axisName),
   String.intercalate " " (p.steps.map stepName), p.antecedent, p.check]

end Statements.Inventory
