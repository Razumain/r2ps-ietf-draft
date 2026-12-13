import G5p
import Lean
open Lean
run_cmd do
  let env ← getEnv
  for s in ["ProbComp", "OracleComp", "prEvent", "prEvent_le_one", "prEvent_mono",
    "prEvent_mono_of_support", "prEvent_congr", "prEvent_map",
    "prEvent_bind_le_of_forall_le_of_support", "prEvent_exists_finset_le_card_mul",
    "OracleComp.support_finite", "OracleComp.prEvent_eq_tsum_ite",
    "OracleComp.tsum_prEvent_eq_one", "OracleComp.prEvent_bind_eq_tsum",
    "SampleableType.prEvent_uniformSample", "SampleableType.prEvent_uniformSample_eq_singleton"] do
    if let some idx := env.getModuleIdxFor? s.toName then
      IO.println s!"{s} | {env.header.moduleNames[idx.toNat]!}"
    else throwError "missing {s}"
open R2PS.G5p
#check g5p
#check g5p_point
#check g5p_uniform
#check six_digit
#check Witness.numeric_bound
#check Witness.attained
#check Witness.positive
