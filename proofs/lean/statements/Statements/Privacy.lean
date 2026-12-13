import Statements.Transport
import Statements.TransportCases

/-!
W1.8 • G3 and G6. Typed statements over external executions, views,
deduction, and probability laws. No transition relation or cryptographic
semantics are introduced here. The fixtures below check finite projections.
-/
namespace Statements
namespace Privacy

structure Resources where
  securityParameter : Nat
  time : Nat
  users : Nat
  contexts : Nat
  keys : Nat
  messageLengths : List Nat
  lifetime : Nat
  queries : List Nat

/-- Notation supplied by the eventual probability library. The law includes
all endpoint, policy, environment and observer randomness. -/
structure Law (Ω : Type) (R : Type) where
  support : Ω → Prop
  inhabitedSupport : ∃ w, support w
  probability : (Ω → Prop) → R

inductive SecretSort where
  | oneCek | established | derivedCek | serviceData
  deriving DecidableEq

inductive Class where
  | request | response (result : ResponseClass)
  deriving DecidableEq

def Class.direction : Class → Direction
  | .request => .request
  | .response _ => .response

/-- Request and emission references are occurrence identities, not nonces. -/
structure Channel where
  peer : Peer
  mode : Mode
  mechanism : Option Mechanism
  run : Option Run
  session : Option Session
  task : Task
  service : TypeId
  kind : Class
  request : Occurrence
  send : Occurrence
  clientEnd : Endpoint
  serverEnd : Endpoint
  lineage : List KeyRef
  suites : List Suite
  recipients : List Endpoint
  observer : Observer
  schedule : Schedule
  horizon : Index

def shape (x : Channel) : Bool :=
  x.clientEnd != x.serverEnd &&
  (match x.mode with
  | .one => x.mechanism.isNone && x.run.isNone && x.session.isNone
  | .two => x.mechanism.isSome && x.run.isSome && x.session.isSome &&
            x.session.any (fun s => s.ctx == x.peer.ctx))

/-- Each case declares its own approved exposure profile. The 1FA recipient
is determined by direction. No branch exposes that recipient's static key. -/
inductive Later where
  | senderSigning (recipientAgreement : KeyRef)
  | opaqueAKE (snapshot : Finset Term)
  | fidoSigning

structure Cleanup where
  completed : Index
  clientErase : Index
  serverErase : Index
  clientObs : Occurrence
  serverObs : Occurrence
  object : ObjectRef
  material : MaterialClass
  key : Option KeyRef
  exposed : Index
  branch : Later

/-- The selected material must be erased locally at *both* ends. Additional
material and per-endpoint cutoffs are supplied by the profile contract. -/
def cleanupOK (x : Channel) (h : History) (l : Cleanup) : Prop :=
  l.clientObs ≠ l.serverObs ∧
  Has h l.clientErase l.clientObs (.Erase x.clientEnd l.object l.material l.key) ∧
  Has h l.serverErase l.serverObs (.Erase x.serverEnd l.object l.material l.key) ∧
  l.completed < l.exposed ∧ l.clientErase < l.exposed ∧ l.serverErase < l.exposed ∧
  l.exposed ≤ x.horizon ∧
  h.rows.any (fun r => r.idx == l.exposed &&
    match r.event with
    | .LongTermExposure _ target keys _ => target.ctx == x.peer.ctx && !keys.items.isEmpty
    | _ => false) = true ∧
  match l.branch with
  | .senderSigning _ => x.mode = .one
  | .opaqueAKE snap => x.mechanism = some .opq ∧
      h.rows.any (fun r => decide (l.clientErase < r.idx ∧ l.serverErase < r.idx ∧
        l.completed < r.idx ∧ r.idx ≤ x.horizon) && r.event == .DBLeak x.peer.ctx snap) = true
  | .fidoSigning => x.mechanism = some .fido

/-- Contract inputs, independent of the success of any deduction or
distinguisher. The alias cut includes the entire pre-test history.
The ordinary branch permits an in-transit envelope. -/
structure ScheduleContract where
  honestThroughExchange : Channel → History → Prop
  noMatchingRevealOrDirectReturn : Channel → History → Prop
  admittedHistory : Channel → History → Prop
  matchedCompleted : Channel → History → Cleanup → Prop
  allRequiredErasures : Channel → History → Cleanup → Prop
  sharedRecipientKey : Channel → Bool
  depwdSeparation : Channel → History → Prop
  senderOnlyWithRecipientProtected : Channel → History → KeyRef → Prop
  opaqueForwardProfile : Channel → History → Finset Term → Prop
  fidoAuthenticatedEphemeralProfile : Channel → History → Prop

def scheduled (rules : ScheduleContract) (x : Channel) (h : History)
    (late : Option Cleanup) : Prop :=
  shape x = true ∧ rules.honestThroughExchange x h ∧
  rules.noMatchingRevealOrDirectReturn x h ∧ rules.admittedHistory x h ∧
  match late with
  | none => True
  | some l =>
    cleanupOK x h l ∧ rules.matchedCompleted x h l ∧ rules.allRequiredErasures x h l ∧
    match l.branch with
    | .senderSigning key => rules.senderOnlyWithRecipientProtected x h key ∧
        (x.kind.direction = .response → rules.sharedRecipientKey x = true →
          rules.depwdSeparation x h)
    | .opaqueAKE snap => rules.opaqueForwardProfile x h snap
    | .fidoSigning => rules.fidoAuthenticatedEphemeralProfile x h

/-- The adapter supplies the whole accumulated public view as Observation
events in commit order, including all permitted and actual disclosures.
An Erase or a proof annotation contributes no extra term. -/
def view (initial : List Term) (o : Observer) (h : History) (u : Index) : List Term :=
  initial ++ h.rows.filterMap fun row =>
    match row.event with
    | .Observation who _ value =>
        if who = o ∧ row.idx ≤ u then some value else none
    | _ => none

structure Symbolic where
  rules : ScheduleContract
  initial : Observer → List Term
  derives : List Term → Term → Prop
  freshKeyOrPrivateData : Channel → History → SecretSort → Term → Index → Prop
  honestMatchingEstablishment : Channel → History → Prop
  eligibleFactorHistory : Channel → History → Prop
  noExplicitExport : Channel → Term → Prop
  -- L733. Actual wrapping input, session key, export key and optional separate CEK.
  -- Honesty at the wrapping operation, independent of subsequent compromise.
  honestWrapAt : Channel → History → Prop
  opaqueWrap : Channel → History → Term → Term → Term → Option Term → Prop

def wrapOK (used session exported : Term) (derived : Option Term) :=
  used ≠ exported ∧ (match derived with
    | none => used = session
    | some cek => used = cek ∧ cek ≠ session)

def sortOK (x : Channel) : SecretSort → Prop
  | .oneCek => x.mode = .one
  | .established | .derivedCek => x.mode = .two
  | .serviceData => True

def secretEligible (s : Symbolic) (h : History) (x : Channel) (late : Option Cleanup)
    (kind : SecretSort) (v : Term) (born : Index) : Prop :=
  scheduled s.rules x h late ∧ sortOK x kind ∧ born ≤ x.horizon ∧
  s.freshKeyOrPrivateData x h kind v born ∧ v ∉ s.initial x.observer ∧
  s.noExplicitExport x v ∧ (x.mode = .two →
    s.honestMatchingEstablishment x h ∧ s.eligibleFactorHistory x h)

/-- Only the independent disclosure schedule is compared here. Full
observations, including IVs, ciphertexts, policy effects, errors and later
exchanges, remain inputs to the observer in each experiment. -/
structure Test where
  id : TestId
  channel : Channel
  late : Option Cleanup
  left : Bytes
  right : Bytes
  selection : Row
  binding : Row
  emission : Row

def sent (field : Bytes → Option Bytes) (x : Channel) (v : Bytes) (e : Event) : Bool :=
  match x.kind, e with
  | .request, .ClientSend q _ _ =>
      q.peer == x.peer && q.mode == x.mode && q.session == x.session &&
      q.type == x.service && field q.data == some v && x.request == x.send
  | .response k, .ServerResponseSent rx a _ _ =>
      a.peer == x.peer && a.mode == x.mode && a.session == x.session &&
      a.class == k && field a.data == some v && rx == x.request
  | _, _ => false

/-- The test references an actual send, even when the session is reused.
The adapter supplies the private-field projection of the data bytes. -/
def selected (field : Bytes → Option Bytes) (h : History) (b : Bool) (t : Test) : Bool :=
  let x := t.channel
  shape x && t.left != t.right && t.left.val.length == t.right.val.length &&
  h.rows.contains t.selection && h.rows.contains t.emission && h.rows.contains t.binding &&
  decide (t.selection.idx < t.emission.idx) && decide (t.emission.idx ≤ t.binding.idx) &&
  decide (t.binding.idx ≤ x.horizon) && t.emission.id == x.send &&
  t.selection.event == .TestSelected t.id x.peer x.kind.direction x.mode x.session
    t.left t.right x.observer x.schedule &&
  t.binding.event == .TestBound t.id x.send &&
  sent field x (if b then t.right else t.left) t.emission.event

structure Trial where
  history : History
  challenge : Test
  output : Bool

structure Interface where
  field : Bytes → Option Bytes
  resources : Resources
  profile : Profile
  observer : Observer
  rules : ScheduleContract
  boundedInteractive : Observer → Resources → Prop
  -- L710. The actual view includes future visible policy consequences.
  -- Equality is imposed only on the independent allowed disclosure function.
  observedThrough : History → Observer → Index → List Term
  actualOutputs : History → Observer → Index → List Term
  disclosures : History → List Term
  publicPrefix : History → Index → List Term
  permittedQuery : List Term → Resources → Scope → Prop
  respectsInterface : (List Term → Resources → Scope → Prop) → Trial → Prop
  allowedPair : List Term → Channel → Bytes → Bytes → Prop
  hypothetical : Trial → Bytes → History
  oneSelection : History → TestId → Prop
  honestWholeSendAndFollow : Bool → Trial → Prop

structure PrivacyGame extends Interface where
  R : Type
  experiment : Bool → Law Trial R
  absDifference : R → R → R
  le : R → R → Prop
  epsilon : Profile → Resources → R

/-- Both alternatives must be legal for the same service, scope,
prehistory and request. Restrict the interface, never filter outcomes
after observing a policy reaction. -/
def trialOK (g : Interface) (b : Bool) (w : Trial) : Prop :=
  let t := w.challenge
  let x := t.channel
  x.observer = g.observer ∧ selected g.field w.history b t = true ∧
  scheduled g.rules x w.history t.late ∧ g.oneSelection w.history t.id ∧
  g.allowedPair (g.publicPrefix w.history t.selection.idx) x t.left t.right ∧
  g.disclosures (g.hypothetical w t.left) = g.disclosures (g.hypothetical w t.right) ∧
  g.observedThrough w.history x.observer x.horizon = g.actualOutputs w.history x.observer x.horizon ∧
  g.respectsInterface g.permittedQuery w ∧ g.honestWholeSendAndFollow b w

def gameReady (g : PrivacyGame) : Prop :=
  g.boundedInteractive g.observer g.resources ∧
  ∀ b w, (g.experiment b).support w → trialOK g.toInterface b w

end Privacy

open Privacy

/-- G3s including the G3f variants. For fixed V, configuration and
contracts quantify over every admitted policy, observer and history. -/
def G3s (s : Symbolic) (h : History) : Prop :=
  (∀ (x : Channel) used session exported derived, x.mechanism = some .opq →
    s.honestWrapAt x h → s.opaqueWrap x h used session exported derived → wrapOK used session exported derived) ∧
  ∀ x late kind v born, secretEligible s h x late kind v born →
    ∀ i, born ≤ i → i ≤ x.horizon →
      ¬s.derives (view (s.initial x.observer) x.observer h i) v

/-- G3p. Variant and primitive assumptions parameterize g. No symbolic
deduction hypothesis enters the quantitative comparison. -/
def G3p (g : PrivacyGame) : Prop :=
  gameReady g →
  g.le (g.absDifference ((g.experiment true).probability (fun w => w.output = true))
                        ((g.experiment false).probability (fun w => w.output = true)))
       (g.epsilon g.profile g.resources)

