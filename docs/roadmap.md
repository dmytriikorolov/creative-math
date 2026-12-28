# Creative Math — Roadmap v2.0

This is the agreed scope and sequence for future agents. It supersedes the incomplete v1 outline, including the old M5 expression editor label (now M8.1). Historical evidence retains its original IDs. Work on one slice at a time. Unmarked future items are planned and deferred until selected.

## Execution order

- P0 — M3.4 first, then M4.2 (first new feature).
- P1 — M5.1, M5.2, then M4.3.
- P2 — M5.3.
- P3 — M5.4.
- P4 — M4.4 and M4.5.
- P5 — M6 in order.
- P6 — M7.
- P7 — M8.

See [project status](PROJECT_STATUS.md) for verified revisions and outstanding reviews. Implementation and passing checks alone do not establish acceptance.

## M0 — Native Application Foundation — ACCEPTED
Deliver: compiling native SwiftUI app, Metal viewport (clear + real primitive), gallery and blank-scene entry, design tokens, draggable inspector with edge snap, keyboard focus. Evidence: xcodebuild log, screenshots at 1440×900 and 1280×800, basic UI tests, no inert controls. Do not implement a general engine.

## M1 — Chaos & Generative Art — ACCEPTED
Deliver: Lorenz numerical model, pause/play/reset/step, orbit camera, live parameter editing, real GPU-rendered trails, curated visual appearance. Evidence: derivative/integration unit tests, screenshot/video of real output, repeatability checks, 20-min performance report on target device.

## M2 — Geometry & Surfaces — ACCEPTED
Deliver: reusable parametric Metal surface renderer, wireframe/shaded representations,
optional 3D coordinate planes/axes/ticks with adjustable density, Wormhole and Torus,
mathematical controls and camera orbit/pan/zoom in the existing floating inspector.
Preserve Lorenz. No universal scene editor, Black–Scholes, KKT, timeline, export or formula editing.
Evidence: formula/normal/seam/validation tests, device rendering checks, real screenshots
at baseline/compact sizes and user visual review. User visual review/acceptance confirmed on 2026-11-02.

The former M2 usability scope (versioned documents, save/load, undo/redo and PNG export)
is deferred to a later explicitly authorized milestone; it is not part of Geometry & Surfaces.

## M3 — Motion & Dynamical Systems

### M3.1 — Geodesic Solver + Torus Geodesics — IMPLEMENTED, REVIEW PENDING
CPU Double metric-derived geodesic equations, deterministic RK4/fixed-step playback,
metric-normalized launch conditions, periodic coordinates, bounded/fading trajectory,
one surface particle, native controls and reuse of the accepted M2 torus renderer/camera.
Evidence: metric/acceleration/constraint tests, actual equatorial circles, restart/pause/step,
extended finite trajectories, measured numerical drift/convergence, device rendering checks
and user review of the actual animation. See [M3.1 evidence](evidence/m3.1-geodesics.md).

M3.1 refinements include live playback/visibility controls and continuous camera following.
They do not change its acceptance status. The subsequent user request separately authorizes M3.2.

### M3.2 — Wormhole Geodesics — IMPLEMENTED, VALIDATION/REVIEW PENDING
User-directed revision: restore the original funnel with a wider square grid and compare
multiple simultaneous starting positions sharing a launch heading and surface speed.
CPU Double RK4 follows the actual funnel's induced metric. Optional rounded +X return, selected
particle follow, bounded history and continuous motion beyond the displayed grid.
Reuse M2 rendering and M3.1 interactions without changing the Torus model. No lensing claims.
Evidence: [full current M3 report](M3_STATUS.md); the earlier Ellis report
is historical. Device checks are recorded. Live animation approval remains pending. Not accepted.

### M3.3 — Vector Fields (merged, desktop review pending)

Four planar fields, Euler/RK4 and phase-plane trajectories. [Numerical evidence](evidence/m3-3/README.md).

### M3.4 — Motion quality, stability and acceptance

Review live Torus and Wormhole separately with the user. Inspect rounded return grid, markers, trails, follow, camera transitions, seeded restart, pause and exact step. Check Vector Fields on desktop and regress Lorenz and static surfaces. Measure sustained GPU timing and memory. Complete full Xcode UI, keyboard, accessibility, compact, Retina and large-window checks.

## M4 — Mathematical Exploration & Optimization

