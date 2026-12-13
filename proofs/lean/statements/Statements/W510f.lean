import Statements.Joint

/-! Client-local transport and timeout transitions alongside the existing
serialized server store. A delivery's local entry and verification results
are explicit inputs. They carry no assertion about a server send. -/
namespace Statements.Joint.Client

inductive Status where
  | waiting | failed | expired | consumed
  deriving DecidableEq, Repr

structure Record where
  pending : Pending
  status : Status
  deriving DecidableEq, Repr

structure Local where
  now : Time := ⟨100⟩
  next : Nat := 1
  occurrence : Nat := 1
  lookup : Entry → Option Record := fun _ => none
  deriving Inhabited

structure State where
  server : Store := {}
  commits : Nat := 0
  client : Local := {}
  deriving Inhabited

/-- The selected entry is local delivery context. Candidate matching also
checks all live entries and rejects ambiguity. No wire binding to this
identifier or server-origin claim is assumed. The Boolean checks stand for
the adapter's verified envelope, authenticated header, signature, response
schema and final-reply authorization. -/
structure Delivery where
  entry : Entry
  response : Response
  registeredSSK : KeyRef
  route : Route := default
  wire : Bytes := default
  envelopeOK : Bool
  headerOK : Bool
  signatureOK : Bool
  schemaOK : TypeId → ResponseClass → Bool
  finalAllowed : Pending → Bool

inductive Step where
  | send (q : Request) (header wire : Bytes) (deadline : Time)
  | terminal (entry : Entry)
  | tick (now : Time)
  | deliver (d : Delivery)
  | server (x : Input)

structure Result where
  post : State
  events : List (Occurrence × Event) := []
  serverEvents : List (Nat × Event) := []

def beforeDeadline (p : Pending) (now : Time) : Bool :=
  p.expires.all (now < ·)

def eligible (now : Time) (d : Delivery) (r : Record) : Bool :=
  r.status == .waiting && beforeDeadline r.pending now &&
  r.pending.peer == d.response.peer && r.pending.nonce == d.response.nonce &&
  r.pending.mode == d.response.mode && r.pending.session == d.response.session &&
  d.envelopeOK && d.headerOK && d.signatureOK && d.response.ssk == d.registeredSSK &&
  d.schemaOK r.pending.type d.response.class && d.finalAllowed r.pending

def candidates (l : Local) (d : Delivery) : List Nat :=
  (List.range l.next).filter fun i => (l.lookup ⟨i⟩).any (eligible l.now d)

def accepted (l : Local) (d : Delivery) : Bool :=
  match candidates l d with
  | [i] => i == d.entry.val
  | _ => false

def ticket (l : Local) (q : Request) (deadline : Time) : Pending :=
  ⟨⟨l.next⟩, ⟨l.occurrence⟩, q.peer, q.mode, q.session, q.nonce, q.type, some deadline⟩

def ready (l : Local) (deadline : Time) : Bool :=
  decide (l.now < deadline) && (l.lookup ⟨l.next⟩).isNone

def write (l : Local) (entry : Entry) (r : Record) : Local :=
  { l with lookup := fun e => if e = entry then some r else l.lookup e }

def close (l : Local) (entry : Entry) (reason : Status) : Local :=
  match l.lookup entry with
  | some r => if r.status = .waiting then write l entry { r with status := reason } else l
  | none => l

def expire (now : Time) (r : Record) : Record :=
  if r.status = .waiting ∧ beforeDeadline r.pending now = false then
    { r with status := .expired }
  else r

def advance (l : Local) (t : Time) : Local :=
  let now : Time := ⟨max l.now.val t.val⟩
  { l with now, lookup := fun e => (l.lookup e).map (expire now) }

