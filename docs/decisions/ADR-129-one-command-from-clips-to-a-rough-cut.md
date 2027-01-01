# ADR-129: One command from clips to a rough cut

**Status:** Accepted, 2026-12-31. Written while the author asked for the roadmap to
be worked through unattended; the author has not read it yet and may change it.
Builds on ADR-124.

## Context

From a new project to a rough cut the creator clicks four buttons in the project
window, in a fixed order: **Check & confirm sequence**, **Transcribe with
Doubao…**, **Generate rough cut…**, **Review results…**. Two of them ask a
question first, and the creator has to come back after the transcription to
start the next step. Nothing in the window says which button is next. The roadmap
(Track U) asks that a stranger can add clips and get a rough cut without help.

## Decision

1. **One command does the remaining steps.** **Transcribe and cut…** in the project
   window confirms the clip order as shown, transcribes, requests the AI Rough Cut
   and opens the review window. It is a convenience over the separate buttons: it
   calls the same functions in the same order and adds no pipeline of its own. The
   separate buttons stay.
2. **It does only what is still to do.** A clip order that is already confirmed is
   not confirmed again. A saved transcript for the confirmed order is not made
   again, because sending the audio twice would be a second charge for the same
   result. The rough-cut request is always made.
3. **It asks once, before anything is confirmed or sent.** The question says that
   the audio of the clips is sent for transcription and then the transcript text
   for the rough cut. It carries the whole text of the rough-cut question of
   ADR-124 (what is sent, what the last request cost, whether anything changed
   since the newest AI Rough Cut), so nothing that question says is lost. The
   rough-cut question is not asked a second time for this run. Every other rule of
   ADR-124 stands.
4. **It needs what the separate buttons need.** The agreement to cloud processing
   and both keys are checked when the command is chosen, by the checks the separate
   buttons use, and the app says what is missing in the same words. One agreement
   is captured for the whole run, so the run stops if the agreement changes.
5. **The first failure stops the run.** The error is the failing step's own error
   under that step's own diagnostic code. What the finished steps saved stays
   saved, and the separate buttons continue from there. A run is also refused when
   the clip list is no longer the one the question was asked about.

## What this does not do

- It does not skip the media compatibility check, the readiness check or any
  consent.
- It does not transcribe again when a transcript is saved, and it does not approve
  or export anything.
- It does not start when no clip is in use.

## Consequences

- A first-time creator needs two clicks after adding clips: the command and its
  one question.
- The command's question is longer than either separate question, because it says
  what both say.
- A run costs what the separate steps cost; the command adds no request.

## Verification

- Mac tests over fake transcription and rough-cut clients, with an HTTP recorder
  that must stay empty: the steps run in order; a failed confirmation, a failed
  transcription and a failed rough-cut request each stop the run at that step and
  the separate command continues; a stale clip order and a changed agreement are
  refused; from the project window, the command asks one question, opens the
  review window, and says what is missing without a key or an agreement.
- Which steps are still to do, when the command is enabled, its tooltip, its
  question and its status lines are pure functions with tests.
- The alert itself is not exercised by a test, and no test reaches a real
  provider.
