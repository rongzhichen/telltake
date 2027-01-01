# ADR-121: Retire the per-utterance take analysis, take groups, Story Cut and the retake experiment

**Status:** Accepted, 2026-11-15 (approved by the author the day it was written).
Steps 1 to 4 of the order of work below are done. The author's manual check of a
real old project is still open.

## Context

The author decided on 2026-11-15 to retire this code. This ADR says how. The code as it stands is kept on the git
branch `archive/take-analysis-story-cut`.

Facts checked against the code on 2026-11-15:

- Since 2026-09-21 the app generates only the AI Rough Cut (ADR-107, ADR-113).
  Nothing in the app can create a take analysis, a take group, a mechanical Clean
  Cut, a Story Cut or a retake trim.
- Versions 1.0.0 and 1.0.1 never contained the generators. Only projects made by
  builds from before 2026-09-21 hold such data, and those are the author's own
  development projects.
- About 2,300 lines of source and 1,750 lines of tests exist only for these
  features: in `EasycutCore`, `EasycutMac`, `EasycutMedia`, `EasycutCloudDev` and
  the `EasycutRetakes` command-line tool.
- The old code is not cleanly separate. Four live paths touch it:
  1. Every Creator Cut edit records which inherited AI recommendations apply, and
     undo checks and restores those records
     (`CreatorCutPersistence.swift`, `ProjectPackageStore+EditHistory.swift`).
  2. Undo and redo restore take-group membership when an old edit recorded it.
  3. Loading the review window builds a take-group review and a Story snapshot for
     every cut (`ProjectPackageStore+EditingReview.swift`).
  4. The transcript table collapses take groups into one row
     (`TranscriptTableController.swift`).
- The shared test fixtures insert their AI cuts with SQL, so most tests do not
  depend on the old generators. Five test files that are about live features do
  and must be moved onto the Rough Cut path: `CreatorCutTests`,
  `LocalMP4ExportTests`, `AnalysisUsagePersistenceTests`,
  `ProjectTranscriptionTests` and `CutPreviewControllerTests`.

## Decision

### 1. Remove everything that creates or shows the old results

**App.** The take comparison and passage controls, the "Saved Story proposal"
section, **Adjust AI cut edges…**, **Possible retakes report…**, and the service
methods and strings behind them. The transcript table shows every line as its own
row.

**Core.** The take-analysis policy and coordinator, Clean Cut materialization,
Story Cut generation and plan validation, Story-section editing, take-group review
and editing, passage review and calibration, the possible-retakes report, analysis
history, and the retake chain, trim and development code.

**Elsewhere.** `AVFoundationRetakeBoundary` in `EasycutMedia`, `OpenAIRetakeClient`
in `EasycutCloudDev`, and the `EasycutRetakes` tool.

**Tests.** The twelve test files that test only these features. The five listed
above are changed to build their AI cut through the Rough Cut.

### 2. Keep what the Rough Cut and old projects need

- The Rough Cut's input and configuration types, the plan hash, and reading any AI
  baseline (`cleanCut(at:id:)`, `cleanCutUtteranceStates`).
- The word-span type the Rough Cut uses to trim a line, moved out of the passage
  file.
- **The bookkeeping inside the Creator Cut transaction and undo**: the
  inherited-recommendation records and the take-group evidence (paths 1 and 2
  above). It does nothing in a project made with 1.0.x, because such a project has
  no recommendations and no groups, and it is what keeps the edit history of an old
  project valid. It stays until a migration removes the old tables, if one ever
  does.

### 3. Do not change the database

No migration. The tables `take_group`, `take_group_candidate`,
`take_group_recommendation`, `ai_recommendation`, the `recommendation_*` tables,
`creator_take_group` and `creator_take_group_member` stay, and old rows stay in
them. Dropping them would mean rewriting every old project for no gain to anyone
using the app.

### 4. What an old project does afterwards

- It opens. Every saved cut, whether a mechanical Clean Cut, a Story Cut or a
  Creator Cut made from either, can still be selected, edited line by line,
  previewed, approved and exported, because a cut's content is its saved list of
  source ranges.
- It no longer shows take-group badges or collapsed groups, the take comparison,
  possible alternatives, Story sections, or cut-edge adjustment.
- Undo and redo still work on its Creator Cuts, including edits that were made as
  take-group, Story-section or cut-edge edits: undo restores the saved ranges.

### 5. Order of work

Each step ends with the full test suite passing and is its own commit.

1. **Fixture first.** Before deleting anything, use the current code to build a
   small project that contains a take analysis, a mechanical Clean Cut, a Story
   Cut, a Creator Cut with a take-group edit and a Story-section edit, and check it
   in as a test fixture with each cut's duration and plan hash recorded.
2. **App.** Remove the controls and the service methods.
3. **Core, tools and tests.** Remove the code listed in section 1 and move the five
   test files.
4. **Names.** In a separate commit, rename the Swift types the Rough Cut inherited
   (`TakeAnalysisInput`, `TextCleanup…`, `CleanCutSnapshot`) to say Rough Cut.
   Values stored in projects (`take_analysis`, `clean_analysis`, `ai_clean`) are
   not renamed; that would need a migration.

## Verification

- A test opens the fixture from step 1 after every later step and finds each cut
  with the same duration and plan hash, and undoes its last edit.
- `swift test --disable-sandbox` and `python3 scripts/check_schema.py` pass after
  every step.
- The author opens a backup copy of a real development project made before
  2026-09-21 in the new build and confirms that its cuts open, preview and undo.
  This is a manual check on private data and is recorded in the roadmap.

## Not part of this ADR

- The evaluation, dataset and reference-reconstruction code. It is kept (ADR-111)
  and moves to its own target separately.
- The Whisper-era clients in `EasycutCloudDev` and the
  `EasycutTranscriptionCompare` tool.
- **Load saved rough cut…**, which needs a folder made by `EasycutTextCleanup`. It
  is a developer control and should be hidden unless the app is started with a
  developer option; that is a separate small change.
- Dropping the unused tables.

## Alternatives considered

- **Keep a read-only display of take groups and Story sections.** It would keep
  about 600 lines and both of the hard dependencies (paths 3 and 4) to serve
  projects that only the author has.
- **Also remove the bookkeeping in the Creator Cut transaction.** It is the part
  most likely to break undo in an old project, and it costs little to keep.
- **Drop the tables in a migration.** See section 3.

## What this changes in earlier decisions

As the removal lands: ADR-079, ADR-080 (materialization only), ADR-084, ADR-085
(Story-section edits only), ADR-103 and ADR-105 become "Superseded by ADR-121";
ADR-083 stays Deferred with a note that its implementation was removed and a future
Story Cut starts from the Rough Cut's passages; `docs/how-it-works/legacy-analysis.md`
moves to `docs/history/`; the glossary's Legacy entries and the README's note on
old projects are updated.
