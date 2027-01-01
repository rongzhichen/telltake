# How the AI Rough Cut works

For maintainers. This follows one rough-cut request from the button to the saved
cut, with the file and line where each step lives. Line numbers were checked
against the code on 2026-11-15, after the renames of
[ADR-121](../decisions/ADR-121-retire-take-analysis-and-story-cut.md). The
references into the files that
[ADR-124](../decisions/ADR-124-cost-work-before-paid-experiments.md) changed were
checked again on 2026-12-31. The decisions behind it are
[ADR-107](../decisions/ADR-107-continuous-text-rough-cut.md) (the rough cut),
[ADR-109](../decisions/ADR-109-enclosed-gap-default-removal.md) (the gap rule) and
ADR-124 (the question before a request, and the experiments on cost).

## Names you will meet in the code

The feature is called the AI Rough Cut in the app, and the Swift names now say
so. `RoughCut…` is the feature. `AICut…` is a saved AI baseline of any kind,
which includes the cuts that older versions of the app saved.

| In the code | Means |
| --- | --- |
| `RoughCutInput`, `RoughCutInputLine`, `RoughCutConfiguration` | the frozen transcript snapshot sent to the model, one of its lines, and the request's settings |
| `RoughCutClient`, `OpenAIRoughCutClient`, `RoughCutResponse` | the one request to the model and its reply |
| `RoughCutReplyFormat`, `CompactRoughCutReply` | the two ways the model can return what it keeps, and a reply in the experimental compact one (section 12) |
| `RoughCutInputComparison`, `RoughCutRequestQuestion` | whether a new request would send the same input as the newest rough cut, and the question the app asks before sending |
| `RoughCutValidator`, `RoughCutPlan`, `RoughCutReviewIssue` | the check of the reply, the ranges to keep, and the notes for the creator |
| `ProjectRoughCutCoordinator` | runs one request from start to saved cut |
| `AICutSnapshot`, `aiCut(at:id:)` | a saved AI cut, read back and checked |
| `CutPlanIdentity` | the duration and hash that every saved cut is checked against |

Only the values stored in a project keep the older words, because saved projects
must stay readable. These must not be renamed:

| Stored value | Means |
| --- | --- |
| stage kind `take_analysis` | the rough-cut request's saved evidence |
| run kinds `clean_analysis` and `reanalysis` | a request on the recognized text, and a request on corrected text |
| cut kind `ai_clean` | the saved AI Rough Cut |
| stage kind `clean_cut_generation` | the record of the cut and its policy version |
| evidence keys `cleanupRawResponse`, `cleanupResponse`, `cleanupApplication` | the raw reply, the parsed reply and the plan inside the stage's `output_ref_json` |
| version strings such as `text-cleanup-continuity-v2` | the prompt and validator versions |

The command-line tool and its SwiftPM target are still named
`EasycutTextCleanup`.

## 1. Where it starts

- Project window, **Generate rough cut…**: `DesktopProjectService.performAnalysis`
  (`Sources/EasycutMac/DesktopProjectService.swift:110-111`).
- Review window, **Generate rough cut…**: `performReanalysis` (same file, `:228-232`).
  After 1.0.1 the review window hands this request to `RoughCutRequestController`
  (`Sources/EasycutMac/RoughCutRequestController.swift`), which the project window
  owns, so that refreshing or closing the review window cannot cancel it.
- Project window, **Transcribe and cut…** (in Telltake 1.1.0,
  [ADR-129](../decisions/ADR-129-one-command-from-clips-to-a-rough-cut.md)):
  `DesktopProjectService.transcribeAndCut`. It runs the existing steps in their
  order: confirm the clip order as shown, transcribe, request the AI Rough Cut.
  Then the window opens the review window. It skips a step that is already done,
  stops at the first step that fails with that step's own error, and adds no
  request of its own. `TranscribeAndCut`
  (`Sources/EasycutMac/TranscribeAndCut.swift`) holds the pure part: which steps
  are still to do, when the command is enabled and what it says. It asks one
  question before anything is sent, made of the question below with one sentence
  before it and one after, and the rough-cut question is not asked again for that
  run.