namespace Privacy

/-- Fixed subject, alias set and passive disclosure. The prior information
contains both the visible terms and their separately specified coverage. -/
inductive KeyProfile where
  | dedicatedB | sharedA
  deriving DecidableEq

structure DeviceScope where
  subject : Subject
  key : KeyRef
  aliases : Finset KeyRef
  profile : Profile
  observer : Observer
  snapshot : Finset Term
  disclosed : Index
  disclosureId : Occurrence
  horizon : Index
  initial : List Term
  prior : Finset TermRef
  useProfile : KeyProfile
  agreementKey : KeyRef
  agreementAliases : Finset KeyRef

inductive DeviceRole where
  | agreement | depwd
  deriving DecidableEq

/-- L624. The provider reports a call and its output separately from
the symbolic view. No new wire event is introduced. -/
structure DeviceCall where
  idx : Index
  scope : Subject
  role : DeviceRole
  key : KeyRef
  input : TermRef
  result : Term
  source : Option Occurrence
  deriving DecidableEq

structure Separation where
  -- B requires independent keys. A requires all four API obligations.
  independentKeys : DeviceScope → Prop
  protectedTypedOnly : DeviceScope → History → Prop
  disjointScopedOneWayKDF : DeviceScope → Prop
  completeAliasInventory : DeviceScope → History → Prop
  independentInsiderKeys : DeviceScope → Prop
  allCallsAuthorizedAndRecorded : DeviceScope → History → Prop
  jointSecurity : DeviceScope → Resources → Prop

/-- A method's coverage can depend on its actual result and authorization
at call time. Repeated references and aliases are counted just once.
The symbolic deduction relation is deliberately absent from this API. -/
structure DeviceAPI where
  calls : DeviceScope → History → List DeviceCall
  method : Target → KeyRef → Method
  perCall : Method → Nat
  eligible : DeviceScope → Row → Bool
  outputs : DeviceScope → Target → KeyRef → TermRef → ResultClass → List TermRef

def coveredCall (api : DeviceAPI) (s : DeviceScope) (r : Row) : List TermRef :=
  match r.event with
  | .DepwdOp t k ref result =>
    if r.idx ≤ s.horizon ∧ k ∈ s.aliases ∧ api.eligible s r = true
    then (api.outputs s t k ref result).eraseDups
    else []
  | _ => []

def coverage (api : DeviceAPI) (s : DeviceScope) (h : History) : List TermRef :=
  (s.prior.items ++ h.rows.flatMap (coveredCall api s)).eraseDups

def perCallOK (api : DeviceAPI) (s : DeviceScope) (r : Row) : Bool :=
  match r.event with
  | .DepwdOp t k _ _ =>
      decide ((coveredCall api s r).length ≤ api.perCall (api.method t k))
  | _ => true

structure DeviceBound where
  api : DeviceAPI
  installedHonestThroughLeak : DeviceScope → History → Prop
  snapshotCoversGeneration : DeviceScope → Option SnapshotClass
  noExtractionOrEquivalentAuthority : DeviceScope → History → Prop
  noSecretReleaseOrTargetControl : DeviceScope → History → Prop
  separation : Separation
  channelValue : DeviceScope → TermRef → Term → Prop
  nonExportable : DeviceScope → Term → Prop
  noOmittedInterfaces : DeviceScope → History → Prop
  effectiveInput : DeviceScope → TermRef → Term → Prop
  derives : List Term → Term → Prop

def disclosedAt (s : DeviceScope) (h : History) : Prop :=
  s.subject.slot.mechanism = .opq ∧ s.key ∈ s.aliases ∧ s.disclosed ≤ s.horizon ∧
  Has h s.disclosed s.disclosureId (.DBLeak s.subject.peer.ctx s.snapshot)

def rolePremises (d : DeviceBound) (s : DeviceScope) (h : History) : Prop :=
  let a := d.separation
  s.agreementKey ∈ s.agreementAliases ∧ a.completeAliasInventory s h ∧
  a.protectedTypedOnly s h ∧ a.allCallsAuthorizedAndRecorded s h ∧
  match s.useProfile with
  | .dedicatedB => s.agreementKey ∉ s.aliases ∧ s.key ∉ s.agreementAliases ∧
      s.aliases.items.all (fun k => !(s.agreementAliases.items.contains k)) = true ∧
      a.independentKeys s
  | .sharedA => s.agreementKey ∈ s.aliases ∧ s.key ∈ s.agreementAliases ∧
      -- Compare full inventories extensionally. Finset uses list presentations.
      s.aliases.items.all (fun k => s.agreementAliases.items.contains k) = true ∧
      s.agreementAliases.items.all (fun k => s.aliases.items.contains k) = true ∧
      a.disjointScopedOneWayKDF s ∧ a.independentInsiderKeys s ∧
      h.rows.all (fun r => decide ((coveredCall d.api s r).length ≤ 1)) = true

def matchingCall (d : DeviceBound) (s : DeviceScope) (h : History)
    (role : DeviceRole) (input : TermRef) (v : Term) : Prop :=
  ∃ c ∈ d.api.calls s h, c.scope = s.subject ∧ c.idx ≤ s.horizon ∧
    c.role = role ∧ c.result = v ∧
    match role with
    | .agreement => c.input = input ∧ c.key ∈ s.agreementAliases
    | .depwd => c.key ∈ s.aliases ∧ ∃ id target result,
        c.source = some id ∧ Has h c.idx id (.DepwdOp target c.key c.input result) ∧
        input ∈ coveredCall d.api s ⟨c.idx,id,.DepwdOp target c.key c.input result⟩

def deviceEligible (d : DeviceBound) (s : DeviceScope) (h : History) : Prop :=
  disclosedAt s h ∧ d.installedHonestThroughLeak s h ∧ d.snapshotCoversGeneration s = some .combined ∧
  d.noExtractionOrEquivalentAuthority s h ∧ d.noSecretReleaseOrTargetControl s h ∧
  d.noOmittedInterfaces s h ∧ rolePremises d s h ∧
  h.rows.all (perCallOK d.api s) = true

structure DeviceTrial where
  history : History
  produced : Option Term

structure DeviceGame where
  R : Type
  contract : DeviceBound
  target : DeviceScope
  resources : Resources
  boundedInteractive : Observer → Resources → Prop
  deviceAndCrossUse : DeviceScope → Resources → Prop
  experiment : Law DeviceTrial R
  le : R → R → Prop
  add : R → R → R
  deviceLoss : Profile → Resources → R
  compositionLoss : Profile → Resources → R

def outside (g : DeviceGame) (w : DeviceTrial) : Prop :=
  ∃ ref v, w.produced = some v ∧ g.contract.effectiveInput g.target ref v ∧
    ref ∉ coverage g.contract.api g.target w.history

def deviceReady (g : DeviceGame) : Prop :=
  g.boundedInteractive g.target.observer g.resources ∧
  g.deviceAndCrossUse g.target g.resources ∧
  (g.target.useProfile = .sharedA → g.contract.separation.jointSecurity g.target g.resources) ∧
  ∀ w, g.experiment.support w → deviceEligible g.contract g.target w.history

end Privacy

/-- G6a. The snapshot is part of the view through the observation adapter.
An effective input reference alone never supplies the corresponding term. -/
def G6a (d : DeviceBound) (h : History) : Prop :=
  ∀ s, deviceEligible d s h →
    let known := d.derives (view s.initial s.observer h s.horizon)
    (∀ ref v, d.effectiveInput s ref v → known v →
      ref ∈ coverage d.api s h ∧ (ref ∈ s.prior ∨ matchingCall d s h .depwd ref v)) ∧
    (∀ input v, d.channelValue s input v → known v → matchingCall d s h .agreement input v) ∧
    (∀ v, d.nonExportable s v → ¬ known v)

/-- G6b. Losses apply to the entire experiment, without filtering on its output. -/
def G6b (g : DeviceGame) : Prop :=
  deviceReady g →
  g.le (g.experiment.probability (outside g))
    (g.add (g.deviceLoss g.target.profile g.resources)
           (g.compositionLoss g.target.profile g.resources))

namespace Privacy.Witness

/-! Typed fixtures for W1.7 L1280–1288 and L1308–1309. The values below
are records at the statement boundary, with symbolic wire and key labels.
W5.10 must obtain them by independently executing the model. -/
def peer : Peer := ⟨⟨0⟩, ⟨0⟩, ⟨0⟩, ⟨0⟩⟩
def subject (m : Mechanism) : Subject := ⟨peer, ⟨peer.ctx, peer.client, m⟩, ⟨0⟩⟩
def sid : Session := ⟨peer.ctx, 1⟩
def target : Target :=
  ⟨peer.ctx, some peer.client, some peer.reg, ⟨1⟩, some (subject .opq).slot, some ⟨0⟩, ⟨1⟩⟩
def snap : Finset Term := ⟨[⟨70⟩, ⟨71⟩]⟩
def obs : Observer := ⟨0⟩
def snapshot : Event := .DBLeak peer.ctx snap
def active : Event :=
  .GenerationChange peer (subject .opq).slot ⟨0⟩ .first none ⟨0⟩ ⟨0⟩ (.grant ⟨0⟩)

def before : Event := .DepwdOp target ⟨51⟩ ⟨20⟩ ⟨1⟩
def after : Event := .DepwdOp target ⟨50⟩ ⟨21⟩ ⟨1⟩
def snapshotTrace := fixture [active, snapshot, .Observation obs ⟨1⟩ ⟨70⟩,
  .Observation obs ⟨1⟩ ⟨71⟩]
def deviceTrace := fixture [active, before, .Observation obs ⟨1⟩ ⟨120⟩, snapshot,
  .Observation obs ⟨3⟩ ⟨70⟩, .Observation obs ⟨3⟩ ⟨71⟩, after, .Observation obs ⟨6⟩ ⟨121⟩]

def scope (withInterface : Bool) : DeviceScope :=
  ⟨subject .opq, ⟨50⟩, ⟨[⟨50⟩, ⟨51⟩]⟩, ⟨1⟩, obs, snap,
    ⟨if withInterface then 3 else 1⟩, ⟨if withInterface then 3 else 1⟩,
    ⟨if withInterface then 7 else 3⟩, [], ⟨[]⟩, .dedicatedB, ⟨52⟩, ⟨[⟨52⟩]⟩⟩

def sharedScope (withInterface : Bool) : DeviceScope :=
  {scope withInterface with
    useProfile := .sharedA
    agreementKey := ⟨50⟩
    agreementAliases := ⟨[⟨50⟩, ⟨51⟩]⟩}

def provider (s : DeviceScope) : List DeviceCall :=
  [⟨⟨1⟩, subject .opq, .depwd, ⟨51⟩, ⟨20⟩, ⟨120⟩, some ⟨1⟩⟩,
   ⟨⟨5⟩, subject .opq, .agreement, s.agreementKey, ⟨42⟩, ⟨142⟩, none⟩,
   ⟨⟨6⟩, subject .opq, .depwd, ⟨50⟩, ⟨21⟩, ⟨121⟩, some ⟨6⟩⟩]

def api : DeviceAPI where
  calls := fun s h => if h = deviceTrace then provider s else []
  method := fun _ _ => ⟨0⟩
  perCall := fun _ => 1
  eligible := fun s r => s.observer == obs && (r.id == ⟨1⟩ || r.id == ⟨6⟩)
  outputs := fun _ t _ ref result => if t == target && result == ⟨1⟩ then [ref] else []

def noControl (h : History) := h.rows.all fun r =>
  match r.event with
  | .ServerControl .. | .ClientControl .. => false
  | _ => true

