# Graph Report - creative-math  (2026-12-02)

## Corpus Check
- 61 files · ~75,249 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 112 file(s) not represented in the graph (top: .log 106, (none) 2, .icns 1)
- WARNING: 112 of 249 files seen (45%) have no supported extractor and are missing from this graph entirely. It may look complete while representing only part of the codebase.

## Summary
- 1144 nodes · 2757 edges · 65 communities (42 shown, 23 thin omitted)
- Extraction: 82% EXTRACTED · 18% INFERRED · 0% AMBIGUOUS · INFERRED: 494 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `af786fcb`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- .run
- LorenzParameters
- WormholeSession
- CameraMetalView
- TorusGeodesicConfiguration
- SurfaceMotionSession
- EllisWormhole
- WormholeBeam
- RoundedWormhole
- FixedStepClock
- SurfaceSession
- TrailFade
- SurfaceRenderer
- PrimitiveRenderer
- MouseView
- SurfaceStyle
- LorenzRenderer
- FocusedValues
- TorusMetric
- WorkspaceUITests
- SurfaceViewRenderer
- LorenzGPU
- SurfaceParameters
- build-app.sh
- test.sh
- validate-lorenz.sh
- Package.swift
- Sendable
- OrbitCamera
- Metal
- LorenzRenderer
- WorkspaceView
- SurfaceParameters
- ObjectivePreset
- WorkspaceCore
- LorenzPreset
- WormholeComparison
- GeodesicAppearance
- RoundedWormholeTrack
- .gallery
- Sendable
- NumericControl
- CameraMetalView
- verify.sh
- WormholeLaunch
- VectorTrajectoryStatus
- LorenzValidationOptions

## God Nodes (most connected - your core abstractions)
1. `WormholeSession` - 62 edges
2. `WormholeBeam` - 44 edges
3. `OrbitCamera` - 41 edges
4. `WorkspaceCore` - 35 edges
5. `WorkspaceView` - 35 edges
6. `SurfaceMotionSession` - 33 edges
7. `EllisWormhole` - 33 edges
8. `GeodesicSession` - 32 edges
9. `TorusGeodesicConfiguration` - 32 edges
10. `WormholeComparison` - 30 edges

## Surprising Connections (you probably didn't know these)
- `coordinateGridIsBoundedAndContainsAxesAndTicks()` --calls--> `CoordinateGrid`  [INFERRED]
  Tests/WorkspaceCoreTests/SurfaceTests.swift → Sources/WorkspaceCore/ParametricSurface.swift
- `gpuMatchesCPUReferenceAndResets()` --calls--> `LorenzParameters`  [INFERRED]
  Tests/LorenzMetalTests/LorenzGPUTests.swift → Sources/WorkspaceCore/Lorenz.swift
- `equilibriumIsInvariantAndZAxisMatchesAnalyticDecay()` --calls--> `LorenzParameters`  [INFERRED]
  Tests/WorkspaceCoreTests/LorenzTests.swift → Sources/WorkspaceCore/Lorenz.swift
- `lorenzDerivativeAndEquilibria()` --calls--> `LorenzParameters`  [INFERRED]
  Tests/WorkspaceCoreTests/LorenzTests.swift → Sources/WorkspaceCore/Lorenz.swift
- `packedTransportStaysStableAlongLorenzTrajectory()` --calls--> `LorenzParameters`  [INFERRED]
  Tests/WorkspaceCoreTests/TrailGeometryTests.swift → Sources/WorkspaceCore/Lorenz.swift

## Import Cycles
- None detected.

## Communities (65 total, 23 thin omitted)

### Community 0 - ".run"
Cohesion: 0.17
Nodes (6): LorenzValidation, TimingSamples, ValidationError, .errorDescription, gpuFailure, referenceMismatch

### Community 1 - "LorenzParameters"
Cohesion: 0.22
Nodes (8): LorenzMath, LorenzParameters, .isValid, LorenzReference, parameterValidationAndStableReference(), seededResetAndBatchingAreRepeatable(), stableDynamicsConvergeWithoutRecoveryOrForcedMotion(), supportedParameterCornersRemainFinite()

