import Std

/-! W1.8 statement vocabulary. Line references use e96dcb9:proofs/GOALS.md.
    Identifiers have no coercions. Ordering is available on Index and Time.
    Finite-set presentations use membership, ignoring permutations and duplicates. -/
namespace Statements

structure Index where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Ctx where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Client where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Server where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Registration where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Generation where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Run where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Task where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Purpose where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Time where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Transcript where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure KeyRef where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure TypeId where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Nonce where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Entry where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Occurrence where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure KeyRole where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Algorithm where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure KeyType where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Curve where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Profile where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Interval where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Reservation where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Epoch where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Role where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure ObjectRef where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Endpoint where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Version where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Contract where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Evidence where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Route where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure HandlerId where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Stage where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Reason where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Operation where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure EffectId where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Challenge where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Action where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Term where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Token where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Device where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Method where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Window where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Attempt where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Scope where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Origin where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure RpId where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Principal where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Grant where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure RecordId where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure LockId where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Authorization where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure IntervalOfTime where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure TermRef where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure ResultClass where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure FactorKind where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure MaterialClass where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure TestId where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Observer where
  val : Nat
  deriving Inhabited, DecidableEq, Repr
structure Schedule where
  val : Nat
  deriving Inhabited, DecidableEq, Repr

instance : LT Index := ⟨fun x y => x.val < y.val⟩
instance : LE Index := ⟨fun x y => x.val ≤ y.val⟩
instance (x y : Index) : Decidable (x < y) := inferInstanceAs (Decidable (x.val < y.val))
instance (x y : Index) : Decidable (x ≤ y) := inferInstanceAs (Decidable (x.val ≤ y.val))

instance : LT Time := ⟨fun x y => x.val < y.val⟩
instance : LE Time := ⟨fun x y => x.val ≤ y.val⟩
instance (x y : Time) : Decidable (x < y) := inferInstanceAs (Decidable (x.val < y.val))
instance (x y : Time) : Decidable (x ≤ y) := inferInstanceAs (Decidable (x.val ≤ y.val))

structure Bytes where
  val : List UInt8
  deriving Inhabited, DecidableEq, Repr
structure Finset (α : Type) where
  items : List α
  deriving Inhabited, DecidableEq, Repr
instance : Membership α (Finset α) := ⟨fun s x => x ∈ s.items⟩
instance [DecidableEq α] (x : α) (s : Finset α) : Decidable (x ∈ s) :=
  inferInstanceAs (Decidable (x ∈ s.items))
def Finset.Same (s t : Finset α) := ∀ x, x ∈ s ↔ x ∈ t

inductive Mode where
  | one | two
  deriving Inhabited, DecidableEq, Repr
inductive Mechanism where
  | opq | fido
  deriving Inhabited, DecidableEq, Repr
inductive Direction where
  | request | response
  deriving Inhabited, DecidableEq, Repr
inductive Outcome where
  | success | failure | cancel | expiry | other (id : Nat)
  deriving Inhabited, DecidableEq, Repr
inductive ChangeKind where
  | first | update | recovery
  deriving Inhabited, DecidableEq, Repr
inductive ResponseClass where
  | success | error
  deriving Inhabited, DecidableEq, Repr
inductive Source where
  | login | registration | update | other (id : Nat)
  deriving Inhabited, DecidableEq, Repr
structure Session where
  ctx : Ctx
  id : Nat
  deriving Inhabited, DecidableEq, Repr
inductive Authority where
  | grant (g : Grant) | session (s : Session)
  deriving Inhabited, DecidableEq, Repr

structure Slot where
  ctx : Ctx
  client : Client
  mechanism : Mechanism
  deriving Inhabited, DecidableEq, Repr
structure ModeMap where
  entries : List (TypeId × Finset Mode)
  deriving Inhabited, DecidableEq, Repr
def ModeMap.lookup (m : ModeMap) (ty : TypeId) : Option (Finset Mode) :=
  m.entries.lookup ty