/-- A local diagnostic. The object identifies the entry and the evidence
field identifies its local send. The record carries no server assertion. -/
def terminalEvent (p : Pending) : Event :=
  .TrustChecked ⟨p.peer.client.val⟩ ⟨4⟩
    ⟨p.peer.ctx, some p.peer.client, some p.peer.reg, ⟨4⟩, none, none, ⟨p.entry.val⟩⟩
    ⟨p.sent.val⟩ false

def receipt (d : Delivery) : Event :=
  .ResponseReceived d.response.peer.client d.route d.wire

def rejected (l : Local) : Event :=
  .Rejected ⟨l.occurrence⟩ default default

def clientResult (s : State) (l : Local) (es : List Event) : Result :=
  ⟨{ s with client := { l with occurrence := l.occurrence + es.length } },
    es.zipIdx.map (fun (e, i) => (⟨l.occurrence + i⟩, e)), []⟩

/-- Silent loss is withholding the delivery input. There is no loss step,
receipt, or deadline change. Only a client tick advances the local clock. -/
def run (s : State) : Step → Result
  | .send q header wire deadline =>
    if ready s.client deadline then
      let p := ticket s.client q deadline
      let l := write s.client p.entry ⟨p, .waiting⟩
      clientResult s { l with next := l.next + 1 } [.ClientSend q header wire, .PendingCreated p]
    else clientResult s s.client []
  | .terminal entry =>
    match s.client.lookup entry with
    | some r =>
      if r.status = .waiting then
        clientResult s (close s.client entry .failed) [terminalEvent r.pending]
      else clientResult s s.client []
    | none => clientResult s s.client []
  | .tick now => clientResult s (advance s.client now) []
  | .deliver d =>
    let l := s.client
    if accepted l d then
      clientResult s (close l d.entry .consumed)
        [receipt d, .ResponseAcceptedAndConsumed ⟨l.occurrence⟩ d.entry d.response l.now]
    else clientResult s l [receipt d, rejected l]
  | .server x =>
    let a : At := ⟨s.server, x, s.commits + 1⟩
    ⟨{ s with server := a.post, commits := s.commits + 1 }, [], a.events⟩

def execute (s : State) (steps : List Step) : State :=
  steps.foldl (fun w step => (run w step).post) s

def observations (s : State) : List Step → List (Occurrence × Event)
  | [] => []
  | step :: steps =>
    let r := run s step
    r.events ++ observations r.post steps

theorem serverStep (s : State) (x : Input) :
    (run s (.server x)).post.client = s.client ∧
    (run s (.server x)).events = [] ∧
    (run s (.server x)).post.server = At.post ⟨s.server, x, s.commits + 1⟩ ∧
    (run s (.server x)).serverEvents = At.events ⟨s.server, x, s.commits + 1⟩ := by
  exact ⟨rfl, rfl, rfl, rfl⟩

theorem serverFrame {s : State} {step : Step}
    (h : ∀ x, step ≠ .server x) :
    (run s step).post.server = s.server ∧ (run s step).serverEvents = [] := by
  cases step with
  | server x => exact False.elim (h x rfl)
  | send => simp only [run]; split <;> exact ⟨rfl, rfl⟩
  | terminal =>
    simp only [run]
    split
    · split <;> exact ⟨rfl, rfl⟩
    · exact ⟨rfl, rfl⟩
  | tick => exact ⟨rfl, rfl⟩
  | deliver => simp only [run]; split <;> exact ⟨rfl, rfl⟩

/-- Only server inputs consume decision positions. Erasing client inputs
recovers the original Joint store and decision count, even when local
timeouts and deliveries interleave the server commits. -/
def remoteInput : Step → Option Input
  | .server x => some x
  | _ => none

def serverView (s : State) := (s.server, s.commits)

def commit (v : Store × Nat) (x : Input) : Store × Nat :=
  (At.post ⟨v.1, x, v.2 + 1⟩, v.2 + 1)