/-- Fixture contracts cover a separate key and two scoped outputs.
Direct visibility is used to sanity-check labels, not as a DY proof. -/
def device : DeviceBound where
  api := api
  installedHonestThroughLeak := fun s h =>
    s.subject = subject .opq ∧ Has h ⟨0⟩ ⟨0⟩ active ∧ (⟨0⟩ : Index) < s.disclosed
  snapshotCoversGeneration := fun s => if s.snapshot = snap then some .combined else none
  noExtractionOrEquivalentAuthority := fun _ h => h.rows.all (fun r =>
    match r.event with
    | .ExtractDevice .. => false
    | _ => true) = true
  noSecretReleaseOrTargetControl := fun _ h => noControl h = true
  noOmittedInterfaces := fun _ h => h = snapshotTrace ∨ h = deviceTrace
  channelValue := fun _ ref v => ref = ⟨42⟩ ∧ v = ⟨142⟩
  nonExportable := fun _ v => v.val ≥ 200
  -- Abstract provider hypotheses for the two fixtures, without a joint reduction.
  separation := {
    independentKeys := fun s => s.agreementKey = ⟨52⟩
    protectedTypedOnly := fun _ h => noControl h = true
    disjointScopedOneWayKDF := fun s => s.profile = ⟨1⟩
    completeAliasInventory := fun s _ => s.aliases = ⟨[⟨50⟩,⟨51⟩]⟩
    independentInsiderKeys := fun s => s.subject = subject .opq
    allCallsAuthorizedAndRecorded := fun _ h => h = snapshotTrace ∨ h = deviceTrace
    jointSecurity := fun _ _ => False }
  effectiveInput := fun _ r v => v.val = r.val + 100
  derives := fun xs v => v ∈ xs

theorem snapshotAntecedent : deviceEligible device (scope false) snapshotTrace := by
  unfold deviceEligible disclosedAt rolePremises
  dsimp only [device, scope]
  decide +kernel

theorem deviceAntecedent : deviceEligible device (scope true) deviceTrace := by
  unfold deviceEligible disclosedAt rolePremises
  dsimp only [device, scope]
  decide +kernel

theorem sharedProfileInputs :
    deviceEligible device (sharedScope false) snapshotTrace ∧
    deviceEligible device (sharedScope true) deviceTrace := by
  unfold deviceEligible disclosedAt rolePremises
  dsimp only [device, sharedScope, scope]
  decide +kernel

theorem providerInputs (shared : Bool) :
    let s := if shared then sharedScope true else scope true
    matchingCall device s deviceTrace .agreement ⟨42⟩ ⟨142⟩ ∧
    matchingCall device s deviceTrace .depwd ⟨20⟩ ⟨120⟩ ∧
    matchingCall device s deviceTrace .depwd ⟨21⟩ ⟨121⟩ := by
  let s := if shared then sharedScope true else scope true
  refine ⟨⟨⟨⟨5⟩, subject .opq, .agreement, s.agreementKey, ⟨42⟩, ⟨142⟩, none⟩, ?_,
    ?_, ?_, rfl, rfl, rfl, ?_⟩,
    ⟨⟨⟨1⟩, subject .opq, .depwd, ⟨51⟩, ⟨20⟩, ⟨120⟩, some ⟨1⟩⟩, ?_,
      ?_, ?_, rfl, rfl, ?_, ⟨1⟩, target, ⟨1⟩, rfl, ?_, ?_⟩,
    ⟨⟨⟨6⟩, subject .opq, .depwd, ⟨50⟩, ⟨21⟩, ⟨121⟩, some ⟨6⟩⟩, ?_,
      ?_, ?_, rfl, rfl, ?_, ⟨6⟩, target, ⟨1⟩, rfl, ?_, ?_⟩⟩
  all_goals try dsimp only [s]
  all_goals cases shared <;> decide +kernel

theorem snapshotEmpty :
    coverage api (scope false) snapshotTrace = [] ∧
    view [] obs snapshotTrace ⟨3⟩ = [⟨70⟩, ⟨71⟩] := by decide +kernel

theorem snapshotNoEffectiveInput (ref : TermRef) (v : Term) :
    device.effectiveInput (scope false) ref v →
    ¬ device.derives (view [] obs snapshotTrace ⟨3⟩) v := by
  change v.val = ref.val + 100 → v ∉ view [] obs snapshotTrace ⟨3⟩
  rw [snapshotEmpty.2]
  intro hv hm
  simp only [List.mem_cons, List.not_mem_nil, or_false] at hm
  rcases hm with rfl | rfl <;> simp only at hv <;> omega

theorem twoOutputs :
    Has deviceTrace ⟨1⟩ ⟨1⟩ before ∧ Has deviceTrace ⟨6⟩ ⟨6⟩ after ∧
    coverage api {scope true with horizon := ⟨3⟩} deviceTrace = [⟨20⟩] ∧
    coverage api (scope true) deviceTrace = [⟨20⟩, ⟨21⟩] ∧
    coverage api {scope true with key := ⟨51⟩} deviceTrace = [⟨20⟩, ⟨21⟩] ∧
    view [] obs deviceTrace ⟨7⟩ = [⟨120⟩, ⟨70⟩, ⟨71⟩, ⟨121⟩] := by decide +kernel

inductive Transport where
  | one | opaque | platform | managed
  deriving DecidableEq

def Transport.mech : Transport → Option Mechanism
  | .one => none
  | .opaque => some .opq
  | .platform | .managed => some .fido

def Transport.mode (t : Transport) : Mode := if t = .one then .one else .two
def Transport.session (t : Transport) := t.mech.map (fun _ => sid)
def Transport.service (t : Transport) : TypeId := if t = .one then ⟨0⟩ else ⟨1⟩

def binding (m : Mechanism) : Binding :=
  ⟨subject m, ⟨1⟩, ⟨1⟩, ⟨0⟩, ⟨100⟩, ⟨140⟩, ⟨6⟩, ⟨9⟩⟩

def opened (t : Transport) : List Event :=
  match t.mech with
  | none => []
  | some m =>
    let s := subject m
    [.RunOpened s ⟨1⟩ ⟨0⟩ ⟨1⟩ ⟨110⟩] ++
    (match m with
     | .opq => [.KE3Checked s ⟨1⟩ true]
     | .fido =>
        [.ChallengeIssued s ⟨1⟩ ⟨2⟩ ⟨7⟩ ⟨110⟩, .LocalUV ⟨4⟩ ⟨1⟩ ⟨1⟩ ⟨1⟩ .success,
         .AssertionIssued s ⟨2⟩ ⟨23⟩ ⟨[1]⟩ true true,
         .RequestReceived peer.server ⟨0⟩ ⟨[3]⟩,
         .AssertionAccepted ⟨4⟩ s ⟨1⟩ ⟨2⟩ ⟨23⟩ ⟨1⟩ ⟨1⟩ true true]) ++
    [.FactorCompleted s ⟨1⟩ ⟨1⟩ ⟨6⟩, .SessionCreated sid (binding m)]

def field (b : Bool) : Bytes := ⟨[if b then 0x42 else 0x41]⟩
def quoted (v : Bytes) : Bytes := ⟨[34] ++ v.val ++ [34]⟩
def unquote (v : Bytes) : Option Bytes :=
  match v.val with
  | [34, c, 34] => some ⟨[c]⟩
  | _ => none

def channel (t : Transport) (k : Class) (start last : Nat) : Channel :=
  let req := k.direction == .request
  { peer, mode := t.mode, mechanism := t.mech, run := t.mech.map fun _ => ⟨1⟩,
    session := t.session, task := ⟨1⟩, service := t.service, kind := k,
    request := ⟨if req then start else start + 2⟩,
    send := ⟨if req then start else start + 4⟩,
    clientEnd := ⟨0⟩, serverEnd := ⟨1⟩, lineage := [⟨8⟩, ⟨9⟩, ⟨10⟩],
    suites := [⟨⟨1⟩, ⟨1⟩, ⟨1⟩, some ⟨1⟩, some ⟨2⟩, some ⟨1⟩⟩],
    recipients := [⟨if req then 1 else 0⟩], observer := obs, schedule := ⟨0⟩, horizon := ⟨last⟩ }

/-- The two message bodies have distinct occurrence and wire labels.
The observer sees the whole abstract wire token, never a proof annotation. -/
def exchange (t : Transport) (k : Class) (v : Bytes) (base n : Nat) : List Event :=
  let req := k.direction == .request
  let reqData := quoted (if req then v else ⟨[67]⟩)
  let resData := quoted (if req then ⟨[68]⟩ else v)
  let rc := match k with | .response c => c | .request => .success
  let q : Request := ⟨peer, ⟨if t = .managed then 22 else 21⟩, t.session, t.mode, t.service,
    ⟨n⟩, reqData, ⟨[4]⟩, reqData, ⟨100⟩⟩
  let a : Response := ⟨peer, ⟨24⟩, t.session, t.mode, ⟨n⟩, rc, resData, resData, ⟨100⟩⟩
  let u : Bytes := ⟨[UInt8.ofNat (2*n)]⟩
  let w : Bytes := ⟨[UInt8.ofNat (2*n+1)]⟩
  [.ClientSend q ⟨[10]⟩ u, .PendingCreated ⟨⟨n⟩, ⟨base⟩, peer, t.mode, t.session,
    ⟨n⟩, t.service, some ⟨110⟩⟩, .RequestReceived peer.server ⟨0⟩ u,
   .ServiceAccepted ⟨base+2⟩ q (some ⟨1⟩) ⟨100⟩, .ServerResponseSent ⟨base+2⟩ a ⟨[11]⟩ w,
   .ResponseReceived peer.client ⟨0⟩ w, .ResponseAcceptedAndConsumed ⟨base+5⟩ ⟨n⟩ a ⟨100⟩,
   .Observation obs ⟨base⟩ ⟨200+2*n⟩, .Observation obs ⟨base+4⟩ ⟨201+2*n⟩]

end Privacy.Witness
namespace Privacy.Witness

set_option maxHeartbeats 1500000
set_option maxRecDepth 8192

def authenticated (x : Channel) (h : History) : Bool :=
  match x.mechanism with
  | none => x.mode == .one
  | some m => h.rows.any (fun r => r.event == .SessionCreated sid (binding m)) &&
              h.rows.any (fun r => r.event == .FactorCompleted (subject m) ⟨1⟩ ⟨1⟩ ⟨6⟩)

def emission (x : Channel) (h : History) : Bool :=
  h.rows.any fun row => row.id == x.send &&
    match x.kind, row.event with
    | .request, .ClientSend q _ _ => q.peer == x.peer && q.session == x.session
    | .response k, .ServerResponseSent rx a _ _ =>
      x.request == rx && a.peer == x.peer && a.class == k && a.session == x.session
    | _, _ => false

def rules : ScheduleContract where
  honestThroughExchange := fun x h => noControl h = true ∧ emission x h = true
  noMatchingRevealOrDirectReturn := fun x h => h.rows.all (fun r =>
    match r.event with
    | .RevealSession s .. => some s != x.session
    | _ => true) = true
  admittedHistory := fun x h => authenticated x h = true ∧
    h.rows.any (fun r => r.idx == x.horizon) = true
  matchedCompleted := fun x h l => h.rows.any (fun r => r.idx == l.completed &&
    match r.event with
    | .ResponseAcceptedAndConsumed _ _ a _ => a.peer == x.peer && a.session == x.session
    | _ => false) = true
  allRequiredErasures := fun _ h l => l.object = ⟨8⟩ ∧ l.material = ⟨2⟩ ∧
    h.rows.any (fun r => r.id == l.serverObs) = true
  sharedRecipientKey := fun _ => false
  depwdSeparation := fun _ _ => False
  senderOnlyWithRecipientProtected := fun _ h key => h.rows.all (fun r =>
    match r.event with
    | .LongTermExposure _ _ ks _ => !(ks.items.contains key)
    | _ => true) = true
  opaqueForwardProfile := fun x _ db => x.mechanism = some .opq ∧ db = snap
  fidoAuthenticatedEphemeralProfile := fun x _ => x.mechanism = some .fido

def secret (kind : SecretSort) : Term :=
  match kind with
  | .oneCek => ⟨11⟩ | .established => ⟨12⟩ | .derivedCek => ⟨13⟩ | .serviceData => ⟨14⟩

