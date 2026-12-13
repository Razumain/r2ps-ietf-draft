import Spike.Encoding
import Spike.Policy

/-! V1 slice only. One authorized, current registration per client. -/
namespace Spike

/-- Single context, one server. Tags 10, 11 are the two JWE types,
    12 is the server kid, 13 the context and 14 the request direction. -/
def clientId : Client → Nat | .C1 => 1 | .C2 => 2 | .M => 3

def hdr1 (c : Client) (epk : Nat) : Term :=
  .pair (.pub 10) (.pair (.pub epk) (.pair (.pub 12) (.pair (.pub (clientId c)) (.pub 13))))

def hdr2 (sid : Nat) : Term := .pair (.pub 11) (.pair (.pub 14) (.pub sid))

def body (c : Client) (ty : Nat) (d : Term) (nonce : Nat) (hdr : Term) : Term :=
  -- One canonical JWS protected header (20) for this suite and role.
  .pair (.pair (.pub 20) (.pub (clientId c))) (.pair (.pub ty) (.pair d (.pair (.pub nonce) (.hash hdr))))

def first (c : Client) (epk d n : Nat) := body c 0 (.pub d) n (hdr1 c epk)
def responseHdr (c : Client) (epk : Nat) : Term :=
  .pair (.pub 10) (.pair (.pub epk) (.pair (.pub (clientId c)) (.pair (.pub 13) (.pub (clientId c)))))
def response (c : Client) (epk r n : Nat) : Term :=
  -- Response header is public. The signed response has no type or jwe_hash.
  .pair (responseHdr c epk) (.toClient c (.ssig (.pair (.pub 21) (.pair (.pub r) (.pub n)))))

def cek (s : Nat) : Term := .kdf (.key s)
def sign (c : Client) (sid d n : Nat) := body c 1 (.datum sid d) n (hdr2 sid)
def packet (c : Client) (sid d n : Nat) (iv : Term) : Term :=
  .aead (cek sid) iv (hdr2 sid) (.sig c (sign c sid d n))

/-- Most recent first. Output events include the actual signature operation.
    Server acceptance records the session owner independently of the signer. -/
inductive Event where
  | send1 (c : Client) (epk d n : Nat)
  | reserve (c : Client) (epoch run n : Nat)
  | reply (c : Client) (epoch run n epk : Nat)
  | factor (c : Client) (epoch run : Nat) (verified : Bool)
  | trial (c : Client) (epoch run : Nat)
  | guess (c : Client) (epoch run v : Nat) (ok : Bool)
  | establish (c : Client) (epoch run sid : Nat) (shared matched : Bool) (untilTime : Nat)
  | manage (c : Client) (e : PolicyEvent)
  | rejected (raw : List UInt8)
  | record (sid : Nat) (owner : Client) (d n : Nat)
  | close (sid : Nat)
  | send2 (c : Client) (sid d n iv : Nat)
  | accept (sid : Nat) (owner : Client) (d n : Nat)
  | access (c : Client)
  | extract (c : Client)
  | leak (c : Client)
  | reveal (sid : Nat)
  | control
  deriving DecidableEq

abbrev History := List Event

def Opened (t : History) (sid : Nat) (c : Client) (shared : Bool) :=
  ∃ ep r m u, Event.establish c ep r sid shared m u ∈ t

def Live (t : History) (sid : Nat) (c : Client) :=
  (∃ ep r b m u, Event.establish c ep r sid b m u ∈ t ∧ t.length < u) ∧ Event.close sid ∉ t

def Prior (t : History) (c : Client) :=
  c = .M ∨ Event.leak c ∈ t ∨ ∃ ep r v, Event.guess c ep r v true ∈ t

def Exposed (t : History) (sid : Nat) :=
  Event.control ∈ t ∨ Event.reveal sid ∈ t ∨ ∃ c, Opened t sid c true

def Device (t : History) (c : Client) := c = .M ∨ Event.extract c ∈ t
def CanSign (t : History) (c : Client) := Device t c ∨ Event.access c ∈ t

def Signed (t : History) (c : Client) (m : Term) :=
  (∃ epk d n, Event.send1 c epk d n ∈ t ∧ m = first c epk d n) ∨
  (∃ sid d n iv, Event.send2 c sid d n iv ∈ t ∧ m = sign c sid d n)

/-- Public terms include arbitrary integers. The protected datum is an opaque,
    session-scoped input, distinct from public fields and from 1FA data.
    'cap' grants signing without making the raw device key extractable. -/
inductive Op (p : Term → Prop) : Term → Prop where
  | publicNum : Op p (.pub i)
  | insiderCSK : Op p (.csk .M)
  | insiderCAK : Op p (.cak .M)
  | insiderPW : Op p (.pw .M)
  | capability : p (.csk c) → Op p (.cap c)
  | pair : p x → p y → Op p (.pair x y)
  | left : p (.pair x y) → Op p x
  | right : p (.pair x y) → Op p y
  | signature : p (.cap c) → p m → Op p (.sig c m)
  | visible : p (.sig c m) → Op p m
  | aEnc : p m → Op p (.aenc m)
  | aDec : p (.aenc m) → p .serverDec → Op p m
  | protect : p k → p i → p h → p m → Op p (.aead k i h m)
  | decrypt : p (.aead k i h m) → p k → p h → Op p m
  | iv : p (.aead k i h m) → Op p i
  | aad : p (.aead k i h m) → Op p h
  | hash : p x → Op p (.hash x)
  | serverSig : p .serverSign → p m → Op p (.ssig m)
  | serverVisible : p (.ssig m) → Op p m
  | toClient : p m → Op p (.toClient c m)
  | clientOpen : p (.toClient c m) → p (.cak c) → Op p m
  | kdf : p x → Op p (.kdf x)

/-- Public 1FA protected segment is separately observable. S is the implicit
    recipient of aenc. Control conservatively exposes all session keys. -/
inductive Output : Event → Term → Prop where
  | header : Output (.send1 c epk d n) (hdr1 c epk)
  | one : Output (.send1 c epk d n) (.aenc (.sig c (first c epk d n)))
  | responseHeader : Output (.reply c ep r n epk) (responseHdr c epk)
  | responseBody : Output (.reply c ep r n epk) (response c epk r n)
  | two : Output (.send2 c sid d n iv) (packet c sid d n (.pub iv))
  | cap : Output (.access c) (.cap c)
  | extract : Output (.extract c) (.csk c)
  | factor : Output (.leak c) (.pw c)
  | hit : Output (.guess c ep r v true) (.pw c)
  | shared : Output (.establish c ep r sid true m u) (.key sid)
  | reveal : Output (.reveal sid) (.key sid)
  | control : Output .control (.key sid)
  | serverDec : Output .control .serverDec
  | serverSign : Output .control .serverSign

end Spike
