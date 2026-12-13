import replay510c2.G7Replay

namespace Replay510c2.G7
open Statements Statements.W789

/-- All event classes quantified by the proved statements. A certificate
uses only these rows. The transfer theorem applies to the complete history. -/
def relevant (e : Event) : Bool :=
  match e with
  | .GenerationChange .. | .ChangeClosed .. => true
  | _ => (lifeOf e).isSome

def focus (t : History) : History := ⟨t.rows.filter fun r => relevant r.event⟩

theorem hasFocus {t i id e} (needed : relevant e = true) :
    Has (focus t) i id e ↔ Has t i id e := by
  simp [Has,focus,needed]

@[simp] theorem relevant_change (x : Change) : relevant x.event = true := by
  cases x <;> rfl

@[simp] theorem relevant_life (l : Life) : relevant l.event = true := by
  cases l <;> rfl

theorem projectProof (b : Branch) (out : View) (c : CheckedHistory)
    (h : b.statement out {c with trace := focus c.trace}) : b.statement out c := by
  cases b with
  | commit =>
    rcases h with ⟨forward,backward,nonempty⟩
    refine ⟨?_,?_,nonempty⟩
    · intro i w x honest write
      obtain ⟨⟨o,he⟩,unique⟩ := forward i w x honest write
      exact ⟨⟨o,(hasFocus (relevant_change x)).mp he⟩,unique⟩
    · intro i id x hx
      obtain ⟨w,scope,unique⟩ := backward i id x
        ⟨hx.1,(hasFocus (relevant_change x)).mpr hx.2⟩
      exact ⟨w,scope,fun id' y he hs => unique id' y ((hasFocus (relevant_change y)).mpr he) hs⟩
  | failed =>
    intro i id p s r k out hx
    obtain ⟨nowrite,state⟩ := h i id p s r k out
      ⟨hx.1,hx.2.1,(hasFocus rfl).mpr hx.2.2⟩
    refine ⟨?_,state⟩
    rintro ⟨j,o,old,new,rec,auth,he⟩
    exact nowrite ⟨j,o,old,new,rec,auth,(hasFocus rfl).mpr he⟩
  | unlock | revoke | displace =>
    intro i id p s life hx
    exact h i id p s life ⟨hx.1,hx.2.1,hx.2.2.1,(hasFocus (relevant_life life)).mpr hx.2.2.2⟩

end Replay510c2.G7

#print axioms Replay510c2.G7.hasFocus
#print axioms Replay510c2.G7.relevant_change
#print axioms Replay510c2.G7.relevant_life
#print axioms Replay510c2.G7.projectProof