theorem serverProjection (s : State) (xs : List Step) :
    serverView (execute s xs) = (xs.filterMap remoteInput).foldl commit (serverView s) := by
  induction xs generalizing s with
  | nil => rfl
  | cons x xs ih =>
    change serverView (execute (run s x).post xs) = _
    rw [ih, List.filterMap_cons]
    cases x with
    | server => rfl
    | send => simp only [run]; split <;> rfl
    | terminal =>
      simp only [run]
      split
      · split <;> rfl
      · rfl
    | tick => rfl
    | deliver => simp only [run]; split <;> rfl

theorem jointPrefix (p : Nat → Input) (n : Nat) (xs : List Step)
    (schedule : xs.filterMap remoteInput = (List.range n).map p) :
    serverView (execute {} xs) = (Joint.state p n, n) := by
  rw [serverProjection, schedule]
  clear schedule xs
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [List.range_succ, List.map_append, List.foldl_append, ih]
    rfl

theorem clientClock (s : State) (step : Step) :
    (run s step).post.client.now.val =
      match step with
      | .tick t => max s.client.now.val t.val
      | _ => s.client.now.val := by
  cases step with
  | server => rfl
  | send => simp only [run]; split <;> rfl
  | terminal =>
    simp only [run]
    split
    · rename_i r hr
      split
      · rename_i waiting
        simp [clientResult, close, hr, waiting, write]
      · rfl
    · rfl
  | tick => rfl
  | deliver =>
    simp only [run]
    split
    · unfold clientResult close
      split
      · split <;> rfl
      · rfl
    · rfl

theorem localTimeMonotone (s : State) (step : Step) :
    s.client.now.val ≤ (run s step).post.client.now.val := by
  rw [clientClock]
  cases step <;> simp [Nat.le_max_left]

theorem terminalCloses {s : State} {e : Entry} {r : Record}
    (found : s.client.lookup e = some r) (waiting : r.status = .waiting) :
    (run s (.terminal e)).post.client.lookup e = some { r with status := .failed } ∧
    (run s (.terminal e)).events = [(⟨s.client.occurrence⟩, terminalEvent r.pending)] ∧
    (run s (.terminal e)).post.server = s.server ∧
    (run s (.terminal e)).serverEvents = [] := by
  simp [run, found, waiting, clientResult, close, write, List.zipIdx]

theorem tickExpires {s : State} {t deadline : Time} {e : Entry} {r : Record}
    (found : s.client.lookup e = some r) (waiting : r.status = .waiting)
    (expiry : r.pending.expires = some deadline)
    (reached : deadline.val ≤ max s.client.now.val t.val) :
    (run s (.tick t)).post.client.lookup e = some { r with status := .expired } ∧
    (run s (.tick t)).events = [] ∧ (run s (.tick t)).post.server = s.server ∧
    (run s (.tick t)).serverEvents = [] := by
  simp [run, clientResult, advance, found, expire, waiting, beforeDeadline, expiry,
    show ¬ (⟨max s.client.now.val t.val⟩ : Time) < deadline from Nat.not_lt.mpr reached]

theorem tickKeepsWaiting {s : State} {t : Time} {e : Entry} {r : Record}
    (found : s.client.lookup e = some r)
    (live : beforeDeadline r.pending ⟨max s.client.now.val t.val⟩ = true) :
    (run s (.tick t)).post.client.lookup e = some r := by
  simp [run, clientResult, advance, found, expire, live]

theorem localOutcomes {s : State} (e : Entry) (t : Time) :
    (∀ i c route wire, (i, Event.ResponseReceived c route wire) ∉ (run s (.terminal e)).events) ∧
    (∀ i rx id a now,
      (i, Event.ResponseAcceptedAndConsumed rx id a now) ∉ (run s (.terminal e)).events) ∧
    (run s (.terminal e)).serverEvents = [] ∧
    (run s (.tick t)).events = [] ∧ (run s (.tick t)).serverEvents = [] := by
  cases h : s.client.lookup e with
  | none => simp [run, h, clientResult]
  | some r =>
    by_cases hw : r.status = .waiting <;>
      simp [run, h, hw, clientResult, terminalEvent, List.zipIdx]

