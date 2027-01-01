# Legacy analysis: take analysis, Clean Cut, take groups and Story Cut

> **History (archived 2026-11-15).** The code described here was removed on
> 2026-11-15 by [ADR-121](../decisions/ADR-121-retire-take-analysis-and-story-cut.md).
> It is kept on the git branch `archive/take-analysis-story-cut`. A project made by
> a build from before 2026-09-21 still opens, edits and undoes, but no longer shows
> take groups, the take comparison or Story sections. Links and file references in
> this document are not maintained.

This page merges four earlier documents (take-analysis, Clean Cut, take-group and
Story Cut operations). It describes the Core API as it exists; the tests named
here still run.

## What the Rough Cut still uses from this code

- `TakeAnalysisInput` and `TakeAnalysisConfiguration` are the frozen input of a
  Rough Cut request, and `beginTakeAnalysis` creates its `analysis_run`.
- The Rough Cut is stored as a `cut_variant` of kind `ai_clean` with the display
  name "AI Rough Cut", in the slot the mechanical Clean Cut used.
- `CleanCutPlan.identify` computes the plan hash for every cut.
- `cleanCut(at:id:)` and `cleanCutUtteranceStates` read any AI baseline.

Everything else below is reached only by tests, by the command-line tools, or by
old projects.

## Take analysis (ADR-079)

`ProjectTakeAnalysisCoordinator(store:client:)` performs one explicit
`analyze(at:configuration:)` request through a `TakeAnalysisClient`. The app
contains no implementation of that client; the GPT-5.6 Luna one was deleted.

The project needs a sealed current transcript for its confirmed sequence. The
coordinator saves a new run before calling the client. The client receives the
recognized text in order, which pairs of lines are eligible, and any clips whose
transcription is incomplete. It must judge intent and story progression across the
whole span of a group, not word overlap. Clip distance counts only clips strictly
between the earlier take's last clip and the later take's first clip.

A result with enough confidence, no progression, complete coverage and an explicit
preferred member becomes a take-selection recommendation. Uncertainty produces only
"Possible alternatives". Malformed output fails as a whole, with no partial groups.
All returned assessments are kept as evidence.

`takeAnalysisRuns(at:)` and `takeAnalysis(at:run:)` read saved runs.
`reviewTakeRecommendation(...)` records Ignore, reject, defer or reset as a review
event without changing the AI output. Analysis never changes source media, the
transcript, current pointers or existing cuts. Tests: `TakeAnalysisTests`, using
synthetic client output. See
[ADR-079](../decisions/ADR-079-versioned-take-analysis.md) and, for whole-passage
takes, [ADR-103](../decisions/ADR-103-passage-level-take-review.md).

## Mechanical Clean Cut (ADR-080)

`materializeCleanCut(at:run:)` turns a sealed take-analysis run into an immutable
plan. It starts from every active source range and removes only the exact ranges
of non-preferred lines in validated high-confidence take selections. Visual-only
spans, untranscribed material and uncertain alternatives stay in. A removal that
would overlap another line defers the whole group.

The snapshot holds the ordered ranges, total duration, a SHA-256 plan hash, the
originating run and a kept, selected or removed state per line. The hash covers
source IDs, fingerprints, source durations, range boundaries and order, so moving
a file does not change it. The cut, its ranges, the recommendation links and the
activation are written in one transaction; calling it again for the same run
returns the original plan. Tests: `CleanCutTests`. See
[ADR-080](../decisions/ADR-080-immutable-clean-cut-plans.md).

## Take groups (ADR-084)

In a project that has them, a confirmed group shows as its preferred line with a
badge such as "AI picked take 2 of 3". The take comparison section expands every
take in source order; **Play take** plays the original source.

- **Choose this take** keeps that line and removes the group's other members.
- **Group without changing the cut** confirms a "Possible alternatives" suggestion
  as a group without removing anything.
- **Ignore suggestion** dismisses one suggestion in one analysis run.
- **Add selected line to group** and **Remove take from group** change membership,
  not what is in the video. A group with fewer than two members dissolves.

A line cannot belong to two current groups. `editingReview(at:)` returns groups
and suggestions in the same snapshot as the cut; `editTakeGroup` takes a
`TakeGroupEdit`, the expected revision, the Creator pointer and the edit session.
Undo and redo restore membership and preference as well as the plan. Tests:
`TakeGroupEditingTests`, `PassageTakeTests`. See
[ADR-084](../decisions/ADR-084-creator-take-group-editing.md).

## Story Cut (ADR-083, deferred)

A Story Cut is a shorter proposal for a target length, derived from a Clean Cut as
a set of contiguous sections to remove. The app has no generation control and no
`StoryCutClient` implementation. A Story Cut saved by an earlier build appears in
the cut picker with a "Saved Story proposal" section, where **Restore section**
and **Remove section** create or update a Creator Cut as one undoable operation.

In Core, `ProjectStoryCutCoordinator.generate(at:cleanCutID:target:configuration:)`
sends the client the text in order, the kept durations and the target, never audio
or file paths. The result is committed as an immutable plan with its
recommendations. Unsafe sections, overlaps with visual context, uncertain coverage
and removals that undershoot the minimum are recorded but not applied; an
unreachable target returns the best supported proposal. `storyCut(at:id:)` reads a
result, and `setStorySectionIncluded` restores or removes one section. Tests:
`StoryCutTests`. See
[ADR-083](../decisions/ADR-083-explicit-story-cut-proposals.md) and
[ADR-085](../decisions/ADR-085-manual-section-context-edits.md).

## Adjust AI cut edges (ADR-105)

**Adjust AI cut edges…** in the review window changes the start and end of an AI
removal made by the bounded retake experiment. Only the `EasycutRetakes`
command-line tool writes those removals, so in a project made by the app the
control reports that there is nothing to adjust. See
[ADR-105](../decisions/ADR-105-development-retake-rough-cuts.md).
