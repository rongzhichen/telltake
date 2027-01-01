# ADR-122: Return to an earlier confirmed clip sequence and the work made for it

**Status:** Accepted, 2026-12-31. Written while the author asked for the roadmap to
be worked through unattended; the author has not read it yet and may change it.

## Context

Adding, leaving out or reordering a clip makes a new sequence revision, and the
project stops pointing at the transcript and cuts made for the old one
(`CONTEXT.md`, "Non-negotiable invariants"). Since 2026-11-15 the project window
asks first and offers a backup, but after confirming there is still no way back
inside the project. The rows are all still in `state.sqlite`: a confirmed sequence
revision, its sealed transcript, its analysis runs and its cuts are never deleted
or changed by a later revision. Transcribing again costs money.

## Decision

1. **A project can return to any earlier confirmed sequence revision that has a
   sealed transcript.** Returning is one transaction that points the project at
   that revision and at the work made for it. Nothing is copied, re-run or
   deleted. The revision the project is leaving stays in history; if it was still a
   draft it is marked superseded, exactly as when a newer revision replaces it.
2. **What "the work made for it" means** is derived from the saved rows, not from a
   stored snapshot, so it also works for projects changed before this decision:
   - transcript: the sealed transcript version with the highest version number for
     that sequence revision;
   - text corrections: that transcript's sealed correction revision with the
     highest revision number, or none;
   - AI Rough Cut: the newest finished request that has a ready cut for that
     sequence and transcript, by the rule `activateAICut` already uses, or none;
   - Story Cut (projects from earlier builds only): the newest ready Story cut
     whose parent is that AI cut, or none;
   - Creator Cut: the most recently changed Creator Cut that descends from that AI
     cut (directly or through that Story cut), or none.
3. **The sequence itself is not edited.** Returning does not change the confirmed
   revision; a later clip change from there makes a new revision as always.
4. **The app offers it where the loss happens.** The project window lists the
   earlier clip sequences that can be returned to (revision number, number of
   clips in use, when it was confirmed, and whether it has a rough cut and edits)
   and asks before returning if the current sequence has work of its own that
   would in turn be left behind. That work is not lost either: it can be returned
   to the same way. The clip-change alert says that the change can be reversed.
5. **Clip files are checked as on any open.** After returning, the usual source
   check runs; a clip that has moved is relinked as usual.

## What this does not do

- It does not merge work across sequences, and it does not bring a transcript made
  for one sequence to another.
- It does not restore an unconfirmed draft or a sequence with no finished
  transcript; there is nothing to lose there.
- No database change. The pointers in `project_state` are the only thing written,
  plus `updated_at` and, when a draft is left, its status.

## Consequences

- The invariant "a creator-confirmed sequence revision is frozen for downstream
  work" still holds: a confirmed revision becomes current again unchanged.
- A paid transcription or rough cut is no longer at risk from a wrong click in the
  clip list, so the clip-change alert can be shorter. Back Up First stays.
- Old runs for other sequences remain in the project and its size does not shrink.

## Verification

- A test changes the clips of a project that has a transcript, a rough cut and an
  edited Creator Cut, returns, and finds every pointer exactly as before the
  change; the Creator Cut can still be edited and its earlier edits undone.
- A test covers what cannot be returned to: a draft, a revision without a sealed
  transcript, a revision of another project, and a request made against a stale
  current revision.
- A test returns in both directions between two sequences that each have work.
- The wording of the list in the project window is a pure function with a test;
  the alert and menu wiring are not exercised by a test.
