# Architecture decision index

## Authority and conflicts

1. Accepted ADRs govern their explicit scope. ADR-073 reconciles the review conflicts
   and amends the earlier decisions listed there; an explicit amendment or supersession
   takes precedence over the affected clause. A later date alone is not an override.
2. The original project context and [product brief](../product-brief.md) summarize the adopted v1 behavior. Historical
   Proposed ADRs are requirements only where incorporated into that baseline or an
   Accepted ADR. Unadopted clauses and open questions remain proposals.
3. The [glossary](../glossary.md) owns vocabulary, not an alternative product behavior. The SQLite
   catalog and ordered migrations implement persistence; they cannot silently change
   product rules. The roadmap sequences work and cannot expand or weaken acceptance.
4. Surface any remaining disagreement before implementing the affected behavior.
   Record the resolution in an explicit ADR amendment, then update summaries and tickets.

Keep historical IDs stable. Mark answered questions with links to their resolution;
do not leave them listed as unresolved. Update this index when adding or changing an ADR.
The current implementation and recommended module boundaries are in
[code architecture](../how-it-works/architecture.md).

## Current pipeline

The original transcription and rough-cut pipeline follows these decisions:
[ADR-106](ADR-106-doubao-transcription-review-evidence.md) (Doubao Turbo transcription
with review-only acoustic evidence) → [ADR-110](ADR-110-transcription-progress-and-concurrency.md)
(saved per-clip progress and bounded concurrency) → [ADR-107](ADR-107-continuous-text-rough-cut.md)
(the AI Rough Cut from transcript text with GPT-5.6 Sol) → [ADR-109](ADR-109-enclosed-gap-default-removal.md)
(default removal of gaps enclosed by removed speech) → [ADR-108](ADR-108-manual-pause-shortening.md)
(manual pause shortening and join review) → [ADR-089](ADR-089-plan-preview-and-approval.md) and
[ADR-091](ADR-091-captured-local-mp4-exports.md) (approval and captured-plan export). [ADR-128](ADR-128-approval-without-a-full-viewing.md) permits approval after a partial preview. HDR and 10-bit sources follow [ADR-112](ADR-112-hdr-and-10-bit-export.md).
The storage, editing, consent and distribution decisions behind these are in the first
table below. Not every Accepted ADR is run by the app: the second table lists the ones
that are implemented but not reached.

Version 1.1.0 adds [speed](ADR-123-playback-speed.md), [captions](ADR-125-captions.md),
[manual cuts](ADR-126-cutting-by-hand.md) and [music and voice levels](ADR-127-music-and-loudness.md).
[ADR-129](ADR-129-one-command-from-clips-to-a-rough-cut.md) combines sequence confirmation,
transcription and the rough-cut request into one command.

## How to read this index

Three tables, most useful first:

1. **Decisions that govern today**: what the shipped app does, grouped by stage.
2. **Implemented but not run by the shipped app**: code or tools that exist but
   that the app does not reach.
3. **Historical proposals**: ADR-001 to ADR-071, grouped by theme.

