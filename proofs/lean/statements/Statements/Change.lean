import Statements.Base

/-!
W1.8. Statement signatures only, GOALS e96dcb9 lines 806–848.
View collects the independent observations supplied for a history by a variant,
configuration, policy and adversary. Its fields do not assert these goals.
The history never receives extra wire arguments. See the report for the
adapter obligations left implicit in the draft.
-/
namespace Statements.W789

/-- All eight parameters of GenerationChange, kept together for quantification. -/
structure Change where
  peer : Peer
  slot : Slot
  run : Run
  kind : ChangeKind
  old : Option Generation
  new : Generation
  record : RecordId
  auth : Authority
  deriving DecidableEq, Inhabited

def Change.event (x : Change) : Event :=
  .GenerationChange x.peer x.slot x.run x.kind x.old x.new x.record x.auth

abbrev Credential := Option (Generation × RecordId)

inductive PriorObject
  | run (r : Run) | challenge (c : Challenge) | reservation (r : Reservation)
  | session (s : Session) | update (r : Run)

inductive Life
  | lift (s : Subject) (lock : LockId) (admin : Authorization)
  | elapsed (s : Subject) (lock : LockId) (now : Time)
  | revoke (p : Peer) (auth : Authorization)
  | admitNew (p : Peer) (action : Action) (source : Occurrence) (affected : Finset Session)

def Life.event : Life → Event
  | .lift s l a => .AdminUnlock s l a
  | .elapsed s l t => .LockExpired s l t
  | .revoke p a => .ClientRevoked p a
  | .admitNew p a o ss => .PolicyApplied p a o true ss

/-- L824. State placement and identifier choice are different parameters. -/
inductive Placement where
  | serverB | statelessA
  deriving DecidableEq

structure Continuation where
  operation : ChangeKind
  ctx : Ctx
  registration : Registration
  slot : Slot
  run : Run
  predecessor : Option Generation
  proposed : ObjectRef
  expiry : Time
  deriving DecidableEq

structure ContinuationView where
  agreed : Peer → Placement
  issued : Peer → Slot → Run → Option Continuation
  presented : Occurrence → Option Continuation
  serverState : Index → Continuation → Prop
  authenticatedData : Occurrence → Continuation → Prop
  authenticatedTarget : Occurrence → Continuation → Prop
  freshPerRun : Bool
  evaluated : Slot → Run → ObjectRef → Prop
  independentOrCharged : Slot → Run → ObjectRef → Prop
  installedIdentifier : Index → Slot → RecordId → ObjectRef
  rechecked : Index → Slot → Option Generation → Prop
  unusedBefore : Index → Continuation → Prop
  consumedAt : Index → Continuation → Prop

/-- Independent observations before and after the same atomic change.
    A cause-specific post-state isolates concurrently authorized side effects. -/
structure CredentialView where
  honest : Index → Peer → Prop
  -- Store occurrence, independent of the GenerationChange occurrence.
  writeAt : Index → Occurrence → Change → Prop
  before : Index → Slot → Credential
  after : Index → Slot → Credential
  otherCause : Index → Slot → Prop
  otherAuthorized : Index → Slot → Prop
  continuation : ContinuationView
  authorizedAtCommit : Index → Authority → Prop
  wholeRun : Session → Slot → Run → Prop
  permanentBlock : Index → Subject → Prop
  grantBinding : Grant → Principal × Ctx × Registration
  concludingReceipt : Occurrence → Occurrence
  validatedBytes : Occurrence → RecordId → Bytes
  storedBytes : Index → Slot → Bytes
  validatedCredentialId : Occurrence → ObjectRef
  installedCredentialId : Index → Slot → ObjectRef
  validRegistration : Index → Peer → Prop
  seenGeneration : Index → Slot → Generation → Prop
  belongs : PriorObject → Subject → Prop
  usableAfter : Index → PriorObject → Prop
  freeBefore : Index → Authority → Prop
  spentAfter : Index → Authority → Prop
  validated : Index → Peer → Slot → Run → ChangeKind → RecordId → Prop
  linked : Occurrence → Peer → Slot → Run → ChangeKind → Prop
  applies : Grant → Peer → Slot → ChangeKind → Prop
  principal : Peer → Principal
  grantClock : Index → Time
  serverClock : Index → Time
  live : Index → Session → Prop
  completeTask : Task → Peer → Slot → Run → RecordId → Prop
  boundCredential : RecordId → KeyRef
  abandonedFinal : Index → Session → Prop
  finalFor : Occurrence → Session → Run → Prop
  erasedAsRequired : Index → Session → Prop
  rolledBackOnLoss : Index → Run → Prop
  independentEffects : Index → Peer → Slot → Run → Prop
  optional : Life → Prop
  appliesTo : Life → Slot → Prop
  replacementPower : Occurrence → Prop
  eligibleAfter : Index → Peer → Prop

inductive LookupFamily
  | peer | keyRole | replay | pending | credential | policy | session

inductive StateFamily
  | registration | credential | reservation | replay | pending | challenge | session

/-- The receiving side determines the namespace, including when a peer in a
    different context has identical local labels. -/
structure Local where
  endpoint : Endpoint
  peer : Peer
  rx : Occurrence
  version : Version
  deriving DecidableEq, Inhabited

structure IsolationView where
  -- Honest receiver, authenticated namespace and key separation through i.
  transition : Index → Occurrence → Endpoint → Ctx → Registration → Prop
  causeReceipt : Occurrence → Option Occurrence
  localCause : Occurrence → Prop
  inForce : Index → Endpoint → Ctx → Version
  oneFAAddressBinding : Occurrence → Ctx → Prop
  twoFAFresh : Occurrence → Prop
  trusted : Index → Endpoint → Ctx → Ctx → Prop
  localOf : Occurrence → Local
  uses : Occurrence → LookupFamily → ObjectRef → Prop
  resolved : Index → Endpoint → Version → LookupFamily → ObjectRef → Ctx → Registration → Prop
  actualKey : Occurrence → KeyRole → KeyRef → Prop
  configuredKey : Local → KeyRole → KeyRef → Prop
  bound : Occurrence → Local → Prop
  reliesSolelyOn : Occurrence → Ctx → Prop
  scopedCause : Occurrence → Endpoint → Ctx → Registration → Prop
  clock : Index → Time
  before : Index → Time → Ctx → StateFamily → Bytes
  afterCause : Occurrence → Time → Ctx → StateFamily → Bytes
  affectedRegistration : Occurrence → Registration → Prop
  affectedSession : Occurrence → Session → Prop
  registrationState : Occurrence → Registration → Bool → Bytes
  sessionState : Occurrence → Session → Bool → Bytes
  revocation : Occurrence → Prop
  displacement : Occurrence → Prop

/-- Trusted role inputs exclude all offered algorithms. Configuration time
    is the decision index. A private projection links KE3 to its receipt. -/
structure Selection where
  receiver : Endpoint
  version : Version
  ctx : Ctx
  mode : Mode
  direction : Direction
  service : TypeId
  mechanism : Option Mechanism
  deriving DecidableEq, Inhabited

inductive CheckStage where
  | envelope | inner | factor | acceptance
  deriving DecidableEq

