# What’s new in Telltake

## 1.1.0 · December 2, 2026 — Captions, music and voice levels

Build captions from your edited transcript, then bring your voice and music into balance.

- **Captions follow your edits.** Preview captions over the video. They include your text corrections and skip words you’ve removed.
- **Choose how to deliver captions.** Export an SRT file or burn captions into an 8-bit SDR MP4 at the top, middle or bottom. For HDR or 10-bit footage, use the SRT file.
- **Add your own music.** Choose one track and set its level. It loops to fill the cut and gets quieter when you speak.
- **Level voice** brings each clip to −16 LUFS to keep speech at a consistent volume across takes.

The 1.1.0 build was recorded on January 1, 2027. It includes all five milestones.

## 1.0.5 · November 18, 2026 — Finer cuts and faster pauses

Keep a good take even when a few words or a long pause get in the way.

- **Edit within a line.** Select consecutive words to remove or restore them. Removed words stay visible with a strikethrough. This option appears only where word timing is reliable.
- **Set the pace.** Choose 1× to 2× for the whole cut. Fast-forward a single stretch without speech at 2× to 16×, or apply it to every gap longer than a duration you choose. Audio keeps its pitch through 2× and goes silent above 2×.
- **Review from the keyboard.** Space plays or pauses, Option–Space plays the selected row, Delete removes it, and Return keeps or restores it.
- **Export on your terms.** Watching the full cut is optional. If you skip part of it, Telltake shows how much you watched and asks once before you proceed. Export progress now shows a percentage.
- Fixed a false playback failure when starting a preview on a busy Mac. Export also works on drives without hard links, including FAT32.

## 1.0.4 · November 4, 2026 — A simpler start, with or without AI

Choose how to make your first cut after transcription.

- **Start without AI** creates a Full recording cut locally. It keeps everything for manual editing, with no extra request or charge.
- **Transcribe and cut…** confirms the clip order, transcribes the recording and requests an AI Rough Cut in one flow, with one confirmation.
- **Know when you’ll pay.** Telltake asks before each paid rough cut, shows what the previous request cost and flags unchanged input since the latest rough cut.
- **Simplified Chinese** follows your Mac’s language setting. The machine translation is still awaiting human review.
- **Dark mode** works across all three windows. Windows remember their size and position, and file pickers show only relevant file types.

## 1.0.3 · October 21, 2026 — Easier clip management and recovery

Rearrange a recording and go back to an earlier sequence without losing the edits that belong to it.

- **Drag and drop** videos into the project window, then drag clips into order.
- **Restore Earlier Clips** brings back a previous clip order with its transcript and cuts.
- Projects with a missing or damaged `manifest.json` can reopen. Telltake rebuilds the file from the project database.
- Inspecting many clips at once no longer freezes the app. Edits can continue while the recovery report runs.
- Removed the old take analysis and Story Cut controls and their underlying code. Older projects still open with their saved cuts.

## 1.0.2 · October 7, 2026 — Safer requests and faster editing

Long recordings are quicker to navigate, and a late reply can’t overwrite a newer cut.

- **Paid results are preserved** if a reply arrives just as you press Stop. A rough cut that finishes late no longer replaces a newer one.
- The project window refreshes when a rough cut finishes in the review window and after a failed run.
- Busy providers now trigger a message with next steps. Extra spaces around a pasted API key no longer cause a failure.
- Telltake deletes extracted audio from the project cache when transcription finishes.
- **Faster on long recordings.** Transcript search and line status checks are faster. Edits, approvals and export requests skip full reads of unchanged clips already checked in the same session.

## 1.0.1 · September 23, 2026 — Redesigned workspace

This build is no longer offered for download. It introduced the redesigned workspace. 1.0.0 was the source
freeze and was not distributed.

- **New look.** A shared navy and teal theme with a sidebar using the app icon and
  system symbols, applied to the project and review windows.
- **Review window layout.** Preview on the left, transcript on the right, equal by
  default with an adjustable divider that is remembered.
- **Grouped transcript.** Contiguous lines are grouped under the name of the clip
  they come from; the headers are presentation only, and a line that spans two
  clips stays one edit target. Inline Restore on removed lines.
