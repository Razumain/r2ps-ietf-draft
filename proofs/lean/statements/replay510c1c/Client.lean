import replay510.C1
import Statements.Privacy
open Statements Transport W510c W510c.Flight Privacy.P4Client Replay Replay12
namespace Serial

def owner (xs : List Flight) := (Flight.view xs).localClient Flight.peer

def continuous (xs : List Flight) :=
  ∀ check, verified xs check →
    let v := Flight.view xs
    let h := Flight.observed xs check
    let localH := project v (fun _ => owner xs) (owner xs) h
    G4a v localH ∧ G4b v h true ∧
    ∃ x, PeerAnte v h x ∧ LocalAnte v localH x

theorem transfer {xs : List Flight} (cert : complete xs) : continuous xs := by
  intro check ok
  have eq : Flight.observed xs check = trace xs := by
    unfold Flight.observed trace
    congr 1
    rw [List.flatMap_def,List.flatMap_def]
    congr 1
    apply List.map_congr_left
    intro x hx
    simp [block,withChecks,ok x hx]
  obtain ⟨client,server,x,hx⟩ := cert check ok
  have origin : ∀ a, LocalAnte (Flight.view xs) (Flight.observed xs check) a →
      (fun _ : Occurrence => owner xs) a.rx = (Flight.view xs).localClient a.a.peer := by
    intro a ha
    rw [eq] at ha
    obtain ⟨y,_,rfl⟩ := locate ha
    rfl
  exact ⟨preserve _ _ _ _ client origin,server,x,hx,
    (local_ante ..).mpr ⟨hx.1,(origin x hx.1).symm⟩⟩

-- Delivery of the last response after the client's local timeout.
def pendingLast : Flight := (33,44,3,3,.two,.success)
def lateRow (r : R12) : Option Row := do
  let a := r.arg
  let x := pendingLast
  let e ← match r.tag with
    | "ClientSend" => some (Event.ClientSend (request x) (atom 6 r.id) (atom 7 r.id))
    | "PendingCreated" => some (.PendingCreated (ticket x))
    | "ResponseReceived" => some (.ResponseReceived peer.client ⟨0⟩ (atom 9 44))
    | "ResponseAcceptedAndConsumed" => some (.ResponseAcceptedAndConsumed ⟨(a "rx").num⟩
        ⟨(a "entry").num⟩ (response x) ⟨(a "now").num⟩)
    | "Rejected" => some (.Rejected ⟨(a "rx").num⟩ ⟨1⟩ ⟨1⟩)
    | _ => none
  return row r.id e

def delayed (rs : Rows12) : Option History := do
  let rest := rs.drop 32
  let [s] := tagged rest "ClientSend" | none
  let [p] := tagged rest "PendingCreated" | none
  let [m] := tagged rest "ModeChecked" | none
  let [sent] := tagged rest "ServerResponseSent" | none
  let [t] := (tagged rest "TrustChecked").filter (·.arg "contract" == .s "deadline") | none
  let [r] := tagged rest "ResponseReceived" | none
  let [deny] := tagged rest "Rejected" | none
  guard (rest.all (·.ctx == "c0") && s.arg "q" == .n 3 && p.arg "p" == .n 3 &&
    p.f "sent" == .n s.id && p.f "expires" == .n 102 && m.arg "type" == .s "PRIVATE" &&
    m.arg "actual" == .s "2fa" && sent.id == 44 && sent.arg "a" == .n 3 &&
    sent.arg "request" == .n 36 && t.id == 46 && t.actor == "client" &&
    t.arg "target" == .n 3 && t.arg "ok" == .b false && t.f "now" == p.f "expires" &&
    t.f "expires" == p.f "expires" && r.arg "client" == .s "client0" &&
    r.arg "route" == .s "c0" && deny.arg "rx" == .n r.id &&
    deny.arg "stage" == .s "decision" && deny.arg "reason" == .s "expired")
  return ⟨rest.filterMap lateRow⟩

def late : History := ⟨[row 33 (.ClientSend (request pendingLast) (atom 6 33) (atom 7 33)),
    row 34 (.PendingCreated (ticket pendingLast)),
    row 47 (.ResponseReceived peer.client ⟨0⟩ (atom 9 44)),
    row 48 (.Rejected ⟨47⟩ ⟨1⟩ ⟨1⟩)]⟩

def timedOut (xs : List Flight) (suffix : History) :=
  ∀ check, verified xs check →
    let v := Flight.view xs
    let h : History := ⟨(Flight.observed xs check).rows ++ suffix.rows⟩
    let log := project v (fun _ => owner xs) (owner xs) h
    Has log ⟨47⟩ ⟨47⟩ (.ResponseReceived peer.client ⟨0⟩ (atom 9 44)) ∧
    Has log ⟨48⟩ ⟨48⟩ (.Rejected ⟨47⟩ ⟨1⟩ ⟨1⟩) ∧
    (∀ x, LocalAnte v log x → x.rx ≠ ⟨47⟩) ∧
    ∀ x, x.now = (⟨102⟩ : Time) → ¬ Eligible v log x (ticket pendingLast)

theorem expiry {xs : List Flight} (early : ∀ x ∈ xs, reply x < 44) : timedOut xs late := by
  intro check _
  refine ⟨(at_owner ..).mpr ⟨List.mem_append_right _ (by simp [late,row]),rfl⟩,
          (at_owner ..).mpr ⟨List.mem_append_right _ (by simp [late,row]),rfl⟩,?_,?_⟩
  · intro x hx eq
    have mem := ((local_ante ..).mp hx).1.1
    rcases List.mem_append.mp mem with left|right
    · obtain ⟨y,hy,inBlock⟩ := List.mem_flatMap.mp left
      have small := early y hy
      simp [withChecks,row,eq] at inBlock
      omega
    · simp [late,row] at right
  · intro x eq h
    have impossible := h.2.2.2.2.2.1 ⟨102⟩ rfl
    rw [eq] at impossible
    exact (by decide : ¬ (⟨102⟩ : Time) < ⟨102⟩) impossible
end Serial
