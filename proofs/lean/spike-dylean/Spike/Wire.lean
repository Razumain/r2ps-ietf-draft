import Spike.Model

/-!
V1 slice only. A compact 2FA request, from received octets to a symbolic
packet. The split, empty encrypted-key field, original AAD and JWS signing
input follow proofs/acl2/wire/pkg7 at e0e5861. This is a conditional
interface to the checks below. There is no ACL2-to-Lean refinement claim.
-/

namespace Spike

abbrev Octets := List UInt8

/-- Required interpretations on the original encoded segments.
* canonical checks strict, unpadded base64url (pkg2 and pkg7).
* header2 checks the JOSE profile and returns the session id.
* readIV checks the IV size and maps it to its symbolic representation.
* open2 authenticates and decrypts with the derived key, AAD, IV, ciphertext
  and tag, yielding the original compact JWS octets.
* signer identifies the verified JWS header's signing key owner. Payload
  decoding returns the service datum, nonce and claimed jwe_hash.
* headerHash is standard padded base64 of SHA-256 over encoded AAD octets.
* verify checks the signature under the named signer on the given octets.

These operations are parameters. Their correctness, the mapping of accepted
header bytes to hdr2, and the binding of this projection to real keys and
strict JSON decoders are external obligations. -/
structure WireChecks where
  canonical : Octets → Bool
  header2 : Octets → Option Nat
  readIV : Octets → Option Term
  open2 : Term → Octets → Octets → Octets → Octets → Option Octets
  signer : Octets → Option Client
  payload : Octets → Option (Nat × Nat × Octets)
  headerHash : Octets → Octets
  verify : Client → Octets → Octets → Bool

def segmentsOK (w : WireChecks) (xs : List Octets) : Bool :=
  xs.all fun x => !x.isEmpty && w.canonical x

/-- The encrypted-key slot is empty for direct encryption. Other segments
    must be present. No session authorization or replay decision is made here. -/
def HandlerStep (w : WireChecks) (raw : Octets) : Option Term :=
  match raw.splitOn 46 with
  | [aad, [], ivRaw, ct, tag] =>
    if segmentsOK w [aad, ivRaw, ct, tag] then
      match w.header2 aad, w.readIV ivRaw with
      | some sid, some iv =>
        match w.open2 (cek sid) aad ivRaw ct tag with
        | some inner =>
          match inner.splitOn 46 with
          | [jh, jp, signature] =>
            if segmentsOK w [jh, jp, signature] then
              match w.signer jh, w.payload jp with
              | some c, some (d, n, claimed) =>
                if w.verify c (jh ++ 46 :: jp) signature && claimed == w.headerHash aad then
                  some (packet c sid d n iv)
                else none
              | _, _ => none
            else none
          | _ => none
        | none => none
      | _, _ => none
    else none
  | _ => none

/-- Success exposes the exact received protected segment shared by AEAD
    and jwe_hash, and the exact first two inner segments used by verification. -/
theorem HandlerStep.sound {w : WireChecks} {raw : Octets} {t : Term}
    (ok : HandlerStep w raw = some t) :
    ∃ c sid d n iv aad ivRaw ct tag inner jh jp signature,
      t = packet c sid d n iv ∧
      raw.splitOn 46 = [aad, [], ivRaw, ct, tag] ∧
      segmentsOK w [aad, ivRaw, ct, tag] = true ∧
      w.header2 aad = some sid ∧ w.readIV ivRaw = some iv ∧
      w.open2 (cek sid) aad ivRaw ct tag = some inner ∧
      inner.splitOn 46 = [jh, jp, signature] ∧
      segmentsOK w [jh, jp, signature] = true ∧
      w.signer jh = some c ∧ w.payload jp = some (d, n, w.headerHash aad) ∧
      w.verify c (jh ++ 46 :: jp) signature = true := by
  unfold HandlerStep at ok
  repeat split at ok
  all_goals try contradiction
  rename_i _ aad ivRaw ct tag hOuter goodOuter _ _ sid iv hHdr hIV _ inner hOpen
    _ jh jp signature hInner goodInner _ _ c d n claimed hSigner hPayload hCheck
  simp only [Bool.and_eq_true, beq_iff_eq] at hCheck
  exact ⟨c, sid, d, n, iv, aad, ivRaw, ct, tag, inner, jh, jp, signature,
    (Option.some.inj ok).symm, hOuter, goodOuter, hHdr, hIV, hOpen, hInner,
    goodInner, hSigner, hCheck.2 ▸ hPayload, hCheck.1⟩

/-- A local finite interpretation witnesses that the premises are jointly
    satisfiable. The outer frame is "Zg..Zw.aA.aQ" and the inner is "ag.aw.bA".
    The symbolic digest prepends byte 42. There is no claim of cryptographic
    correctness, valid JOSE contents, or realistic length parameters here. -/
def wireFixture : WireChecks where
  canonical x := [[90, 103], [90, 119], [97, 65], [97, 81],
                  [97, 103], [97, 119], [98, 65]].contains x
  header2 x := if x == [90, 103] then some 7 else none
  readIV x := if x == [90, 119] then some (.pub 8) else none
  open2 k aad iv ct tag :=
    match k with
    | .kdf (.key 7) =>
      if aad == [90, 103] && iv == [90, 119] && ct == [97, 65] && tag == [97, 81] then
        some [97, 103, 46, 97, 119, 46, 98, 65]
      else none
    | _ => none
  signer x := if x == [97, 103] then some .C1 else none
  payload x := if x == [97, 119] then some (9, 10, [42, 90, 103]) else none
  headerHash x := 42 :: x
  verify c msg sig := c == .C1 && msg == [97, 103, 46, 97, 119] && sig == [98, 65]

def wireInput : Octets := [90, 103, 46, 46, 90, 119, 46, 97, 65, 46, 97, 81]

theorem wire_nonempty :
    wireInput ≠ [] ∧ HandlerStep wireFixture wireInput = some (packet .C1 7 9 10 (.pub 8)) :=
  ⟨by decide, rfl⟩

theorem wire_wrong_digest :
    HandlerStep { wireFixture with headerHash := fun x => 43 :: x } wireInput = none :=
  rfl

end Spike
