# Canvas-first workspace · 28 December 2026

The workspace opens on Classic Lorenz with both side panels closed. Use ⌘G for Explore, ⌘L to search, ⇧⌘L to toggle the browser, ⌘I for the inspector, ⌘B for the workbench, ⇧⌘F for Focus and the toolbar picker for Research. Space toggles playback, ⌘] steps while paused, ⌘R restarts and ⌘0 resets supported cameras.

## Design and data

- WorkspaceView owns each session. The three presentations change adjacent controls and annotations around one viewport. Explore replaces that viewport and uses independent preview sessions. Returning from Explore can rebuild renderer-local camera and GPU state. Search and inspector alternate in the same window.
- Lorenz shows encoded RK4 time including seed warm-up and pre-roll. Float32 trajectories are device-dependent. Pause and sample trajectory 1 in Research for x, y or z against relative time, or z against x. The initial point is the seeded pre-warm-up point. On demand a same-queue Metal blit copies a 32-byte state and one bounded float4 ring to shared storage. Completion precedes CPU access. Only xyz are plotted, in world coordinates, oldest first. Changing revision invalidates the sample. No readback in the animation loop.
- The toolbar exports CSV for the paused Lorenz trail, vector trajectory and accepted optimization history. Hover over the convergence graph to locate an accepted iterate on the contour map. Dragging on the map edits the initial point. Invalid logarithms break the line. Inspection does not rewind the solver. No historical playback scrubber.
- Demolab's [frontend design](https://github.com/google-gemini/demolab/blob/main/skills/gemini-frontend-design/SKILL.md) and [research visuals](https://github.com/google-gemini/demolab/blob/main/skills/research-visuals/SKILL.md) informed the unboxed previews, limited typography and use of actual solver records. No reference attachments were accessible.

## Verification

Run `TMPDIR=/private/tmp/ CREATIVE_MATH_ARTIFACTS=$PWD/docs/evidence/canvas-verified ./scripts/verify.sh launch` with desktop and GPU access. Swift 6.3.3, macOS 26.5.1, Apple M2, 8 GiB. See [results](results.txt) and [tests](tests.log). The final device run passed 117 tests, zero skips, release packaging, strict signature and launch. The previous [device attempt](../canvas-final/tests.log) failed one exact pixel equality check at WormholeRenderingTests.swift:41. The same test passed before and after that attempt. Cause unresolved. SurfaceMetal and that test are unchanged.

Earlier sandbox runs in canvas-controls and canvas-studio skipped eight of 116 tests. canvas-atlas skipped nine of 117. Their builds and signatures passed, sandbox launches failed with -10827. The subsequent [device run](../canvas-device/results.txt) passed all 117 and launched. The final bundle was also opened with open -n. Swift parsed UITests/WorkspaceUITests.swift and git diff --check passed for source and tests. Full Xcode unavailable. The UI suite did not run.

[Offscreen report](../canvas-device/lorenz.json) and [timing](../canvas-device/timing.log) from `/usr/bin/time -l /private/tmp/creative-math-build/release/LorenzValidation --preset classic --representation line --seconds 20 --output docs/evidence/canvas-device/lorenz.json` before the final UI changes. AC power, release, 2880 × 1800 pixels, 12 paths, 2048 points. 1199 frames, zero submission drops or GPU failures. Frame interval median/p95/p99 16.61/19.71/20.63 ms, GPU command 0.77/0.94/1.22 ms. Peak benchmark footprint 40,829,480 bytes. Interactive and sustained performance unmeasured.

Graphify explain WorkspaceView and [graphify update .](../canvas-final/graph.log) ran. The refresh used a source copy in /private/tmp/creative-math-canvas.9FlpKc to preserve pre-existing graph changes. No semantic refresh.

## Pending visual acceptance

Native desktop pipe failed to start, including by app path and bundle ID. No screenshots. Inspect 1280 × 800, 1440 × 900, 1920 × 1200 and fullscreen. Check focus overlay occlusion during camera interaction, paused mode continuity, editing and invalid input, floating panel snap, narrow workbenches, keyboard focus, Reduce Motion, export dialogs and actual animation. Geometry uses existing diagnostics and configuration. No new curvature calculations or independent solvers.