- **Reorganized controls.** Filters and actions moved into the toolbar and
  popovers; AI Rough Cut, Line ends and Text & rough cut are disclosure sections.
- No change to editing rules, saved projects, cloud requests, approval or export.
  429 tests pass, including new tests for the grouped transcript.
- Distributed as an ad-hoc signed DMG; see the first-launch note on telltake.com.

## 1.0.0 · September 22, 2026 — Initial source freeze

The first release: a macOS app that turns a multi-clip talking-head recording
into a reviewable rough cut by editing its transcript. Earlier history (before
the first commit on 2026-09-18) lived outside version control; the decisions it
produced are ADR-001 to ADR-105 in `docs/decisions/`.

### Editing workflow

- Import clips, order them by capture time, leave clips out without deleting
  anything, and confirm the sequence through a media compatibility gate
  (dimensions, aspect ratio, frame timing, audio, orientation, colour format).
- Transcribe with Doubao Turbo, clip by clip, with durable per-clip
  checkpoints, up to two clips at a time, saved progress with an estimate, and
  a Stop that keeps finished clips (ADR-106, ADR-110; 2026-09-19).
- AI Rough Cut: the transcript text goes to GPT-5.6 Sol, which proposes the
  continuous passages to keep; every quotation is validated against the saved
  transcript and anything that cannot be placed exactly is kept and marked
  Needs review with its reason (ADR-107; 2026-09-19).
- Gaps enclosed by removed speech are removed by default with a warning and a
  restore, including gaps under two seconds; Remove enclosed gaps applies the
  rule to a saved cut without another request (ADR-109; 2026-09-19).
- Transcript review: keep or remove lines and gaps, take groups, line ends
  snapped to real frames, AI cut edge adjustment, text corrections with revert,
  manual pause shortening, previous/next join playback, persistent undo and
  session-scoped redo, search and filters, playback highlight that follows the
  cut (ADR-078 to ADR-088, ADR-108).
- Full-cut preview with coverage tracking, explicit approval of the exact plan,
  and export of that captured plan to an MP4 rendered from the original clips
  (ADR-089, ADR-091).
- Project backup of canonical state, recovery status, and relinking of moved
  clips by fingerprint (ADR-092, ADR-075).

### Release hardening (2026-09-20 to 2026-09-22)

- Cloud: response waits sized from clip duration; key validation bound to the
  shipped model; model-access denial keeps the key and names the model; the
  GPT-5.6 Luna analysis client removed and Story Cut generation hidden;
  experiment-only provider clients moved out of the app.
- Reliability: all project database work serialized on one queue; damaged
  database columns and unmigrated projects reported instead of trapping; a
  current cut that fails validation reported instead of hidden; audio
  extraction failures recorded per clip; every Creator edit tied to an open
  editing session.
- Desktop: standard menu bar with Undo and Redo; confirmation before closing or
  quitting during transcription or export; the review window reused while
  open; sanitized diagnostic codes with Save Diagnostics…; the review window
  split into focused controllers; export ownership moved to the project window.
- Copy and localization: every user-visible string in plain English through a
  string catalog, with Core carrying codes instead of sentences; errors from
  every module explained in plain language; Chinese planned after v1.
- Media: HDR and 10-bit sources exported as 10-bit HEVC with the source's colour
  tags, and HDR never mixed with SDR in one sequence; verified on generated HLG
  footage and one real iPhone HDR recording (schema migration 7).
- Packaging: renamed to Telltake with an app icon; the `.easycut` document type
  registered so projects open from Finder; universal release build, inside-out
  signing, smoke test and notarization script; bundle identifier
  `com.telltake.app`, version 1.0.0, build number from the commit count.
- Documents: CONTEXT, product brief, glossary, ADR index, ticket file with named
  verification, provider and schema statements, these terms, this changelog and
  the privacy document brought in line with the shipped product.

### Known limits at release

See "Current scope and limitations" in the README. In short: one speaker, one
camera, Mandarin-first; English interface; no Story Cut; quality figures are
targets for a future held-out evaluation, not measured results.
