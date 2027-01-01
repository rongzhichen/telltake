# Editing a cut

How the Creator Cut, undo and redo, line ends, removing words, starting without
AI, pause shortening, speed, text corrections and returning to earlier clips
behave, and which store calls sit behind them. Button names are the
ones in the 1.0.1 review window; the user-facing walkthrough is
[the review window guide](../guide/review-window.md).

## Keeping and removing lines and gaps

In the review window, choose a cut in the cut picker: the **AI Rough Cut** or a
**Creator Cut**. Editing is available once an AI Rough Cut exists (in the source
after 1.0.1, also once a full recording exists: see
[Starting without AI](#starting-without-ai)). Select a line
and choose **Remove line** or **Keep / restore**; select a no-speech row and choose
**Remove gap** or **Keep / restore**. A removed row stays visible, dimmed, with an
inline **Restore**, and its source can still be played.

The first actual change to an AI baseline creates a Creator Cut automatically, and
the window selects it for later edits. The AI baseline and the original media are
never changed. Selecting the AI baseline again and editing it starts a separate
Creator Cut; the earlier one keeps its history. A keep or remove that changes
nothing does not create a cut or record an operation.

Remove subtracts the exact ranges of the line, leaving what surrounds it. Keep
puts the complete line back into the plan in source order. A removal that overlaps
another line or an explicit no-speech span is rejected. Whole-row commands do not
trim, reorder or delete anything.

**Store calls.** The desktop loads `editingReview(at:)`, which returns the
transcript rows, the cut snapshots and the current Creator pointer in one SQLite
read transaction. An edit is `setUtteranceIncluded(...)` for a line or
`setNonSpeechContextIncluded(...)` for a no-speech row. Each call passes the
displayed revision, the current Creator pointer and the open edit session; a stale
revision or pointer fails without writing. All synchronous store work runs through
`ProjectStoreIO`, as `DesktopProjectService` does, and the service checks that the
source clips are still available before it commits.

Every actual edit writes, in one transaction: the resolved plan, the revision, the
duration and plan hash, the cleared approval, the current Creator pointer and an
append-only `edit_operation` row holding the before and after ranges. See
[ADR-081](../decisions/ADR-081-creator-utterance-edits.md) and, for no-speech
rows, [ADR-085](../decisions/ADR-085-manual-section-context-edits.md).

## Gaps enclosed by removed speech

A no-speech row that sits between two fully removed lines is removed by default,
with a warning that it may contain footage worth keeping and a restore. The rule
runs when the AI Rough Cut is applied and again when a line is removed by hand.
**Remove enclosed gaps** (in the More menu) applies it to a saved cut without a
new cloud request (`removeEnclosedGaps`). A gap the creator restored stays
restored during unrelated edits. See
[ADR-109](../decisions/ADR-109-enclosed-gap-default-removal.md).

## Shortening a pause

Select a kept no-speech row and choose **Shorten pause…** (More menu). The row is
shortened from the middle and keeps 0.6 seconds by default, split across its two
ends. It is one row at a time and never automatic; Keep / restore and Undo bring
the full row back (`shortenNonSpeechContext`). **Previous join** and **Next join**
play from just before each place where the cut jumps. See
[ADR-108](../decisions/ADR-108-manual-pause-shortening.md).

## Undo and redo

**Undo** (Command-Z) and **Redo** (Shift-Command-Z) work while a Creator Cut is
shown. Undo survives closing and reopening the project; redo does not. A new edit
after an undo clears that cut's redo path. An edit or reversal from another
session also invalidates the earlier session's redo path.

The window calls `beginEditSession(at:)` when it opens and `endEditSession` when
it closes, and passes the session ID to every edit, to `editHistory`, `undoEdit`
and `redoEdit`. A session ID is never saved and reused. Every Creator edit
requires an open session; there is no sessionless edit in the app.

Undo and redo append new operations linked through `inverse_of_operation_id` and
advance the plan revision. They restore the exact saved ranges, speed, sound options,
duration and hash, clear the approval and update the Creator pointer in one transaction. Undoing the
first edit keeps the Creator Cut but restores its parent's plan. AI baselines are
untouched. Inconsistent history, a stale revision, a missing clip or a closed
session fail without a partial edit. See
[ADR-082](../decisions/ADR-082-persistent-edit-reversal.md).

## Line ends

Select a kept line and choose **Adjust line ends…**. Enter the start (in the
line's first source range) and the end (in its last range) in seconds of the
source clip; the dialog opens with the current values. The values snap to real
video frame boundaries. **Restore line ends** puts both original ends back. Every
range must stay non-empty, the inside of the line is untouched, and a removed line
must be kept first.

`ProjectBoundaryCoordinator.adjust` reads a consistent snapshot, asks an
`UtteranceBoundaryClient` to validate and snap the ranges, and commits through the
same Creator transaction after rechecking revisions and clip locations. The
desktop uses `AVFoundationBoundaryClient`, which checks the clip's fingerprint,
frame timing and decoded audio, so it can take a while on a long clip. See
[ADR-086](../decisions/ADR-086-conservative-boundary-adjustments.md).

## Removing words inside a line

This is in Telltake 1.1.0 ([ADR-126](../decisions/ADR-126-cutting-by-hand.md)).
Select a kept line and choose **Remove words…**. The dialog shows the line's words
as buttons. Click one word to pick it, and another to pick every word between
them: the words of one edit are always next to each other. **Remove words** takes
the picked words out of the cut; **Restore words** brings picked removed words
back. In the transcript the removed words stay in the line, struck through.

**What is removed.** The removed stretch runs from the start of the first picked
word to the start of the next word the cut keeps, so the pause after the removed
words goes with them. Three details follow from that rule:

- If no kept word follows, the stretch runs to the line's end. If no kept word
  comes before, it starts at the line's start. So removing the first words of a
  line is the same edit as moving the line's start to the next word, and removing
  the last words is the same as moving the line's end to the first removed word.
  The tests compare the plan hashes of both ways.
- If the words directly before the run are already removed, the stretch reaches
  back over them, so two removals side by side never leave a sliver between them.
- Both edges are put on real video frames by the check **Adjust line ends** uses
  (`UtteranceBoundaryClient`). A removal snaps the edges of what stays: the end of
  the kept part before the stretch and the start of the kept part after it.

**Restoring.** Restoring is the same edit in reverse: the stretch from the first
restored word's start (the line's start for the first word) to the next word's
start (or the line's end) is put back. It is snapped as a range of its own, which
takes the wider choice when a time is exactly halfway between two frames, so a
restore always covers what the removal took. **Keep / restore** still brings back
the whole line at once.

**Which words a cut keeps.** This is never saved. It is worked out from the saved
words and the cut's ranges by the rule captions use: a word is in the cut when its
midpoint is inside a kept range (`LineWords.isKept`). Captions therefore follow a
word removal with no extra step: the removed words leave the caption, and a removal
in the middle of a line splits its caption at the join.

**Only with usable word timing.** `LineWords.segments` is the one definition of
usable word timing, shared with captions: every word has a time inside the line,
the times are in order, and the words joined together are the text of the line as
it is shown now (punctuation aside). A line that fails this has no **Remove
words…**; the button's tooltip says why and points to **Adjust line ends** and
**Remove line**. Correcting a word of a line makes its timing unusable, because
the saved words no longer spell the line; correcting punctuation does not.

**Refusals.** The store refuses, without writing, a line with no usable timing
(`WordEditError.timingUnusable`), a run that is not inside the line's words
(`invalidRun`), a line of which the cut keeps no word (`lineNotKept`: use **Keep /
restore** first) and a removal that would leave no word of the line
(`noWordsLeft`: that is **Remove line**). A stretch shorter than one video frame
is refused by the frame check. A pick that changes nothing is not an edit. The
wording is in `ErrorPresentation.wordEdit`.

**Store calls.** `ProjectWordCoordinator.setWordsIncluded` works like
`ProjectBoundaryCoordinator.adjust`: it reads a consistent snapshot
(`prepareWordRun`), has the stretch snapped outside the database, and commits in
one transaction (`applyWordRun`) after rechecking the revision, the pointers and
that the line and its ranges are unchanged. It is an ordinary Creator Cut edit: it
makes a Creator Cut on the first change to a baseline, clears the preview and the
approval, writes one `edit_operation` row of kind `remove_words` or
`restore_words` with the same evidence as other edits, and undoes and redoes
exactly. The AI has no path to it. **Adjust line ends** still refuses a line with
a removal in its middle, as it did for lines the AI Rough Cut kept in part.

Tests: `WordRunEditTests` (the ranges, undo and redo, restore, line starts and
ends, frame snapping, refusals, timing rules and captions),
`CuttingByHandTests` in the Mac tests (the picking rule, the two buttons, the
sentences and the struck-through ranges), and
`fullRecordingWordRemovalExportRoundTrip` (a word removed on the frames of a real
clip, then previewed, approved and exported). The dialog is a modal alert and is
not opened by a test.

## Starting without AI

This is in Telltake 1.1.0 ([ADR-126](../decisions/ADR-126-cutting-by-hand.md)).
A project with a finished transcript of its confirmed clips and no cut yet offers
**Start without AI**, in the project window and in the review window. It makes a
cut that keeps everything in the clips in use, on the Mac. Nothing is sent
anywhere, no key or consent is read, and nothing is charged. The cut picker calls
it **Full recording**.

The full recording is a baseline like an AI Rough Cut: it is sealed and never
changes, the first edit makes a Creator Cut from it, and undo, preview, approval
and export work as for any cut. It is not an AI result, and the app never says it
is: the project window says "Full recording ready", the review window says nothing
is removed yet, and a Creator Cut made from it is labelled "From the full
recording" when it is shown beside the cuts of an AI Rough Cut.

**Generate rough cut…** stays available. An AI Rough Cut generated later is added
beside the full recording and becomes the baseline in use. Nothing is merged: the
full recording and the newest Creator Cut made from it stay in the cut picker, and
their edits stay with them. The AI Rough Cut is the baseline in use whenever one
exists for the clips and the transcript, whichever was made first.

**Store calls.** `startWithoutAI(at:)` needs a confirmed sequence and a finished
transcript, and writes the baseline in one transaction
([how it is stored](data-model.md#the-full-recording)). Calling it again for the
same clips and transcript returns the cut that exists. `currentBaselineIsFullRecording`
tells the app which kind of baseline is in use. The app enables the control only
while the project has no baseline (`StartWithoutAI.isEnabled`).

**What does not count it as AI.** The cost question before a rough cut, the usage
report and `roughCutReview` read only the record of a rough-cut request, which a
full recording does not have. `aiCut(at:id:)` refuses it. Restore Earlier Clips
and the clip-change warning name "the full-recording cut". The score command
(`HandEditScoreReport`) names the rows "Full recording" and "Creator Cut from the
full recording"; its AI Rough Cut reports select cuts by the stored name "AI Rough
Cut" and so leave it out.

Tests: `FullRecordingTests` (made with no request, the plan and duration of the
whole sequence, edited, approved and exported, beside a later and an earlier AI
Rough Cut, returning to earlier clips), `startWithoutAITouchesNoClient` (the app's
service reaches no transcription client, no rough-cut client and no consent
check), `CuttingByHandTests` (enablement and wording) and
`handEditScoreReportNamesTheFullRecording`.

## Speed

This is in Telltake 1.1.0. The controls are **Speed** under the cut picker, and
**Fast-forward gap** and **Fast-forward gaps…** in the More menu
([the review window guide](../guide/review-window.md#speed)). A cut has two speeds,
and both are part of the cut
([ADR-123](../decisions/ADR-123-playback-speed.md)):

- an **overall speed** for the whole cut: 1×, 1.1×, 1.2×, 1.25×, 1.5×, 1.75× or 2×;
- a **fast-forward** on a no-speech row: 2×, 4×, 8× or 16×. A line with speech is
  never fast-forwarded on its own.

Speeds are whole numbers in thousandths: 1000 is 1× and 1200 is 1.2×
(`CutSpeed` in `Sources/EasycutCore/CutSpeed.swift`). A piece of kept footage plays
at its fast-forward (or 1×) times the overall speed, so a 4× gap in a 1.2× cut
plays at 4.8×.

**Speed is a layer over the kept ranges.** It never changes which footage the cut
keeps. A fast-forward is saved as a span: the row's whole source range (clip, start,
end) and its speed. The span applies to whatever part of that range the cut keeps:

- Removing a fast-forwarded gap leaves the span saved. Restoring the gap later
  brings it back at its speed.
- Shortening a fast-forwarded pause keeps the span. The two ends that remain play
  at its speed.
- Keeping or removing a line, changing line ends and **Remove enclosed gaps** do not
  touch the speed.
- Spans of one cut never overlap, and a span is never set on a row that overlaps a
  line or another explicit no-speech span.
- A new Creator Cut starts with its parent's speed. The parent is an AI cut, and
  the AI Rough Cut never sets speed, so that is always 1× with no spans.

**Pieces and duration.** For playing, each kept range is split into pieces at the
edges of the spans that cover part of it (`CutTimeline`, from
`EditingCutSnapshot.timeline`). A piece has a source range, an effective speed and a
place in output time. It plays for its source length × 1000 ÷ its speed, rounded to
the nearest microsecond; a half rounds up, and a piece is never shorter than one
microsecond. The cut's duration is the sum of its pieces, so it is the played
duration, and so are the preview clock, the join positions, the transcript
highlight and the speech and no-speech lengths. `CutTimeline` maps between source
time and output time in both directions; [captions](preview-and-export.md#captions)
use the same mapping. A cut
with no speed has one piece per kept range and exactly the values it had before
speed existed.

**Plan hash.** A cut with no speed keeps the version-1 hash, so every earlier cut
and approval is unaffected. A cut with any speed, including a span on footage it
currently removes, uses a version-2 hash that also covers the overall speed and
every span (`CutPlanIdentity`). Changing speed therefore clears the preview and the
approval, like any edit. A cut with music or voice levelling uses a version-3 hash
(see [Music and voice levelling](#music-and-voice-levelling)).

**Store calls.** Each is one Creator edit with the same rules as the others: the
displayed revision, the current Creator pointer and an open edit session are
required; the first edit of an AI cut makes a Creator Cut; one `edit_operation` is
appended; a call that changes nothing writes nothing.

- `setCutSpeed(...)` sets the overall speed (operation `set_speed`).
- `setNonSpeechFastForward(...)` sets the fast-forward of one no-speech row, by the
  same row ID the other no-speech commands use, or clears it when the speed is nil
  (`set_fast_forward`, `clear_fast_forward`). Setting needs a row the cut keeps at
  least part of; clearing works on a removed row too.
- `fastForwardGaps(...)` is the batch action **Fast-forward gaps…**: it sets one
  speed on every no-speech row of which the cut keeps at least a chosen length of
  source footage. A removed row is left alone, a shortened row is measured by what
  remains of it, a row that already has a fast-forward gets the new speed, and a row
  that overlaps speech is skipped. It is one operation (`fast_forward_gaps`) and one
  Undo takes all of it back.

A speed the app does not offer is refused with `CutSpeedError.notOffered` before
anything is read.

**Undo and redo.** The before and after evidence of every edit records the speed
when the cut has one. Undo restores the speed that the earlier state had, not the
current one: after "set 1.2×, remove a line", the first Undo brings the line back at
1.2× and the second returns the cut to 1×. Evidence written before speed existed
has no speed section, which means no speed.

**Preview and export.** `cutPreview(...)` returns the pieces as its segments, each
with its effective speed (`CutPreviewSegment.speedThousandths`), its output length
and whether it keeps its sound (up to 2×). `requestExport(...)` captures the overall
speed and the spans beside the ranges, and the captured plan is checked against the
same hash, so later speed edits do not change a requested export. How the player and
the renderer assemble the pieces, and the limits of stretched sound, are in
[preview and export](preview-and-export.md#speed-in-the-preview-and-the-export).

**In the app.** `DesktopProjectService` has one call per store call (`setCutSpeed`,
`setFastForward`, `fastForwardGaps`). The window sends each through the same edit
path as every other edit, so the preview and the approval are cleared, Undo works,
and the controls wait while an edit is being saved. Which controls are enabled is
decided by `ReviewButtonState`: speed and the batch need an edit session and a cut
whose clips are all present; the single-row control also needs a selected no-speech
row that the cut keeps at least part of. The labels, the row text and the sentence
of the batch dialog come from `SpeedPresentation`. Its estimate of the batch follows
the store's rule from the loaded rows; the store has the last word, and the status
line reports what it did.

Tests: `CutSpeedTests` (the arithmetic, the mapping and the hash),
`CutSpeedEditingTests` (the commands, undo, the migration and the export capture),
`SpeedPresentationTests` and `ReviewButtonStateTests` (the app's rules and wording,
and the service calls against a real project), and
`reviewWindowSpeedControlsSaveEdits` (the window's Speed and Fast-forward gap
controls saving edits, without a screen). The **Fast-forward gaps…** dialog is a
modal alert and is not opened by a test; its fields and sentence are.

## Music and voice levelling

This is in Telltake 1.1.0
([ADR-127](../decisions/ADR-127-music-and-loudness.md)). A cut has two sound
options, and both are part of the cut:

- **music**: one music file of the creator's own, and one level for it in whole
  decibels from -24 to +12 (0 by default);
- **voice levelling**: on or off.

What they do to the sound, every number of the ducking and how loudness is measured
are in [preview and export](preview-and-export.md#music-and-loudness).

**A layer, like speed.** The sound options never change which footage the cut keeps
or how long it plays. Keeping or removing a line, line ends, pauses, removed words
and speed do not touch them, and they do not touch those. A new Creator Cut starts
with its parent's options. The parent is an AI cut, and the AI Rough Cut never has
sound options (the database refuses them on one), so that is always none.

**The music file.** The project keeps the file's name, its SHA-256 fingerprint, its
size and its length, and where it was last found. It never copies the file. The
creator is responsible for the right to use it. A file with the same fingerprint is
the same track whatever it is called. `AVFoundationMusicInspector.inspect` reads a
chosen file and refuses one that is not a regular local file with sound in it.

**Plan hash.** A cut with neither option keeps exactly the hash it had: version 1
without speed, version 2 with speed. A cut with either option uses a version-3 hash
(`CutPlanIdentity`) that covers the ranges, the speed, whether levelling is on, the
music's track ID, fingerprint and length, the music level, and the version of the
mixing rules (`CutSound.rulesVersion`, now 1). Changing a sound option therefore
clears the preview and the approval, like any edit. Where the music file is on disk
is not in the hash, so finding a moved file again changes nothing about the cut. A
later build that changes a ducking number must raise the rules version, which makes
every approval of a cut with sound stale instead of exporting a mix nobody heard.

**Store calls.** Each is one Creator edit with the same rules as the others: the
displayed revision, the current Creator pointer and an open edit session are
required; the first edit of an AI cut makes a Creator Cut; one `edit_operation` is
appended; a call that changes nothing writes nothing.

- `setCutMusic(...)` gives the cut its music or replaces it (operation `set_music`).
  Replacing the music keeps the level.
- `removeCutMusic(...)` takes the music off the cut, and its level with it
  (`remove_music`). The project still knows the track.
- `setCutMusicLevel(...)` sets the level (`set_music_level`). A level outside -24 to
  +12 is refused with `CutSoundError.levelNotOffered` before anything is read, and a
  cut without music with `CutSoundError.noMusic`.
- `setVoiceLevelling(...)` turns levelling on or off (`set_voice_levelling`).

Music and levelling need clips with sound; without it both are refused with
`CutSoundError.clipsHaveNoSound`.

**Undo and redo.** The before and after evidence of every edit records the sound
options when the cut has any. Undo restores the options the earlier state had: after
"set music, set the level to -6, remove the music", three Undos bring back the music
at -6, then the music at 0, then no music. Evidence written before these options
existed has no sound section, which means none.

**A missing music file** behaves like a missing clip. `markMusicMissing` records it,
and the measuring and the export do so when they find the file gone or replaced. The
cut then is not ready (`CutPreviewSnapshot.musicUnavailable`): it cannot be
previewed in full, approved or exported until `relinkMusic` is given the same file
again (same fingerprint) or the music is removed. Neither recording is an edit of
the cut: no hash, revision or history changes.

**In the app.** `DesktopProjectService` has one call per store call (`setCutMusic`,
`removeCutMusic`, `setCutMusicLevel`, `setVoiceLevelling`), plus `findMusic` for
`relinkMusic` and `prepareSoundMix` for the preview. `setCutMusic` and `findMusic`
inspect the chosen file first. The review window has three controls in a row under
**Speed** and **Captions**: the music control, **Music level** and **Level voice**
([guide](../guide/review-window.md#music-and-voice-levelling)). The window sends each
of the four edits through the same edit path as every other edit, so the preview and
the approval are cleared, Undo works, and the controls wait while an edit is being
saved. **Find music…** is not an edit: it records the file's place, the window reads
its cuts again, and there is nothing to undo. Which controls are enabled is decided
by `ReviewButtonState`: the edits need what speed needs (an edit session and a cut
whose clips are all present); choosing music and turning levelling on also need
clips with sound; the level and **Remove music** need a cut with music and stay
enabled while its file is missing; **Find music…** needs only a cut whose music file
is missing. The titles, the level choices, the status lines and the sentence about
the right to use the music come from `SoundPresentation`, and the wording of every
`CutSoundError` from `ErrorPresentation`.

**Loudness readings** are saved with the project, not with a cut
(`pendingSoundMeasurements`, `saveClipLoudness`, `saveMusicLoudness`, `soundMix`),
and `ProjectSoundCoordinator.prepareMix` is the one call that measures what is
missing and returns the mix. `requestExport(...)` captures the sound options beside
the ranges and the speed (`export_sound`), so later sound edits do not change a
requested export.

Tests: `CutSoundEditingTests` (9 tests): the pinned hash of a cut without sound
options and what the version-3 hash covers; every music command with exact undo and
redo; levelling together with music, speed and range edits; the refusals; the saved
readings and what makes one stale; a missing file refusing approval and export until
it is found again; measuring only what is missing, cancelling and continuing; the
export coordinator measuring before it renders; and a project saved at schema 9
that migrates, keeps every hash and history, and can then have sound options. The
app's side is covered by `SoundControlsTests`, `soundControlsFollowTheCutItsClipsAndItsMusicFile`
in `ReviewButtonStateTests` and `soundErrorsSayWhatToDoNext` in
`ErrorPresentationTests`; see [preview and export](preview-and-export.md#tests).

## Text corrections

Select a line and choose **Correct text…**. The dialog shows the recognized text
and saves exactly what is typed, including mixed Mandarin and English. A corrected
line carries a badge and shows the original text in its tooltip. **Revert text**
restores the recognized text and keeps every earlier correction on record. No-speech
rows cannot be edited.

A correction changes the displayed and searchable text only. It does not change
timing, word alignment, cuts or approvals, does not create a Creator Cut, and does
not start analysis. It is separate from cut Undo and Redo.

Clients call `saveTranscriptCorrection` with the displayed transcript ID, the
current correction revision and the line's ID; nil text reverts. Each actual change
writes a sealed complete snapshot and moves the display pointer in one
transaction. After a stale-revision error, refresh; never overwrite a newer
correction. To have a correction affect the cut, choose **Generate rough cut…**
again, which sends the corrected text ([how the Rough Cut works](rough-cut.md)).
See [ADR-087](../decisions/ADR-087-sealed-transcript-corrections.md).

## Returning to earlier clips

This is in Telltake 1.1.0. Adding, leaving out or reordering a clip makes a
new sequence revision, and the project stops pointing at the transcript and cuts
made for the old one. Those rows are never deleted. **File ▸ Restore Earlier
Clips…** in the project window (also **Restore earlier clips…** under the clip
list) lists every earlier confirmed sequence that has a finished transcript, with
its revision number, the number of clips in use, when it was confirmed, and
whether it has an AI Rough Cut and edits. Choosing one and confirming points the
project back at that sequence and at the work made for it. Nothing is transcribed,
analysed, copied or deleted, and the sequence itself is not changed.

A draft, and a sequence that was never transcribed, are not listed. Clips saved by
a transcription that did not finish cannot be returned to. The clips in use before
the return stay in the list if they have a finished transcript. The control is
disabled while the project window is working. A running export or rough-cut
request must be stopped first, and the review window is closed, because both
belong to the clips that are being left.

**Store calls.** `returnableSequences(at:)` reads the list, newest first.
`returnToSequence(at:revisionID:expectedCurrentRevision:)` writes the project's
pointers in one transaction. It derives them from the saved rows, so it also works
for a project whose clips were changed before this existed:

- transcript: the sealed transcript with the highest version number for that
  sequence;
- text corrections: that transcript's correction revision with the highest
  number, or none;
- AI Rough Cut: the cut of the newest finished request for that sequence and
  transcript, by the same rule that makes a finished request current
  (`newestFinishedAICut`, shared with `activateAICut`), or none;
- Story Cut, only in a project from a build before 2026-09-21: the newest Story
  cut made from that AI cut, or none;
- Creator Cut: the most recently changed Creator Cut made from that AI cut or from
  that Story cut, or none. A Creator Cut made from an earlier request's cut is not
  selected; it stays in the cut picker as an earlier cut.

A request made against a sequence that is no longer current fails without writing.
If the sequence being left is still a draft it is marked superseded, as when a
newer revision replaces it. `DesktopProjectService.returnToSequence` then checks
the clip files as on any open. See
[ADR-122](../decisions/ADR-122-return-to-earlier-clips.md).

## What was removed

Version 1.0.1 also has take-group controls, Story sections (**Remove section**,
**Restore section**) and **Adjust AI cut edges…**. They only ever acted on data from
the take analysis and the retake experiment, which the app stopped producing on
2026-09-21, and were removed from the source by
[ADR-121](../decisions/ADR-121-retire-take-analysis-and-story-cut.md). A project
that contains such data still opens; its old edits can still be undone, and undo
restores the saved ranges. See [the removed analysis](../history/legacy-analysis.md).
