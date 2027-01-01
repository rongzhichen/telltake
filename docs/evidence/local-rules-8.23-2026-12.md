# Local rules compared with saved cuts

Generated 2026-12-31T20:08:23Z by `EasycutReference rules` from a temporary copy of a saved project. Read-only; no cloud request, and no cut was changed. This report holds counts, durations and identifiers only: no transcript text, no file path and no file name.

A local rule is a test the app could run on the transcript itself, before or instead of asking the model. The two rules here are candidates. They are measured first and used only if they prove right nearly always ([ADR-124](../decisions/ADR-124-cost-work-before-paid-experiments.md)).

## What was measured

| Fact | Value |
| --- | --- |
| Project | `25676486`, clip order `67b75352`, transcript `e66eb3fe` |
| Transcript | 607 lines, 622 no-speech rows |
| AI Rough Cut | `19bc7ffd`: 353 lines removed, 27 kept in part, 227 kept whole |
| Creator Cut | `45256d36`, revision 13: 354 lines removed, 27 kept in part, 226 kept whole |
| Hand edit | reconstruction `A94D3407`, revision 1: 426 lines probably removed, 181 probably kept, 0 not compared |

## The rules

Both rules look at speech lines in transcript order and flag the earlier of two lines: of two attempts at one thought, the latest completed one stays.

- **Restart.** One of the next 3 lines begins with the earlier line, almost word for word, and then goes on.
- **Repeat.** One of the next 5 lines is the earlier line again, exactly or nearly.

Lines are compared without punctuation, spacing or letter case, with the normaliser the Rough Cut's own quotation check uses. "Nearly" allows one changed, added or dropped character for every 10 characters of the earlier line, rounded down, so a line under 10 characters must match exactly. A line shorter than 6 units is never flagged, where a unit is one Chinese character or one run of Latin letters or digits. An earlier line that says more than the later one is not flagged, because the extra words may be new information.

## What happened to the flagged lines

For a cut, "removed" means no part of the line is in the cut, and "kept in part" means some of it is. For the hand edit, a line is "probably kept" when the reconstruction's probable ranges cover at least 1/2 of it, as in the hand edit comparison.

| Rule | Lines flagged | AI Rough Cut removed | AI Rough Cut kept in part | AI Rough Cut kept whole | Creator Cut removed | Creator Cut kept in part | Creator Cut kept whole | Hand edit probably removed | Hand edit probably kept |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Restart | 25 | 23 | 0 | 2 | 23 | 0 | 2 | 25 | 0 |
| Repeat | 16 | 15 | 0 | 1 | 15 | 0 | 1 | 15 | 1 |
| Either rule | 41 | 38 | 0 | 3 | 38 | 0 | 3 | 40 | 1 |

Of the 41 lines the rules flag, the AI Rough Cut removed 38 (92.7 %), the Creator Cut removed 38 (92.7 %) and the hand edit probably removed 40 (97.6 %).

## How much of the removals the rules cover

- Of the 353 lines the AI Rough Cut removed, the rules flag 38 (10.8 %).
- Of the 354 lines the Creator Cut removed, the rules flag 38 (10.7 %).
- Of the 426 lines the hand edit probably removed, the rules flag 40 (9.4 %).
- The flagged lines hold 736 of the transcript's 16074 characters (4.6 %), counted without punctuation and spacing. That is the share of the request's transcript a rule could settle before the model is asked.

## Flagged lines that a cut keeps

These are the lines to look at in the app before trusting a rule. Each is given by its place, never by its text.

Flagged lines the AI Rough Cut keeps whole: clip 15 at 4:39 for 0.9 s; clip 29 at 2:13 for 3.4 s; clip 31 at 2:46 for 2.3 s.

Flagged lines the Creator Cut keeps whole: clip 15 at 4:39 for 0.9 s; clip 29 at 2:13 for 3.4 s; clip 31 at 2:46 for 2.3 s.

Flagged lines the hand edit probably keeps: clip 33 at 1:51 for 2.9 s.

## Other thresholds

The same count with one number changed at a time. "Share" is the share of the flagged lines that side removed.

| Variant | Lines flagged | AI Rough Cut removed | Share | Creator Cut removed | Share | Hand edit probably removed | Share |
| --- | --- | --- | --- | --- | --- | --- | --- |
| As measured | 41 | 38 | 92.7 % | 38 | 92.7 % | 40 | 97.6 % |
| No edit allowed | 21 | 20 | 95.2 % | 20 | 95.2 % | 21 | 100.0 % |
| One edit for every 5 characters | 64 | 61 | 95.3 % | 61 | 95.3 % | 63 | 98.4 % |
| Lines of 3 units or more | 42 | 39 | 92.9 % | 39 | 92.9 % | 41 | 97.6 % |
| Lines of 10 units or more | 36 | 34 | 94.4 % | 34 | 94.4 % | 35 | 97.2 % |
| Next line only | 23 | 22 | 95.7 % | 22 | 95.7 % | 23 | 100.0 % |
| Next 10 lines | 46 | 43 | 93.5 % | 43 | 93.5 % | 45 | 97.8 % |

## How to read these numbers

- This is one recording by one creator, and it is development data. It says nothing about other recordings or other creators.
- No side is the truth. The AI Rough Cut is the model's proposal, the Creator Cut is what its creator made of that proposal, and the hand edit is known only through an automatic reconstruction whose ranges can point at the wrong take of a repeated line. A rule that flags a repeated line is exactly where that reconstruction is least reliable.
- A rule is useful only if nearly every line it flags was removed by everyone. A flagged line that a cut keeps is either a mistake of the rule or a mistake of the cut, and only looking at the line can tell which.
- A cut can keep part of a flagged line. The rule would remove the whole line, so "kept in part" counts against the rule.
- The coverage figures say how much model work the rules could replace. They are a ceiling: a rule would be used only on the cases where it is trusted.
- The thresholds were chosen before this measurement and were not tuned on it. The last table shows how the counts move when one of them changes.

## What this run says

This section was written by hand on 2026-12-31. Everything above it is the command's output, unchanged.

- **The rules are mostly right, and not right enough to use unseen.** Of the 41 lines they flag, the AI Rough Cut and the Creator Cut each removed 38 and kept 3 whole. The creator kept those same 3 lines after reviewing the cut, so they are the cases to look at first. ADR-124 asks for a rule that is right nearly always before it may change a cut. Three exceptions in 41 does not meet that on this recording.
- **The stricter variants are more often right and flag less.** With no edit allowed the rules flag 21 lines, of which each cut kept 1. Looking only at the next line they flag 23, of which each cut kept 1.
- **The saving would be small.** The rules find 38 of the 353 lines the AI Rough Cut removed (10.8 %), and the flagged lines hold 4.6 % of the transcript's characters. Most of what the model removes is not a word-for-word restart or repeat, so these two rules could not replace much of the request. On this recording the reply format and the model settings are the larger levers ([how to measure them](../evaluation/cost-experiments.md)).
- **Nothing in the app changed.** The rules live in the evaluation code only (`Sources/EasycutEvaluation/LocalRuleCandidates.swift`).

To repeat the measurement:

```sh
swift run EasycutReference rules --project PROJECT.easycut --hand REFERENCE_JSON --output REPORT.md
```
