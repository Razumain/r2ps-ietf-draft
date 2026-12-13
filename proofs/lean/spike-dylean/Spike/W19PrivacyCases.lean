import Spike.W19Privacy

/-! Concrete examples at the joint disclosure horizon. -/
namespace Spike.W19Privacy.Sample
open Client

def disp (o : Object) (ledger : List Annotated) : Tape :=
  attach 102 o (ledger.map checkMark) notifyRow :: before

def sessionObject : Object := (session 7, .C1, 1)
def outgoing : Object := (server,.C1,9)
def incoming : Object := (device .C1,.C1,10)
def opaqueLedger := retirement sessionObject [.sessionKey,.cek] [.sessionKey,.cek] .timeout
def firstLedger := retirement outgoing [.cek,.shared,.ephemeral] [.cek,.shared] .finalReply

theorem service_after_snapshot :
    let t := disp sessionObject opaqueLedger
    sees t (packet C1 7 9 10 (.pub 8)) ∧ sees t result ∧
    sees t (.datum 102 0) ∧ sees t (.datum 102 1) ∧ sees t (.datum 102 2) ∧
    sees t (.kdf (.pair (.pw .C1) (.pub 8))) ∧
    ∀ i, ¬ sees (through i t) (.key 7) ∧ ¬ sees (through i t) (cek 7) ∧
      ¬ sees (through i t) (.datum 7 9) ∧ ¬ sees (through i t) (.datum 7 11) := by
  intro t
  have started : Occurs Example.run (.establish C1 0 1 7 false true 40) Example.confirmedRun :=
    ⟨[.accept 7 C1 9 10, .record 7 C1 9 10, .send2 C1 7 9 10 8, .rejected [],
      .send1 M 6 1 12, .send1 C2 5 1 11], rfl⟩
  have facts := late_session (later := []) (r := notifyRow) (earlier := before)
    (ledger := opaqueLedger) (db := 102) typed_sample rfl sample_valid
    (by decide) (by decide) (by decide) started (by simp [Hit, Example.confirmedRun, Example.responseSent, Example.reservedRun, Example.request])
    ⟨[], rfl⟩ (by decide)
  obtain ⟨_, _, _, mat, secret⟩ := facts
  obtain ⟨b,hb,hx⟩ := observed_wires.2.2
  refine ⟨includes_v1 (know_output (e := .send2 .C1 7 9 10 8) ?_ .two),
          emitted (List.mem_cons_of_mem _ hb) (.inr hx),
          mat _ ?_, mat _ ?_, mat _ ?_, emitted (List.mem_cons_self ..) (.inr ?_), ?_⟩
  · change Event.send2 C1 7 9 10 8 ∈ .rejected [] :: .close 7 :: Example.run
    decide
  · exact .head _
  · exact .tail _ (.head _)
  · exact .tail _ (.tail _ (.head _))
  · simp [attach,notifyRow,publish]
  · intro i
    exact ⟨(secret i).1, (secret i).2.1, (secret i).2.2 7 9 rfl, (secret i).2.2 7 11 rfl⟩

theorem response_after_snapshot :
    let t := disp incoming receiveLedger
    sees t ans ∧ sees t .serverSign ∧ ¬ sees t (ansKey C1 10) ∧
    (∀ i, ¬ sees (through i t) (.datum 101 49)) ∧
    sees (disp incoming incomplete) (ansKey C1 10) := by
  intro t
  obtain ⟨wire, material, key, data⟩ :=
    late_1fa (later := []) (earlier := before) (r := notifyRow) (ledger := receiveLedger)
      (e := 10) (u := 101) (db := 102) (d := 49) (n := 10) (i := 6) (c := C1)
      true typed_sample rfl (by decide) (by decide) rfl observed_wires.2.1
  refine ⟨wire, material _ (.head _), fun h => ?_, data (by decide), ?_⟩
  · have no := key.mp h
    exact absurd no (by decide)
  · exact missing_cleanup (db := 102) (o := incoming) (r := notifyRow)
      (l := incomplete.map checkMark) (List.mem_cons_self ..) (by decide)

theorem request_after_snapshot :
    let t := disp outgoing firstLedger
    sees t req ∧ sees t (.csk C1) ∧ ¬ sees t (reqKey C1 9) ∧
    ∀ i, ¬ sees (through i t) (.datum 100 48) := by
  intro t
  obtain ⟨wire, material, key, data⟩ :=
    late_1fa (later := []) (earlier := before) (r := notifyRow) (ledger := firstLedger)
      (e := 9) (u := 100) (db := 102) (d := 48) (n := 10) (i := 5) (c := C1)
      false typed_sample rfl (by decide) (by decide) rfl observed_wires.1
  refine ⟨wire, material _ (.head _), fun h => ?_, data (by decide)⟩
  have no := key.mp h
  exact absurd no (by decide)

end Spike.W19Privacy.Sample
