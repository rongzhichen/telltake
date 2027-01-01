# ADR-128: A cut can be approved and exported without watching all of it

**Status:** Accepted, 2026-12-31. Written while the author asked for the roadmap to
be worked through unattended; the author has not read it yet and may change it.
Amends ADR-089.

## Context

ADR-089 lets the creator approve a cut only after the preview has played every
part of it at normal speed, and the export needs that approval. The rule was made
when the cut came straight from the AI and the only check was the creator's eyes.

The roadmap (Track U) asks that a stranger can add clips, get a rough cut and
export it without help. A 30-minute recording makes a cut of 15 minutes or more.
Making every creator watch all of it inside the app before the first export is a
wall in front of the product's main result, and it protects little: an export is a
new file, it changes nothing in the project, and a creator who finds a mistake in
it edits the cut and exports again. Creators also check a video where they will
publish it, on a phone, not in an editor.

## Decision

1. **Approval no longer needs a full viewing.** The creator can approve any cut that
   can be previewed (all of its clips are there and it is not empty). Approval stays
   a separate, explicit command, and the export still needs it and still captures
   exactly the approved plan.
2. **The app says what was not watched.** When the creator approves a cut that the
   preview has not played in full, the app asks once, naming how much of the cut has
   been watched, and the creator confirms or goes back to the preview. Approving a
   cut that was watched in full asks nothing, as today.
3. **Watching is still tracked and still recorded.** The coverage tracker of ADR-089
   is unchanged: it still writes the cut's previewed plan hash when every part has
   played. Whether an approval followed a full viewing is therefore a saved fact
   (the previewed hash equals the approved hash, or it does not), and each export's
   record says which it was.
4. **Everything else in ADR-089 stands.** Any edit, undo, redo, speed change, sound
   option or relink that changes the plan clears the approval. An old approval
   is never reused for a changed plan. AI baselines are never changed by approval.

## What this does not do

- It does not remove the preview or its coverage display.
- It does not export without an approval.
- It does not change approvals already saved.

## Consequences

- The shortest path from a rough cut to a file is: approve, confirm, export.
- "Approved" no longer means "watched". Anything that needs to know whether the
  creator watched the cut must read the saved fact from decision 3, not the
  approval.
- Evidence reports that describe an export can say whether it was watched in full.

## Verification

- Core tests: approving a cut that was never previewed succeeds and records that it
  was not watched in full; approving after a full viewing records that it was; an
  edit clears both; an empty cut or a cut with a missing clip still cannot be
  approved; the export of an unwatched, approved cut captures the approved plan and
  its record says it was not watched in full.
- Mac: when the question is asked and its wording (how much was watched) are pure
  functions with tests; the alert itself is not exercised by a test.
