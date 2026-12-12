# Optimization Lab — custom objectives and step inspection

2026-12-12 · `feature/optimization-expressions` · base `4d692af`. See the [walkthrough](../../../README.md#optimization-lab) for inputs and syntax.

## Executed on Linux x86_64

- `CREATIVE_MATH_ARTIFACTS=/tmp/cm-check ./scripts/verify.sh check` exited 127 at `scripts/test.sh:6` because `xcode-select` is unavailable. The script stopped before Swift Testing, release packaging and signature verification.
- Swift 6.0.3 from the signed Swift Linux distribution. `swift build --target WorkspaceCore --scratch-path /tmp/cm-native -j 4` reported missing module `simd` at CameraProjection.swift:2. The Apple framework targets cannot build here.
- `swift -frontend -parse` succeeded for all six changed Swift files. This checks syntax only.
- [Swift Testing log](tests.log) from `swift test --package-path /tmp/lab -j 4 --disable-xctest` — 12 passed, zero failed, zero skipped. A temporary SwiftPM package linked the four changed WorkspaceCore files and OptimizationTests.swift directly from this checkout. Its local simd module supplied two indexed SIMD2 columns for simd_double2x2, a two-component dot product and Euclidean length. No substitute was added to the app or repository targets.
- Eleven of these were repository tests (five existing, six new). Analytic preset comparisons used 1e-10 absolute tolerance. Mixed gradient and Hessian differences used h = 1e-5 and tolerance 1e-7. The tests cover grammar limits, finite derivatives, invalid starts, an off-grid pole, trace preservation, accepted steps and rejected trials, negative curvature, iteration limits and line-search exhaustion. Additional examples included Himmelblau, a coupled quadratic, x−log(x)+(y−1)² and exp(x)−x+1−cos(y).
- One temporary main-actor test exercised the extracted OptimizationSession methods. Swift Observation compiled but its Linux library failed to link on swift::threading::fatal. The smoke run omitted @Observable and SwiftUI. It applied Rosenbrock, stepped, paused by selecting record zero, rejected an invalid log start, applied a valid plot point, stepped, changed method, restarted and returned to a preset. This caught a Swift exclusivity trap on restart. Capturing the committed start before mutating the Lab fixed it.
- An early test expected two quadratic halvings at (0.1, 1). The first halving already satisfies Armijo (2.00125 ≤ 2.0041995). Corrected the expectation and checked the recorded bound against the starting gradient and direction.

## Source inspection

The parser constructs a bounded arithmetic tree. Forward differentiation carries the value, two partials and three independent second partials in Double precision. A candidate plot and run commit together, with grid reuse on start and solver changes. Cell interval checks can exclude extra cells near domain boundaries. Plots remain finite-resolution approximations. The inspector uses accepted records, with a separate run outcome. For log(x)+y² at (0.25, 1), d = (−4, −2). The first trial leaves the domain. The test verifies one rejected trial and α = 0.05, giving (0.05, 0.9).

Reviewed SwiftPM discovery, Xcode core source membership, the existing scrollable inspector and Simulation menu shortcuts. Traversed OptimizationRun with graphify and ran `graphify update .` in a temporary source mirror to keep generated graph churn out of the feature diff. No semantic documentation refresh.

## Mac follow-up

**VISUAL QA NOT RUN.** The app, Apple simd, Metal tests, Xcode scheme, keyboard focus and actual Canvas output require a Mac. Run sequentially from the repository root on macOS 14+ with Swift 6, a Metal device and a logged-in desktop.

```sh
TMPDIR=/private/tmp/ ./scripts/verify.sh check
TMPDIR=/private/tmp/ ./scripts/verify.sh launch
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer ./scripts/verify.sh xcode
```

Check test logs for device skips. Capture the rebuilt app at 1440×900 and 1280×800 points, then check larger Retina layouts. Open Optimization Lab, apply the walkthrough examples, compare the ring and history marker with inspected coordinates, and verify pause, resume, single-step and restart from keyboard and buttons. Enter `sin(` and a negative log start after a successful step. Check that the error is readable and the trace remains intact. Inspect hover, focus, disabled controls, scrolling, snapping, clipping, canvas occlusion and Reduce Motion. Check that switching presets restores their starts and domains.
