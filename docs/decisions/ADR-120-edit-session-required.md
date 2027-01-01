# ADR-120: Every Creator edit requires an open edit session

**Status:** Accepted, recorded 2026-11-15; decided and implemented 2026-09-21
(pre-publish checklist item D4). Amends ADR-082.

## Context

ADR-082 scopes redo to the current editing session, but it also allowed ordinary
edits with no session ("Sessionless EC-08 callers remain supported"). Such an
edit was stored with `edit_session_id = NULL`. The history reader treats a null
session as a change of session and clears redo, so the redo scope was undefined
for those edits.

## Decision

- The Creator edit entry points in `ProjectPackageStore+CreatorCut.swift` and the
  shared `applyCreatorInclusion` take a non-optional `EditSessionID`, and the
  store checks that the session is open before it writes.
- The review window opens a session when it loads and ends it when it closes or
  when the app quits.
- Tests that are not about sessions use a test-target-only overload that opens
  one, so the app cannot bypass the rule.

## Consequences

- Every new `edit_operation` row belongs to a session. Rows written by builds
  before 2026-09-21 may still have a null session and are read as before.
- ADR-082's sentence about sessionless callers no longer holds.
- The measurement of editing sessions in `docs/evidence/` relies on this: a
  session's span runs from opening the review window to its last saved change.
