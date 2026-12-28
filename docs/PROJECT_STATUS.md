# Project status

[Roadmap v2.0](roadmap.md) starts with M3.4 validation, then M4.2 playback. UX-01 forms the M5.2 foundation. The later feature branch at 9469a23 records [110 passing tests](evidence/rounded-step-20261202/README.md).

Reviewed 2026-12-01 against `main` at `4d692af`. Current work is tracked in [Project handoff](STATUS.md).

## Implementation and review

| Scope | Implementation on `main` | Review and acceptance |
|---|---|---|
| M0–M2 | Native app foundation, Lorenz, static Wormhole and Torus surfaces, floating inspectors | User acceptance recorded on 2026-11-02. [Roadmap](roadmap.md) |
| M3.1 Torus Geodesics | Metric-derived solver, fixed-step transport, diagnostics, bounded trail and particle follow | Actual animation approval pending. [M3.1 evidence](evidence/m3.1-geodesics.md) |
| M3.2 Wormhole Geodesics | Open-funnel comparison and optional rounded +X return, bounded tracks, seeded relaunch and follow reacquisition. Stabilization merged in PR #1 (`252d3fb`). | Prior live desktop smoke review exercised follow and display modes. Rounded-return grid review and actual animation approval remain pending. [M3.2 evidence](evidence/m3-2-stabilization/README.md) |
| UX-01 Library / Workspace | Search, categories and direct study navigation. PR #2 merged at `9f6fbfb`. | Prior desktop search and navigation smoke review. Exact compact sizing, accessibility and full Xcode UI review remain pending. [UX-01 evidence](evidence/ux01/README.md) |
| M4.1 Optimization Foundations | Planar objectives, safeguarded solvers, level sets and diagnostics. PR #3 merged at `3c0a99b`. | Numerical and package checks passed on the feature snapshot. Visual review of the verified build remains pending. [M4.1 evidence](evidence/m4-1/README.md) |
| M3.3 Vector Fields | Four planar fields, Euler/RK4, phase-plane trajectories and transport. PR #4 merged at `56b4a97`. | Numerical and package checks passed on the feature snapshot. Actual desktop review remains pending. [M3.3 evidence](evidence/m3-3/README.md) |

## Verification history

- The November 13 audit captured the gallery and paused Torus/Wormhole views. The M3.2 stabilization pass added a 17-slot open/rounded stress regression and captured live Wormhole output. The captures sample behavior and leave continuous animation, precise compact sizing and sustained performance pending. [Audit evidence](evidence/audit-2026-11-13/README.md) · [M3.2 stabilization](evidence/m3-2-stabilization/README.md)
- The initial device run reported one Ellis rear-marker occlusion assertion failure. The Library branch used a level camera fixture to test a fully occluded rear marker and a visible near marker. The corrected run passed all 98 tests with zero skips, release packaging and strict signature verification. [Library device evidence](evidence/pr-finish-library/README.md)
- The recorded Vector Fields stack check reported 106 tests, with 98 passes and eight Metal skips. Release packaging and strict signature verification passed. Full Xcode UI verification and a device run for the current integrated revision remain outstanding. [Vector Fields check](evidence/m3-3/README.md)

## Architecture and remaining review

Creative Math targets macOS 14+ with Swift 6, SwiftUI, AppKit and Metal. It has no external package dependencies. `WorkspaceCore` contains Double-precision models, validated parameters, bounded histories and camera policies. `CreativeMath` owns the native workspace and session adapters. `LorenzMetal` runs the Float32 Lorenz integration, and `SurfaceMetal` handles surface meshes and geodesic overlays. The original Ellis reference remains in source and tests. [Architecture](architecture.md)

The M3.2 review still needs a macOS desktop with Metal and full Xcode. Check the rounded +X silhouette and grid, centered markers and trails, seeded relaunches, selected-ball follow, pause/step/restart and Torus/Lorenz regression. Capture 1440×900 and 1280×800 point windows and measure sustained frame timing on target hardware. Record user animation decisions separately for Torus and Wormhole. [Verification workflow](DEVELOPMENT_WORKFLOW.md)

Scene documents, undo/redo, export, expression editing and timeline remain deferred. The fixed M0–M8 numbering is recorded in the [roadmap](roadmap.md).
