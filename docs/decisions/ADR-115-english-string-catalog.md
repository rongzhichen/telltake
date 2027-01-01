# ADR-115: English is the source UI language, through a string catalog; Core returns codes, not sentences

**Status:** Accepted, recorded 2026-11-15; language decided 2026-09-20,
implemented 2026-09-22 (pre-publish checklist item E10).

## Context

The app had no localization path. User-visible sentences were written inline, and
some came from Core types, so a translation would have had to change the portable
core. Much of the copy used engineering terms.

## Decision

- English is the primary interface language. Simplified Chinese is an addition for
  later, not the focus.
- Every user-visible string in `EasycutMac` is a key in
  `Sources/EasycutMac/Resources/Localizable.xcstrings`, looked up with
  `String(localized:bundle: .module)`. Values are inserted with `String(format:)`.
- `scripts/sync_string_catalog.py` keeps the catalog in step with the code, and
  `StringCatalogTests` fails when they disagree.
- Core carries codes instead of sentences. The app's presentation layer
  (`ReviewPresentation`, `ErrorPresentation`, `CompatibilityPresentation`) turns
  them into text.
- Interface vocabulary: line (not utterance), gap or no speech (not context),
  clip (not source), temporary files (not caches).
- The Save Diagnostics report and preview diagnostic details stay in English on
  purpose.

## Consequences

- Adding a language should need only translations in the catalog and an entry in
  `CFBundleLocalizations`.
- **Found on 2026-11-15: the catalog is not in the shipped app.** The resource
  bundle `Easycut_EasycutMac.bundle` inside `dist/telltake.app` contains only an
  `Info.plist`. English displays correctly because each key is the English text.
  Translations added to the catalog would have no effect until the build compiles
  the catalog into the bundle. The roadmap lists this under Track U.
- The same review found text that still bypasses the catalog, for example
  Doubao review notes stored in English, media inspection error reasons, and
  Core's fallback row labels. Those need codes or keys before a second language
  is complete.
