# Code architecture

## Package targets

Line counts are historical snapshots from November 15, 2026 unless dated separately.
The implementation notes below include the December changes.

One Swift package (`Package.swift`, Swift 6, macOS 13 or later).

| Target | Lines | What it is |
| --- | --- | --- |
| `EasycutCore` | 6,000 | The editing model and the SQLite project store. Imports no AppKit or AVFoundation |
| `EasycutMac` | 4,900 | The AppKit app: project window, review window, cloud settings, presentation layer |
| `EasycutMedia` | 2,000 | AVFoundation: inspection, audio extraction, line-end snapping, preview, export |
| `EasycutCloud` | 1,100 | Consent and keys, the one HTTP boundary, the Doubao client, the Rough Cut client |
| `EasycutCloudDev`, `EasycutCloudTestSupport` | 440 | Experiment-only provider clients and shared test doubles; not linked into the app |
| `EasycutEvaluation` | 3,100 (counted 2026-12-31) | Reference reconstruction (`Reference*`, seven files), the dataset registry (`Dataset*`, five) and scoring (`Evaluation*`, four). Since December 2026 also the hand-edit score (`HandEdit*`), the candidate local rules and their report (`LocalRule*`). Used by `EasycutReference`, by `EasycutTextCleanup` for its experiment table, and by tests; not linked into the app |
| Four command-line tools | 1,600 (counted 2026-12-31) | `EasycutTextCleanup`, `EasycutReference`, `EasycutTranscriptionCompare`, `EasycutTranscriptionBenchmark`: evaluation and experiments |

`EasycutCore` classified by who calls each file:

| Class | Lines | Files |
| --- | --- | --- |
| Live: reached from the app at runtime | 6,000 | Store base, clips and sequence, transcription, transcript review and corrections, the Rough Cut (`RoughCut*`, `AttemptSourceMapping`, `EnclosedGapRemoval`), Creator Cut editing and history, line ends, pause shortening, preview, export, backup. Also the input types in `RoughCutRequest.swift` and the plan hash in `CutPlanIdentity.swift` |
| Kept for projects from earlier builds (ADR-121) | 60 | `CreatorGroupEvidence`, plus the inherited-recommendation queries inside `CreatorCutPersistence` and undo |

The evaluation tooling that used to sit in Core (`Reference*`, `Dataset*`,
`Evaluation*`) and `ReferenceMediaAnalyzer` from `EasycutMedia` are now the
`EasycutEvaluation` target. It reaches Core only through the SQLite wrapper and the
date codec, which are `package`-visible for that purpose. The early seam
demonstration (`MinimalProjectWorkflow`, `WorkflowArtifacts`, `WorkflowClients`) was
deleted.