def symbolic : Symbolic where
  rules := rules
  initial := fun _ => [⟨1⟩]
  derives := fun xs v => v ∈ xs
  freshKeyOrPrivateData := fun x h kind v born => v = secret kind ∧
    h.rows.any (fun r => r.idx == born &&
      match kind, r.event with
      | .established, .SessionCreated s _ => some s == x.session
      | .established, _ => false
      | _, _ => r.id == x.send) = true
  honestMatchingEstablishment := fun x h => authenticated x h = true
  eligibleFactorHistory := fun _ h => noControl h = true
  noExplicitExport := fun x _ => !(x.recipients.isEmpty) = true
  honestWrapAt := fun x h => emission x h = true ∧
    h.rows.any (fun r => r.id == x.send && noControl ⟨h.rows.filter fun a => decide (a.idx ≤ r.idx)⟩) = true
  opaqueWrap := fun x h used session exported derived =>
    authenticated x h = true ∧ used = secret .derivedCek ∧ session = secret .established ∧
    exported = ⟨15⟩ ∧ derived = some (secret .derivedCek)

theorem wrappingControl :
    wrapOK (secret .derivedCek) (secret .established) ⟨15⟩ (some (secret .derivedCek)) ∧
    ¬ wrapOK ⟨15⟩ (secret .established) ⟨15⟩ (some ⟨15⟩) := by
  unfold wrapOK
  dsimp only
  decide

def transportAxis : List Transport := [.one, .opaque, .platform, .managed]
def messageAxis : List Class := [.request, .response .success]

def directCheck (h : History) (v : Term) (born finish : Index) : Bool :=
  (List.range (finish.val + 1)).all fun i =>
    i < born.val || !(view [⟨1⟩] obs h ⟨i⟩).contains v

def flow (t : Transport) (k : Class) : History :=
  fixture (opened t ++ exchange t k ⟨[88]⟩ (opened t).length 1)

def flowChannel (t : Transport) (k : Class) :=
  channel t k (opened t).length ((opened t).length + 8)

def born (x : Channel) (kind : SecretSort) : Index :=
  if kind = .established then ⟨x.send.val - 1⟩ else ⟨x.send.val⟩

def ordinaryCase (t : Transport) (k : Class) (kind : SecretSort) : Prop :=
  let x := flowChannel t k
  let h := flow t k
  secretEligible symbolic h x none kind (secret kind) (born x kind) ∧
    directCheck h (secret kind) (born x kind) x.horizon = true

theorem sessionAntecedents :
    ordinaryCase .opaque .request .established ∧ ordinaryCase .platform .request .established ∧
    ordinaryCase .managed .request .established := by
  unfold ordinaryCase secretEligible scheduled sortOK
  dsimp only [symbolic, rules]
  decide +kernel

def dataAndCEK (t : Transport) (k : Class) : Prop :=
  ordinaryCase t k .serviceData ∧
  ordinaryCase t k (if t = .one then .oneCek else .derivedCek)

theorem dataAndCekAntecedents (t : Transport) (d : Direction) :
    dataAndCEK t (if d = .request then .request else .response .success) := by
  cases t <;> cases d <;>
    simp only [dataAndCEK, ↓reduceIte, reduceCtorEq, ordinaryCase, secretEligible, scheduled,
      sortOK, symbolic, rules] <;> decide +kernel

def cleanupEvents (t : Transport) (k : Class) : List Event :=
  let sender : Endpoint := if k.direction = .request then ⟨0⟩ else ⟨1⟩
  let erase : List Event := [.Erase ⟨0⟩ ⟨8⟩ ⟨2⟩ none, .Erase ⟨1⟩ ⟨8⟩ ⟨2⟩ none]
  let finish : List Event := [.SessionEnded sid ⟨0⟩ ⟨101⟩]
  match t.mech with
  | none => erase ++ [
    .LongTermExposure sender {target with slot := none, generation := none}
      ⟨[⟨if k.direction = .request then 21 else 24⟩]⟩ ⟨[⟨81⟩]⟩,
    .Observation obs ⟨11⟩ ⟨81⟩]
  | some .opq => finish ++ erase ++ [
    .LongTermExposure ⟨1⟩ target ⟨[⟨52⟩]⟩ ⟨[⟨82⟩]⟩, snapshot,
    .Observation obs ⟨16⟩ ⟨82⟩, .Observation obs ⟨17⟩ ⟨70⟩, .Observation obs ⟨17⟩ ⟨71⟩]
  | some .fido =>
    let ft := {target with slot := some (subject .fido).slot}
    finish ++ erase ++ [
      .LongTermExposure ⟨0⟩ ft ⟨[⟨23⟩, ⟨if t = .managed then 22 else 21⟩]⟩ ⟨[⟨83⟩, ⟨84⟩]⟩,
      .LongTermExposure ⟨1⟩ ft ⟨[⟨24⟩]⟩ ⟨[⟨85⟩]⟩,
      .Observation obs ⟨20⟩ ⟨83⟩, .Observation obs ⟨20⟩ ⟨84⟩, .Observation obs ⟨21⟩ ⟨85⟩]

def lateFlow (t : Transport) (k : Class) : History :=
  fixture (opened t ++ exchange t k ⟨[88]⟩ (opened t).length 1 ++ cleanupEvents t k)

def cutoff (t : Transport) (k : Class) : Cleanup :=
  let start := (opened t).length
  let i := start + (if t = .one then 9 else 10)
  let kind := match t.mech with
    | none => Later.senderSigning ⟨if k.direction = .request then 30 else 31⟩
    | some .opq => .opaqueAKE snap
    | some .fido => .fidoSigning
  ⟨⟨start+6⟩, ⟨i⟩, ⟨i+1⟩, ⟨i⟩, ⟨i+1⟩, ⟨8⟩, ⟨2⟩, none, ⟨i+2⟩, kind⟩

def laterCase (t : Transport) (k : Class) : Prop :=
  let h := lateFlow t k
  let x := channel t k (opened t).length (h.rows.length - 1)
  secretEligible symbolic h x (some (cutoff t k)) .serviceData (secret .serviceData)
    (born x .serviceData) ∧
    directCheck h (secret .serviceData) (born x .serviceData) x.horizon = true

theorem laterAntecedents (t : Transport) (d : Direction) :
    laterCase t (if d = .request then .request else .response .success) := by
  cases t <;> cases d <;>
    simp only [laterCase, ↓reduceIte, reduceCtorEq, secretEligible, scheduled,
      sortOK, symbolic, rules, cleanupOK, cutoff, Transport.mech] <;> decide +kernel

end Privacy.Witness
namespace Privacy.Witness

set_option maxHeartbeats 2400000
set_option maxRecDepth 8192

inductive Ending where
  | follow | displace | revoke
  deriving DecidableEq

def selectEvent (t : Transport) (k : Class) : Event :=
  .TestSelected ⟨7⟩ peer k.direction t.mode t.session (field false) (field true) obs ⟨0⟩

def terminalErase : List Event :=
  [.Erase ⟨0⟩ ⟨8⟩ ⟨2⟩ none, .Erase ⟨1⟩ ⟨8⟩ ⟨2⟩ none]

def replacement : Binding :=
  {binding .opq with run := ⟨2⟩, transcript := ⟨7⟩, key := ⟨19⟩}

def continued (t : Transport) (ending : Ending) (offset : Nat) : List Event :=
  match ending with
  | .follow => exchange t .request ⟨[69]⟩ offset 2
  | .displace =>
    [.RunOpened (subject .opq) ⟨2⟩ ⟨0⟩ ⟨1⟩ ⟨110⟩,
     .KE3Checked (subject .opq) ⟨2⟩ true, .FactorCompleted (subject .opq) ⟨2⟩ ⟨1⟩ ⟨7⟩,
     .PolicyApplied peer ⟨3⟩ ⟨offset+2⟩ true ⟨[sid]⟩,
     .SessionEnded sid ⟨3⟩ ⟨100⟩, .SessionCreated ⟨peer.ctx, 2⟩ replacement,
     .Observation obs ⟨offset+3⟩ ⟨33⟩] ++ terminalErase
  | .revoke =>
    [.ClientRevoked peer ⟨1⟩, .SessionEnded sid ⟨2⟩ ⟨100⟩,
     .Observation obs ⟨offset⟩ ⟨32⟩] ++ terminalErase

/-- Distinguish commit order from occurrence identity for simultaneous
session changes. Only the PI-O2/PI-O3 cases share a commit here. -/
def world (t : Transport) (k : Class) (ending : Ending) (v : Bytes) : History :=
  let start := (opened t).length + 1
  let offset := start + 10
  let send := if k.direction = .request then start else start + 4
  let h := fixture (opened t ++ [selectEvent t k] ++ exchange t k v start 1 ++
    [.TestBound ⟨7⟩ ⟨send⟩] ++ continued t ending offset)
  let simultaneous (i : Nat) : Nat := match ending with
    | .displace => if offset + 3 ≤ i ∧ i ≤ offset + 5 then offset + 3 else i
    | .revoke => if i = offset + 1 then offset else i
    | .follow => i
  ⟨h.rows.map (fun r => {r with idx := ⟨simultaneous r.idx.val⟩})⟩

def witnessTrial (t : Transport) (k : Class) (ending : Ending) (b : Bool) : Trial :=
  let h := world t k ending (field b)
  let start := (opened t).length + 1
  let x := channel t k start (h.rows.length - 1)
  let test : Test := ⟨⟨7⟩, x, none, field false, field true, h.rows[start-1]!,
    h.rows[start+9]!, h.rows[x.send.val]!⟩
  ⟨h, test, false⟩

/-- Public *permitted* shape for the fixed service. Include direction,
header, length, class and visible lifecycle results. No wire comparison. -/
def disclosure (h : History) : List Term :=
  h.rows.flatMap fun r =>
    match r.event with
    | .ClientSend q hd wire =>
        [⟨40⟩, ⟨q.type.val⟩, ⟨hd.val.length⟩, ⟨wire.val.length⟩]
    | .ServerResponseSent _ a hd wire =>
        [⟨if a.class = .success then 41 else 42⟩, ⟨hd.val.length⟩, ⟨wire.val.length⟩]
    | .ClientRevoked .. => [⟨43⟩]
    | .SessionEnded _ reason _ => [⟨44⟩, ⟨reason.val⟩]
    | .PolicyApplied _ a _ ok _ => [⟨45⟩, ⟨a.val⟩, ⟨if ok then 1 else 0⟩]
    | _ => []

def checkEnd (h : History) (ending : Ending) (i : Nat) : Bool :=
  match ending with
  | .follow =>
    h.rows.any (fun r => r.id == ⟨i+6⟩ &&
      match r.event with
      | .ResponseAcceptedAndConsumed _ _ a _ => a.nonce == ⟨2⟩
      | _ => false)
  | .displace =>
    decide (Has h ⟨i+3⟩ ⟨i+3⟩ (.PolicyApplied peer ⟨3⟩ ⟨i+2⟩ true ⟨[sid]⟩)) &&
    decide (Has h ⟨i+3⟩ ⟨i+4⟩ (.SessionEnded sid ⟨3⟩ ⟨100⟩)) &&
    decide (Has h ⟨i+3⟩ ⟨i+5⟩ (.SessionCreated ⟨peer.ctx, 2⟩ replacement)) &&
    replacement.key != (binding .opq).key && replacement.run != (binding .opq).run &&
    terminalErase.all (fun e => h.rows.any fun r => r.event == e)
  | .revoke =>
    decide (Has h ⟨i⟩ ⟨i⟩ (.ClientRevoked peer ⟨1⟩)) &&
    decide (Has h ⟨i⟩ ⟨i+1⟩ (.SessionEnded sid ⟨2⟩ ⟨100⟩)) &&
    terminalErase.all (fun e => h.rows.any fun r => r.event == e)