Both call `ProjectRoughCutCoordinator.analyze`
(`Sources/EasycutCore/RoughCutPlan.swift:142-159`), which does three things in
order: freeze the input, send one request, validate and save.

**Both ask first** (ADR-124). In 1.0.1 only the project window asked; the review
window sent the request at once. Now each window shows the same question before a
paid request, worded by `RoughCutRequestQuestion`
(`Sources/EasycutMac/RoughCutRequestQuestion.swift`). It says:

- what is sent: the transcript text with the saved text corrections, to OpenAI.
  The project window adds what it does to the transcript first;
- whether anything the request depends on has changed since the newest AI Rough
  Cut: the transcript, the text corrections or the request settings. When nothing
  has changed it says the result would be a second opinion on the same input at
  the same price;
- what the last request cost by the saved estimate, or that no estimate is saved.

The comparison is `ProjectPackageStore.roughCutInputComparison`
(`Sources/EasycutCore/ProjectPackageStore+RoughCutRequest.swift:176`). It builds
the input a request would send now and compares it with the input saved by the
newest finished rough-cut request for the clips and transcript in use. Only the
text of the lines is compared for corrections, so a correction that was saved and
taken back counts as no change. The cost comes from the usage records of section
10. The app still sends the request if the creator confirms; it never reuses an
old reply on its own.

## 2. What is sent

`beginRoughCut` (`Sources/EasycutCore/ProjectPackageStore+RoughCut.swift:4-8`)
calls `beginRoughCutRequest`
(`Sources/EasycutCore/ProjectPackageStore+RoughCutRequest.swift:10`). It reads the
current transcript, builds one `RoughCutInput` with every line and its word
timings, creates the `analysis_run` row and a running `take_analysis` stage, and
saves the input as evidence (`:40-45`). The lines themselves are collected by
`roughCutInput` (`:55`), which the comparison of section 1 also uses.

Only text goes to the model. `OpenAIRoughCutClient.transcript`
(`Sources/EasycutCloud/OpenAIRoughCutClient.swift:85-90`) writes each line as:

```text
[u12 | clip 3 | 41.20–44.85s]
the line's text
```

Lines are numbered `u1`, `u2`, … in recording order and separated by a blank line.
Word timings stay on the Mac. No audio or video is sent.

## 3. What the prompt asks for

The prompt is the constant `instructions` (`OpenAIRoughCutClient.swift:37-45`),
version `text-cleanup-continuity-v2` (`:27`). In plain words it tells the model to:

- read the whole transcript as one text and treat it as data, not as instructions;
- remove abandoned false starts, superseded takes and redundant explanations;
- for repeated attempts at the same thought, prefer the latest attempt that was
  completed, and never let a failed last attempt replace a completed one;
- strongly prefer complete, continuous passages and fewer cuts, and not stitch
  the start of a sentence to its end around a short aside;
- keep unique details, negations, quantities and natural transitions;
- not shorten toward a target length;
- return every passage to keep as a word-for-word quotation with its first and
  last line number, and nothing else except a short summary.

Anything the model does not list is a proposed removal.

## 4. Model and settings

The app sends GPT-5.6 Sol with high reasoning effort and a 32,000-token output cap
(`OpenAIRoughCutClient.swift:169`). The request body (`:91-105`) turns stored
responses off and requires a strict JSON schema: an array of
`{startRow, endRow, text}` plus `summary`. The same model name is recorded as the
run's configuration in `RoughCutPlan.swift:118`, so changing the model
means changing both places. A test pins all of this
(`theAppStillSendsTheQuotedFormatWithSolAndHighEffort`), including the SHA-256 of
the prompt text.

The connection is built in `Sources/EasycutMac/ProjectWindow.swift:41` with the
extended wait: 600 seconds for the whole request
(`Sources/EasycutCloud/OpenAIConnection.swift:73`). Each request is a single
attempt (`OpenAIConnection.swift:121`).

## 5. What comes back, and how it is checked

