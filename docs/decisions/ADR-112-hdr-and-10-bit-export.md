# ADR-112: Export HDR and 10-bit sources as 10-bit HEVC; never mix HDR and SDR in one sequence

**Status:** Accepted, recorded 2026-11-15; decided and implemented 2026-09-22
(pre-publish checklist item E11). Amends ADR-091 and extends ADR-090's
compatibility gate.

## Context

ADR-091 chose H.264 and AAC for every export. The renderer decoded every source to
8-bit and wrote no colour tags. iPhones record HLG HEVC by default, so that footage
exported untagged and looked washed out. The inspector did not record codec, bit
depth or colour, so the compatibility gate could not warn.

## Decision

- The media inspector records each clip's video codec, bit depth and colour tags
  (`VideoFormat`). Schema migration 7 (`0007_video_format.sql`) stores them on
  `source_clip`.
- The compatibility gate refuses a sequence whose clips have different colour
  formats (`videoColorMismatch` in `MediaCompatibility.swift`). HDR and SDR clips
  cannot be joined in one sequence.
- For HDR or 10-bit sources the renderer decodes to 10-bit and writes HEVC with the
  source's colour properties. For 8-bit SDR sources it keeps the H.264 path.
- An HDR source whose colour tags the renderer cannot reproduce is refused
  (`LocalExportError.unsupportedVideoFormat`). The app does not convert HDR to SDR.
- Clips imported before migration 7 have no recorded format and still validate.

## Consequences

- ADR-091's sentence "H.264 video and AAC audio" is true only for 8-bit SDR sources.
- Dolby Vision dynamic metadata is not carried; only the HLG base layer is.
- Verification recorded at the time: generated fixtures `hlg.mp4` and
  `hevc-sdr.mp4`, `VideoFormatTests` and the export tests check that output tags
  equal the input, and the author compared one real iPhone HDR recording with its
  export by eye. No wider device coverage has been measured.
- Speed changes and burned-in captions (ADR-111) will have to work on both the
  H.264 and the HEVC path.
