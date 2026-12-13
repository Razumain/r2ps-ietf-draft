import replay.Project

/-! Lean theorem templates. Binder hypotheses remain visible in the generated
    declarations. No inferred hidden records appear in the proof terms. -/
namespace Replay

def template : String → String
  | "G2unknown" | "G2forbidden" =>
    "(b b' : Env) :
    history b rs = history b' rs ∧ Inventory.traceOK (history b rs) = true ∧
    Transport.Receipt (history b rs) ⟨1⟩ ⟨1⟩ ⟨(V.s \"server0\").code⟩ ∧
    Transport.Example.allowed ⟨@type⟩ = @allowed ∧
    Has (history b rs) ⟨1⟩ ⟨2⟩ (.ModeChecked ⟨1⟩ ⟨(V.s \"c0\").code⟩
      ⟨(V.n 1).code⟩ ⟨@type⟩ @modes .one false) ∧
    Has (history b rs) ⟨1⟩ ⟨3⟩ (.Rejected ⟨1⟩ ⟨(V.s \"mode\").code⟩ ⟨(V.s \"@reason\").code⟩) ∧
    Transport.Example.blocked (history b rs) = true :=
  ⟨rfl,rfl,⟨⟨1⟩,⟨(V.s \"route0\").code⟩,(decode64 \"@wire\").1,by decide,
    List.mem_of_getElem? (i := 0) rfl⟩,rfl,List.mem_of_getElem? (i := 1) rfl,
    List.mem_of_getElem? (i := 2) rfl,rfl⟩"
  | "G2one" | "G2two" =>
    "(b : Env) (v : Transport.View) :
    Has (history b rs) ⟨@di⟩ ⟨@did⟩
      (.Dispatch ⟨@drx⟩ ⟨(V.s \"c0\").code⟩ ⟨@handler⟩) ∧
    ¬ Transport.Permitted v (history b rs) ⟨@di⟩ ⟨@drx⟩ ⟨(V.s \"c0\").code⟩ ⟨@handler⟩ :=
  ⟨List.mem_of_getElem? (i := @dpos) rfl, excluded _ _ rfl _ _ _ _⟩"
  | "G3cek" | "G3term" =>
    "(b : Env) (init : List Term) (obs : Observer) (i : Index) :
    (erase rs).length = 12 ∧ Privacy.view init obs (history b rs) i = init :=
  ⟨rfl, List.append_nil init⟩"
  | "G4a" =>
    "(b : Env) (v : Transport.View)
    (hc : v.clientOK ⟨@i⟩ (b.getResponse (.n 1)).peer.client)
    (ht : v.trusted ⟨@i⟩ (b.getResponse (.n 1)).peer) :
    Transport.LocalAnte v (history b rs) ⟨⟨@i⟩,⟨@id⟩,⟨@rx⟩,⟨(V.n 1).code⟩,b.getResponse (.n 1),⟨100⟩⟩ ∧
    ((history b rs).rows.all fun r => match r.event with
      | .SigVerified .. => false | _ => true) = true :=
  ⟨⟨List.mem_of_getElem? (i := @pos) rfl,hc,ht⟩, rfl⟩"
  | "G4b" =>
    "(b : Env) (v : Transport.View)
    (hc : v.clientOK ⟨@i⟩ (b.getResponse (.n 1)).peer.client)
    (ht : v.trusted ⟨@i⟩ (b.getResponse (.n 1)).peer)
    (hs : v.serverOK ⟨@i⟩ (b.getResponse (.n 1)).peer.server)
    (hk : v.sskProtected ⟨@i⟩ (b.getResponse (.n 1)).peer (b.getResponse (.n 1)).ssk) :
    Transport.PeerAnte v (history b rs) ⟨⟨@i⟩,⟨@id⟩,⟨@rx⟩,⟨(V.n 1).code⟩,b.getResponse (.n 1),⟨100⟩⟩ :=
  ⟨⟨List.mem_of_getElem? (i := @pos) rfl,hc,ht⟩,hs,hk⟩"
  | "G4transport" =>
    "(b : Env) :
    Transport.Example.notConsumed (history b rs) = true ∧
    Has (history b rs) ⟨1⟩ ⟨1⟩ (.PendingCreated (b.getPending (.n 1))) ∧
    ((history b rs).rows.all fun r => match r.event with
      | .ClientSend .. => false | _ => true) = true :=
  ⟨rfl, List.mem_of_getElem? (i := 0) rfl, rfl⟩"
  | "G4expired" =>
    "(b : Env) (deadline : (b.getPending (.n 1)).expires = some ⟨102⟩) :
    Transport.Example.notConsumed (history b rs) = true ∧
    Has (history b rs) ⟨8⟩ ⟨@pending⟩ (.PendingCreated (b.getPending (.n 1))) ∧
    Has (history b rs) ⟨@i⟩ ⟨@id⟩ (.Rejected ⟨@rx⟩ ⟨(V.s \"pending\").code⟩ ⟨(V.s \"expired\").code⟩) ∧
    (b.getPending (.n 1)).expires = some ⟨102⟩ :=
  ⟨rfl, List.mem_of_getElem? (i := @ppos) rfl, List.mem_of_getElem? (i := @pos) rfl, deadline⟩"
  | "G5other" =>
    "(b : Env) :
    Has (history b rs) ⟨1⟩ ⟨1⟩ (.EvaluationReleased (b.getCharge (.n 1)) (b.term 1)) ∧
    ((history b rs).rows.all fun r => match r.event with
     | .IndependentEvaluation .. => false | _ => true) = true :=
  ⟨List.mem_of_getElem? (i := 0) rfl,rfl⟩"
  | "G5f" =>
    "(b : Env) (p : Policy) (scope : p.obs.scopedAttempt (history b rs) ⟨2⟩ ⟨3⟩) :
    Has (history b rs) ⟨4⟩ ⟨3⟩ (.AssertionIssued (b.getSubject (.n 1)) ⟨5⟩ ⟨5⟩ (b.hidden 3 \"input\") true true) ∧
    G5.Supported p (history b rs) ⟨4⟩ ⟨3⟩ ⟨5⟩ ⟨(V.s \"configured\").code⟩ ⟨5⟩ :=
  ⟨List.mem_of_getElem? (i := 2) rfl,
   .inl ⟨⟨2⟩,⟨2⟩,⟨5⟩,by decide,List.mem_of_getElem? (i := 1) rfl,scope⟩⟩"
  | "G5token" =>
    "(b : Env) (p : Policy) (scope : p.obs.scopedToken (history b rs) ⟨3⟩ ⟨4⟩) :
    Has (history b rs) ⟨4⟩ ⟨4⟩ (.AssertionIssued (b.getSubject (.n 1)) ⟨5⟩ ⟨5⟩ (b.hidden 4 \"input\") true true) ∧
    G5.Supported p (history b rs) ⟨4⟩ ⟨4⟩ ⟨5⟩ ⟨(V.s \"configured\").code⟩ ⟨5⟩ :=
  ⟨List.mem_of_getElem? (i := 3) rfl,
   .inr ⟨⟨3⟩,⟨3⟩,⟨7⟩,⟨5⟩,⟨105⟩,by decide,List.mem_of_getElem? (i := 2) rfl,scope⟩⟩"
  | "G5expired" =>
    "(b : Env) :
    Has (history b rs) ⟨1⟩ ⟨1⟩ (.ChallengeIssued (b.getSubject (.n 1)) ⟨5⟩ ⟨5⟩ ⟨5⟩ ⟨110⟩) ∧
    Has (history b rs) ⟨2⟩ ⟨2⟩ (.ChallengeInvalidated ⟨5⟩ ⟨(V.s \"expiry\").code⟩) ∧
    ((history b rs).rows.all fun r => match r.event with
      | .AssertionAccepted .. | .RequestReceived .. => false | _ => true) = true :=
  ⟨List.mem_of_getElem? (i := 0) rfl, List.mem_of_getElem? (i := 1) rfl, rfl⟩"
  | "G6a" | "G6b" =>
    "(b : Env) (s : Privacy.DeviceScope)
    (mech : s.subject.slot.mechanism = .opq) (aliasKey : s.key ∈ s.aliases)
    (j : s.disclosed = ⟨@leakAt⟩) (o : s.disclosureId = ⟨@leak⟩)
    (h : s.disclosed ≤ s.horizon) (ctx : s.subject.peer.ctx = ⟨(V.s \"c0\").code⟩)
    (snap : s.snapshot = b.terms @leak) : Privacy.disclosedAt s (history b rs) := by
  refine ⟨mech, aliasKey, h, ?_⟩
  rw [j,o,ctx,snap]
  exact List.mem_of_getElem? (i := @lpos) rfl"
  | "G7first" | "G7update" | "G7recover" =>
    "(b : Env) (v : W789.View)
    (honest : v.change.honest ⟨2⟩ (b.getPeer (.n 1))) :
    W789.CommitAt v (history b rs) ⟨2⟩ ⟨2⟩
      ⟨b.getPeer (.n 1),b.getSlot (.n 1),⟨5⟩,@kind,@old,⟨@new⟩,⟨5⟩,b.getAuthority (.n 1)⟩ :=
  ⟨honest,List.mem_of_getElem? (i := 1) rfl⟩"
  | "G7fail" =>
    "(b : Env) (v : W789.View)
    (honest : v.change.honest ⟨2⟩ (b.getPeer (.n 1))) :
    W789.FailedAt v (history b rs) ⟨2⟩ ⟨2⟩ (b.getPeer (.n 1)) (b.getSlot (.n 1)) ⟨5⟩ @kind (.other 0) ∧
    ((history b rs).rows.all fun r => match r.event with
      | .GenerationChange .. => false | _ => true) = true :=
  ⟨⟨honest,by decide,List.mem_of_getElem? (i := 1) rfl⟩,rfl⟩"
  | "G8a" =>
    "(b : Env) (v : W789.View) (i : Index) (id : Occurrence)
    (e : Event) (l : W789.Local) (d : Ctx) : ¬ W789.BindingAt v (history b rs) i id e l d :=
  noBinding _ rfl v i id e l d"
  | "G8b" =>
    "(b : Env) (v : W789.View) (ep : Endpoint) (c d : Ctx) (reg : Registration)
    (diff : c ≠ d) (trust : v.isolation.trusted ⟨5⟩ ep c d) (cause : v.isolation.scopedCause ⟨5⟩ ep c reg) :
    W789.ScopeAt v (history b rs) ⟨5⟩ ⟨5⟩
      (.GenerationChange (b.getPeer (.n 1)) (b.getSlot (.n 1)) ⟨7⟩ .update (some ⟨5⟩) ⟨7⟩ ⟨7⟩
        (b.getAuthority (.n 1))) ep c d reg :=
  ⟨diff,trust,List.mem_of_getElem? (i := 4) rfl,cause⟩"
  | "G9envelope" =>
    "(b : Env) (v : W789.View) (sel : W789.Selection)
    (applied : v.suite.applied ⟨@i⟩ ⟨@rx⟩ = sel)
    (honest : v.suite.honest ⟨@i⟩ sel.receiver sel.ctx) :
    W789.AcceptAt v (history b rs) ⟨@i⟩ ⟨@id⟩ ⟨@rx⟩
      (.ResponseAcceptedAndConsumed ⟨@rx⟩ ⟨5⟩ (b.getResponse (.n 1)) ⟨100⟩) sel ∧
    ((history b rs).rows.all fun r => match r.event with
      | .ServiceAccepted .. => false | _ => true) = true :=
  ⟨⟨List.mem_of_getElem? (i := @pos) rfl,rfl,applied,honest⟩,rfl⟩"
  | "G9reject" =>
    "(b : Env) (v : W789.View) (sel : W789.Selection)
    (done : v.suite.completed ⟨1⟩ ⟨1⟩)
    (applied : v.suite.applied ⟨1⟩ ⟨1⟩ = sel)
    (honest : v.suite.honest ⟨1⟩ sel.receiver sel.ctx)
    (bad : ¬ W789.ProfileValid v ⟨1⟩ ⟨1⟩ sel) :
    W789.InvalidAt v (history b rs) ⟨1⟩ ⟨1⟩ sel ∧
    Has (history b rs) ⟨1⟩ ⟨6⟩ (.Rejected ⟨1⟩ ⟨(V.s \"suite\").code⟩ ⟨(V.s \"algorithm\").code⟩) :=
  ⟨⟨⟨⟨1⟩,by decide,.inl ⟨⟨(V.s \"server0\").code⟩,⟨(V.s \"route0\").code⟩,
    (decode64 \"@wire\").1,List.mem_of_getElem? (i := 0) rfl⟩⟩,done,applied,honest,bad⟩,
    List.mem_of_getElem? (i := 5) rfl⟩"
  | _ =>
    "(b : Env) :
    Has (history b rs) ⟨1⟩ ⟨1⟩ (.AttemptReserved (b.getCharge (.n 1))
      (b.getCount (.n 0)) (b.getCount (.n 1))) ∧
    Has (history b rs) ⟨2⟩ ⟨2⟩ (.EvaluationReleased (b.getCharge (.n 1)) (b.term 2)) ∧
    ((history b rs).rows.all fun r => match r.event with
      | .Lock .. | .AdminUnlock .. | .Block .. | .PolicyApplied .. | .FactorCompleted .. => false
      | _ => true) = true :=
  ⟨List.mem_of_getElem? (i := 0) rfl,List.mem_of_getElem? (i := 1) rfl,rfl⟩"

def branch (g : String) (rs : Rows) : String :=
  let t := endRow rs
  let d := pick rs "Dispatch"
  let p := pick rs "PendingCreated"
  let l := pick rs "DBLeak"
  let op := t.arg "operation"
  let unk := g == "G2unknown"
  let wire := match (rs.headD default).arg "wire" with | .s x => x | _ => ""
  let params : List (String × String) := [
    ("@type", if unk then "2" else "1"),
    ("@allowed", if unk then "none" else "some ⟨[.two]⟩"),
    ("@modes", if unk then "none" else "(some ⟨[.two]⟩)"),
    ("@reason", if unk then "unset" else "wrong-mode"), ("@wire", wire),
    ("@did",toString d.id), ("@di",toString d.stamp), ("@drx",toString (d.arg "rx").num),
    ("@handler", if g == "G2one" then "0" else "1"), ("@dpos", toString (d.id-1)),
    ("@id",toString t.id), ("@i",toString t.stamp), ("@rx",toString (t.arg "rx").num),
    ("@pos",toString (t.id-1)), ("@pending",toString p.id), ("@ppos",toString (p.id-1)),
    ("@leakAt",toString l.stamp), ("@leak",toString l.id), ("@lpos",toString (l.id-1)),
    ("@kind", if op == .s "ENROL" then ".first" else if op == .s "UPDATE" then ".update" else ".recovery"),
    ("@old", if op == .s "ENROL" then "none" else "some ⟨5⟩"),
    ("@new", if op == .s "ENROL" then "5" else "7")]
  params.foldl (fun s pair => s.replace pair.1 pair.2) (template g)

def assessment (g : String) : String :=
  match g with
  | "G2unknown" | "G2forbidden" => "closed receipt, mode decision and no dispatch"
  | "G2one" | "G2two" => "dispatch present, Permitted impossible on projection"
  | "G3cek" | "G3term" => "secretEligible open, Privacy.view unchanged"
  | "G4a" => "conditional LocalAnte, SigVerified absent"
  | "G4b" => "conditional PeerAnte"
  | "G4transport" => "notConsumed, missing ClientSend"
  | "G4expired" => "conditional deadline, rejection and notConsumed"
  | "G5other" => "IndependentEvaluation absent"
  | "G5token" | "G5f" => "conditional Supported, policy open"
  | "G5expired" => "invalidation present, later receipt absent"
  | "G6a" | "G6b" => "conditional disclosedAt, deviceEligible open"
  | "G7first" | "G7update" | "G7recover" => "conditional CommitAt"
  | "G7fail" => "conditional FailedAt, no change event"
  | "G8a" => "BindingAt impossible on projection"
  | "G8b" => "conditional ScopeAt"
  | "G9envelope" => "conditional response AcceptAt, no ServiceAccepted"
  | "G9reject" => "conditional InvalidAt"
  | "G7unlock" | "G5unlock" => "AdminUnlock and Lock absent"
  | "G5block" => "Block absent"
  | "G5p" => "law and coverage open"
  | _ => "ledger events only, typed policy open"

end Replay
