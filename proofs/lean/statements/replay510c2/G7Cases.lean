import replay510c2.G7Focus

namespace Replay510c2.G7
open Statements Statements.W789 Replay

set_option maxHeartbeats 0
set_option maxRecDepth 8192

structure Case where
  key : String
  branch : Branch
  traceText : String
  decisionText : String
  entries : List Entry
  rows : List Row
  admissions : List (Occurrence × Slot)

def Case.literal (c : Case) : CheckedHistory :=
  ⟨storeLog c.entries c.rows c.admissions, ⟨c.rows⟩⟩

def Case.agrees (c : Case) : Bool :=
  match build c.key c.traceText c.decisionText with
  | .error _ => false
  | .ok loaded => decide (loaded.log = c.literal.log ∧ (focus loaded.trace).rows = c.rows)

def cases : List Case := [
  ⟨"G7first/opq", .commit,
   (include_str "../replay510/data/G7first_opq.jsonl"), (include_str "data/G7first_opq.psv"),
   [
    ⟨1, .opq, "begin", 1, "enrol", 100, "begin", 0, 0, 0, 0, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, true, false, false, true, true⟩,
    ⟨2, .opq, "finalize", 1, "enrol", 100, "install", 0, 0, 1, 2, false, false, 0, 0, 1, 1, 1, 1, false, false, true, true, false, true, true, true, false, true⟩
   ],
   [⟨⟨2⟩, ⟨24⟩, .GenerationChange home (localSlot .opq) ⟨5⟩ .first none ⟨5⟩ ⟨7⟩ (.grant ⟨5⟩)⟩], []⟩,
  ⟨"G7first/platform", .commit,
   (include_str "../replay510/data/G7first_platform.jsonl"), (include_str "data/G7first_platform.psv"),
   [
    ⟨1, .fido, "begin", 1, "enrol", 100, "begin", 0, 0, 0, 0, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, true, false, false, true, true⟩,
    ⟨2, .fido, "finalize", 1, "enrol", 100, "install", 0, 0, 1, 2, false, false, 0, 0, 1, 1, 1, 1, false, false, true, true, false, true, true, true, false, true⟩
   ],
   [⟨⟨2⟩, ⟨24⟩, .GenerationChange home (localSlot .fido) ⟨5⟩ .first none ⟨5⟩ ⟨7⟩ (.grant ⟨5⟩)⟩], []⟩,
  ⟨"G7first/managed", .commit,
   (include_str "../replay510/data/G7first_managed.jsonl"), (include_str "data/G7first_managed.psv"),
   [
    ⟨1, .fido, "begin", 1, "enrol", 100, "begin", 0, 0, 0, 0, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, true, false, false, true, true⟩,
    ⟨2, .fido, "finalize", 1, "enrol", 100, "install", 0, 0, 1, 2, false, false, 0, 0, 1, 1, 1, 1, false, false, true, true, false, true, true, true, false, true⟩
   ],
   [⟨⟨2⟩, ⟨24⟩, .GenerationChange home (localSlot .fido) ⟨5⟩ .first none ⟨5⟩ ⟨7⟩ (.grant ⟨5⟩)⟩], []⟩,
  ⟨"G7update/opq", .commit,
   (include_str "../replay510/data/G7update_opq.jsonl"), (include_str "data/G7update_opq.psv"),
   [
    ⟨1, .opq, "reserve", 1, "update", 100, "reserve", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, false, false, true, true, true⟩,
    ⟨2, .opq, "open", 1, "update", 100, "open", 1, 1, 1, 1, false, false, 0, 1, 1, 1, 1, 1, false, false, false, true, false, false, false, true, true, true⟩,
    ⟨3, .opq, "begin", 2, "update", 100, "begin", 1, 1, 1, 1, false, false, 1, 1, 1, 1, 1, 1, false, false, false, true, false, true, false, false, true, true⟩,
    ⟨4, .opq, "finalize", 2, "update", 100, "install", 1, 1, 2, 2, false, false, 1, 0, 1, 1, 1, 1, false, false, true, true, true, false, true, true, false, true⟩
   ],
   [⟨⟨4⟩, ⟨60⟩, .GenerationChange home (localSlot .opq) ⟨7⟩ .update (some ⟨5⟩) ⟨7⟩ ⟨11⟩ (.session ⟨home.ctx, 5⟩)⟩], []⟩,
  ⟨"G7update/platform", .commit,
   (include_str "../replay510/data/G7update_platform.jsonl"), (include_str "data/G7update_platform.psv"),
   [
    ⟨1, .fido, "reserve", 1, "update", 100, "issue", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, true, false, true, true, true⟩,
    ⟨2, .fido, "open", 1, "update", 100, "f-open", 1, 1, 1, 1, false, false, 0, 1, 1, 1, 1, 1, false, false, false, true, false, true, false, true, true, true⟩,
    ⟨3, .fido, "begin", 2, "update", 100, "begin", 1, 1, 1, 1, false, false, 1, 1, 1, 1, 1, 1, false, false, false, true, false, true, false, false, true, true⟩,
    ⟨4, .fido, "finalize", 2, "update", 100, "install", 1, 1, 2, 2, false, false, 1, 0, 1, 1, 1, 1, false, false, true, true, true, true, true, true, false, true⟩
   ],
   [⟨⟨4⟩, ⟨58⟩, .GenerationChange home (localSlot .fido) ⟨7⟩ .update (some ⟨5⟩) ⟨7⟩ ⟨11⟩ (.session ⟨home.ctx, 5⟩)⟩], []⟩,
  ⟨"G7update/managed", .commit,
   (include_str "../replay510/data/G7update_managed.jsonl"), (include_str "data/G7update_managed.psv"),
   [
    ⟨1, .fido, "reserve", 1, "update", 100, "issue", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, true, false, true, true, true⟩,
    ⟨2, .fido, "open", 1, "update", 100, "f-open", 1, 1, 1, 1, false, false, 0, 1, 1, 1, 1, 1, false, false, false, true, false, true, false, true, true, true⟩,
    ⟨3, .fido, "begin", 2, "update", 100, "begin", 1, 1, 1, 1, false, false, 1, 1, 1, 1, 1, 1, false, false, false, true, false, true, false, false, true, true⟩,
    ⟨4, .fido, "finalize", 2, "update", 100, "install", 1, 1, 2, 2, false, false, 1, 0, 1, 1, 1, 1, false, false, true, true, true, true, true, true, false, true⟩
   ],
   [⟨⟨4⟩, ⟨58⟩, .GenerationChange home (localSlot .fido) ⟨7⟩ .update (some ⟨5⟩) ⟨7⟩ ⟨11⟩ (.session ⟨home.ctx, 5⟩)⟩], []⟩,
  ⟨"G7recover/opq", .commit,
   (include_str "../replay510/data/G7recover_opq.jsonl"), (include_str "data/G7recover_opq.psv"),
   [
    ⟨1, .opq, "reserve", 1, "nil", 100, "reserve", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, false, false, true, true, true⟩,
    ⟨2, .opq, "close", 1, "nil", 100, "close", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, false, false, true, true, true⟩,
    ⟨3, .opq, "reserve", 2, "nil", 100, "reserve", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, false, false, true, true, true⟩,
    ⟨4, .opq, "close", 2, "nil", 100, "close", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, false, false, true, true, true⟩,
    ⟨5, .opq, "unlock", 2, "nil", 100, "unlock", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, true, false, false, false, false, false, false, true, true, true⟩,
    ⟨6, .opq, "reserve", 3, "nil", 100, "reserve", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, false, false, true, true, true⟩,
    ⟨7, .opq, "close", 3, "nil", 100, "close", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, false, false, true, true, true⟩,
    ⟨8, .opq, "reserve", 4, "nil", 100, "reserve", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, false, false, true, true, true⟩,
    ⟨9, .opq, "timeout", 4, "nil", 110, "close", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, true, false, false, false, false, false, false, true, true, true⟩,
    ⟨10, .opq, "begin", 5, "recover", 110, "begin", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, true, false, false, true, true⟩,
    ⟨11, .opq, "finalize", 5, "recover", 110, "install", 1, 1, 2, 2, false, false, 0, 0, 1, 1, 1, 1, false, false, true, true, false, false, true, true, false, true⟩
   ],
   [⟨⟨5⟩, ⟨64⟩, .AdminUnlock ⟨home, (localSlot .opq), ⟨5⟩⟩ ⟨5⟩ ⟨13⟩⟩, ⟨⟨11⟩, ⟨141⟩, .GenerationChange home (localSlot .opq) ⟨13⟩ .recovery (some ⟨5⟩) ⟨7⟩ ⟨25⟩ (.grant ⟨13⟩)⟩], []⟩,
  ⟨"G7recover/platform", .commit,
   (include_str "../replay510/data/G7recover_platform.jsonl"), (include_str "data/G7recover_platform.psv"),
   [
    ⟨1, .fido, "block", 0, "nil", 100, "block", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, true, false, false, false, false, true, false, true, true, true⟩,
    ⟨2, .fido, "begin", 1, "recover", 100, "begin", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, true, false, false, true, true⟩,
    ⟨3, .fido, "finalize", 1, "recover", 100, "install", 1, 1, 2, 2, false, false, 0, 0, 1, 1, 1, 1, false, false, true, true, false, true, true, true, false, true⟩
   ],
   [⟨⟨3⟩, ⟨26⟩, .GenerationChange home (localSlot .fido) ⟨5⟩ .recovery (some ⟨5⟩) ⟨7⟩ ⟨9⟩ (.grant ⟨5⟩)⟩], []⟩,
  ⟨"G7recover/managed", .commit,
   (include_str "../replay510/data/G7recover_managed.jsonl"), (include_str "data/G7recover_managed.psv"),
   [
    ⟨1, .fido, "block", 0, "nil", 100, "block", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, true, false, false, false, false, true, false, true, true, true⟩,
    ⟨2, .fido, "begin", 1, "recover", 100, "begin", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, true, false, false, true, true⟩,
    ⟨3, .fido, "finalize", 1, "recover", 100, "install", 1, 1, 2, 2, false, false, 0, 0, 1, 1, 1, 1, false, false, true, true, false, true, true, true, false, true⟩
   ],
   [⟨⟨3⟩, ⟨26⟩, .GenerationChange home (localSlot .fido) ⟨5⟩ .recovery (some ⟨5⟩) ⟨7⟩ ⟨9⟩ (.grant ⟨5⟩)⟩], []⟩,
  ⟨"G7fail/opq/first", .failed,
   (include_str "../replay510/data/G7fail_opq_first.jsonl"), (include_str "data/G7fail_opq_first.psv"),
   [
    ⟨1, .opq, "begin", 1, "enrol", 100, "begin", 0, 0, 0, 0, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, true, false, false, true, true⟩,
    ⟨2, .opq, "cancel", 1, "enrol", 100, "abort", 0, 0, 0, 0, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, true, false, true, true, true⟩
   ],
   [⟨⟨2⟩, ⟨24⟩, .ChangeClosed home (localSlot .opq) ⟨5⟩ .first .cancel⟩], []⟩,
  ⟨"G7fail/opq/update", .failed,
   (include_str "../replay510/data/G7fail_opq_update.jsonl"), (include_str "data/G7fail_opq_update.psv"),
   [
    ⟨1, .opq, "reserve", 1, "update", 100, "reserve", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, false, false, true, true, true⟩,
    ⟨2, .opq, "open", 1, "update", 100, "open", 1, 1, 1, 1, false, false, 0, 1, 1, 1, 1, 1, false, false, false, true, false, false, false, true, true, true⟩,
    ⟨3, .opq, "begin", 2, "update", 100, "begin", 1, 1, 1, 1, false, false, 1, 1, 1, 1, 1, 1, false, false, false, true, false, true, false, false, true, true⟩,
    ⟨4, .opq, "cancel", 2, "update", 100, "abort", 1, 1, 1, 1, false, false, 1, 0, 1, 1, 1, 1, false, false, false, true, true, true, false, true, true, true⟩
   ],
   [⟨⟨4⟩, ⟨60⟩, .ChangeClosed home (localSlot .opq) ⟨7⟩ .update .cancel⟩], []⟩,
  ⟨"G7fail/opq/recovery", .failed,
   (include_str "../replay510/data/G7fail_opq_recovery.jsonl"), (include_str "data/G7fail_opq_recovery.psv"),
   [
    ⟨1, .opq, "reserve", 1, "nil", 100, "reserve", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, false, false, true, true, true⟩,
    ⟨2, .opq, "close", 1, "nil", 100, "close", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, false, false, true, true, true⟩,
    ⟨3, .opq, "reserve", 2, "nil", 100, "reserve", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, false, false, true, true, true⟩,
    ⟨4, .opq, "close", 2, "nil", 100, "close", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, false, false, true, true, true⟩,
    ⟨5, .opq, "unlock", 2, "nil", 100, "unlock", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, true, false, false, false, false, false, false, true, true, true⟩,
    ⟨6, .opq, "reserve", 3, "nil", 100, "reserve", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, false, false, true, true, true⟩,
    ⟨7, .opq, "close", 3, "nil", 100, "close", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, false, false, true, true, true⟩,
    ⟨8, .opq, "reserve", 4, "nil", 100, "reserve", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, false, false, true, true, true⟩,
    ⟨9, .opq, "timeout", 4, "nil", 110, "close", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, true, false, false, false, false, false, false, true, true, true⟩,
    ⟨10, .opq, "begin", 5, "recover", 110, "begin", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, true, false, false, true, true⟩,
    ⟨11, .opq, "cancel", 5, "recover", 110, "abort", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, true, false, true, true, true⟩
   ],
   [⟨⟨5⟩, ⟨64⟩, .AdminUnlock ⟨home, (localSlot .opq), ⟨5⟩⟩ ⟨5⟩ ⟨13⟩⟩, ⟨⟨11⟩, ⟨141⟩, .ChangeClosed home (localSlot .opq) ⟨13⟩ .recovery .cancel⟩], []⟩,
  ⟨"G7fail/platform/first", .failed,
   (include_str "../replay510/data/G7fail_platform_first.jsonl"), (include_str "data/G7fail_platform_first.psv"),
   [
    ⟨1, .fido, "begin", 1, "enrol", 100, "begin", 0, 0, 0, 0, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, true, false, false, true, true⟩,
    ⟨2, .fido, "cancel", 1, "enrol", 100, "abort", 0, 0, 0, 0, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, true, false, true, true, true⟩
   ],
   [⟨⟨2⟩, ⟨24⟩, .ChangeClosed home (localSlot .fido) ⟨5⟩ .first .cancel⟩], []⟩,
  ⟨"G7fail/platform/update", .failed,
   (include_str "../replay510/data/G7fail_platform_update.jsonl"), (include_str "data/G7fail_platform_update.psv"),
   [
    ⟨1, .fido, "reserve", 1, "update", 100, "issue", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, true, false, true, true, true⟩,
    ⟨2, .fido, "open", 1, "update", 100, "f-open", 1, 1, 1, 1, false, false, 0, 1, 1, 1, 1, 1, false, false, false, true, false, true, false, true, true, true⟩,
    ⟨3, .fido, "begin", 2, "update", 100, "begin", 1, 1, 1, 1, false, false, 1, 1, 1, 1, 1, 1, false, false, false, true, false, true, false, false, true, true⟩,
    ⟨4, .fido, "cancel", 2, "update", 100, "abort", 1, 1, 1, 1, false, false, 1, 0, 1, 1, 1, 1, false, false, false, true, true, true, false, true, true, true⟩
   ],
   [⟨⟨4⟩, ⟨58⟩, .ChangeClosed home (localSlot .fido) ⟨7⟩ .update .cancel⟩], []⟩,
  ⟨"G7fail/platform/recovery", .failed,
   (include_str "../replay510/data/G7fail_platform_recovery.jsonl"), (include_str "data/G7fail_platform_recovery.psv"),
   [
    ⟨1, .fido, "block", 0, "nil", 100, "block", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, true, false, false, false, false, true, false, true, true, true⟩,
    ⟨2, .fido, "begin", 1, "recover", 100, "begin", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, true, false, false, true, true⟩,
    ⟨3, .fido, "cancel", 1, "recover", 100, "abort", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, true, false, true, true, true⟩
   ],
   [⟨⟨3⟩, ⟨26⟩, .ChangeClosed home (localSlot .fido) ⟨5⟩ .recovery .cancel⟩], []⟩,
  ⟨"G7fail/managed/first", .failed,
   (include_str "../replay510/data/G7fail_managed_first.jsonl"), (include_str "data/G7fail_managed_first.psv"),
   [
    ⟨1, .fido, "begin", 1, "enrol", 100, "begin", 0, 0, 0, 0, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, true, false, false, true, true⟩,
    ⟨2, .fido, "cancel", 1, "enrol", 100, "abort", 0, 0, 0, 0, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, true, false, true, true, true⟩
   ],
   [⟨⟨2⟩, ⟨24⟩, .ChangeClosed home (localSlot .fido) ⟨5⟩ .first .cancel⟩], []⟩,
  ⟨"G7fail/managed/update", .failed,
   (include_str "../replay510/data/G7fail_managed_update.jsonl"), (include_str "data/G7fail_managed_update.psv"),
   [
    ⟨1, .fido, "reserve", 1, "update", 100, "issue", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, true, false, true, true, true⟩,
    ⟨2, .fido, "open", 1, "update", 100, "f-open", 1, 1, 1, 1, false, false, 0, 1, 1, 1, 1, 1, false, false, false, true, false, true, false, true, true, true⟩,
    ⟨3, .fido, "begin", 2, "update", 100, "begin", 1, 1, 1, 1, false, false, 1, 1, 1, 1, 1, 1, false, false, false, true, false, true, false, false, true, true⟩,
    ⟨4, .fido, "cancel", 2, "update", 100, "abort", 1, 1, 1, 1, false, false, 1, 0, 1, 1, 1, 1, false, false, false, true, true, true, false, true, true, true⟩
   ],
   [⟨⟨4⟩, ⟨58⟩, .ChangeClosed home (localSlot .fido) ⟨7⟩ .update .cancel⟩], []⟩,
  ⟨"G7fail/managed/recovery", .failed,
   (include_str "../replay510/data/G7fail_managed_recovery.jsonl"), (include_str "data/G7fail_managed_recovery.psv"),
   [
    ⟨1, .fido, "block", 0, "nil", 100, "block", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, true, false, false, false, false, true, false, true, true, true⟩,
    ⟨2, .fido, "begin", 1, "recover", 100, "begin", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, true, false, false, true, true⟩,
    ⟨3, .fido, "cancel", 1, "recover", 100, "abort", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, true, false, true, true, true⟩
   ],
   [⟨⟨3⟩, ⟨26⟩, .ChangeClosed home (localSlot .fido) ⟨5⟩ .recovery .cancel⟩], []⟩,
  ⟨"G7unlock/opq", .unlock,
   (include_str "../replay510/data/G7unlock_opq.jsonl"), (include_str "data/G7unlock_opq.psv"),
   [
    ⟨1, .opq, "reserve", 1, "nil", 100, "reserve", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, false, false, true, true, true⟩,
    ⟨2, .opq, "close", 1, "nil", 100, "close", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, false, false, true, true, true⟩,
    ⟨3, .opq, "reserve", 2, "nil", 100, "reserve", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, false, false, true, true, true⟩,
    ⟨4, .opq, "close", 2, "nil", 100, "close", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, false, false, true, true, true⟩,
    ⟨5, .opq, "unlock", 2, "nil", 100, "unlock", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, true, false, false, false, false, false, false, true, true, true⟩
   ],
   [⟨⟨5⟩, ⟨64⟩, .AdminUnlock ⟨home, (localSlot .opq), ⟨5⟩⟩ ⟨5⟩ ⟨13⟩⟩], []⟩,
  ⟨"G7revoke/opq", .revoke,
   (include_str "../replay510/data/G7revoke_opq.jsonl"), (include_str "data/G7revoke_opq.psv"),
   [
    ⟨1, .opq, "reserve", 1, "nil", 100, "reserve", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, false, false, true, true, true⟩,
    ⟨2, .opq, "open", 1, "nil", 100, "open", 1, 1, 1, 1, false, false, 0, 1, 1, 1, 1, 1, false, false, false, true, false, false, false, true, true, true⟩,
    ⟨3, .opq, "revoke", 1, "nil", 100, "revoke", 1, 1, 1, 1, false, true, 1, 0, 1, 1, 1, 1, true, false, false, false, true, false, false, true, true, true⟩
   ],
   [⟨⟨3⟩, ⟨37⟩, .ClientRevoked home ⟨9⟩⟩], []⟩,
  ⟨"G7revoke/platform", .revoke,
   (include_str "../replay510/data/G7revoke_platform.jsonl"), (include_str "data/G7revoke_platform.psv"),
   [
    ⟨1, .fido, "reserve", 1, "nil", 100, "issue", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, true, false, true, true, true⟩,
    ⟨2, .fido, "open", 1, "nil", 100, "f-open", 1, 1, 1, 1, false, false, 0, 1, 1, 1, 1, 1, false, false, false, true, false, true, false, true, true, true⟩,
    ⟨3, .fido, "revoke", 1, "nil", 100, "revoke", 1, 1, 1, 1, false, true, 1, 0, 1, 1, 1, 1, true, false, false, false, true, true, false, true, true, true⟩
   ],
   [⟨⟨3⟩, ⟨35⟩, .ClientRevoked home ⟨9⟩⟩], []⟩,
  ⟨"G7revoke/managed", .revoke,
   (include_str "../replay510/data/G7revoke_managed.jsonl"), (include_str "data/G7revoke_managed.psv"),
   [
    ⟨1, .fido, "reserve", 1, "nil", 100, "issue", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, true, false, true, true, true⟩,
    ⟨2, .fido, "open", 1, "nil", 100, "f-open", 1, 1, 1, 1, false, false, 0, 1, 1, 1, 1, 1, false, false, false, true, false, true, false, true, true, true⟩,
    ⟨3, .fido, "revoke", 1, "nil", 100, "revoke", 1, 1, 1, 1, false, true, 1, 0, 1, 1, 1, 1, true, false, false, false, true, true, false, true, true, true⟩
   ],
   [⟨⟨3⟩, ⟨35⟩, .ClientRevoked home ⟨9⟩⟩], []⟩,
  ⟨"G7displace/opq", .displace,
   (include_str "../replay510/data/G7displace_opq.jsonl"), (include_str "data/G7displace_opq.psv"),
   [
    ⟨1, .opq, "reserve", 1, "nil", 100, "reserve", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, false, false, true, true, true⟩,
    ⟨2, .opq, "open", 1, "nil", 100, "open", 1, 1, 1, 1, false, false, 0, 1, 1, 1, 1, 1, false, false, false, true, false, false, false, true, true, true⟩,
    ⟨3, .opq, "reserve", 2, "nil", 100, "reserve", 1, 1, 1, 1, false, false, 1, 1, 1, 1, 1, 1, false, false, false, true, false, false, false, true, true, true⟩,
    ⟨4, .opq, "replace", 2, "nil", 100, "open", 1, 1, 1, 1, false, false, 1, 2, 1, 1, 1, 1, false, true, false, true, true, false, false, true, true, true⟩
   ],
   [⟨⟨4⟩, ⟨74⟩, .PolicyApplied home ⟨1⟩ ⟨54⟩ true ⟨[⟨home.ctx, 5⟩]⟩⟩], [(⟨54⟩, (localSlot .opq))]⟩,
  ⟨"G7displace/platform", .displace,
   (include_str "../replay510/data/G7displace_platform.jsonl"), (include_str "data/G7displace_platform.psv"),
   [
    ⟨1, .fido, "reserve", 1, "nil", 100, "issue", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, true, false, true, true, true⟩,
    ⟨2, .fido, "open", 1, "nil", 100, "f-open", 1, 1, 1, 1, false, false, 0, 1, 1, 1, 1, 1, false, false, false, true, false, true, false, true, true, true⟩,
    ⟨3, .fido, "reserve", 2, "nil", 100, "issue", 1, 1, 1, 1, false, false, 1, 1, 1, 1, 1, 1, false, false, false, true, false, true, false, true, true, true⟩,
    ⟨4, .fido, "replace", 2, "nil", 100, "f-open", 1, 1, 1, 1, false, false, 1, 2, 1, 1, 1, 1, false, true, false, true, true, true, false, true, true, true⟩
   ],
   [⟨⟨4⟩, ⟨70⟩, .PolicyApplied home ⟨1⟩ ⟨51⟩ true ⟨[⟨home.ctx, 5⟩]⟩⟩], [(⟨51⟩, (localSlot .fido))]⟩,
  ⟨"G7displace/managed", .displace,
   (include_str "../replay510/data/G7displace_managed.jsonl"), (include_str "data/G7displace_managed.psv"),
   [
    ⟨1, .fido, "reserve", 1, "nil", 100, "issue", 1, 1, 1, 1, false, false, 0, 0, 1, 1, 1, 1, false, false, false, true, false, true, false, true, true, true⟩,
    ⟨2, .fido, "open", 1, "nil", 100, "f-open", 1, 1, 1, 1, false, false, 0, 1, 1, 1, 1, 1, false, false, false, true, false, true, false, true, true, true⟩,
    ⟨3, .fido, "reserve", 2, "nil", 100, "issue", 1, 1, 1, 1, false, false, 1, 1, 1, 1, 1, 1, false, false, false, true, false, true, false, true, true, true⟩,
    ⟨4, .fido, "replace", 2, "nil", 100, "f-open", 1, 1, 1, 1, false, false, 1, 2, 1, 1, 1, 1, false, true, false, true, true, true, false, true, true, true⟩
   ],
   [⟨⟨4⟩, ⟨70⟩, .PolicyApplied home ⟨1⟩ ⟨51⟩ true ⟨[⟨home.ctx, 5⟩]⟩⟩], [(⟨51⟩, (localSlot .fido))]⟩
]

