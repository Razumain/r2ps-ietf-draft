import replay.Types

namespace Replay
open Statements

-- Separate punctuation and scalar tokens so that conversion is linear in
-- record count. Quotes are separate tokens too (canonical labels do not escape).
def str (s : String) := ["\"",s,"\""]
def scalarTokens : V → List String
  | .s x => str x
  | v => [v.json]
def objectTokens (fs : Fields) : List String :=
  ["{"] ++ ((fs.map fun (k,v) => str k ++ [":"] ++ scalarTokens v).intersperse [","]).flatten ++ ["}"]
def rowTokens (r : R) :=
  ["{"] ++ str "view" ++ [":", toString r.view,","] ++ str "internal" ++ [":","{"] ++
  str "at" ++ [":",toString r.stamp,","] ++ str "id" ++ [":",toString r.id,","] ++
  str "event" ++ [":"] ++ str r.tag ++ [","] ++ str "actor" ++ [":"] ++ str r.actor ++
  [","] ++ str "ctx" ++ [":"] ++ str r.ctx ++ [","] ++ str "outcome" ++ [":"] ++ str r.outcome ++
  [","] ++ str "reason" ++ [":"] ++ scalarTokens r.reason ++ [","] ++ str "fields" ++ [":"] ++
  objectTokens r.p.fields ++ [","] ++ str "facts" ++ [":"] ++ objectTokens r.facts ++ ["}","}","\n"]

def chunks (key : String) (rs : List R) :=
  (objectTokens [("schema",.s "r2ps-trace-1"),("layer",.s "L1"),("case",.s key)] ++ ["\n"]) ::
    rs.map rowTokens

def substantiated (b : Env) (es : List R) : Prop :=
  (history b es).rows.map (fun x => Inventory.signature x.event) = shape es

-- A slot carrying a hidden value is an obligation, even if all the
-- remaining fields of its event are available.
def complete (rs : List R) : Bool := (gaps rs).isEmpty

theorem rowAt (t : History) (n : Nat) (r : Row) (h : t.rows[n]? = some r) :
    Has t r.idx r.id r.event := List.mem_of_getElem? h

def noRequestCheck (t : History) (rx : Occurrence) :=
  t.rows.all fun x => match x.event with
    | .EnvelopeChecked r .. => decide (r ≠ rx)
    | _ => true

theorem excluded (t : History) (rx : Occurrence) (h : noRequestCheck t rx = true)
    (v : Transport.View) (i : Index) (c : Ctx) (d : HandlerId) :
    ¬ Transport.Permitted v t i rx c d := by
  rintro ⟨q, m, _, _, _, _, _, _, _, _, ⟨hdr,j,id,_,seen⟩, _⟩
  have contra := List.all_eq_true.mp h _ seen
  exact (of_decide_eq_true (show decide (rx ≠ rx) = true from contra)) rfl

theorem noBinding (t : History)
    (h : (t.rows.all fun r => (W789.boundPeer r.event).isNone) = true)
    (v : W789.View) (i : Index) (id : Occurrence) (e : Event) (l : W789.Local) (d : Ctx) :
    ¬ W789.BindingAt v t i id e l d := by
  rintro ⟨_,_,_,seen,ok⟩
  have bad : (W789.boundPeer e).isNone = true := List.all_eq_true.mp h _ seen
  cases he : W789.boundPeer e <;> simp [he] at bad ok

end Replay
