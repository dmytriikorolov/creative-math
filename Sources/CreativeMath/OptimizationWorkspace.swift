import SwiftUI
import Observation
import WorkspaceCore

@MainActor @Observable
final class OptimizationSession {
    var settings = OptimizationSettings()
    var isRunning = false
    var editingCustom = false
    var expression = "(1-x)^2 + 100*(y-x^2)^2" { didSet { failure = nil } }
    var initialX = "-1.2" { didSet { failure = nil } }
    var initialY = "1" { didSet { failure = nil } }
    private(set) var lab: OptimizationLab?
    private(set) var failure: String?
    var objective: LabObjective { run?.objective ?? .preset(.quadratic) }
    var start: SIMD2<Double> { run?.records.first?.point ?? ObjectivePreset.quadratic.start }
    var run: OptimizationRun<LabObjective>? { lab?.run }
    var grid: ObjectiveGrid? { lab?.grid }
    var selected: Int { lab?.selected ?? 0 }
    var pending: Bool {
        editingCustom && (objective.preset != nil || expression != objective.formula ||
                         Double(initialX) != start.x || Double(initialY) != start.y)
    }

    init() { select(.quadratic) }

    func select(_ value: ObjectivePreset?) {
        isRunning = false
        editingCustom = value == nil
        failure = nil
        guard let value else { return }
        do {
            lab = try OptimizationLab(objective: .preset(value), start: value.start, settings: settings)
        } catch { failure = error.localizedDescription }
    }

    func apply() {
        isRunning = false
        guard let x = Double(initialX), let y = Double(initialY),
              (-5...5).contains(x), (-5...5).contains(y) else {
            failure = "Enter X and Y between −5 and 5."
            return
        }
        do {
            try lab?.apply(expression, start: SIMD2(x,y))
            failure = nil
        } catch { failure = error.localizedDescription }
    }

    func setStart(_ point: SIMD2<Double>) {
        isRunning = false
        if editingCustom {
            initialX = String(point.x)
            initialY = String(point.y)
            apply()
        } else {
            do {
                try lab?.restart(start: point, settings: settings)
                failure = nil
            } catch { failure = error.localizedDescription }
        }
    }

    func restart() {
        isRunning = false
        do {
            let committedStart = start
            try lab?.restart(start: committedStart, settings: settings)
        } catch { failure = error.localizedDescription }
    }

    func step() {
        lab?.step()
        if run?.canStep != true { isRunning = false }
    }

    func inspect(_ index: Int) {
        isRunning = false
        lab?.inspect(index)
    }
}