### Community 2 - "WormholeSession"
Cohesion: 0.09
Nodes (20): WormholeInspector, .body, WormholeSession, .appearance, .beam, .canAdvance, .depthTolerance, .displayedParticle (+12 more)

### Community 3 - "CameraMetalView"
Cohesion: 0.09
Nodes (16): Design, OptimizationInspector, .body, OptimizationSession, OptimizationWorkspace, .body, PlanarPlot, .canStep (+8 more)

### Community 4 - "TorusGeodesicConfiguration"
Cohesion: 0.08
Nodes (28): .segments, GeodesicAppearance, .isValid, GeodesicPlayback, GeodesicTrail, TorusGeodesicConfiguration, .initialState, .isValid (+20 more)

### Community 5 - "SurfaceMotionSession"
Cohesion: 0.10
Nodes (8): SurfaceMotionSession, .canAdvance, .depthTolerance, .displayedParticle, .ellisAppearance, .ellisGeometry, .maximumRenderTracks, .renderBatch

### Community 6 - "EllisWormhole"
Cohesion: 0.08
Nodes (30): EllisWormhole, .axialScale, .camera, .isValid, LegacyFunnelProfile, WormholeConfiguration, .angularMomentum, .initialState (+22 more)

### Community 7 - "WormholeBeam"
Cohesion: 0.16
Nodes (21): RoundedWormholeComparison, WormholeBeam, WormholeLaunchSettings, .isValid, comparisonProducesCrossingsAndDeflectionsThenRetiresEscapedTracks(), continuousLaunchesAreIndependentOfRenderCadence(), continuousLaunchesRecycleOnlyEscapedSlotsAndRepeatTheSeed(), continuousModeStartsWithAnExactRowAndRestoresItAfterRecycling() (+13 more)

### Community 8 - "RoundedWormhole"
Cohesion: 0.16
Nodes (14): RoundedWormhole, .depth, .edge, .launchLimitX, .width, RoundedWormholeSolver, .energyDrift, .surfaceError (+6 more)

### Community 9 - "FixedStepClock"
Cohesion: 0.18
Nodes (9): FixedStepClock, clockAccountsForDroppedTimeAndPreservesFractionalPhase(), clockBoundsCatchupAndValidatesSpeed(), clockIsRefreshIndependentAndPauseDoesNotAccumulate(), equilibriumIsInvariantAndZAxisMatchesAnalyticDecay(), error(), lorenzDerivativeAndEquilibria(), rk4MatchesIndependentDOP853AndConverges() (+1 more)

### Community 10 - "SurfaceSession"
Cohesion: 0.10
Nodes (16): .body, .body, SurfaceSession, .camera, .grid, .parameters, .preset, .style (+8 more)

### Community 11 - "TrailFade"
Cohesion: 0.09
Nodes (13): GeodesicTrails, GeodesicUniforms, RibbonGeometry, TrailFade, .isValid, geodesicPauseFreezesTrailAgeAndStepAgesExactlyOnce(), fadeDelayDurationAndSmoothBoundaries(), fadeDrawRangeNeverOmitsANonzeroEndpoint() (+5 more)

### Community 13 - "PrimitiveRenderer"
Cohesion: 0.13
Nodes (7): Coordinator, MetalViewport, PrimitiveRenderer, RenderError, .errorDescription, unavailable, .studyPreview

### Community 14 - "MouseView"
Cohesion: 0.15
Nodes (4): MouseView, .acceptsFirstResponder, .resizeCursor, PanelMouseRegion

### Community 15 - "SurfaceStyle"
Cohesion: 0.08
Nodes (26): WormholePresentation, .id, surface, .title, trajectories, wireframe, .isFinite, OptimizationMethod (+18 more)

### Community 16 - "LorenzRenderer"
Cohesion: 0.15
Nodes (7): CameraAction, orbit, pan, zoom, Coordinator, LorenzRenderer, LorenzViewport