Each ADR file states its own status with one of these words: Proposed (written and
waiting for the author's approval); Accepted;
Accepted; not run by the shipped app; Superseded by ADR-N; Superseded in part by
ADR-N; Deferred; Proposed (historical). The status column below is copied from
the file. A dated note under a file's status says what changed after it was
written; the original decision text is left as it was.

## Decisions that govern today

These are in force, in whole or (where the status says so) in part. They describe what the shipped app does, or for ADR-111 where it goes next.

| Stage | ADR | Decision in one line | Status | Amended, superseded or overtaken by |
| --- | --- | --- | --- | --- |
| Direction | [ADR-121](ADR-121-retire-take-analysis-and-story-cut.md) | Removed everything that created or showed take analysis, take groups, Story Cut and retake trims; kept the Creator Cut bookkeeping and the database tables so projects from earlier builds still open, edit and undo | Accepted, 2026-11-15 | none |
| Direction | [ADR-122](ADR-122-return-to-earlier-clips.md) | A project can return to an earlier confirmed clip sequence and the transcript and cuts made for it; nothing is copied or re-run | Accepted, 2026-12-31; not yet read by the author | none |
| Direction | [ADR-123](ADR-123-playback-speed.md) | Playback speed is part of the cut: an overall speed and fast-forward for no-speech rows, as a layer over the ranges, covered by the plan hash | Accepted, 2026-12-31; not yet read by the author | none |
| Direction | [ADR-124](ADR-124-cost-work-before-paid-experiments.md) | Ask before every paid rough-cut request; a compact reply format and local rules exist only as measured experiments; cheaper settings are prepared but run only when the author says so | Accepted, 2026-12-31; not yet read by the author | none |
| Direction | [ADR-125](ADR-125-captions.md) | Captions come from the transcript: a subtitle file for any cut, and burned-in text for SDR exports | Accepted, 2026-12-31; not yet read by the author; implemented | none |
| Direction | [ADR-126](ADR-126-cutting-by-hand.md) | The creator can remove words inside a line where word timing is trustworthy, and can edit from a keep-everything baseline without an AI Rough Cut | Accepted, 2026-12-31; not yet read by the author; implemented | none |
| Direction | [ADR-127](ADR-127-music-and-loudness.md) | One background music track that ducks under speech, and one loudness gain per clip for the voice | Accepted, 2026-12-31; not yet read by the author; implemented | none |
| Direction | [ADR-128](ADR-128-approval-without-a-full-viewing.md) | A cut can be approved and exported without watching all of it; the app says what was not watched and each export records it | Accepted, 2026-12-31; not yet read by the author; implemented | ADR-089 (amends) |
| Direction | [ADR-129](ADR-129-one-command-from-clips-to-a-rough-cut.md) | One command in the project window confirms the clip order, transcribes, requests the AI Rough Cut and opens the review window, after one question | Accepted, 2026-12-31; not yet read by the author; implemented | none |
| Direction | [ADR-111](ADR-111-product-direction-after-v1.md) | After v1: finish storytelling videos inside Telltake (speed, captions, cutting by hand, music), no automatic filler-word or silence removal, under $5 per user per month, measured against hand edits | Accepted, 2026-11-15 (author's direction) | none |
| Platform and name | [ADR-019](ADR-019-platform-surface-evaluation.md) | Evaluate iPhone-first and macOS-first against the real creator workflow | Accepted | ADR-111 |
| Platform and name | [ADR-117](ADR-117-telltake-name-easycut-identifiers.md) | The product is named Telltake; module names, settings keys and the `.easycut` extension keep the Easycut name | Accepted, recorded 2026-11-15; renamed 2026-09-21, identifiers set | none |
| Runtime and storage | [ADR-049](ADR-049-project-package-format.md) | Use a portable `.easycut` project package | Accepted | ADR-073 |
| Runtime and storage | [ADR-072](ADR-072-portable-core-runtime-and-test-seams.md) | A portable Swift 6 core behind small client protocols, with no UI or media framework inside it | Accepted | ADR-074, ADR-093 |
| Runtime and storage | [ADR-073](ADR-073-review-contract-clarifications.md) | Run and pointer lifecycle, approval of the exact plan, export snapshot. Its Story-parent and take-group clauses now matter only for saved legacy data, and its evaluation gate has not been run | Accepted | ADR-090 |
| Runtime and storage | [ADR-092](ADR-092-canonical-backup-and-recovery.md) | Backup copies canonical state only; recovery inspection never changes a project | Accepted | none |
| Runtime and storage | [ADR-114](ADR-114-single-project-store-queue.md) | All project database work runs on one queue; no write-ahead logging while each call opens its own connection | Accepted, recorded 2026-11-15; decided and implemented 2026-09-21 | none |
| Import and media | [ADR-074](ADR-074-recording-sequence-import.md) | Import, reorder and confirm the clip sequence as deterministic, atomic commands | Accepted | none |
| Import and media | [ADR-075](ADR-075-source-relink-validation.md) | A relinked clip must match the recorded fingerprint and media facts exactly | Accepted | none |
| Import and media | [ADR-090](ADR-090-camera-recording-compatibility.md) | Accept camera spatial audio through a stereo fallback, and variable frame timing | Accepted | ADR-112 |
| Transcription | [ADR-077](ADR-077-durable-transcription.md) | Audio-only transcription that is saved durably, with explicit retry and recorded coverage | Accepted | ADR-093, ADR-106, ADR-110 |
| Transcription | [ADR-106](ADR-106-doubao-transcription-review-evidence.md) | Transcribe with Doubao Turbo, trust the provider's timing, keep the raw response and review notes | Accepted, 2026-09-19 | ADR-110 |
| Transcription | [ADR-110](ADR-110-transcription-progress-and-concurrency.md) | Up to two Doubao requests at once, progress saved per clip, Stop keeps finished clips | Accepted and implemented, 2026-09-19 (Point 8) | none |
| Rough cut | [ADR-107](ADR-107-continuous-text-rough-cut.md) | AI Rough Cut: the whole transcript goes to the model, kept passages are validated against the saved text, and anything that cannot be placed is kept and marked Needs review | Accepted, 2026-09-19 | ADR-109, ADR-111 |
| Rough cut | [ADR-109](ADR-109-enclosed-gap-default-removal.md) | A gap enclosed by two fully removed lines is removed by default, with a warning and a restore | Accepted, 2026-09-19 | none |
| Review and editing | [ADR-078](ADR-078-transcript-review.md) | A chronological transcript review with playable source rows | Accepted | ADR-109 |
| Review and editing | [ADR-081](ADR-081-creator-utterance-edits.md) | The first manual edit forks a Creator Cut; the AI baseline stays unchanged | Accepted | none |
| Review and editing | [ADR-082](ADR-082-persistent-edit-reversal.md) | Undo and redo are new append-only operations; redo is scoped to the editing session | Accepted | ADR-084, ADR-120 |
| Review and editing | [ADR-085](ADR-085-manual-section-context-edits.md) | Creator edits to no-speech rows, and to Story sections in saved Story cuts | Accepted | none |
| Review and editing | [ADR-086](ADR-086-conservative-boundary-adjustments.md) | Line ends are adjusted only at the two ends of a line and snapped to real frames | Accepted | ADR-090 |
| Review and editing | [ADR-087](ADR-087-sealed-transcript-corrections.md) | Text corrections are sealed overlay snapshots; timing never changes | Accepted | none |
| Review and editing | [ADR-088](ADR-088-corrected-text-reanalysis-history.md) | Reanalysis is explicit and never merges into an existing Creator Cut. It now produces a new AI Rough Cut | Accepted | ADR-107 |
| Review and editing | [ADR-108](ADR-108-manual-pause-shortening.md) | Pause shortening is manual, one no-speech row at a time, and reversible | Accepted, 2026-09-19 | none |
| Review and editing | [ADR-101](ADR-101-transcript-preview-workspace.md) | Review workspace with search and adjustable text size. Its 58/42 transcript-left layout was replaced | Superseded in part by ADR-119 | ADR-119 |
| Review and editing | [ADR-119](ADR-119-review-workspace-1-0-1.md) | 1.0.1 workspace: preview left, transcript grouped by clip, one shared theme | Accepted, recorded 2026-11-15; decided and implemented 2026-09-22 | none |
| Review and editing | [ADR-120](ADR-120-edit-session-required.md) | Every Creator edit requires an open edit session | Accepted, recorded 2026-11-15; decided and implemented 2026-09-21 | none |
| Preview and export | [ADR-089](ADR-089-plan-preview-and-approval.md) | Full-cut preview with coverage tracking; approval is explicit and bound to the exact plan | Accepted | ADR-128 |
| Preview and export | [ADR-091](ADR-091-captured-local-mp4-exports.md) | Export renders the captured approved plan to a new MP4 from the original clips | Accepted | ADR-112 |
| Preview and export | [ADR-112](ADR-112-hdr-and-10-bit-export.md) | HDR and 10-bit sources export as 10-bit HEVC with the source's colour tags; HDR and SDR are never mixed in one sequence | Accepted, recorded 2026-11-15; decided and implemented 2026-09-22 | none |
| Cloud consent, keys and usage | [ADR-093](ADR-093-user-level-cloud-processing-consent.md) | One user-level agreement to cloud processing, revocable in Settings. The providers it names are historical | Accepted | ADR-100, ADR-106, ADR-107 |
| Cloud consent, keys and usage | [ADR-094](ADR-094-cloud-credentials-and-test-integration.md) | Keys in the Keychain, an independent denial marker, no automatic retries. The model names it lists are historical | Accepted | ADR-095, ADR-100, ADR-106, ADR-113 |
| Cloud consent, keys and usage | [ADR-102](ADR-102-compact-analysis-and-usage-accounting.md) | Token usage and a cost estimate are saved for every text request. Its compact Luna transport was deleted | Superseded in part by ADR-113 | ADR-103, ADR-113 |
| Cloud consent, keys and usage | [ADR-113](ADR-113-remove-luna-client-and-separate-dev-clients.md) | The Luna analysis client is removed; Whisper and experiment clients live in `EasycutCloudDev`, outside the app | Accepted, recorded 2026-11-15; decided and implemented 2026-09-21 | none |
| Interface language | [ADR-115](ADR-115-english-string-catalog.md) | English is the source UI language through a string catalog; Core returns codes, not sentences | Accepted, recorded 2026-11-15; language decided 2026-09-20, | none |
| Distribution | [ADR-116](ADR-116-ad-hoc-signed-distribution.md) | 1.0 ships as an ad-hoc signed DMG that is not notarized | Accepted, recorded 2026-11-15; decided 2026-09-22 (pre-publish | none |
| Distribution | [ADR-118](ADR-118-hosting-and-source-terms.md) | Private repository with source-available terms; site on Cloudflare Pages, downloads on R2 | Accepted, recorded 2026-11-15; decided 2026-09-22 (pre-publish | none |

## Implemented but not run by the shipped app, or since removed

The code or the tool exists. The app either cannot reach it or reaches it only for projects made by earlier builds.

| ADR | Decision in one line | Status | What remains | Amended, superseded or overtaken by |
| --- | --- | --- | --- | --- |
| [ADR-076](ADR-076-dataset-registry.md) | Dataset consent registry for evaluation recordings | Accepted; tooling, not the app | Kept for the roadmap's measurement stage; no caller outside tests | none |
| [ADR-099](ADR-099-local-reference-cut-reconstruction.md) | Rebuild a person's final cut from the raw clips, locally (`EasycutReference`) | Accepted; tooling, not the app | Command-line tool; the roadmap's measurement stage builds on it | none |
| [ADR-079](ADR-079-versioned-take-analysis.md) | Pairwise take analysis with thresholds | Superseded by ADR-121 | Code removed 2026-11-15; kept on the branch `archive/take-analysis-story-cut` | ADR-121 |
| [ADR-084](ADR-084-creator-take-group-editing.md) | Take-group editing | Superseded by ADR-121 | Code removed 2026-11-15; kept on the branch `archive/take-analysis-story-cut` | ADR-121 |
| [ADR-103](ADR-103-passage-level-take-review.md) | Passage-level take review | Superseded by ADR-121 | Code removed 2026-11-15; kept on the branch `archive/take-analysis-story-cut` | ADR-121 |
| [ADR-080](ADR-080-immutable-clean-cut-plans.md) | Mechanical Clean Cut plans | Superseded in part by ADR-107 | The AI Rough Cut now fills the same slot; the plan-hash and immutability rules still apply | ADR-107 |
| [ADR-083](ADR-083-explicit-story-cut-proposals.md) | Story Cut proposals for a target duration | Deferred | Deferred from v1 and not on the roadmap; saved proposals stay reviewable | ADR-111 |
| [ADR-100](ADR-100-cost-sensitive-text-analysis-model.md) | GPT-5.6 Luna for take and Story analysis | Superseded by ADR-107 | The app's only text model is GPT-5.6 Sol; ADR-111 reopens the model choice | ADR-102, ADR-107, ADR-113 |
| [ADR-105](ADR-105-development-retake-rough-cuts.md) | Development-only retake cuts with adjustable cut edges | Superseded by ADR-121 | Code removed 2026-11-15; kept on the branch `archive/take-analysis-story-cut` | ADR-121 |
| [ADR-095](ADR-095-timeline-preserving-cloud-audio-chunks.md) | Compress and chunk audio for the Whisper upload limit | Superseded by ADR-106 | Whisper client only, in `EasycutCloudDev` | ADR-106 |
| [ADR-096](ADR-096-conservative-zero-duration-alignment.md) | Keep segments whose words have zero duration (Whisper) | Superseded by ADR-106 | Whisper client only | ADR-104, ADR-106 |
| [ADR-097](ADR-097-conservative-zero-duration-segments.md) | Keep text at zero-duration segment boundaries (Whisper) | Superseded by ADR-106 | Whisper client only | ADR-106 |
| [ADR-098](ADR-098-complete-text-alignment-fallback.md) | Keep complete segment text when word timing cannot be assigned (Whisper) | Superseded by ADR-106 | Whisper client only | ADR-104, ADR-106 |
| [ADR-104](ADR-104-localized-alignment-and-passage-calibration.md) | Whisper v6 localized alignment; passage calibration | Superseded by ADR-106 | The "latest completed take" prior survives in ADR-107's prompt | ADR-106 |

## Historical proposals (ADR-001 to ADR-071)

Dated 2026-08-17 to 2026-08-27, before the implementation ADRs (ADR-072 onward). Except ADR-019 and ADR-049, which are Accepted and listed in the first table, they are proposals. A proposal is a requirement only where an Accepted ADR or `CONTEXT.md` incorporates it.

Four early ADRs are still relied on directly and should be read as live: ADR-019 (the only Accepted platform decision), ADR-030 (purpose-specific consent, cited by ADR-093), ADR-049 (the project package layout) and ADR-054 (the source-inspection cache in its 2026-09-18 section, cited by ADR-089).

Nineteen of these files still end with an "Open questions" section (ADR-001 to ADR-012, ADR-014, ADR-020, ADR-021, ADR-028, ADR-029, ADR-034 and ADR-049). Many of those questions were answered by later ADRs without a link back; treat the sections as history, not as open work.

| Theme | What happened to it |
| --- | --- |
| Product wedge, scope and speech matrix | Incorporated into `CONTEXT.md` and the product brief. ADR-111 widens the goal beyond the rough-cut accelerator of ADR-002. |
| Automation boundary and precision-first cleanup | Overtaken by ADR-107 and ADR-109 for the AI Rough Cut. ADR-023's rule of keeping content when uncertain lives on in ADR-107's validation. |
| Story Cut and target duration | Built as ADR-083 and ADR-085, then deferred from v1. Not run and not on the roadmap. |
| Cut variants, chronology, provenance and undo | In force through ADR-080 to ADR-082 and ADR-086. ADR-017 (source chronology) is restated only in `CONTEXT.md`. |
| Editing unit | Utterance-first editing is in force. The clause that pauses and gaps are not editing objects was overtaken by ADR-108 and ADR-109, and ADR-111 plans word-level deletion by the creator. |
| Take detection and take groups | Built as ADR-079, ADR-084 and ADR-103. No longer run by the app. |
| Recording sequence and clips | In force through ADR-074. ADR-066 (one recording session per project) is restated only in `CONTEXT.md`. |
| Analysis runs and recommendations | Run versioning and history are in force through ADR-073 and ADR-088. Recommendation review and dismissal (ADR-070, ADR-071) serve only the take analysis that is no longer run. |
| Transcript versions and corrections | In force through ADR-077, ADR-087 and ADR-088. ADR-068 is restated only in `CONTEXT.md`. |
| No-speech spans | ADR-061 is in force through ADR-085. ADR-109 narrowed ADR-060 and changed ADR-062. |
| Package, persistence, relink and export | In force through ADR-075, ADR-091 and ADR-092. ADR-049 (Accepted) is in the first table. ADR-054 still carries the inspection-cache rule. |
| Cloud privacy and progress | In force through ADR-077, ADR-093, ADR-094, ADR-106 and ADR-110. |
| Evaluation and consent | The registry was built (ADR-076). No evaluation has been run. ADR-030 is still cited by ADR-093. |
| Platform | The macOS phase is built; the iPhone phase is not, and ADR-111 leaves it unplanned. ADR-019 (Accepted) is in the first table. |

| Theme | ADR | Decision in one line | Status | Amended, superseded or overtaken by |
| --- | --- | --- | --- | --- |
| Product wedge, scope and speech matrix | [ADR-001](ADR-001-initial-product-wedge.md) | Start with transcript-first rough-cut editing for Chinese storytelling creators | Proposed (historical) | none |
| Product wedge, scope and speech matrix | [ADR-002](ADR-002-v1-success-and-scope.md) | Define v1 as a reviewable rough-cut accelerator | Proposed (historical) | ADR-111 |
| Product wedge, scope and speech matrix | [ADR-005](ADR-005-launch-speech-matrix.md) | Launch with Mandarin-first single-speaker recordings | Proposed (historical) | none |
| Automation boundary and precision-first cleanup | [ADR-003](ADR-003-reversible-automation-boundary.md) | Automate high-confidence mechanical cleanup, suggest creative edits | Proposed (historical) | ADR-107 |
| Automation boundary and precision-first cleanup | [ADR-023](ADR-023-conservative-degradation-on-uncertainty.md) | Degrade conservatively when analysis is uncertain | Proposed (historical) | none |
| Automation boundary and precision-first cleanup | [ADR-028](ADR-028-precision-first-clean-cut-evaluation.md) | Evaluate AI Clean Cut with precision-first safety metrics | Proposed (historical) | ADR-073, ADR-107 |
| Story Cut and target duration | [ADR-004](ADR-004-target-duration-suggestions.md) | Suggest story-level cuts to reach a target duration | Proposed (historical) | none |
| Story Cut and target duration | [ADR-010](ADR-010-two-cut-review-model.md) | Review a complete story cut against a clean-cut baseline | Proposed (historical) | none |
| Story Cut and target duration | [ADR-015](ADR-015-contiguous-story-sections.md) | Restrict v1 story removals to contiguous utterance ranges | Proposed (historical) | none |
| Story Cut and target duration | [ADR-016](ADR-016-target-duration-range.md) | Use a target duration range for story-cut generation | Proposed (historical) | none |
| Story Cut and target duration | [ADR-025](ADR-025-explicit-story-cut-generation.md) | Generate the AI Story Cut only after explicit target input | Proposed (historical) | none |
| Story Cut and target duration | [ADR-026](ADR-026-prefilled-target-range.md) | Prefill the Story Cut target with 3–5 minutes | Proposed (historical) | none |
| Story Cut and target duration | [ADR-027](ADR-027-best-effort-story-cut-targets.md) | Prefer the best coherent Story Cut when the target is unattainable | Proposed (historical) | none |
| Cut variants, chronology, provenance and undo | [ADR-011](ADR-011-simple-cut-variant-model.md) | Preserve two AI baselines and one creator working cut | Proposed (historical) | none |
| Cut variants, chronology, provenance and undo | [ADR-017](ADR-017-preserve-source-chronology.md) | Keep v1 edits in original chronological order | Proposed (historical) | none |
| Cut variants, chronology, provenance and undo | [ADR-043](ADR-043-visible-excluded-transcript-content.md) | Keep excluded content visible and reversible | Proposed (historical) | none |
| Cut variants, chronology, provenance and undo | [ADR-063](ADR-063-materialized-cut-plans-with-provenance.md) | Persist resolved cut plans alongside edit provenance | Proposed (historical) | ADR-073 |
| Cut variants, chronology, provenance and undo | [ADR-064](ADR-064-append-only-edit-operations.md) | Store edit operations as append-only provenance | Proposed (historical) | none |
| Cut variants, chronology, provenance and undo | [ADR-065](ADR-065-persistent-undo-session-redo.md) | Persist undo history and scope redo to the editing session | Proposed (historical) | none |
| Editing unit | [ADR-007](ADR-007-utterance-first-transcript-editing.md) | Use utterances for creator edits and words for alignment | Proposed (historical) | ADR-108, ADR-109 |
| Editing unit | [ADR-012](ADR-012-conservative-pause-removal.md) | Remove only restart-associated pauses automatically | Superseded by ADR-014 | ADR-014 |
| Editing unit | [ADR-013](ADR-013-separate-optional-cleanup-candidates.md) | Keep uncertain mechanical candidates separate from story cuts | Superseded by ADR-014 | ADR-014 |
| Editing unit | [ADR-014](ADR-014-utterance-centric-v1-model.md) | Keep the v1 editing model utterance-centric | Proposed (historical) | ADR-073, ADR-108, ADR-109 |
| Editing unit | [ADR-033](ADR-033-transcript-first-with-read-only-timeline.md) | Keep editing transcript-first with read-only timeline context | Proposed (historical) | none |
| Take detection and take groups | [ADR-008](ADR-008-local-alternative-take-detection.md) | Focus v1 take detection on local retries | Superseded by ADR-034 | ADR-034 |
| Take detection and take groups | [ADR-009](ADR-009-collapsed-take-groups-with-visible-decisions.md) | Collapse take groups while exposing the AI decision | Proposed (historical) | none |
| Take detection and take groups | [ADR-034](ADR-034-cross-file-recording-sequence-take-detection.md) | Define local take detection over the ordered recording sequence | Proposed (historical) | ADR-103 |
| Take detection and take groups | [ADR-037](ADR-037-conservative-progression-boundaries.md) | Treat uncertain story progression as a group boundary | Proposed (historical) | none |
| Take detection and take groups | [ADR-038](ADR-038-non-applied-possible-alternatives.md) | Surface uncertain repeats as non-applied suggestions | Proposed (historical) | none |
| Take detection and take groups | [ADR-039](ADR-039-possible-alternatives-review-ui.md) | Keep Possible alternatives separate until creator confirmation | Proposed (historical) | none |
| Take detection and take groups | [ADR-040](ADR-040-creator-confirmed-take-groups.md) | Mark creator-confirmed take groups distinctly | Proposed (historical) | none |
| Take detection and take groups | [ADR-041](ADR-041-multi-candidate-take-groups.md) | Support multiple candidates per take group | Proposed (historical) | ADR-103 |
| Take detection and take groups | [ADR-042](ADR-042-editable-creator-take-groups.md) | Let creators edit take-group membership | Proposed (historical) | ADR-073 |
| Take detection and take groups | [ADR-044](ADR-044-configurable-sequence-distance-guardrail.md) | Use sequence distance only as a candidate-search guardrail | Proposed (historical) | ADR-103 |
| Take detection and take groups | [ADR-045](ADR-045-internal-take-search-configuration.md) | Keep take-search guardrails internal in v1 | Proposed (historical) | ADR-073 |
| Recording sequence and clips | [ADR-035](ADR-035-confirmed-recording-sequence.md) | Infer clip order, then freeze a creator-confirmed sequence | Proposed (historical) | ADR-074 |
| Recording sequence and clips | [ADR-036](ADR-036-nondestructive-clip-inclusion.md) | Make source-clip inclusion nondestructive | Proposed (historical) | none |
| Recording sequence and clips | [ADR-066](ADR-066-one-recording-session-per-project.md) | Scope each v1 project to one recording session | Proposed (historical) | none |
| Recording sequence and clips | [ADR-067](ADR-067-immutable-source-clips-separate-membership.md) | Keep source clips immutable and sequence membership separate | Proposed (historical) | ADR-074 |
| Analysis runs and recommendations | [ADR-046](ADR-046-versioned-analysis-runs.md) | Preserve prior results across reanalysis | Proposed (historical) | ADR-073 |
| Analysis runs and recommendations | [ADR-047](ADR-047-newest-analysis-default.md) | Show the newest successful analysis by default | Proposed (historical) | ADR-073 |
| Analysis runs and recommendations | [ADR-048](ADR-048-no-cross-run-creator-cut-merge.md) | Do not merge analysis runs into Creator Cuts in v1 | Proposed (historical) | ADR-073 |
| Analysis runs and recommendations | [ADR-069](ADR-069-immutable-analysis-output-per-run.md) | Keep AI analysis outputs immutable per run | Proposed (historical) | none |
| Analysis runs and recommendations | [ADR-070](ADR-070-persist-unaccepted-recommendations.md) | Persist unaccepted AI recommendations | Proposed (historical) | none |
| Analysis runs and recommendations | [ADR-071](ADR-071-persist-recommendation-dismissals.md) | Persist recommendation dismissals per analysis run | Proposed (historical) | none |
| Transcript versions and corrections | [ADR-056](ADR-056-immutable-transcription-versions.md) | Preserve transcription results as immutable versions | Proposed (historical) | none |
| Transcript versions and corrections | [ADR-057](ADR-057-transcript-correction-overlays.md) | Store creator transcript corrections as overlays | Proposed (historical) | none |
| Transcript versions and corrections | [ADR-058](ADR-058-explicit-reanalysis-after-text-correction.md) | Require explicit reanalysis after transcript correction | Proposed (historical) | none |
| Transcript versions and corrections | [ADR-059](ADR-059-reanalyze-all-current-corrections.md) | Use all current text corrections for corrected-text reanalysis | Proposed (historical) | none |
| Transcript versions and corrections | [ADR-068](ADR-068-version-scoped-utterance-identities.md) | Scope utterance identities to transcription versions | Proposed (historical) | none |
| No-speech spans | [ADR-060](ADR-060-preserve-visual-only-spans.md) | Preserve standalone visual-only spans by default | Proposed (historical) | ADR-109 |
| No-speech spans | [ADR-061](ADR-061-manual-removal-of-visual-only-spans.md) | Allow explicit manual removal of visual-only spans | Proposed (historical) | none |
| No-speech spans | [ADR-062](ADR-062-curated-non-speech-context-rows.md) | Show curated non-speech context rows | Proposed (historical) | ADR-109 |
| Package, persistence, relink and export | [ADR-018](ADR-018-local-mp4-export.md) | Export one locally rendered MP4 for v1 | Proposed (historical) | ADR-073 |
| Package, persistence, relink and export | [ADR-021](ADR-021-reopenable-portable-projects.md) | Persist a reopenable, portable edit-state project | Proposed (historical) | none |
| Package, persistence, relink and export | [ADR-050](ADR-050-sqlite-canonical-project-state.md) | Make SQLite the canonical project-state store | Proposed (historical) | none |
| Package, persistence, relink and export | [ADR-051](ADR-051-durable-project-backup-boundary.md) | Back up canonical state, not caches | Proposed (historical) | none |
| Package, persistence, relink and export | [ADR-052](ADR-052-review-only-with-missing-source-media.md) | Open projects in review-only mode when source clips are missing | Proposed (historical) | none |
| Package, persistence, relink and export | [ADR-053](ADR-053-partial-source-relinking.md) | Allow partial inspection during source relinking | Proposed (historical) | none |
| Package, persistence, relink and export | [ADR-054](ADR-054-strong-source-relink-validation.md) | Validate relinked clips with strong source identity | Proposed (historical) | none |
| Package, persistence, relink and export | [ADR-055](ADR-055-external-export-files-by-default.md) | Keep rendered exports external by default | Proposed (historical) | none |
| Cloud privacy and progress | [ADR-006](ADR-006-data-minimizing-cloud-processing.md) | Use cloud intelligence with stage-specific data minimization | Proposed (historical) | none |
| Cloud privacy and progress | [ADR-022](ADR-022-default-cloud-deletion.md) | Delete cloud processing artifacts by default | Proposed (historical) | none |
| Cloud privacy and progress | [ADR-024](ADR-024-progressive-processing-results.md) | Expose processing stages progressively | Proposed (historical) | none |
| Evaluation and consent | [ADR-029](ADR-029-real-recording-evaluation-corpus.md) | Evaluate on consented real creator recordings | Proposed (historical) | ADR-073 |
| Evaluation and consent | [ADR-030](ADR-030-purpose-specific-data-consent.md) | Separate evaluation consent from improvement consent | Proposed (historical) | ADR-073 |
| Evaluation and consent | [ADR-031](ADR-031-creator-cuts-as-feedback-not-ground-truth.md) | Treat Creator Cut changes as feedback by default | Proposed (historical) | ADR-073 |
| Evaluation and consent | [ADR-032](ADR-032-active-review-time-as-primary-kpi.md) | Use active creator review time as the primary success metric | Proposed (historical) | ADR-073 |
| Platform | [ADR-020](ADR-020-phased-platform-strategy.md) | Build and validate on macOS, target iPhone for creators | Proposed (historical) | none |
