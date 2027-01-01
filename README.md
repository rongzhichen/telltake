# <img src="docs/media/app-icon.webp" width="28" align="top" alt=""> Telltake

**Edit a talking-head video from its transcript, from the first cut to the final captions.**
Native macOS app · Swift 6 · [telltake.com](https://telltake.com) · [v1.1.0](CHANGELOG.md) · macOS 13+

<p align="center"><img src="docs/media/hero-editor.webp" width="860" alt="Illustration of Telltake on a MacBook: a creator's video beside a Mandarin transcript with keep, remove and needs-review decisions and a review timeline."></p>
<p align="center"><sub>Illustrative preview from telltake.com.</sub></p>

Telltake is a native Mac editor for Mandarin-speaking creators who record a story across several clips. Read the transcript, remove a false start, speed through a quiet stretch and export a captioned MP4. Every edit refers back to the original clips, so you can restore a word or a whole line later.

> **About this repository.** The application source is private. This repository publishes the architecture, 129 decision records, SQLite migrations and evaluation reports. Source access for review or interviews: rongzhi.dennis@gmail.com.

## From clips to MP4

1. **Import and transcribe.** Drag clips into order and confirm the sequence. Telltake checks media compatibility, extracts audio locally and saves progress after each clip. A retry reuses completed transcriptions.
2. **Choose a starting cut.** **Transcribe and cut…** requests a proposed edit in one flow. **Start without AI** keeps the full recording after transcription and lets you edit locally. [Cloud settings and data flow](docs/privacy.md)
3. **Edit the transcript.** Restore a line, remove a few words where timing is reliable, or fast-forward a quiet stretch up to 16×. Set the whole cut to 1×–2×. [Editing guide](docs/guide/review-window.md)
4. **Finish the video.** Export SRT subtitles or burn captions into an 8-bit SDR video. Add one music track that ducks under speech and level voices across clips. HDR and 10-bit video support separate subtitles.
5. **Approve and export.** Check the joins and approve the exact cut. If you skip part of the preview, Telltake shows how much you watched and asks for confirmation. The MP4 renders locally from the original media. [Export workflow](docs/how-it-works/preview-and-export.md)

<p align="center"><img src="docs/media/rough-cut-review.jpg" width="860" alt="AI Rough Cut review: removed lines stay visible with a reason (false start, gap, aside, earlier take) and a Restore button; kept and needs-review lines; cut length versus source."></p>
<p align="center"><sub>The review model: every removal is visible, explained and restorable. Illustrative preview with sample footage.</sub></p>

## Architecture

The Swift 6 package keeps the editing rules in a portable core. The macOS app connects that core to the media and cloud adapters. Evaluation tools run separately from the editor.

```mermaid
flowchart LR
  UI["EasycutMac · AppKit"] --> Core["EasycutCore · editing and cut plans"]
  Core --> DB[("SQLite · schema 11")]
  UI --> Media["EasycutMedia · AVFoundation"]
  Media --> Core
  UI --> Cloud["EasycutCloud · consent and Keychain"]
  Cloud --> Core
  Cloud --> ASR["Doubao · clip audio"]
  Cloud --> AI["OpenAI · transcript text"]
  Tools["Evaluation tools"] --> Eval["EasycutEvaluation"]
  Eval --> Core
  Eval --> Media
```

The product is called Telltake. Its Swift modules and `.easycut` project files retain the original Easycut name. Each project stores clip references, transcripts, edits and export records in `state.sqlite`. [Architecture](docs/how-it-works/architecture.md) · [Data model](docs/how-it-works/data-model.md) · [Backup and recovery](docs/guide/backup-and-recovery.md)

## Design decisions

- **Validate every proposed cut.** Telltake matches quoted passages to saved transcript text. If a passage cannot be placed reliably, it keeps the material and flags it for review. [ADR-107](docs/decisions/ADR-107-continuous-text-rough-cut.md)
- **Keep edits reversible.** The first manual change creates a Creator Cut with its own history. Removing words snaps the boundaries to real video frames. [ADR-064](docs/decisions/ADR-064-append-only-edit-operations.md) · [ADR-126](docs/decisions/ADR-126-cutting-by-hand.md)
- **Keep preview and export in sync.** Speed and audio settings belong to the cut plan. A change requires fresh approval, and each export records whether the creator watched the whole cut. [ADR-123](docs/decisions/ADR-123-playback-speed.md) · [ADR-127](docs/decisions/ADR-127-music-and-loudness.md) · [ADR-128](docs/decisions/ADR-128-approval-without-a-full-viewing.md)

## What the measurements show

In [one development session](docs/evidence/test23-rough-cut-2026-09.md), 39 clips totalled **66:24**. The AI Rough Cut ran **34:38**. The creator left all 353 speech removals in place, then cut one more line and 211 gaps. The resulting cut ran **29:08**. The project recorded no full preview or approval. How many removals the creator checked is unknown.

The [hand edit comparison](docs/evidence/hand-edit-comparison-8.23-2026-12.md) asks how closely the AI followed the creator’s independent edit. The AI cut kept 169 of the 181 lines the reconstructed hand edit probably kept, plus 81 more. Only 27% of the finished video's duration had confirmed source matches. The [evaluation protocol](docs/evaluation-protocol.md) defines the separate held-out test needed to assess quality across creators.

## Documentation

- [Documentation index](docs/README.md) · [129 architecture decisions](docs/decisions/README.md)
- [Transcription](docs/how-it-works/transcription.md) · [AI Rough Cut](docs/how-it-works/rough-cut.md) · [Editing](docs/how-it-works/editing.md) · [Preview and export](docs/how-it-works/preview-and-export.md)
- [Schema and migrations](docs/schema/) · [Evidence](docs/evidence/) · [Privacy](docs/privacy.md) · [Changelog](CHANGELOG.md)

## Licence

Documentation in this repository is © 2026 Rongzhi Chen and released under [CC BY-NC-ND 4.0](LICENSE): read, link and quote with attribution; no commercial use or derivative works. The Telltake application is distributed under its own terms at telltake.com.
