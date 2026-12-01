# M3.2 rounded-return launch validation

2026-12-01 · Base `4d692af` · Local branch `feature/m3-2-follow-up`

A beam with a rounded +X return could accept a row at or beyond `fieldHalfExtent - 0.25` and fail when constructing its solver. Beam validation and solver construction now use the same strict X limit. Seeded variation uses beam validation to fall back to the original launch if jitter would cross the limit. The limit applies to rounded beams and leaves the open-funnel placement rules intact.

The regression uses a field half-extent of 16. It covers the nearest representable X inside the limit, rejection at and beyond the limit, retention of the previous row after rejection, direct beam validation, seeded jitter fallback, and open-funnel placement at the same X.

- `git diff --check` and shell syntax checks with `zsh -n` passed. Git ancestry confirms PRs #1–#4 are on the base revision. Local links in the updated handoff resolve.
- `TMPDIR=/private/tmp/ CREATIVE_MATH_ARTIFACTS=/tmp/creative-math-m3-2-check ./scripts/verify.sh check` stopped in `scripts/test.sh` with status 127 because `xcode-select` is unavailable on this Linux host. The Swift regression, release packaging, signing, Metal checks, and native UI checks remain unverified.
- `graphify update .` could not run because Graphify is unavailable. The checked-in graph remains at its historical revision.
