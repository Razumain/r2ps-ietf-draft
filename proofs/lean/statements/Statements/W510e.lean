import Statements.TransportCases

/-! GOALS 221–226 and 745. Compare positions in a projection, never
infer strictly different commit indices from different occurrences. -/
namespace Statements.W510e
open Transport

/-- The order common to the worked example and a terminal reply.
    Positions are zero based. Occurrences start at 0 in the fixture
    and 1 in trace 1.2. The response and receipt references are shared
    with the actual consumption. No equality of hidden wire bytes. -/
def FinalOrder (t : History) (stop recv done base : Nat)
    (endAt sendAt eraseAt recvAt : Index)
    (sid : Session) (request : Occurrence) (server : Endpoint)
    (obj : ObjectRef) (material : MaterialClass) (key : KeyRef)
    (x : Consumption) : Prop :=
  stop + 2 < recv ∧ recv < done ∧
  x.rx = ⟨recv + base⟩ ∧ x.id = ⟨done + base⟩ ∧
  (∃ reason now, t.rows[stop]? = some ⟨endAt, ⟨stop + base⟩, .SessionEnded sid reason now⟩) ∧
  (∃ h w, t.rows[stop+1]? = some ⟨sendAt, ⟨stop+1+base⟩,
    .ServerResponseSent request x.a h w⟩) ∧
  t.rows[stop+2]? = some ⟨eraseAt, ⟨stop+2+base⟩, .Erase server obj material (some key)⟩ ∧
  (∃ c route w, t.rows[recv]? = some ⟨recvAt, x.rx, .ResponseReceived c route w⟩) ∧
  t.rows[done]? = some ⟨x.idx, x.id, .ResponseAcceptedAndConsumed x.rx x.entry x.a x.now⟩

def UpdateBefore (t : History) (change stop base : Nat) (i : Index) : Prop :=
  change < stop ∧ ∃ p s r g h record auth,
    t.rows[change]? = some ⟨i, ⟨change + base⟩,
      .GenerationChange p s r .update (some g) h record auth⟩

open Transport.Example in
theorem fixtureOrder (m : Mechanism) :
    UpdateBefore (finalReply m) 6 7 0 ⟨6⟩ ∧
    FinalOrder (finalReply m) 7 10 13 0 ⟨6⟩ ⟨8⟩ ⟨9⟩ ⟨10⟩ sid ⟨4⟩
      ⟨1⟩ ⟨1⟩ ⟨1⟩ ⟨7⟩ finalConsumption := by
  refine ⟨⟨by decide, peer, (subject m).slot, ⟨2⟩, ⟨0⟩, ⟨1⟩, ⟨7⟩, .session sid, rfl⟩,
    by decide, by decide, rfl, rfl, ⟨⟨0⟩, ⟨100⟩, rfl⟩, ⟨bytes 9, bytes 32, rfl⟩,
    rfl, ⟨peer.client, default, bytes 32, rfl⟩, rfl⟩

/-- Trust and client status are external. The consumption itself is
    obtained from the row, independently of these assumptions. -/
theorem localAnteOfOrder {t stop recv done base i j k l sid req ep obj mat key x}
    (order : FinalOrder t stop recv done base i j k l sid req ep obj mat key x)
    (v : View) (client : v.clientOK x.idx x.a.peer.client)
    (trust : v.trusted x.idx x.a.peer) : LocalAnte v t x :=
  ⟨List.mem_of_getElem? order.2.2.2.2.2.2.2.2, client, trust⟩

end Statements.W510e