structure SuiteView where
  -- Required roles come from the trusted stage profile, independently of checks seen.
  stageRoles : Index → Selection → CheckStage → Finset KeyRole
  authenticatedThrough : Index → Endpoint → Ctx → Version → Prop
  resolvedKey : Occurrence → KeyRole → KeyRef
  trustedKey : Index → Selection → KeyRole → KeyRef
  partner : Occurrence → KeyRole → Option KeyRef
  trustedPartner : Index → Selection → KeyRole → Option KeyRef
  honest : Index → Endpoint → Ctx → Prop
  applied : Index → Occurrence → Selection
  configured : Index → Selection → Prop
  required : Index → Selection → Finset KeyRole
  expected : Index → Selection → KeyRole → Option Suite
  actual : Occurrence → KeyRole → Option Suite
  uniqueInterpretation : Occurrence → CheckStage → Prop
  headerType : Occurrence → KeyRole → Prop
  contentType : Occurrence → KeyRole → Prop
  identifier : Occurrence → KeyRole → Prop
  protectedMode : Occurrence → KeyRole → Mode → Prop
  parameters : Occurrence → KeyRole → Prop
  agreement : Selection → KeyRole → Prop
  compatible : Occurrence → KeyRole → Prop
  pointValid : Occurrence → KeyRole → Prop
  ke3Receipt : Occurrence → Occurrence
  completed : Index → Occurrence → Prop

structure View where
  change : CredentialView
  isolation : IsolationView
  suite : SuiteView

variable (v : View) (t : History)

def Received (t : History) (rx : Occurrence) (i : Index) :=
  ∃ j, j ≤ i ∧ ((∃ s route wire, Has t j rx (.RequestReceived s route wire)) ∨
    (∃ c route wire, Has t j rx (.ResponseReceived c route wire)))

def Change.mode (x : Change) : Mode := if x.kind = .update then .two else .one

def Exchanges (i : Index) (x : Change) :=
  let linked := fun id => v.change.linked id x.peer x.slot x.run x.kind
  (∃ id, linked id) ∧
  ∀ id, linked id → ∃ j rx q task now, j ≤ i ∧
    Has t j id (.ServiceAccepted rx q task now) ∧ Received t rx j ∧
    q.peer = x.peer ∧ q.mode = x.mode ∧ q.session =
      (match x.auth with | .session s => some s | .grant _ => none)

/-- L433, L820. Check the named principal even if delivery was compromised.
Inference about the actual recipient requires full external A3b. -/
def GrantCheck (i : Index) (x : Change) (g : Grant) :=
  v.change.applies g x.peer x.slot x.kind ∧
  ∃ j id principal expires, j < i ∧
    Has t j id (.OobAuthorized x.slot principal x.peer.reg x.kind g expires) ∧
    v.change.grantBinding g = (principal, x.peer.ctx, x.peer.reg) ∧
    v.change.grantClock i < expires ∧
    principal = v.change.principal x.peer

def UpdateCheck (i : Index) (x : Change) (g : Generation) (s : Session) :=
  s.ctx = x.peer.ctx ∧ v.change.live i s ∧ v.change.wholeRun s x.slot x.run ∧
  ∃ j id binding, j < i ∧ Has t j id (.SessionCreated s binding) ∧
    binding.subject = ⟨x.peer, x.slot, g⟩ ∧ v.change.serverClock i < binding.expires ∧
    v.change.completeTask binding.task x.peer x.slot x.run x.record ∧
    ∃ k fid, k ≤ j ∧ Has t k fid (.FactorCompleted binding.subject binding.run
      binding.task binding.transcript)

def Predecessor (i : Index) (x : Change) :=
  match x.kind, x.old, x.auth with
  | .first, none, .grant g =>
      v.change.before i x.slot = none ∧ GrantCheck v t i x g
  | .update, some old, .session s =>
      (∃ r, v.change.before i x.slot = some (old, r)) ∧ UpdateCheck v t i x old s
  | .recovery, some old, .grant g =>
      (∃ r, v.change.before i x.slot = some (old, r)) ∧
      v.change.permanentBlock i ⟨x.peer, x.slot, old⟩ ∧ GrantCheck v t i x g
  | _, _, _ => False

def RegistrationCheck (i : Index) (id : Occurrence) (x : Change) :=
  x.slot.mechanism = .fido →
    ∃ j issue k verify rx challenge deadline, j < k ∧ k ≤ i ∧
      Has t j issue (.RegistrationChallenge x.peer x.slot x.run challenge deadline) ∧
      Has t k verify (.RegistrationVerified rx x.peer x.slot x.run challenge
        (v.change.boundCredential x.record) true) ∧
      rx = v.change.concludingReceipt id ∧ Received t rx k ∧ v.change.serverClock k < deadline

/-- Both 18b profiles bind the same data. The version is checked against
the live pre-state by Predecessor, in the same commit as consumption. -/
def BoundContinuation (a : ContinuationView) (i : Index) (now : Time)
    (rx : Occurrence) (x : Change) (c : Continuation) : Prop :=
  a.issued x.peer x.slot x.run = some c ∧ a.presented rx = some c ∧
  c.operation = x.kind ∧ c.ctx = x.peer.ctx ∧ c.registration = x.peer.reg ∧
  c.slot = x.slot ∧ c.run = x.run ∧ c.predecessor = x.old ∧ now < c.expiry ∧
  a.authenticatedTarget rx c ∧ a.rechecked i x.slot c.predecessor ∧
  a.unusedBefore i c ∧ a.consumedAt i c ∧
  a.installedIdentifier i x.slot x.record = c.proposed ∧
  (match a.agreed x.peer with
    | .serverB => a.serverState i c
    | .statelessA => a.authenticatedData rx c)

