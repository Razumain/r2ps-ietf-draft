import replay510c2.G5
-- Generated from the certified stage by generate.py.
namespace C2
open Statements Statements.G5
set_option maxHeartbeats 5000000
set_option maxRecDepth 8192

namespace G5o_opq
def writes : List Write := [
  ⟨1,⟨⟨0⟩,0,0⟩,⟨⟨0⟩,1,0⟩,1,1,true,1,true,false⟩,
  ⟨2,⟨⟨0⟩,1,0⟩,⟨⟨0⟩,1,0⟩,1,0,false,1,false,false⟩,
  ⟨3,⟨⟨0⟩,1,0⟩,⟨⟨0⟩,2,0⟩,1,1,true,2,true,false⟩,
  ⟨4,⟨⟨0⟩,2,0⟩,⟨⟨0⟩,2,0⟩,1,0,false,2,false,false⟩,
  ⟨5,⟨⟨0⟩,2,0⟩,⟨⟨0⟩,2,1⟩,1,0,false,2,false,false⟩,
  ⟨6,⟨⟨0⟩,2,1⟩,⟨⟨0⟩,3,1⟩,1,1,true,3,true,false⟩,
  ⟨7,⟨⟨0⟩,3,1⟩,⟨⟨1⟩,0,0⟩,1,0,false,3,false,false⟩,
  ⟨8,⟨⟨1⟩,0,0⟩,⟨⟨1⟩,1,0⟩,1,1,true,4,true,false⟩,
  ⟨9,⟨⟨1⟩,1,0⟩,⟨⟨1⟩,1,0⟩,1,0,false,4,false,false⟩]
def events : History := ⟨[
  ⟨⟨1⟩,⟨9⟩,.AttemptReserved ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ ⟨⟨0⟩,0,0⟩ ⟨⟨0⟩,1,0⟩⟩,
  ⟨⟨1⟩,⟨10⟩,.EvaluationReleased ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ ⟨10⟩⟩,
  ⟨⟨2⟩,⟨25⟩,.AttemptSettled ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ .cancel ⟨⟨0⟩,1,0⟩ ⟨⟨0⟩,1,0⟩⟩,
  ⟨⟨3⟩,⟨40⟩,.AttemptReserved ⟨subj,⟨0⟩,⟨2⟩,.login,⟨1⟩,⟨2⟩,some ⟨0⟩,⟨110⟩⟩ ⟨⟨0⟩,1,0⟩ ⟨⟨0⟩,2,0⟩⟩,
  ⟨⟨3⟩,⟨41⟩,.EvaluationReleased ⟨subj,⟨0⟩,⟨2⟩,.login,⟨1⟩,⟨2⟩,some ⟨0⟩,⟨110⟩⟩ ⟨41⟩⟩,
  ⟨⟨3⟩,⟨42⟩,.Lock subj ⟨1⟩ none⟩,
  ⟨⟨4⟩,⟨57⟩,.AttemptSettled ⟨subj,⟨0⟩,⟨2⟩,.login,⟨1⟩,⟨2⟩,some ⟨0⟩,⟨110⟩⟩ .cancel ⟨⟨0⟩,2,0⟩ ⟨⟨0⟩,2,0⟩⟩,
  ⟨⟨5⟩,⟨64⟩,.AdminUnlock subj ⟨1⟩ ⟨5⟩⟩,
  ⟨⟨5⟩,⟨65⟩,.BudgetReopened subj ⟨1⟩ ⟨⟨0⟩,2,0⟩ ⟨⟨0⟩,2,1⟩⟩,
  ⟨⟨6⟩,⟨75⟩,.AttemptReserved ⟨subj,⟨0⟩,⟨3⟩,.login,⟨1⟩,⟨3⟩,some ⟨1⟩,⟨110⟩⟩ ⟨⟨0⟩,2,1⟩ ⟨⟨0⟩,3,1⟩⟩,
  ⟨⟨6⟩,⟨76⟩,.EvaluationReleased ⟨subj,⟨0⟩,⟨3⟩,.login,⟨1⟩,⟨3⟩,some ⟨1⟩,⟨110⟩⟩ ⟨76⟩⟩,
  ⟨⟨7⟩,⟨92⟩,.AttemptSettled ⟨subj,⟨0⟩,⟨3⟩,.login,⟨1⟩,⟨3⟩,some ⟨1⟩,⟨110⟩⟩ .success ⟨⟨0⟩,3,1⟩ ⟨⟨1⟩,0,0⟩⟩,
  ⟨⟨7⟩,⟨93⟩,.FactorCompleted subj ⟨3⟩ ⟨3⟩ ⟨7⟩⟩,
  ⟨⟨7⟩,⟨94⟩,.Rejected ⟨86⟩ ⟨1⟩ ⟨1⟩⟩,
  ⟨⟨8⟩,⟨104⟩,.AttemptReserved ⟨subj,⟨1⟩,⟨4⟩,.login,⟨1⟩,⟨4⟩,some ⟨1⟩,⟨110⟩⟩ ⟨⟨1⟩,0,0⟩ ⟨⟨1⟩,1,0⟩⟩,
  ⟨⟨8⟩,⟨105⟩,.EvaluationReleased ⟨subj,⟨1⟩,⟨4⟩,.login,⟨1⟩,⟨4⟩,some ⟨1⟩,⟨110⟩⟩ ⟨105⟩⟩,
  ⟨⟨9⟩,⟨120⟩,.AttemptSettled ⟨subj,⟨1⟩,⟨4⟩,.login,⟨1⟩,⟨4⟩,some ⟨1⟩,⟨110⟩⟩ .cancel ⟨⟨1⟩,1,0⟩ ⟨⟨1⟩,1,0⟩⟩]⟩
