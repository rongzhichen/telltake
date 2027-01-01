# Local reference-cut reconstruction

EC-20 is an operator pilot, not an automatic evaluation/training pipeline. It
reconstructs possible source ranges from one final export and a directory of raw
clips. [ADR-099](../decisions/ADR-099-local-reference-cut-reconstruction.md) records
the implementation and uncertainty limits. No original or `.easycut` project changes.

## Run

Build the Swift package's `EasycutReference` executable in release mode. Use the
repository's writable compiler/cache paths if needed. Then invoke:

```sh
EasycutReference /absolute/final.mov /absolute/raw_directory /absolute/new_output_directory
```

The raw directory is nonrecursive and accepts MOV, MP4 and M4V files. The final
itself is excluded. All processing is local. Unsupported/independent audio tracks
fail rather than being arbitrarily mixed. The output directory must not exist and
must not be inside the raw directory. Create its parent first. No media is copied
into Git or registered as evaluation data.

## Review

Open the generated `review.html` locally. Every range starts **unreviewed**:

- **corroborated**: audio proposal plus three agreeing visual samples, not certainty;
- **audioProposal**: audio evidence only;
- **ambiguous**: a competing source/time is too similar;
- **visualDisagreement**: imagery disagrees or a frame could not be read;
- **unsupportedTiming**: source/final timing suggests a speed change; confirmation is blocked;
- **unmatched**: no acceptable source range was established.

Each range lists final and original times in seconds; JSON stores microseconds.
Version-2 reports also record source seconds per final second (`playbackRate`).
For example, a 10-second final segment at 1.2× maps to 12 seconds in the original.
The initial search supports 0.5×, 0.75×, 0.8×, 1×, 1.2×, 1.25×, 1.5× and 2×;
other rates and variable-speed ramps are not guaranteed. Rate is a proposal too.

Longer uncertain ranges now receive a nine-frame temporal comparison. The review
page's **Compared alternatives** section lists candidate source clips, source
times and visual differences (lower is closer). A configuration ending in
`-visual9-v1` records that evidence. This can change a proposed source, but never
marks it human-confirmed. Static/identical sequences, missing frames and searches
with more than eight plausible coarse candidates stay uncertain. Ranges shorter
than two seconds retain their existing checks. This is source disambiguation at
the current rate and boundary precision, not a frame-exact boundary pass.

The progressive filter now considers up to 256 audio-compatible hypotheses before
requiring a complete search. It checks a few frames first, excluding a candidate
only when its measured differences already prove it cannot challenge a valid
nine-frame winner. Reports retain each exclusion's source/time and lower bound.
This does not loosen the visual acceptance thresholds. More than eight survivors,
an incomplete candidate pool or missing evidence leaves the range uncertain.
The page shows filtering counts and explicitly labels incomplete searches.
Paired images show final on the left and original on the right. Load local videos
to inspect the proposed range; source playback uses the proposed rate while the
final plays at 1×. Use their independent playback controls. Normal
browser media restrictions still apply. Confirm only after inspecting source and
final content, especially endpoints. Reject questionable matches for later
correction; v1 does not provide arbitrary manual remapping or frame-exact refinement.
Unmatched ranges cannot be confirmed without a future corrected mapping.

Choose **Download reviewed JSON** to retain decisions as a separate revision. The
page does not silently write to disk, and refreshing without downloading loses
unsaved decisions. Keep the downloaded copy private alongside the original report.
The command-line alternative (zero-based segment index) is:

```sh
EasycutReference review /absolute/reference.json 0 confirmed /absolute/reviewed-r2.json
```

Use `rejected` or `unreviewed` for the other decisions. The output must be new.
This path validates report invariants and preserves prior decisions/history.

## Score a saved project against the hand edit

Roadmap Stage 2 compares a Telltake cut with the video the creator edited by hand.
Reconstruct the hand-edited video first, then run:

```sh
EasycutReference score --project /absolute/Project.easycut --hand /absolute/reference.json \
  [--other /absolute/other-reference.json] [--all-cuts] --output /absolute/report.md
```

The command reads the project from a temporary copy and deletes the copy afterwards.
A project saved by an older version of the app is migrated in that copy only. It makes
no network request. It scores the current AI Rough Cut and the current Creator Cut, and
earlier cuts too with `--all-cuts`. Clips are matched to reconstructed sources by
SHA-256 fingerprint. A clip found on one side only is listed and its lines are left out.

The report holds counts, durations and identifiers only: no transcript text, no path
and no file name. It gives every figure twice. The *confirmed* figures use only ranges
whose picture check agreed or that a person confirmed. The *probable* figures use every
range that nobody rejected. A side keeps a line when at least half of the line's
duration is inside that side's kept ranges. "Lost" is a line the hand edit keeps and
the cut removes. "Extra" is a line the cut keeps and the hand edit removes. The exact
definitions are in the doc comments of `HandEditComparison.swift`.

To score another app, export the same recording from it, reconstruct that export from
the same clips, and pass its `reference.json` with `--other`. The other video is then
compared with the hand edit by the same measures.

## Limits and next step

The grid is 250 ms, not frame-exact; the stated boundary uncertainty is not an
empirically guaranteed accuracy bound. Images sample three points, not every frame.
Unsupported/variable speed changes, music/dubbing, repeated takes, transitions and cropping can defeat
matching. No unsupported range is silently promoted to verified ground truth.

Review the pilot's coverage and incorrect matches first. Only then consider
boundary refinement and intent annotation. Using these examples to improve the
reconstructor makes them development examples, not independent held-out evidence.
Confirmed source mappings still need separate creator-intent review before EC-18
scoring, and separately granted dataset-purpose consent before corpus admission.
