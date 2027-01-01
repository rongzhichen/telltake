# Telltake documentation

## Using Telltake 1.1.0

- [Review window](guide/review-window.md) covers transcript edits, speed, captions, music and approval.
- [Backup and recovery](guide/backup-and-recovery.md) explains what a backup contains and how to reconnect moved clips.
- [Privacy](privacy.md) describes the two cloud requests and local storage.
- [Glossary](glossary.md) · [Changelog](../CHANGELOG.md)

## Implementation

The application source is private. File names and commands in the technical notes refer to the application repository. The SQL schema and ordered migrations are included here.

| Area | Read |
| --- | --- |
| System design | [Architecture](how-it-works/architecture.md) · [Decision index](decisions/README.md) |
| Cloud processing | [Transcription](how-it-works/transcription.md) · [AI Rough Cut](how-it-works/rough-cut.md) |
| Timeline | [Editing](how-it-works/editing.md) · [Preview and export](how-it-works/preview-and-export.md) |
| Project format | [Data model](how-it-works/data-model.md) · [Initial schema](schema/sqlite-schema.sql) · [Migrations 2–11](schema/migrations/) |

## Evaluation

- [Evaluation protocol](evaluation-protocol.md) and [dataset registry](dataset-registry.md) define scoring, consent and held-out data.
- [Evidence](evidence/README.md) includes a saved editing session, a comparison with a hand edit and a test of local editing rules.
- [Reference reconstruction](evaluation/reference-reconstruction.md) explains how a finished video is mapped back to source clips.
- [Cost experiments](evaluation/cost-experiments.md) describes the proposed comparison of request settings.

## Earlier designs

The [original product brief](product-brief.md), [workflow specifications](workflows/) and [provider experiments](experiments/) record the initial design. [Legacy analysis](history/legacy-analysis.md) describes take groups and Story Cut, retired under [ADR-121](decisions/ADR-121-retire-take-analysis-and-story-cut.md).