### Community 17 - "FocusedValues"
Cohesion: 0.14
Nodes (13): CreativeMathApp, .body, FocusedValues, .geodesicSession, .lorenzSession, .planarSession, .surfaceSession, GeodesicSessionKey (+5 more)

### Community 18 - "TorusMetric"
Cohesion: 0.15
Nodes (16): simd, PlanarVectorField, .domain, .isValid, VectorField2D, .isValid, VectorIntegrationSettings, .isValid (+8 more)

### Community 20 - "SurfaceViewRenderer"
Cohesion: 0.16
Nodes (3): Coordinator, SurfaceViewport, SurfaceViewRenderer

### Community 21 - "LorenzGPU"
Cohesion: 0.16
Nodes (10): LorenzGPU, LorenzConfiguration, .historyBytes, .isValid, gpuMatchesCPUReferenceAndResets(), gpuRecoversFromNonFiniteInputWithoutConnectingOldTrail(), gpuRibbonFramesPreserveMathRenderAndFreezeWhenPaused(), gpuRingContentsAndPresetTransitions() (+2 more)

### Community 23 - "SurfaceParameters"
Cohesion: 0.47
Nodes (4): analyticSurfaceNormalsAreOrthogonalToFiniteDifferenceTangents(), coordinateGridIsBoundedAndContainsAxesAndTicks(), torusSamplesSatisfyImplicitSurfaceAndPeriodicSeams(), wormholeHasOpenThroatFixedRimAndContinuousFlatLimit()

### Community 24 - "build-app.sh"
Cohesion: 0.50
Nodes (3): CLANG_MODULE_CACHE_PATH, build-app.sh script, SWIFTPM_MODULECACHE_OVERRIDE

### Community 25 - "test.sh"
Cohesion: 0.50
Nodes (3): CLANG_MODULE_CACHE_PATH, test.sh script, SWIFTPM_MODULECACHE_OVERRIDE

### Community 26 - "validate-lorenz.sh"
Cohesion: 0.50
Nodes (3): CLANG_MODULE_CACHE_PATH, validate-lorenz.sh script, SWIFTPM_MODULECACHE_OVERRIDE

### Community 30 - "Sendable"
Cohesion: 0.20
Nodes (7): CoordinateGrid, .isValid, .spacing, GridSegment, SurfaceSample, SurfaceVertex, surfaceRendererDrawsBothPresetsAndReusesUnchangedMeshes()

### Community 31 - "OrbitCamera"
Cohesion: 0.05
Nodes (24): .body, GeodesicSession, .appearance, .configuration, .fade, .isFollowing, .isPaused, .playbackRate (+16 more)

### Community 32 - "Metal"
Cohesion: 0.12
Nodes (4): Metal, SimulationUniforms, TrajectorySnapshot, LorenzTrails

### Community 33 - "LorenzRenderer"
Cohesion: 0.16
Nodes (13): ObjectiveSample, .minimumCurvature, OptimizationRecord, OptimizationRun, .canStep, .current, OptimizationSettings, .isValid (+5 more)

### Community 34 - "WorkspaceView"
Cohesion: 0.05
Nodes (48): CoreGraphics, GeodesicInspector, LorenzInspector, SurfaceInspector, GeodesicAxisLabels, .body, SurfaceAxisLabels, .body (+40 more)

### Community 35 - "SurfaceParameters"
Cohesion: 0.18
Nodes (9): SurfaceMeshKey, ellis, parametric, SurfaceMesh, SurfaceParameters, .formula, .isValid, .parameters (+1 more)

### Community 36 - "ObjectivePreset"
Cohesion: 0.08
Nodes (24): Objective2D, ObjectivePreset, .domain, doubleWell, .formula, .id, illConditioned, quadratic (+16 more)

### Community 37 - "WorkspaceCore"
Cohesion: 0.05
Nodes (25): AppKit, Foundation, LorenzMetal, MetalKit, Observation, word(), GeodesicGalleryStudy, .body (+17 more)

