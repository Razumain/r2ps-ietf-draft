import Statements.Joint

/-! W5.10b. Run the existing candidate independently on concrete inputs.
The agreement checks in replay510 operate on the shared projections. -/
namespace Statements.W510b
open Joint

def liftAt (w : Store) (i : Nat) : Input :=
  { sample unlock i with admin := some (subj w .opq, w.count.interval, ⟨w.epoch⟩) }

def race (liftFirst : Bool) : Nat → Input
  | 0 => sample reserve 1
  | 1 => sample closeRun 2 1
  | 2 => sample reserve 3
  | 3 => if liftFirst then liftAt (retry free.post).post 4 else sample finish 4 3
  | _ => if liftFirst then sample finish 5 3 else liftAt (retry free.post).post 5

theorem cancelFirst :
    (step (race true) 4).freed ∧ (step (race true) 5).success = false ∧
    (state (race true) 5).count = ⟨⟨0⟩,2,1⟩ ∧ (state (race true) 5).sid = none := by
  decide +kernel

theorem finishFirst :
    (step (race false) 4).admitted ∧ (step (race false) 5).freed = false ∧
    (state (race false) 5).count = ⟨⟨4⟩,0,0⟩ ∧
    (state (race false) 5).sid = (state (race false) 4).sid := by
  decide +kernel

/-- After Phase 4 P, Joint emits a receipt only for network inputs. A local
administrator command (unlock or revoke) records its A3 trust check instead,
matching the ACL2 histories, where neither local command has a wire receipt. -/
theorem localProjection (d : At) (h : d.adminAction = false) :
    (0, Event.RequestReceived Transport.Example.peer.server default default) ∈ d.events := by
  simp [At.events,emit,h]

theorem adminProjection (d : At) (h : d.adminAction = true) :
    (0, Event.RequestReceived Transport.Example.peer.server default default) ∉ d.events := by
  simp [At.events,emit,h]

theorem racePrefixes (ext : PolicyFacts) (order : Bool) (n : Nat) :
    Policy.Conforms (candidate ext (race order) n) (history (race order) n) ∧
    Policy.Confidential (candidate ext (race order) n) (history (race order) n) :=
  recommended_conformance ext (race order) n

/-- A single allocation table supplies the names for every occurrence.
A fresh name may not merge two different references. -/
theorem preserveAliases {α β : Type} (f : α → β) (inj : Function.Injective f)
    (a b : α) : f a = f b ↔ a = b :=
  ⟨fun h => inj h, congrArg f⟩

end Statements.W510b