theorem casesChecked : cases.all (fun c => c.branch.test c.literal) = true := by
  decide +kernel

theorem loadedLiteral (c : Case) (loaded : CheckedHistory)
    (source : build c.key c.traceText c.decisionText = .ok loaded)
    (agreement : c.agrees = true) :
    { loaded with trace := focus loaded.trace } = c.literal := by
  simp only [Case.agrees, source] at agreement
  have ⟨logs, rows⟩ := of_decide_eq_true agreement
  cases loaded with
  | mk log trace =>
    have traceEq : focus trace = (⟨c.rows⟩ : History) :=
      congrArg (fun rs => (⟨rs⟩ : History)) rows
    change log = storeLog c.entries c.rows c.admissions at logs
    cases logs
    simp [Case.literal, traceEq]

/-- Apply the audited finite certificate to a complete decoded execution once
the independent decision log and relevant event rows agree with the literal. -/
theorem replayProof (c : Case) (member : c ∈ cases) (outside : View)
    (loaded : CheckedHistory)
    (source : build c.key c.traceText c.decisionText = .ok loaded)
    (agreement : c.agrees = true) : c.branch.statement outside loaded := by
  have checked := List.all_eq_true.mp casesChecked c member
  obtain ⟨_,eq,_,result⟩ := certifiedStatement c.branch (.ok c.literal) outside checked
  cases eq
  apply projectProof
  rw [loadedLiteral c loaded source agreement]
  exact result

