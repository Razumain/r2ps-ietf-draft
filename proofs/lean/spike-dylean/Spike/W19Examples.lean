import Spike.W19Agreement

/-! Two concurrent sessions, two pending messages from C1 and one
    service from C2. The decisions run in a different order from receipt. -/
namespace Spike.W19.Examples
open Client
def cfg : Config := ⟨Example.p, Example.password, fun a => if a = 50 then C1 else C2, fun _ => true⟩
def assertion : Assertion := ⟨C2,37,C2,13,12,2,true,true,true⟩
def start : Log := [.core (.send1 C1 0 1 4)]
def opened : Log := .core (.reserve C1 0 1 4) :: start
def challenge : Log := .challenge C2 37 21 :: opened
def reply : Log := .core (.reply C1 0 1 4 3) :: challenge
def factor : Log := .core (.factor C1 0 1 true) :: reply
def second : Log := .assertion assertion 8 41 :: factor
def sessions : Log := .core (.establish C1 0 1 7 false true 40) :: second

theorem setup : Run cfg sessions := by
  have v1 : Run cfg start := .next .empty (.core .send1 trivial)
  have v2 : Run cfg opened := .next v1 (.core (.reserve
    ⟨0, know_output (e := .send1 C1 0 1 4) (by simp [hist,project,start]) .one⟩
    rfl rfl (by simp [Unused,hist,project,start]) rfl) ⟨by decide,by decide⟩)
  have v3 : Run cfg challenge := .next v2 (.challenge (by simp [opened,start]) (by decide))
  have v4 : Run cfg reply := .next v3 (.core (.reply rfl rfl) trivial)
  have v5 : Run cfg factor := .next v4 (.core (.factor (n := 4) rfl rfl) trivial)
  have v6 : Run cfg second := .next v5 (.assertion
    ⟨⟨21,by simp [factor,reply,challenge,assertion],by decide⟩,
      by simp [factor,reply,challenge,opened,start]⟩
    ⟨rfl,rfl,rfl,rfl,rfl,rfl,rfl⟩ rfl
    (by simp [Fresh,Opened,hist,project,factor,reply,challenge,opened,start]) (by decide))
  refine .next v6 (.core (.establish rfl rfl ?_ ?_ (by decide)) trivial)
  · simp [Binding,Hit,hist,project,second,factor,reply,challenge,opened,start,assertion]
  · simp [Fresh,Opened,hist,project,second,factor,reply,challenge,opened,start,assertion]

def a : Ask := ⟨C1,7,9,10⟩
def b : Ask := ⟨C1,7,9,11⟩
def c : Ask := ⟨C2,8,1,10⟩
def sendA : Log := .core (.send2 C1 7 9 10 7) :: sessions
def sendB : Log := .core (.send2 C1 7 9 11 8) :: sendA
def sendC : Log := .core (.send2 C2 8 1 10 9) :: sendB
def rxA : Log := .receive (a.wire (.pub 7)) :: sendC
def rxB : Log := .receive (b.wire (.pub 8)) :: rxA
def rxC : Log := .receive (c.wire (.pub 9)) :: rxB
def doneB : Log := .commit 11 b (.pub 8) :: rxC
def doneC : Log := .commit 12 c (.pub 9) :: doneB
def doneA : Log := .commit 10 a (.pub 7) :: doneC
def late : Log := .aliasUse 50 true :: doneA

theorem overlap : Run cfg late := by
  have ua : Live (hist cfg sessions) 7 C1 :=
    ⟨⟨0,1,false,true,40,by decide,by decide⟩,by decide⟩
  have v1 : Run cfg sendA := .next setup (.core (.send2 ua) trivial)
  have v2 : Run cfg sendB := .next v1 (.core (.send2
    ⟨⟨0,1,false,true,40,by decide,by decide⟩,by decide⟩) trivial)
  have v3 : Run cfg sendC := .next v2 (.core (.send2
    ⟨⟨0,37,false,true,41,by decide,by decide⟩,by decide⟩) trivial)
  have v4 : Run cfg rxA := .next v3 (.receive (know_output (t := hist cfg sendC)
    (e := .send2 C1 7 9 10 7) (by decide) .two))
  have v5 : Run cfg rxB := .next v4 (.receive (know_output (t := hist cfg rxA)
    (e := .send2 C1 7 9 11 8) (by decide) .two))
  have v6 : Run cfg rxC := .next v5 (.receive (know_output (t := hist cfg rxB)
    (e := .send2 C2 8 1 10 9) (by decide) .two))
  have v7 : Run cfg doneB := .next v6 (.commit
    ⟨rxA,⟨[.receive (c.wire (.pub 9))],rfl⟩,rfl⟩
    ⟨⟨⟨0,1,false,true,40,by decide,by decide⟩,by decide⟩,rfl,by decide,by decide⟩)
  have v8 : Run cfg doneC := .next v7 (.commit
    ⟨rxB,⟨[.commit 11 b (.pub 8)],rfl⟩,rfl⟩
    ⟨⟨⟨0,37,false,true,41,by decide,by decide⟩,by decide⟩,rfl,by decide,by decide⟩)
  have v9 : Run cfg doneA := .next v8 (.commit
    ⟨sendC,⟨[.commit 12 c (.pub 9),.commit 11 b (.pub 8),.receive (c.wire (.pub 9)),
            .receive (b.wire (.pub 8))],rfl⟩,rfl⟩
    ⟨⟨⟨0,1,false,true,40,by decide,by decide⟩,by decide⟩,rfl,by decide,by decide⟩)
  exact .next v9 .aliasUse