theorem closeOther (l : Local) (target other : Entry) (reason : Status)
    (h : other ≠ target) : (close l target reason).lookup other = l.lookup other := by
  unfold close
  split
  · split <;> simp [write, h]
  · rfl

theorem terminalFramesOther {s : State} {target other : Entry} (h : other ≠ target) :
    (run s (.terminal target)).post.client.lookup other = s.client.lookup other := by
  simp only [run]
  split
  · split
    · exact closeOther _ _ _ _ h
    · rfl
  · rfl

theorem deliveryFramesOther {s : State} {d : Delivery} {e : Entry} (h : e ≠ d.entry) :
    (run s (.deliver d)).post.client.lookup e = s.client.lookup e := by
  simp only [run]
  split
  · exact closeOther _ _ _ _ h
  · rfl

theorem rejectedDelivery {s : State} {d : Delivery} (no : accepted s.client d = false) :
    (run s (.deliver d)).events =
      [(⟨s.client.occurrence⟩, receipt d), (⟨s.client.occurrence + 1⟩, rejected s.client)] ∧
    (run s (.deliver d)).post.client.lookup = s.client.lookup ∧
    (run s (.deliver d)).post.server = s.server ∧ (run s (.deliver d)).serverEvents = [] := by
  simp [run, no, clientResult, List.zipIdx]

theorem nonwaitingTerminal {s : State} {e : Entry}
    (h : ∀ r, s.client.lookup e = some r → r.status ≠ .waiting) :
    (run s (.terminal e)).post = s ∧ (run s (.terminal e)).events = [] := by
  cases lookup : s.client.lookup e with
  | none => simp [run, lookup, clientResult]
  | some r => simp [run, lookup, h r lookup, clientResult]

theorem candidateSpec {l : Local} {d : Delivery} {i : Nat} :
    i ∈ candidates l d ↔
      i < l.next ∧ ∃ r, l.lookup ⟨i⟩ = some r ∧ eligible l.now d r = true := by
  simp only [candidates, List.mem_filter, List.mem_range]
  cases l.lookup ⟨i⟩ <;> simp

theorem acceptedCandidates {l : Local} {d : Delivery} (yes : accepted l d = true) :
    candidates l d = [d.entry.val] := by
  unfold accepted at yes
  split at yes
  · rename_i i h
    simpa [beq_iff_eq.mp yes] using h
  · contradiction