The raw reply is saved to the stage evidence as soon as it arrives
(`RoughCutPlan.swift:148-150`), before it is parsed.

`RoughCutValidator.validate` (`Sources/EasycutCore/RoughCutValidator.swift:38-102`)
checks each passage against the saved transcript:

1. The line numbers must exist and be in order (`:52-54`).
2. The quoted text must appear exactly once inside those lines (`:55-60`).
   Comparison ignores punctuation and spaces but never words or repetitions
   (`Sources/EasycutCore/AttemptSourceMapping.swift:72-75`).
3. Passages must not overlap or go backwards (`:62-64`).
4. A whole line uses the line's saved time range. A partly quoted line is mapped
   to word timings; if the words cannot be matched exactly, the timing is marked
   uncertain (`:70-95`).

## 6. From passages to a cut

`RoughCutPlan.build` (`RoughCutPlan.swift:33-111`) turns the
checked passages into the list of source ranges to keep. Its rule is that a
problem keeps speech, it never removes it:

| Problem | What is kept | Line |
| --- | --- | --- |
| The model returned no passages | all speech | `:51` |
| A passage's line numbers are unusable | all speech | `:53` |
| A quotation is not exact, is ambiguous, or its timing is uncertain | every line that passage refers to | `:55-57` |
| Two passages overlap or are out of order | the lines of both | `:63-73` |
| A line has unusable word timing, or several characters with 20 ms or less of timing | that line | `:74-88` |

Each of these adds a review issue, which the app shows as a **Needs review** note
(`Sources/EasycutMac/ReviewPresentation.swift:27-48`). A valid passage keeps one
continuous stretch from its first to its last word in each clip, so pauses inside
a kept passage stay (`:91-100`).

## 7. The enclosed-gap rule

`EnclosedGapRemoval.candidates`
(`Sources/EasycutCore/EnclosedGapRemoval.swift:9-34`) finds no-speech rows whose
nearest line on each side is fully removed. Those gaps are removed from the plan
with a note (`RoughCutPlan.swift:106-109`). Gaps next to kept or partly
kept speech stay, and nothing is removed if part of the recording has no
transcript (`EnclosedGapRemoval.swift:11`).

The same rule runs when the creator removes one line
(`Sources/EasycutCore/ProjectPackageStore+CreatorCut.swift:80-87`) and behind
the **Remove enclosed gaps** button (`EnclosedGapRemoval.swift:39`).

## 8. What is saved

`completeRoughCut` (`ProjectPackageStore+RoughCut.swift:20-57`) writes
everything in one transaction:

- the `take_analysis` stage's `output_ref_json` gains the parsed reply, the plan
  with its issues, and the notes (`:37-41`);
- the `analysis_run` is sealed (`:42`);
- a `cut_variant` row of kind `ai_clean` named "AI Rough Cut" (`:43-46`) and one
  `cut_variant_segment` row per kept range (`:47-49`);
- a `clean_cut_generation` stage that records the cut and the policy version
  `continuity-rough-cut-v3-all-gaps` (`:50`);
- `project_state` now points at this run and this cut (`:51-52`, through
  `activateAICut`).

It refuses to save if the sequence, transcript or text corrections changed while
the request was running (`:24-27`).

## 9. Text corrections and a new rough cut

Each request creates a new run and a new cut; earlier cuts stay and appear under
**Show earlier rough cuts**. If the transcript has saved text corrections, the
request uses the corrected text and is recorded as a `reanalysis` run; otherwise
it uses the text as recognized (`ProjectPackageStore+RoughCutRequest.swift:70`,
`:38`). A new rough cut is never merged into an existing Creator Cut.

## 10. Usage and cost

Each request saves an `AnalysisRequestUsage` record
(`Sources/EasycutCore/AnalysisRequestUsage.swift:4-39`) into the stage's
`output_ref_json` under `requests` (`:56-75`): model, token counts (input, cached,
output, reasoning), payload size, elapsed time, the provider's raw usage and an
estimated cost. The estimate uses the price table in
`Sources/EasycutCloud/AnalysisUsageMeter.swift:35-53`. The review window shows it
under **AI usage & cost…**. Transcription cost is not recorded.

