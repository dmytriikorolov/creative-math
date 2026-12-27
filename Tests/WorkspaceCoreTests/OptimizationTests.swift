import Foundation
import simd
import Testing
@testable import WorkspaceCore

@Test func objectiveDerivativesMatchIndependentCentralDifferences() {
    for objective in ObjectivePreset.allCases {
        for point in [SIMD2(-1.2,0.7),SIMD2(0.3,-0.6),SIMD2(1,1)] {
            let s = objective.sample(at: point), h = 1e-5
            #expect(s.isFinite)
            for axis in 0..<2 {
                var delta = SIMD2<Double>.zero; delta[axis] = h
                let a = objective.sample(at: point-delta), b = objective.sample(at: point+delta)
                #expect(abs((b.value-a.value)/(2*h)-s.gradient[axis]) < 1e-5)
                #expect(simd_length((b.gradient-a.gradient)/(2*h)-s.hessian[axis]) < 1e-5)
            }
        }
    }
}

@Test func optimizationMethodsConvergeOnQuadraticAndRepeatExactly() throws {
    for method in OptimizationMethod.allCases {
        var settings = OptimizationSettings(); settings.method = method; settings.stepSize = method == .newton ? 1 : 0.1
        var run = try OptimizationRun(objective: ObjectivePreset.quadratic,start: SIMD2(2,-2),settings: settings)
        var repeated = run
        while run.canStep { run.step(); repeated.step() }
        #expect(run.status == .converged)
        #expect(run.current.gradientNorm <= settings.tolerance && simd_length(run.current.point) < 2e-6)
        #expect(run.records.map(\.point) == repeated.records.map(\.point))
        #expect(zip(run.records,run.records.dropFirst()).allSatisfy { $1.value <= $0.value })
        if method == .newton { #expect(run.current.iteration == 1) }
    }
}

@Test func safeguardedNewtonHandlesNonconvexAndIllConditionedObjectives() throws {
    var settings = OptimizationSettings(); settings.method = .newton; settings.stepSize = 1
    for objective in [ObjectivePreset.rosenbrock,.doubleWell,.illConditioned] {
        var run = try OptimizationRun(objective: objective,start: objective.start,settings: settings)
        while run.canStep { run.step() }
        #expect(run.status == .converged)
        #expect(abs(run.current.value) < 1e-10)
        #expect(run.current.iteration < 200)
    }
    // Start where the double-well Hessian is indefinite: regularization must occur.
    var indefinite = try OptimizationRun(objective: ObjectivePreset.doubleWell,start: SIMD2(0.1,1),settings: settings)
    indefinite.step()
    #expect(indefinite.current.hessianShift > 0 && indefinite.current.value < indefinite.records[0].value)
}

@Test func safeguardsDoNotCallASaddleAMinimumAndLimitsStayBounded() throws {
    var saddle = try OptimizationRun(objective: ObjectivePreset.saddle,start: .zero)
    saddle.step(); #expect(saddle.status == .nonminimum && saddle.current.iteration == 0)
    var settings = OptimizationSettings(); settings.maximumIterations = 3; settings.stepSize = 2
    var run = try OptimizationRun(objective: ObjectivePreset.illConditioned,start: SIMD2(2,2),settings: settings)
    while run.canStep { run.step() }
    #expect(run.status == .iterationLimit && run.records.count == 4)
    #expect(run.records[1].stepSize < settings.stepSize) // actual Armijo reduction
    let frozen = run.current.point
    run.step(); #expect(run.current.point == frozen && run.records.count == 4)
    for value in [Double.nan,.infinity,-1,0] {
        settings.stepSize = value
        #expect(throws: OptimizationError.self) { try OptimizationRun(objective: ObjectivePreset.quadratic,start: .zero,settings: settings) }
    }
    #expect(throws: OptimizationError.self) { try OptimizationRun(objective: ObjectivePreset.quadratic,start: SIMD2(.nan,0)) }
}

@Test func sampledContoursUseTheObjectiveAndRejectInvalidDomains() throws {
    let objective = ObjectivePreset.quadratic
    let grid = try ObjectiveGrid(objective: objective,domain: objective.domain)
    #expect(!grid.contours.isEmpty && grid.values.count == 65*65 && grid.levels.count == 12)
    for segment in grid.contours {
        #expect(grid.domain.contains(segment.a) && grid.domain.contains(segment.b))
        #expect(abs(objective.sample(at: segment.a).value-segment.level) < 0.006)
        #expect(abs(objective.sample(at: segment.b).value-segment.level) < 0.006)
    }
    #expect(throws: OptimizationError.self) { try ObjectiveGrid(objective: objective,domain: PlanarDomain(minimum: .zero,maximum: .zero)) }
    #expect(throws: OptimizationError.self) { try ObjectiveGrid(objective: objective,domain: objective.domain,resolution: Int.max) }
}

@Test func optimizationPlaybackPreservesDefaultTraceAndScalesDuration() throws {
    let model = ObjectivePreset.quadratic
    var reference = try OptimizationRun(objective: model,start: model.start)
    while reference.canStep { reference.step() }
    for mode in OptimizationPlayback.Mode.allCases {
        var baseline: Double?
        for speed in OptimizationPlayback.speeds {
            var clock = OptimizationPlayback()
            var run = try OptimizationRun(objective: model,start: model.start)
            var frames = 0
            while run.canStep && frames < 12000 {
                clock.advance(&run,elapsed: 1.0/60,mode: mode,speed: speed)
                frames += 1
            }
            let duration = Double(frames) * speed / 60
            if mode == .explore {
                #expect((12...20).contains(duration))
            } else {
                #expect(abs(duration - Double(reference.current.iteration)/30) < 0.1)
            }
            if let baseline { #expect(abs(duration - baseline) < 0.1) }
            else { baseline = duration }
            #expect(run.status == reference.status)
            #expect(run.records.map(\.point) == reference.records.map(\.point))
            #expect(run.records.map(\.value) == reference.records.map(\.value))
            #expect(run.records.map(\.gradientNorm) == reference.records.map(\.gradientNorm))
            #expect(run.records.map(\.stepSize) == reference.records.map(\.stepSize))
        }
    }
}

@Test func interpolatedMarkerKeepsAcceptedHistoryUntilArrival() throws {
    for method in OptimizationMethod.allCases {
        var settings = OptimizationSettings()
        settings.method = method
        settings.maximumIterations = 2
        let model = ObjectivePreset.quadratic
        var run = try OptimizationRun(objective: model,start: model.start,settings: settings)
        var clock = OptimizationPlayback()
        for k in 0..<2 {
            let from = run.current.point
            var manual = run
            manual.step()
            clock.advance(&run,elapsed: 1.0/60,mode: .constant,speed: 1)
            let marker = try #require(clock.marker)
            #expect(simd_length(marker - (from + manual.current.point)/2) < 1e-12)
            #expect(run.records.count == k + 1)
            clock.advance(&run,elapsed: 0,mode: .constant,speed: 1)
            #expect(clock.marker == marker)
            clock.advance(&run,elapsed: 1.0/60,mode: .constant,speed: 1)
            #expect(run.current.point == manual.current.point)
        }
        #expect(clock.marker == nil)
        #expect(run.status == .iterationLimit)
    }
}

@Test func curvatureRetainsSmallNegativeEigenvalue() throws {
    struct SteepSaddle: Objective2D {
        func sample(at p: SIMD2<Double>) -> ObjectiveSample {
            ObjectiveSample(value: (1e18*p.y*p.y-p.x*p.x)/2,gradient: SIMD2(-p.x,1e18*p.y),
                            hessian: simd_double2x2(diagonal: SIMD2(-1,1e18)))
        }
    }
    var run = try OptimizationRun(objective: SteepSaddle(),start: .zero)
    run.step()
    #expect(run.status == .nonminimum)
    var sample = SteepSaddle().sample(at: .zero)
    sample.hessian = simd_double2x2(columns: (SIMD2(1,2e9),SIMD2(2e9,1e18)))
    #expect(abs(sample.minimumCurvature + 3) < 1e-12)
}

@Test func lineSearchDiagnosticsReconstructAcceptedSteps() throws {
    var settings = OptimizationSettings()
    settings.stepSize = 1.5
    for method in OptimizationMethod.allCases {
        settings.method = method
        var run = try OptimizationRun(objective: ObjectivePreset.quadratic,start: SIMD2(1,0),settings: settings)
        #expect(run.current.direction == nil)
        for _ in 0..<2 {
            let from = run.current.point
            run.step()
            let record = run.current
            let direction = try #require(record.direction)
            #expect(from + record.acceptedAlpha * direction == record.point)
            #expect(!record.newtonFallback)
        }
        #expect(run.current.momentumRestarted == (method == .momentum))
    }
    settings.method = .gradient
    var ill = try OptimizationRun(objective: ObjectivePreset.illConditioned,start: SIMD2(0,1),settings: settings)
    ill.step()
    #expect(ill.current.backtracks == 7)
    #expect(ill.current.acceptedAlpha == settings.stepSize/128)
}

@Test func gridHandlesExtremeFiniteBoundsAndExactEndpoints() throws {
    struct Wide: Objective2D {
        func sample(at p: SIMD2<Double>) -> ObjectiveSample {
            ObjectiveSample(value: p.x,gradient: SIMD2(1,0),hessian: simd_double2x2(diagonal: .zero))
        }
    }
    let limit = Double.greatestFiniteMagnitude
    let domain = PlanarDomain(minimum: SIMD2(-limit/2,-1),maximum: SIMD2(limit/2,1))
    let grid = try ObjectiveGrid(objective: Wide(),domain: domain,resolution: 9)
    #expect(grid.values.first == domain.minimum.x)
    #expect(grid.values.last == domain.maximum.x)
    #expect(grid.contours.allSatisfy { domain.contains($0.a) && domain.contains($0.b) })
    struct Jump: Objective2D {
        func sample(at p: SIMD2<Double>) -> ObjectiveSample {
            ObjectiveSample(value: p.x < 0 ? -Double.greatestFiniteMagnitude : Double.greatestFiniteMagnitude,
                            gradient: .zero,hessian: simd_double2x2(diagonal: .zero))
        }
    }
    let jump = try ObjectiveGrid(objective: Jump(),domain: PlanarDomain(),resolution: 8)
    #expect(jump.normalized(-limit) == 0 && jump.normalized(0) == 0.5 && jump.normalized(limit) == 1)
    #expect(jump.levels.allSatisfy { $0.isFinite })
    #expect(!jump.contours.isEmpty && jump.contours.allSatisfy { jump.domain.contains($0.a) && jump.domain.contains($0.b) })
}