struct OptimizationInspector: View {
    @Bindable var session: OptimizationSession
    var body: some View {
        VStack(alignment: .leading,spacing: 12) {
            Text("Optimization / Local methods").font(Design.section)
            Picker("Objective", selection: Binding(get: {
                session.editingCustom ? nil : session.objective.preset
            }, set: session.select)) {
                ForEach(ObjectivePreset.allCases) { Text($0.rawValue).tag(Optional($0)) }
                Text("Custom").tag(ObjectivePreset?.none)
            }.accessibilityIdentifier("optimizationObjective")
            if session.editingCustom {
                TextField("f(x,y)", text: $session.expression, axis: .vertical)
                    .accessibilityLabel("Custom objective in x and y")
                    .font(Design.numeric).lineLimit(1...4).textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("optimizationExpression")
                Text("Use * and ^, sin, cos, exp, log, sqrt, pi or e. Click the plot to apply at a point.")
                    .font(Design.metadata).foregroundStyle(Design.secondary)
                HStack {
                    Text("X")
                    TextField("Initial X", text: $session.initialX)
                    Text("Y")
                    TextField("Initial Y", text: $session.initialY)
                }.font(Design.numeric).onSubmit { session.apply() }
                Button("Apply function and start") { session.apply() }
                    .accessibilityIdentifier("optimizationApply")
                if session.pending {
                    Text("Edits pending. Plot and controls use the last applied function and start.")
                        .font(Design.metadata).foregroundStyle(Design.secondary)
                }
            } else {
                Text(session.objective.formula).font(Design.numeric).fixedSize(horizontal: false,vertical: true)
            }
            if let failure = session.failure { Text(failure).foregroundStyle(Design.error).fixedSize(horizontal: false, vertical: true) }
            Picker("Method",selection: Binding(get: { session.settings.method },set: { session.settings.method = $0; session.restart() })) {
                ForEach(OptimizationMethod.allCases) { Text($0.rawValue).tag($0) }
            }.accessibilityIdentifier("optimizationMethod")
            HStack {
                Button(session.isRunning ? "Pause" : "Run") { session.isRunning.toggle() }
                    .disabled(session.run?.canStep != true).accessibilityIdentifier("optimizationRun")
                Button("Step") { session.step() }.disabled(session.isRunning || session.run?.canStep != true)
                    .accessibilityIdentifier("optimizationStep")
                Button("Restart") { session.restart() }.accessibilityIdentifier("optimizationRestart")
            }
            if !session.editingCustom {
                NumericControl(title: "Initial X", value: Binding(get: { session.start.x }, set: {
                    session.setStart(SIMD2($0,session.start.y))
                }), range: -5...5, step: 0.1)
                NumericControl(title: "Initial Y", value: Binding(get: { session.start.y }, set: {
                    session.setStart(SIMD2(session.start.x,$0))
                }), range: -5...5, step: 0.1)
            }
            if let run = session.run {
                IterationInspector(run: run, selected: session.selected, inspect: session.inspect, running: session.isRunning)
            }
            NumericControl(title: "Initial step size",value: Binding(get: { session.settings.stepSize },set: { session.settings.stepSize = $0; session.restart() }),range: 0.000001...2,step: 0.01)
            if session.settings.method == .momentum {
                NumericControl(title: "Momentum β",value: Binding(get: { session.settings.momentum },set: { session.settings.momentum = $0; session.restart() }),range: 0...0.99,step: 0.01)
            }
            NumericControl(title: "Gradient tolerance",value: Binding(get: { session.settings.tolerance },set: { session.settings.tolerance = $0; session.restart() }),range: 0.000001...0.01,step: 0.000001)
            NumericControl(title: "Iteration limit",value: Binding(get: { Double(session.settings.maximumIterations) },set: { session.settings.maximumIterations = Int($0); session.restart() }),range: 100...20000,step: 100,deferred: true)
            Text("Settings restart the trace. Click the plot to set a start. Inspecting a step pauses playback. Run continues from the latest point.")
                .font(Design.metadata).foregroundStyle(Design.secondary).fixedSize(horizontal: false,vertical: true)
        }
        .buttonStyle(.bordered).controlSize(.large)
    }
}