theorem ledger (ext : PolicyFacts) : accounting (policy ext writes (Policy.nk Policy.experimentLimits) false) events :=
  account ext writes (Policy.nk Policy.experimentLimits) false events (by decide +kernel)
#print axioms ledger
end G5o_opq

namespace G5p_opq
def writes : List Write := [
  ⟨1,⟨⟨0⟩,0,0⟩,⟨⟨0⟩,1,0⟩,1,1,true,1,true,false⟩,
  ⟨2,⟨⟨0⟩,1,0⟩,⟨⟨0⟩,1,0⟩,1,0,false,1,false,false⟩,
  ⟨3,⟨⟨0⟩,1,0⟩,⟨⟨0⟩,2,0⟩,1,1,true,2,true,false⟩,
  ⟨4,⟨⟨0⟩,2,0⟩,⟨⟨0⟩,2,0⟩,1,0,false,2,false,false⟩,
  ⟨5,⟨⟨0⟩,2,0⟩,⟨⟨0⟩,2,1⟩,1,0,false,2,false,false⟩,
  ⟨6,⟨⟨0⟩,2,1⟩,⟨⟨0⟩,3,1⟩,1,1,true,3,true,false⟩,
  ⟨7,⟨⟨0⟩,3,1⟩,⟨⟨1⟩,0,0⟩,1,0,false,3,false,false⟩,
  ⟨8,⟨⟨1⟩,0,0⟩,⟨⟨1⟩,1,0⟩,1,1,true,4,true,false⟩,
  ⟨9,⟨⟨1⟩,1,0⟩,⟨⟨1⟩,1,0⟩,1,0,false,4,false,false⟩]
def events : History := ⟨[
  ⟨⟨1⟩,⟨9⟩,.AttemptReserved ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ ⟨⟨0⟩,0,0⟩ ⟨⟨0⟩,1,0⟩⟩,
  ⟨⟨1⟩,⟨10⟩,.EvaluationReleased ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ ⟨10⟩⟩,
  ⟨⟨2⟩,⟨25⟩,.AttemptSettled ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ .cancel ⟨⟨0⟩,1,0⟩ ⟨⟨0⟩,1,0⟩⟩,
  ⟨⟨3⟩,⟨40⟩,.AttemptReserved ⟨subj,⟨0⟩,⟨2⟩,.login,⟨1⟩,⟨2⟩,some ⟨0⟩,⟨110⟩⟩ ⟨⟨0⟩,1,0⟩ ⟨⟨0⟩,2,0⟩⟩,
  ⟨⟨3⟩,⟨41⟩,.EvaluationReleased ⟨subj,⟨0⟩,⟨2⟩,.login,⟨1⟩,⟨2⟩,some ⟨0⟩,⟨110⟩⟩ ⟨41⟩⟩,
  ⟨⟨3⟩,⟨42⟩,.Lock subj ⟨1⟩ none⟩,
  ⟨⟨4⟩,⟨57⟩,.AttemptSettled ⟨subj,⟨0⟩,⟨2⟩,.login,⟨1⟩,⟨2⟩,some ⟨0⟩,⟨110⟩⟩ .cancel ⟨⟨0⟩,2,0⟩ ⟨⟨0⟩,2,0⟩⟩,
  ⟨⟨5⟩,⟨64⟩,.AdminUnlock subj ⟨1⟩ ⟨5⟩⟩,
  ⟨⟨5⟩,⟨65⟩,.BudgetReopened subj ⟨1⟩ ⟨⟨0⟩,2,0⟩ ⟨⟨0⟩,2,1⟩⟩,
  ⟨⟨6⟩,⟨75⟩,.AttemptReserved ⟨subj,⟨0⟩,⟨3⟩,.login,⟨1⟩,⟨3⟩,some ⟨1⟩,⟨110⟩⟩ ⟨⟨0⟩,2,1⟩ ⟨⟨0⟩,3,1⟩⟩,
  ⟨⟨6⟩,⟨76⟩,.EvaluationReleased ⟨subj,⟨0⟩,⟨3⟩,.login,⟨1⟩,⟨3⟩,some ⟨1⟩,⟨110⟩⟩ ⟨76⟩⟩,
  ⟨⟨7⟩,⟨92⟩,.AttemptSettled ⟨subj,⟨0⟩,⟨3⟩,.login,⟨1⟩,⟨3⟩,some ⟨1⟩,⟨110⟩⟩ .success ⟨⟨0⟩,3,1⟩ ⟨⟨1⟩,0,0⟩⟩,
  ⟨⟨7⟩,⟨93⟩,.FactorCompleted subj ⟨3⟩ ⟨3⟩ ⟨7⟩⟩,
  ⟨⟨7⟩,⟨94⟩,.Rejected ⟨86⟩ ⟨1⟩ ⟨1⟩⟩,
  ⟨⟨8⟩,⟨104⟩,.AttemptReserved ⟨subj,⟨1⟩,⟨4⟩,.login,⟨1⟩,⟨4⟩,some ⟨1⟩,⟨110⟩⟩ ⟨⟨1⟩,0,0⟩ ⟨⟨1⟩,1,0⟩⟩,
  ⟨⟨8⟩,⟨105⟩,.EvaluationReleased ⟨subj,⟨1⟩,⟨4⟩,.login,⟨1⟩,⟨4⟩,some ⟨1⟩,⟨110⟩⟩ ⟨105⟩⟩,
  ⟨⟨9⟩,⟨120⟩,.AttemptSettled ⟨subj,⟨1⟩,⟨4⟩,.login,⟨1⟩,⟨4⟩,some ⟨1⟩,⟨110⟩⟩ .cancel ⟨⟨1⟩,1,0⟩ ⟨⟨1⟩,1,0⟩⟩]⟩
theorem ledger (ext : PolicyFacts) : accounting (policy ext writes (Policy.nk Policy.experimentLimits) false) events :=
  account ext writes (Policy.nk Policy.experimentLimits) false events (by decide +kernel)
