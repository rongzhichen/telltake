# ADR-116: Distribute 1.0 as an ad-hoc signed DMG that is not notarized

**Status:** Accepted, recorded 2026-11-15; decided 2026-09-22 (pre-publish
checklist item F1).

## Context

A Mac app downloaded from the web opens without a warning only if it is signed
with a Developer ID certificate and notarized by Apple. Both need a paid Apple
Developer Program membership. The author chose not to enrol for 1.0.

## Decision

- `scripts/build_macos_app.sh` builds a universal (arm64 and x86_64) release app,
  places both resource bundles in `Contents/Resources`, and signs inside out.
  Without `SIGN_IDENTITY` the signature is ad hoc.
- `scripts/make_dmg.sh` packages `telltake-<version>.dmg`. 1.0.1 is the first
  build that was distributed.
- The site's home and support pages state the first-launch warning and the
  "Open Anyway" steps.
- `scripts/notarize_app.sh` is kept ready. It refuses a signature that is not a
  Developer ID signature.

## Consequences

- Every new user meets a macOS security warning before first launch.
- The Keychain item has no access group and the build is ad hoc signed. The
  pre-publish checklist (H14) expects that a later Developer ID build will not see
  keys saved by an ad hoc build; this has not been tested.
- ADR-111 makes "no security warning on install" part of being usable by a
  stranger. Joining the Apple Developer Program is an open decision in
  the internal roadmap.