struct OptimizationWorkspace: View {
    var session: OptimizationSession
    var inspectorVisible: Bool
    var body: some View {
        VStack(alignment: .leading,spacing: 12) {
            Text(session.objective.preset?.rawValue ?? "Custom objective").font(Design.title)
            Text(session.objective.formula).font(Design.numeric).foregroundStyle(Design.secondary).lineLimit(2).help(session.objective.formula)
            if !inspectorVisible, let failure = session.failure {
                Text(failure).font(Design.metadata).foregroundStyle(Design.error)
            }
            GeometryReader { geometry in
                Canvas { context,size in
                    guard let grid = session.grid else { return }
                    let plot = PlanarPlot(domain: grid.domain,size: size)
                    var clipped = context
                    clipped.clip(to: Path(plot.frame))
                    let n = grid.resolution, span = max(1e-12,grid.range.upperBound-grid.range.lowerBound)
                    for y in 0..<n { for x in 0..<n {
                        guard grid.validCells[y*n+x] else { continue }
                        let low = grid.domain.minimum+grid.domain.span*SIMD2(Double(x),Double(y))/Double(n)
                        let high = low+grid.domain.span/Double(n)
                        let a = plot.point(low), b = plot.point(high)
                        let t = (grid.values[y*(n+1)+x]-grid.range.lowerBound)/span
                        clipped.fill(Path(CGRect(x: a.x,y: b.y,width: b.x-a.x+0.5,height: a.y-b.y+0.5)),with: .color(Design.accent.opacity(0.03+0.18*t)))
                    } }
                    var contours = Path()
                    for line in grid.contours { contours.move(to: plot.point(line.a)); contours.addLine(to: plot.point(line.b)) }
                    clipped.stroke(contours,with: .color(Design.secondary.opacity(0.5)),lineWidth: 0.7)
                    if let records = session.run?.records, let first = records.first {
                        var path = Path(); path.move(to: plot.point(first.point))
                        for record in records.dropFirst() { path.addLine(to: plot.point(record.point)) }
                        clipped.stroke(path,with: .color(.orange.opacity(0.9)),lineWidth: 1.7)
                        let start = plot.point(first.point)
                        clipped.stroke(Path(ellipseIn: CGRect(x: start.x-4,y: start.y-4,width: 8,height: 8)),with: .color(Design.primary),lineWidth: 1)
                        let chosen = plot.point(records[session.selected].point)
                        let ring = CGRect(x: chosen.x-8,y: chosen.y-8,width: 16,height: 16)
                        clipped.stroke(Path(ellipseIn: ring),with: .color(Design.primary),lineWidth: 2)
                        if let last = records.last {
                            let head = plot.point(last.point)
                            clipped.fill(Path(ellipseIn: CGRect(x: head.x-4,y: head.y-4,width: 8,height: 8)),with: .color(.orange))
                        }
                    }
                    plot.drawAxes(context: &context)
                }
                .contentShape(Rectangle())
                .gesture(SpatialTapGesture().onEnded { value in
                    let plot = PlanarPlot(domain: session.objective.domain,size: geometry.size)
                    if plot.frame.contains(value.location) {
                        session.setStart(plot.world(value.location))
                    }
                })
            }
            .accessibilityLabel("Objective level sets and optimization trajectory. Use Initial X and Initial Y to choose a start with the keyboard.")
            if let grid = session.grid {
                Text(String(format: "Sampled f: %.3g … %.3g · brighter = higher · blank = excluded · ring = selected",grid.range.lowerBound,grid.range.upperBound))
                    .font(Design.metadata).foregroundStyle(Design.secondary)
            }
            Text("Objective value / iteration (linear scale)").font(Design.metadata).foregroundStyle(Design.secondary)
            Canvas { context,size in
                guard let records = session.run?.records, records.count > 1 else { return }
                let values = records.map(\.value), low = values.min()!, high = values.max()!
                let scale = max(abs(low),abs(high),1e-300)
                let span = high/scale-low/scale
                var path = Path()
                for (i,r) in records.enumerated() {
                    let fraction = span > 0 ? (r.value/scale-low/scale)/span : 0
                    let point = CGPoint(x: Double(i)/Double(records.count-1)*size.width,
                                        y: (1-fraction)*max(1,size.height-8)+4)
                    if i == session.selected {
                        context.fill(Path(ellipseIn: CGRect(x: point.x-4,y: point.y-4,width: 8,height: 8)),with: .color(Design.primary))
                    }
                    if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
                }
                context.stroke(path,with: .color(Design.accent),lineWidth: 1.5)
                context.draw(Text(String(format: "%.3g → %.3g",records.first!.value,records.last!.value)).font(Design.numeric).foregroundStyle(Design.secondary),at: CGPoint(x: size.width/2,y: 12))
            }.frame(height: 88).accessibilityLabel("Objective history; current value in diagnostics")
            if let run = session.run, !session.objective.domain.contains(run.records[session.selected].point) {
                Text("Selected iterate lies outside the displayed domain. The trace is clipped; solver coordinates remain unchanged.")
                    .font(Design.metadata).foregroundStyle(Design.error)
            }
        }
        .padding(24).padding(.trailing,inspectorVisible ? 328 : 0).padding(.bottom,56)
        .task(id: session.isRunning) {
            while session.isRunning && !Task.isCancelled {
                session.step()
                try? await Task.sleep(for: .milliseconds(33))
            }
        }
    }
}

// Shared 2D display mapping: equal units on both axes, no solver state here.
struct PlanarPlot {
    let domain: PlanarDomain
    let frame: CGRect
    init(domain: PlanarDomain,size: CGSize) {
        self.domain = domain
        let scale = max(1,min(max(1,size.width-56)/domain.span.x,max(1,size.height-48)/domain.span.y))
        let width = domain.span.x*scale, height = domain.span.y*scale
        frame = CGRect(x: (size.width-width)/2+12,y: (size.height-height)/2-8,width: width,height: height)
    }
    func point(_ p: SIMD2<Double>) -> CGPoint {
        CGPoint(x: frame.minX+(p.x-domain.minimum.x)/domain.span.x*frame.width,y: frame.maxY-(p.y-domain.minimum.y)/domain.span.y*frame.height)
    }
    func world(_ p: CGPoint) -> SIMD2<Double> {
        domain.minimum+domain.span*SIMD2((p.x-frame.minX)/frame.width,(frame.maxY-p.y)/frame.height)
    }
    func drawAxes(context: inout GraphicsContext) {
        context.stroke(Path(frame),with: .color(Design.border),lineWidth: 1)
        for i in 0...4 {
            let t = Double(i)/4, x = domain.minimum.x+domain.span.x*t, y = domain.minimum.y+domain.span.y*t
            context.draw(Text(x.formatted(.number.precision(.fractionLength(1)))).font(Design.metadata).foregroundStyle(Design.secondary),at: CGPoint(x: frame.minX+frame.width*t,y: frame.maxY+12))
            context.draw(Text(y.formatted(.number.precision(.fractionLength(1)))).font(Design.metadata).foregroundStyle(Design.secondary),at: CGPoint(x: frame.minX-20,y: frame.maxY-frame.height*t))
        }
        context.draw(Text("x").font(Design.numeric).foregroundStyle(Design.primary),at: CGPoint(x: frame.maxX+16,y: frame.maxY))
        context.draw(Text("y").font(Design.numeric).foregroundStyle(Design.primary),at: CGPoint(x: frame.minX,y: frame.minY-12))
    }
}