#print axioms ledger
end G5p_opq

namespace G5free_opq
def writes : List Write := [
  ⟨1,⟨⟨0⟩,0,0⟩,⟨⟨0⟩,1,0⟩,1,1,true,1,true,false⟩,
  ⟨2,⟨⟨0⟩,1,0⟩,⟨⟨0⟩,1,0⟩,1,0,false,1,false,false⟩]
def events : History := ⟨[
  ⟨⟨1⟩,⟨9⟩,.AttemptReserved ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ ⟨⟨0⟩,0,0⟩ ⟨⟨0⟩,1,0⟩⟩,
  ⟨⟨1⟩,⟨10⟩,.EvaluationReleased ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ ⟨10⟩⟩,
  ⟨⟨2⟩,⟨25⟩,.AttemptSettled ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ .cancel ⟨⟨0⟩,1,0⟩ ⟨⟨0⟩,1,0⟩⟩]⟩
theorem ledger (ext : PolicyFacts) : accounting (policy ext writes (Policy.nk Policy.experimentLimits) false) events :=
  account ext writes (Policy.nk Policy.experimentLimits) false events (by decide +kernel)
#print axioms ledger
end G5free_opq

namespace G5unlock_opq
def writes : List Write := [
  ⟨1,⟨⟨0⟩,0,0⟩,⟨⟨0⟩,1,0⟩,1,1,true,1,true,false⟩,
  ⟨2,⟨⟨0⟩,1,0⟩,⟨⟨0⟩,1,0⟩,1,0,false,1,false,false⟩,
  ⟨3,⟨⟨0⟩,1,0⟩,⟨⟨0⟩,2,0⟩,1,1,true,2,true,false⟩,
  ⟨4,⟨⟨0⟩,2,0⟩,⟨⟨0⟩,2,0⟩,1,0,false,2,false,false⟩,
  ⟨5,⟨⟨0⟩,2,0⟩,⟨⟨0⟩,2,1⟩,1,0,false,2,false,false⟩]
def events : History := ⟨[
  ⟨⟨1⟩,⟨9⟩,.AttemptReserved ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ ⟨⟨0⟩,0,0⟩ ⟨⟨0⟩,1,0⟩⟩,
  ⟨⟨1⟩,⟨10⟩,.EvaluationReleased ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ ⟨10⟩⟩,
  ⟨⟨2⟩,⟨25⟩,.AttemptSettled ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ .cancel ⟨⟨0⟩,1,0⟩ ⟨⟨0⟩,1,0⟩⟩,
  ⟨⟨3⟩,⟨40⟩,.AttemptReserved ⟨subj,⟨0⟩,⟨2⟩,.login,⟨1⟩,⟨2⟩,some ⟨0⟩,⟨110⟩⟩ ⟨⟨0⟩,1,0⟩ ⟨⟨0⟩,2,0⟩⟩,
  ⟨⟨3⟩,⟨41⟩,.EvaluationReleased ⟨subj,⟨0⟩,⟨2⟩,.login,⟨1⟩,⟨2⟩,some ⟨0⟩,⟨110⟩⟩ ⟨41⟩⟩,
  ⟨⟨3⟩,⟨42⟩,.Lock subj ⟨1⟩ none⟩,
  ⟨⟨4⟩,⟨57⟩,.AttemptSettled ⟨subj,⟨0⟩,⟨2⟩,.login,⟨1⟩,⟨2⟩,some ⟨0⟩,⟨110⟩⟩ .cancel ⟨⟨0⟩,2,0⟩ ⟨⟨0⟩,2,0⟩⟩,
  ⟨⟨5⟩,⟨64⟩,.AdminUnlock subj ⟨1⟩ ⟨5⟩⟩,
  ⟨⟨5⟩,⟨65⟩,.BudgetReopened subj ⟨1⟩ ⟨⟨0⟩,2,0⟩ ⟨⟨0⟩,2,1⟩⟩]⟩
theorem ledger (ext : PolicyFacts) : accounting (policy ext writes (Policy.nk Policy.experimentLimits) false) events :=
  account ext writes (Policy.nk Policy.experimentLimits) false events (by decide +kernel)
#print axioms ledger
end G5unlock_opq

namespace G5auto_opq
def writes : List Write := [
  ⟨1,⟨⟨0⟩,0,0⟩,⟨⟨0⟩,1,0⟩,1,1,true,1,true,false⟩,
  ⟨2,⟨⟨0⟩,1,0⟩,⟨⟨0⟩,1,0⟩,1,0,false,1,false,false⟩,
  ⟨3,⟨⟨0⟩,1,0⟩,⟨⟨0⟩,2,0⟩,1,1,true,2,true,false⟩,
  ⟨4,⟨⟨0⟩,2,0⟩,⟨⟨0⟩,2,0⟩,1,0,false,2,false,false⟩,
  ⟨5,⟨⟨0⟩,2,0⟩,⟨⟨0⟩,2,0⟩,1,0,false,0,false,false⟩,
  ⟨6,⟨⟨0⟩,2,0⟩,⟨⟨0⟩,2,1⟩,1,0,false,0,false,false⟩,
  ⟨7,⟨⟨0⟩,2,1⟩,⟨⟨0⟩,2,1⟩,1,0,false,0,false,false⟩]
