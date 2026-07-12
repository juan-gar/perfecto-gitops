# ADR-0002: App-of-apps root + ApplicationSets for fan-out

Status: accepted · Date: 2026-07-12

## Decision

One root Application per cluster pointing at `environments/<env>/`, which
contains explicit AppProjects plus three ApplicationSets: `platform-charts`,
`platform-config`, and one per tenant. Fan-out uses **list generators only**.

## Context & alternatives

- *Pure app-of-apps (an Application file per component per env)*: maximally
  explicit, ~25 near-identical files per env; every convention change touches
  all of them.
- *Pure ApplicationSets with git/matrix generators*: minimal files, but
  git-directory generators make "what runs in prod" an emergent property of
  the filesystem — adding a directory silently deploys it to every env.

## Consequences

- The per-env element lists are the *inventory*: deploying anything anywhere
  is an explicit, reviewable line in that env's file (e.g. Image Updater
  exists only in dev's list).
- Duplication across the three env files is accepted deliberately —
  blast-radius control over DRY. A prod-only change never touches dev files.
- List generators keep templates dumb; per-app divergence beyond
  name/path/values belongs in overlays, not template conditionals.