/-- Activation reports a matching typed row in the complete run. -/
theorem observedTrigger (c : Case) (member : c ∈ cases) (loaded : CheckedHistory)
    (source : build c.key c.traceText c.decisionText = .ok loaded)
    (agreement : c.agrees = true) :
    c.branch.activates loaded = true := by
  have checked := List.all_eq_true.mp casesChecked c member
  simp only [Branch.test, Bool.and_eq_true] at checked
  have active := checked.1
  rw [← loadedLiteral c loaded source agreement] at active
  unfold Branch.activates at active ⊢
  obtain ⟨r, mem, test⟩ := List.any_eq_true.mp active
  exact List.any_eq_true.mpr ⟨r,(List.mem_filter.mp mem).1,test⟩

#print axioms loadedLiteral

def verifyCases : IO Unit := do
  for c in cases do
    unless c.agrees do
      let cause := match build c.key c.traceText c.decisionText with
        | .error msg => msg
        | .ok _ => "literal mismatch"
      throw (IO.userError (c.key ++ " " ++ cause))
    IO.println (c.key ++ "|matched")

#eval verifyCases

end Replay510c2.G7

#print axioms Replay510c2.G7.casesChecked
#print axioms Replay510c2.G7.replayProof

#print axioms Replay510c2.G7.observedTrigger