private struct IterationInspector: View {
    let run: OptimizationRun<LabObjective>
    let selected: Int
    let inspect: (Int) -> Void
    let running: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Run · \(outcome)").font(Design.section).accessibilityIdentifier("optimizationStatus")
            Stepper("Inspect \(selected) of \(run.current.iteration)",
                    value: Binding(get: { selected }, set: inspect), in: 0...run.current.iteration)
                .accessibilityIdentifier("optimizationIteration")
            if run.current.iteration > 0 {
                Slider(value: Binding(get: { Double(selected) }, set: { inspect(Int($0.rounded())) }),
                       in: 0...Double(run.current.iteration), step: 1)
                    .accessibilityLabel("Recorded iteration")
            }
            Text(details).font(Design.numeric).textSelection(.enabled)
                .accessibilityIdentifier("optimizationDiagnostics")
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func number(_ value: Double) -> String { String(format: "%.7g", value) }

    private func pair(_ p: SIMD2<Double>) -> String { "(\(number(p.x)), \(number(p.y)))" }

    private var outcome: String {
        switch run.status {
        case .ready: return "Ready at the initial point"
        case .running: return running ? "Running" : "Paused"
        case .converged: return "Converged · ‖∇f‖ ≤ \(number(run.settings.tolerance))"
        case .nonminimum: return "Small gradient but negative curvature. Not a minimum."
        case .iterationLimit: return "Stopped at the iteration limit before reaching tolerance."
        case .lineSearchFailed: return "Failed step. No safe trial gave sufficient decrease in 48 attempts."
        case .numericalLimit: return "Failed step. No finite downhill direction."
        case .stalled: return "Failed step. The new point rounded to the old one."
        }
    }

    private var details: String {
        let after = run.records[selected]
        guard let decision = after.decision else {
            return "Start \(pair(after.point))\nf = \(number(after.value))\n‖∇f‖ = \(number(after.gradientNorm))"
        }
        let before = run.records[selected-1]
        var lines = [
            "From \(pair(before.point))",
            "To   \(pair(after.point))",
            "f    \(number(before.value)) → \(number(after.value))",
            "Δf   \(number(after.value-before.value))",
            "‖∇f‖ \(number(before.gradientNorm)) → \(number(after.gradientNorm))",
            "d = \(pair(decision.direction))",
            "Move by α × d",
            "α    \(number(decision.initialMultiplier)) → \(number(decision.multiplier))",
            "Accepted · f ≤ \(number(decision.armijoBound))",
            "Armijo halvings",
            "  Insufficient decrease \(decision.insufficientDecrease)",
            "  Invalid or unsafe \(decision.invalidTrials)"
        ]
        switch run.settings.method {
        case .gradient: lines.append("d = −∇f")
        case .newton:
            lines.append("Hessian shift \(number(after.hessianShift))")
            if after.hessianShift > 0 { lines.append("Raise minimum curvature to 0.0001") }
            lines.append(decision.newtonFallback ? "Fallback to −∇f" : "(H + shift I)d = −∇f")
        case .momentum:
            lines.append("η = \(number(run.settings.stepSize)), β = \(number(run.settings.momentum))")
            lines.append(decision.momentumRestarted ? "d = −η∇f" : "d = β × previous move − η∇f")
            lines.append("Accepted rate \(number(after.stepSize))")
            lines.append(decision.momentumRestarted ? "Restarted · proposal was not downhill" : "Momentum retained")
        }
        return lines.joined(separator: "\n")
    }
}
