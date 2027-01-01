# Measuring cheaper rough-cut settings

This is how to find out whether the rough-cut request can cost
less without the cut getting worse. The decision behind it is
[ADR-124](../decisions/ADR-124-cost-work-before-paid-experiments.md), and the
target is about $0.16 of
processing for a 30-minute recording.

Everything here was built and tested without sending a request. **Step 4 is the
only step that costs money, and nobody has run it yet.**

## What is compared

One saved transcript is sent several times, each time with different settings:

| Setting | Values |
| --- | --- |
| Model | `gpt-5.6-sol` (what the app uses) and `gpt-5.6-luna` (cheaper) |
| Reasoning effort | `high` (what the app uses) and `medium` |
| Reply format | `quoted` (what the app uses: every kept passage is copied out) and `compact` (line numbers for whole lines, a quotation only for a line kept in part) |

That is 2 × 2 × 2 = 8 requests. The first of them, Sol with high effort and the
quoted format, is exactly the request the app sends, so it shows how much two
replies to the same request differ. The compact format is described in
[rough-cut.md, section 12](../how-it-works/rough-cut.md#12-the-compact-reply-format-experiment).

Each reply is then applied to its own temporary copy of the project and scored
against the hand edit with the Stage 2 measures
([the hand edit comparison](../evidence/hand-edit-comparison-8.23-2026-12.md)).

## Before you start

- The project must have a finished AI Rough Cut for its current transcript, and
  its text corrections must not have changed since. Step 1 exports the input of
  that rough cut, and step 5 refuses a reply whose input is no longer the
  project's.
- You need the hand edit's `reference.json`
  ([reference-reconstruction.md](reference-reconstruction.md)).
- Work in a folder outside the repository. The exported input and the request
  folders hold the transcript text.
- Step 4 uses the agreement and the OpenAI key saved in Telltake's Settings. The
  key must be allowed to use both models.

## The steps

Set three names first. The paths are examples.

```sh
PROJECT=/path/to/Recording.easycut
HAND=/path/to/reference.json
WORK=/path/outside/the/repository/cost-experiment
mkdir -p "$WORK"
```

| Step | Command | Cost | Network |
| --- | --- | --- | --- |
| 1. Export the saved request input | `swift run EasycutTextCleanup export-input "$PROJECT" "$WORK/input.json"` | nothing | none |
| 2. Prepare the eight requests | `swift run EasycutTextCleanup prepare-matrix "$WORK/input.json" "$WORK/set"` | nothing | none |
| 3. See what would be sent | `swift run EasycutTextCleanup run-matrix "$WORK/set"` | nothing | none |
| 4. Send them | `swift run EasycutTextCleanup run-matrix "$WORK/set" --i-authorize-paid-requests 8` | **eight paid requests** | OpenAI |
| 5. Score the replies | `swift run EasycutTextCleanup score-matrix "$WORK/set" --project "$PROJECT" --hand "$HAND" --output "$WORK/table.md"` | nothing | none |

What each step does:

1. **Export.** Reads the project from a temporary copy and writes the input of its
   newest finished rough-cut request. The project is not changed.
2. **Prepare.** Writes one folder for each setting (`01-sol-high-quoted` to
   `08-luna-medium-compact`) and the index `matrix.json`, and prints the size of
   each request in bytes. The compact requests are a little larger, because their
   instructions are longer. To prepare fewer, name the values:
   `--models gpt-5.6-luna`, `--efforts high`, `--formats compact`. `--cap 16000`
   lowers the output cap from 32,000 tokens.
3. **Look.** Without the authorization the command lists the requests it would
   send and stops. Nothing is sent.
4. **Send.** The number after `--i-authorize-paid-requests` must equal the number
   of requests that are waiting, which step 3 printed. Any other number is
   refused and nothing is sent. Each request is sent once, one after another. A
   request that fails is recorded in its folder (`failure.json`) and is never sent
   again, because a failed request may still have been charged; the others are
   still sent. Running the command again sends only requests that have never been
   sent. A Sol request on the test recording took about three minutes.
5. **Score.** Writes the table. Each reply gets its own fresh copy of the project,
   so no reply is scored on top of another, and the project is not changed. The
   table holds counts and identifiers only, no transcript text, so it can be kept
   in `docs/evidence/`.

## What step 4 can cost

The estimate uses the list prices in `Sources/EasycutCloud/AnalysisUsageMeter.swift`
and the one request measured so far on the 66-minute test recording: 24,300 input
tokens and 14,867 output tokens for $0.39 with Sol, high effort and the quoted
format.

| | Sol | Luna |
| --- | --- | --- |
| Price for a million input tokens | $4.00 | $0.20 |
| Price for a million output tokens (reasoning included) | $20.00 | $1.20 |
| The measured request at these prices | $0.39 | about $0.02 |
| The most one request can cost: 24,300 input tokens and the full cap of 32,000 output tokens | about $0.74 | about $0.04 |

So the eight requests cost at most about 4 × $0.74 + 4 × $0.04 = $3.12 on that
recording, and about 4 × $0.39 + 4 × $0.02 = $1.64 if each costs what the measured
request cost at its model's prices. The four Luna requests alone cost at most
about $0.17. A shorter recording costs less in proportion. These are estimates
from list prices, not the invoice.

A cheaper first pass is to prepare only what you most want to know, for example
the compact format against the quoted one with the app's own model and effort:

```sh
swift run EasycutTextCleanup prepare-matrix "$WORK/input.json" "$WORK/set-formats" --models gpt-5.6-sol --efforts high
swift run EasycutTextCleanup run-matrix "$WORK/set-formats" --i-authorize-paid-requests 2
```

## Reading the table

The first row, "In the project now", is the AI Rough Cut the project already has.
Each other row is one setting.

| Column | Meaning |
| --- | --- |
| Estimated cost | From the usage record saved with the reply and the list prices. "unknown" when the reply has no usable usage record; it is never shown as zero |
| Scaled to 30 min | The estimate times 30 minutes over the length of this recording's source. This assumes cost grows in step with length. Compare it with $0.16, and remember that transcription is not in it |
| Input tokens, output tokens, of which reasoning | As the provider reported them. Output tokens include reasoning tokens |
| Seconds | How long the request took |
| Lines kept | Speech lines the cut keeps, of the lines compared |
| Both keep, lost, extra, both remove | The Stage 2 counts against the hand edit. "Lost" is a line the hand edit keeps and the cut removes. "Extra" is a line the cut keeps and the hand edit removes |
| Cut length | Length of the resulting cut |
| Passages | Passages in the reply. A compact reply has one for each run of whole lines and one for each partial line |
| Review notes | Places where the reply could not be applied as written, so speech was kept. The gap notes of the enclosed-gap rule are counted too |

A cheaper setting is worth adopting only if it is no worse than the first row:
no more lost lines, and not clearly more extra lines or review notes. ADR-111
says a cost change is accepted only if the measured cut quality does not get
worse.

What the table cannot show:

- **Variation.** It has one reply for each setting. Compare the row
  `01-sol-high-quoted` with "In the project now": they are two replies to the
  same request, and their difference is the noise to expect. A setting that
  differs from the first row by less than that has not been shown to be better
  or worse.
- **The hand edit is uncertain.** It is known only through an automatic
  reconstruction; see the notes at the end of the hand edit comparison.
- **One recording.** A setting that works here may not work on another creator's
  recording.
- **A cut-off reply.** A reply that hit the output cap is not a finished reply.
  It has no score and is listed under the table.

## Looking at one reply in the app

To see a cut by eye, save it into a backup of the project and open the backup in
Telltake:

```sh
swift run EasycutTextCleanup apply-saved "$PROJECT" "$WORK/set/02-sol-high-compact" "$WORK/Compact.easycut"
```

The backup has no clips of its own; it points at the same files as the project.
The new cut is recorded with the model and reply format that produced it.

A single request can also be prepared and sent on its own:
`prepare INPUT.json NEW_DIR gpt-5.6-sol high 32000 --compact-reply`, then
`run NEW_DIR` (one paid request), `replay NEW_DIR` and `apply-saved`.

## After the measurement

- Copy `table.md` into `docs/evidence/` with a dated name. That table, next to the
  transcription price from the provider bill, is what the roadmap's Stage 3 asks
  for.
- Changing the app's model, effort or reply format is a separate decision that
  ADR-124 leaves to the author. Nothing here changes a default.

## Local rules

ADR-124 also asks whether simple rules could settle some lines without the model.
Two candidate rules were measured on the test recording, with no request and no
change to any cut: [local-rules-8.23-2026-12.md](../evidence/local-rules-8.23-2026-12.md).
On that recording they were right for 38 of the 41 lines they flagged and covered
about a tenth of what the AI Rough Cut removed, so they are not used. To measure
another project:

```sh
swift run EasycutReference rules --project "$PROJECT" --hand "$HAND" --output "$WORK/rules.md"
```
