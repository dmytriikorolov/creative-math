# Unified workspace and numerical review — 2026-12-28

The inspector starts docked. Select a study to collapse the Library. Use ⇧⌘F for presentation and ⌘I for the inspector. Search accepts preset names, formulas and method keywords. In Optimization Lab drag the starting point, compare the last downhill direction with the accepted step and any rejected extension, and switch the graph metric. Zoom 2× fixes a smaller domain around the current point within the objective bounds. Full plot restores the original domain.

## Reproduction

- Run `./scripts/install-app.sh` to verify, package, back up the old bundle outside Spotlight indexing, install in ~/Applications and refresh registration. Installed build 20261227233036 matched its release binary and plist and passed strict signature verification. Unregistering the temporary bundle returned -10814. Spotlight returned only the installed path. Opened that path and confirmed the process.
- The initial sandbox run skipped eight Metal checks. Device-enabled installation and subsequent `TMPDIR=/private/tmp/ CREATIVE_MATH_ARTIFACTS=$PWD/docs/evidence/unified-final ./scripts/verify.sh check` each passed all 116 tests with no skips, release build and strict signature checks.
- Added regression coverage for negative curvature with widely separated eigenvalues, extreme grid ranges, and line search reconstruction. Swift parsed the updated UI tests. Full Xcode unavailable.
- The first benchmark trapped on a Swift executor assertion at dispatch group notification. Moved completion to the main queue in the validation tool only. Reran `/usr/bin/time -l /private/tmp/creative-math-build/release/LorenzValidation --preset sculpture --representation line --seconds 20 --output docs/evidence/unified-final/lorenz.json`. [Measured report](lorenz.json) covers the offscreen Apple M2 run at 2880×1800. 1,200 frames, zero submission drops or GPU failures, 16.60/20.01/20.58 ms median/p95/p99 frame intervals. Peak benchmark footprint 39,289,384 bytes. Interactive playback and sustained performance remain unmeasured.

## Visual QA pending

Native desktop pipe failed twice. No screenshots or animation approval. At 900×600, 1280×800 and 1440×900 inspect resizing, panel occlusion, keyboard focus, invalid inputs, Reduce Motion, float/dock and snap. Pause mid-step and check that panel changes preserve session state. Verify one exact Step, zoom, drag, playback speed and convergence against the displayed diagnostics.