def setup (t : Transport) (k : Class) (ending : Ending) : Interface where
  field := unquote
  resources := ⟨128, 100, 2, 2, 10, [3,3], 40, [2]⟩
  profile := ⟨1⟩
  observer := obs
  rules := rules
  boundedInteractive := fun o r => o = obs ∧ r.queries = [2]
  observedThrough := fun h o i => view [] o h i
  actualOutputs := fun h o i => view [] o h i
  disclosures := disclosure
  publicPrefix := fun h i => view [] obs h i
  permittedQuery := fun _ r s => s.val ≤ r.users
  respectsInterface := fun permits w =>
    permits (view [] obs w.history w.challenge.selection.idx) ⟨128,100,2,2,10,[3,3],40,[2]⟩ ⟨1⟩
  allowedPair := fun pre x a b => pre = [] ∧ a = field false ∧ b = field true ∧
    x.service = t.service ∧ x.kind = k ∧ x.peer = peer
  hypothetical := fun _ v => world t k ending v
  oneSelection := fun h id => (h.rows.filter fun r =>
    match r.event with | .TestSelected .. => true | _ => false).length = 1 ∧ id = ⟨7⟩
  honestWholeSendAndFollow := fun _ w =>
    w.history.rows.any (fun r => match r.event with
      | .ResponseAcceptedAndConsumed _ _ a _ => a.nonce == ⟨1⟩ && a.peer == peer
      | _ => false) = true ∧
    checkEnd w.history ending ((opened t).length + 11) = true

/-- Every test points to its actual challenge send. A concrete world is
a setup witness only. Its output bit carries no probability assertion. -/
def paired (t : Transport) (k : Class) (ending : Ending) (b : Bool) : Prop :=
  let g := setup t k ending
  g.boundedInteractive g.observer g.resources ∧ trialOK g b (witnessTrial t k ending b)

theorem gameAntecedents (t : Transport) (d : Direction) (b : Bool) :
    paired t (if d = .request then .request else .response .success) .follow b := by
  cases t <;> cases d <;> cases b <;>
    dsimp only [paired, trialOK, setup, scheduled, rules, witnessTrial] <;> decide +kernel

theorem errorAntecedents (t : Transport) (b : Bool) :
    paired t (.response .error) .follow b := by
  cases t <;> cases b <;>
    dsimp only [paired, trialOK, setup, scheduled, rules, witnessTrial] <;> decide +kernel

theorem terminalAntecedents (b : Bool) :
    paired .opaque .request .displace b ∧ paired .opaque .request .revoke b := by
  cases b <;> dsimp only [paired, trialOK, setup, scheduled, rules, witnessTrial] <;> decide +kernel

/-- A point mass is enough to witness a supported typed input. The
constant observer is only a non-vacuity witness. Its result has no
bearing on the advantage of an arbitrary observer. -/
noncomputable def point {Ω : Type} (w : Ω) : Law Ω Nat := by
  classical
  exact { support := fun u => u = w
          inhabitedSupport := ⟨w, rfl⟩
          probability := fun p => if p w then 1 else 0 }

noncomputable def game (t : Transport) (k : Class) (ending : Ending) : PrivacyGame where
  toInterface := setup t k ending
  R := Nat
  experiment := fun b => point (witnessTrial t k ending b)
  absDifference := fun a b => (a-b) + (b-a)
  le := (· ≤ ·)
  epsilon := fun _ _ => 0

theorem supportedGame (t : Transport) (k : Class) (ending : Ending)
    (ok : ∀ b, paired t k ending b) :
    gameReady (game t k ending) ∧
    ∀ b, ((game t k ending).experiment b).support (witnessTrial t k ending b) := by
  refine ⟨⟨(ok false).1, ?_⟩, fun _ => rfl⟩
  intro b w hw
  change w = witnessTrial t k ending b at hw
  exact hw.symm ▸ (ok b).2

theorem bothWorlds (t : Transport) (d : Direction) :
    gameReady (game t (if d = .request then .request else .response .success) .follow) ∧
    gameReady (game t (.response .error) .follow) :=
  ⟨(supportedGame _ _ _ (gameAntecedents t d)).1,
   (supportedGame _ _ _ (errorAntecedents t)).1⟩

theorem bothTerminalWorlds :
    gameReady (game .opaque .request .displace) ∧ gameReady (game .opaque .request .revoke) :=
  ⟨(supportedGame _ _ _ (fun b => (terminalAntecedents b).1)).1,
   (supportedGame _ _ _ (fun b => (terminalAntecedents b).2)).1⟩

def authorizedTrial : DeviceTrial := ⟨deviceTrace, some ⟨120⟩⟩

noncomputable def deviceGame : DeviceGame where
  R := Nat
  contract := device
  target := scope true
  resources := ⟨128, 100, 2, 2, 10, [3,3], 40, [2]⟩
  boundedInteractive := fun o r => o = obs ∧ r.queries = [2]
  deviceAndCrossUse := fun s r => s.profile = ⟨1⟩ ∧ s.useProfile = .dedicatedB ∧
    r.securityParameter = 128 ∧ s.key ∈ s.aliases
  experiment := point authorizedTrial
  le := (· ≤ ·)
  add := (· + ·)
  deviceLoss := fun _ _ => 0
  compositionLoss := fun _ _ => 0

theorem deviceExperimentAntecedent :
    deviceReady deviceGame ∧ deviceGame.experiment.support authorizedTrial ∧
    device.effectiveInput (scope true) ⟨20⟩ ⟨120⟩ ∧
    (⟨20⟩ : TermRef) ∈ coverage api (scope true) authorizedTrial.history := by
  refine ⟨⟨⟨rfl, rfl⟩, ⟨rfl, rfl, rfl, ?_⟩, (by intro h; contradiction), ?_⟩, rfl, rfl, ?_⟩
  · change (⟨50⟩ : KeyRef) ∈ (scope true).aliases
    decide +kernel
  · intro w hw
    change w = authorizedTrial at hw
    subst w
    exact deviceAntecedent
  · decide +kernel

end Privacy.Witness

namespace Privacy.PackageC

/- GOALS 710–714, 641–649. The source interface is fixed before deduction.
The network sees whole wire terms. The adapter supplies the scope of each
acquired disclosure and the actual further outputs (including policy and
device outputs). A reference in an event does not expose a secret. -/
def sourceTerms (wire : Bytes → Term) (acquired : Row → Bool)
    (outputs : Row → List Term) (r : Row) : List Term :=
  outputs r ++ match r.event with
  | .ClientSend _ _ w | .ServerResponseSent _ _ _ w
  | .RequestReceived _ _ w | .ResponseReceived _ _ w => [wire w]
  | .DBLeak _ xs | .LongTermExposure _ _ _ xs | .RevealSession _ _ xs =>
    if acquired r then xs.items else []
  | _ => []

/-- A proof obligation for the adapter, independent of allowed leakage and
of the deduction relation. The source occurrence, observer and commit must
agree. The projection may include additional observations. -/
def projects (h : History) (o : Observer) (actual : Row → List Term) : Prop :=
  ∀ r ∈ h.rows, ∀ v ∈ actual r, ∃ id, Has h r.idx id (.Observation o r.id v)

theorem view_member (init : List Term) (h : History) (o : Observer) (i : Index)
    (v : Term) :
    v ∈ view init o h i ↔ v ∈ init ∨
      ∃ j id src, Has h j id (.Observation o src v) ∧ j ≤ i := by
  unfold view
  rw [List.mem_append, List.mem_filterMap]
  apply or_congr_right
  constructor
  · rintro ⟨⟨j,id,e⟩,mem,ev⟩
    cases e <;> simp at ev
    obtain ⟨⟨rfl,le⟩,rfl⟩ := ev
    exact ⟨j,id,_,mem,le⟩
  · rintro ⟨j,id,src,mem,le⟩
    exact ⟨⟨j,id,.Observation o src v⟩,mem,by simp [le]⟩

theorem projected_through (init : List Term) (h : History) (o : Observer)
    (actual : Row → List Term) (proj : projects h o actual)
    (r : Row) (mem : r ∈ h.rows) (v : Term) (out : v ∈ actual r)
    (i : Index) (le : r.idx ≤ i) : v ∈ view init o h i := by
  obtain ⟨id,ev⟩ := proj r mem v out
  exact (view_member ..).mpr (.inr ⟨r.idx,id,r.id,ev,le⟩)

theorem retained (init : List Term) (h : History) (o : Observer)
    (i j : Index) (le : i ≤ j) (v : Term) (seen : v ∈ view init o h i) :
    v ∈ view init o h j := by
  rw [view_member] at seen ⊢
  rcases seen with old | ⟨k,id,src,ev,lk⟩
  · exact .inl old
  · exact .inr ⟨k,id,src,ev,Nat.le_trans lk le⟩

theorem snapshot_visible (s : DeviceScope) (h : History) (leak : disclosedAt s h)
    (wire : Bytes → Term) (acquired : Row → Bool) (outputs : Row → List Term)
    (proj : projects h s.observer (sourceTerms wire acquired outputs))
    (seen : acquired ⟨s.disclosed,s.disclosureId,.DBLeak s.subject.peer.ctx s.snapshot⟩ = true)
    (x : Term) (member : x ∈ s.snapshot) : x ∈ view s.initial s.observer h s.horizon := by
  apply projected_through _ _ _ _ proj _ leak.2.2.2 _ _ _ leak.2.2.1
  exact List.mem_append_right _ (by simpa [seen] using (show x ∈ s.snapshot.items from member))

/- G3f. The original cleanup witness specifies the CEK at both endpoints.
For 1FA also identify the sender's ephemeral erasure by its own occurrence,
object, class, key and cutoff. The operation log supplies these inputs.
No new payload or wire field. The selected OPAQUE branch stays combined. -/
def sender (x : Channel) :=
  if x.kind.direction = .request then x.clientEnd else x.serverEnd

def senderErased (x : Channel) (h : History) (l : Cleanup)
    (obj : ObjectRef) (mat : MaterialClass) (key : KeyRef) (cut : Index) : Prop :=
  ∃ i id, i ≤ cut ∧ i < l.exposed ∧ id ≠ l.clientObs ∧ id ≠ l.serverObs ∧
    Has h i id (.Erase (sender x) obj mat (some key))

def endpointEvidence (rules : ScheduleContract)
    (ephemeral : Channel → History → ObjectRef × MaterialClass × KeyRef × Index) : Prop :=
  ∀ x h l, x.mode = .one → rules.allRequiredErasures x h l →
    let (obj,mat,key,cut) := ephemeral x h
    senderErased x h l obj mat key cut

theorem oneFA_cleanup (rules : ScheduleContract) (tags)
    (evidence : endpointEvidence rules tags) (x : Channel) (h : History) (l : Cleanup)
    (one : x.mode = .one) (ok : scheduled rules x h (some l)) :
    Has h l.clientErase l.clientObs (.Erase x.clientEnd l.object l.material l.key) ∧
    Has h l.serverErase l.serverObs (.Erase x.serverEnd l.object l.material l.key) ∧
    (let (obj,mat,key,cut) := tags x h
     senderErased x h l obj mat key cut) := by
  have late := ok.2.2.2.2
  simp only at late
  exact ⟨late.1.2.1, late.1.2.2.1, evidence x h l one late.2.2.1⟩

theorem combined_only (x : Channel) (h : History) (l : Cleanup) (snap : Finset Term)
    (kind : l.branch = .opaqueAKE snap) (ok : cleanupOK x h l) :
    (∃ r ∈ h.rows, r.idx = l.exposed ∧
      ∃ ep target keys terms, r.event = .LongTermExposure ep target keys terms) ∧
    ∃ r ∈ h.rows, l.clientErase < r.idx ∧ l.serverErase < r.idx ∧
      l.completed < r.idx ∧ r.idx ≤ x.horizon ∧ r.event = .DBLeak x.peer.ctx snap := by
  obtain ⟨_,_,_,_,_,_,_,lt,db⟩ := ok
  rw [kind] at db
  simp only at db
  constructor
  · obtain ⟨r,mem,test⟩ := List.any_eq_true.mp lt
    obtain ⟨idx,body⟩ := Bool.and_eq_true_iff.mp test
    refine ⟨r,mem,eq_of_beq idx,?_⟩
    cases hr : r.event <;> simp [hr] at body ⊢
  · obtain ⟨r,mem,test⟩ := List.any_eq_true.mp db.2
    simp at test
    exact ⟨r,mem,test.1.1,test.1.2.1,test.1.2.2.1,test.1.2.2.2,test.2⟩

