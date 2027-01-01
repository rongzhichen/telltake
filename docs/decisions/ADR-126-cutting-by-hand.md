# ADR-126: Cutting by hand: removing words inside a line, and editing without an AI Rough Cut

**Status:** Accepted, 2026-12-31. Written while the author asked for the roadmap to
be worked through unattended; the author has not read it yet and may change it.

## Context

The v1 editing model lets the creator keep or remove whole lines and no-speech
rows and move a line's two ends. `CONTEXT.md` ruled out removing words in the
middle of a line, and editing is locked until an AI Rough Cut exists. ADR-111
lifts the first rule for the creator's own edits and asks that a creator can
produce the final video in the app, which includes cutting where the AI did not.

The pieces exist: word timing is saved with the transcript where the provider
gave it, a cut is a list of source ranges that can already hold a line kept in
part (the AI Rough Cut produces such lines), and line ends are snapped to real
video frames by an existing check (ADR-086).

## Decision

1. **Remove words inside a line.** For a kept line with usable word timing, the
   creator can select a run of consecutive words and remove it; the line becomes
   kept in part. The removed stretch runs from the start of the first selected
   word to the start of the next kept word (or the line's end), so the pause after
   the removed words goes with them. Both edges are snapped to video frames by
   the same check line ends use. The words stay visible in the line, struck
   through, and can be restored: restoring a line in full already exists
   (**Keep / restore**), and restoring only the removed words is the same edit in
   reverse.
2. **Only where the timing can be trusted.** A line whose word timing is missing or
   was marked unreliable by the transcription does not offer word removal; the
   creator uses line ends there. The app says why.
3. **It is an ordinary Creator Cut edit.** One undoable operation with its own
   kind, forking a Creator Cut on first use, clearing the preview and approval,
   recorded with the same evidence as other edits. The AI never removes words by
   this path.
4. **Editing without the AI.** A creator who does not want a rough cut can start
   from the whole recording: **Start without AI** creates, locally and without any
   request, a baseline cut that keeps everything in the confirmed clips. It is
   stored like an AI baseline so that every existing rule about baselines, Creator
   Cuts, undo, preview and export applies unchanged, and it is labelled "Full
   recording" so nobody mistakes it for an AI result. Generating an AI Rough Cut
   later adds a new baseline beside it; nothing is merged.

## What this does not do

- No reordering, no splitting or merging of lines, no retiming.
- No word removal on lines without trustworthy word timing.
- No automatic filler-word removal (ADR-111).

## Consequences

- `CONTEXT.md`'s statement that words are not editing objects is narrowed: words
  can be removed by the creator, one run at a time, inside a line.
- A cut can now contain many short pieces inside one line, which makes more joins;
  the join navigation and the score command's join count already show this.
- A project can have a transcript and cuts while having sent no text to OpenAI.

## Verification

- Core tests: removing a run of words keeps the rest of the line, makes the
  expected source ranges (first word's start to next kept word's start), undoes
  and redoes exactly, and can be restored; a line with unreliable timing refuses;
  removing the first or the last words equals moving the line's start or end.
- Core tests: a full-recording baseline is created without a request, has the
  plan and duration of the whole confirmed sequence, can be edited into a Creator
  Cut, previewed, approved and exported, and stays beside a later AI Rough Cut.
- Mac: which control is enabled, and its wording, are pure functions with tests;
  the word-selection sheet itself is not exercised by a test.