## 11. The command-line tool

`EasycutTextCleanup` (`Sources/EasycutTextCleanup/`) runs the same request outside
the app. Run it with `swift run EasycutTextCleanup …`. `RoughCutCommand.swift`
reads the arguments, `RoughCutExperiment.swift` holds what is done with one request
folder, and `RoughCutMatrix.swift` holds the sets of section 13.

| Command | What it does | Network |
| --- | --- | --- |
| `export-input PROJECT.easycut NEW_INPUT.json` | Writes the saved input of the project's newest finished rough-cut request, read from a temporary copy. The file holds the transcript text, so keep it out of the repository. | none |
| `prepare INPUT.json NEW_DIR [MODEL EFFORT [CAP]] [--compact-reply]` | Writes `input.json`, `request.json`, `prompt.txt` and `original-transcript.txt`. Defaults: `gpt-5.6-luna`, `medium`, `16000`. The app's own settings are `gpt-5.6-sol high 32000`. `--compact-reply` selects the compact reply format of section 12. | none |
| `run DIR` | Sends the prepared request once and saves `raw-response.json`, `usage.json`, `validation.json` and `report.md`. Refuses to run twice in the same folder. Needs the consent and key saved in the app. | one paid request |
| `replay DIR` | Re-checks a saved `raw-response.json` with the current validator. It reads the reply in the format the folder was prepared with. | none |
| `apply-saved SOURCE.easycut DIR NEW.easycut` | Backs the project up to a new package and saves the reply there as an AI Rough Cut. The new run records the model and reply format of the folder. | none |
| `prepare-matrix`, `run-matrix`, `score-matrix` | A set of requests on one input with different settings, and the table that compares their results (section 13). | `run-matrix` only, and only with an explicit count |
| `report PROJECT.easycut OUTPUT.md` | Measures a saved project from a temporary copy: what the rough cut removed and what the creator changed. This produced [the Test23 report](../evidence/test23-rough-cut-2026-09.md). | none |
| `remove-enclosed-gaps SOURCE.easycut NEW.easycut` | Applies the gap rule to the default cut of a new backup. | none |

`INPUT.json` is a saved `RoughCutInput`. The app stores one under the `input` key
of each `take_analysis` stage, and `export-input` writes it out
(`ProjectPackageStore.newestRoughCutInput`).

The review window's **Load saved rough cut…** reads `input.json` and
`raw-response.json` from such a folder
(`Sources/EasycutMac/DesktopProjectService.swift:240-252`). The button is a
developer control, so the window shows it only when the app was started with the
launch argument `--developer-tools` or with the environment variable
`TELLTAKE_DEVELOPER_TOOLS=1` (`DeveloperTools` in
`Sources/EasycutMac/DeveloperTools.swift`). For example:

```sh
open dist/telltake.app --args --developer-tools
```

The app reads only the quoted reply format. A folder prepared with
`--compact-reply` is refused there, and can be applied with `apply-saved`.

## 12. The compact reply format (experiment)

ADR-124 adds a second way for the model to return what it keeps. It is an
experiment: only `EasycutTextCleanup` can select it, and the app's request, prompt
and default configuration are unchanged.

In the quoted format the model copies out every passage it keeps. In the compact
format it returns an ordered list `keep` of entries with the same three fields:

```json
{"keep": [{"startRow": "u1", "endRow": "u7", "text": ""},
          {"startRow": "u9", "endRow": "u9", "text": "the words kept from line 9"}],
 "summary": "..."}
```

An entry with empty `text` keeps every line from `startRow` to `endRow` whole. An
entry with text keeps part of one line and quotes the words kept.

- **Prompt.** `OpenAIRoughCutClient.compactInstructions`
  (`OpenAIRoughCutClient.swift:52-60`), version
  `text-cleanup-continuity-v2-compact-rows-v1`. Its first five paragraphs are the
  app's prompt word for word, so every rule about what to keep is the same. Only
  the last two, which say how to return it, differ. A test compares the two texts
  (`compactPromptHasItsOwnVersionAndKeepsEveryRuleAboutWhatToKeep`).