def events : History := ⟨[
  ⟨⟨1⟩,⟨9⟩,.AttemptReserved ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ ⟨⟨0⟩,0,0⟩ ⟨⟨0⟩,1,0⟩⟩,
  ⟨⟨1⟩,⟨10⟩,.EvaluationReleased ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ ⟨10⟩⟩,
  ⟨⟨2⟩,⟨24⟩,.AttemptSettled ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ .cancel ⟨⟨0⟩,1,0⟩ ⟨⟨0⟩,1,0⟩⟩,
  ⟨⟨3⟩,⟨38⟩,.AttemptReserved ⟨subj,⟨0⟩,⟨2⟩,.login,⟨1⟩,⟨2⟩,some ⟨0⟩,⟨110⟩⟩ ⟨⟨0⟩,1,0⟩ ⟨⟨0⟩,2,0⟩⟩,
  ⟨⟨3⟩,⟨39⟩,.EvaluationReleased ⟨subj,⟨0⟩,⟨2⟩,.login,⟨1⟩,⟨2⟩,some ⟨0⟩,⟨110⟩⟩ ⟨39⟩⟩,
  ⟨⟨3⟩,⟨40⟩,.Lock subj ⟨1⟩ (some ⟨102⟩)⟩,
  ⟨⟨4⟩,⟨54⟩,.AttemptSettled ⟨subj,⟨0⟩,⟨2⟩,.login,⟨1⟩,⟨2⟩,some ⟨0⟩,⟨110⟩⟩ .cancel ⟨⟨0⟩,2,0⟩ ⟨⟨0⟩,2,0⟩⟩,
  ⟨⟨6⟩,⟨61⟩,.LockExpired subj ⟨1⟩ ⟨102⟩⟩,
  ⟨⟨6⟩,⟨62⟩,.BudgetReopened subj ⟨2⟩ ⟨⟨0⟩,2,0⟩ ⟨⟨0⟩,2,1⟩⟩]⟩
theorem ledger (ext : PolicyFacts) : accounting (policy ext writes (Policy.nk Policy.experimentLimits) true) events :=
  account ext writes (Policy.nk Policy.experimentLimits) true events (by decide +kernel)
#print axioms ledger
end G5auto_opq

namespace G5block_opq
def writes : List Write := [
  ⟨1,⟨⟨0⟩,0,0⟩,⟨⟨0⟩,1,0⟩,1,1,true,1,true,false⟩,
  ⟨2,⟨⟨0⟩,1,0⟩,⟨⟨0⟩,1,0⟩,1,0,false,1,false,false⟩,
  ⟨3,⟨⟨0⟩,1,0⟩,⟨⟨0⟩,2,0⟩,1,1,true,2,true,false⟩,
  ⟨4,⟨⟨0⟩,2,0⟩,⟨⟨0⟩,2,0⟩,1,0,false,2,false,false⟩,
  ⟨5,⟨⟨0⟩,2,0⟩,⟨⟨0⟩,2,1⟩,1,0,false,2,false,false⟩,
  ⟨6,⟨⟨0⟩,2,1⟩,⟨⟨0⟩,3,1⟩,1,1,true,3,true,false⟩,
  ⟨7,⟨⟨0⟩,3,1⟩,⟨⟨0⟩,3,1⟩,1,0,false,3,false,false⟩,
  ⟨8,⟨⟨0⟩,3,1⟩,⟨⟨0⟩,4,1⟩,1,1,true,4,true,false⟩,
  ⟨9,⟨⟨0⟩,4,1⟩,⟨⟨0⟩,4,1⟩,1,0,false,4,false,false⟩]
def events : History := ⟨[
  ⟨⟨1⟩,⟨9⟩,.AttemptReserved ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ ⟨⟨0⟩,0,0⟩ ⟨⟨0⟩,1,0⟩⟩,
  ⟨⟨1⟩,⟨10⟩,.EvaluationReleased ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ ⟨10⟩⟩,
  ⟨⟨2⟩,⟨25⟩,.AttemptSettled ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ .cancel ⟨⟨0⟩,1,0⟩ ⟨⟨0⟩,1,0⟩⟩,
  ⟨⟨3⟩,⟨40⟩,.AttemptReserved ⟨subj,⟨0⟩,⟨2⟩,.login,⟨1⟩,⟨2⟩,some ⟨0⟩,⟨110⟩⟩ ⟨⟨0⟩,1,0⟩ ⟨⟨0⟩,2,0⟩⟩,
  ⟨⟨3⟩,⟨41⟩,.EvaluationReleased ⟨subj,⟨0⟩,⟨2⟩,.login,⟨1⟩,⟨2⟩,some ⟨0⟩,⟨110⟩⟩ ⟨41⟩⟩,
  ⟨⟨3⟩,⟨42⟩,.Lock subj ⟨1⟩ none⟩,
  ⟨⟨4⟩,⟨57⟩,.AttemptSettled ⟨subj,⟨0⟩,⟨2⟩,.login,⟨1⟩,⟨2⟩,some ⟨0⟩,⟨110⟩⟩ .cancel ⟨⟨0⟩,2,0⟩ ⟨⟨0⟩,2,0⟩⟩,
  ⟨⟨5⟩,⟨64⟩,.AdminUnlock subj ⟨1⟩ ⟨5⟩⟩,
  ⟨⟨5⟩,⟨65⟩,.BudgetReopened subj ⟨1⟩ ⟨⟨0⟩,2,0⟩ ⟨⟨0⟩,2,1⟩⟩,
  ⟨⟨6⟩,⟨75⟩,.AttemptReserved ⟨subj,⟨0⟩,⟨3⟩,.login,⟨1⟩,⟨3⟩,some ⟨1⟩,⟨110⟩⟩ ⟨⟨0⟩,2,1⟩ ⟨⟨0⟩,3,1⟩⟩,
  ⟨⟨6⟩,⟨76⟩,.EvaluationReleased ⟨subj,⟨0⟩,⟨3⟩,.login,⟨1⟩,⟨3⟩,some ⟨1⟩,⟨110⟩⟩ ⟨76⟩⟩,
  ⟨⟨7⟩,⟨91⟩,.AttemptSettled ⟨subj,⟨0⟩,⟨3⟩,.login,⟨1⟩,⟨3⟩,some ⟨1⟩,⟨110⟩⟩ .cancel ⟨⟨0⟩,3,1⟩ ⟨⟨0⟩,3,1⟩⟩,
  ⟨⟨8⟩,⟨106⟩,.AttemptReserved ⟨subj,⟨0⟩,⟨4⟩,.login,⟨1⟩,⟨4⟩,some ⟨1⟩,⟨110⟩⟩ ⟨⟨0⟩,3,1⟩ ⟨⟨0⟩,4,1⟩⟩,
  ⟨⟨8⟩,⟨107⟩,.EvaluationReleased ⟨subj,⟨0⟩,⟨4⟩,.login,⟨1⟩,⟨4⟩,some ⟨1⟩,⟨110⟩⟩ ⟨107⟩⟩,
  ⟨⟨8⟩,⟨108⟩,.Lock subj ⟨2⟩ none⟩,
  ⟨⟨9⟩,⟨115⟩,.AttemptSettled ⟨subj,⟨0⟩,⟨4⟩,.login,⟨1⟩,⟨4⟩,some ⟨1⟩,⟨110⟩⟩ .expiry ⟨⟨0⟩,4,1⟩ ⟨⟨0⟩,4,1⟩⟩,
  ⟨⟨9⟩,⟨116⟩,.Block subj ⟨1⟩⟩]⟩