- **M4.1 Optimization Foundations** (merged, visual review pending). Verify the five objectives, analytic derivatives, safeguarded gradient descent, momentum, Newton, contours and diagnostics on the recorded build. [Evidence](evidence/m4-1/README.md).
- **M4.2 Optimization Playback & Visualization**. Default Explore mode targets 12–20 seconds for default quadratic gradient descent at 1×. Slow large early movements, smoothly interpolate accepted positions and accelerate tiny steps. Real iterations uses a constant iteration rate. Step advances exactly once. Offer 0.1×, 0.25×, 0.5×, 1×, 2× and 5×, pause, resume, restart and final inspection. Compare every accepted record and termination reason across modes. Never change learning rate or tolerance to meet timing.
- **M4.3 Mathematical Explanations & Diagnostics**. Live equations, draggable starts, negative gradients, proposed directions, backtracking and accepted steps. Explain behavior with synchronized iteration indicators, objective, log gradient norm, step size and distance to known optima where valid. Optional adaptive zoom with overview.
- **M4.4 Comparative Analysis**. Synchronize gradient descent, momentum and Newton from identical starts. Compare Euler/RK4 and side-by-side configurations including Lorenz. Show relevant energy, error and convergence graphs.
- **M4.5 3D Optimization Landscapes**. Render interactive surfaces with adjustable camera and styling, animated trajectories, gradient arrows and simultaneous algorithms. Synchronize surface, contours and convergence plots.

## M5 — Creative Workspace & Persistence

- **M5.1 Visual Design & Interaction Polish**. Distraction-free fullscreen, collapsible controls, inspector auto-hide, refined math typography and numeric alignment, shared camera and playback conventions, palettes, trajectory styling, optional axes, grids and annotations. Verify keyboard access and Reduce Motion.
- **M5.2 Library & Discovery**. UX-01 shipped categorized search and navigation ([review pending](evidence/ux01/README.md)). Add real rendered previews, recent experiments, favorites, saved presets, explanations and keyword, equation, objective, algorithm and alias search. Searching Rosenbrock must find Optimization Lab.
- **M5.3 Project Persistence**. Versioned save/open, duplicate variations, restore parameters, appearance and camera, undo/redo. Test round trips, invalid documents and unknown versions.
- **M5.4 High-Resolution Image Export**. Reproducible artwork-only PNG at selectable resolution. Verify dimensions and absence of interface elements.

## M6 — Mathematical Experiment Collection

Start with the first three. Each study needs validated math, explanations, meaningful controls, curated presets and applicable shared workspace features.

1. M6.1 Double Pendulum — chaos and classical mechanics
2. M6.2 Three-Body Problem — orbital dynamics
3. M6.3 Reaction–Diffusion — pattern formation and PDEs
4. M6.4 Strange Attractor Collection — nonlinear dynamics
5. M6.5 Möbius Strip & Klein Bottle — topology
6. M6.6 Fourier Epicycles — harmonic analysis
7. M6.7 Mandelbrot & Julia Sets — complex dynamics
8. M6.8 Wave Interference — wave mechanics
9. M6.9 Minimal Surfaces — differential geometry

## M7 — Animation Studio & Publishing

- **M7.1 Timeline & Keyframes**. Scrub and interpolate parameter, camera and appearance tracks.
- **M7.2 Cinematic Rendering**. Reproducible offline frame sequences, camera paths and transitions with selectable duration, resolution and frame rate. Verify independence from live frame timing.
- **M7.3 Video Export**. Clean footage, progress, cancellation and reusable configurations.

## M8 — Programmable Mathematics & Advanced Analysis

- **M8.1 Mathematical Expression Editor**. User functions through restricted grammar and validated AST, live previews, clear domain and validation errors. Test malformed input and complexity limits. Never execute arbitrary user code.
- **M8.2 Advanced Optimization**. Equality and inequality constraints, Lagrange multipliers, KKT conditions, feasible regions and solver comparisons.
- **M8.3 Financial Mathematics**. Interactive Black–Scholes pricing, sensitivity analysis and mathematical explanations.

## Exit rule
No milestone is done merely because code was written. It is done when acceptance tests are run, actual screenshots are reviewed, and limitations are recorded. If macOS/Xcode is unavailable to the agent, mark hardware-dependent gates pending and provide exact local verification instructions.
