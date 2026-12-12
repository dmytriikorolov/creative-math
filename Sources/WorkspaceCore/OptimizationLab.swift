import Foundation

public enum LabObjective: Objective2D {
    case preset(ObjectivePreset)
    case custom(ExpressionObjective)

    public var preset: ObjectivePreset? {
        if case .preset(let value) = self { return value }
        return nil
    }
    public var formula: String {
        switch self {
        case .preset(let value): value.formula
        case .custom(let expression): expression.source
        }
    }
    public var domain: PlanarDomain { preset?.domain ?? PlanarDomain() }
    public func sample(at point: SIMD2<Double>) -> ObjectiveSample {
        switch self {
        case .preset(let value): value.sample(at: point)
        case .custom(let expression): expression.sample(at: point)
        }
    }
    public func isDefined(from lower: SIMD2<Double>, to upper: SIMD2<Double>) -> Bool {
        if case .custom(let expression) = self { return expression.isDefined(from: lower, to: upper) }
        return true
    }
}

/// A committed plot and trace. Build replacements before swapping either one.
public struct OptimizationLab: Sendable {
    public private(set) var run: OptimizationRun<LabObjective>
    public private(set) var grid: ObjectiveGrid
    public private(set) var selected = 0

    public init(objective: LabObjective, start: SIMD2<Double>, settings: OptimizationSettings) throws {
        run = try Self.makeRun(objective, start, settings)
        do {
            grid = try ObjectiveGrid(objective: objective, domain: objective.domain)
        } catch {
            throw ExpressionError(message: "No usable plot on [−3, 3]². Check the domain and scale.")
        }
    }

    private static func makeRun(_ objective: LabObjective, _ start: SIMD2<Double>,
                                _ settings: OptimizationSettings) throws -> OptimizationRun<LabObjective> {
        guard settings.isValid else { throw ExpressionError(message: "Check solver settings.") }
        do {
            return try OptimizationRun(objective: objective, start: start, settings: settings)
        } catch {
            throw ExpressionError(message: "Choose a start with finite f, gradient and Hessian. Check log, sqrt, divisors and powers.")
        }
    }

    public mutating func apply(_ source: String, start: SIMD2<Double>) throws {
        if run.objective.preset == nil && run.objective.formula == source {
            try restart(start: start, settings: run.settings)
        } else {
            self = try Self(objective: .custom(ExpressionObjective(source)), start: start, settings: run.settings)
        }
    }

    public mutating func restart(start: SIMD2<Double>, settings: OptimizationSettings) throws {
        run = try Self.makeRun(run.objective, start, settings)
        selected = 0
    }

    public mutating func step() {
        run.step()
        selected = run.current.iteration
    }

    public mutating func inspect(_ index: Int) {
        if run.records.indices.contains(index) { selected = index }
    }
}