theorem ledger (ext : PolicyFacts) : accounting (policy ext writes (Policy.nk Policy.experimentLimits) false) events :=
  account ext writes (Policy.nk Policy.experimentLimits) false events (by decide +kernel)
#print axioms ledger
end G5block_opq

namespace G5last_opq
def writes : List Write := [
  ⟨1,⟨⟨0⟩,0,0⟩,⟨⟨0⟩,1,0⟩,1,1,true,1,true,false⟩,
  ⟨2,⟨⟨0⟩,1,0⟩,⟨⟨0⟩,1,0⟩,1,0,false,1,false,false⟩,
  ⟨3,⟨⟨0⟩,1,0⟩,⟨⟨0⟩,2,0⟩,1,1,true,2,true,false⟩,
  ⟨4,⟨⟨0⟩,2,0⟩,⟨⟨0⟩,2,0⟩,1,0,false,2,false,false⟩,
  ⟨5,⟨⟨0⟩,2,0⟩,⟨⟨0⟩,2,1⟩,1,0,false,2,false,false⟩,
  ⟨6,⟨⟨0⟩,2,1⟩,⟨⟨0⟩,3,1⟩,1,1,true,3,true,false⟩,
  ⟨7,⟨⟨0⟩,3,1⟩,⟨⟨0⟩,3,1⟩,1,0,false,3,false,false⟩,
  ⟨8,⟨⟨0⟩,3,1⟩,⟨⟨0⟩,4,1⟩,1,1,true,4,true,false⟩,
  ⟨9,⟨⟨0⟩,4,1⟩,⟨⟨1⟩,0,0⟩,1,0,false,4,false,false⟩]
def events : History := ⟨[
  ⟨⟨1⟩,⟨9⟩,.AttemptReserved ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ ⟨⟨0⟩,0,0⟩ ⟨⟨0⟩,1,0⟩⟩,
  ⟨⟨1⟩,⟨10⟩,.EvaluationReleased ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ ⟨10⟩⟩,
  ⟨⟨2⟩,⟨25⟩,.AttemptSettled ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ .cancel ⟨⟨0⟩,1,0⟩ ⟨⟨0⟩,1,0⟩⟩,
  ⟨⟨3⟩,⟨40⟩,.AttemptReserved ⟨subj,⟨0⟩,⟨2⟩,.login,⟨1⟩,⟨2⟩,some ⟨0⟩,⟨110⟩⟩ ⟨⟨0⟩,1,0⟩ ⟨⟨0⟩,2,0⟩⟩,
  ⟨⟨3⟩,⟨41⟩,.EvaluationReleased ⟨subj,⟨0⟩,⟨2⟩,.login,⟨1⟩,⟨2⟩,some ⟨0⟩,⟨110⟩⟩ ⟨41⟩⟩,
  ⟨⟨3⟩,⟨42⟩,.Lock subj ⟨1⟩ none⟩,
  ⟨⟨4⟩,⟨57⟩,.AttemptSettled ⟨subj,⟨0⟩,⟨2⟩,.login,⟨1⟩,⟨2⟩,some ⟨0⟩,⟨110⟩⟩ .cancel ⟨⟨0⟩,2,0⟩ ⟨⟨0⟩,2,0⟩⟩,
  ⟨⟨5⟩,⟨64⟩,.AdminUnlock subj ⟨1⟩ ⟨5⟩⟩,
  ⟨⟨5⟩,⟨65⟩,.BudgetReopened subj ⟨1⟩ ⟨⟨0⟩,2,0⟩ ⟨⟨0⟩,2,1⟩⟩,
  ⟨⟨6⟩,⟨75⟩,.AttemptReserved ⟨subj,⟨0⟩,⟨3⟩,.login,⟨1⟩,⟨3⟩,some ⟨1⟩,⟨110⟩⟩ ⟨⟨0⟩,2,1⟩ ⟨⟨0⟩,3,1⟩⟩,
  ⟨⟨6⟩,⟨76⟩,.EvaluationReleased ⟨subj,⟨0⟩,⟨3⟩,.login,⟨1⟩,⟨3⟩,some ⟨1⟩,⟨110⟩⟩ ⟨76⟩⟩,
  ⟨⟨7⟩,⟨91⟩,.AttemptSettled ⟨subj,⟨0⟩,⟨3⟩,.login,⟨1⟩,⟨3⟩,some ⟨1⟩,⟨110⟩⟩ .cancel ⟨⟨0⟩,3,1⟩ ⟨⟨0⟩,3,1⟩⟩,
  ⟨⟨8⟩,⟨106⟩,.AttemptReserved ⟨subj,⟨0⟩,⟨4⟩,.login,⟨1⟩,⟨4⟩,some ⟨1⟩,⟨110⟩⟩ ⟨⟨0⟩,3,1⟩ ⟨⟨0⟩,4,1⟩⟩,
  ⟨⟨8⟩,⟨107⟩,.EvaluationReleased ⟨subj,⟨0⟩,⟨4⟩,.login,⟨1⟩,⟨4⟩,some ⟨1⟩,⟨110⟩⟩ ⟨107⟩⟩,
  ⟨⟨8⟩,⟨108⟩,.Lock subj ⟨2⟩ none⟩,
  ⟨⟨9⟩,⟨124⟩,.AttemptSettled ⟨subj,⟨0⟩,⟨4⟩,.login,⟨1⟩,⟨4⟩,some ⟨1⟩,⟨110⟩⟩ .success ⟨⟨0⟩,4,1⟩ ⟨⟨1⟩,0,0⟩⟩,
  ⟨⟨9⟩,⟨125⟩,.FactorCompleted subj ⟨4⟩ ⟨4⟩ ⟨9⟩⟩,
  ⟨⟨9⟩,⟨126⟩,.Rejected ⟨118⟩ ⟨1⟩ ⟨1⟩⟩]⟩
