# Preview, approval and export

## Full-cut preview

Choose a cut in the review window and press the play button under the player
(**Play cut**; it becomes **Pause** and **Resume**). Playback assembles the saved
ordered segments of that cut from the original clips. It does not work out a plan
from the transcript rows.

Clips load in the background and the composition is built on a separate media
queue, so the window stays responsive; **Cancel loading** stops the preparation.
The prepared preview is kept while the exact cut is unchanged, so pausing,
seeking and reaching the end do not rebuild it. Any edit, undo, redo or relink
makes it stale.

Controls: a seek slider, back and forward ten seconds, **Previous join** and
**Next join**, **Restart from beginning** (More menu) and the elapsed and total
time. With **Follow preview** on, the transcript scrolls to the line being played
without changing the selection.

## Speed in the preview and the export

This is in Telltake 1.1.0
([ADR-123](../decisions/ADR-123-playback-speed.md); the model is in
[editing a cut](editing.md#speed)). A cut with speed is handed to the player and the
renderer as *pieces*: each has a stretch of source footage, an effective speed and
an output length in whole microseconds.

**One assembly.** `AVFoundationCutPreview.prepare` builds the composition that both
the preview and the export read. It puts each piece at its own output start (the
running sum of the output lengths, from `[CutPreviewSegment].outputStartsUS`) and,
when the piece's speed is not 1×, scales it to its output length with
`scaleTimeRange`. No piece is placed at the previous piece's scaled end, so rounding
cannot add up, and the composition must end exactly on the cut's played duration or
nothing is prepared. A cut without speed is assembled exactly as before.

**Time.** The player still runs at rate 1 over that composition, so its clock is
played time. The seek slider, the elapsed and total time, the join positions
(`CutJoinReview.positions(in:speed:)`), the transcript highlight
(`CutTimeline.sourcePosition(atOutputUS:)`) and the speech and no-speech totals all
use played time. "Watched the whole cut" keeps its meaning: every part of the played
duration was shown at the player's normal rate.

**Sound.** A piece keeps its sound up to and including 2× effective speed, at its
original pitch. A piece faster than 2× is silent. The preview and the export get
there in two ways, with the same timing and the same content
([ADR-123](../decisions/ADR-123-playback-speed.md), decision 6 as amended).

*In the preview* AVFoundation does it. The player item uses the spectral algorithm
(`AVFoundationCutPreview.pitchAlgorithm`), which covers every such speed. The sound
of a piece faster than 2× is left out of the composition's audio track, and the next
piece with sound is placed at its own start, which leaves an empty stretch of exactly
that piece's length. A cut in which no piece keeps its sound has no audio track in
the composition at all.

*In the export* the renderer makes the sound itself. Read through an asset reader,
the stretched sound of the composition had short silent stretches (60 to 190 ms, in
most reads) and its length varied between reads, with both pitch algorithms and
never at 1×. So for a cut with speed the renderer does not read that track:

1. `AVFoundationCutPreview.prepare(..., withKeptSound: true)` also builds a second
   composition, sound only: the source range of every piece that keeps its sound,
   back to back at 1×. Reading sound at 1× never dropped anything. Where the source
   has no sound (an empty edge), the reader's output is filled with silence.
2. `SpeedSoundLayout.runs` turns the pieces into runs of audio frames. Every boundary
   comes from microseconds: an output boundary is the piece's output start times the
   sample rate, and an input boundary is the kept sound before it times the sample
   rate, each rounded to the nearest frame. No boundary is a sum of rounded lengths,
   so the sound ends on exactly the frame of the cut's duration. Pieces that follow
   each other in the same clip without a gap, at the same speed, are one run, so
   continuous speech is not restarted at a line boundary.
3. `SpeedSound` writes each run: zeros for a run above 2×; the source's 16-bit
   samples, untouched, for a run at exactly 1×; and `AudioTimeStretcher` for
   anything in between.

`AudioTimeStretcher` is WSOLA (waveform similarity overlap-add) in plain Swift with
Accelerate, with no AVFoundation in it. It builds the output in steps of 10 ms. Where
a step should read the input is fixed by the two lengths alone, so it cannot drift.
If the input that follows the previous step is within 7 ms of that place, the step
continues from there and the samples are copied. Otherwise it looks within 7 ms for
the stretch most like what would have come next (normalized cross-correlation of the
mono mix, first on every fourth frame, then 3 frames either side) and cross-fades
into it over the 10 ms. One position serves all channels. It is fed in chunks and
keeps under half a second of input, and it ran at more than 2,000 times real time on
15 minutes of stereo sound. The same input always gives the same output, so two
exports of one cut have the same sound.

**Known limit of the stretcher.** A faster speed has to leave sound out, and WSOLA
leaves it out in slices of up to 14 ms where the sound around is alike. The reach of
7 ms is long enough to hold one period of any voice above about 71 Hz and short
enough to keep consonants: in `shortBurstsSurvive`, 20 ms noise bursts over a steady
voice all survive at 1.2×, and one in nine is lost at 2× (with a reach of 15 ms a
third were lost at 1.2× and four in five at 2×). A short click or consonant can
still come out weaker at 2×. The preview's stretched sound is made by a different method, so its
texture can differ slightly from the export's. Measured through an audio tap during
19 muted playbacks of a 13 second speech cut at 1.1× to 2×, the preview's sound had
none of the silent stretches the reader produced.

**Frames.** Speed retimes frames and drops none, so a fast-forwarded stretch has a
higher frame rate in the file: a 30 fps clip at 4× is written at 120 fps there. The
reader returns the frames of a scaled piece with nanosecond times and no length, and
the writer would give each the length of the frame before it, which is wrong where
the speed changes and at the end of the cut. For a cut with speed the renderer
therefore writes each frame with whole-microsecond times: it lasts until the next
frame, and the last one lasts until the end of the plan. The finished file is then
checked as always: its duration must equal the plan's played duration to the
microsecond, and its dimensions, audio format and colour must match the source. The
HDR path is unchanged.

If a clip the cut needs is missing, the window names it and the preview is
disabled until it is relinked. Missing clips the cut does not use do not block it.

## What counts as watched

The preview keeps track of which parts of the cut were actually played at normal
speed. Seeking is allowed and keeps what was already watched, but skipped time is
not credited and replaying a part does not count twice. The preview is complete
only when the watched parts cover the whole cut
(`CutPreviewCoverage` in `Sources/EasycutCore/CutPreview.swift`). A player failure
or a jump the tracker cannot explain invalidates that preview session. The player's
own "time jumped" notification is not proof of a jump: it is also posted when
playback starts and can arrive late, so the tracker checks whether the position
really moved more than continuous playback allows (in 1.0.1 a late notification
could fail a preview just after it started).

A completed preview is saved against the cut's plan hash and survives reopening.

## Approval

**Approve this cut** is a separate, explicit action. In 1.0.1 it is available only
after a completed preview and a fresh check of the clips. It works on an unchanged
AI baseline without modifying it. Any Creator edit, including undo and redo, clears
the preview and the approval for that cut; an old approval cannot be reused for a
later revision even if the ranges come back to the same hash. See
[ADR-089](../decisions/ADR-089-plan-preview-and-approval.md).

Export requires approval.

In Telltake 1.1.0 approval no longer needs a completed preview
([ADR-128](../decisions/ADR-128-approval-without-a-full-viewing.md), which amends
ADR-089). Everything else above stands.

- **The store.** `ProjectPackageStore.approveCut` approves any cut that can be
  previewed: the plan is not empty, every clip it uses passes the fresh check
  (see [when a clip file is read in full](#when-a-clip-file-is-read-in-full)), and
  the revision and plan hash are the ones the window shows. It writes the approved
  hash and its time and never the previewed hash. An empty cut fails with
  `emptyPlan` and a missing clip with `sourceUnavailable`.
- **Watched or not is still a saved fact.** The coverage tracker is unchanged and
  still saves the plan hash when every part has played.
  `CutPreviewSnapshot.watchedInFull` is true when that saved hash is the cut's
  plan hash. The export request copies it into `export_record.watched_in_full`
  (migration 11), and `LocalExportRecord.watchedInFull` reads it back.
- **The window asks when the cut was not watched.** `ReviewButtonState` enables
  **Approve this cut** for a previewable cut that is not approved yet, and its
  `approveAsksFirst` is true when the cut was not watched in full. The window then
  pauses the preview and asks once. `ApprovalPresentation.question` builds the
  text from the time the open preview has covered, cut down to whole seconds, for
  example "You have watched 3:10 of 14:52." **Approve anyway** approves; **Keep
  watching** changes nothing and resumes the preview if it was playing. A cut
  watched in full is approved without a question.
- **The text under "Review the full cut"** comes from `ApprovalPresentation.hint`.
  It says that watching is recommended and not required, and after the approval
  whether it followed a full viewing.

The question and the enabling rule are pure functions with tests
(`ApprovalPresentationTests`, `ReviewButtonStateTests`). The alert itself is not
run by a test.

## Export

**Export MP4…** asks for a new file outside the project package. An existing
file, an original clip's path or a destination inside the package is rejected.
The clips the cut needs must still be available.

The request saves the approved ordered ranges and the plan hash together. Once
the status says rendering, editing can continue: changes apply to the working cut,
not the captured export. **Cancel export** stops an unfinished render. The export
belongs to the project window, so closing the review window does not cancel it;
closing the project window or quitting during an export asks **Keep Running** or
**Stop and Close**.

Rendering is local and uses the original clips. Preview and export share the same
audio-track choice and segment assembly. The output keeps the source's
presentation timing, including variable frame rates, with AAC audio.

- SDR sources are written as 8-bit H.264.
- HDR or 10-bit sources are written as 10-bit HEVC with the source's colour tags.
  A sequence cannot mix HDR and SDR clips. Dolby Vision dynamic metadata is not
  carried, only the HLG base layer.

There are no captions, effects or aspect-ratio variants in 1.0.1. Speed is in
Telltake 1.1.0 (see "Speed in the preview and the export" above), and so are a
subtitle file for any cut and captions burned into the MP4 of an SDR cut (see
[Captions](#captions) below, [ADR-125](../decisions/ADR-125-captions.md)). One
background music track and voice levelling are in Telltake 1.1.0 too, in
the preview and in the export (see [Music and loudness](#music-and-loudness) below,
[ADR-127](../decisions/ADR-127-music-and-loudness.md)). An unsupported input fails
with an explicit error.

The completed record stores the output path, its SHA-256 fingerprint, size,
duration and the captured plan hash. In Telltake 1.1.0 it also says
whether the cut had been watched in full when the export was requested. Intermediate files live in a temporary
folder next to the destination, and the finished file is put in place without
ever replacing an existing file (`AVFoundationMP4Renderer.publish`): by a hard
link where the volume has them, otherwise by an exclusive rename, otherwise by a
copy that refuses to overwrite. In 1.0.1 only the hard link exists, so an export
to FAT32, exFAT or many network volumes fails there.

**Progress.** In Telltake 1.1.0 the status line shows a percentage while
the export renders. `LocalMP4RenderingClient.render(_:progress:)` takes an optional
observer, `ProjectExportCoordinator.run(at:id:progress:)` hands it to the renderer,
and `ExportController` shows it. The renderer's writer loop reports after each
video frame it has appended: the frame's time in the cut divided by the cut's
played duration, so the number is the share of the cut written so far, also for a
cut with speed. It reports in steps of one thousandth at most, never a lower
number, and 1 only after the writer has finished the file
(`AVFoundationMP4Renderer.progressStep`). The observer only reads times; it is
called outside the decisions about what is written. A test renders the same cut
with and without an observer and compares every stored sample of the picture and
the sound (`ExportProgressTests`). The window cuts the share down to a whole per
cent, ignores a report that is lower or that arrives after its render has ended,
and shows 100 only for a finished file. A renderer that does not implement the
observer reports nothing and the line stays without a number.

If the file is published but the database write fails, the file stays where it
is and the app reports the failure; a retry never overwrites it. A crash can leave
the temporary folder behind; nothing cleans it up yet. See
[ADR-091](../decisions/ADR-091-captured-local-mp4-exports.md).

## Captions

This is in Telltake 1.1.0
([ADR-125](../decisions/ADR-125-captions.md)). Captions are derived from the
transcript and a cut. **Export captions…** (under **More** in the review window)
writes them as a subtitle file. The **Captions** control shows them over the preview
and burns them into the MP4 of an SDR cut; see
[Captions on the video](#captions-on-the-video) below.

**Derived, never typed.** Nothing about captions is saved in the project.
`ProjectPackageStore.captions(at:cutID:expectedRevision:)` reads, in one read-only
transaction, the cut's kept ranges and speed, every line with its source ranges, the
text corrections shown now and the saved words, and hands them to
`Captions.derive` (`Sources/EasycutCore/Captions.swift`), a pure function. A caption
has a start and an end in played time, one line of text and a `needsReview` mark. To
change a caption, correct the text of its line. Captions are not part of the cut:
they do not change its ranges, its plan hash or its approval, and any cut has them,
approved or not.

**Which text.** A caption shows the display text of a line: the correction when
there is one, otherwise the text as recognized. A line the cut removes has no
caption, and a no-speech row never has one.

**Time.** The times are those of the preview and the export, from the same
`CutTimeline` (see [speed](editing.md#speed)). A caption follows the cut's real
ranges, not the line's original times, so removed lines, shortened pauses, adjusted
line ends, the overall speed and fast-forwarded gaps all move it. A *kept part* of a
line is a stretch of played time in which the line plays without a break. Two kept
stretches of one line that play back to back, because only footage between them was
removed, are one kept part.

**Usable word timing.** The words of a line can place its text in time only when all
of this holds:

1. the line has saved words (`word_alignment`), each row can be read, and none has
   the kind `unknown`, which means its time may cover a whole provider segment;
2. every word lies inside one of the line's source ranges, the words of one clip
   follow each other without overlapping, and no word of three or more Chinese
   characters has 20 ms or less of time;
3. the words spell the display text when punctuation and spaces are ignored.

The first two are the signs by which the AI Rough Cut already refuses to cut inside a
line, and the third is its comparison (`AttemptSourceMapping.lexical`). A correction
that changes only punctuation keeps the timing usable. A correction that changes a
word does not, because the saved words no longer say which part of the corrected
text is spoken when. With the Doubao setting "Check word timing against the audio
before trusting it" turned on, every word is saved as `unknown`, so no line of such
a transcript has usable word timing.

**A line kept in part.**

- With usable word timing, a kept part shows the words whose saved time has its
  midpoint in footage the cut keeps. Punctuation and spaces stay with the word
  before them; opening brackets and opening quotation marks go with the word after
  them. A kept part with no such word has no caption.
- Without it, each kept part shows the whole text of the line and the caption is
  marked `needsReview`, because the app cannot tell which words remain. A line that
  is kept whole in one part is never marked.

**Splitting.** A caption is at most 18 full-width characters wide. A Chinese
character, a kana, a full-width punctuation mark or an emoji counts as one. A Latin,
Greek or Cyrillic letter, a digit, a space, a half-width punctuation mark (also
curly quotes and dashes) and a half-width form count as half, so 36 Latin characters
fit. Spaces at the ends of a caption are dropped and not counted. Text that is wider
is split, from its start, while what is left is too wide:

1. at the last place after a punctuation mark where the caption is at most 18 wide
   and at least 9 wide (so "嗯，" does not become a caption of its own);
2. otherwise, when what is left fits in two captions, at the place that makes the
   two most equal, so the last caption is not one stray character;
3. otherwise at the last place where the caption is at most 18 wide;
4. when a single Latin word is wider than a caption, after that word. The caption is
   then too wide, and the word stays whole.

A place can be used only when the character after it is not a space and not a
punctuation mark (unless it is an opening one), the character before it is not an
opening mark, and the two characters around it are not both half-width. The last
condition keeps a Latin word, a number and the half-width punctuation attached to
them in one piece. With usable word timing, a place must also be a boundary between
two saved words. Chinese has no spaces, so without word timing any place between two
Chinese characters counts as between words.

**Time of the captions of one kept part.** They fill the part from its start to its
end. The first starts where the part starts. Each later one starts where its first
word starts or, without usable word timing, at its share of the part by width; and
each ends where the next starts. Then every caption gets at least 0.7 seconds: a
start is moved later when the caption before it is too short, then earlier when it
or a later one is. When the part is shorter than 0.7 seconds for each of its
captions, they share it equally, so a single caption in a short part lasts as long
as the part. A caption is never stretched beyond the kept part of its line.

**No overlap.** Captions are put in order of their start; two with the same start
keep the order of their lines. A caption that would still show when the next one
starts ends at that start, so the later start wins the boundary. A caption left with
no time, because the next one starts when it does, is dropped. Only lines whose
saved times overlap can cause this; the transcription check does not accept such
lines within one clip.

**The subtitle file.** `SubRip.text(for:)` (`Sources/EasycutCore/SubRip.swift`)
writes the SubRip format (`.srt`): numbered blocks, each with the number, a line
`HH:MM:SS,mmm --> HH:MM:SS,mmm`, the text and an empty line. The file is UTF-8
without a byte order mark and every line ends with CRLF, as the format was defined.
Times are rounded to the nearest millisecond, a half rounding up. The same rounding
is used for every start and end, so captions that do not overlap before rounding do
not overlap after it. A caption that rounds to no time at all is left out.
`SubRip.captions(from:)` reads a file back; it also accepts LF and a byte order
mark.

**In the app.** `DesktopProjectService.captions` passes the revision of the cut on
screen, and the store refuses a cut that has changed since
(`CreatorCutError.staleRevision`). The command is enabled by
`ReviewButtonState.exportCaptionsEnabled`: a loaded transcript, a selected cut and a
window that is not busy. It needs no approval, no edit session and no clips on disk.
The window reads the captions first, so a cut that has none says so instead of
asking for a file. The save panel offers the project's name with `.srt`
(`CaptionPresentation.fileName`). The status line then says how many captions were
saved and how many are marked for review (`CaptionPresentation.saved`).

### Captions on the video

**The option.** The review window has one control, **Captions**: Off, Bottom, Middle
or Top. It is not part of the cut. It changes no range, no plan hash and no approval,
and it is enabled like **Export captions…** (`ReviewButtonState.captionsEnabled`).
When it is on, the preview shows the captions over the player and **Export MP4…**
draws them onto the video. The choice is remembered for each project on this Mac,
in the app's defaults under the key `captionPosition.` followed by the project's id
(`CaptionPreferences`). The project store has no place for a setting that is not part
of a cut, so the choice does not travel with the project package.

**The style.** There is one built-in style, and all of its numbers are in
`CaptionStyle` (`Sources/EasycutCore/BurnedCaptions.swift`):

| Number | Value |
| --- | --- |
| Text size | The smaller of 5% of the displayed height and the displayed width × 0.9 ÷ 18 |
| Widest line | 90% of the displayed width |
| Outline | 8% of the text size, around the text |
| Bottom | The text's bottom edge is 12% of the displayed height above the bottom |
| Top | The text's top edge is 12% of the displayed height below the top |
| Middle | The text is centred between top and bottom |
| Style version | 1 |

The text is white, the outline is black, and the line is centred. The text size rule
means 18 full-width characters, a whole caption, always fit: a full-width character is
at most one text size wide, so 18 of them take at most 90% of the width of a wide
picture and of an upright one. The text's top and bottom edges are those of the system
font at that size, so the baseline is the same for every caption.

**Drawing.** `CaptionDrawing` (`Sources/EasycutMedia/CaptionBurnIn.swift`) draws a
caption with Core Text in the system's bold font. Core Text takes each character the
font lacks from the system's own list of other fonts, which is how Chinese and Latin
both get their glyphs. The outline is drawn first and the text over it. A caption is
one line; a line break in a corrected text is drawn as a space. A line that would be
wider than 90% of the width (wide Latin letters, or one Latin word longer than a
caption) is drawn smaller until it is exactly that wide. An emoji is drawn in grey,
because the caption has no colour.

For the export a caption is drawn once, into a small picture that holds two values
for each pixel: how much of the pixel the caption covers, and how much of that is
white text. The rest of the covered part is outline. The picture is only as large as
the caption's box: the line with room for the outline. It is used for every frame of
the caption's time (`CaptionBurner`).

**Rotation.** A phone clip is usually stored turned, with a transform that says how
to show it. The caption is laid out for the displayed picture, so it reads upright
there, and its picture is then turned into the stored frame
(`CaptionRaster.turned`, `FrameOrientation`). Quarter turns in both directions, the
half turn and the mirrored forms are handled by one rule, for the same eight
transforms the import accepts. The export keeps the source's transform, as before.

**Mixing into the frame.** The SDR export decodes each frame to 8-bit Y'CbCr with a
luma plane and a half-size plane of Cb and Cr pairs (4:2:0). The caption is mixed
directly into those samples (`CaptionBlender`):

- luma becomes `Y × (1 − coverage) + black × outline + white × text`, where white and
  black are 235 and 16 for video range and 255 and 0 for full range;
- each chroma sample moves toward 128, which means "no colour", by the mean coverage
  of its four pixels.

The frame is never converted to RGB and back, so there is no colour conversion that
could shift the picture. A sample the caption does not cover is not written. The box
is first grown to whole 2 × 2 blocks, because one chroma sample belongs to four
pixels. So nothing outside the caption's box can change before encoding, and inside
the box only covered pixels do. After encoding, pixels just outside the box differ a
little from the same export without captions, because H.264 works in blocks of 16
pixels.

**Which frame gets which caption.** A frame shows the caption whose time, from its
start up to but not including its end, contains the frame's own output time
(`Captions.index(atOutputUS:in:)`). For a cut with speed the renderer already works
with retimed frames, and the time read for the caption is that retimed time, the
one written to the file.

**An export without captions is unchanged.** The plan carries the captions as an
optional value (`LocalExportPlan.captions`). When it is nil the renderer takes the
path it always took: frames are passed from the reader to the writer untouched. With
captions the reader is asked for frames of its own that may be changed. The output
checks are the same in both cases: duration, dimensions, audio format and colour.

**SDR only.** Captions are burned in on the 8-bit SDR path only. HDR and 10-bit
sources are written as 10-bit HEVC with their colours untouched. Drawing text onto
them needs a rendering path of its own (10-bit samples, and a choice of how bright
white text is in HLG or PQ video) that does not exist yet. `CaptionBurnIn.unavailable(for:)` is the test, and it is the renderer's
own distinction (`VideoFormat.needsDeepColor`): the reason is "HDR" or the bit depth.
The app, the store and the renderer all apply it. For such a cut the control still
drives the preview. **Export MP4…** then says why the captions cannot be drawn and
offers **Export without captions** and **Export captions…**. Nothing converts the
colours. If a request reaches the store or the renderer anyway, it is refused with
`LocalExportError.burnedCaptionsUnavailable` before anything is saved or written.

**What the export record holds.** Captions for an export are derived inside the
transaction that captures its ranges and speed (`ProjectPackageStore.requestExport`),
so they belong to exactly the plan that is rendered. They are saved with the record:
each caption's text, start, end and review mark in `export_caption`, and the position
and the style version on `export_record` (see
[data model](data-model.md#migration-9-captions-of-an-export)). The render reads them
from there, and `ProjectPackageStore.exportCaptions(at:id:)` reads them back later,
also after the transcript was corrected or the cut edited. A cut with no caption at
all is exported and stored like an export without captions.

**Before the export starts.** With **Captions** on, the save panel and the status
line say how many captions will be drawn and how many of them are marked for review
(`CaptionPresentation.burnInNotice`), in the words **Export captions…** uses. This
does not stop the export.

**The preview.** `CaptionOverlayView` lies over the player's picture, under the
player's own controls. It draws with the same `CaptionDrawing`, laid out for the
rectangle the picture takes in the player, so the caption has the same size and
place in proportion to the picture as in the export. `CutPreviewController` reports
the played time, and `Captions.caption(atOutputUS:in:)` picks the caption from the
list derived for the selected cut. The list is derived again after every edit of
the cut (speed included), after every reload (a text correction ends in one), when
another cut is selected and when the control changes; until the new list is there no
caption is shown. The preview reports its position ten times a second, so a caption
can appear or go up to 0.1 s late there. In the export it is exact to the frame.

**Limits.** One line per caption, one style, no animation. Pixels that are not
square are not allowed for: on such a clip the text would be stretched as the
picture is. The preview's caption is drawn by the screen, the export's by the mixing
above, so their edges can differ by a fraction of a pixel.

## Music and loudness

This is in Telltake 1.1.0
([ADR-127](../decisions/ADR-127-music-and-loudness.md)). A cut can have two sound
options: one background music track that gets quieter under speech, and voice
levelling, which brings the voice of every clip to one loudness. How they are saved
and edited is in [editing a cut](editing.md#music-and-voice-levelling).

**What exists now.** The rules, the storage, the measuring, the export, the preview's
mix and the controls in the review window are built. The controls are described in
the [review window guide](../guide/review-window.md#music-and-voice-levelling).
Telltake supplies no music: the creator chooses a file and is responsible for the
right to use it, and the control and its file panel say so.

A *gain* below is a factor on the samples: 1 leaves a sample as it is and 0 is
silence. Decibels are turned into a gain by 10^(dB ÷ 20). Every time is played time,
so speed is already in it.

### Where the music plays and how loud

**Placement.** The track starts at the first moment of the cut. When it ends before
the cut does, it starts again from its own beginning, as often as needed. Music is
never sped up: an overall speed of 1.2× makes the cut shorter, and the music plays
at its own speed under it. `MusicPlacement.stretches` gives the frames of the track
that play during any stretch of the export.

**Two levels.** The music is 18 dB below the voice while the cut plays a line
(gain 0.1259) and 8 dB below the voice everywhere else (gain 0.3981). The two are
10 dB apart. A line is a line of the transcript that the cut keeps, or the kept part
of it. A no-speech row is never a line, so a fast-forwarded silent stretch counts as
"between speech" for as long as it plays.

**Ramps.** The music goes down in a straight line over the 0.3 s before a line
starts and is fully down at the line's first moment. It comes up in a straight line
over the 0.6 s after the line ends. Lines less than 1 s apart in played time count
as one stretch of speech, so the music stays down across a short gap and does not
pump. A gap of exactly 1 s opens. A gap that opens is at least 1 s long and the two
ramps take 0.9 s together, so a ramp up always finishes before the next ramp down
starts.

**Fades.** The music rises in a straight line from silence to the between-speech
level over the first 1 s of the cut, and falls in a straight line from that level to
silence over the last 2 s.

**When a fade and a ramp overlap.** `MusicDucking.envelope` works out two curves and
takes the lower one at every moment: the duck curve (the two levels and the ramps)
and the fade curve (the two fade lines). A fade therefore never makes ducked music
louder: under a line in the first second the music follows the fade while it is
below the under-speech level, then stays at the under-speech level. A cut shorter
than 3 s gets a rise and a fall that meet. The result is a list of straight ramps
(`MusicEnvelope.ramps`). Where two lines cross, the crossing is rounded to the
nearest microsecond.

Worked example: a 12 s cut with one line from 4 s to 8 s. The gain goes from 0 to
0.3981 over 0 s to 1 s, stays there until 3.7 s, falls to 0.1259 at 4 s, stays there
until 8 s, rises to 0.3981 at 8.6 s, stays there until 10 s and falls to 0 at 12 s.

**The creator's level.** One whole number of decibels from -24 to +12, 0 by
default, moves both levels together. It is part of the music's one gain (below), not
of the envelope.

### Measuring loudness

`LoudnessMeter` (`Sources/EasycutCore/Loudness.swift`) measures programme loudness
as ITU-R BS.1770 defines it. It is plain arithmetic on samples, with nothing from
AVFoundation in it.

1. Every channel goes through two filters, together called K-weighting: a shelf that
   lifts high frequencies by about 4 dB and a high-pass that removes rumble below
   about 40 Hz. The standard prints the filter numbers for 48 kHz only.
   `KWeighting(sampleRate:)` writes the same two filters for any sample rate and
   gives the standard's own numbers at 48 kHz.
2. The filtered sound is cut into blocks of 400 ms that start every 100 ms. The
   power of a block is the mean square of its samples, added over the channels (mono
   and stereo count every channel the same). Its loudness is
   -0.691 + 10 × log10(power).
3. Blocks at or below -70 LUFS are left out.
4. The mean power of the rest gives a loudness, and blocks more than 10 LU below it
   are left out too. Pauses therefore do not pull a reading down.
5. The reading is the loudness of the mean power of the blocks that remain.

Fewer than 30 blocks left (about 3.3 s of sound) is too little to measure, and the
reading is "none". The meter also keeps the largest sample it saw (the sample peak,
not the true peak between samples). It keeps one number for every 100 ms and nothing
else, so feeding the same samples in different pieces gives exactly the same
reading.

**What is measured.** `AVFoundationSoundMeasurer` reads the sound at normal speed,
through the same reader the export uses, as 16-bit samples.

- *A clip:* the loudness of the stretches in which the transcript has a line, kept by
  the cut or not, and the peak of the whole clip. The reading belongs to the clip,
  not to a cut, so editing the cut does not change it.
- *The music:* the loudness and the peak of the whole file, read at the clips'
  sample rate and channel count, because that is how it is mixed. A music file
  shorter than 5 s is measured as it is played: its samples are fed to the meter
  again and again until at least 5 s have been counted.

A reading is saved with the project as whole numbers: loudness in thousandths of a
LUFS and the peak as a 16-bit magnitude (0 to 32,768). A clip's reading is saved
under the clip, its fingerprint, a hash of its speech stretches and the method
version. The music's is saved under the track, the sample rate, the channel count
and the method version. When any of these differs, the sound is measured again. Two
exports of one cut work from the same saved numbers.

`ProjectSoundCoordinator.prepareMix(at:cutID:)` is the one entry point: it measures
what is not saved yet, saves each reading as it arrives, and returns the mix.
Cancelling the task stops it between readings and inside one, and the next call
continues with what is still missing. The file's fingerprint is checked before a
clip or the music is read.

### The gains

All of these are pure functions in `SoundLevels`
(`Sources/EasycutCore/CutSound.swift`).

**Voice.** With levelling on, each clip gets one gain: -16 LUFS minus the clip's
measured loudness, as a factor. A clip at -20 LUFS gets +4 dB. The gain is held back
so that the clip's largest sample times the gain still fits in 16 bits
(32,767 ÷ peak), so levelling alone never clips. A clip with too little speech to
measure keeps gain 1, and so does every clip when levelling is off. There is no
compression and no noise reduction.

**The voice reference.** The music's levels are counted from the loudness of the
voice. With levelling on that is -16 LUFS. With levelling off it is the loudness of
the speech the cut keeps: the mean power of the clips' readings, each weighted by
how long its kept lines play. When no such clip could be measured it is -16 LUFS.

**Music.** The whole track gets one gain: the voice reference plus the creator's
level, minus the music's measured loudness. After it, the music is as loud as the
voice, and the envelope takes it 18 dB or 8 dB below that. Music that could not be
measured is treated as already at the reference. The gain is held back so that the
music's largest sample, at the between-speech level, still fits in 16 bits.

**Room for both.** Each gain above keeps its own sound inside 16 bits, but a voice
that peaks near full scale and music added to it could go over together. So after
the gains are worked out, `SoundLevels.headroom` checks every clip the cut plays:
the clip's gain times its peak, plus the music's gain times the music's peak times
the under-speech level (0.1259), must be at most 32,767. When a clip is over, every
voice gain and the music gain are multiplied by the same factor, the one that brings
the worst clip exactly to 32,767. The whole mix gets a little quieter and the balance
between voice and music, and between clip and clip, stays as it was. The factor is
never above 1, and when nothing is over, the gains are left exactly as they were.
Example: a voice with gain 1 and peak 32,767, and music with gain 1 and peak 10,000.
The music adds 10,000 × 0.1259 = 1,259 under a line, so the sum could reach 34,026,
and every gain is multiplied by 32,767 ÷ 34,026 = 0.963 (0.33 dB quieter). The
under-speech level is used because a clip's peak is the peak of its speech in
practice. The rule was added before anything with a sound option shipped, so the
rules version in the plan hash (`CutSound.rulesVersion`, 1) was not changed.

`SoundMixPlan.make` puts these together for one cut: a gain for each clip, and for
the music its file, its gain and its envelope. The export and the preview both work
from this value.

### How the export mixes

A cut with neither option is exported exactly as before: the renderer takes the path
it took, and a cut with only speed gets the sound it got. `LocalExportPlan.mix` is
nil for such a cut. For a cut with music or levelling:

1. `ProjectExportCoordinator` measures what is not measured yet and reads the plan
   again, now with its mix. The renderer refuses a plan that has a sound option and
   no mix.
2. The voice comes from the path built for speed (above): the kept sound of every
   piece read at 1× from a sound-only composition, laid out in runs of frames by
   `SpeedSoundLayout` and written by `SpeedSound`. So speed and the sound options
   work together, and a cut without speed gets its source samples untouched as the
   voice.
3. `MixedSoundLayout.voiceGains` gives each clip's gain the frames of its pieces. A
   piece starts on the frame of its output start, worked out from microseconds, so
   the gain changes on the frame on which the sound changes clip.
4. `MusicFileReader` reads the music with one asset reader that decodes it and
   converts it to the clips' sample rate and channel count, at normal speed. The
   track's length in frames is its saved duration times the sample rate, rounded to
   the nearest frame. The reader is given the track laid back to back for the whole
   cut, as one piece of sound, and reads it once from start to end. An earlier
   version opened the file again at every restart. When the music's sample rate was
   not the clips' (44.1 kHz music in a 48 kHz cut, WAV and AAC alike), each restart
   then left 21 silent frames (0.44 ms), because a rate converter that starts again
   starts from silence and does not hand over the end of the pass before. Read as
   one piece, the converter runs through the restart and there is no gap (numbers
   under [Tests](#tests)).
5. `MixedSound` makes each chunk with `SoundMix.mix`: voice × its clip's gain, plus
   music × the music's gain × the envelope's gain at that frame's own time. The sum
   is worked out in floating point and rounded to the nearest 16-bit value. The
   gains already leave room for voice and music together (above), so a sum outside
   the 16-bit range is not expected; one that still occurs, a loud noise in a
   no-speech row at the between-speech level for example, is held at full scale as
   the last safety. The gain of a frame depends only on the frame's number, so the
   result does not depend on how the sound is cut into chunks.
6. The samples are encoded to AAC as before. The finished file passes the same
   checks as any export: duration to the microsecond, dimensions, audio format and
   colour. The picture is not touched.

The same plan always gives the same samples before encoding.

### How the preview plays the mix

A cut with neither option is previewed exactly as before: its player item has one
sound track and no audio mix. For a cut with music or levelling:

1. **Measuring comes first.** When Play is pressed, `CutPreviewController` asks
   `DesktopProjectService.prepareSoundMix`, which calls
   `ProjectSoundCoordinator.prepareMix`, the entry point the export uses. The first
   preview of a cut reads each clip's speech and the music once and says so in the
   status line ("Measuring sound levels · 1 of 3"), in the same preparing state as
   "Preparing preview", with the same **Cancel loading** button. The readings are
   saved with the project, so later previews and the export measure nothing.
2. **The music is a second sound track** of the preview's composition
   (`AVFoundationCutPreview.prepare(_:mix:)`). It is laid out in played time by the
   same `MusicPlacement` rule as the export: from the start of the cut, back to back
   when the track is shorter than the cut, and never sped up, whatever the speed of
   the cut.
3. **The volumes** are set with an `AVAudioMix` on the player item: the music's
   track gets one volume ramp for every ramp of the envelope, and the voice's track
   gets the gain of the clip each piece comes from, held flat for as long as that
   clip plays.

**The preview is quieter than the export, with the same balance.** A volume in an
audio mix cannot be relied on above 1, and a levelled quiet clip needs a gain above 1
(a clip at -26.7 LUFS needs 3.43). So `PreviewSoundMix.make`, a pure function in
Core, divides every volume, voice and music alike, by the largest one whenever the
largest is above 1. Then the loudest thing plays at volume 1 and everything else is
as much below it as in the export. In that example the preview plays 10.7 dB
quieter than the export overall. The difference between two clips, and between the
music and the voice, is the same in both, and that is what a preview is for; the
listener's own volume control makes up the rest. When no volume is above 1, nothing
is divided and the preview has the export's levels too. `PreparedCutPreview.soundVolumes`
holds the volumes and the factor (`scale`) that were used.

What else differs from the export: the preview's music restarts can be up to one
sample away from the export's (the preview places the passes in microseconds, the
export in frames); the preview has no last safety of its own for a sum above full
scale, which the room left in the gains makes unlikely; and the preview's sped-up
voice is stretched by AVFoundation while the export's is stretched by Telltake's own
stretcher, as before.

**What was measured.** Read through the item's own audio mix without a player
(`AVAssetReaderAudioMixOutput`), a 12 s cut with a line from 4 s to 8 s has its
music at 0.03677 between lines and 0.01163 under the line: 10.00 dB apart, and the
hand-worked export value (0.03680) within 0.01 dB. Two clips 12 dB apart with
levelling come out at one level, and the music is 18.7 dB below the voice in both the
preview and the export (18 dB in loudness; a 1 kHz tone counts 0.69 dB louder than a
440 Hz tone of the same size). This reading found a defect that was then fixed: a
voice volume set as single points was drawn by AVFoundation as a straight line from
one clip's volume to the next, so the first clip slid towards the second clip's
volume while it played (heard 4 dB too quiet on average). Each volume is now set as a
flat ramp over its own stretch.

What could not be measured is the level in a *playing* player. A processing tap on
the music's track in a real, muted player was tried once, before and after effects.
Both gave the file's own level for the whole cut (0.2500 between lines and 0.2500
under the line, 0.00 dB apart): on this macOS the tap sits before the stage that
applies the mix's volumes, so it cannot see them. The tap is not in the app. That
the ducking is heard in the app's own player therefore still needs one listen by a
person.

**A missing music file.** The project keeps the music file's name, fingerprint
(SHA-256) and length, never a copy. A cut whose music file is recorded as missing is
not ready: it cannot be previewed in full, approved or exported, and the export
request is refused with `LocalExportError.musicUnavailable` ("The music file this
cut uses is missing or has changed. Find it again or remove the music, then
export."). The renderer compares the file's fingerprint before it reads anything and
again after the render. A file that is gone or was replaced fails the export with
the same error, nothing is published, and the track is recorded as missing. Finding
the file again (`relinkMusic`, which accepts only a file with the same fingerprint)
or removing the music makes the cut ready again.

The music file is referred to the way a clip is: by a plain path saved with the
project, opened again from that path after a restart. Clips use no security-scoped
bookmark (the app is not sandboxed), so the music uses none. Whenever the app loads
a cut, starts a preview, approves or requests an export, it looks at every music
file the project refers to, as it looks at the clips (`ReusableMusicCheck`): a file
whose size and modification date have not changed since the last look is not read
again; any other file is read once to fingerprint it. A file that is gone or changed
is recorded as missing, and a file that is back at its old place is recorded as
found without asking. While the file is missing, Play is disabled, the line under
"Review the full cut" names the file and the two ways out, and **Find music…** and
**Remove music** stay enabled. A preview that finds the file gone only when it
starts is refused with `CutSoundError.musicUnavailable`, in words, and the window
reads the cut again.

**Limits.**

- The peak is the sample peak. Sound between samples, and AAC encoding, can go a
  little above it.
- The room left for voice and music together counts the music at its under-speech
  level. A loud sound in a no-speech row, where the music is 10 dB higher, can still
  reach full scale and is then held there.
- A stretched voice (speed) can peak slightly above its source; it is held at full
  scale the same way.
- The music file is read in full to fingerprint it before and after every export,
  and once by the app each time the file changes.
- One music track, mono or stereo clips only. A music file with more than one sound
  track is refused when it is chosen, because the export would mix all of them and
  the preview would play one. There is no music library, no cutting to the beat, no
  per-line volume.
- A compressed file is decoded as AVFoundation decodes it. AAC in an `.m4a` file
  repeats without a gap (numbers under [Tests](#tests)). MP3 was not tested, because
  a test cannot make an MP3 file on this system; an MP3 without gapless information
  may carry a few milliseconds of silence at its start, which would then be heard
  at every restart.

## When a clip file is read in full

A clip is known by the SHA-256 of its whole file. Reading a file of several
gigabytes takes seconds, so the app does not do it at every step. This is the rule,
in Telltake 1.1.0.

**A full read is the only thing that establishes what a file is.** The window's
`ReusableMediaInspector` remembers, in memory only, what each full read found,
together with the file's *stamp*: the volume, the file number, the size, the
modification time, the change time and the generation number. A later check may use
what is remembered only when the stamp is exactly the same. Nothing of this is
saved with the project, so each window reads every clip in full at least once.

There are three kinds of check:

| Check | Used by | Reads the file in full |
| --- | --- | --- |
| Full (`inspect`) | adding a clip, finding a missing clip again, confirming the clips, opening a project, starting a transcription, and the export itself | always |
| With proof (`inspectReusingVerifiedIdentity`) | approval, the export request, a line-end edit, removing words, the check after adding clips, returning to earlier clips | unless the stamp is unchanged **and** the volume makes an unchanged stamp a proof |
| Routine (`inspectForReuse`) | every other edit, loading a cut, preparing a preview | unless the stamp is unchanged |

**When an unchanged stamp is a proof.** Only on a volume that keeps a change time
the owner of a file cannot set: APFS and HFS+. Every write to the file moves that
time, also when the size stays the same and the modification time is put back. HFS+
keeps whole seconds, so there a file that changed less than two seconds before it
was read is not trusted. ExFAT and FAT32 have no change time of their own and report
the modification time in its place: a file rewritten in place, with the same size
and its modification time put back, shows the same stamp. On those volumes, on
network volumes and on any volume type the app does not know, the check with proof
reads the file every time, as the full check does (`ChangeTimeKind`).

A file that was replaced by another file has another file number, and a file that
was changed in place has another change time, so both are read again; if the bytes
are no longer the clip's, the clip is recorded as unavailable and the approval, the
export request or the edit is refused as before. The check with proof writes the
same record of the check as the full one.

**The export does not rely on any of this.** The renderer reads every clip of the
cut in full before it renders and again after, with its own inspector, and
publishes nothing if a fingerprint differs. The check at the export request only
refuses early.

**What it costs.** On six files of 1 GiB each, already in the system's file cache,
a full check of all six took 2.6 s and a check with proof 0.013 s. Before this
rule, approval and the export request each made one full check of every clip, and
a line-end or word edit made one of every clip and two more of the edited clip.

**Limits.**

- Opening a project still reads every clip in full. Skipping that would need the
  stamp to be saved with the project, which is a change to what is stored and has
  not been decided.
- The routine check accepts an unchanged stamp on any local volume. So on exFAT and
  FAT32 a clip rewritten in place with its modification time put back is not
  noticed by an edit or a preview. It is noticed by approval, by the export request
  and by the export.

Tests: `verifiedIdentityReuse` (an untouched file, a file changed in place keeping
its size and modification time, and a replaced file), `verifiedIdentityRefresh`
(the same through the project's check, with the records it writes),
`whichVolumesProveIdentity`, `volumesWithoutAChangeTimeAreAlwaysRead` (on a FAT32
disk image) and, through the app's service on real clips,
`clipFilesAreReadInFullOncePerSession`.

## Tests

`CutPreviewTests`, `CutPreviewControllerTests`, `CutPreviewPlaybackTests`,
`LocalExportTests`, `LocalMP4ExportTests`, `ExportControllerTests` and
`VideoFormatTests` cover missing clips, partial and invalid playback, stale
sessions, edit invalidation, real playback and seeking against a media fixture,
and export of SDR and HDR fixtures. Playback coverage is not proof that a person
was watching.

`SpeedExportTests` covers speed on the same fixtures: the composition's pieces and
duration; exports at 1.2× and 2× with the hand-worked duration, unchanged
dimensions, audio format and colour, every frame at its retimed place, and a tone
that is still 440 Hz; silence in a stretch faster than 2× and sound around it; a 16×
gap in a 2× HDR cut; and speed set through the store, previewed, approved and
exported. `speedExportSoundIsUnbrokenAndRepeatable` exports at 1.2× and 2× twice:
the two files decode to the same sound, and every 5 ms of the tone is within 10% of
its level. `normalSpeedSoundIsUntouchedBesideAGap` checks that sound at 1× beside a
4× gap is the source's own samples before encoding and the gap is zero for exactly
its frames.

`AudioTimeStretcherTests` tests the stretcher on generated signals: equal lengths
give the input back sample for sample; the output length is exact for many lengths
and speeds; a 440 Hz tone stays 440 Hz with every 5 ms within 5% of its level; a
60 ms sound comes out within 20 ms of its time divided by the speed, also at the end
of ten minutes; a speech-like signal has no hole and its pauses stay silent; the
output is the same however the input is fed; and stereo is kept. `SpeedSoundTests`
checks the layout of runs by hand-worked frame numbers and the three kinds of run.
The preview's stretched sound is not covered by a test.
`cutPreviewRealPlaybackWithSpeed` plays a 2× cut in a real player, and
`previewControllerPlaysACutWithSpeed` checks the transcript position and the receipt.

`CaptionTests` covers the caption rules without a project, with every expected value
worked out by hand: a removed line and a kept line; a line kept in part with and
without usable word timing; what makes word timing usable; a line with its middle
removed and a line kept in two separate parts; splitting Chinese, mixed and Latin
text; splitting at word boundaries with word timing; the minimum duration; no
overlap; times under an overall speed of 1.2× and across a fast-forwarded gap; and
the subtitle file, its rounding and its reader. `CaptionProjectTests` takes a fixture
project through a restored line, adjusted line ends, two text corrections, an overall
speed and a fast-forwarded gap, and checks the exact subtitle file and that it reads
back with the same text and times. `CaptionPresentationTests` covers the offered file
name, the status line, the file's bytes and the service call, and
`ReviewButtonStateTests` the rule that enables the command. The save panel itself is
not covered by a test.

Captions on the video: `BurnedCaptionTests` covers which caption shows at a played
time, the availability rule for SDR, HDR and 10-bit sources, the style's numbers, and
the export record (an export with captions reads them back unchanged after a
correction and an edit; an export without captions is stored column for column as
before; HDR and 10-bit are refused and leave no record; damaged caption rows are
refused). `CaptionBurnInTests` mixes hand-made captions into pixel buffers: the
hand-worked sample values in video range and full range, all four orientations with
no sample outside the box changed, an odd box, the orientation read from a transform,
the drawn caption's size, place and glyphs, and a caption burned into a decoded
frame in all four orientations. `CaptionExportTests` exports the SDR fixture with and
without captions and compares every frame: near-white pixels inside the box during a
caption's time, no near-white pixel outside it, and the rest matching within 24 of
255 beside the box and 8 elsewhere (measured: 11 and 3); the same at 1.2×, where the
captioned frames are exactly those whose retimed time is in the caption's; a clip
stored upside down, whose caption is upright in the displayed picture; and the HDR
fixture, which is refused with the reason and then exports without captions. There
is no fixture stored with a quarter turn, so a quarter turn is covered at the
pixel-buffer level only. `CaptionPresentationTests` covers the control's choices, the
export decision and its wording, the remembered choice, the overlay drawn into a
bitmap, and an export with captions through `ExportController`;
`reviewWindowCaptionsControl` drives the control in a window without a screen and
checks that the captions follow a change of speed. The export's alert and save
panel, and the overlay over a playing preview, are not covered by a test.

Music and loudness. The pure rules are tested with values worked out by hand.
`MusicDuckingTests` (8 tests): the two gains; one line with its ramps; gaps of 0.999 s
and 1 s; a line at the very start and the very end of the cut; a cut shorter than
the fades; lines placed in played time under an overall speed and beside a
fast-forwarded silent stretch; the gain of each frame; and a track that repeats.
`LoudnessTests` (7 tests): the 48 kHz filter numbers against the standard's; a
full-scale 997 Hz sine at -3.01 LKFS in one channel and 3.01 dB more in two, at
22.05, 44.1, 48 and 96 kHz; the EBU reference tone at -23 LUFS; silence and a sound
too short to measure; gating; and the same reading however the samples are fed.
`SoundLevelsTests` (5 tests): the voice gain and its peak limit, the voice reference
and the music gain, the mix arithmetic, the mix plan of a cut, and `headroomRule`
(the factor for one clip, for two clips of which one is over, with levelling off,
and gains left exactly alone when the sum fits).
`PreviewSoundMixTests` (3 tests): volumes that fit are the export's gains; volumes
above 1 are all divided by the largest; and the voice's volume changes where the
pieces change clip, in played time under a speed.
`CutSoundEditingTests` (9 tests) covers the store; see
[editing](editing.md#music-and-voice-levelling).

`MusicExportTests` exports clips made in the test (a 440 Hz tone as the voice, and a
3 s mono 1 kHz tone at 44.1 kHz as the music, so the export has to convert and
repeat it). Levels are read from the decoded sound one tone at a time.

- `musicDucksUnderSpeech`: in a 12 s cut with a line from 4 s to 8 s, the music is
  10 dB lower under the line than between lines. The tolerance is 0.05 dB on the
  samples before AAC (measured 9.999 dB) and 0.3 dB in the decoded file (measured
  9.994 dB). Its level between lines is within 0.1 dB of the hand-worked value
  (measured 0.012 dB off), the voice is unchanged, the fades and both ramps are at
  their hand-worked values at six places, the music is as loud after it has started
  again as in its first pass, and a creator level of -6 lowers both levels by 6 dB
  (within 0.05 dB). Duration,
  dimensions, audio format and the 360 video frames are unchanged, and making the
  sound twice gives the same samples.
- `levellingBringsClipsToTheTarget`: two clips 12 dB apart both come out at
  -16 LUFS. The tolerance is 0.1 LU before AAC (measured -15.9997 for both) and
  0.3 LU in the decoded file (measured -16.0015 and -16.0002). Duration, dimensions,
  audio format and the frame count are unchanged.
- `speedWithMusic`: at 1.2× with music the cut lasts 10 s, the envelope is the one
  for the line's played time, the voice is still 440 Hz and not 528 Hz, the music is
  still 1 kHz and not 1.2 kHz, and the music is 10 dB lower under the line within
  0.2 dB before AAC (measured 10.001 dB) and 0.3 dB in the file (measured 9.999 dB).
- `missingMusicRefusesTheExport`: a replaced file and a deleted file both fail the
  export with `musicUnavailable`, leave no output file and mark the track missing;
  the next request is refused; after the music is removed the cut exports. A plan
  with a sound option and no mix is refused by the renderer.
- `measuredLoudness`: the readings of a clip (-20.68 LUFS by hand, measured -20.685)
  and of the music (-12.03 by hand, measured -12.035, peak 8192), a clip with too
  little speech, a changed clip and a changed music file.
- `onlyAMixAsksForTheKeptSound`: a cut without sound options is prepared without the
  sound-only composition, as before. With every gain at 1 and no music, the export's
  own sound is the kept sound, sample for sample.

- `repeatedMusicHasNoGap` (4 files): a 1 kHz tone of a length that is not a whole
  number of cycles, repeated in a 48 kHz stereo export, is fitted over the 0.3 s
  before each restart, and the largest distance of any sample from that fit across
  the restart is measured as a share of the tone's size. WAV 44.1 kHz mono: 0.00013
  (the same as anywhere else in the tone). AAC 44.1 kHz mono: 0.036 (0.024
  elsewhere). AAC 44.1 kHz stereo: 0.024 (0.021). AAC 48 kHz stereo: 0.043 (0.016).
  No file has a silent frame at a restart. A gap would measure 1.0; before the
  reader was changed the 44.1 kHz files measured 1.03 with 21 silent frames.
- `compressedMusicInTheExport` (2 files): an AAC `.m4a` at 48 kHz stereo and one at
  44.1 kHz mono, each made in the test, as the music of a 48 kHz stereo export. The
  music is 10 dB lower under the line (within 0.1 dB before AAC, 0.3 dB in the
  file), at the hand-worked level between lines within 0.2 dB, and unbroken where it
  restarts.
- `previewCarriesTheMix`: a cut without a sound option is prepared with one sound
  track and no audio mix, as before. With music, the composition has the music as a
  second sound track, four passes of 3 s back to back in 12 s and never scaled; the
  audio mix holds the volumes of `PreviewSoundMix.make`; read through that mix, the
  music is 10 dB lower under the line and at the export's level; at 1.2× the passes
  stay 3 s long and the ramps move to played time; a cut with music and no mix, and
  a missing or replaced music file, are refused.
- `previewScalesAllVolumesTogether`: two clips 12 dB apart with levelling and music.
  The largest gain is 3.43, so every volume is divided by it; read through the mix,
  both lines are at one level, the music is as far below the voice as in the export
  of the same cut, and the first clip holds its level until its last moment.

`voiceGainSpans` and `mixedSoundByHand` check the frame layout of the gains and a
whole small mix by hand, including that the music restarts on the right frame and
that the chunk sizes do not change a sample.

In the app: `SoundControlsTests` covers the wording (`SoundPresentation`: the level
choices, the control's title, the rights notice, the status lines);
`musicFileGoesMissingAndIsFoundAgain` (a deleted file locks the preview, a different
file is refused, the same sound at another place is found with no edit of the cut, a
file put back is found without asking, and an unchanged file is not read twice);
`previewControllerMeasuresAndPlaysTheMix` (a cut without sound options plays with no
audio mix; the first preview of a cut with music and levelling says it is measuring,
plays to its end with a two-track audio mix and leaves nothing to measure; a missing
file is refused as missing music); and `reviewWindowSoundControlsSaveEdits`, which
drives the controls in a window without a screen: choose music, set its level, turn
levelling on, undo each, redo, remove, and find a missing file again, and checks
that the row fits the narrowest pane. `ReviewButtonStateTests` has the enabling
rules and `ErrorPresentationTests` the wording of every `CutSoundError`.

Not covered by a test: the level in a playing player (see "What was measured"
above), MP3 music, the file panel itself, and the alert a failed preview shows.