theorem acceptedChecks {l : Local} {d : Delivery} (yes : accepted l d = true) :
    ∃ r, l.lookup d.entry = some r ∧ r.status = .waiting ∧
      (∀ deadline, r.pending.expires = some deadline → l.now < deadline) ∧
      r.pending.peer = d.response.peer ∧ r.pending.nonce = d.response.nonce ∧
      r.pending.mode = d.response.mode ∧ r.pending.session = d.response.session ∧
      d.envelopeOK = true ∧ d.headerOK = true ∧ d.signatureOK = true ∧
      d.response.ssk = d.registeredSSK ∧
      d.schemaOK r.pending.type d.response.class = true ∧ d.finalAllowed r.pending = true ∧
      ∀ e r', e.val < l.next → l.lookup e = some r' →
        eligible l.now d r' = true → e = d.entry ∧ r' = r := by
  have candidate : d.entry.val ∈ candidates l d := by simp [acceptedCandidates yes]
  obtain ⟨_, r, found, allowed⟩ := candidateSpec.mp candidate
  have uniq (e : Entry) (r' : Record) (bound : e.val < l.next)
      (atE : l.lookup e = some r') (ok : eligible l.now d r' = true) :
      e = d.entry ∧ r' = r := by
    have mem : e.val ∈ candidates l d := candidateSpec.mpr ⟨bound, r', atE, ok⟩
    have valEq : e.val = d.entry.val := by simpa [acceptedCandidates yes] using mem
    have entryEq : e = d.entry := congrArg Entry.mk valEq
    subst e
    exact ⟨rfl, Option.some.inj (atE.symm.trans found)⟩
  simp only [eligible, Bool.and_eq_true, beq_iff_eq] at allowed
  rcases allowed with ⟨⟨⟨⟨⟨⟨⟨⟨⟨⟨⟨wait, live⟩, peer⟩, nonce⟩, mode⟩, sess⟩, env⟩, hdr⟩, sig⟩,
    key⟩, schema⟩, final⟩
  refine ⟨r, found, wait, ?_, peer, nonce, mode, sess, env, hdr, sig, key, schema, final, uniq⟩
  intro deadline expires
  simpa [beforeDeadline, expires] using live

theorem acceptedDelivery {s : State} {d : Delivery} (yes : accepted s.client d = true) :
    ∃ r, s.client.lookup d.entry = some r ∧ r.status = .waiting ∧
      (run s (.deliver d)).post.client.lookup d.entry = some { r with status := .consumed } ∧
      (run s (.deliver d)).events =
        [(⟨s.client.occurrence⟩, receipt d),
          (⟨s.client.occurrence + 1⟩,
            Event.ResponseAcceptedAndConsumed ⟨s.client.occurrence⟩ d.entry d.response s.client.now)] := by
  obtain ⟨r, found, waiting, _⟩ := acceptedChecks yes
  exact ⟨r, found, waiting, by simp [run, yes, close, found, waiting, write, clientResult,
    List.zipIdx]⟩

theorem invalidDelivery {s : State} {d : Delivery}
    (h : ∀ r, s.client.lookup d.entry = some r → eligible s.client.now d r = false) :
    (run s (.deliver d)).events =
      [(⟨s.client.occurrence⟩, receipt d), (⟨s.client.occurrence + 1⟩, rejected s.client)] := by
  apply (rejectedDelivery ?_).1
  cases yes : accepted s.client d with
  | false => rfl
  | true =>
    have mem : d.entry.val ∈ candidates s.client d := by simp [acceptedCandidates yes]
    obtain ⟨_, r, found, ok⟩ := candidateSpec.mp mem
    rw [h r found] at ok
    contradiction

theorem retiredRejects {s : State} {d : Delivery} {r : Record}
    (found : s.client.lookup d.entry = some r) (retired : r.status ≠ .waiting) :
    (run s (.deliver d)).events =
      [(⟨s.client.occurrence⟩, receipt d), (⟨s.client.occurrence + 1⟩, rejected s.client)] := by
  apply invalidDelivery
  intro r' found'
  cases Option.some.inj (found.symm.trans found')
  simp [eligible, retired]

theorem deadlineRejects {s : State} {d : Delivery} {r : Record} {deadline : Time}
    (found : s.client.lookup d.entry = some r) (expires : r.pending.expires = some deadline)
    (late : deadline.val ≤ s.client.now.val) :
    (run s (.deliver d)).events =
      [(⟨s.client.occurrence⟩, receipt d), (⟨s.client.occurrence + 1⟩, rejected s.client)] := by
  apply invalidDelivery
  intro r' found'
  cases Option.some.inj (found.symm.trans found')
  simp [eligible, beforeDeadline, expires, show ¬ s.client.now < deadline from Nat.not_lt.mpr late]

theorem retiredStep {s : State} {e : Entry} {r : Record}
    (found : s.client.lookup e = some r) (retired : r.status ≠ .waiting) (step : Step) :
    (run s step).post.client.lookup e = some r := by
  cases step with
  | send q hdr wire deadline =>
    simp only [run]
    split
    · rename_i h
      simp only [ready, Bool.and_eq_true] at h
      have empty := h.2
      have ne : e ≠ ⟨s.client.next⟩ := by
        intro same
        subst e
        simp [found] at empty
      simp [clientResult, write, ticket, ne, found]
    · exact found
  | terminal target =>
    by_cases same : e = target
    · subst target
      simp [run, found, retired, clientResult]
    · exact (terminalFramesOther same).trans found
  | tick t => simp [run, clientResult, advance, found, expire, retired]
  | deliver d =>
    by_cases same : e = d.entry
    · simp only [run]
      split <;> simp [clientResult, close, ← same, found, retired]
    · exact (deliveryFramesOther same).trans found
  | server => exact found

theorem retiredForever {s : State} {e : Entry} {r : Record}
    (found : s.client.lookup e = some r) (retired : r.status ≠ .waiting)
    (steps : List Step) : (execute s steps).client.lookup e = some r := by
  induction steps generalizing s with
  | nil => exact found
  | cons step steps ih => exact ih (retiredStep found retired step)

theorem laterRetiredDelivery {s : State} {d : Delivery} {r : Record}
    (found : s.client.lookup d.entry = some r) (retired : r.status ≠ .waiting)
    (steps : List Step) :
    let l := (execute s steps).client
    (run (execute s steps) (.deliver d)).events =
      [(⟨l.occurrence⟩, receipt d), (⟨l.occurrence + 1⟩, rejected l)] :=
  retiredRejects (retiredForever found retired steps) retired

/-- Both observations came from a send transition. The send occurrence in
the stored pending record names the observed ClientSend. -/
def Origin (es : List (Occurrence × Event)) (e : Entry) (p : Pending) : Prop :=
  p.entry = e ∧ ∃ q hdr wire,
    (p.sent, Event.ClientSend q hdr wire) ∈ es ∧
    (⟨p.sent.val + 1⟩, Event.PendingCreated p) ∈ es ∧
    q.peer = p.peer ∧ q.nonce = p.nonce ∧ q.mode = p.mode ∧
    q.session = p.session ∧ q.type = p.type

theorem closePreservesOrigin {l : Local} {target e : Entry} {r : Record} {reason : Status}
    (h : (close l target reason).lookup e = some r) :
    ∃ old, l.lookup e = some old ∧ old.pending = r.pending := by
  by_cases same : e = target
  · subst target
    cases found : l.lookup e with
    | none => simp [close, found] at h
    | some old =>
      by_cases waiting : old.status = .waiting
      · simp [close, found, waiting, write] at h
        have pendingEq := congrArg Record.pending h
        exact ⟨old, rfl, pendingEq⟩
      · simp [close, found, waiting] at h
        exact ⟨old, rfl, congrArg Record.pending h⟩
  · exact ⟨r, (closeOther _ _ _ _ same).symm.trans h, rfl⟩

theorem originStep {s : State} {step : Step} {e : Entry} {r : Record}
    (lookup : (run s step).post.client.lookup e = some r) :
    (∃ old, s.client.lookup e = some old ∧ old.pending = r.pending) ∨
    Origin (run s step).events e r.pending := by
  cases step with
  | send q hdr wire deadline =>
    by_cases h : ready s.client deadline = true
    · by_cases eq : e = ⟨s.client.next⟩
      · subst e
        have hr : r = ⟨ticket s.client q deadline, .waiting⟩ := by
          simpa [run, h, clientResult, write, ticket] using lookup.symm
        subst r
        right
        refine ⟨rfl, q, hdr, wire, ?_, ?_, rfl, rfl, rfl, rfl, rfl⟩ <;>
          simp [run, h, clientResult, write, ticket, List.zipIdx]
      · left
        exact ⟨r, by simpa [run, h, clientResult, write, ticket, eq] using lookup, rfl⟩
    · left
      exact ⟨r, by simpa [run, h, clientResult] using lookup, rfl⟩
  | terminal target =>
    left
    cases found : s.client.lookup target with
    | none => exact ⟨r, by simpa [run, found, clientResult] using lookup, rfl⟩
    | some old =>
      by_cases h : old.status = .waiting
      · apply closePreservesOrigin (target := target) (reason := .failed)
        simpa [run, found, h, clientResult] using lookup
      · exact ⟨r, by simpa [run, found, h, clientResult] using lookup, rfl⟩
  | tick t =>
    left
    cases found : s.client.lookup e with
    | none => simp [run, clientResult, advance, found] at lookup
    | some old =>
      have hr : expire ⟨max s.client.now.val t.val⟩ old = r := by
        simpa [run, clientResult, advance, found] using lookup
      refine ⟨old, rfl, ?_⟩
      rw [← hr]
      simp only [expire]
      split <;> rfl
  | deliver d =>
    left
    by_cases h : accepted s.client d = true
    · apply closePreservesOrigin (target := d.entry) (reason := .consumed)
      simpa [run, h, clientResult] using lookup
    · exact ⟨r, by simpa [run, h, clientResult] using lookup, rfl⟩
  | server => exact Or.inl ⟨r, lookup, rfl⟩

theorem originAppend {es fs : List (Occurrence × Event)} {e : Entry} {p : Pending}
    (h : Origin es e p ∨ Origin fs e p) : Origin (es ++ fs) e p := by
  rcases h with ⟨he, q, hdr, wire, sent, created, aligned⟩ |
    ⟨he, q, hdr, wire, sent, created, aligned⟩
  · exact ⟨he, q, hdr, wire, List.mem_append_left _ sent, List.mem_append_left _ created, aligned⟩
  · exact ⟨he, q, hdr, wire, List.mem_append_right _ sent, List.mem_append_right _ created, aligned⟩

theorem pendingOrigin {s : State} {steps : List Step} {e : Entry} {r : Record}
    (lookup : (execute s steps).client.lookup e = some r) :
    (∃ old, s.client.lookup e = some old ∧ old.pending = r.pending) ∨
    Origin (observations s steps) e r.pending := by
  induction steps generalizing s with
  | nil => exact Or.inl ⟨r, lookup, rfl⟩
  | cons step steps ih =>
    rcases ih (s := (run s step).post) lookup with ⟨old, previously, same⟩ | born
    · rcases originStep previously with ⟨earlier, found, eq⟩ | born
      · exact Or.inl ⟨earlier, found, eq.trans same⟩
      · rw [same] at born
        exact Or.inr (originAppend (Or.inl born))
    · exact Or.inr (originAppend (Or.inr born))

theorem reachableOrigin {steps : List Step} {e : Entry} {r : Record}
    (lookup : (execute {} steps).client.lookup e = some r) :
    Origin (observations {} steps) e r.pending := by
  rcases pendingOrigin lookup with ⟨_, found, _⟩ | born
  · simp at found
  · exact born

theorem reachableAcceptance {steps : List Step} {d : Delivery}
    (yes : accepted (execute {} steps).client d = true) :
    ∃ r, (execute {} steps).client.lookup d.entry = some r ∧ r.status = .waiting ∧
      Origin (observations {} steps) d.entry r.pending ∧
      (run (execute {} steps) (.deliver d)).post.client.lookup d.entry =
        some { r with status := .consumed } := by
  obtain ⟨r, lookup, waiting, consumed, _⟩ := acceptedDelivery yes
  exact ⟨r, lookup, waiting, reachableOrigin lookup, consumed⟩

theorem ambiguousRejects {s : State} {d : Delivery} {a b : Nat}
    (different : a ≠ b) (ha : a ∈ candidates s.client d) (hb : b ∈ candidates s.client d) :
    (run s (.deliver d)).events =
      [(⟨s.client.occurrence⟩, receipt d), (⟨s.client.occurrence + 1⟩, rejected s.client)] := by
  apply (rejectedDelivery ?_).1
  cases yes : accepted s.client d with
  | false => rfl
  | true =>
    have ae : a = d.entry.val := by simpa [acceptedCandidates yes] using ha
    have be : b = d.entry.val := by simpa [acceptedCandidates yes] using hb
    exact False.elim (different (ae.trans be.symm))

theorem consumptionFromRun {s : State} {step : Step} {id rx : Occurrence}
    {entry : Entry} {a : Response} {now : Time}
    (h : (id, Event.ResponseAcceptedAndConsumed rx entry a now) ∈ (run s step).events) :
    ∃ d, step = .deliver d ∧ accepted s.client d = true ∧ entry = d.entry ∧
      rx = ⟨s.client.occurrence⟩ ∧ id = ⟨s.client.occurrence + 1⟩ ∧
      a = d.response ∧ now = s.client.now := by
  cases step with
  | send q hdr wire deadline =>
    by_cases hReady : ready s.client deadline = true <;>
      simp [run, hReady, clientResult, write, List.zipIdx] at h
  | terminal e => exact False.elim ((localOutcomes e s.client.now).2.1 _ _ _ _ _ h)
  | tick => simp [run, clientResult] at h
  | server => simp [run] at h
  | deliver d =>
    by_cases yes : accepted s.client d = true
    · obtain ⟨_, _, _, _, rows⟩ := acceptedDelivery yes
      rw [rows] at h
      simp only [List.mem_cons, Prod.mk.injEq, receipt, reduceCtorEq, and_false, List.not_mem_nil,
        or_false, false_or, Event.ResponseAcceptedAndConsumed.injEq] at h
      exact ⟨d, rfl, yes, h.2.2.1, h.2.1, h.1, h.2.2.2.1, h.2.2.2.2⟩
    · have no : accepted s.client d = false := by simpa using yes
      rw [(rejectedDelivery no).1] at h
      simp [receipt, rejected] at h

theorem reachedConsumptionHasOrigin {steps : List Step} {step : Step} {id rx : Occurrence}
    {entry : Entry} {a : Response} {now : Time}
    (h : (id, Event.ResponseAcceptedAndConsumed rx entry a now) ∈
      (run (execute {} steps) step).events) :
    ∃ d r, step = .deliver d ∧ entry = d.entry ∧
      (execute {} steps).client.lookup entry = some r ∧
      r.status = .waiting ∧ Origin (observations {} steps) entry r.pending ∧
      (run (execute {} steps) step).post.client.lookup entry = some { r with status := .consumed } := by
  obtain ⟨d, rfl, yes, rfl, _⟩ := consumptionFromRun h
  obtain ⟨r, found, waiting, origin, consumed⟩ := reachableAcceptance yes
  exact ⟨d, r, rfl, rfl, found, waiting, origin, consumed⟩

theorem consumedOnce {s : State} {step : Step} {id rx : Occurrence}
    {entry : Entry} {a : Response} {now : Time}
    (first : (id, Event.ResponseAcceptedAndConsumed rx entry a now) ∈ (run s step).events)
    (between : List Step) (next : Step) (id' rx' : Occurrence) (a' : Response) (now' : Time) :
    (id', Event.ResponseAcceptedAndConsumed rx' entry a' now') ∉
      (run (execute (run s step).post between) next).events := by
  intro second
  obtain ⟨d, rfl, firstOk, firstEntry, _⟩ := consumptionFromRun first
  obtain ⟨d', rfl, secondOk, secondEntry, _⟩ := consumptionFromRun second
  obtain ⟨r, _, _, consumed, _⟩ := acceptedDelivery firstOk
  obtain ⟨r', secondFound, waiting, _⟩ := acceptedChecks secondOk
  rw [← firstEntry] at consumed
  rw [← secondEntry] at secondFound
  have found := retiredForever consumed (by intro h; cases h) between
  cases Option.some.inj (found.symm.trans secondFound)
  contradiction

end Statements.Joint.Client