theorem ledger (ext : PolicyFacts) : accounting (policy ext writes (Policy.nk Policy.experimentLimits) false) events :=
  account ext writes (Policy.nk Policy.experimentLimits) false events (by decide +kernel)
#print axioms ledger
end G5last_opq

namespace G5cancel_opq
def writes : List Write := [
  ⟨1,⟨⟨0⟩,0,0⟩,⟨⟨0⟩,1,0⟩,1,1,true,1,true,false⟩,
  ⟨2,⟨⟨0⟩,1,0⟩,⟨⟨0⟩,1,0⟩,1,0,false,1,false,false⟩,
  ⟨3,⟨⟨0⟩,1,0⟩,⟨⟨0⟩,2,0⟩,1,1,true,2,true,false⟩,
  ⟨4,⟨⟨0⟩,2,0⟩,⟨⟨0⟩,2,1⟩,1,0,false,2,false,false⟩,
  ⟨5,⟨⟨0⟩,2,1⟩,⟨⟨0⟩,2,1⟩,1,0,false,2,false,false⟩]
def events : History := ⟨[
  ⟨⟨1⟩,⟨9⟩,.AttemptReserved ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ ⟨⟨0⟩,0,0⟩ ⟨⟨0⟩,1,0⟩⟩,
  ⟨⟨1⟩,⟨10⟩,.EvaluationReleased ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ ⟨10⟩⟩,
  ⟨⟨2⟩,⟨25⟩,.AttemptSettled ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ .cancel ⟨⟨0⟩,1,0⟩ ⟨⟨0⟩,1,0⟩⟩,
  ⟨⟨3⟩,⟨40⟩,.AttemptReserved ⟨subj,⟨0⟩,⟨2⟩,.login,⟨1⟩,⟨2⟩,some ⟨0⟩,⟨110⟩⟩ ⟨⟨0⟩,1,0⟩ ⟨⟨0⟩,2,0⟩⟩,
  ⟨⟨3⟩,⟨41⟩,.EvaluationReleased ⟨subj,⟨0⟩,⟨2⟩,.login,⟨1⟩,⟨2⟩,some ⟨0⟩,⟨110⟩⟩ ⟨41⟩⟩,
  ⟨⟨3⟩,⟨42⟩,.Lock subj ⟨1⟩ none⟩,
  ⟨⟨4⟩,⟨49⟩,.AttemptSettled ⟨subj,⟨0⟩,⟨2⟩,.login,⟨1⟩,⟨2⟩,some ⟨0⟩,⟨110⟩⟩ .cancel ⟨⟨0⟩,2,0⟩ ⟨⟨0⟩,2,1⟩⟩,
  ⟨⟨4⟩,⟨50⟩,.AdminUnlock subj ⟨1⟩ ⟨4⟩⟩,
  ⟨⟨4⟩,⟨51⟩,.BudgetReopened subj ⟨1⟩ ⟨⟨0⟩,2,0⟩ ⟨⟨0⟩,2,1⟩⟩,
  ⟨⟨5⟩,⟨61⟩,.Rejected ⟨56⟩ ⟨1⟩ ⟨1⟩⟩]⟩
theorem ledger (ext : PolicyFacts) : accounting (policy ext writes (Policy.nk Policy.experimentLimits) false) events :=
  account ext writes (Policy.nk Policy.experimentLimits) false events (by decide +kernel)
#print axioms ledger
end G5cancel_opq

namespace G5finish_opq
def writes : List Write := [
  ⟨1,⟨⟨0⟩,0,0⟩,⟨⟨0⟩,1,0⟩,1,1,true,1,true,false⟩,
  ⟨2,⟨⟨0⟩,1,0⟩,⟨⟨0⟩,1,0⟩,1,0,false,1,false,false⟩,
  ⟨3,⟨⟨0⟩,1,0⟩,⟨⟨0⟩,2,0⟩,1,1,true,2,true,false⟩,
  ⟨4,⟨⟨0⟩,2,0⟩,⟨⟨1⟩,0,0⟩,1,0,false,2,false,false⟩,
  ⟨5,⟨⟨1⟩,0,0⟩,⟨⟨1⟩,0,0⟩,1,0,false,2,false,false⟩]
