# ADR-111: Product direction after v1: finish storytelling videos in Telltake, under a cost ceiling

**Status:** Accepted, 2026-11-15 (author's direction). Not yet implemented; the
order of work is in the internal roadmap.

## Context

v1 (1.0.1, September 2026) ships a transcript-first rough cut: transcribe, propose
an AI Rough Cut, review, export. The root context described the product as "a
rough-cut accelerator, not an autonomous editor or publisher", and the v1
exclusions ruled out captions, music and word-level deletion.

On 2026-11-15 the author set a wider goal. The focus is unchanged: automatically
cutting storytelling videos. The ambition is new: the app should become well
known, be easy for a stranger to use, and earn money.

One measurement informs the decision. In the development recording
([evidence](../evidence/test23-rough-cut-2026-09.md)) the creator reversed none of
the 353 speech removals and spent the editing sessions on no-speech rows; 16:18 of
the 34:38 AI Rough Cut was no-speech footage.

## Decision

1. **Finish in the app.** A creator should produce the final video of this genre
   inside Telltake. The finishing set is deliberately short: playback speed,
   captions, cutting by hand, then background music and loudness. Telltake is not a
   general editor; effects, stickers, transitions, B-roll and colour grading stay
   out.
2. **Keep the cutting approach and improve it.** Cuts come from the transcript by
   rules taken from how a person edits this genre (latest completed attempt of a
   repeated thought, complete continuous passages, few cuts). New rules come from
   comparing Telltake's cut with hand edits of the same recordings.
3. **No automatic filler-word or silence removal.** The finished video must not
   look heavily cut, and quiet stretches often show what the viewer came to see.
   No-speech footage is shortened by speeding it up or by the creator's own choice,
   not by a blanket rule. This keeps ADR-108 (pause shortening is manual) and
   ADR-109 (only gaps enclosed by removed speech are removed by default) as they
   are.
4. **Cost ceiling.** Assuming one video a day, processing (transcription plus the
   rough-cut request) must cost less than $5 per user per month, about $0.16 per
   video. Reaching it means cheaper model settings, a smaller model reply, and
   local rules that settle obvious cases so that less goes to the model. A cost
   change is accepted only if the measured cut quality does not get worse.
5. **Measure before changing the algorithm.** Changes to the rules, the prompt or
   the model are judged against hand edits of real recordings, using the existing
   reference-reconstruction and evaluation tooling, which is therefore kept.
6. **Usable by a stranger before it is sold.** That means no personal API keys, no
   security warning on install and one flow from clips to cut. It starts only once
   the cost ceiling is met.

## What this changes in earlier decisions

- `CONTEXT.md`, "Product goal": the product is no longer only a rough-cut
  accelerator. The v1 pipeline it describes is unchanged.
- `CONTEXT.md`, "Explicit v1 exclusions": captions, music and word-level deletion
  by the creator are lifted for work after v1. Each needs its own ADR before it is
  built, because each changes the cut plan, the preview or the export. All other
  exclusions stand.
- ADR-107: its model and reasoning choice (GPT-5.6 Sol, high) is no longer fixed;
  it may change when item 4 is measured. Its validation and reversibility rules
  stand.
- ADR-083 (Story Cut): stays deferred and is not on the roadmap.
- ADR-019 (platform): the iPhone phase is not planned until there are paying users.

## Consequences

- Playback speed is a new kind of edit decision. The plan hash, preview coverage
  and export must all account for it.
- Captions depend on speed and cuts for their timing, so they come after speed.
- A hosted service means recordings' audio passes through a server the author
  runs. The privacy document and the consent text must change before that ships.
- The per-user cost ceiling requires a usage limit per account.

## Open

Target market (mainland China or global) and whether to run a hosted service are
listed in the roadmap and are not decided by this ADR. Retiring the per-utterance
take analysis and Story Cut code was decided the same day and is recorded in the
roadmap; the removal itself needs its own ADR.
