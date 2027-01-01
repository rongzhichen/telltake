# ADR-119: Review workspace in 1.0.1: preview left, transcript grouped by clip, one shared theme

**Status:** Accepted, recorded 2026-11-15; decided and implemented 2026-09-22
(commit "Redesign the review and project windows (1.0.1)"). Supersedes the layout
in ADR-101.

## Context

ADR-101 placed the transcript on the left at 58% and the preview on the right,
with optional tools stacked under the player. The 1.0.1 redesign changed the
layout and the look. It was recorded only in the [changelog](../../CHANGELOG.md) and in an internal change note.

## Decision

- **Layout.** Preview on the left, transcript on the right. The panes start at
  equal width. The divider is adjustable and remembered, and the saved proportion
  is kept between 35% and 65%.
- **Grouped transcript.** Contiguous lines are grouped under the name of the clip
  they come from. The headers are presentation only: grouping is by source
  identity, and a line that spans two clips stays one edit target.
- **Inline Restore** on removed lines, using the same action as before.
- **Controls.** Filters and less common actions sit in the toolbar and popovers.
  "AI Rough Cut", "Line ends" and "Text & rough cut" are disclosure sections.
- **Theme.** One navy and teal theme with a sidebar that uses the app icon and
  system symbols.
- No editing rule, saved-project format, cloud request, approval rule or export
  rule changed.

## Consequences

- From ADR-101, search, adjustable text size and the remembered divider remain.
  Its 58/42 transcript-left layout does not.
- Found on 2026-11-15: the project window and the review window force the light
  appearance, while Cloud Settings follows the system, so a Mac in dark mode shows
  a mix. The sidebar is built only in the review workspace, although the 1.0.1
  changelog entry describes it for both windows.
- Workflow documents written before 1.0.1 used older button names.
  [The editing document](../how-it-works/editing.md) is the current description.