### Community 38 - "LorenzPreset"
Cohesion: 0.13
Nodes (15): LorenzAppearance, .isValid, LorenzPreset, .appearance, .camera, classic, .configuration, filament (+7 more)

### Community 39 - "WormholeComparison"
Cohesion: 0.15
Nodes (11): .renderBatch, .renderedTrail, .selectedHasDisappeared, .selectedIsVisible, .selectedOutcome, .selectedPosition, .summary, WormholeComparison (+3 more)

### Community 41 - "RoundedWormholeTrack"
Cohesion: 0.17
Nodes (6): WormholeError, .errorDescription, invalidConfiguration, invalidStep, unstableIntegration, RoundedWormholeTrack

### Community 49 - ".gallery"
Cohesion: 0.18
Nodes (9): LorenzError, .errorDescription, invalidConfiguration, metalUnavailable, resourceFailure, GeodesicError, .errorDescription, invalidConfiguration (+1 more)

### Community 50 - "Sendable"
Cohesion: 0.33
Nodes (5): LevelSegment, ObjectiveGrid, PlanarDomain, .isValid, .span

### Community 51 - "NumericControl"
Cohesion: 0.22
Nodes (8): VectorFieldPreset, .defaultParameter, .formula, .id, oscillator, saddle, spiral, vanDerPol

### Community 53 - "verify.sh"
Cohesion: 0.67
Nodes (3): run_check(), verify.sh script, TMPDIR

### Community 54 - "WormholeLaunch"
Cohesion: 0.22
Nodes (8): WormholeLaunch, crossing, deflection, .id, .impactRatio, nearCritical, .summary, .title

### Community 56 - "VectorTrajectoryStatus"
Cohesion: 0.33
Nodes (6): VectorTrajectoryStatus, equilibrium, numericalLimit, ready, running, stepLimit

### Community 59 - "LorenzValidationOptions"
Cohesion: 0.31
Nodes (5): LorenzValidationOptions, OptionsError, .errorDescription, invalid, benchmarkCLIRejectsSilentNoOutputAndUnknownOptions()

## Knowledge Gaps
- **195 isolated node(s):** `.planarSession`, `.geodesicSession`, `.surfaceSession`, `.lorenzSession`, `.body` (+190 more)
  These have ≤1 connection - possible missing edges. (Counts symbols only; 352 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **23 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `WorkspaceView` connect `WorkspaceView` to `WormholeSession`, `CameraMetalView`, `SurfaceMotionSession`, `WorkspaceCore`, `SurfaceSession`, `PrimitiveRenderer`, `FocusedValues`, `OrbitCamera`?**
  _High betweenness centrality (0.072) - this node is a cross-community bridge._
- **Are the 7 inferred relationships involving `WormholeSession` (e.g. with `WorkspaceView` and `.body`) actually correct?**
  _`WormholeSession` has 7 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.planarSession`, `.geodesicSession`, `.surfaceSession` to the rest of the system?**
  _195 weakly-connected nodes found - possible missing edges._
- **Should `WormholeSession` be split into smaller, more focused modules?**
  _Cohesion score 0.08502024291497975 - nodes in this community are weakly interconnected._
- **Why does `WormholeSession` connect `WormholeSession` to `WorkspaceView`, `TorusGeodesicConfiguration`, `SurfaceMotionSession`, `WorkspaceCore`, `WormholeComparison`, `EllisWormhole`, `WormholeBeam`, `SurfaceSession`, `TrailFade`, `OrbitCamera`?**
  _High betweenness centrality (0.071) - this node is a cross-community bridge._
- **Are the 26 inferred relationships involving `WormholeBeam` (e.g. with `WormholeSession` and `.init()`) actually correct?**
  _`WormholeBeam` has 26 INFERRED edges - model-reasoned connections that need verification._
- **Should `CameraMetalView` be split into smaller, more focused modules?**
  _Cohesion score 0.08502415458937199 - nodes in this community are weakly interconnected._