-- L568
structure Peer where
  «ctx» : Ctx
  «client» : Client
  «server» : Server
  «reg» : Registration
  deriving Inhabited, DecidableEq, Repr

-- L569
structure Subject where
  «peer» : Peer
  «slot» : Slot
  «generation» : Generation
  deriving Inhabited, DecidableEq, Repr

-- L570
structure Binding where
  «subject» : Subject
  «run» : Run
  «task» : Task
  «purpose» : Purpose
  «started» : Time
  «expires» : Time
  «transcript» : Transcript
  «key» : KeyRef
  deriving Inhabited, DecidableEq, Repr

-- L571
structure Request where
  «peer» : Peer
  «csk» : KeyRef
  «session» : Option Session
  «mode» : Mode
  «type» : TypeId
  «nonce» : Nonce
  «data» : Bytes
  «headerHash» : Bytes
  «signingInput» : Bytes
  «iat» : Time
  deriving Inhabited, DecidableEq, Repr

-- L572
structure Response where
  «peer» : Peer
  «ssk» : KeyRef
  «session» : Option Session
  «mode» : Mode
  «nonce» : Nonce
  «class» : ResponseClass
  «data» : Bytes
  «signingInput» : Bytes
  «iat» : Time
  deriving Inhabited, DecidableEq, Repr

-- L573
structure Pending where
  «entry» : Entry
  «sent» : Occurrence
  «peer» : Peer
  «mode» : Mode
  «session» : Option Session
  «nonce» : Nonce
  «type» : TypeId
  «expires» : Option Time
  deriving Inhabited, DecidableEq, Repr

-- L574
structure Suite where
  «role» : KeyRole
  «alg» : Algorithm
  «keyType» : KeyType
  «curve» : Option Curve
  «enc» : Option Algorithm
  «derivation» : Option Profile
  deriving Inhabited, DecidableEq, Repr

-- L575
structure Charge where
  «subject» : Subject
  «interval» : Interval
  «run» : Run
  «source» : Source
  «key» : KeyRef
  «reservation» : Reservation
  «epoch» : Option Epoch
  «expires» : Time
  deriving Inhabited, DecidableEq, Repr

-- L576
structure Count where
  «interval» : Interval
  «charged» : Nat
  «h» : Nat
  deriving Inhabited, DecidableEq, Repr

-- L577
structure Target where
  «ctx» : Ctx
  «client» : Option Client
  «registration» : Option Registration
  «role» : Role
  «slot» : Option Slot
  «generation» : Option Generation
  «object» : ObjectRef
  deriving Inhabited, DecidableEq, Repr

