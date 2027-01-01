# ADR-125: Captions from the transcript: a subtitle file, and burned-in text for SDR exports

**Status:** Accepted, 2026-12-31. Written while the author asked for the roadmap to
be worked through unattended; the author has not read it yet and may change it.

## Context

ADR-111 lists captions as the second finishing feature. The project already holds
what captions need: every line's text (with the creator's corrections), its source
times, word timing where the transcription provided it, and the cut's kept ranges.
ADR-123 defines how source time maps to output time when the cut has a speed.

## Decision

1. **Captions are derived, never typed twice.** A caption shows the display text of
   a kept line (the corrected text when there is a correction). Fixing a caption
   means correcting the line's text, the feature the app already has.
2. **Timing.** A caption's time is the kept part of its line, mapped to output time
   through the cut's ranges and speed. A line the cut removes has no caption. For
   a line kept in part, the caption shows only the words whose saved timing falls
   in the kept part when the line has usable word timing; otherwise it shows the
   whole line's text for the kept part and the app marks that caption for review.
3. **Length.** A long line is split into captions of at most 18 full-width
   characters (about 36 Latin characters) per caption, breaking at punctuation
   first, then between words, never inside a Latin word. Each piece gets its share
   of the line's time from word timing when usable, otherwise in proportion to its
   length. A caption lasts at least 0.7 seconds unless the kept part is shorter;
   captions never overlap.
4. **Two outputs.**
   - **A subtitle file (SRT)**, available for any cut: **Export Captions…**. It is
     plain text, matches the exported video's timing, and works in every editor
     and on every platform.
   - **Burned-in captions**, an option when exporting the MP4. One built-in style:
     white text with a dark outline, centred near the bottom inside a safe margin,
     sized relative to the video's height, in the system's Chinese and Latin
     fonts. The position can be bottom, middle or top.
5. **Burned-in captions are for SDR video in this version.** Drawing text onto HDR
   or 10-bit footage without changing its colours needs a separate rendering path
   that does not exist yet. For such a cut the app offers the subtitle file and
   says why burned-in captions are unavailable. It never converts the colours.
6. **Captions are an export option, not part of the cut.** They do not change the
   cut's ranges, its plan hash or its approval. The exact captions burned into an
   export (text, times, style) are saved with that export's record, so what was
   delivered can always be reproduced and inspected.
7. **The preview shows the captions** over the player when the option is on, from
   the same derived list, so the creator sees what will be exported.

## What this does not do

- No caption styling beyond position, no animation, no per-word highlighting.
- No translation.
- No captions for no-speech rows.

## Consequences

- The quality of captions is the quality of the transcript; the review window's
  text correction becomes the caption editor.
- Burn-in adds a second video path in the exporter (frames are drawn on, not
  passed through), which must keep the timing, dimension and audio checks the
  export already makes.

## Verification

- Pure tests for deriving captions: removed lines, a line kept in part with and
  without word timing, splitting long Chinese, mixed and Latin text, minimum
  duration, no overlap, and output times under an overall speed and a
  fast-forwarded gap.
- The SRT text of a fixture project reads back with the same text and times.
- An export test on the SDR media fixture burns captions in and finds text pixels
  inside the caption area during a caption's time and none outside it; duration,
  dimensions and audio still match the plan. An HDR fixture refuses burn-in with
  the stated reason and still exports without it.
