import Statements.W510c3

/-! GOALS 708–722, 1337–1339. Finite symbolic trials, with separate
provider premises. No distribution or distinguishing bound. -/
namespace Statements.W510c3b
open Privacy W510c3

abbrev Data := List (List Nat)
def line (d : Data) (b : Bool) (i : Nat) : List Nat :=
  d[4 * b.toNat + i]?.getD []
def val (xs : List Nat) (i : Nat) := xs[i]?.getD 0
def spec (d : Data) := line d false 0
def number (d : Data) := val (spec d) 0
def profile (d : Data) := val (spec d) 2
def kind (d : Data) := val (spec d) 3
def plan (d : Data) := val (spec d) 5
def chan (d : Data) : Channel :=
  let x := pairChoice (number d) (profile d) (kind d) (plan d) (val (spec d) 12)
  -- Local handles for the protected list in c3bl-protected. Suite
  -- interpretation remains with the CX terms and provider profile.
  { x with lineage := (List.range (if profile d == 0 then 6 else 8)).map fun i => ⟨i+1⟩ }

-- These operations are declared from the common scenario before
-- the exchange. A role-scoped command has one authenticated tag.
def permitted (d : Data) : List Nat :=
  let first := if profile d == 0 then [] else if profile d == 1 then [3,4] else [5,6]
  let service := if profile d == 0 then 1 else 2
  first ++ [service] ++ (if number d == 13 then [3,4] else
    if number d == 14 then [7] else [service])

def scopes (h : History) : List Nat := h.rows.filterMap fun r =>
  match r.event with
  | .ClientSend q .. => some (if q.peer == pairPeer then q.type.val else 0)
  | .ClientRevoked p _ => some (if p == pairPeer then 7 else 0)
  | .RevealSession .. | .LongTermExposure .. | .DBLeak .. | .ExtractDevice .. |
    .ClientControl .. | .ServerControl .. | .LeakFactor .. => some 0
  | _ => none

-- All aliases use the very same resolver, independent of world and
-- cut. The resolver is supplied by the provider, including old names.
def canRelease (resolve : Scope → Option KeyRef) (protectedKeys : List KeyRef)
    (plaintext : Bool) (handle : Scope) : Bool :=
  !plaintext && (resolve handle).any (fun k => !protectedKeys.contains k)

theorem aliasDenied {resolve : Scope → Option KeyRef} {ks : List KeyRef}
    {h : Scope} {key : KeyRef} (found : resolve h = some key) (target : key ∈ ks) :
    canRelease resolve ks false h = false := by
  simp [canRelease, found, target]

theorem directDenied (resolve : Scope → Option KeyRef) (ks : List KeyRef) (h : Scope) :
    canRelease resolve ks true h = false := by rfl

-- Each full observation is interned with a pair-local dictionary.
-- c3bx-roundtrip checks recovery of the term and of its label.
def label (v : Term) : Term := ⟨v.val % 256⟩
def actual (d : Data) (b : Bool) := (line d b 2).map fun n => (⟨n⟩ : Term)
def obs : Observer := ⟨0⟩
def disclosures (h : History) := h.rows.filterMap fun r =>
  match r.event with
  | .Observation o _ v => if o == obs then some (label v) else none
  | _ => none

-- Initial frame and installation, then nine outputs per exchange.
-- The last administrative command contributes three, with no wire.
def stamp (j : Nat) :=
  if j < 16 then 0 else
    4 * (1 + (j-16)/9) + (if (j-16)%9 < 5 then 0 else 1)

def observed (d : Data) (b : Bool) : List Row :=
  (actual d b).zipIdx.map fun (v,j) =>
    ⟨⟨stamp j⟩, ⟨300+j⟩, .Observation obs ⟨500+j⟩ v⟩

def test (d : Data) (b : Bool) : Test :=
  let raw := line d b 0
  let x := chan d
  let id : TestId := ⟨number d⟩
  let a := pairField (val raw 6)
  let c := pairField (val raw 7)
  let sel : Row := ⟨⟨val raw 4⟩, ⟨201⟩,
    .TestSelected id x.peer x.kind.direction x.mode x.session a c x.observer x.schedule⟩
  let link : Row := ⟨⟨val raw 10⟩, ⟨202⟩, .TestBound id ⟨val raw 11⟩⟩
  let emission := ((pairTrace (raw.drop 13)).find? (fun r => r.id.val == val raw 8)).getD default
  ⟨id, x, none, a, c, sel, link, emission⟩

def place (x : Row) : List Row → List Row
  | [] => [x]
  | y :: ys => if x.idx.val ≤ y.idx.val then x :: y :: ys else y :: place x ys

def history (d : Data) (b : Bool) : History :=
  let t := test d b
  let events := pairTrace ((line d b 0).drop 13) ++ [t.selection, t.binding]
  ⟨events.foldr place (observed d b)⟩

def trial (d : Data) (b output : Bool) : Trial := ⟨history d b, test d b, output⟩

def expectedEnd (d : Data) : List Nat :=
  if number d == 13 then [5,4,1,1,2] else if number d == 14 then [4,7,0,1,0]
  else if profile d == 0 then [2,1,1,0,0] else [4,2,1,0,1]