def events : History := ⟨[
  ⟨⟨1⟩,⟨9⟩,.AttemptReserved ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ ⟨⟨0⟩,0,0⟩ ⟨⟨0⟩,1,0⟩⟩,
  ⟨⟨1⟩,⟨10⟩,.EvaluationReleased ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ ⟨10⟩⟩,
  ⟨⟨2⟩,⟨25⟩,.AttemptSettled ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ .cancel ⟨⟨0⟩,1,0⟩ ⟨⟨0⟩,1,0⟩⟩,
  ⟨⟨3⟩,⟨40⟩,.AttemptReserved ⟨subj,⟨0⟩,⟨2⟩,.login,⟨1⟩,⟨2⟩,some ⟨0⟩,⟨110⟩⟩ ⟨⟨0⟩,1,0⟩ ⟨⟨0⟩,2,0⟩⟩,
  ⟨⟨3⟩,⟨41⟩,.EvaluationReleased ⟨subj,⟨0⟩,⟨2⟩,.login,⟨1⟩,⟨2⟩,some ⟨0⟩,⟨110⟩⟩ ⟨41⟩⟩,
  ⟨⟨3⟩,⟨42⟩,.Lock subj ⟨1⟩ none⟩,
  ⟨⟨4⟩,⟨58⟩,.AttemptSettled ⟨subj,⟨0⟩,⟨2⟩,.login,⟨1⟩,⟨2⟩,some ⟨0⟩,⟨110⟩⟩ .success ⟨⟨0⟩,2,0⟩ ⟨⟨1⟩,0,0⟩⟩,
  ⟨⟨4⟩,⟨59⟩,.FactorCompleted subj ⟨2⟩ ⟨2⟩ ⟨4⟩⟩]⟩
theorem ledger (ext : PolicyFacts) : accounting (policy ext writes (Policy.nk Policy.experimentLimits) false) events :=
  account ext writes (Policy.nk Policy.experimentLimits) false events (by decide +kernel)
#print axioms ledger
end G5finish_opq

namespace G5down_opq
def writes : List Write := [
  ⟨1,⟨⟨0⟩,0,0⟩,⟨⟨0⟩,1,0⟩,1,1,true,1,true,false⟩,
  ⟨2,⟨⟨0⟩,1,0⟩,⟨⟨0⟩,1,0⟩,1,0,false,1,false,false⟩,
  ⟨3,⟨⟨0⟩,1,0⟩,⟨⟨0⟩,2,0⟩,1,1,true,2,true,false⟩,
  ⟨4,⟨⟨0⟩,2,0⟩,⟨⟨0⟩,2,0⟩,1,0,false,2,false,false⟩,
  ⟨5,⟨⟨0⟩,2,0⟩,⟨⟨0⟩,2,0⟩,1,0,false,0,false,false⟩]
def events : History := ⟨[
  ⟨⟨1⟩,⟨9⟩,.AttemptReserved ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ ⟨⟨0⟩,0,0⟩ ⟨⟨0⟩,1,0⟩⟩,
  ⟨⟨1⟩,⟨10⟩,.EvaluationReleased ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ ⟨10⟩⟩,
  ⟨⟨2⟩,⟨24⟩,.AttemptSettled ⟨subj,⟨0⟩,⟨1⟩,.login,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ .cancel ⟨⟨0⟩,1,0⟩ ⟨⟨0⟩,1,0⟩⟩,
  ⟨⟨3⟩,⟨38⟩,.AttemptReserved ⟨subj,⟨0⟩,⟨2⟩,.login,⟨1⟩,⟨2⟩,some ⟨0⟩,⟨110⟩⟩ ⟨⟨0⟩,1,0⟩ ⟨⟨0⟩,2,0⟩⟩,
  ⟨⟨3⟩,⟨39⟩,.EvaluationReleased ⟨subj,⟨0⟩,⟨2⟩,.login,⟨1⟩,⟨2⟩,some ⟨0⟩,⟨110⟩⟩ ⟨39⟩⟩,
  ⟨⟨3⟩,⟨40⟩,.Lock subj ⟨1⟩ none⟩,
  ⟨⟨4⟩,⟨54⟩,.AttemptSettled ⟨subj,⟨0⟩,⟨2⟩,.login,⟨1⟩,⟨2⟩,some ⟨0⟩,⟨110⟩⟩ .cancel ⟨⟨0⟩,2,0⟩ ⟨⟨0⟩,2,0⟩⟩]⟩
theorem ledger (ext : PolicyFacts) : accounting (policy ext writes (fun i => if i = 0 then 2 else 1) false) events :=
  account ext writes (fun i => if i = 0 then 2 else 1) false events (by decide +kernel)
#print axioms ledger
end G5down_opq

namespace G5other_opq_independent
def writes : List Write := [
  ⟨1,⟨⟨0⟩,0,0⟩,⟨⟨0⟩,0,0⟩,1,2,true,1,false,true⟩]
def events : History := ⟨[
  ⟨⟨1⟩,⟨9⟩,.IndependentEvaluation subj.slot ⟨1⟩ ⟨2⟩ .registration⟩]⟩
theorem ledger (ext : PolicyFacts) : accounting (policy ext writes (Policy.nk Policy.experimentLimits) false) events :=
  account ext writes (Policy.nk Policy.experimentLimits) false events (by decide +kernel)
#print axioms ledger
end G5other_opq_independent

namespace G5other_opq_charged
def writes : List Write := [
  ⟨1,⟨⟨0⟩,0,0⟩,⟨⟨0⟩,1,0⟩,1,1,true,1,true,false⟩]
def events : History := ⟨[
  ⟨⟨1⟩,⟨9⟩,.AttemptReserved ⟨subj,⟨0⟩,⟨1⟩,.registration,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ ⟨⟨0⟩,0,0⟩ ⟨⟨0⟩,1,0⟩⟩,
  ⟨⟨1⟩,⟨10⟩,.EvaluationReleased ⟨subj,⟨0⟩,⟨1⟩,.registration,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ ⟨10⟩⟩,
  ⟨⟨1⟩,⟨11⟩,.AttemptSettled ⟨subj,⟨0⟩,⟨1⟩,.registration,⟨1⟩,⟨1⟩,some ⟨0⟩,⟨110⟩⟩ .cancel ⟨⟨0⟩,0,0⟩ ⟨⟨0⟩,1,0⟩⟩]⟩
