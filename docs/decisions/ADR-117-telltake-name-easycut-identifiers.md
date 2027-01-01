# ADR-117: The product is named Telltake; Easycut stays in module names and the `.easycut` extension

**Status:** Accepted, recorded 2026-11-15; renamed 2026-09-21, identifiers set
2026-09-22 (pre-publish checklist items E8 and F2).

## Context

The project began as Easycut. The author renamed the shipping app to Telltake and
owns telltake.com. The repository, the Swift targets, saved settings and every
existing project package already used the old name.

## Decision

- User-facing name: **Telltake** in sentences, menus and documents. Window titles
  and the bundle display name keep the author's lowercase "telltake".
- Bundle identifier `com.telltake.app`; exported project type
  `com.telltake.project`; site telltake.com.
- Unchanged for compatibility: the repository name, the Swift package and target
  names (`EasycutCore`, `EasycutMedia`, `EasycutCloud`, `EasycutMac`), the
  executable name `EasycutMac`, settings keys such as
  `Easycut.review.previewFraction`, and the `.easycut` project package extension.

## Consequences

- Documents use "Telltake" for the product and "Easycut" only for identifiers.
- A project made by any build opens in any later build without renaming.
- Some Core error descriptions still say "Easycut"; the app words errors itself
  (ADR-115), so they reach users only through tools and logs.
- Renaming the modules or the extension later would need a migration and is not
  planned.
