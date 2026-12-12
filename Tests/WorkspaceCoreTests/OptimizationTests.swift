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

@Test func expressionGrammarAndLimits() throws {
    for (source, expected) in [("-2^2", -4.0), ("2^-2", 0.25), ("2^3^2", 512),
                               ("(-2)^2", 4), ("8/2*2-3-1", 4), ("+.5 + 2E-1", 0.7),
                               ("sin(pi/2)+log(e)+cos(0)+sqrt(4)", 5)] {
        let sample = try ExpressionObjective(source).sample(at: .zero)
        #expect(abs(sample.value-expected) < 1e-12)
    }
    for source in ["", "2x", "x y", "x)", "(y", "x+", "sin x", "z", "1e", "1e999",
                   "x;exit()", "sqrt()", "x=1", String(repeating: "-", count: 40)+"x",
                   String(repeating: "x+", count: 40)+"x", String(repeating: " ", count: 512)+"x"] {
        #expect(throws: ExpressionError.self) { try ExpressionObjective(source) }
    }
}

@Test func expressionDerivativesAndClassroomMinima() throws {
    var settings = OptimizationSettings()
    settings.method = .newton
    settings.stepSize = 1
    for (source, preset) in [("(x^2+4*y^2)/2", ObjectivePreset.quadratic),
                             ("(1-x)^2+100*(y-x^2)^2", .rosenbrock),
                             ("(x^2-1)^2+y^2", .doubleWell),
                             ("(x^2+100*y^2)/2", .illConditioned)] {
        let objective = try ExpressionObjective(source)
        for p in [preset.start, .zero, SIMD2(0.35,-0.6)] {
            let actual = objective.sample(at: p), exact = preset.sample(at: p)
            #expect(abs(actual.value-exact.value) < 1e-10)
            #expect(simd_length(actual.gradient-exact.gradient) < 1e-10)
            for i in 0..<2 { #expect(simd_length(actual.hessian[i]-exact.hessian[i]) < 1e-10) }
        }
        var lab = try OptimizationLab(objective: .custom(objective), start: preset.start, settings: settings)
        #expect(!lab.grid.contours.isEmpty)
        while lab.run.canStep { lab.step() }
        #expect(lab.run.status == .converged)
        #expect(abs(lab.run.current.value) < 1e-10)
        if preset == .rosenbrock { #expect(simd_length(lab.run.current.point-SIMD2(1,1)) < 1e-5) }
        if preset == .quadratic { #expect(lab.run.current.point == .zero) }
    }
}

@Test func mixedFunctionHessianMatchesFiniteDifferences() throws {
    let point = SIMD2(1.3,0.6)
    for source in ["sin(x*y)+cos(x)+exp(y-x)", "log(x)+sqrt(x+y)+x/y", "x^y + x^-2 + y^0.5"] {
        let objective = try ExpressionObjective(source)
        let sample = objective.sample(at: point)
        for axis in 0..<2 {
            let h = 1e-5
            var delta = SIMD2<Double>.zero
            delta[axis] = h
            let a = objective.sample(at: point-delta), b = objective.sample(at: point+delta)
            #expect(abs((b.value-a.value)/(2*h)-sample.gradient[axis]) < 1e-7)
            #expect(simd_length((b.gradient-a.gradient)/(2*h)-sample.hessian[axis]) < 1e-7)
        }
    }
}

@Test func excludedCellsAndInvalidEditsPreserveTrace() throws {
    for source in ["log(x)", "1/x", "sqrt(x-1)", "exp(1000)", "x^-2", "0^0", "(-1)^0.5", "1/exp(1000)"] {
        let objective = try ExpressionObjective(source)
        #expect(!objective.sample(at: .zero).value.isFinite)
        #expect(throws: OptimizationError.self) { try OptimizationRun(objective: objective, start: .zero) }
    }
    let boundary = try ExpressionObjective("sqrt(x)").sample(at: .zero)
    #expect(boundary.value == 0 && !boundary.isFinite)
    let fractional = try ExpressionObjective("x^2.5").sample(at: .zero)
    #expect(fractional.value == 0 && !fractional.isFinite)
    let constant = try ExpressionObjective("sqrt(0)+x").sample(at: .zero)
    #expect(constant.isFinite && constant.gradient == SIMD2(1,0))
    let pole = try ObjectiveGrid(objective: ExpressionObjective("1/(x-0.02)"), domain: PlanarDomain())
    #expect(!pole.validCells[32])
    #expect(pole.contours.allSatisfy { ($0.a.x-0.02)*($0.b.x-0.02) >= 0 })

    var lab = try OptimizationLab(objective: .preset(.quadratic), start: .zero, settings: OptimizationSettings())
    try lab.apply("log(x) + y^2", start: SIMD2(0.25,1))
    #expect(!lab.grid.contours.isEmpty)
    #expect(lab.grid.contours.allSatisfy { $0.a.x > 0 && $0.b.x > 0 })
    lab.step()
    let record = lab.run.current
    #expect(record.iteration == 1)
    #expect(record.decision?.invalidTrials == 1)
    #expect(record.stepSize == 0.05)
    let range = lab.grid.range
    for source in ["sin(", "log(x) + y^2", "sqrt(x)", "log(x-4)"] {
        let start = source == "log(x-4)" ? SIMD2(5.0,0) : .zero
        #expect(throws: ExpressionError.self) { try lab.apply(source, start: start) }
        #expect(lab.grid.range == range && lab.run.current.point == record.point)
        #expect(lab.selected == 1 && lab.run.objective.formula == "log(x) + y^2")
    }
    lab.inspect(0)
    #expect(lab.selected == 0 && lab.run.current.iteration == 1)
    try lab.restart(start: SIMD2(1,1), settings: OptimizationSettings())
    #expect(lab.run.records.count == 1 && lab.selected == 0)
}

@Test func recordedDecisionsReconstructAcceptedSteps() throws {
    for method in OptimizationMethod.allCases {
        var settings = OptimizationSettings()
        settings.method = method
        settings.stepSize = 1
        let source = method == .newton ? "(x^2-1)^2+y^2" : "(x^2+4*y^2)/2"
        var run = try OptimizationRun(objective: ExpressionObjective(source), start: SIMD2(0.1,1), settings: settings)
        #expect(run.current.decision == nil)
        for _ in 0..<20 where run.canStep {
            let previous = run.current
            run.step()
            let decision = try #require(run.current.decision)
            #expect(run.current.iteration == previous.iteration+1)
            #expect(previous.point + decision.multiplier*decision.direction == run.current.point)
            let reductions = decision.invalidTrials + decision.insufficientDecrease
            #expect(decision.initialMultiplier*pow(0.5,Double(reductions)) == decision.multiplier)
            let gradient = run.objective.sample(at: previous.point).gradient
            let slope = dot(gradient,decision.direction)
            #expect(decision.armijoBound == previous.value + 1e-4*decision.multiplier*slope)
            #expect(run.current.value <= decision.armijoBound)
            #expect(run.current.value < previous.value)
        }
        if method == .newton { #expect(run.records[1].hessianShift > 0) }
        if method == .gradient { #expect(run.records[1].decision?.insufficientDecrease == 1) }
        if method == .momentum { #expect(run.records.contains { $0.decision?.momentumRestarted == true }) }
    }
    var failed = try OptimizationRun(objective: ExpressionObjective("log(x)"), start: SIMD2(1e-10,0))
    failed.step()
    #expect(failed.status == .lineSearchFailed && failed.records.count == 1)
}

@Test func additionalClassroomExamplesReachKnownSolutions() throws {
    var settings = OptimizationSettings()
    settings.method = .newton
    settings.stepSize = 1
    let examples = [
        ("(x+y-3)^2 + (x-y+1)^2", SIMD2(-2.0,1), SIMD2(1.0,2)),
        ("(x^2+y-11)^2+(x+y^2-7)^2", SIMD2(2.8,1.8), SIMD2(3.0,2)),
        ("x-log(x)+(y-1)^2", SIMD2(0.5,-1), SIMD2(1.0,1)),
        ("exp(x)-x+1-cos(y)", SIMD2(1.0,0.5), SIMD2<Double>.zero)
    ]
    for (source,start,solution) in examples {
        var run = try OptimizationRun(objective: ExpressionObjective(source), start: start, settings: settings)
        while run.canStep { run.step() }
        #expect(run.status == .converged)
        #expect(simd_length(run.current.point-solution) < 2e-6)
    }
}