/-- The exact W1.3 payloads. References identify observations, never array offsets. -/
inductive Event where
  | ConfigBound («endpoint» : Endpoint) («peer» : Peer) («version» : Version) («keys» : (Finset KeyRef)) («modes» : ModeMap) («suites» : (Finset Suite)) -- L585
  | TrustChecked («endpoint» : Endpoint) («contract» : Contract) («target» : Target) («evidence» : Evidence) («ok» : Bool) -- L586
  | ClientSend («q» : Request) («header» : Bytes) («wire» : Bytes) -- L587
  | RequestReceived («server» : Server) («route» : Route) («wire» : Bytes) -- L588
  | ServerResponseSent («request» : Occurrence) («a» : Response) («header» : Bytes) («wire» : Bytes) -- L589
  | ResponseReceived («client» : Client) («route» : Route) («wire» : Bytes) -- L590
  | EnvelopeChecked («rx» : Occurrence) («version» : Version) («peer» : Option Peer) («mode» : Option Mode) («session» : Option Session) («header» : Bytes) («ok» : Bool) -- L591
  | SigVerified («rx» : Occurrence) («peer» : Peer) («role» : KeyRole) («key» : KeyRef) («signingInput» : Bytes) («ok» : Bool) -- L592
  | SuiteChecked («rx» : Occurrence) («version» : Version) («role» : KeyRole) («actual» : Suite) («required» : Suite) («ok» : Bool) -- L593
  | ModeChecked («rx» : Occurrence) («ctx» : Ctx) («version» : Version) («type» : TypeId) («allowed» : Option (Finset Mode)) («actual» : Mode) («ok» : Bool) -- L594
  | ReplayRecorded («rx» : Occurrence) («ctx» : Ctx) («client» : Client) («nonce» : Nonce) («iat» : Time) («now» : Time) -- L595
  | ServiceAccepted («rx» : Occurrence) («q» : Request) («task» : Option Task) («now» : Time) -- L596
  | Dispatch («rx» : Occurrence) («ctx» : Ctx) («handler» : HandlerId) -- L596
  | Rejected («rx» : Occurrence) («stage» : Stage) («reason» : Reason) -- L597
  | Effect («accept» : Occurrence) («operation» : Operation) («effect» : EffectId) -- L598
  | PendingCreated («p» : Pending) -- L599
  | ResponseAcceptedAndConsumed («rx» : Occurrence) («entry» : Entry) («a» : Response) («now» : Time) -- L599
  | RegistrationChallenge («peer» : Peer) («slot» : Slot) («run» : Run) («challenge» : Challenge) («expires» : Time) -- L605
  | RegistrationVerified («rx» : Occurrence) («peer» : Peer) («slot» : Slot) («run» : Run) («challenge» : Challenge) («key» : KeyRef) («ok» : Bool) -- L605
  | RunOpened («subject» : Subject) («run» : Run) («purpose» : Purpose) («task» : Task) («expires» : Time) -- L606
  | FactorCompleted («subject» : Subject) («run» : Run) («task» : Task) («transcript» : Transcript) -- L606
  | SessionCreated («session» : Session) («binding» : Binding) -- L607
  | SessionEnded («session» : Session) («reason» : Reason) («now» : Time) -- L607
  | PolicyApplied («peer» : Peer) («action» : Action) («source» : Occurrence) («accepted» : Bool) («affected» : (Finset Session)) -- L608
  | AttemptReserved («charge» : Charge) («before» : Count) («after» : Count) -- L609
  | EvaluationReleased («charge» : Charge) («output» : Term) -- L609
  | IndependentEvaluation («slot» : Slot) («run» : Run) («key» : KeyRef) («source» : Source) -- L609
  | KE3Checked («subject» : Subject) («run» : Run) («ok» : Bool) -- L610
  | AttemptSettled («charge» : Charge) («outcome» : Outcome) («before» : Count) («after» : Count) -- L610
  | BudgetReopened («subject» : Subject) («cause» : Reason) («before» : Count) («after» : Count) -- L611
  | ChallengeIssued («subject» : Subject) («run» : Run) («challenge» : Challenge) («token» : Token) («expires» : Time) -- L612
  | ChallengeInvalidated («challenge» : Challenge) («reason» : Reason) -- L612
  | LocalUV («device» : Device) («method» : Method) («window» : Window) («attempt» : Attempt) («outcome» : Outcome) -- L613
  | TokenAuthorized («device» : Device) («token» : Token) («scope» : Scope) («expires» : Time) -- L613
  | AssertionIssued («subject» : Subject) («challenge» : Challenge) («credential» : KeyRef) («input» : Bytes) («up» : Bool) («uv» : Bool) -- L614
  | AssertionAccepted («rx» : Occurrence) («subject» : Subject) («run» : Run) («challenge» : Challenge) («credential» : KeyRef) («origin» : Origin) («rp» : RpId) («up» : Bool) («uv» : Bool) -- L614
  | OobAuthorized («slot» : Slot) («principal» : Principal) («reg» : Registration) («operation» : ChangeKind) («grant» : Grant) («expires» : Time) -- L615
  | ChangeClosed («peer» : Peer) («slot» : Slot) («run» : Run) («operation» : ChangeKind) («outcome» : Outcome) -- L616
  | ChangeStarted («peer» : Peer) («slot» : Slot) («run» : Run) («operation» : ChangeKind) («expected» : Option Generation) («authority» : Option Authority) -- L617
  | GenerationChange («peer» : Peer) («slot» : Slot) («run» : Run) («operation» : ChangeKind) («old» : Option Generation) («new» : Generation) («record» : RecordId) («authority» : Authority) -- L618
  | Lock («subject» : Subject) («lock» : LockId) («until» : Option Time) -- L630
  | AdminUnlock («subject» : Subject) («lock» : LockId) («authorization» : Authorization) -- L630
  | LockExpired («subject» : Subject) («lock» : LockId) («now» : Time) -- L630
  | Block («subject» : Subject) («reason» : Reason) -- L631
  | ClientRevoked («peer» : Peer) («authorization» : Authorization) -- L632
  | LongTermExposure («endpoint» : Endpoint) («target» : Target) («keys» : (Finset KeyRef)) («exposed» : (Finset Term)) -- L641
  | ExtractDevice («target» : Target) («key» : KeyRef) -- L642
  | SignAccess («target» : Target) («key» : KeyRef) («scope» : Scope) («valid» : IntervalOfTime) -- L642
  | UVOp («target» : Target) («device» : Device) («scope» : Scope) («result» : Outcome) -- L643
  | DepwdOp («target» : Target) («key» : KeyRef) («inputRef» : TermRef) («result» : ResultClass) -- L643
  | LeakFactor («target» : Target) («kind» : FactorKind) -- L644
  | DBLeak («ctx» : Ctx) («snapshot» : (Finset Term)) -- L644
  | ServerControl («ctx» : Ctx) («scope» : Scope) -- L644
  | RevealSession («session» : Session) («endpoint» : Endpoint) («exposed» : (Finset Term)) -- L645
  | OobCompromise («target» : Target) («power» : Scope) -- L645
  | AdminCompromise («target» : Target) («role» : Role) («scope» : Scope) -- L645
  | ClientControl («target» : Target) («scope» : Scope) -- L646
  | TrustLoss («ctx» : Ctx) («component» : Contract) («scope» : Scope) -- L646
  | Erase («endpoint» : Endpoint) («object» : ObjectRef) («material» : MaterialClass) («key» : Option KeyRef) -- L647
  | TestSelected («test» : TestId) («peer» : Peer) («direction» : Direction) («mode» : Mode) («session» : Option Session) («left» : Bytes) («right» : Bytes) («observer» : Observer) («schedule» : Schedule) -- L648
  | TestBound («test» : TestId) («send» : Occurrence) -- L648
  | Observation («observer» : Observer) («source» : Occurrence) («value» : Term) -- L648
  deriving Inhabited, DecidableEq, Repr