/- G6a. Grounding is the proof obligation corresponding to the ACL2
protected-source lemma. A direct frame is obtained independently of
deduction. The API contract on direct outputs does not refer to Known or D. -/
def grounding (d : DeviceBound) (s : DeviceScope) (h : History) (frame : List Term) :=
  ∀ v, d.derives (view s.initial s.observer h s.horizon) v →
    ((∃ r, d.effectiveInput s r v) ∨ (∃ r, d.channelValue s r v) ∨ d.nonExportable s v) →
    v ∈ frame

def directRoles (d : DeviceBound) (s : DeviceScope) (h : History) (frame : List Term) :=
  (∀ r v, d.effectiveInput s r v → v ∈ frame →
    r ∈ s.prior ∨ matchingCall d s h .depwd r v) ∧
  (∀ r v, d.channelValue s r v → v ∈ frame → matchingCall d s h .agreement r v) ∧
  (∀ v, d.nonExportable s v → v ∉ frame)

theorem match_covered (d : DeviceBound) (s : DeviceScope) (h : History)
    (ref : TermRef) (v : Term) (src : ref ∈ s.prior ∨ matchingCall d s h .depwd ref v) :
    ref ∈ coverage d.api s h := by
  rw [coverage,List.mem_eraseDups,List.mem_append]
  rcases src with prior | ⟨c,_,_,_,_,_,call⟩
  · exact .inl prior
  · simp only at call
    obtain ⟨_,id,target,result,_,mem,out⟩ := call
    exact .inr (List.mem_flatMap.mpr ⟨_,mem,out⟩)

theorem g6a_by_roles (d : DeviceBound) (h : History) (frame : DeviceScope → List Term)
    (ground : ∀ s, deviceEligible d s h → grounding d s h (frame s))
    (roles : ∀ s, deviceEligible d s h → directRoles d s h (frame s)) : G6a d h := by
  intro s eligible
  have source := ground s eligible
  obtain ⟨de,ag,hidden⟩ := roles s eligible
  refine ⟨?_,?_,?_⟩
  · intro ref v effective known
    have link := de ref v effective (source v known (.inl ⟨ref,effective⟩))
    exact ⟨match_covered d s h ref v link,link⟩
  · intro input v channel known
    exact ag input v channel (source v known (.inr (.inl ⟨input,channel⟩)))
  · intro v privateKey known
    exact hidden v privateKey (source v known (.inr (.inr privateKey)))

/- L743–747. Logical entry and occurrence identities are local to the
actual owner. Their product is injective even with reused local numbers.
The owner comes from local state, not from an incoming route. -/
theorem qualified_consumption (logs : Endpoint → History) (views : Endpoint → Transport.View)
    (localProof : ∀ ep, Transport.G4a (views ep) (logs ep))
    (p q : Endpoint) (x y : Transport.Consumption)
    (hx : Transport.LocalAnte (views p) (logs p) x)
    (hy : Transport.LocalAnte (views q) (logs q) y)
    (same : (p,x.entry) = (q,y.entry)) : (p,x.id) = (q,y.id) := by
  obtain ⟨rfl,e⟩ := Prod.mk.inj same
  have unique := (localProof _ x hx).2.2.2.2.2.2 y hy e.symm
  exact congrArg (fun id => (p,id)) unique.symm

/-- Full binding identifies the send selected by local consumption,
not merely a pending entry mentioned by some other delivery. -/
theorem bound_pending_send (v : Transport.View) (t : History)
    (localProof : Transport.G4a v t) (peerProof : Transport.G4b v t true)
    (x : Transport.Consumption) (honest : Transport.PeerAnte v t x)
    (p : Pending) (eligible : Transport.Eligible v t x p) :
    ∃ i id request hdr wire, i < x.idx ∧ v.honestReply id ∧
      Has t i id (.ServerResponseSent request x.a hdr wire) ∧
      Transport.Receipt t i request x.a.peer.server ∧ request ≠ x.rx ∧
      p.entry = x.entry ∧ v.identifies x.rx p ∧ v.binds request p.sent := by
  obtain ⟨i,id,req,hdr,wire,earlier,emitted,ev,seen,ne,full⟩ := peerProof x honest
  obtain ⟨q,hq,entry,identified,bound⟩ := full rfl
  obtain ⟨_,_,_,unique⟩ := (localProof x honest.1).2.1
  have eq := (unique q hq).symm.trans (unique p eligible)
  subst q
  exact ⟨i,id,req,hdr,wire,earlier,emitted,ev,seen,ne,entry,identified,bound⟩

/-- A nonempty observer projection with same-commit source annotations.
Only actual disclosures are listed. The retained prior value is initial. -/
def sampleHistory : History :=
  ⟨[⟨⟨0⟩,⟨0⟩,.RequestReceived Witness.peer.server ⟨1⟩ ⟨[9]⟩⟩,
    ⟨⟨0⟩,⟨1⟩,.Observation Witness.obs ⟨0⟩ ⟨30⟩⟩,
    ⟨⟨1⟩,⟨2⟩,Witness.snapshot⟩,
    ⟨⟨1⟩,⟨3⟩,.Observation Witness.obs ⟨2⟩ ⟨70⟩⟩,
    ⟨⟨1⟩,⟨4⟩,.Observation Witness.obs ⟨2⟩ ⟨71⟩⟩,
    ⟨⟨2⟩,⟨5⟩,.Erase ⟨0⟩ ⟨8⟩ ⟨2⟩ none⟩,
    ⟨⟨3⟩,⟨6⟩,.PolicyApplied Witness.peer ⟨0⟩ ⟨0⟩ false ⟨[]⟩⟩,
    ⟨⟨3⟩,⟨7⟩,.Observation Witness.obs ⟨6⟩ ⟨40⟩⟩]⟩

def sampleOutputs (r : Row) : List Term :=
  match r.event with
  | .PolicyApplied .. => [⟨40⟩]
  | _ => []

def sampleSource := sourceTerms (fun _ => ⟨30⟩) (fun _ => true) sampleOutputs

theorem projection_example : projects sampleHistory Witness.obs sampleSource := by
  intro r mem v known
  simp only [sampleHistory, List.mem_cons, List.mem_nil_iff, or_false] at mem
  rcases mem with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
    simp [sampleSource,sourceTerms,sampleOutputs,Witness.snapshot,Witness.snap] at known
  · subst v
    exact ⟨⟨1⟩,by decide +kernel⟩
  · rcases known with rfl | rfl
    · exact ⟨⟨3⟩,by decide +kernel⟩
    · exact ⟨⟨4⟩,by decide +kernel⟩
  · subst v
    exact ⟨⟨7⟩,by decide +kernel⟩

theorem observer_example :
    view [⟨20⟩] Witness.obs sampleHistory ⟨0⟩ = [⟨20⟩,⟨30⟩] ∧
    view [⟨20⟩] Witness.obs sampleHistory ⟨2⟩ = [⟨20⟩,⟨30⟩,⟨70⟩,⟨71⟩] ∧
    view [⟨20⟩] Witness.obs sampleHistory ⟨3⟩ = [⟨20⟩,⟨30⟩,⟨70⟩,⟨71⟩,⟨40⟩] := by
  decide +kernel

theorem missing_snapshot_fails : ¬ projects (fixture [Witness.snapshot]) Witness.obs sampleSource := by
  intro h
  obtain ⟨id,ev⟩ := h ⟨⟨0⟩,⟨0⟩,Witness.snapshot⟩ (by decide +kernel) ⟨70⟩ (by decide +kernel)
  simp [Has,fixture,Witness.snapshot] at ev

theorem alias_overlap_fails :
    ¬ rolePremises Witness.device
      {Witness.scope true with agreementAliases := ⟨[⟨52⟩,⟨51⟩]⟩} Witness.deviceTrace := by
  unfold rolePremises
  dsimp only [Witness.device,Witness.scope]
  decide +kernel

/-- For an arbitrary prefix, an observed term has an independent source.
This is the converse interface to projects. An unlisted public or policy
release is a failure of this obligation, never grounds to omit the row. -/
def sourced (h : History) (o : Observer) (actual : Row → List Term) : Prop :=
  ∀ i id src v, Has h i id (.Observation o src v) →
    ∃ r ∈ h.rows, r.idx = i ∧ r.id = src ∧ v ∈ actual r

theorem exact_observations (init : List Term) (h : History) (o : Observer)
    (actual : Row → List Term) (complete : projects h o actual) (sound : sourced h o actual)
    (v : Term) (i : Index) :
    v ∈ view init o h i ↔ v ∈ init ∨ ∃ r ∈ h.rows, r.idx ≤ i ∧ v ∈ actual r := by
  constructor
  · intro seen
    rcases (view_member ..).mp seen with prior | ⟨j,id,src,ev,le⟩
    · exact .inl prior
    obtain ⟨r,mem,eq,_,out⟩ := sound j id src v ev
    exact .inr ⟨r,mem,eq.symm ▸ le,out⟩
  · rintro (prior | ⟨r,mem,le,out⟩)
    · exact (view_member ..).mpr (.inl prior)
    exact projected_through init h o actual complete r mem v out i le

theorem source_example : sourced sampleHistory Witness.obs sampleSource := by
  intro i id src v ev
  simp [Has,sampleHistory,Witness.snapshot] at ev
  rcases ev with ⟨rfl,rfl,rfl,rfl⟩ | ⟨rfl,rfl,rfl,rfl⟩ | ⟨rfl,rfl,rfl,rfl⟩ | ⟨rfl,rfl,rfl,rfl⟩
  · exact ⟨⟨⟨0⟩,⟨0⟩,.RequestReceived Witness.peer.server ⟨1⟩ ⟨[9]⟩⟩,by decide +kernel,
      rfl,rfl,by decide +kernel⟩
  · exact ⟨⟨⟨1⟩,⟨2⟩,Witness.snapshot⟩,by decide +kernel,rfl,rfl,by decide +kernel⟩
  · exact ⟨⟨⟨1⟩,⟨2⟩,Witness.snapshot⟩,by decide +kernel,rfl,rfl,by decide +kernel⟩
  · exact ⟨⟨⟨3⟩,⟨6⟩,.PolicyApplied Witness.peer ⟨0⟩ ⟨0⟩ false ⟨[]⟩⟩,by decide +kernel,
      rfl,rfl,by decide +kernel⟩

/-- A concrete independent check of the additional sender-only erasure.
The ordinary CEK facts use separate identifiers at both endpoints. -/
def cleanupSample (ep : Endpoint) : History :=
  fixture [.Erase ep ⟨11⟩ ⟨3⟩ (some ⟨12⟩), .Erase ⟨0⟩ ⟨8⟩ ⟨2⟩ none,
    .Erase ⟨1⟩ ⟨8⟩ ⟨2⟩ none,
    .LongTermExposure ep Witness.target ⟨[⟨21⟩]⟩ ⟨[⟨81⟩]⟩]

def sampleCut : Cleanup :=
  ⟨⟨2⟩,⟨1⟩,⟨2⟩,⟨1⟩,⟨2⟩,⟨8⟩,⟨2⟩,none,⟨3⟩,.senderSigning ⟨30⟩⟩

theorem sender_example (k : Class) :
    let x := Witness.flowChannel .one k
    let h := cleanupSample (sender x)
    cleanupOK x h sampleCut ∧ senderErased x h sampleCut ⟨11⟩ ⟨3⟩ ⟨12⟩ ⟨0⟩ := by
  dsimp only
  constructor
  · cases k with
    | request => unfold cleanupOK; dsimp only [sampleCut]; decide +kernel
    | response c => cases c <;> unfold cleanupOK <;> dsimp only [sampleCut] <;> decide +kernel
  · exact ⟨⟨0⟩,⟨0⟩,by decide,by decide,by decide,by decide,by simp [Has,cleanupSample,fixture]⟩

