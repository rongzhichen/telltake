# ADR-123: Playback speed as part of the cut: an overall speed and fast-forward for no-speech stretches

**Status:** Accepted, 2026-12-31. Written while the author asked for the roadmap to
be worked through unattended; the author has not read it yet and may change it.

## Context

ADR-111 makes playback speed the first finishing feature. In the development
recording almost half of the AI Rough Cut was no-speech footage, the creator's
editing time went into removing it by hand, and the creator's own hand edit ran at
about 1.2× speed. The product rule is that the finished video must not look heavily
cut: quiet stretches that show what the creator is doing should be shortened by
speeding them up, not by cutting them.

Today a cut is an ordered list of source ranges. Its duration and plan hash come
from those ranges (`CutPlanIdentity`), the preview and the export play them at 1×,
and approval is tied to the plan hash (ADR-089, ADR-091).

## Decision

1. **Two speeds, both part of the cut.**
   - An **overall speed** for the whole cut: 1× by default; the app offers 1×,
     1.1×, 1.2×, 1.25×, 1.5×, 1.75× and 2×.
   - A **fast-forward** on a no-speech row: 2×, 4×, 8× or 16× for that stretch of
     source footage. Lines with speech are never fast-forwarded individually.
   The effective speed of a piece of footage is its fast-forward (or 1×) times the
   overall speed.
2. **Speed is a layer over the ranges, not a change to them.** The cut keeps its
   list of source ranges and the range algebra is untouched. Fast-forward is stored
   as speed spans keyed by source clip and source time; a span applies to whatever
   part of it the cut currently keeps. Removing a fast-forwarded gap and restoring
   it later keeps its speed.
3. **Creator decisions only.** Speed is set by the creator on a Creator Cut:
   changing it on an AI cut forks a Creator Cut like any other edit. Each change is
   one undoable edit operation. One batch action, **Fast-forward gaps…**, applies a
   chosen speed to every kept no-speech row longer than a chosen length; it is
   still one explicit, undoable action. The AI Rough Cut does not set speed.
4. **The plan identity covers speed.** A cut with no speed set keeps exactly the
   plan hash and duration it has today, so every existing project and approval is
   unaffected. A cut with any speed uses a second hash version that also covers
   the overall speed and the speed spans. Changing speed therefore clears the
   preview and the approval, like any edit.
5. **Duration is the played duration.** A cut's saved duration, the preview clock,
   the transcript highlight, join positions and the export all use output time.
   Speeds are stored as integers in thousandths (1200 = 1.2×) and each piece's
   output length is its source length times 1000, divided by the effective speed,
   rounded to the nearest microsecond.
6. **Sound.** Up to and including 2× effective speed the sound is kept at its
   original pitch. Above 2× that stretch is silent; sped-up room noise is not
   useful and is unpleasant.

   Amended 2026-12-31 during implementation: **the export stretches the sound
   itself.** The first build let AVFoundation stretch the sound in both the preview
   and the export. Measured on macOS 26.6, the export's reader (`AVAssetReader`)
   left short silent stretches in stretched sound, 60 to 190 ms long, in most reads,
   and the length of what it returned varied from one read to the next. It happened
   with both pitch algorithms and never at 1×. So:
   - The preview is unchanged: the player plays the scaled pieces and AVFoundation
     keeps the pitch. Measured through an audio tap during 19 muted playbacks of a
     13 second speech cut at 1.1× to 2×, the player's sound had no such silent
     stretch.
   - The export reads the kept sound at 1×, which never dropped anything, and makes
     the output sound itself, piece by piece: silence above 2×, the source's own
     samples at exactly 1×, and its own stretcher in between. The stretcher is
     WSOLA (waveform similarity overlap-add) in steps of 10 ms. It is plain
     arithmetic, so two exports of the same cut have the same sound, and every
     boundary is worked out from microseconds, so the sound is exactly as long as
     the cut.
   - The preview and the export therefore have the same timing and the same content,
     and the texture of sped-up sound can differ slightly between them.
   - Known limit of the method: a faster speed has to leave sound out, and it does
     so in slices of up to 14 ms (the search reaches 7 ms either side, enough for one
     period of any voice above about 71 Hz). A longer reach lost short consonants:
     in a test with 20 ms noise bursts over a steady voice, a reach of 15 ms lost a
     third of them at 1.2× and four in five at 2×; 7 ms loses none at 1.2× and one
     in nine at 2×. A short click or consonant can still come out weaker at 2×.
7. **Preview and export use the same assembly** (ADR-089, ADR-091): both scale each
   piece of the composition by its effective speed, so what is approved is what is
   exported. The export still checks the output's duration, dimensions, audio
   format and colour against the plan. (Since the amendment to decision 6 this holds
   for the picture and for which sound is kept or silent; sped-up sound is made by
   the export from the same pieces.)
8. **Storage.** Migration 8 adds the overall speed to the cut and a table of speed
   spans, and the same two things to the export record, so that an export keeps the
   exact speed it was rendered with. (Amended 2026-12-31 during implementation: the
   first wording said nothing else in the schema would change; capturing the speed
   with the export needed it.)

## What this does not do

- No automatic silence removal and no automatic speed: ADR-108 and ADR-111 stand.
- No speed ramps, no reverse, no slow motion below 1×.
- No change to how a line or a gap is kept or removed.

## Consequences

- Captions (Stage 5) must place their times in output time; this decision provides
  the mapping from source time to output time for them.
- Fast-forward raises the frame rate of that stretch in the exported file, because
  frames are retimed, not dropped. Frame dropping can be added later if file size
  matters.
- Undo evidence gains an optional speed section. Operations recorded before this
  decision have none, which correctly means "no speed".

## Verification

- Core tests: a cut without speed has the same hash and duration as before; speed
  changes fork, change the hash and duration by the stated arithmetic, clear the
  approval and undo exactly; the batch action is one operation; a removed and
  restored gap keeps its speed; the old-project guard tests pass unchanged.
- Media tests on the fixtures: preview and export durations equal the plan's; an
  export at 1.2× has the expected length and still carries sound; a stretch above
  2× is silent; the colour and dimension checks still pass.
- Sound of the export (amendment to decision 6): tests of the stretcher on generated
  signals (exact length, an unbroken tone that keeps its pitch, no drift over ten
  minutes, no hole in a speech-like signal, the same output on every run, stereo
  kept), and export tests on the fixtures (an unbroken tone at 1.2× and 2×, two
  exports that sound the same, untouched 1× sound beside a gap that is silent for
  exactly its length).
- The speed controls' enablement and labels are pure functions with tests; the
  window wiring is not exercised by a test.