def IdentifierPolicy (a : ContinuationView) : Prop :=
  ∀ slot run proposed, a.evaluated slot run proposed →
    a.independentOrCharged slot run proposed ∧
    (a.freshPerRun = true → ∀ run', a.evaluated slot run' proposed → run' = run)

def InstallationEvidence (i : Index) (id : Occurrence) (x : Change) : Prop :=
  let rx := v.change.concludingReceipt id
  let a := v.change.continuation
  v.change.authorizedAtCommit i x.auth ∧
  v.change.validatedBytes rx x.record = v.change.storedBytes i x.slot ∧
  (∃ j oid q task now, j ≤ i ∧ Has t j oid (.ServiceAccepted rx q task now) ∧
    v.change.linked oid x.peer x.slot x.run x.kind) ∧
  match x.slot.mechanism with
  | .opq => ∃ c, BoundContinuation a i (v.change.serverClock i) rx x c ∧
      a.evaluated x.slot x.run c.proposed ∧
      ∀ j other y, Has t j other (Change.event y) →
        a.presented (v.change.concludingReceipt other) = some c → other = id
  | .fido => RegistrationCheck v t i id x ∧
      v.change.validatedCredentialId rx = v.change.installedCredentialId i x.slot

def FinalReply (i : Index) (x : Change) :=
  ∀ s, x.auth = .session s →
    v.change.erasedAsRequired i s ∧ ¬ v.change.rolledBackOnLoss i x.run ∧
    (∀ a b, v.change.finalFor a s x.run → v.change.finalFor b s x.run → a = b) ∧
    (∀ a, v.change.finalFor a s x.run →
      ∃ j rx resp h w, i ≤ j ∧ Has t j a (.ServerResponseSent rx resp h w) ∧
        resp.peer = x.peer ∧ resp.mode = .two ∧ resp.session = some s) ∧
    (v.change.abandonedFinal i s → ¬ ∃ a, v.change.finalFor a s x.run)

def CommitChecks (i : Index) (id : Occurrence) (x : Change) :=
  x.peer.ctx = x.slot.ctx ∧ x.peer.client = x.slot.client ∧
  v.change.validRegistration i x.peer ∧
  (∃ j start auth, j ≤ i ∧ Has t j start (.ChangeStarted x.peer x.slot x.run x.kind x.old auth) ∧
    (auth = none ∨ auth = some x.auth)) ∧
  InstallationEvidence v t i id x ∧ Exchanges v t i x ∧ Predecessor v t i x ∧
  v.change.validated i x.peer x.slot x.run x.kind x.record ∧
  v.change.freeBefore i x.auth ∧ v.change.spentAfter i x.auth ∧
  ¬ v.change.seenGeneration i x.slot x.new ∧
  v.change.after i x.slot = some (x.new, x.record) ∧
  (∀ old, x.old = some old → ∀ obj, v.change.belongs obj ⟨x.peer, x.slot, old⟩ →
    ¬ v.change.usableAfter i obj) ∧
  (∀ slot, slot ≠ x.slot →
    (v.change.otherCause i slot ∧ v.change.otherAuthorized i slot) ∨
      v.change.after i slot = v.change.before i slot) ∧
  (∀ j oid y, j ≤ i → Has t j oid (Change.event y) → y.auth = x.auth → oid = id) ∧
  FinalReply v t i x

def CredentialView.installed (a : CredentialView) (i : Index) (p : Peer) (s : Slot)
    (g : Generation) (r : RecordId) :=
  ∃ w x, a.writeAt i w x ∧ x.peer = p ∧ x.slot = s ∧ x.new = g ∧ x.record = r

def InstallAt (i : Index) (p : Peer) (s : Slot) (g : Generation) (r : RecordId) :=
  v.change.honest i p ∧ v.change.installed i p s g r

def CommitAt (i : Index) (o : Occurrence) (x : Change) :=
  v.change.honest i x.peer ∧ Has t i o x.event

def G7a :=
  IdentifierPolicy v.change.continuation ∧
  (∀ i w (x : Change), v.change.honest i x.peer → v.change.writeAt i w x →
    (∃ id, Has t i id x.event) ∧
    ∀ w' y, v.change.writeAt i w' y → y.slot = x.slot → w' = w ∧ y = x) ∧
  (∀ i p s g r, InstallAt v i p s g r →
    ∃ id x, Has t i id (Change.event x) ∧ p.ctx = s.ctx ∧ p.client = s.client ∧ x.peer = p ∧ x.slot = s ∧ x.new = g ∧ x.record = r ∧
      (∀ id' y, Has t i id' (Change.event y) → y.slot = s → id' = id ∧ y = x)) ∧
  (∀ i id x, CommitAt v t i id x →
    (∃ w, v.change.writeAt i w x) ∧ CommitChecks v t i id x)

def FailedAt (i : Index) (id : Occurrence) (p : Peer) (s : Slot) (r : Run)
    (k : ChangeKind) (out : Outcome) :=
  v.change.honest i p ∧ out ≠ .success ∧ Has t i id (.ChangeClosed p s r k out)

def G7b :=
  ∀ i id p s r k out, FailedAt v t i id p s r k out →
    (¬ ∃ j oid old new recId a, Has t j oid (.GenerationChange p s r k old new recId a)) ∧
    v.change.after i s = v.change.before i s ∧ v.change.independentEffects i p s r

def LifeAt (i : Index) (id : Occurrence) (p : Peer) (s : Slot) (l : Life) :=
  v.change.honest i p ∧ v.change.optional l ∧ v.change.appliesTo l s ∧ Has t i id l.event

def G7optional :=
  ∀ i id p s l, LifeAt v t i id p s l →
    ¬ v.change.replacementPower id ∧
    match l with
    | .revoke peer _ => ∀ j, i ≤ j → ¬ v.change.eligibleAfter j peer
    | _ => (v.change.after i s).map Prod.fst = (v.change.before i s).map Prod.fst

/-- The receiving context is supplied independently of the payload peer. -/
def boundPeer : Event → Option Peer
  | .ServiceAccepted _ q _ _ => some q.peer
  | .ResponseAcceptedAndConsumed _ _ a _ => some a.peer
  | .SessionCreated _ binding => some binding.subject.peer
  | .GenerationChange p .. => some p
  | _ => none

def decisionRx (l : Local) : Event → Occurrence
  | .ServiceAccepted rx .. | .ResponseAcceptedAndConsumed rx .. => rx
  | _ => l.rx

def BindingAt (i : Index) (id : Occurrence) (e : Event) (l : Local) (d : Ctx) :=
  v.isolation.localOf id = l ∧ l.peer.ctx ≠ d ∧
  v.isolation.trusted i l.endpoint l.peer.ctx d ∧ Has t i id e ∧
  (boundPeer e).isSome = true

def G8a :=
  ∀ i id e l d, BindingAt v t i id e l d →
    v.isolation.inForce i l.endpoint l.peer.ctx = l.version ∧
    (match e with
      | .ServiceAccepted _ q .. =>
        if q.mode = .one then v.isolation.oneFAAddressBinding id l.peer.ctx
        else v.isolation.twoFAFresh id
      | .ResponseAcceptedAndConsumed _ _ a _ =>
        if a.mode = .one then v.isolation.oneFAAddressBinding id l.peer.ctx
        else v.isolation.twoFAFresh id
      | _ => True) ∧
    boundPeer e = some l.peer ∧ decisionRx l e = l.rx ∧ Received t l.rx i ∧
    (∀ family obj, v.isolation.uses id family obj →
      v.isolation.resolved i l.endpoint l.version family obj l.peer.ctx l.peer.reg) ∧
    (∀ role key, v.isolation.actualKey id role key → v.isolation.configuredKey l role key) ∧
    v.isolation.bound id l ∧ ¬ v.isolation.reliesSolelyOn id d

def ScopeAt (i : Index) (id : Occurrence) (e : Event) (endpoint : Endpoint)
    (c d : Ctx) (reg : Registration) :=
  c ≠ d ∧ v.isolation.trusted i endpoint c d ∧
  Has t i id e ∧ v.isolation.scopedCause id endpoint c reg

/-- L145, L830–836. Local transitions need no message or acceptance.
Retain the event-driven projection as well as independent store observations. -/
def G8b :=
  ∀ i id endpoint c d reg, c ≠ d → v.isolation.trusted i endpoint c d →
    (v.isolation.transition i id endpoint c reg ∨ ∃ e, ScopeAt v t i id e endpoint c d reg) →
    v.isolation.scopedCause id endpoint c reg ∧
    (match v.isolation.causeReceipt id with
     | some rx => Received t rx i
     | none => v.isolation.localCause id) ∧
    (∀ family, v.isolation.before i (v.isolation.clock i) d family =
      v.isolation.afterCause id (v.isolation.clock i) d family) ∧
    (v.isolation.revocation id → ∀ r, ¬ v.isolation.affectedRegistration id r →
      v.isolation.registrationState id r false = v.isolation.registrationState id r true) ∧
    (v.isolation.displacement id → ∀ s, ¬ v.isolation.affectedSession id s →
      v.isolation.sessionState id s false = v.isolation.sessionState id s true)

/-- The successful checks considered in G9. No evidence of suite matching
    appears in this antecedent. KE3 requires an independent receipt projection. -/
def acceptanceRx (a : SuiteView) (id : Occurrence) : Event → Option Occurrence
  | .EnvelopeChecked rx _ _ _ _ _ true | .SigVerified rx _ _ _ _ true | .ServiceAccepted rx ..
  | .ResponseAcceptedAndConsumed rx .. | .AssertionAccepted rx ..
  | .RegistrationVerified rx _ _ _ _ _ true => some rx
  | .KE3Checked _ _ true => some (a.ke3Receipt id)
  | _ => none

def AcceptAt (i : Index) (id rx : Occurrence) (e : Event) (sel : Selection) :=
  Has t i id e ∧ acceptanceRx v.suite id e = some rx ∧
  v.suite.applied i rx = sel ∧ v.suite.honest i sel.receiver sel.ctx

def RoleValid (i : Index) (rx : Occurrence) (sel : Selection) (role : KeyRole) :=
  ∃ suite, v.suite.expected i sel role = some suite ∧ suite.role = role ∧
    v.suite.actual rx role = some suite ∧
    v.suite.headerType rx role ∧ v.suite.contentType rx role ∧
    v.suite.identifier rx role ∧ v.suite.protectedMode rx role sel.mode ∧
    v.suite.parameters rx role ∧
    (v.suite.agreement sel role → v.suite.compatible rx role ∧ v.suite.pointValid rx role)

def ProfileValid (i : Index) (rx : Occurrence) (sel : Selection) :=
  v.suite.configured i sel ∧ v.suite.uniqueInterpretation rx .acceptance ∧
    ∀ role, role ∈ v.suite.required i sel → RoleValid v i rx sel role

def stage : Event → CheckStage
  | .EnvelopeChecked .. => .envelope
  | .SigVerified .. => .inner
  | .ServiceAccepted .. | .ResponseAcceptedAndConsumed .. => .acceptance
  | _ => .factor

def rolesAt (a : SuiteView) (i : Index) (sel : Selection) (e : Event) :=
  if stage e = .acceptance then a.required i sel else a.stageRoles i sel (stage e)

/-- L146, L842–846. The stage is selected before checking its required
roles. A later rejection never removes a successful stage. -/
def G9 :=
  ∀ i id rx e sel, AcceptAt v t i id rx e sel →
    v.suite.authenticatedThrough i sel.receiver sel.ctx sel.version →
    Received t rx i ∧ v.suite.configured i sel ∧ v.suite.uniqueInterpretation rx (stage e) ∧
    ∀ role, role ∈ rolesAt v.suite i sel e →
      RoleValid v i rx sel role ∧
      v.suite.resolvedKey rx role = v.suite.trustedKey i sel role ∧
      (v.suite.agreement sel role → v.suite.partner rx role ≠ none ∧
        v.suite.partner rx role = v.suite.trustedPartner i sel role) ∧
      ∃ j check suite, j ≤ i ∧ v.suite.expected i sel role = some suite ∧
        Has t j check (.SuiteChecked rx sel.version role suite suite true)

/-- Completed invalid receipt, irrespective of whether the receiver accepted it. -/
def InvalidAt (i : Index) (rx : Occurrence) (sel : Selection) :=
  Received t rx i ∧ v.suite.completed i rx ∧ v.suite.applied i rx = sel ∧
  v.suite.honest i sel.receiver sel.ctx ∧ ¬ ProfileValid v i rx sel

def G9reject :=
  ∀ i rx sel, InvalidAt v t i rx sel →
    v.suite.authenticatedThrough i sel.receiver sel.ctx sel.version →
    (∃ j id stage reason, j ≤ i ∧ Has t j id (.Rejected rx stage reason)) ∧
    (∀ j oid e, Has t j oid e → stage e = .acceptance → acceptanceRx v.suite oid e ≠ some rx) ∧
    (∀ j oid c h, ¬ Has t j oid (.Dispatch rx c h))

def Goals := G7a v t ∧ G7b v t ∧ G7optional v t ∧ G8a v t ∧ G8b v t ∧ G9 v t ∧ G9reject v t

namespace Witness

/-! These finite projections exercise the actual antecedent definitions.
    They are statement data only. No transition relation is assumed here. -/

inductive Factor | opq | platform | managed deriving DecidableEq

def mechanism : Factor → Mechanism
  | .opq => .opq
  | _ => .fido

def peer (c : Nat) : Peer := ⟨⟨c⟩, ⟨0⟩, ⟨0⟩, ⟨c⟩⟩
def slot (f : Factor) : Slot := ⟨⟨0⟩, ⟨0⟩, mechanism f⟩
def subject (f : Factor) : Subject := ⟨peer 0, slot f, ⟨0⟩⟩
def sid (c : Nat) : Session := ⟨⟨c⟩, 0⟩
def authority (k : ChangeKind) : Authority := if k = .update then .session (sid 0) else .grant ⟨0⟩
def old (k : ChangeKind) : Option Generation := if k = .first then none else some ⟨0⟩
def target (f : Factor) (k : ChangeKind) : Change :=
  ⟨peer 0, slot f, ⟨3⟩, k, old k, ⟨1⟩, ⟨9⟩, authority k⟩

def continuation (k : ChangeKind) : Continuation :=
  ⟨k, ⟨0⟩, ⟨0⟩, slot .opq, ⟨3⟩, old k, ⟨33⟩, ⟨110⟩⟩

def placement (k : ChangeKind) (p : Placement) : ContinuationView where
  agreed _ := p
  issued _ _ _ := some (continuation k)
  presented _ := some (continuation k)
  serverState _ _ := p = .serverB
  authenticatedData _ _ := p = .statelessA
  authenticatedTarget rx c := rx = ⟨4⟩ ∧ c = continuation k
  freshPerRun := true
  evaluated s r id := s = slot .opq ∧ r = ⟨3⟩ ∧ id = ⟨33⟩
  independentOrCharged _ _ id := id = ⟨33⟩
  installedIdentifier _ _ _ := ⟨33⟩
  rechecked i _ g := i = ⟨7⟩ ∧ g = old k
  unusedBefore i _ := i = ⟨7⟩
  consumedAt i _ := i = ⟨7⟩

theorem bothPlacements (k : ChangeKind) (p : Placement) :
    BoundContinuation (placement k p) ⟨7⟩ ⟨100⟩ ⟨4⟩ (target .opq k) (continuation k) ∧
    ¬ BoundContinuation (placement k p) ⟨7⟩ ⟨110⟩ ⟨4⟩ (target .opq k) (continuation k) ∧
    ¬ BoundContinuation (placement k p) ⟨7⟩ ⟨100⟩ ⟨4⟩
      {target .opq k with run := ⟨4⟩} (continuation k) := by
  cases p <;> cases k <;> unfold BoundContinuation <;> dsimp only [placement] <;> decide +kernel

def credential (f : Factor) (k : ChangeKind) (commit : Bool) : CredentialView where
  honest _ p := p = peer 0
  writeAt i w x := commit = true ∧ i = ⟨7⟩ ∧ w = ⟨20⟩ ∧ x = target f k
  before _ s := if s = slot f then (old k).map (fun g => (g, ⟨8⟩)) else none
  after _ s := if s = slot f then
    (if commit then some (⟨1⟩, ⟨9⟩) else (old k).map (fun g => (g, ⟨8⟩))) else none
  otherCause _ _ := False
  otherAuthorized _ _ := False
  validRegistration _ p := p = peer 0
  continuation := placement k .serverB
  authorizedAtCommit i a := i = ⟨7⟩ ∧ a = authority k
  wholeRun s sl r := s = sid 0 ∧ sl = slot f ∧ r = ⟨3⟩
  grantBinding _ := (⟨0⟩, ⟨0⟩, ⟨0⟩)
  concludingReceipt _ := ⟨4⟩
  validatedBytes _ _ := ⟨[9]⟩
  storedBytes _ _ := ⟨[9]⟩
  validatedCredentialId _ := ⟨12⟩
  installedCredentialId _ _ := ⟨12⟩
  permanentBlock _ sub := k = .recovery ∧ sub = subject f
  seenGeneration _ s g := s = slot f ∧ old k = some g
  belongs _ sub := sub = subject f
  usableAfter _ _ := commit = false
  freeBefore _ a := a = authority k
  spentAfter _ a := commit = true ∧ a = authority k
  validated _ p s r kind recId :=
    p = peer 0 ∧ s = slot f ∧ r = ⟨3⟩ ∧ kind = k ∧ recId = ⟨9⟩
  linked id p s r kind := id = ⟨6⟩ ∧ p = peer 0 ∧ s = slot f ∧ r = ⟨3⟩ ∧ kind = k
  applies g p s kind := g = ⟨0⟩ ∧ p = peer 0 ∧ s = slot f ∧ kind = k
  principal _ := ⟨0⟩
  grantClock _ := ⟨100⟩
  serverClock _ := ⟨100⟩
  live _ s := s = sid 0 ∧ k = .update
  completeTask task p s r recId :=
    task = ⟨1⟩ ∧ p = peer 0 ∧ s = slot f ∧ r = ⟨3⟩ ∧ recId = ⟨9⟩
  boundCredential _ := ⟨14⟩
  abandonedFinal _ s := s = sid 0
  finalFor _ _ _ := False
  erasedAsRequired _ s := s = sid 0
  rolledBackOnLoss _ _ := False
  independentEffects _ p s _ := p = peer 0 ∧ s = slot f
  optional _ := True
  appliesTo _ s := s = slot f
  replacementPower _ := False
  eligibleAfter _ p := p ≠ peer 0

def localAt (id : Occurrence) : Local :=
  let c := id.val % 2
  ⟨⟨if id.val = 6 ∨ id.val = 7 then 1 else 0⟩, peer c,
   ⟨if id.val = 6 ∨ id.val = 7 then 4+c else c⟩, ⟨0⟩⟩

def isolation (revoked displaced : Bool) : IsolationView where
  transition _ id ep c r := id = ⟨8⟩ ∧ ep = ⟨0⟩ ∧ c = ⟨0⟩ ∧ r = ⟨0⟩
  causeReceipt _ := none
  localCause id := id = ⟨8⟩
  inForce _ _ _ := ⟨0⟩
  oneFAAddressBinding id c := (localAt id).peer.ctx = c
  twoFAFresh _ := True
  trusted _ _ c d := c ≠ d
  localOf := localAt
  uses id _ obj := obj = ⟨id.val % 2⟩
  resolved _ _ _ _ obj c r := c.val = obj.val ∧ r.val = obj.val
  actualKey id _ key := key.val = id.val % 2
  configuredKey l _ key := key.val = l.peer.ctx.val
  bound id l := l = localAt id
  reliesSolelyOn _ _ := False
  scopedCause id ep c r := id = ⟨8⟩ ∧ ep = ⟨0⟩ ∧ c = ⟨0⟩ ∧ r = ⟨0⟩
  clock _ := ⟨100⟩
  before _ _ c _ := if c = ⟨0⟩ then ⟨[0]⟩ else ⟨[1]⟩
  afterCause _ _ c _ := if c = ⟨0⟩ then ⟨[2]⟩ else ⟨[1]⟩
  affectedRegistration _ r := r = ⟨0⟩
  affectedSession _ s := s = sid 0
  registrationState _ r b := if b && r == ⟨0⟩ then ⟨[2]⟩ else ⟨[1]⟩
  sessionState _ s b := if b && s == sid 0 then ⟨[2]⟩ else ⟨[1]⟩
  revocation _ := revoked = true
  displacement _ := displaced = true

/-- Abstract suite identifiers. CSK=0, SSK=1, ephemeral=2, recipient=3,
    direct=4, derivation=5, credential=6. Curves are symbolic labels. -/
def suiteFor (mixed : Bool) (role : KeyRole) : Suite :=
  let curve := if mixed && (role.val == 0 || role.val == 6) then 256 else 384
  match role.val with
  | 4 => ⟨role, ⟨4⟩, ⟨1⟩, none, some ⟨1⟩, none⟩
  | 5 => ⟨role, ⟨5⟩, ⟨1⟩, none, none, some ⟨0⟩⟩
  | _ => ⟨role, ⟨curve⟩, ⟨0⟩, some ⟨curve⟩, none, none⟩

def envelopeRoles (s : Selection) : List KeyRole :=
  let signer : KeyRole := if s.direction = .request then ⟨0⟩ else ⟨1⟩
  if s.mode = .one then [signer, ⟨2⟩, ⟨3⟩] else [signer, ⟨4⟩, ⟨5⟩]

def suiteView (sel : Selection) (mixed bad : Bool) (roles : List KeyRole) : SuiteView where
  stageRoles _ _ _ := ⟨roles⟩
  authenticatedThrough _ _ _ ver := ver = sel.version
  resolvedKey _ role := ⟨role.val⟩
  trustedKey _ _ role := ⟨role.val⟩
  partner _ role := some ⟨role.val + 1⟩
  trustedPartner _ _ role := some ⟨role.val + 1⟩
  honest _ endpoint ctx := endpoint = sel.receiver ∧ ctx = sel.ctx
  applied _ _ := sel
  configured _ s := s = sel
  required _ _ := ⟨roles⟩
  expected _ _ role := some (suiteFor mixed role)
  actual _ role :=
    some (if bad then { suiteFor mixed role with alg := ⟨999⟩ } else suiteFor mixed role)
  uniqueInterpretation _ _ := True
  headerType _ _ := True
  contentType _ _ := True
  identifier _ _ := True
  protectedMode _ _ m := m = sel.mode
  parameters _ _ := True
  agreement _ role := role.val = 2 ∨ role.val = 3
  compatible _ _ := True
  pointValid _ _ := True
  ke3Receipt _ := ⟨0⟩
  completed _ rx := rx = ⟨0⟩

def view (f : Factor) (k : ChangeKind) (commit : Bool) : View :=
  ⟨credential f k commit, isolation false false, suiteView default false false []⟩

def sel (f : Option Factor) (dir : Direction) : Selection :=
  ⟨⟨if dir = .request then 0 else 1⟩, ⟨0⟩, ⟨0⟩, if f.isSome then .two else .one,
    dir, ⟨if f.isSome then 1 else 0⟩, f.map mechanism⟩

def setupBinding (f : Factor) : Binding :=
  ⟨subject f, ⟨2⟩, ⟨1⟩, ⟨1⟩, ⟨100⟩, ⟨105⟩, ⟨2⟩, ⟨10⟩⟩

def q (m : Mode) (c : Nat) : Request :=
  ⟨peer c, ⟨c⟩, if m = .two then some (sid c) else none, m,
    ⟨if m = .two then 1 else 0⟩, ⟨4⟩, ⟨[1]⟩, ⟨[2]⟩, ⟨[3]⟩, ⟨100⟩⟩

def resp (m : Mode) (cl : ResponseClass) (c : Nat) : Response :=
  ⟨peer c, ⟨c + 10⟩, if m = .two then some (sid c) else none, m, ⟨4⟩,
    cl, ⟨[1]⟩, ⟨[2]⟩, ⟨100⟩⟩

def reqRx (n : Nat) : Event := .RequestReceived ⟨0⟩ ⟨n⟩ ⟨[65]⟩
def respRx (n : Nat) : Event := .ResponseReceived ⟨0⟩ ⟨n⟩ ⟨[66]⟩

def sampleChange (f : Factor) (k : ChangeKind) (commit : Bool) : History :=
  let x := target f k
  fixture [
    if k = .update then .FactorCompleted (subject f) ⟨2⟩ ⟨1⟩ ⟨2⟩
    else .OobAuthorized (slot f) ⟨0⟩ ⟨0⟩ k ⟨0⟩ ⟨110⟩,
    if k = .update then .SessionCreated (sid 0) (setupBinding f)
    else .TrustChecked ⟨0⟩ ⟨0⟩ default ⟨0⟩ true,
    .ChangeStarted (peer 0) (slot f) ⟨3⟩ k (old k) (some x.auth),
    if mechanism f = .fido then .RegistrationChallenge (peer 0) (slot f) ⟨3⟩ ⟨3⟩ ⟨110⟩
    else .TrustChecked ⟨0⟩ ⟨1⟩ default ⟨1⟩ true,
    reqRx 0,
    if mechanism f = .fido then .RegistrationVerified ⟨4⟩ (peer 0) (slot f) ⟨3⟩ ⟨3⟩ ⟨14⟩ true
    else .SigVerified ⟨4⟩ (peer 0) ⟨0⟩ ⟨0⟩ ⟨[3]⟩ true,
    .ServiceAccepted ⟨4⟩ { q x.mode 0 with type := ⟨2⟩ } (some ⟨1⟩) ⟨100⟩,
    if commit then x.event else .ChangeClosed (peer 0) (slot f) ⟨3⟩ k .cancel]

theorem at_row {t : History} {i : Index} {id : Occurrence} {e : Event}
    (h : t.rows[i.val]? = some ⟨i, id, e⟩) : Has t i id e :=
  List.mem_of_getElem? h

theorem install_antecedents (f : Factor) (k : ChangeKind) :
    InstallAt (view f k true) ⟨7⟩ (peer 0) (slot f) ⟨1⟩ ⟨9⟩ ∧
    CommitAt (view f k true) (sampleChange f k true) ⟨7⟩ ⟨7⟩ (target f k) := by
  refine ⟨⟨rfl, ⟨20⟩, target f k, ⟨rfl, rfl, rfl, rfl⟩, rfl, rfl, rfl, rfl⟩, rfl, ?_⟩
  exact List.mem_cons_of_mem _ (List.mem_cons_of_mem _ (List.mem_cons_of_mem _
    (List.mem_cons_of_mem _ (List.mem_cons_of_mem _ (List.mem_cons_of_mem _
      (List.mem_cons_of_mem _ (List.mem_cons_self ..)))))))

theorem failure_antecedent (f : Factor) (k : ChangeKind) :
    FailedAt (view f k false) (sampleChange f k false) ⟨7⟩ ⟨7⟩ (peer 0) (slot f) ⟨3⟩ k .cancel ∧
    (view f k false).change.after ⟨7⟩ (slot f) = (view f k false).change.before ⟨7⟩ (slot f) := by
  refine ⟨⟨rfl, by decide, ?_⟩, rfl⟩
  exact List.mem_cons_of_mem _ (List.mem_cons_of_mem _ (List.mem_cons_of_mem _
    (List.mem_cons_of_mem _ (List.mem_cons_of_mem _ (List.mem_cons_of_mem _
      (List.mem_cons_of_mem _ (List.mem_cons_self ..)))))))

theorem predecessor_check (f : Factor) (k : ChangeKind) :
    Predecessor (view f k true) (sampleChange f k true) ⟨7⟩ (target f k) := by
  cases k
  · exact ⟨by simp [view, credential, target, old], ⟨rfl, rfl, rfl, rfl⟩,
      ⟨0⟩, ⟨0⟩, ⟨0⟩, ⟨110⟩, by decide, at_row rfl, rfl, (by decide : 100 < 110), rfl⟩
  · exact ⟨⟨⟨8⟩, by simp [view, credential, target, old]⟩, rfl, ⟨rfl, rfl⟩, ⟨rfl,rfl,rfl⟩,
      ⟨1⟩, ⟨1⟩, setupBinding f, by decide, at_row rfl, rfl,
      (by decide : 100 < 105), ⟨rfl, rfl, rfl, rfl, rfl⟩,
      ⟨0⟩, ⟨0⟩, by decide, at_row rfl⟩
  · exact ⟨⟨⟨8⟩, by simp [view, credential, target, old]⟩, ⟨rfl, rfl⟩,
      ⟨rfl, rfl, rfl, rfl⟩, ⟨0⟩, ⟨0⟩, ⟨0⟩, ⟨110⟩, by decide, at_row rfl,
      rfl, (by decide : 100 < 110), rfl⟩

theorem registration_check (f : Factor) (k : ChangeKind) :
    RegistrationCheck (view f k true) (sampleChange f k true) ⟨7⟩ ⟨7⟩ (target f k) := by
  intro hf
  refine ⟨⟨3⟩, ⟨3⟩, ⟨5⟩, ⟨5⟩, ⟨4⟩, ⟨3⟩, ⟨110⟩, by decide, by decide,
    ?_, ?_, rfl, ⟨⟨4⟩, by decide, .inl ⟨⟨0⟩, ⟨0⟩, ⟨[65]⟩, at_row rfl⟩⟩, ?_⟩
  · cases f <;> first | contradiction | exact at_row rfl
  · cases f <;> first | contradiction | exact at_row rfl
  · exact (by decide : 100 < 110)

def lift (f : Factor) := Life.lift (subject f) ⟨1⟩ ⟨7⟩
def revoke := Life.revoke (peer 0) ⟨7⟩
def replaceSession := Life.admitNew (peer 0) ⟨1⟩ ⟨9⟩ ⟨[sid 0]⟩

def dual (f : Option Factor) (cl : ResponseClass) : List Event :=
  let m := (sel f .request).mode
  [reqRx 0, reqRx 1, .ServiceAccepted ⟨0⟩ (q m 0) none ⟨100⟩,
   .ServiceAccepted ⟨1⟩ (q m 1) none ⟨100⟩, respRx 0, respRx 1,
   .ResponseAcceptedAndConsumed ⟨4⟩ ⟨0⟩ (resp m cl 0) ⟨100⟩,
   .ResponseAcceptedAndConsumed ⟨5⟩ ⟨1⟩ (resp m cl 1) ⟨100⟩]

def unlockTrace := fixture [.Lock (subject .opq) ⟨1⟩ none, (lift .opq).event,
  .BudgetReopened (subject .opq) ⟨0⟩ ⟨⟨0⟩,2,0⟩ ⟨⟨0⟩,2,1⟩]

/-- At the terminal commit, admission points at a different observation in
    the same commit, namely the new session. All terminations share its index. -/
def terminal (f : Factor) (paired displaced : Bool) : History :=
  let prior := if paired then dual (some f) .success
    else [.SessionCreated (sid 0) (setupBinding f)]
  let fresh := { setupBinding f with run := ⟨4⟩, key := ⟨11⟩, transcript := ⟨4⟩ }
  let obs : List Row := if displaced then
    [⟨⟨8⟩, ⟨9⟩, .SessionCreated ⟨⟨0⟩, 1⟩ fresh⟩, ⟨⟨8⟩, ⟨8⟩, replaceSession.event⟩]
    else [⟨⟨8⟩, ⟨8⟩, revoke.event⟩]
  ⟨(fixture prior).rows ++ obs ++ [⟨⟨8⟩, ⟨10⟩, .SessionEnded (sid 0) ⟨1⟩ ⟨100⟩⟩]⟩

theorem terminal_seen (f : Factor) (paired displaced : Bool) :
    Has (terminal f paired displaced) ⟨8⟩ ⟨8⟩
      (if displaced then replaceSession.event else revoke.event) := by
  cases displaced <;> simp [Has, terminal]

theorem optional_antecedents (f : Factor) :
    LifeAt (view f .update false) (terminal f false false) ⟨8⟩ ⟨8⟩ (peer 0) (slot f) revoke ∧
    LifeAt (view f .update false) (terminal f false true) ⟨8⟩ ⟨8⟩ (peer 0) (slot f)
      replaceSession ∧
    LifeAt (view .opq .update false) unlockTrace
      ⟨1⟩ ⟨1⟩ (peer 0) (slot .opq) (lift .opq) :=
  ⟨⟨rfl, trivial, rfl, terminal_seen f false false⟩, ⟨rfl, trivial, rfl, terminal_seen f false true⟩,
    ⟨rfl, trivial, rfl, at_row rfl⟩⟩

theorem paired_contexts (f : Option Factor) (cl : ResponseClass) :
    let a := view (f.getD .opq) .first false
    let h := fixture (dual f cl)
    let m := (sel f .request).mode
    BindingAt a h ⟨2⟩ ⟨2⟩ (.ServiceAccepted ⟨0⟩ (q m 0) none ⟨100⟩) (localAt ⟨2⟩) ⟨1⟩ ∧
    BindingAt a h ⟨3⟩ ⟨3⟩ (.ServiceAccepted ⟨1⟩ (q m 1) none ⟨100⟩) (localAt ⟨3⟩) ⟨0⟩ ∧
    BindingAt a h ⟨6⟩ ⟨6⟩ (.ResponseAcceptedAndConsumed ⟨4⟩ ⟨0⟩ (resp m cl 0) ⟨100⟩)
      (localAt ⟨6⟩) ⟨1⟩ ∧
    BindingAt a h ⟨7⟩ ⟨7⟩ (.ResponseAcceptedAndConsumed ⟨5⟩ ⟨1⟩ (resp m cl 1) ⟨100⟩)
      (localAt ⟨7⟩) ⟨0⟩ := by
  dsimp only
  have different : (⟨0⟩ : Ctx) ≠ ⟨1⟩ := by decide
  exact ⟨⟨rfl, different, different, at_row rfl, rfl⟩,
    ⟨rfl, Ne.symm different, Ne.symm different, at_row rfl, rfl⟩,
    ⟨rfl, different, different, at_row rfl, rfl⟩,
    ⟨rfl, Ne.symm different, Ne.symm different, at_row rfl, rfl⟩⟩

def causeView (f : Factor) (r d : Bool) :=
  { view f .update (!r && !d) with isolation := isolation r d }

def otherPreserved (v : View) := ∀ family,
  v.isolation.before ⟨8⟩ ⟨100⟩ ⟨1⟩ family = v.isolation.afterCause ⟨8⟩ ⟨100⟩ ⟨1⟩ family

theorem context_state (f : Factor) :
    let changes := fun e => fixture (dual (some f) .success ++ [e])
    let testScope := fun (r d : Bool) e =>
      ScopeAt (causeView f r d) (if r || d then terminal f true d else changes e) ⟨8⟩ ⟨8⟩ e
      ⟨0⟩ ⟨0⟩ ⟨1⟩ ⟨0⟩
    testScope false false (target f .update).event ∧
    testScope true false revoke.event ∧ testScope false true replaceSession.event ∧
    ∀ r d, otherPreserved (causeView f r d) := by
  dsimp only
  have different : (⟨0⟩ : Ctx) ≠ ⟨1⟩ := by decide
  exact ⟨⟨different, different, at_row rfl, rfl, rfl, rfl, rfl⟩,
    ⟨different, different, terminal_seen f true false, rfl, rfl, rfl, rfl⟩,
    ⟨different, different, terminal_seen f true true, rfl, rfl, rfl, rfl⟩, fun _ _ _ => rfl⟩

def selectedView (s : Selection) (mixed bad : Bool) (roles : List KeyRole) :=
  { view .opq .first false with suite := suiteView s mixed bad roles }

def actualCheck (s : Selection) (mixed : Bool) (role : KeyRole) : Event :=
  .SuiteChecked ⟨0⟩ s.version role (suiteFor mixed role) (suiteFor mixed role) true

def accepted (s : Selection) (cl : ResponseClass) : Event :=
  match s.direction with
  | .request => .ServiceAccepted ⟨0⟩ (q s.mode 0) none ⟨100⟩
  | .response => .ResponseAcceptedAndConsumed ⟨0⟩ ⟨0⟩ (resp s.mode cl 0) ⟨100⟩

def envelope (s : Selection) (cl : ResponseClass) (mixed : Bool) : History :=
  fixture ([if s.direction = .request then reqRx 0 else respRx 0] ++
    (envelopeRoles s).map (actualCheck s mixed) ++ [accepted s cl])

theorem envelope_antecedents (f : Option Factor) (cl : ResponseClass) (mixed : Bool)
    (dir : Direction) :
    let s := sel f dir
    let a := selectedView s mixed false (envelopeRoles s)
    let h := envelope s cl mixed
    AcceptAt a h ⟨4⟩ ⟨4⟩ ⟨0⟩ (accepted s cl) s ∧ Received h ⟨0⟩ ⟨4⟩ := by
  cases dir <;> cases f <;> dsimp only
  all_goals refine ⟨⟨at_row rfl, rfl, rfl, rfl, rfl⟩, ⟨0⟩, by decide, ?_⟩
  all_goals first
    | exact .inl ⟨⟨0⟩, ⟨0⟩, ⟨[65]⟩, at_row rfl⟩
    | exact .inr ⟨⟨0⟩, ⟨0⟩, ⟨[66]⟩, at_row rfl⟩

theorem envelope_role_map (s : Selection) (cl : ResponseClass) (mixed : Bool) :
    let a := selectedView s mixed false (envelopeRoles s)
    let h := envelope s cl mixed
    ∀ role, role ∈ a.suite.required ⟨4⟩ s →
      ∃ j check, j < (⟨4⟩ : Index) ∧ Has h j check (actualCheck s mixed role) := by
  dsimp only
  intro role hr
  change role ∈ envelopeRoles s at hr
  unfold envelopeRoles at hr
  dsimp only at hr
  split at hr <;> rename_i hm
  all_goals
    simp only [List.mem_cons, List.not_mem_nil, or_false] at hr
    rcases hr with h | h | h
    all_goals
      subst role
      unfold envelope envelopeRoles
      simp only [hm, ite_true, ite_false]
    · exact ⟨⟨1⟩, ⟨1⟩, by decide, at_row rfl⟩
    · exact ⟨⟨2⟩, ⟨2⟩, by decide, at_row rfl⟩
    · exact ⟨⟨3⟩, ⟨3⟩, by decide, at_row rfl⟩

def factorRole (f : Factor) : KeyRole := if mechanism f = .fido then ⟨6⟩ else ⟨5⟩

def factorDecision (f : Factor) (registration : Bool) : Event :=
  if mechanism f = .fido then
    if registration then .RegistrationVerified ⟨0⟩ (peer 0) (slot f) ⟨3⟩ ⟨1⟩ ⟨14⟩ true
    else .AssertionAccepted ⟨0⟩ (subject f) ⟨3⟩ ⟨1⟩ ⟨14⟩ ⟨0⟩ ⟨0⟩ true true
  else .KE3Checked (subject f) ⟨3⟩ true

def factorSelection (f : Factor) : Selection :=
  { sel none .request with mechanism := some (mechanism f), service := ⟨2⟩ }

def factorChecks (f : Factor) (mixed registration : Bool) : History :=
  let s := factorSelection f
  fixture [reqRx 0, actualCheck s mixed ⟨0⟩, actualCheck s mixed ⟨2⟩,
    actualCheck s mixed ⟨3⟩, actualCheck s mixed (factorRole f),
    factorDecision f registration]

theorem factor_antecedents (f : Factor) (mixed registration : Bool) :
    let s := factorSelection f
    let a := selectedView s mixed false [⟨0⟩, ⟨2⟩, ⟨3⟩, factorRole f]
    let h := factorChecks f mixed registration
    AcceptAt a h ⟨5⟩ ⟨5⟩ ⟨0⟩ (factorDecision f registration) s ∧
    Has h ⟨4⟩ ⟨4⟩ (actualCheck s mixed (factorRole f)) := by
  cases f <;> cases registration <;> exact ⟨⟨at_row rfl, rfl, rfl, rfl, rfl⟩, at_row rfl⟩

def mismatch : History :=
  let s := sel none .request
  let required := suiteFor false ⟨0⟩
  fixture [reqRx 0, .SuiteChecked ⟨0⟩ s.version ⟨0⟩ { required with alg := ⟨999⟩ }
    required false, .Rejected ⟨0⟩ ⟨0⟩ ⟨0⟩]

theorem mismatch_antecedent :
    let s := sel none .request
    let a := selectedView s false true (envelopeRoles s)
    InvalidAt a mismatch ⟨2⟩ ⟨0⟩ s ∧
    Has mismatch ⟨2⟩ ⟨2⟩ (.Rejected ⟨0⟩ ⟨0⟩ ⟨0⟩) ∧
    (∀ i oid c h, ¬ Has mismatch i oid (.Dispatch ⟨0⟩ c h)) := by
  dsimp only
  refine ⟨⟨⟨⟨0⟩, by decide, .inl ⟨⟨0⟩, ⟨0⟩, ⟨[65]⟩, at_row rfl⟩⟩,
    rfl, rfl, ⟨rfl, rfl⟩, ?_⟩, at_row rfl, ?_⟩
  · intro profile
    obtain ⟨x, ex, _, ac, _⟩ := profile.2.2 ⟨0⟩ (by decide)
    have h := Option.some.inj ex
    subst x
    contradiction
  · intro i oid c h
    simp [Has, mismatch, fixture, List.zipIdx, reqRx]

/-- Both remaining G8a event forms need a receipt adapter. -/
theorem local_creation_change (f : Factor) :
    let a := view f .update true
    let h := fixture [reqRx 0, reqRx 1, .SessionCreated (sid 0) (setupBinding f),
      reqRx 0, (target f .update).event]
    BindingAt a h ⟨2⟩ ⟨2⟩ (.SessionCreated (sid 0) (setupBinding f)) (localAt ⟨2⟩) ⟨1⟩ ∧
    BindingAt a h ⟨4⟩ ⟨4⟩ (target f .update).event (localAt ⟨4⟩) ⟨1⟩ := by
  have different : (⟨0⟩ : Ctx) ≠ ⟨1⟩ := by decide
  exact ⟨⟨rfl, different, different, at_row rfl, rfl⟩,
    ⟨rfl, different, different, at_row rfl, rfl⟩⟩

theorem envelope_observation (f : Option Factor) (mixed : Bool) (dir : Direction) :
    let s := sel f dir
    let a := selectedView s mixed false (envelopeRoles s)
    let e := Event.EnvelopeChecked ⟨0⟩ s.version (some (peer 0)) (some s.mode)
      (if f.isSome then some (sid 0) else none) ⟨[65]⟩ true
    let h := fixture ([if dir = .request then reqRx 0 else respRx 0] ++
      (envelopeRoles s).map (actualCheck s mixed) ++ [e])
    AcceptAt a h ⟨4⟩ ⟨4⟩ ⟨0⟩ e s := by
  cases dir <;> cases f <;> exact ⟨at_row rfl, rfl, rfl, rfl, rfl⟩

theorem localTransition :
    let a := isolation false false
    a.transition ⟨8⟩ ⟨8⟩ ⟨0⟩ ⟨0⟩ ⟨0⟩ ∧ a.causeReceipt ⟨8⟩ = none ∧
    a.localCause ⟨8⟩ ∧ a.trusted ⟨8⟩ ⟨0⟩ ⟨0⟩ ⟨1⟩ := by
  dsimp only [isolation]
  decide

theorem earlyStage :
    let s := sel none .request
    let a := selectedView s false false (envelopeRoles s)
    let e := Event.SigVerified ⟨0⟩ (peer 0) ⟨0⟩ ⟨0⟩ ⟨[1]⟩ true
    let h := fixture [reqRx 0, e, .Rejected ⟨0⟩ ⟨1⟩ ⟨1⟩]
    AcceptAt a h ⟨1⟩ ⟨1⟩ ⟨0⟩ e s ∧ stage e = .inner ∧
    a.suite.authenticatedThrough ⟨1⟩ s.receiver s.ctx s.version ∧
    Has h ⟨2⟩ ⟨2⟩ (.Rejected ⟨0⟩ ⟨1⟩ ⟨1⟩) :=
  ⟨⟨at_row rfl, rfl, rfl, rfl, rfl⟩, rfl, rfl, at_row rfl⟩

end Witness
end Statements.W789
