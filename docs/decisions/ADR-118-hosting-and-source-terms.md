# ADR-118: Private repository with source-available terms; site on Cloudflare Pages, downloads on R2

**Status:** Accepted, recorded 2026-11-15; decided 2026-09-22 (pre-publish
checklist items G6 and G9).

## Context

A downloadable build needs a public page, a public download and a public privacy
statement. The author chose to keep the repository private, which rules out the
free tier of GitHub Pages and GitHub Releases as the download location.

## Decision

- **Terms.** `LICENSE` states source-available terms, not an open-source licence:
  people given access may read, build and evaluate; redistribution, published
  modifications and commercial use need written permission. Recordings,
  transcripts and evaluation evidence are not covered.
- **Site.** `site/` is plain HTML served by Cloudflare Pages for telltake.com.
  The privacy, changelog, terms and evidence pages are generated from
  `docs/privacy.md`, `CHANGELOG.md`, `LICENSE` and `docs/evidence/` by
  `scripts/build_site.py`. The Markdown is the source; the HTML is never edited
  by hand.
- **Downloads.** The DMG is served from a public Cloudflare R2 bucket at
  `downloads.telltake.com`.
- **Support.** `support@telltake.com` through Cloudflare Email Routing.
- **CI.** `.github/workflows/site-check.yml` only runs
  `build_site.py --check`; nothing in the repository deploys.

## Consequences

- The site must not link into the private repository.
- A hand edit to a generated page makes the check fail. On 2026-11-15 the check
  was failing for that reason on `site/changelog/index.html`.
- The check's path filter does not watch `LICENSE` or `docs/evidence/`, so a
  change to either can go unchecked.
- Checked on 2026-11-15: telltake.com, its privacy page and the 1.0.1 DMG
  download all responded.
- ADR-111's hosted service, if it is built, is a separate decision about where
  recordings' audio is processed. It is not covered here.
