# ADR-114: Run all project database work on one queue; no write-ahead logging with per-call connections

**Status:** Accepted, recorded 2026-11-15; decided and implemented 2026-09-21
(pre-publish checklist item C1).

## Context

Two serial queues wrote the same `state.sqlite`: the general store queue and a
private queue in the transcription coordinator. The desktop service also read the
database directly. A long read could make a transcription checkpoint wait past the
five-second busy timeout, fail with `SQLITE_BUSY`, and mark a paid run as failed.

Write-ahead logging (WAL) was implemented and measured as the alternative. Every
store call opens and closes its own connection, so SQLite checkpointed the log on
every close. The Core test bundle went from 3.9 s to 11.2 s
(post-launch action P2).

## Decision

- Inside the app, all project database and cache work runs on the single
  `ProjectStoreIO` queue. No coordinator opens its own persistence queue, and the
  service does not read the database outside it.
- The journal mode stays the default rollback journal. WAL is not used.

## Consequences

- Reads and writes never overlap inside the app, so the busy failure cannot occur
  there.
- Reads cannot run in parallel with writes. A long task on the queue delays
  everything behind it. The 2026-11-15 review found one such task: the recovery
  report hashes export and cache files on this queue.
- The rule is a convention. The store's public synchronous API does not enforce
  it, and a command-line tool that opens a project while the app is writing is
  not protected.
- WAL becomes worth revisiting only with a long-lived connection per open
  project, which is what P2 describes. It is not scheduled in the roadmap.