Names: the Swift code calls the AI Rough Cut `RoughCut…` and a saved AI cut
`AICut…`. Only the values stored in projects keep older words, such as the
`take_analysis` stage kind, the `clean_analysis` run kind and the `ai_clean` cut
kind ([the full list](rough-cut.md#names-you-will-meet-in-the-code)). The
take analysis, take groups and Story Cut were removed on 2026-11-15 (ADR-121;
[what they were](../history/legacy-analysis.md)).

Known gaps between the design below and the code, each in the roadmap backlog:

- "A completion from an older request must not overwrite a newer result" holds for
  the legacy Clean Cut but not for the Rough Cut, whose completion always becomes
  current (H7).
- Core is not fully provider-independent: the model name `gpt-5.6-sol`, the Doubao
  version string and some English display text live in Core.
- Some text a user can see still comes from Core, Media or Cloud in English and not
  from the string catalog: the AI usage and cost report, the reason a source clip is
  unavailable, system error descriptions, and the fallback wording of database and
  transcription-response errors.

The rest of this document is the September 2026 description of each piece, with
ticket numbers (EC-xx) from the completed v1 backlog.

## Current implementation

The repository is a Swift package with portable `EasycutCore`, a `CSQLite`
system-library bridge, an `EasycutMedia` AVFoundation adapter, and a small
native `EasycutMac` validation application. Local captured-plan rendering is
implemented. `EasycutCloud` holds the guarded Doubao and OpenAI adapters; live
integration (EC-19) is complete. See [cloud workflow](../workflows/cloud-processing-workflow.md).

- `EasycutCloud` owns the Keychain-backed user credential/consent gate, independent
  denial marker, single guarded HTTP boundary, the Doubao transcription client and
  strict Responses adapters. The Whisper-era transcription client, the raw
  transcription comparison client and the retake experiment client live in
  `EasycutCloudDev`, which only the command-line tools link; the app never ships them.
  `EasycutCloudTestSupport` holds the in-memory settings store and recording
  transports shared by both cloud test targets. The GPT-5.6 Luna take/Story analysis
  client was deleted on 2026-09-21; the app's only text model is Sol. The Core
  take-analysis and Story Cut types remain for saved projects (see
  `docs/roadmap.md`, Stage 1). Core is meant to be provider-independent (see the gaps listed above). The macOS composition root injects
  these into existing domain ports; Settings never starts inference automatically.
  The core's `TranscriptionAudioPreparationClient` is implemented by the local
  AVFoundation preparer, injected into the cloud transcription adapter. It compresses
  oversized extracted audio and only then chunks if needed, preserving absolute
  source offsets and silence (ADR-095). Cloud adapters never import AVFoundation.

- `LocalExport.swift` defines immutable export jobs, outputs, lifecycle and the
  local MP4 rendering port. `ProjectPackageStore+Export` atomically captures
  approved plans and manages durable outcomes using existing export tables.
  `AVFoundationMP4Renderer` shares source assembly with preview, preserves sample
  timestamps through H.264 or, for HDR and 10-bit sources, HEVC Main 10 with the
  source's colour tags (checklist E11), plus AAC audio; validates originals and output,
  and publishes without replacing files. Desktop export runs independently of editing. See
  [export workflow](preview-and-export.md) and ADR-091.

- `CutSpeed.swift` holds playback speed (ADR-123): the overall speed, the fast-forward
  spans, and `CutTimeline`, which lays a cut out as pieces in played time and maps
  between source time and played time. `ProjectPackageStore+Speed` has the three speed
  edits. `AVFoundationCutPreview` scales each piece in the one composition that the
  preview and `AVFoundationMP4Renderer` share, and leaves the sound of a piece faster
  than 2× out of it. The export makes the sound of a cut with speed itself:
  `ExportSpeedSound.swift` lays the sound out in runs of audio frames and
  `AudioTimeStretcher.swift` shortens sound without changing its pitch (WSOLA, plain
  Swift with Accelerate). In the app, `SpeedPresentation` holds the labels and the batch
  estimate, and `FastForwardGapsDialog` asks the batch question. See
  [editing](editing.md#speed) and
  [preview and export](preview-and-export.md#speed-in-the-preview-and-the-export).

- `Captions.swift` derives captions (ADR-125) from the lines, the saved words and a
  cut's `CutTimeline`: which words a partly kept line still shows, where long text is
  split, and each caption's time in played time. `SubRip.swift` writes and reads the
  subtitle file. `ProjectPackageStore+Captions` reads what the derivation needs in
  one read-only transaction; nothing about captions is saved with a cut. In the app,
  `CaptionPresentation` holds the file name and the status wording of
  **Export captions…**. See [captions](preview-and-export.md#captions).

- Captions on the video (ADR-125): `BurnedCaptions.swift` in Core holds the position,
  the style's numbers (`CaptionStyle`), which caption shows at a played time and
  whether a source can take burned-in captions. `0009_export_captions.sql` and
  `ProjectPackageStore+Export` save the captions of an export with its record.
  `CaptionBurnIn.swift` in Media draws a caption with Core Text, turns it into the
  stored frame's orientation and mixes it into the frame's Y'CbCr samples;
  `AVFoundationMP4Renderer` calls it when the plan carries captions. In the app,
  `CaptionOverlayView` draws the caption over the preview, `CaptionPreferences`
  remembers the choice for each project, and the review window has the **Captions**
  control. See [captions on the video](preview-and-export.md#captions-on-the-video).

- Music and loudness (ADR-127). In Core and free of AVFoundation: `CutSound.swift` holds the sound options of a
  cut, the gains (`SoundLevels`), the mix of one cut (`SoundMixPlan`) and the sample
  arithmetic (`SoundMix`); `MusicDucking.swift` holds the music's envelope and where
  a repeating track's frames fall (`MusicPlacement`); `Loudness.swift` is the
  BS.1770 loudness meter. `0010_music_and_loudness.sql` adds the tables,
  `ProjectPackageStore+Sound` has the four sound edits, the music file's place and
  the saved readings, and `ProjectSoundCoordinator.swift` holds the measuring port
  (`SoundMeasuringClient`) and the one entry point that measures and returns the
  mix. `ProjectExportCoordinator` calls it before it renders. In Media:
  `AVFoundationSoundMeasurer.swift` reads clips and music for the meter and inspects
  a chosen music file, `PCMSoundReader.swift` is the 16-bit reader shared by the
  speed sound, the measuring and the music, and `ExportMixedSound.swift` adds each
  clip's gain and the music to the voice that `ExportSpeedSound.swift` makes;
  `AVFoundationMP4Renderer` uses it when the plan carries a mix. The preview:
  `PreviewSoundMix.swift` in Core is the pure rule that turns a mix into the
  volumes a player can take, and `AVFoundationCutPreview.swift` adds the music as a
  second sound track and sets those volumes as an audio mix on the player item.
  `ReusableMusicCheck` (in `AVFoundationSoundMeasurer.swift`) says whether a music
  file is still the project's file without reading an unchanged file twice. In the
  app, `SoundPresentation.swift` holds the wording of the controls,
  `ReviewButtonState` their enabling rules, `DesktopProjectService` one call per
  store call, `CutPreviewController` measures before it prepares a preview, and the
  review window has the music control, **Music level** and **Level voice**. See
  [editing](editing.md#music-and-voice-levelling) and
  [preview and export](preview-and-export.md#music-and-loudness).

- Cutting by hand (ADR-126). `LineWords.swift` in Core holds the one definition of
  usable word timing, shared with captions, which words a cut keeps (the midpoint
  rule) and the stretch a run of words stands for. `WordRunEdit.swift` holds the
  errors and `ProjectWordCoordinator`, which has the stretch snapped to video
  frames by an `UtteranceBoundaryClient` and commits it; `ProjectPackageStore+Words`
  reads the words and writes the edit in one Creator transaction.
  `ProjectPackageStore+FullRecording` makes the full-recording baseline of **Start
  without AI** with no request and says whether the baseline in use is one. In the
  app, `WordRunPresentation` holds the picking rule and the wording of **Remove
  words…**, `WordRunDialog` lays out the word buttons, and `StartWithoutAI` holds
  when that control is enabled and what the windows say about a full recording.
  See [removing words](editing.md#removing-words-inside-a-line) and
  [starting without AI](editing.md#starting-without-ai).

- `TranscriptReview.swift` projects chronological utterance and curated visual-context
  rows with readiness and source-playback gates. The store's transcript-review
  extension reads a consistent SQLite snapshot; `TranscriptReviewWindow` provides
  a desktop viewer and revalidated, bounded source playback (ADR-078), with
  whole-utterance Creator editing added by EC-08. The state of every line under
  the AI cut (`aiCutLineStates`), which every review read and every edit needs, is
  read in five queries whatever the number of lines
  (`aiCutLineStatesUseAFixedNumberOfQueries`). In the table, a row's height is
  measured once for its text, the text column's width and the text size and then
  kept (`TranscriptTableController.measuredHeights`), so typing in the search field
  lays out no text again (`searchDoesNotMeasureRowsAgain`).
- `ProjectStoreIO.swift` dispatches synchronous project database and cache work
  onto a dedicated serial queue for async coordinators and the desktop service.
  A second queue (`runBesideStore`) is for long reads of files outside the
  database; nothing on it opens the database.
- `ProjectPackageStore+TranscriptCorrections.swift` saves complete sealed overlay
  snapshots, validates transcript-scoped provenance, and atomically advances the
  optimistic display pointer. Transcript review reads recognized/display text and
  the correction revision together; desktop correction/revert controls do not
  mutate cut history or analysis (ADR-087).
- Corrected-text requests freeze their full text/overlay context in take-stage
  evidence, then reuse Clean materialization and request-ordered activation.
  `AnalysisHistory.swift` groups Clean requests and their Story/Creator derivatives;
  editing review exposes earlier current-context cuts without changing selection
  pointers. Desktop provider injection and Previous analysis controls implement
  the EC-14 workflow (ADR-088); the desktop composition root wires the live providers.
- `RoughCutRequest.swift` holds the frozen request input and configuration
  types that the AI Rough Cut uses (`RoughCutInput`, `RoughCutConfiguration`).
  The take-analysis policy and coordinator were removed by ADR-121.
- `CutPlanIdentity.swift` computes the versioned plan hash for every cut
  (`CutPlanIdentity.identify`). The store's AI cut extension
  (`ProjectPackageStore+AICut.swift`) reads any AI baseline and holds
  `activateAICut`, the rule that only the newest finished request becomes
  current. Mechanical Clean Cut generation was removed by ADR-121.
- `CreatorCut.swift` supplies immutable editing snapshots and whole-range algebra.
  `CreatorCutPersistence.swift` validates ancestry, inherited recommendations and
  plan identity; the store's Creator Cut extension owns atomic first-edit forking,
  current group seeding, recommendation overrides, approval invalidation and
  append-only provenance. Desktop controls invoke it through `ProjectStoreIO`.
  EC-12 extends this transaction to Story sections and visible context rows,
  resolved from the authoritative transcript snapshot, with range-based row
  inclusion and the existing version-1 undo evidence (ADR-085).
  See [Creator Cut operations](editing.md) and ADR-081.
- `EditHistory.swift` resolves per-cut undo/redo stacks from append-only provenance;
  the store's edit-history extension manages explicit UI sessions and atomic inverse
  operations. Ordinary edits and reversal share materialized-plan/provenance writers.
  Current-state reads do not replay history (ADR-082).
- `UtteranceBoundary.swift` owns the endpoint-only shape policy and asynchronous
  validation/commit coordinator. `AVFoundationBoundaryClient` validates original
  identity, output sample timing (including edit lists) and decoded PCM coverage
  off the UI executor. The Creator transaction rechecks the inspected sequence and
  location snapshot and writes version-1 reversible evidence (ADR-086).
- `CreatorGroupEvidence.swift` is what remains of take-group editing: the group
  evidence that Creator Cut edits and undo carry so that a project made by an
  earlier build keeps a valid edit history (ADR-121). It does nothing in a
  project made with 1.0.x.
- `ProjectTranscriptionCoordinator.swift` is EC-04's durable service workflow,
  using dedicated audio-only extraction/transcription ports. The store's
  transcription extensions persist progress, sealed transcripts, explicit clip
  coverage, and cleanup ownership. `AVFoundationAudioExtractor` supplies local
  audio extraction. See [transcription operations](transcription.md).
- `ProjectPackageModels.swift` defines project identities and current-state pointers.
- `ProjectPackageStore.swift` implements package creation, explicit opening and
  migration, plus non-mutating reads for ordinary commands and read-only packages.
  `state.sqlite` is canonical: when `manifest.json` is missing or cannot be decoded
  and the database holds exactly one project, opening rebuilds the manifest from
  the database. A read never writes, so it fails with an error that says to open
  the project in the app. A manifest that names another project is still an error.
- `ProjectRecovery.swift` creates canonical-only backups through SQLite's online
  backup API, then verifies standalone rollback-journal storage. It projects
  disposable-cache and export-reference status using read-only, streaming file
  identity checks. Desktop open/Recovery status revalidates originals through the
  existing coordinator; no recovery check reconstructs edits or starts processing.
  The report reads every export and cached audio file in full. The app makes it with
  `recoveryReportBesideEdits`: the rows that name the files are read on the store
  queue, the files are read beside it, and the rows are read once more; if they
  changed meanwhile the files are read again for the new rows. So an edit or a
  running export does not wait for the report, and the report still describes one
  state of the project (`recoveryReportLeavesTheStoreQueueFree`,
  `recoveryReportFollowsRowsThatChangedMeanwhile`).
  See [recovery workflow](../guide/backup-and-recovery.md) and ADR-092.
- `SQLiteDatabase.swift` owns read/write and read-only SQLite connections,
  transaction primitives, foreign-key enforcement, and a bounded busy timeout.
- `RecordingSequence.swift` exposes immutable source and sequence snapshots;
  `ProjectPackageStore+Sequence.swift` owns atomic import, membership revision,
  confirmation, and history reads. Media descriptors come from an inspection adapter;
  import alone never marks a location validated (ADR-074).
- `ProjectPackageStore+SequenceReturn.swift` lists the earlier confirmed sequences
  that have a sealed transcript and returns the project to one of them by moving
  the current-state pointers in one transaction (ADR-122;
  [how it works](editing.md#returning-to-earlier-clips)). Nothing is copied or
  re-run.
- `Resources/` bundles the numbered migration contract; `Tests/` verifies seams and package behavior.
- In `EasycutEvaluation`, `DatasetRegistry.swift` and its withdrawal, annotation, and manifest extensions
  implement EC-18A's operator-facing corpus boundary. A separate registry database
  enforces cross-project creator/source isolation; controlled artifacts have
  purpose-specific consent and deletion tracking. See [registry operations](../dataset-registry.md).
- Also in `EasycutEvaluation`, `EvaluationReport.swift`, `EvaluationScoring.swift`, `EvaluationSecondaryMetrics.swift`
  and `EvaluationReviewClock.swift` implement EC-18's offline operator reports and
  monotonic review-event measurement. Reports read reviewed frozen labels within
  the registry's authorization transaction; no telemetry, automatic enrollment or
  uncontrolled report storage is added. Real held-out measurement is still pending.
- `SourceRelinking.swift` validates candidate identity and exposes source-range
  availability checks; `ProjectPackageStore+Relinking.swift` updates locations
  and appends audit events transactionally (ADR-075). The desktop app refreshes
  remembered sources on open and offers a selected-clip relink action.
- `EasycutMedia/AVFoundationMediaInspector.swift` reads local movie identity,
  timing, dimensions, orientation, and audio properties, including a complete
  SHA-256 fingerprint. Blocking sample reads and hashing run on a dedicated queue,
  outside Swift's cooperative executor. Since migration 7 it also records the video
  codec, bit depth and colour tags (`VideoFormat`).
  `runBlocking`, which all synchronous AVFoundation work of the module goes through,
  lets at most six operations run at once (`blockingOperationLimit`); further callers
  wait without holding a thread. A reader that waits for a sample holds one dispatch
  thread and Core Media needs up to two more to produce the sample, and the system
  stops making dispatch threads at 64 blocked ones, so about forty readers at once
  stopped the whole process for good. Sixty inspections asked for at once now finish
  (`manyInspectionsAtOnceFinish`, `blockingOperationsAreBounded`). Which files are
  read in full, and when, is in
  [preview and export](preview-and-export.md#when-a-clip-file-is-read-in-full).
- `EasycutMac` separates window orchestration (`ProjectWindow`, `TranscriptReviewWindow`),
  layout (`ReviewWorkspaceLayout`), table and playback controllers, and package commands;
  it delegates import, revision and confirmation rules to the core coordinator. A
  presentation layer (`ReviewPresentation`, `ErrorPresentation`, `CompatibilityPresentation`)
  turns Core codes and errors into plain-language text through the string catalog
  in `Resources/Localizable.xcstrings`, which holds every string in English and
  Simplified Chinese. `scripts/sync_string_catalog.py` keeps it in step with the code
  and writes the two files the app ships, `Resources/en.lproj/Localizable.strings` and
  `Resources/zh-Hans.lproj/Localizable.strings`. No
  code decides anything by reading an English sentence: text saved in projects, such as
  a transcription review note, a Rough Cut reason or a cut's name, is turned into a
  typed value in one place in Core (`TranscriptionReviewNote`,
  `RoughCutReviewIssue.Code`, `StoredCutName`) and worded by the presentation layer;
  `ReviewDiagnostics` logs and reports failures as codes without paths or
  transcript text. `scripts/build_macos_app.sh`, `scripts/smoke_app.sh` and
  `scripts/notarize_app.sh` package, check and notarize `dist/telltake.app`.
  `StudioTheme.swift` holds the colours, each with a light and a dark value, so the
  windows follow the system appearance. `FileKinds.swift` holds the pure rules for
  files: which kinds each file panel offers, which dropped files add clips, and where
  a dragged clip lands (`ClipReorder`). `ReviewShortcut.swift` holds the pure mapping
  from a key to an action of the review window, the window class that hands it key
  presses, and the names the windows remember their frames under (`WindowFrames`).
  `Tests/EasycutMacTests/WindowSnapshotTests.swift` can write pictures of the windows
  for a person to look at.

These are useful foundations: platform UI does not own the domain, interfaces are
small, dependency injection makes fixtures practical, and SQLite writes have a
transaction boundary. Whole-utterance and take-group editing and undo/redo are implemented;
preview approval, local export, backup and recovery (ADR-092) and durable
transcription progress (ADR-110) are implemented.

## Recommended boundaries

`EasycutReference` is the EC-20 local operator executable. It links only
`EasycutEvaluation` (and through it core and media), not cloud. `ReferenceReconstruction` owns deterministic matching proposals;
`ReferenceReport` validates versioned source/final ranges and explicit review
history. `ReferenceMediaAnalyzer` owns presentation-timed PCM descriptors and
rotated video samples. The command writes a private JSON report and local HTML
review artifact, separate from project packages and the dataset registry. See
[reference reconstruction](../evaluation/reference-reconstruction.md).

`ReferenceVisualResolver` searches audio-compatible source/time hypotheses at a
fixed proposed rate and compares nine-frame sequences without importing platform
media APIs. `ReferenceMediaAnalyzer.images` batches presentation-timed frames;
the executable orchestrates those reads. Versioned reports retain compared
alternatives and conservative temporal evidence, never automatic human approval.

Grow toward four responsibilities inside one repository. This is a code organization
proposal; do not create empty frameworks or refactor the working package merely to
match a diagram. Extract targets when the corresponding implementation is introduced.

```text
Sources/
  EasycutCore/          portable values, editing rules, commands, service ports
    Domain/            source ranges, sequence, transcript, groups, cuts, approval
    Application/       confirm, analyze, edit, undo, approve, request export
    Ports/             persistence and external-operation interfaces
  EasycutPersistence/  SQLite, migrations, package IO, transaction repositories
  EasycutMedia/        Apple media inspection, extraction, preview, rendering
  EasycutCloud/        transcription/analysis providers and artifact cleanup
  EasycutMac/          application entry point, UI state, composition root
Tests/
  EasycutCoreTests/
  EasycutPersistenceTests/
  EasycutIntegrationTests/
```

The core owns its service contracts. Persistence/media/cloud implement them and
can depend on core values; the core must not depend on those concrete adapters.
The application composition root constructs adapters and supplies them to services.
Keep database rows, provider SDK objects, local bookmarks, and UI models at their
respective boundaries. Typed project snapshots returned to callers should not expose
raw database handles or require UI code to coordinate SQL transactions.

SQLite currently lives in EasycutCore. That is manageable at this size, but before
platform/provider code grows, move persistence to its own target and relocate package
integration tests with it. Keep one Swift package unless an actual distribution or
build requirement justifies more. ADR-072's Sendable/async seams remain the baseline;
blocking database/media work should run outside the cooperative executor and UI path.

## Design the workflow around durable commands

The application uses explicit commands, not a one-shot workflow:
confirm sequence, request transcription, seal/activate analysis, request Story Cut,
apply creator edit, undo/redo, approve preview, request export. Each command has a
clear expected revision and atomic state transition. A UI event requests a command;
it does not advance durable state optimistically without the transaction succeeding.

An edit transaction owns group state, selected ranges, revision, duration/hash,
recommendation application/review, approval invalidation, and append-only provenance.
Avoid independent repositories that each commit a fragment of one user action.
A narrow editing-store port can commit the validated aggregate update atomically.
Retain current state and history separately; do not reconstruct the open project
by replaying every edit.

Use immutable job inputs and persisted attempts for long-running work. Provider work
runs outside a database transaction; successful output is validated and committed
with a revision/context check. A completion from an older request may be retained in
history but must not overwrite the currently selected newer result. Cancellation,
retry, cleanup, and failures are explicit job states, not ad hoc UI flags. No paid
request is retried automatically; an explicit retry reuses saved checkpoints (ADR-094,
ADR-110).

## Make rendering consume a real plan

The current RenderRequest contains original media references and an AnalysisArtifact.
That proves the seam but does not represent the product contract. Rendering should
receive a validated immutable ordered plan of clip IDs and source ranges, a plan hash,
compatible output settings, and resolved access to the required media. It should not
interpret transcripts, choose takes, or query whichever mutable cut happens to be
current. Export uses its persisted snapshot; preview uses the selected cut plan.

Keep IDs strongly typed, and extend that discipline to validated media ranges,
duration ranges, revisions, and lifecycle transitions as those slices are built.
Do not create a Swift model per SQL table by default: domain values should express
editing rules, while storage mapping handles relational layout.

## Verification strategy

EC-15 adds `CutPreviewSnapshot` and continuous playback coverage in EasycutCore.
`ProjectPackageStore+CutPreview` reads persisted range plans and transactionally
records preview completion and explicit approval separately from AI baselines.
EasycutMedia assembles revalidated originals into an AVFoundation composition;
the desktop `CutPreviewPlayback` owns player observers, coverage and cleanup.
See [preview workflow](preview-and-export.md) and [ADR-089](../decisions/ADR-089-plan-preview-and-approval.md).

- Core fixtures test editing semantics and conservative failure behavior.
- Real SQLite package tests verify migrations, rollback, reopen, relationships,
  source identity preservation, and complete atomic edits.
- Adapter integration fixtures verify actual media properties and resulting ranges.
- Live sessions exercise transcription, the Rough Cut, editing and export on real
  recordings; that evidence lives in local project data, not in the repository.
- EC-18 evaluates quality on authorized held-out recordings, separately from unit tests.
