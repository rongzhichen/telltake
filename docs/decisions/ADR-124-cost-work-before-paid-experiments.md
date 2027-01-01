# ADR-124: Cost work that needs no paid request, and what waits for one

**Status:** Accepted, 2026-12-31. Written while the author asked for the roadmap to
be worked through unattended; the author has not read it yet and may change it.

## Context

ADR-111 sets a ceiling of about $0.16 of processing per video and says a cost
change is accepted only if the measured cut quality does not get worse. The
rough-cut request alone is above the ceiling today (see the roadmap, "Cost
target"). Measuring a cheaper setting means sending paid requests with the
author's keys, which only the author can authorize. Some of the work does not need
that.

## Decision

1. **Every paid rough-cut request is confirmed first, everywhere.** The project
   window already asks. The review window's **Generate rough cut…** sent the request
   at once; it now asks too. The question says what is sent, what the last request
   cost according to the saved usage record (or that no estimate exists), and
   whether anything the request depends on has changed since the newest rough cut
   (the transcript, the saved text corrections, the request configuration). When
   nothing has changed, the question says so: the result would be a second opinion
   on the same input, at the same price.
2. **A compact reply format exists as an experiment, off by default.** Today the
   model quotes every kept line word for word. In the compact format it returns
   line numbers for whole lines it keeps and quotes text only for a line it keeps
   in part. The app turns that reply into the same passages the existing validator
   and plan builder already consume, so every safety rule (exact quotation for
   partial lines, keep on doubt, Needs review notes) is unchanged. It has its own
   prompt version and configuration version, so a cut made with it is identified
   as such. Only the `EasycutTextCleanup` tool can select it; the app keeps the
   current format until a measurement says otherwise.
3. **Local rules are measured before they are used.** A rule that settles a case
   without the model (for example: a line that restarts the next line almost word
   for word) is first run over saved projects and compared with what the model and
   the creator actually removed. It becomes part of the app only if that
   comparison shows it is right nearly always; until then it lives in the
   evaluation target and changes no cut.
4. **Cheaper model settings are prepared, not run.** One command runs a matrix of
   model, reasoning effort and reply format over a saved transcript and scores
   each result against the hand edit with the Stage 2 command. It sends paid
   requests, so it is run only when the author says so.

## What waits for the author

- Authorizing the paid matrix run (item 4), and reading the transcription price
  from the provider bill.
- Changing any default (model, effort or reply format) in the app.

## Consequences

- The app's cost per video does not change with this decision. What changes is
  that no paid request starts without a question, and that the measurements needed
  to lower the cost can be made with one command.
- A compact reply removes the largest source of Needs review notes seen so far
  (quotations that could not be placed), if the measurement confirms it.

## Verification

- The wording of the question is a pure function with a test for each case
  (first request, input changed, nothing changed, no cost estimate).
- The compact reply is decoded and turned into passages by tested code, including
  a reply that names a line twice, an unknown line, and a partial line whose
  quotation is wrong; each must end in the same keep-on-doubt result as today.
- The rule comparison and the matrix command have tests over made-up data; the
  matrix command is exercised with a fake client that sends nothing.