/-- L120, L644. The exposure adapter checks actual contents and alias scope
for a subject. None means neither class applies to that subject. -/
inductive SnapshotClass where
  | records | oprf | combined
  deriving DecidableEq, Repr

structure Observation (E : Type) where
  idx : Index
  id : Occurrence
  event : E
  deriving Inhabited, DecidableEq, Repr

structure Trace (E : Type) (earlier : Index → Index → Prop) where
  rows : List (Observation E)
  deriving Inhabited, DecidableEq, Repr

def Trace.WellFormed {E : Type} {earlier : Index → Index → Prop} (t : Trace E earlier) : Prop :=
  (t.rows.map (·.id)).Nodup ∧ t.rows.Pairwise (fun i j => ¬ earlier j.idx i.idx)

abbrev Row := Observation Event
abbrev History := Trace Event (· < ·)
def Has (t : History) (i : Index) (id : Occurrence) (e : Event) : Prop :=
  (⟨i,id,e⟩ : Row) ∈ t.rows
instance (t : History) (i : Index) (id : Occurrence) (e : Event) : Decidable (Has t i id e) :=
  inferInstanceAs (Decidable ((⟨i,id,e⟩ : Row) ∈ t.rows))

def fixture (es : List Event) : History :=
  ⟨es.zipIdx.map fun (e, i) => ⟨⟨i⟩, ⟨i⟩, e⟩⟩

end Statements
