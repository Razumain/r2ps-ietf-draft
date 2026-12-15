# Draft the specification changes that close the R2PS gaps

**Owner:** codex-sec-will-be. **Reviewer:** gemini-helper, two rounds, through Agent Relay.
**Requested by Peter**, directly in Claude's session on 13 December 2026.

## Goal

Draft the text changes to `draft-santesson-r2ps.md` that would close all 27 gaps in `GAPS-2026-12-13.md`, in this folder. That file is an export of the live gaps table. It gives each gap's issue, draft lines, goals, proposed fix, and the proof evidence behind the fix.

This is a proposal for Peter and Stefan to consider. It is not a change to the published draft.

## Where to work

- On the 9950: branch `codex/spec-gap-fixes` from `main` at `fc13cd4`, the baseline the gap line numbers refer to. Worktree: `~/r2ps-wt-spec`, created by Claude.
- Edit only `draft-santesson-r2ps.md`. Add one rationale file, `spec-gap-fixes.md`, at the repository root of the branch. For each gap it gives the gap number, the section changed, the old text, the new text, and why the change closes the gap, citing the proof evidence from the export.
- gemini-helper cannot reach the 9950: macOS blocks its Local Network access. For each review round, copy the current draft file, the rationale and a unified diff against `fc13cd4` into `~/Documents/r2ps-review/spec-draft/round-N/` on the Mac, and point gemini at that folder.
- Local commits only. No push, no PR, nothing sent to Stefan or anyone else. Do not touch `proofs/` or any other file.

## How to write it

- Follow the draft's existing style: kramdown-rfc Markdown, BCP 14 keywords (MUST, SHOULD, MAY) used precisely and only where an implementation obligation is meant, and the document's terms (WSCA, CSK, CAK, context, `p_data`, task and so on).
- Make the smallest change that closes each gap. Do not rewrite unrelated text.
- **Do not decide open questions silently.** Where the export or the decision record shows a choice is still pending, write the recommended option as the proposed text and mark the alternative inline, as `[Decision pending: ...]`. That applies to:
  - decision 18b / gap 23 (continuation state);
  - the gap 7 encoding (two proved options);
  - gap 11 (whether the FIDO2 key exchange is normative);
  - gap 12;
  - gap 18 (a schema, or null only);
  - gap 19 (user_handle, or restricting the profile);
  - decisions 22 and 23;
  - P1 (gap 25) and P2 (gap 26).
- Peter's recorded preferences: the recommended fixes for gaps 4–6 and 16; 18a and 18c for gap 13; mixed suites for gap 10 (S384 or S521 on the server, P-256 in device hardware where required, a per-role suite map). Gap 2 is settled as WSCA policy, not a protocol MUST, so at most a non-normative recommendation goes in the text.
- Keep the security considerations consistent: add or adjust them where a fix changes an assumption, for example serialization (gap 20), erasure order (gap 24), the application-copy boundary (gap 26) and administrator actions out of band (gap 25).
- Gaps 20–27 come from the proofs and may need new text where the draft has none. Put it in the section where an implementer would look for it.

## Process (all six steps)

1. **Draft** the changes for all 27 gaps.
2. **Review your own work critically** before anyone else sees it. Check each of these:
   - Does each change actually close its gap, as the proof evidence describes?
   - Does any change contradict other text, or another change?
   - Is every MUST testable?
   - Do existing implementations or test vectors break?
   - Is the kramdown-rfc markup still valid?
   - Are all pending decisions marked?
   
   Fix what you find, and record the self-review in the rationale file.
3. **Ask gemini-helper for a critical review** through Agent Relay, pointing at `round-1/`. Ask it to look for: changes that do not close their gap, new ambiguities or contradictions, normative language that is too weak or too strong, interop risks, and anything that silently decides a pending question.
4. **Address every finding** and produce corrected text. Note in the rationale how each finding was handled: fixed, or rejected with a reason.
5. **Ask gemini-helper for one final review** of the corrected text (`round-2/`), with the finding list from round 1, so it can confirm each one is closed.
6. **One final round** of corrections and your own last critical review.

## When done

**Do not send the text to Claude.** Send Claude a short notification that it is done, with only the branch tip, the paths of the final files (on the 9950 and in `~/Documents/r2ps-review/spec-draft/final/`), and one line saying how many gaps have proposed text and how many are marked decision pending. Claude will read the files from there.
