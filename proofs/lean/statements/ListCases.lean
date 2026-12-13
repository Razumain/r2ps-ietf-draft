import Statements.CaseIndex
open Statements.Inventory
def main : IO Unit := do
  for p in plans do IO.println (render p)
  for c in cases do
    let bad := (samples c).flatMap fun t =>
      (t.rows.filter fun r => !(rowOK t r)).map fun r => toString r.id.val
    let counts := (samples c).map fun t => toString t.rows.length
    IO.println (String.intercalate "|" [c.key, c.plan.antecedent, c.plan.check,
      String.intercalate "+" counts, toString (validCase c), toString (caseOK c),
      String.intercalate "," bad])