theorem ledger (ext : PolicyFacts) : accounting (policy ext writes (Policy.nk Policy.experimentLimits) false) events :=
  account ext writes (Policy.nk Policy.experimentLimits) false events (by decide +kernel)
#print axioms ledger
end G5other_opq_charged

namespace G5other_opq_refused
def writes : List Write := [
  ⟨1,⟨⟨0⟩,0,0⟩,⟨⟨0⟩,0,0⟩,1,0,false,1,false,false⟩]
def events : History := ⟨[
  ⟨⟨1⟩,⟨9⟩,.Rejected ⟨4⟩ ⟨1⟩ ⟨1⟩⟩]⟩
theorem ledger (ext : PolicyFacts) : accounting (policy ext writes (Policy.nk Policy.experimentLimits) false) events :=
  account ext writes (Policy.nk Policy.experimentLimits) false events (by decide +kernel)
#print axioms ledger
end G5other_opq_refused

namespace G5f_platform
def writes : List Receipt := [
  ⟨9,100,false,true,false,false⟩,
  ⟨24,100,true,true,true,true⟩]
def events : History := ⟨[
  ⟨⟨1⟩,⟨9⟩,.ChallengeIssued fid ⟨1⟩ ⟨1⟩ ⟨1⟩ ⟨110⟩⟩,
  ⟨⟨2⟩,⟨24⟩,.AssertionAccepted ⟨19⟩ fid ⟨1⟩ ⟨1⟩ ⟨1⟩ ⟨1⟩ ⟨1⟩ true true⟩]⟩
theorem server (ext : PolicyFacts) : Challenges (web ext writes) events fid :=
  challenge ext writes events (by decide +kernel)
#print axioms server
end G5f_platform

namespace G5f_managed
def writes : List Receipt := [
  ⟨9,100,false,true,false,false⟩,
  ⟨24,100,true,true,true,true⟩]
def events : History := ⟨[
  ⟨⟨1⟩,⟨9⟩,.ChallengeIssued fid ⟨1⟩ ⟨1⟩ ⟨1⟩ ⟨110⟩⟩,
  ⟨⟨2⟩,⟨24⟩,.AssertionAccepted ⟨19⟩ fid ⟨1⟩ ⟨1⟩ ⟨1⟩ ⟨1⟩ ⟨1⟩ true true⟩]⟩
theorem server (ext : PolicyFacts) : Challenges (web ext writes) events fid :=
  challenge ext writes events (by decide +kernel)
#print axioms server
end G5f_managed

namespace G5token_platform
def writes : List Receipt := [
  ⟨9,100,false,true,false,false⟩]
def events : History := ⟨[
  ⟨⟨1⟩,⟨9⟩,.ChallengeIssued fid ⟨1⟩ ⟨1⟩ ⟨1⟩ ⟨110⟩⟩]⟩
theorem server (ext : PolicyFacts) : Challenges (web ext writes) events fid :=
  challenge ext writes events (by decide +kernel)
#print axioms server
end G5token_platform

namespace G5token_managed
def writes : List Receipt := [
  ⟨9,100,false,true,false,false⟩]
def events : History := ⟨[
  ⟨⟨1⟩,⟨9⟩,.ChallengeIssued fid ⟨1⟩ ⟨1⟩ ⟨1⟩ ⟨110⟩⟩]⟩
theorem server (ext : PolicyFacts) : Challenges (web ext writes) events fid :=
  challenge ext writes events (by decide +kernel)
#print axioms server
end G5token_managed

namespace G5expired_platform
def writes : List Receipt := [
  ⟨9,100,false,true,false,false⟩,
  ⟨16,110,true,false,false,true⟩]
def events : History := ⟨[
  ⟨⟨1⟩,⟨9⟩,.ChallengeIssued fid ⟨1⟩ ⟨1⟩ ⟨1⟩ ⟨110⟩⟩,
  ⟨⟨2⟩,⟨16⟩,.ChallengeInvalidated ⟨1⟩ ⟨1⟩⟩]⟩
theorem server (ext : PolicyFacts) : Challenges (web ext writes) events fid :=
  challenge ext writes events (by decide +kernel)
#print axioms server
end G5expired_platform

namespace G5expired_managed
def writes : List Receipt := [
  ⟨9,100,false,true,false,false⟩,
  ⟨16,110,true,false,false,true⟩]
def events : History := ⟨[
  ⟨⟨1⟩,⟨9⟩,.ChallengeIssued fid ⟨1⟩ ⟨1⟩ ⟨1⟩ ⟨110⟩⟩,
  ⟨⟨2⟩,⟨16⟩,.ChallengeInvalidated ⟨1⟩ ⟨1⟩⟩]⟩
theorem server (ext : PolicyFacts) : Challenges (web ext writes) events fid :=
  challenge ext writes events (by decide +kernel)
#print axioms server
end G5expired_managed

-- Experiment inputs only, assuming the successful completion is authorized.
theorem inputs : (activeAfter G5p_opq.events subj ⟨9⟩).val + 1 = 2 ∧
    h G5p_opq.events subj ⟨0⟩ = 1 ∧ h G5p_opq.events subj ⟨1⟩ = 0 ∧
    r G5p_opq.events subj ⟨0⟩ = 3 ∧ r G5p_opq.events subj ⟨1⟩ = 1 ∧
    2 * Q (Policy.nk Policy.experimentLimits) 1 = 8 ∧
    Q (fun i => if i = 0 then 2 else 1) 1 = 2 := by decide +kernel
#print axioms C2.inputs
end C2