theorem wrong_sender :
    ¬ senderErased (Witness.flowChannel .one .request) (cleanupSample ⟨1⟩) sampleCut
      ⟨11⟩ ⟨3⟩ ⟨12⟩ ⟨0⟩ := by
  rintro ⟨i,id,_,_,_,_,ev⟩
  simp [Has,cleanupSample,fixture,sender,Witness.flowChannel,Witness.channel,Class.direction] at ev

/-- A fixture is provisioned for exactly one externally chosen scope,
including its observer, prior information and horizon. All event checks,
the device API and direct visibility are inherited from Witness.device. -/
def fixtureScope (shared : Bool) : DeviceScope :=
  if shared then Witness.sharedScope true else Witness.scope true

def fixtureDevice (shared : Bool) : DeviceBound :=
  { Witness.device with
    installedHonestThroughLeak := fun s h =>
      s = fixtureScope shared ∧ Witness.device.installedHonestThroughLeak s h }

/-- Exercise the full G6a transfer for both profiles. The two released
DE-PWD outputs straddle the snapshot. The agreement result is recorded
by the provider but absent from the observer's view in this fixture. -/
theorem g6a_fixture (shared : Bool) :
    let d := fixtureDevice shared
    let s := fixtureScope shared
    let h := Witness.deviceTrace
    deviceEligible d s h ∧
    d.derives (view s.initial s.observer h s.horizon) ⟨120⟩ ∧
    d.derives (view s.initial s.observer h s.horizon) ⟨121⟩ ∧
    G6a d h := by
  have eligible : deviceEligible Witness.device (fixtureScope shared) Witness.deviceTrace := by
    cases shared
    · exact Witness.deviceAntecedent
    · exact Witness.sharedProfileInputs.2
  have observed : view (fixtureScope shared).initial (fixtureScope shared).observer
      Witness.deviceTrace (fixtureScope shared).horizon =
        [⟨120⟩, ⟨70⟩, ⟨71⟩, ⟨121⟩] := by
    cases shared <;> exact Witness.twoOutputs.2.2.2.2.2
  refine ⟨⟨eligible.1, ⟨rfl,eligible.2.1⟩, eligible.2.2⟩, ?_, ?_, ?_⟩
  · change (⟨120⟩ : Term) ∈ _
    rw [observed]
    decide
  · change (⟨121⟩ : Term) ∈ _
    rw [observed]
    decide
  apply g6a_by_roles _ _ (fun _ => [⟨120⟩, ⟨70⟩, ⟨71⟩, ⟨121⟩])
  · intro s hs
    have eq : s = fixtureScope shared := hs.2.1.1
    subst s
    intro v known _
    rw [observed] at known
    exact known
  · intro s hs
    have eq : s = fixtureScope shared := hs.2.1.1
    subst s
    refine ⟨?_, ?_, ?_⟩
    · rintro ⟨n⟩ v ev mem
      change v.val = n + 100 at ev
      simp only [List.mem_cons, List.not_mem_nil, or_false] at mem
      rcases mem with rfl | rfl | rfl | rfl <;> simp only at ev
      · have : n = 20 := by omega
        subst n
        exact .inr (Witness.providerInputs shared).2.1
      · omega
      · omega
      · have : n = 21 := by omega
        subst n
        exact .inr (Witness.providerInputs shared).2.2
    · rintro _ _ ⟨_,rfl⟩ mem
      exact False.elim ((by decide : (⟨142⟩ : Term) ∉ [⟨120⟩, ⟨70⟩, ⟨71⟩, ⟨121⟩]) mem)
    · intro v hidden mem
      change v.val ≥ 200 at hidden
      simp only [List.mem_cons, List.not_mem_nil, or_false] at mem
      rcases mem with rfl | rfl | rfl | rfl <;> simp only at hidden <;> omega

theorem incomplete_shared_inventory :
    ¬ rolePremises Witness.device
      {Witness.sharedScope true with agreementAliases := ⟨[⟨50⟩]⟩} Witness.deviceTrace ∧
    ¬ rolePremises Witness.device
      {Witness.sharedScope true with agreementAliases := ⟨[⟨50⟩,⟨51⟩,⟨52⟩]⟩} Witness.deviceTrace ∧
    rolePremises Witness.device
      {Witness.sharedScope true with agreementAliases := ⟨[⟨51⟩,⟨50⟩]⟩} Witness.deviceTrace := by
  unfold rolePremises
  dsimp only [Witness.device,Witness.sharedScope,Witness.scope]
  decide +kernel

end Privacy.PackageC

end Statements

/- Phase 4 P. L741–751. Project one trace continuously by local owner.
For unscoped receipt rows the client process identity is supplied by the
execution, not inferred from a route. Keep the same transport View and
global commit and occurrence identifiers at every prefix. -/
namespace Statements.Privacy.P4Client
open Statements.Transport

def actor (v : View) (rxOwner : Occurrence → Endpoint) (id : Occurrence) :
    Event → Option Endpoint
  | .ClientSend q .. => some (v.localClient q.peer)
  | .PendingCreated p => some (v.localClient p.peer)
  | .ResponseReceived .. => some (rxOwner id)
  | .EnvelopeChecked rx .. | .SigVerified rx .. | .Rejected rx .. => some (rxOwner rx)
  | .ResponseAcceptedAndConsumed _ _ a _ => some (v.localClient a.peer)
  | .Erase ep .. => some ep
  | _ => none

def project (v : View) (rxOwner : Occurrence → Endpoint) (ep : Endpoint) (h : History) :
    History :=
  ⟨h.rows.filter fun r => decide (actor v rxOwner r.id r.event = some ep)⟩

theorem at_owner (v rxOwner ep h i id e) :
    Has (project v rxOwner ep h) i id e ↔ Has h i id e ∧ actor v rxOwner id e = some ep := by
  simp [Has,project]

theorem continuous (v rxOwner ep left right) :
    (project v rxOwner ep ⟨left ++ right⟩).rows =
    (project v rxOwner ep ⟨left⟩).rows ++ (project v rxOwner ep ⟨right⟩).rows := by
  simp [project]

theorem ordered (v rxOwner ep h) (wf : Trace.WellFormed h) :
    Trace.WellFormed (project v rxOwner ep h) := by
  have sub : (project v rxOwner ep h).rows.Sublist h.rows := List.filter_sublist
  exact ⟨wf.1.sublist (sub.map _),wf.2.sublist sub⟩

theorem same_commit (v rxOwner h i q hdr wire) (p : Pending) (pendingId : Occurrence)
    (send : Has h i p.sent (.ClientSend q hdr wire))
    (created : Has h i pendingId (.PendingCreated p)) (peer : q.peer = p.peer) :
    let localH := project v rxOwner (v.localClient p.peer) h
    Has localH i p.sent (.ClientSend q hdr wire) ∧ Has localH i pendingId (.PendingCreated p) :=
  ⟨(at_owner ..).mpr ⟨send,by simp [actor,peer]⟩, (at_owner ..).mpr ⟨created,rfl⟩⟩

theorem local_ante (v rxOwner ep h x) :
    LocalAnte v (project v rxOwner ep h) x ↔
      LocalAnte v h x ∧ v.localClient x.a.peer = ep := by
  simp only [LocalAnte,at_owner,actor,Option.some.injEq]
  exact ⟨fun ⟨⟨a,b⟩,c⟩ => ⟨⟨a,c⟩,b⟩,fun ⟨⟨a,c⟩,b⟩ => ⟨⟨a,b⟩,c⟩⟩

theorem eligible (v : View) (rxOwner h) (x : Consumption) (p : Pending) :
    Eligible v (project v rxOwner (v.localClient x.a.peer) h) x p ↔ Eligible v h x p := by
  unfold Eligible
  constructor
  · rintro ⟨a,b,c,d,e,f,g,j,i,id,k,q,hdr,w,lt,hp,le,hq,rest⟩
    exact ⟨a,b,c,d,e,f,g,j,i,id,k,q,hdr,w,lt,((at_owner ..).mp hp).1,
      le,((at_owner ..).mp hq).1,rest⟩
  · rintro ⟨a,b,c,d,e,f,g,j,i,id,k,q,hdr,w,lt,hp,le,hq,rest⟩
    exact ⟨a,b,c,d,e,f,g,j,i,id,k,q,hdr,w,lt,(at_owner ..).mpr ⟨hp,by simp [actor,b]⟩,
      le,(at_owner ..).mpr ⟨hq,by simp [actor,rest.1,b]⟩,rest⟩

/-- The same owner of the actual receipt determines inclusion of the
envelope and signature checks. A failed delivery never implies acceptance. -/
theorem local_checks (v : View) (rxOwner : Occurrence → Endpoint) (ep h) (x : Consumption)
    (own : rxOwner x.rx = ep) (hdr : Bytes) :
    let localH := project v rxOwner ep h
    let env := Event.EnvelopeChecked x.rx (v.config x.idx x.a.peer.ctx)
      (some x.a.peer) (some x.a.mode) x.a.session hdr true
    let sig := Event.SigVerified x.rx x.a.peer (v.signerRole .response)
      x.a.ssk x.a.signingInput true
    (AtOrBefore localH x.idx env ↔ AtOrBefore h x.idx env) ∧
    (AtOrBefore localH x.idx sig ↔ AtOrBefore h x.idx sig) := by
  simp [AtOrBefore,at_owner,actor,own]

/-- Receipt provenance is a separate premise, so client selection never
uses untrusted delivery metadata. No change of owner can fabricate G4a. -/
theorem preserve (v rxOwner h ep) (g : G4a v h)
    (origin : ∀ x, LocalAnte v h x → rxOwner x.rx = v.localClient x.a.peer) :
    G4a v (project v rxOwner ep h) := by
  intro x hx
  obtain ⟨real,rfl⟩ := (local_ante ..).mp hx
  obtain ⟨⟨i,route,w,le,hr⟩,⟨p,hp,eq,unique⟩,reg,⟨hdr,env,auth⟩,sig,used,once⟩ := g x real
  have own := origin x real
  have ck := local_checks v rxOwner _ h x own hdr
  refine ⟨⟨i,route,w,le,(at_owner ..).mpr ⟨hr,by simp [actor,own]⟩⟩,
    ⟨p,(eligible ..).mpr hp,eq,fun q hq => unique q ((eligible ..).mp hq)⟩,reg,
    ⟨hdr,ck.1.mpr env,auth⟩,ck.2.mpr sig,used,?_⟩
  exact fun y hy => once y ((local_ante ..).mp hy).1

open Statements.Transport.Example (view req pending consume reply loss timeout notConsumed bytes peer)

theorem reply_projection (m cl) :
    let v := Statements.Transport.Example.view (req m 1)
    let h := project v (fun _ => ⟨0⟩) ⟨0⟩ (fixture (reply m cl))
    LocalAnte v h (consume m cl) ∧ Eligible v h (consume m cl) (pending m) := by
  let a := Statements.Transport.Example.replyAnte m cl
  exact ⟨(local_ante ..).mpr ⟨a.1.1,rfl⟩,(eligible ..).mpr a.2.1⟩

theorem dispositions (m : Mode) :
    let v := Statements.Transport.Example.view (req m 1)
    let log := project v (fun _ => ⟨0⟩) ⟨0⟩
    loss.transportFailed ∧ notConsumed (log loss.trace) ∧
    (pending m).expires = some (timeout m).localTime ∧
    Has (log (timeout m).trace) ⟨4⟩ ⟨4⟩ (.ResponseReceived peer.client default (bytes 32)) ∧
    Has (log (timeout m).trace) ⟨5⟩ ⟨5⟩ (.Rejected ⟨4⟩ default default) ∧
    notConsumed (log (timeout m).trace) := by cases m <;> decide

end Statements.Privacy.P4Client

/- Phase 4 P. L709–713 and L733. Add the publications of actual
producers in place, keeping original observations as well. The model
adapter supplies the wire interpretation, acquisitions and additional
role outputs. None are filtered by a safety or admissibility test. -/
namespace Statements.Privacy.P4
open PackageC

def copied (o : Observer) (cut : Index) (r : Row) : Option Term :=
  match r.event with
  | .Observation who _ value => if who = o ∧ r.idx ≤ cut then some value else none
  | _ => none