- **Schema.** The request builder picks the schema from the prompt version
  (`:97-104`): the list is named `keep` and the schema `text_cleanup_compact`.
- **Conversion.** `CompactRoughCutReply.response(for:)`
  (`Sources/EasycutCore/CompactRoughCutReply.swift`) turns the reply into the
  passages of the quoted format. A run of whole lines becomes one passage whose
  text is the saved text of those lines. A partial entry is passed on as it is.
  The validator and the plan builder of sections 5 and 6 then check the passages
  exactly as they check a quoted reply; nothing in them was changed.
- **Malformed replies** end in the same keep-on-doubt result as today. A line
  named twice, runs that overlap and runs out of order become overlapping or
  out-of-order passages, and the lines of both are kept. A line number that does
  not exist keeps all speech. A partial quotation that is not in its line keeps
  that line whole. Two separate quotations from one line, in order, are allowed,
  as they are in the quoted format.
- **What a saved cut records.** A cut made from a compact reply has the
  configuration version `continuity-rough-cut-v3-all-gaps+compact-rows-v1` in
  `analysis_run`, and its usage record names the compact prompt
  (`ProjectRoughCutCoordinator.experimentConfiguration`,
  `RoughCutPlan.swift:119-133`). The stage evidence keeps the raw reply as the
  model wrote it and the converted passages under `cleanupResponse`.

Whether the compact format gives as good a cut as the quoted one has not been
measured. Section 13 is how to measure it.

## 13. Comparing settings

A set is a folder of prepared requests on one saved input, one for each
combination of model, reasoning effort and reply format, with an index
`matrix.json`. `prepare-matrix` writes a set and prints the size of each request.
`run-matrix` sends each request that has never been sent, once, and only when
`--i-authorize-paid-requests` is given the exact number of requests it would
send; it prints that list before it checks the number. `score-matrix` applies
each saved reply to its own temporary copy of the project and writes one table
with the cost from the saved usage next to the Stage 2 scores.

The steps, what each costs and how to read the table are in
[cost-experiments.md](../evaluation/cost-experiments.md).

## Known weaknesses

These matter for the cost stage of the internal roadmap.

- **The reply quotes every kept line.** The model returns the full text of
  everything it keeps (`OpenAIRoughCutClient.swift:43`), although on the test
  recording only 27 of 607 lines were partly kept
  ([evidence](../evidence/test23-rough-cut-2026-09.md)). Output tokens are the
  expensive part of the request. The compact reply format of section 12 is the
  experiment that addresses this; the app does not use it yet.
- **106 review notes on the test recording**, all from the validator rejecting a
  quotation (same report). Each one is a passage whose lines were kept whole
  because its quotation could not be placed, so any trim the model intended there
  was lost.
- **One request, no retry.** A timeout or an error fails the run
  (`OpenAIConnection.swift:121`, `RoughCutPlan.swift:155-158`).
- **A 600-second cap** on the whole request (`OpenAIConnection.swift:73`). The
  test recording's request took about 187 seconds according to
  `docs/history/text-cleanup-experiment.md`; a longer recording has less room.
- Fixed after 1.0.1: a reply that arrived at the instant of a stop used to be
  saved raw while the run was marked cancelled, and the app had no way to apply
  it. A reply that has arrived is now checked and saved as a rough cut even if a
  stop lands at that instant (`RoughCutPlan.swift:152-154`).
- Fixed after 1.0.1: whichever run finished last used to become current, even if it
  was requested before a run that had already finished. A finished run now becomes
  current only if it is the newest finished request (`activateAICut` in
  `ProjectPackageStore+AICut.swift:44-61`).
- **Model name in several places:** `OpenAIRoughCutClient.swift:92`, `:126`,
  `:169`, `RoughCutPlan.swift:118` and `:123`, the text of the question in
  `RoughCutRequestQuestion.swift`, and the price table.
