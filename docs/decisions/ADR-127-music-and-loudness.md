# ADR-127: One background music track that ducks under speech, and voice loudness levelling

**Status:** Accepted, 2026-12-31. Written while the author asked for the roadmap to
be worked through unattended; the author has not read it yet and may change it.

## Context

ADR-111 lists music and loudness as the last finishing feature. Storytelling
videos of this kind usually carry quiet music under the voice, and clips recorded
at different distances from the microphone differ in loudness. The app knows where
speech is in the cut (the kept lines, in output time after ADR-123), which is what
ducking needs.

## Decision

1. **One music track per cut, chosen by the creator.** The creator picks an audio
   file of their own. The app does not supply, search for or license music; the
   creator is responsible for the right to use the file. The project stores a
   reference to the file with its fingerprint, like a source clip, not a copy.
2. **Placement.** The track starts at the beginning of the cut, repeats if it is
   shorter than the cut, and fades out over the last two seconds. It fades in over
   one second at the start.
3. **Ducking follows the transcript.** Wherever the cut plays a kept line, the
   music is at its "under speech" level; elsewhere it is at its "between speech"
   level. Changes between the two are short ramps (0.3 seconds down before speech
   starts, 0.6 seconds up after it ends), and gaps between lines shorter than one
   second stay ducked so the music does not pump. Defaults: 18 dB below the voice
   under speech and 8 dB below it between speech, expressed relative to the
   voice's levelled loudness. The creator can set one overall music level.
4. **Voice loudness levelling.** On export, and in the preview, each clip's voice
   is brought to one loudness with a single gain per clip, measured once per clip
   over the parts of it the transcript marks as speech, using the standard
   programme-loudness measurement (ITU-R BS.1770 with K-weighting and gating). The
   target is -16 LUFS, a common level for speech on phones. The gain is limited so
   that no sample clips, and a clip with too little speech to measure is left
   unchanged. There is no compression and no noise reduction.
5. **Both are options of the cut's sound, saved with the project, not part of the
   picture plan.** Turning music or levelling on or off, or changing the music
   file or level, changes what the export sounds like, so it clears the cut's
   approval in the same way an edit does; the settings are covered by the hash
   that approval and export check. A cut with neither set keeps exactly the hash
   it has today.
6. **Preview and export use the same mix**, so what is approved is what is
   exported.

## What this does not do

- No music library, no beat matching, no cutting to music.
- No per-line volume, no noise reduction, no equaliser.
- No second music track and no sound effects.

## Consequences

- A missing music file behaves like a missing clip: the cut cannot be previewed in
  full or exported until the file is found again or the music is removed.
- Exported audio is no longer a copy of the source audio when either option is
  on; the export's audio check compares against the mix it asked for.

## Verification

- Pure tests for the ducking envelope: speech starts and ends, gaps shorter and
  longer than a second, a fast-forwarded silent stretch, the fades at both ends,
  a track shorter than the cut.
- Pure tests for the loudness measurement against signals with known loudness
  (a 1 kHz sine at a known level, silence, a clip too short to measure), and for
  the gain limit.
- An export test on the media fixture: with music on, the output's level during a
  kept line and between lines differs by the configured amount within a
  tolerance; with levelling on, two fixture clips of different level come out
  within a tolerance of the target; duration and video are unchanged.
