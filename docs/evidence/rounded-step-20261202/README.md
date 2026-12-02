# M3.2 rounded-return launch and step stability

The fetched change at `33c49d1` aligned beam validation with the rounded solver's strict clearance of more than 0.25 units before the +X edge. Rounded comparison playback now applies that same limit during staggered launches even when a caller constructs the comparison from a beam with its rounded display option off. If jitter crosses the limit, playback uses the original seed position.

The rounded Double-precision RK4 solver validates the candidate before publishing position, velocity and step count. The track updates its interpolation position and appends to the trail only after a successful step. The regression uses a deliberately tight return bend and a 0.1 step to trigger rejection, then verifies that retrying with the default 1/240 step gives the same state as a fresh solver. The production timestep and invariant tolerances retain their existing values.

## Baseline

`TMPDIR=/private/tmp/ ./scripts/test.sh` used the integrated source with both regressions added and before applying the fixes. Swift Testing reported 110 tests and five issues. The staggered launch threw at the rounded edge with the option off, and the rejected RK4 step changed position and velocity and prevented retry at the default timestep. The existing Ellis Metal renderer also failed one repeated-image equality assertion in this run.

## Final verification

`TMPDIR=/private/tmp/ CREATIVE_MATH_ARTIFACTS=/private/tmp/creative-math-rounded-final-20261202 ./scripts/verify.sh check` passed on arm64 with Apple Swift 6.3.3 and Metal device access. All 110 Swift Testing tests passed with zero skips, including both new regressions and the Ellis repeated-image assertion. Release packaging and strict code-signature verification passed. The baseline image assertion failed once and passed on this rerun.

`graphify update .` refreshed local code extraction against the patched working tree. The report's build commit identifies the merge commit checked out during extraction. Semantic documentation coverage was outside this refresh.

Native window review and user animation approval remain pending. Only Command Line Tools were installed, so the shared Xcode scheme and UI tests were unavailable.
