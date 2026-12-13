import DY.Bytes.AttackerKnowledgeTheorem

/-! V1 slice only. A tagged, injective symbolic representation for this spike's term grammar.
    The representation models neither concrete wire bytes nor parsing. -/

namespace Spike

inductive Client where
  | C1 | C2 | M
  deriving DecidableEq, Repr

inductive Term where
  | pub (i : Nat)
  | csk (c : Client)
  | pw (c : Client)
  | cak (c : Client)
  | cap (c : Client)
  | serverSign
  | serverDec
  | key (sid : Nat)
  | datum (sid d : Nat)
  | pair (x y : Term)
  | sig (c : Client) (m : Term)
  | aenc (m : Term)
  | aead (k iv h m : Term)
  | hash (x : Term)
  | kdf (x : Term)
  | ssig (m : Term)
  | toClient (c : Client) (m : Term)
  deriving Repr

open DY

/-- A cell is either an atom with two scalar arguments, or a binary
    constructor with one scalar argument. The first field is a tag. -/
inductive Cell (α : Type) where
  | leaf (t n m : Nat)
  | node (t n : Nat) (x y : α)

instance : ALaCarte.FunctorSizeOf Cell where
  sizeOf
    | .leaf .. => 0
    | .node _ _ x y => sizeOf x + sizeOf y

instance : ALaCarte.Representable Cell where
  CtorId := Bool
  ctors
    | false => { Data := Nat × Nat × Nat, nRec := 0 }
    | true => { Data := Nat × Nat, nRec := 2 }
  toRepr
    | .leaf t n m => ⟨false, (t, n, m), #v[]⟩
    | .node t n x y => ⟨true, (t, n), #v[x, y]⟩
  fromRepr
    | ⟨false, (t, n, m), _⟩ => .leaf t n m
    | ⟨true, (t, n), xs⟩ => .node t n xs[0] xs[1]
  fromRepr_toRepr x := by cases x <;> rfl
  toRepr_fromRepr
    | ⟨false, _, _⟩ => by simp_all <;> grind
    | ⟨true, _, _⟩ => by simp_all <;> grind
  sizeOf_eq x := by cases x <;> simp +arith [ALaCarte.FunctorSizeOf.sizeOf]

instance : ALaCarte.RepresentableDecidableEq Cell where
attribute [local instance] lexOrd
instance : ALaCarte.RepresentableOrd Cell where
instance : Bytes.Part Cell where
instance : Bytes.Def where
  whole := Cell

def cellPack (c : Cell Bytes) : Bytes :=
  BytesView.pack (SubF := Bytes.Functor) c

theorem cell_pack_eq {a b : Cell Bytes} : cellPack a = cellPack b ↔ a = b := by
  constructor
  · intro h
    have hv := congrArg (fun x => Bytes.view? x Bytes.Functor) h
    simp only [cellPack, BytesView.view?_pack, Option.some.injEq] at hv
    exact hv
  · exact congrArg cellPack

def encClient : Client → Nat
  | .C1 => 0
  | .C2 => 1
  | .M => 2

theorem encClient_eq {x y : Client} : encClient x = encClient y ↔ x = y := by
  cases x <;> cases y <;> simp [encClient]

/-- Every term constructor has a distinct tag. Internally 17 pairs fields
    in the four-argument AEAD form and 18 pads the unary constructors.
    Neither internal tag is used as the root of an encoded term. -/
def enc : Term → Bytes
  | .pub i => cellPack (.leaf 0 i 0)
  | .csk c => cellPack (.leaf 1 (encClient c) 0)
  | .pw c => cellPack (.leaf 2 (encClient c) 0)
  | .cak c => cellPack (.leaf 3 (encClient c) 0)
  | .cap c => cellPack (.leaf 4 (encClient c) 0)
  | .serverSign => cellPack (.leaf 5 0 0)
  | .serverDec => cellPack (.leaf 6 0 0)
  | .key sid => cellPack (.leaf 7 sid 0)
  | .datum sid d => cellPack (.leaf 8 sid d)
  | .pair x y => cellPack (.node 9 0 (enc x) (enc y))
  | .sig c m => cellPack (.node 10 (encClient c) (enc m) (cellPack (.leaf 18 0 0)))
  | .aenc m => cellPack (.node 11 0 (enc m) (cellPack (.leaf 18 0 0)))
  | .aead k iv h m => cellPack (.node 12 0 (cellPack (.node 17 0 (enc k) (enc iv)))
                                        (cellPack (.node 17 0 (enc h) (enc m))))
  | .hash x => cellPack (.node 13 0 (enc x) (cellPack (.leaf 18 0 0)))
  | .kdf x => cellPack (.node 14 0 (enc x) (cellPack (.leaf 18 0 0)))
  | .ssig m => cellPack (.node 15 0 (enc m) (cellPack (.leaf 18 0 0)))
  | .toClient c m => cellPack (.node 16 (encClient c) (enc m) (cellPack (.leaf 18 0 0)))

theorem enc_inj {x y : Term} (h : enc x = enc y) : x = y := by
  induction x generalizing y <;> cases y <;> simp [enc, cell_pack_eq, encClient_eq] at h ⊢ <;> grind

end Spike
