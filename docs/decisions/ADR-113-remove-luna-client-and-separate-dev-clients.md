# ADR-113: Remove the Luna analysis client; keep experiment-only provider clients out of the app

**Status:** Accepted, recorded 2026-11-15; decided and implemented 2026-09-21
(pre-publish checklist items B3 and B4). Until now this was recorded only as an
amendment inside ADR-100.

## Context

After ADR-107 the app ran one analysis, the AI Rough Cut with GPT-5.6 Sol. The app
binary still contained the GPT-5.6 Luna take and Story analysis client, the
Whisper transcription client and two experiment clients, none of which the app
could reach.

## Decision

- Delete the Luna take and Story analysis client, its compact request format and
  its passage parser (`OpenAIAnalysisClient`, `CompactAnalysisInput`,
  `PassageAnalysisResponse`).
- Move the Whisper transcription client, the raw transcription comparison client
  and the retake experiment client to a separate target, `EasycutCloudDev`. Only
  the command-line tools and `EasycutCloudDevTests` link it. `EasycutMac` depends
  on `EasycutCloud` only.
- Shared test doubles live in `EasycutCloudTestSupport`.
- Key validation checks GPT-5.6 Sol only.

## Consequences

- The app cannot start take analysis, passage analysis or Story Cut generation.
  ADR-079, ADR-084 and ADR-103 are implemented but not run, and ADR-083 is
  deferred.
- The Core types for take analysis and Story Cut remain so that projects saved by
  earlier builds open. Whether to retire them is an open decision in
  the internal roadmap.
- The name "Luna" still appears in the app's linked code: `OpenAITextCleanupClient`
  accepts `gpt-5.6-luna` as a model for the `EasycutTextCleanup` tool,
  `AnalysisUsageMeter` keeps its price table, and Core's development retake code
  names it. The app itself always requests GPT-5.6 Sol.
- ADR-102's compact transport is gone; its usage evidence remains.