theorem cutoffs :
    Protected cfg doneC C1 ∧ Protected cfg doneB C2 ∧ Protected cfg rxC C1 ∧
    ¬ Protected cfg late C1 ∧ Protected cfg late C2 := by
  simp [Protected,late,doneA,doneC,doneB,rxC,rxB,rxA,sendC,sendB,sendA,sessions,
    second,factor,reply,challenge,opened,start,cfg]

theorem repeated :
    ∃ x y : Target cfg late, x.ask.sid = y.ask.sid ∧ x.pre.length ≠ y.pre.length ∧
      ∃ s r : Send late, Matches x s ∧ Matches y r ∧ s.pre.length ≠ r.pre.length := by
  let x : Target cfg late :=
    ⟨doneC,10,a,.pub 7,⟨[.aliasUse 50 true],rfl⟩,cutoffs.1,by decide⟩
  let y : Target cfg late :=
    ⟨rxC,11,b,.pub 8,⟨[.aliasUse 50 true,.commit 10 a (.pub 7),.commit 12 c (.pub 9)],rfl⟩,
      cutoffs.2.2.1,by decide⟩
  obtain ⟨f,inj,h⟩ := G1a overlap
  have diff : x.pre.length ≠ y.pre.length := by decide +revert
  exact ⟨x,y,rfl,diff,f x,f y,h x,h y,fun eq => diff (congrArg (fun z => z.pre.length) (inj x y eq))⟩

theorem no_replay : ¬ Step cfg doneA (.commit 10 a (.pub 7)) ∧
    ¬ Step cfg (.core (.close 7) :: rxC) (.commit 11 b (.pub 8)) := by
  constructor
  · intro step
    cases step with
    | commit _ ok => exact conflict ok.2.2.1 ok.2.2.2 (List.Mem.head _)
  · intro step
    cases step with
    | commit _ ok => exact ok.1.2 (List.Mem.head _)

-- Authentication failure and verified-but-denied admission each
-- retire the live challenge before any session has been installed.
theorem failed_or_denied :
    let bad := { assertion with uv := false }
    Run cfg (.retire bad .failed :: factor) ∧
    Run cfg (.retire assertion .declined :: factor) ∧
    ∀ why (a : Assertion) (later : Log), a.challenge = 37 →
      ¬ Step cfg (later ++ Row.retire a why :: factor) (.assertion assertion 8 41) := by
  intro bad
  have v : Run cfg factor := by
    have o : At sessions (.assertion assertion 8 41) factor :=
      ⟨[.core (.establish C1 0 1 7 false true 40)],rfl⟩
    exact (o.step setup).1
  have issued : ActiveChallenge factor assertion :=
    ⟨⟨21,by simp [factor,reply,challenge,assertion],by decide⟩,
      by simp [factor,reply,challenge,opened,start]⟩
  have badIssued : ActiveChallenge factor bad := issued
  refine ⟨.next v (.retire badIssued (by simp [Terminal,Verified,bad])),
    .next v (.retire issued ⟨rfl,rfl,rfl,rfl,rfl,rfl,rfl⟩),?_⟩
  intro why x later h
  exact no_reactivation (a := x) (why := why) (b := factor) ⟨[],rfl⟩ later h.symm

end Spike.W19.Examples

namespace Spike.W19.Examples
open Client
def memberAssertion : Assertion := ⟨M,20,M,13,12,2,true,true,true⟩
def memberPre : Log :=
  [.assertion memberAssertion 90 40,.challenge M 20 9]
def memberAsk : Ask := ⟨M,90,8,2⟩
def memberSent := Row.core (.send2 M 90 8 2 2) :: memberPre
def memberRx := Row.receive (memberAsk.wire (.pub 2)) :: memberSent

-- The member uses its own registered credential. There is no origin
-- premise for it, while the server evidence still follows.
theorem member_evidence :
    Run cfg (.commit 3 memberAsk (.pub 2) :: memberRx) ∧
    ServerEvidence cfg memberRx 3 memberAsk (.pub 2) ∧
    ¬ Protected cfg memberRx M := by
  have v : Run cfg memberPre := by
    refine .next (.next .empty (.challenge (by simp) (by decide)))
      (.assertion ⟨⟨9,by simp [memberAssertion],by decide⟩,by simp⟩
        ⟨rfl,rfl,rfl,rfl,rfl,rfl,rfl⟩ rfl ?_ (by decide))
    simp [Fresh,Opened,hist,project]
  have send : Run cfg memberSent := .next v (.core (.send2
    ⟨⟨0,20,true,true,40,by decide,by decide⟩,by decide⟩) trivial)
  have received : Run cfg memberRx := .next send (.receive (know_output (t := hist cfg memberSent)
    (e := .send2 M 90 8 2 2) (by decide) .two))
  have accepted : Run cfg (.commit 3 memberAsk (.pub 2) :: memberRx) :=
    .next received (.commit ⟨memberSent,⟨[],rfl⟩,rfl⟩
      ⟨⟨⟨0,20,true,true,40,by decide,by decide⟩,by decide⟩,rfl,by decide,by decide⟩)
  exact ⟨accepted,(G1b accepted (b := memberRx) (q := memberAsk) (rx := 3)
    (i := .pub 2) ⟨[],rfl⟩).1,fun h => h.1 rfl⟩

end Spike.W19.Examples