-- The byte is an input to the service, not an outcome to be compared.
def expected (d : Data) (b : Bool) :=
  [plan d, if profile d == 0 then 1 else 2, plan d,
   if kind d == 2 then 2 else 1, if kind d == 0 then 0 else if b then 66 else 65]
   ++ expectedEnd d

def legalScope (d : Data) (s : Scope) : Bool := (permitted d).contains s.val

def safe (h : History) : Bool := h.rows.all fun r =>
  match r.event with
  | .ClientSend .. | .RequestReceived .. | .ServerResponseSent .. |
    .TestSelected .. | .TestBound .. | .Observation .. | .ClientRevoked .. => true
  | _ => false

def one (h : History) (id : TestId) : Bool :=
  (h.rows.filterMap fun r => match r.event with
    | .TestSelected i .. => some i | _ => none) == [id]

def resources (d : Data) : Resources :=
  ⟨0, (chan d).horizon.val, 1, 1, 0, [1,1], 0, permitted d⟩

-- Contract arguments are declarations of external semantics, never
-- the desired conclusion about either execution or its observer.
structure Provider where
  resolve : Profile → Scope → Option KeyRef
  accepts : Profile → Channel → Bytes → Prop
  fixedEncoding : Profile → Class → Nat → Prop
  aliasesComplete : Profile → Peer → Prop
  authenticRoles : Profile → Peer → Prop
  serviceOutputs : Profile → TypeId → Class → Prop

def needs (p : Provider) (d : Data) : Prop :=
  let x := chan d
  let f : Profile := ⟨profile d⟩
  p.accepts f x (pairField 65) ∧ p.accepts f x (pairField 66) ∧
  p.fixedEncoding f x.kind 1 ∧ p.aliasesComplete f x.peer ∧
  p.authenticRoles f x.peer ∧ p.serviceOutputs f x.service x.kind

def rules (d : Data) : ScheduleContract :=
  { Witness.rules with
    honestThroughExchange := fun x h =>
      Witness.noControl h = true ∧ Witness.emission x h = true
    noMatchingRevealOrDirectReturn := fun _ h => safe h = true
    admittedHistory := fun _ h => scopes h = permitted d }

def proper (d : Data) (b : Bool) (h : History) (bindingTime : Nat) : Bool :=
  pairSelected (line d b 0) && line d b 1 == expected d b &&
  line d b 3 == [4,12] &&
  (actual d b).length == 16 + 9 * (permitted d).length - (if number d == 14 then 6 else 0) &&
  h.rows.any (fun r => r.idx.val > bindingTime &&
    match r.event with | .ServerResponseSent .. | .ClientRevoked .. => true | _ => false)

-- In this finite interface 0 is invalid, 1..7 are scoped calls,
-- 8 is a direct return. Higher handles are key disclosure queries.
def query (p : Provider) (d : Data) (s : Scope) : Bool :=
  if s.val < 8 then legalScope d s
  else canRelease (p.resolve ⟨profile d⟩) (chan d).lineage (decide (s.val = 8)) s

theorem protectedQuery {p : Provider} {d : Data} {s : Scope} {key : KeyRef}
    (release : 8 < s.val) (found : p.resolve ⟨profile d⟩ s = some key)
    (protectedKey : key ∈ (chan d).lineage) : query p d s = false := by
  have ne : s.val ≠ 8 := Nat.ne_of_gt release
  unfold query
  split
  · omega
  rw [decide_eq_false ne]
  exact aliasDenied found protectedKey

theorem scopedQueries {d : Data} (p : Provider) {xs : List Nat}
    (valid : ∀ n ∈ xs, n < 8 ∧ legalScope d ⟨n⟩ = true) :
    ∀ n ∈ xs, query p d ⟨n⟩ = true := by
  intro n hn
  simp [query, (valid n hn).1, (valid n hn).2]

def api (p : Provider) (d : Data) : Interface where
  field := some
  profile := ⟨profile d⟩
  observer := obs
  resources := resources d
  boundedInteractive := fun o r => o = obs ∧ r.queries = permitted d
  rules := rules d
  observedThrough := fun h o => view [] o h
  actualOutputs := fun h o i => h.rows.filterMap fun r =>
    if r.idx.val > i.val then none else match r.event with
      | .Observation who _ v => if who == o then some v else none
      | _ => none
  disclosures := disclosures
  publicPrefix := fun h => view [] obs h
  permittedQuery := fun _ _ s => query p d s = true
  respectsInterface := fun permits w =>
    ∀ n ∈ scopes w.history, permits (view [] obs w.history w.challenge.selection.idx) (resources d) ⟨n⟩
  allowedPair := fun pre x a c =>
    needs p d ∧ pre = (actual d false).take (16 + 9 * (plan d - 1)) ∧
    x.service = (chan d).service ∧ a = pairField 65 ∧ c = pairField 66
  hypothetical := fun _ v => history d (v == pairField 66)
  oneSelection := fun h id => one h id = true
  honestWholeSendAndFollow := fun b w => proper d b w.history w.challenge.binding.idx.val = true

-- All cuts of the unfiltered W5.10a/P4P stream, including cuts inside
-- a commit. Equal disclosure is deliberately weaker than raw equality.
theorem projectedCuts {l r : List Term} (eq : l.map label = r.map label) (n : Nat) :
    (l.take n).map label = (r.take n).map label := by
  simpa only [List.map_take] using congrArg (List.take n) eq

end Statements.W510c3b