def annotations (o : Observer) (r : Row) (start : Nat) : List Term → List Row
  | [] => []
  | v :: vs => ⟨r.idx,⟨start⟩,.Observation o r.id v⟩ :: annotations o r (start+1) vs

def instrument (o : Observer) (actual : Row → List Term) : Nat → List Row → List Row
  | _, [] => []
  | k, r :: rs => r :: (annotations o r k (actual r) ++
      instrument o actual (k + (actual r).length) rs)

def fresh (rs : List Row) := (rs.map (·.id.val)).foldr Nat.max 0 + 1

def publish (o : Observer) (actual : Row → List Term) (h : History) : History :=
  ⟨instrument o actual (fresh h.rows) h.rows⟩

/-- Independently read a producer stream. Each occurrence may already
publish an observation. Then include its additional terms in their
declared order, even when two terms or two releases coincide. -/
def stream (o : Observer) (actual : Row → List Term) (h : History) (cut : Index) :=
  h.rows.flatMap fun r =>
    (copied o cut r).toList ++ if r.idx ≤ cut then actual r else []

theorem observed (o r k vs cut) :
    (annotations o r k vs).filterMap (copied o cut) =
      if r.idx ≤ cut then vs else [] := by
  induction vs generalizing k with
  | nil => simp [annotations]
  | cons v vs ih =>
    by_cases h : r.idx ≤ cut <;> simp [annotations,copied,h,ih]

theorem ordered (init o actual h cut) :
    view init o (publish o actual h) cut = init ++ stream o actual h cut := by
  change init ++ (instrument o actual (fresh h.rows) h.rows).filterMap (copied o cut) = _
  unfold stream
  congr 1
  generalize fresh h.rows = k
  induction h.rows generalizing k with
  | nil => rfl
  | cons r rs ih =>
    simp only [instrument,List.flatMap_cons,List.filterMap_cons,List.filterMap_append,
               observed,ih,List.append_assoc]
    cases copied o cut r <;> simp

theorem tagged (o r k vs v) (hv : v ∈ vs) :
    ∃ id, (⟨r.idx,id,.Observation o r.id v⟩ : Row) ∈ annotations o r k vs := by
  induction vs generalizing k with
  | nil => contradiction
  | cons w ws ih =>
    rcases List.mem_cons.mp hv with rfl | hv
    · exact ⟨⟨k⟩,List.mem_cons_self ..⟩
    obtain ⟨id,m⟩ := ih (k+1) hv
    exact ⟨id,List.mem_cons_of_mem _ m⟩

theorem at_source (o actual h r) (hr : r ∈ h.rows) :
    r ∈ (publish o actual h).rows ∧
      ∀ v ∈ actual r, ∃ id, Has (publish o actual h) r.idx id (.Observation o r.id v) := by
  unfold Has publish
  generalize fresh h.rows = k
  generalize h.rows = hist at *
  induction hist generalizing k with
  | nil => contradiction
  | cons a rs ih =>
    rcases List.mem_cons.mp hr with rfl | hr
    · refine ⟨List.mem_cons_self ..,?_⟩
      intro v hv
      obtain ⟨id,m⟩ := tagged o r k (actual r) v hv
      exact ⟨id,List.mem_cons_of_mem _ (List.mem_append_left _ m)⟩
    obtain ⟨m,hv⟩ := ih (k + (actual a).length) hr
    refine ⟨List.mem_cons_of_mem _ (List.mem_append_right _ m),?_⟩
    intro v heard
    obtain ⟨id,m'⟩ := hv v heard
    exact ⟨id,List.mem_cons_of_mem _ (List.mem_append_right _ m')⟩

theorem deduction (s : Symbolic) (o actual h cut v) :
    s.derives (view (s.initial o) o (publish o actual h) cut) v ↔
      s.derives (s.initial o ++ stream o actual h cut) v := by
  rw [ordered]

/-- Every checked OPAQUE wrap in the existing statement fixture has a
real send row at the selected occurrence. Later loss of signing
authority is irrelevant to the operation. Wrapping key choice remains
the symbolic profile of Witness.symbolic. -/
theorem wrapping (x : Channel) (h : History) (used sess exported derived)
    (honest : Witness.symbolic.honestWrapAt x h)
    (wrapped : Witness.symbolic.opaqueWrap x h used sess exported derived) :
    wrapOK used sess exported derived ∧
    ∃ i, (∃ q hdr wire, x.kind = .request ∧
            Has h i x.send (.ClientSend q hdr wire) ∧ q.peer = x.peer ∧ q.session = x.session) ∨
         (∃ k a hdr wire, x.kind = .response k ∧
            Has h i x.send (.ServerResponseSent x.request a hdr wire) ∧
            a.peer = x.peer ∧ a.class = k ∧ a.session = x.session) := by
  obtain ⟨_,rfl,rfl,rfl,rfl⟩ := wrapped
  refine ⟨by unfold wrapOK; decide,?_⟩
  obtain ⟨⟨i,id,e⟩,mem,t⟩ := List.any_eq_true.mp honest.1
  simp only [Bool.and_eq_true,beq_iff_eq] at t
  obtain ⟨idEq,t⟩ := t
  subst id
  refine ⟨i,?_⟩
  cases k : x.kind <;> cases e <;> simp [k] at t
  · exact .inl ⟨_,_,_,rfl,mem,t⟩
  · obtain ⟨⟨⟨eq,a⟩,b⟩,c⟩ := t
    rw [eq]
    exact .inr ⟨_,_,_,_,rfl,mem,a,b,c⟩

end Statements.Privacy.P4

namespace Statements.Privacy.P4

/-- Fixture vocabulary only. Reuse its complete outer token numbering.
Acquire all snapshots in the exposure fixtures. There are no additional
role outputs in this channel example. -/
def wire (w : Bytes) : Term := ⟨200 + (w.val.headD 0).toNat⟩
def sources := PackageC.sourceTerms wire (fun _ => true) (fun _ => [])

def labels (r : Row) : List Term :=
  match r.event with
  | .Observation _ _ v => [v]
  | _ => []

theorem observed_label (r o i v) (hv : v ∈ (copied o i r).toList) :
    v ∈ labels r := by
  cases r with
  | mk j id e =>
    cases e <;> simp [copied,labels] at hv ⊢
    exact hv.2.symm

/-- Check the finite event and release vocabulary by kernel reduction.
Wire values start at 200, disclosure and snapshot labels at 70. This
uses no premise about a successful observer or derivability. -/
theorem fixture_labels (t : Witness.Transport) (d : Direction) (late : Bool) :
    let k := if d = .request then Class.request else .response .success
    let h := if late then Witness.lateFlow t k else Witness.flow t k
    h.rows.all (fun r => (labels r ++ sources r).all (fun v => 70 ≤ v.val)) = true := by
  cases t <;> cases d <;> cases late <;> decide +kernel

/-- Plain membership is exactly the deduction parameter of the existing
Lean witness. This theorem concerns its finite vocabulary only. ACL2
supplies the separate constructor/destructor deduction proofs. -/
theorem fixture_g3s (t : Witness.Transport) (d : Direction) (late : Bool) :
    let k := if d = .request then Class.request else .response .success
    let h := if late then Witness.lateFlow t k else Witness.flow t k
    G3s Witness.symbolic (publish Witness.obs sources h) := by
  intro k h
  constructor
  · intro x used sess exported derived _ honest op
    exact (wrapping x _ _ _ _ _ honest op).1
  intro x cleanup kind v birth eligible i _ _ hv
  obtain ⟨_,_,_,freshTerm,absent,_⟩ := eligible
  have bound : v.val < 70 := by
    rw [freshTerm.1]
    cases kind <;> decide
  change v ∈ view _ _ _ _ at hv
  by_cases same : x.observer = Witness.obs
  · rw [same,ordered] at hv
    rcases List.mem_append.mp hv with prior | output
    · exact absent (by rw [same]; exact prior)
    obtain ⟨r,mem,values⟩ := List.mem_flatMap.mp output
    have facts : (labels r ++ sources r).all (fun w => 70 ≤ w.val) = true :=
      List.all_eq_true.mp (fixture_labels t d late) r mem
    have low : v ∈ labels r ++ sources r := by
      rcases List.mem_append.mp values with val | val
      · exact List.mem_append_left _ (observed_label _ _ _ _ val)
      · split at val
        · exact List.mem_append_right _ val
        contradiction
    exact (Nat.not_le_of_lt bound) (of_decide_eq_true (List.all_eq_true.mp facts _ low))
  · have other (r : Row) (j vs) :
        (annotations Witness.obs r j vs).filterMap (copied x.observer i) = [] := by
      induction vs generalizing j with
      | nil => rfl
      | cons w ws ih => simp [annotations,copied,Ne.symm same,ih]
    have unchanged (rs j) :
        (instrument Witness.obs sources j rs).filterMap (copied x.observer i) =
        rs.filterMap (copied x.observer i) := by
      induction rs generalizing j with
      | nil => rfl
      | cons r rs ih => simp only [instrument,List.filterMap_cons,List.filterMap_append,
          other,List.nil_append,ih]
    unfold view publish at hv
    rcases List.mem_append.mp hv with prior | out
    · exact absent prior
    change v ∈ (instrument Witness.obs sources (fresh h.rows) h.rows).filterMap
      (copied x.observer i) at out
    rw [unchanged] at out
    obtain ⟨r,mem,seen⟩ := List.mem_filterMap.mp out
    have facts : (labels r ++ sources r).all (fun w => 70 ≤ w.val) = true :=
      List.all_eq_true.mp (fixture_labels t d late) r mem
    have inLabels := observed_label r x.observer i v (by simp [seen])
    exact (Nat.not_le_of_lt bound) (of_decide_eq_true
      (List.all_eq_true.mp facts _ (List.mem_append_left _ inLabels)))

end Statements.Privacy.P4

namespace Statements.Privacy.P4Client
open Statements.Transport.Example (finalReply bind req pending ans sid bytes)

/-- Actual fixed final-response fixture. The server still needs the old
key after retiring authority. The client keeps its own copy until the
authenticated disposition. A6a and A6b concern effective destruction. -/
theorem final_use (m : Mechanism) :
    let h := finalReply m
    let a := ans .two .success
    let key := (bind m).key
    Has h ⟨6⟩ ⟨7⟩ (.SessionEnded sid ⟨0⟩ ⟨100⟩) ∧
    Has h ⟨8⟩ ⟨8⟩ (.ServerResponseSent ⟨4⟩ a (bytes 9) (bytes 32)) ∧
    Has h ⟨9⟩ ⟨9⟩ (.Erase ⟨1⟩ ⟨sid.id⟩ ⟨1⟩ (some key)) ∧
    Has h ⟨13⟩ ⟨13⟩ (.ResponseAcceptedAndConsumed ⟨10⟩ ⟨1⟩ a ⟨100⟩) ∧
    Has h ⟨14⟩ ⟨14⟩ (.Erase ⟨0⟩ ⟨sid.id⟩ ⟨1⟩ (some key)) ∧
    (h.rows.drop 9).all (fun r => match r.event with
      | .ServerResponseSent .. | .SessionCreated .. | .ServiceAccepted .. => false
      | _ => true) ∧ (h.rows.drop 15).isEmpty := by
  cases m <;> decide +kernel

/-- An unrelated owner cannot see or consume this entry. Both identities
survive when the send and creation share one logical commit. -/
theorem simultaneous (ep : Endpoint) :
    let v := Statements.Transport.Example.view (req .two 1)
    let h : History := ⟨[⟨⟨0⟩,⟨0⟩,.ClientSend (req .two 1) (bytes 7) (bytes 31)⟩,
                          ⟨⟨0⟩,⟨1⟩,.PendingCreated (pending .two)⟩]⟩
    let localH := project v (fun _ => ⟨0⟩) ep h
    localH.rows = if ep = ⟨0⟩ then h.rows else [] := by
  by_cases e : ep = ⟨0⟩
  · subst ep
    decide
  · simp [project,actor,Statements.Transport.Example.view,e,Ne.symm e]

end Statements.Privacy.P4Client
