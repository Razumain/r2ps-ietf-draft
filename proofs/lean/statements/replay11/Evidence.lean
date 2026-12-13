import replay11.Coverage
import replay.Branches
namespace Coverage
open Replay Statements

def pairStatement := "(b : Env) :
    decision (tr b rs) ⟨1⟩ ⟨6⟩ ⟨5⟩ (.ServiceAccepted ⟨5⟩ (b.getRequest (.n 1)) none ⟨100⟩) ∧
    decision (tr b rs) ⟨2⟩ ⟨8⟩ ⟨7⟩ (.ServiceAccepted ⟨7⟩ (b.getRequest (.n 2)) none ⟨100⟩) ∧
    decision (tr b rs) ⟨3⟩ ⟨10⟩ ⟨9⟩ (.ResponseAcceptedAndConsumed ⟨9⟩ ⟨(V.n 2).code⟩ (b.getResponse (.n 2)) ⟨100⟩) ∧
    decision (tr b rs) ⟨4⟩ ⟨12⟩ ⟨11⟩ (.ResponseAcceptedAndConsumed ⟨11⟩ ⟨(V.n 1).code⟩ (b.getResponse (.n 1)) ⟨100⟩) :=
  ⟨bindRow (List.mem_of_getElem? (i := 5) rfl) rfl
      ⟨⟨1⟩,by decide,.inl ⟨⟨(V.s \"server0\").code⟩,⟨(V.s \"route0\").code⟩,b.hidden 5 \"wire\",List.mem_of_getElem? (i := 4) rfl⟩⟩,
   bindRow (List.mem_of_getElem? (i := 7) rfl) rfl
      ⟨⟨2⟩,by decide,.inl ⟨⟨(V.s \"server0\").code⟩,⟨(V.s \"route0\").code⟩,b.hidden 7 \"wire\",List.mem_of_getElem? (i := 6) rfl⟩⟩,
   bindRow (List.mem_of_getElem? (i := 9) rfl) rfl
      ⟨⟨3⟩,by decide,.inr ⟨⟨(V.s \"client0\").code⟩,⟨(V.s \"route0\").code⟩,b.hidden 9 \"wire\",List.mem_of_getElem? (i := 8) rfl⟩⟩,
   bindRow (List.mem_of_getElem? (i := 11) rfl) rfl
      ⟨⟨4⟩,by decide,.inr ⟨⟨(V.s \"client0\").code⟩,⟨(V.s \"route0\").code⟩,b.hidden 11 \"wire\",List.mem_of_getElem? (i := 10) rfl⟩⟩⟩"

def permStatement := "(b : Env) (v : Transport.View) (q : Request) :
    Has (tr b rs) ⟨@at⟩ ⟨@did⟩ (.Dispatch ⟨@rx⟩ ⟨(V.s \"c0\").code⟩ ⟨@ty⟩) ∧
    Transport.Receipt (tr b rs) ⟨@at⟩ ⟨@rx⟩ ⟨(V.s \"server0\").code⟩ ∧
    (receiverFacts v ⟨@at⟩ ⟨@rx⟩ q (b.getPeer (.n 1)) @mode @sid @ty →
      Transport.Permitted v (tr b rs) ⟨@at⟩ ⟨@rx⟩ ⟨(V.s \"c0\").code⟩ ⟨@ty⟩) :=
  ⟨List.mem_of_getElem? (i := @dpos) rfl,
   ⟨⟨@at⟩,⟨(V.s \"route0\").code⟩,(decode64 \"@wire\").1,by decide,List.mem_of_getElem? (i := @rpos) rfl⟩,
   fun facts => permittedFromRows _ _ _ _ _ _ _ _ _ facts ⟨@env⟩ ⟨@mid⟩ (decode64 \"@header\").1
     (List.mem_of_getElem? (i := @mpos) rfl) (List.mem_of_getElem? (i := @epos) rfl)⟩"

def privacyStatement := "(b : Env) (denote : Nat → Term) (initial : List Term) :
    (erase rs).length = 12 ∧
    Privacy.view initial network (tr b rs denote) ⟨24⟩ = initial ++ (erase rs).map denote ∧
    (List.range 25).map (fun i => Privacy.view [] network (tr b rs denote) ⟨i⟩) =
      (List.range 25).map (fun i => ((erase rs).take ((i+1)/2)).map denote) :=
  ⟨rfl,rfl,rfl⟩"

def lossStatement := "(b : Env) (localTime : Time) :
    let ctrl : Transport.Example.LocalControl :=
      ⟨tr b rs, (endRow rs).reason == .s \"transport\", localTime⟩
    ctrl.transportFailed ∧ Transport.Example.notConsumed ctrl.trace ∧
    Has ctrl.trace ⟨1⟩ ⟨1⟩ (.ClientSend (b.getRequest (.n 1)) (b.hidden 1 \"header\") (b.hidden 1 \"wire\")) ∧
    Has ctrl.trace ⟨1⟩ ⟨2⟩ (.PendingCreated {b.getPending (.n 1) with sent := ⟨1⟩, expires := some ⟨102⟩}) :=
  ⟨rfl,rfl,List.mem_of_getElem? (i := 0) rfl,List.mem_of_getElem? (i := 1) rfl⟩"

def lateStatement := "(b : Env) :
    let p : Pending := {b.getPending (.n 1) with sent := ⟨@send⟩, expires := some ⟨102⟩}
    let when := ((rs.filter (·.reason == .s \"timeout\")).headD default |>.f \"now\").num
    p.expires = some ⟨when⟩ ∧
    Has (tr b rs) ⟨8⟩ ⟨@pend⟩ (.PendingCreated p) ∧
    Has (tr b rs) ⟨12⟩ ⟨@ans⟩ (.ResponseReceived ⟨(V.s \"client0\").code⟩ ⟨(V.s \"route1\").code⟩ (decode64 \"@answer\").1) ∧
    Has (tr b rs) ⟨12⟩ ⟨@rid⟩ (.Rejected ⟨@ans⟩ ⟨(V.s \"pending\").code⟩ ⟨(V.s \"expired\").code⟩) ∧
    Transport.Example.notConsumed (tr b rs) :=
  ⟨rfl,List.mem_of_getElem? (i := @ppos) rfl,List.mem_of_getElem? (i := @apos) rfl,
    List.mem_of_getElem? (i := @rejpos) rfl,rfl⟩"

def eligibleStatement := "(b : Env) (denote : Nat → Term) (s : Privacy.Symbolic)
    (x : Privacy.Channel) (target : Term) :
    let ch := channelAt x @src @class @mech
    Has (tr b rs denote) ⟨@born⟩ ⟨@oid⟩ (.Observation ch.observer ch.send (denote @handle)) ∧
    (externalPrivacy s (tr b rs denote) ch @sort target ⟨@born⟩ →
      Privacy.secretEligible s (tr b rs denote) ch none @sort target ⟨@born⟩) :=
  ⟨List.mem_of_getElem? (i := @src) rfl, fun facts => eligibleFrom _ _ _ _ _ _ facts @sortProof (by change @born ≤ (24 : Nat); decide)⟩"

def requestStatement := "(b : Env) (v : W789.View) (sel : W789.Selection)
    (applied : v.suite.applied ⟨@at⟩ ⟨@rx⟩ = sel)
    (honest : v.suite.honest ⟨@at⟩ sel.receiver sel.ctx) :
    W789.AcceptAt v (tr b rs) ⟨@at⟩ ⟨@env⟩ ⟨@rx⟩
      (.EnvelopeChecked ⟨@rx⟩ ⟨(V.n 1).code⟩ (some (b.getPeer (.n 1))) (some @mode) @sid
        (decode64 \"@header\").1 true) sel :=
  ⟨List.mem_of_getElem? (i := @epos) rfl,rfl,applied,honest⟩"

def textValue : V → String | .s x => x | _ => ""
def proof11 (g mode : String) (rs : Rows) :=
  let d := pick rs "Dispatch"
  let m := pick rs "ModeChecked"
  let rx := (d.arg "rx").num
  let e := pick rs "EnvelopeChecked"
  let p := pick rs "PendingCreated"
  let a := pick rs "ResponseReceived"
  let t := endRow rs
  let two := m.arg "actual" == .s "2fa"
  let sel := (rs.find? fun r => yes r "selected").getD default
  let args : List (String × String) := [
    ("@src",toString sel.id), ("@oid",toString (sel.id+1)), ("@born",toString sel.stamp),
    ("@class",if sel.tag == "ClientSend" then ".request" else "(.response .success)"),
    ("@handle",toString sel.view), ("@mech",if mode == "opq" then ".opq" else ".fido"),
    ("@sortProof",if g == "G3cek" then "rfl" else "trivial"),
    ("@sort",if g == "G3cek" then ".derivedCek" else ".serviceData"),
    ("@at",toString d.stamp), ("@did",toString d.id), ("@rx",toString rx),
    ("@ty",if two then "1" else "0"), ("@mode",if two then ".two" else ".one"),
    ("@sid",if two then "(some ⟨⟨(V.s \"c0\").code⟩,(V.n 1).code⟩)" else "none"),
    ("@dpos",toString (d.id-1)), ("@rpos",toString (rx-1)),
    ("@env",toString e.id), ("@mid",toString m.id), ("@mpos",toString (m.id-1)),
    ("@epos",toString (e.id-1)), ("@wire",textValue ((rs[rx-1]?.getD default).arg "wire")),
    ("@header",textValue (e.arg "header")), ("@send",toString (p.f "sent").num),
    ("@pend",toString p.id), ("@answer",textValue (a.arg "wire")), ("@ans",toString a.id),
    ("@rid",toString t.id), ("@ppos",toString (p.id-1)), ("@apos",toString (a.id-1)),
    ("@rejpos",toString (t.id-1))]
  let body := match g with
    | "G8a" => pairStatement
    | "G8b" => ((branch g rs).replace "⟨5⟩ ⟨5⟩" "⟨5⟩ ⟨13⟩" |>.replace "scopedCause ⟨5⟩" "scopedCause ⟨13⟩"
                 |>.replace "(i := 4)" "(i := 12)" |>.replace "history b rs" "tr b rs") ++
                 "\ntheorem paired " ++ pairStatement
    | "G2one" | "G2two" => permStatement
    | "G3cek" | "G3term" => privacyStatement ++ "\ntheorem eligible " ++ eligibleStatement
    | "G4transport" => lossStatement
    | "G4expired" => lateStatement
    | _ => ((branch g rs).replace "history b rs" "tr b rs").replace "history b' rs" "tr b' rs"
  let extra := if g == "G9envelope" then "\ntheorem request " ++ requestStatement else ""
  args.foldl (fun s pair => s.replace pair.1 pair.2) (body ++ extra)

def assessment11 (g : String) :=
  match g with
  | "G2one" | "G2two" => "receipt, dispatch, Permitted given receiverFacts"
  | "G3cek" | "G3term" => "all 25 observer prefixes, conditional secretEligible"
  | "G4transport" => "transportFailed and notConsumed"
  | "G4expired" => "deadline, pending, receipt, rejection and notConsumed"
  | "G8a" => "four decisions and receipts, BindingAt given view"
  | "G8b" => "four decisions and receipts, conditional BindingAt and ScopeAt"
  | "G9envelope" => "conditional request and response AcceptAt, no ServiceAccepted"
  | _ => assessment g
end Coverage
