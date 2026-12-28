import SwiftUI
import Observation
import simd
import WorkspaceCore

@MainActor @Observable
final class OptimizationSession {
    var objective: ObjectivePreset = .quadratic
    var settings = OptimizationSettings()
    var start = ObjectivePreset.quadratic.start
    var isRunning = false
    var playbackMode = OptimizationPlayback.Mode.explore {
        didSet { playback = OptimizationPlayback() }
    }
    var speed = 1.0
    var inspection: Int?
    var showVectors = true
    var zoomDomain: PlanarDomain?

    func toggleZoom() {
        let bounds = objective.domain
        guard zoomDomain == nil, let point = run?.current.point, bounds.contains(point) else {
            zoomDomain = nil
            return
        }
        let radius = bounds.span / 4
        let center = simd_clamp(point, bounds.minimum + radius, bounds.maximum - radius)
        zoomDomain = PlanarDomain(minimum: center - radius, maximum: center + radius)
    }
    private var playback = OptimizationPlayback()
    var marker: SIMD2<Double>? { playback.marker }

    func advance(elapsed: Double) {
        guard isRunning, run != nil else { return }
        playback.advance(&run!, elapsed: elapsed, mode: playbackMode, speed: speed)
        if run?.canStep != true { isRunning = false }
    }
    private(set) var run: OptimizationRun<ObjectivePreset>?
    private(set) var grid: ObjectiveGrid?
    private(set) var failure: String?
    init() { restart() }
    func select(_ value: ObjectivePreset) {
        objective = value; start = value.start; grid = nil; zoomDomain = nil; restart()
    }
    func restart() {
        inspection = nil
        isRunning = false
        playback = OptimizationPlayback()
        do {
            run = try OptimizationRun(objective: objective,start: start,settings: settings)
            if grid == nil { grid = try ObjectiveGrid(objective: objective,domain: objective.domain) }
            failure = nil
        } catch { failure = "Invalid objective, start or solver settings."; run = nil }
    }
    func step() {
        playback = OptimizationPlayback()
        run?.step()
        if run?.canStep != true { isRunning = false }
    }
}

struct OptimizationInspector: View {
    var session: OptimizationSession
    var body: some View {
        @Bindable var session = session
        VStack(alignment: .leading,spacing: 16) {
            Picker("Objective",selection: Binding(get: { session.objective },set: { session.select($0) })) {
                ForEach(ObjectivePreset.allCases) { Text($0.rawValue).tag($0) }
            }.accessibilityIdentifier("optimizationObjective")
            Picker("Method",selection: Binding(get: { session.settings.method },set: { session.settings.method = $0; session.restart() })) {
                ForEach(OptimizationMethod.allCases) { Text($0.rawValue).tag($0) }
            }.accessibilityIdentifier("optimizationMethod")
            Picker("Playback", selection: $session.playbackMode) {
                ForEach(OptimizationPlayback.Mode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }.accessibilityIdentifier("optimizationPlayback")
            Picker("Speed", selection: $session.speed) {
                ForEach(OptimizationPlayback.speeds, id: \.self) {
                    Text(String(format: "%g×", $0)).tag($0)
                }
            }.accessibilityIdentifier("optimizationSpeed")
            Text(session.playbackMode == .explore
                 ? "Explore slows larger moves. Pause to step one iteration at a time."
                 : "30 iterations per second at 1×. Pause to step one iteration at a time.")
                .font(Design.metadata).foregroundStyle(Design.secondary)
            Toggle("Gradient and step arrows", isOn: $session.showVectors)
            NumericControl(title: "Initial X",value: Binding(get: { session.start.x },set: { session.start.x = $0; session.restart() }),range: -5...5,step: 0.1)
            NumericControl(title: "Initial Y",value: Binding(get: { session.start.y },set: { session.start.y = $0; session.restart() }),range: -5...5,step: 0.1)
            NumericControl(title: "Initial step size",value: Binding(get: { session.settings.stepSize },set: { session.settings.stepSize = $0; session.restart() }),range: 0.000001...2,step: 0.01)
            if session.settings.method == .momentum {
                NumericControl(title: "Momentum β",value: Binding(get: { session.settings.momentum },set: { session.settings.momentum = $0; session.restart() }),range: 0...0.99,step: 0.01)
            }
            NumericControl(title: "Gradient tolerance",value: Binding(get: { session.settings.tolerance },set: { session.settings.tolerance = $0; session.restart() }),range: 0.000001...0.01,step: 0.000001)
            NumericControl(title: "Iteration limit",value: Binding(get: { Double(session.settings.maximumIterations) },set: { session.settings.maximumIterations = Int($0); session.restart() }),range: 100...20000,step: 100,deferred: true)
            if let run = session.run {
                let r = run.current
                Text(run.status == .running && !session.isRunning ? "Paused" : run.status.rawValue).font(Design.section).accessibilityIdentifier("optimizationStatus")
                Text(String(format: "k = %d\nf = %.7g\n‖∇f‖ = %.4g\nStep size = %.4g\nHessian shift = %.4g",r.iteration,r.value,r.gradientNorm,r.stepSize,r.hessianShift))
                    .font(Design.numeric).textSelection(.enabled).accessibilityIdentifier("optimizationDiagnostics")
                if let direction = r.direction {
                    Text(String(format: "d = (%.4g, %.4g)\nα = %.4g · %d halvings", direction.x, direction.y, r.acceptedAlpha, r.backtracks))
                        .font(Design.numeric).textSelection(.enabled)
                }
                if r.momentumRestarted { Text("Momentum restarted to restore descent.") }
                if r.newtonFallback { Text("Newton used the negative gradient for this step.") }
                if let distance = session.objective.minimumDistance(from: r.point) {
                    Text(String(format: "Nearest minimum · %.5g", distance)).font(Design.numeric)
                }
            }
            if let failure = session.failure { Text(failure).foregroundStyle(Design.error) }
            DisclosureGroup("Reading a step") {
                Text("The marker moves between accepted iterates. Armijo halves trial steps until sufficient decrease. Momentum may restart and Newton may shift the Hessian. Edits restart the trace.")
                    .font(Design.body).foregroundStyle(Design.secondary)
            }
        }
        .buttonStyle(.bordered).controlSize(.regular)
    }
}

struct OptimizationWorkspace: View {
    var session: OptimizationSession
    var inspectorVisible: Bool
    var preview = false
    private var domain: PlanarDomain { session.zoomDomain ?? session.objective.domain }

    var body: some View {
        VStack(alignment: .leading,spacing: 8) {
            HStack {
                Text(session.objective.rawValue).font(Design.title)
                Spacer()
                if !preview {
                    Button(session.zoomDomain == nil ? "Zoom 2×" : "Full plot") { session.toggleZoom() }
                    .disabled(session.zoomDomain == nil && session.run.map { domain.contains($0.current.point) } != true)
                }
            }
            Text(session.objective.formula).help("Click or drag on the contour plot to set the initial point.").font(Design.equation).foregroundStyle(Design.secondary)
            GeometryReader { geometry in
                Canvas { context,size in
                    guard let grid = session.grid else { return }
                    let plot = PlanarPlot(domain: domain,size: size)
                    var clipped = context
                    clipped.clip(to: Path(plot.frame))
                    let n = grid.resolution
                    for y in 0..<n { for x in 0..<n {
                        let low = grid.domain.point(at: SIMD2(Double(x),Double(y))/Double(n))
                        let high = grid.domain.point(at: SIMD2(Double(x+1),Double(y+1))/Double(n))
                        let a = plot.point(low), b = plot.point(high)
                        let t = grid.normalized(grid.values[y*(n+1)+x])
                        clipped.fill(Path(CGRect(x: a.x,y: b.y,width: b.x-a.x+0.5,height: a.y-b.y+0.5)),with: .color(Design.accent.opacity(0.03+0.18*t)))
                    } }
                    var contours = Path()
                    for line in grid.contours { contours.move(to: plot.point(line.a)); contours.addLine(to: plot.point(line.b)) }
                    clipped.stroke(contours,with: .color(Design.secondary.opacity(0.5)),lineWidth: 0.7)
                    if let records = session.run?.records, let first = records.first {
                        var path = Path(); path.move(to: plot.point(first.point))
                        for record in records.dropFirst() { path.addLine(to: plot.point(record.point)) }
                        if let marker = session.marker { path.addLine(to: plot.point(marker)) }
                        clipped.stroke(path,with: .color(Design.trajectory.opacity(0.9)),lineWidth: 1.7)
                        let start = plot.point(first.point)
                        clipped.stroke(Path(ellipseIn: CGRect(x: start.x-4,y: start.y-4,width: 8,height: 8)),with: .color(Design.primary),lineWidth: 1)
                        if let i = session.inspection, records.indices.contains(i) {
                            let p = plot.point(records[i].point)
                            clipped.stroke(Path(ellipseIn: CGRect(x: p.x-7, y: p.y-7, width: 14, height: 14)), with: .color(Design.primary), lineWidth: 2)
                        }
                        if let last = records.last {
                            if session.showVectors {
                                plot.drawStep(records: records, objective: session.objective, context: &clipped)
                            }
                            let head = plot.point(session.marker ?? last.point)
                            clipped.fill(Path(ellipseIn: CGRect(x: head.x-4,y: head.y-4,width: 8,height: 8)),with: .color(Design.trajectory))
                        }
                    }
                    plot.drawAxes(context: &context)
                }
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                    let plot = PlanarPlot(domain: domain,size: geometry.size)
                    if plot.frame.contains(value.startLocation), plot.frame.contains(value.location) {
                        session.start = plot.world(value.location); session.restart()
                    }
                })
            }
            .accessibilityLabel("Objective level sets and optimization trajectory. Use Initial X and Initial Y to choose a start with the keyboard.")
            if session.showVectors {
                Text("Dashed · downhill direction     Solid · accepted step     Dotted · rejected extension")
                    .font(Design.metadata).foregroundStyle(Design.secondary)
            }

            if let current = session.run?.current, !domain.contains(current.point) {
                Text("Current iterate lies outside the displayed domain. The trace is clipped; solver coordinates remain unchanged.")
                    .font(Design.metadata).foregroundStyle(Design.error)
            }
        }
        .padding(16).padding(.trailing,inspectorVisible ? 328 : 0)
        .task(id: session.isRunning) {
            var previous = ContinuousClock.now
            while session.isRunning && !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(16))
                guard !Task.isCancelled else { return }
                let now = ContinuousClock.now
                let delta = (now - previous).components
                previous = now
                session.advance(elapsed: Double(delta.seconds) + Double(delta.attoseconds) * 1e-18)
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

private extension ObjectivePreset {
    func minimumDistance(from point: SIMD2<Double>) -> Double? {
        switch self {
        case .quadratic, .illConditioned: simd_length(point)
        case .rosenbrock: simd_length(point - SIMD2(1,1))
        case .doubleWell: hypot(abs(point.x) - 1, point.y)
        case .saddle: nil
        }
    }
}

private enum TraceMetric: String, CaseIterable {
    case value = "Objective", gradient = "log₁₀ ‖∇f‖", step = "Step size"

    func sample(_ record: OptimizationRecord) -> Double? {
        guard record.value.isFinite, record.gradientNorm.isFinite, record.stepSize.isFinite else { return nil }
        return switch self {
        case .value: record.value
        case .gradient: record.gradientNorm > 0 ? log10(record.gradientNorm) : nil
        case .step: record.iteration > 0 ? record.stepSize : nil
        }
    }
}

private struct OptimizationHistory: View {
    let session: OptimizationSession
    @State private var historyWidth: CGFloat = 1
    @State private var metric = TraceMetric.value


    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Picker("History", selection: $metric) {
                    ForEach(TraceMetric.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .labelsHidden().fixedSize()
                Spacer()
                if let run = session.run {
                    let record = session.inspection.flatMap { run.records.indices.contains($0) ? run.records[$0] : nil } ?? run.current
                    let value = metric.sample(record).map { String(format: "%.5g", $0) }
                    Text("k \(record.iteration) · \(value ?? (metric == .gradient && record.gradientNorm == 0 ? "zero norm" : "—"))")
                        .font(Design.numeric).foregroundStyle(Design.secondary)
                }
            }
            if let records = session.run?.records, !records.isEmpty {
                Canvas { context, size in
                    let samples = records.compactMap { metric.sample($0) }
                    guard let low = samples.min(), let high = samples.max(), (high-low).isFinite else { return }
                    let width = max(1, size.width - 64)
                    let height = max(1, size.height - 18)
                    var line = Path()
                    var connected = false
                    for record in records {
                        guard let value = metric.sample(record) else { connected = false; continue }
                        let x = Double(record.iteration) / Double(max(records.count - 1,1))
                        let y = high > low ? (high - value) / (high - low) : 0.5
                        let p = CGPoint(x: 60 + x * width, y: 8 + y * height)
                        if connected { line.addLine(to: p) } else { line.move(to: p) }
                        connected = true
                        if record.iteration == (session.inspection ?? records.count - 1) {
                            context.fill(Path(ellipseIn: CGRect(x: p.x-3,y: p.y-3,width: 6,height: 6)),with: .color(Design.primary))
                        }
                    }
                    context.stroke(line,with: .color(Design.line),lineWidth: 1.2)
                    for (value, y) in [(high, 8.0), (low, height + 8)] {
                        context.draw(Text(String(format: "%.3g", value)).font(Design.metadata), at: CGPoint(x: 54, y: y), anchor: .trailing)
                    }
                }
                .frame(height: 60)
                .onContinuousHover { phase in
                    switch phase {
                    case .active(let position):
                        let fraction = min(1, max(0, (position.x - 60) / max(1, historyWidth - 64)))
                        session.inspection = Int((fraction * Double(records.count - 1)).rounded())
                    case .ended: session.inspection = nil
                    }
                }
                .background(GeometryReader { proxy in
                    Color.clear.onAppear { historyWidth = proxy.size.width }
                        .onChange(of: proxy.size.width) { historyWidth = proxy.size.width }
                })
                .onDisappear { session.inspection = nil }
                .accessibilityLabel("\(metric.rawValue) by accepted iteration")
                HStack {
                    Text("0")
                    Spacer()
                    Text("Accepted iteration")
                    Spacer()
                    Text("\(records.count - 1)")
                }.font(Design.metadata).foregroundStyle(Design.secondary).padding(.leading, 60)
            }
        }
        .controlSize(.small)
    }
}

private extension PlanarPlot {
    func drawStep(records: [OptimizationRecord], objective: ObjectivePreset, context: inout GraphicsContext) {
        guard let last = records.last else { return }
        let base = records.count > 1 ? records[records.count - 2].point : last.point
        let origin = point(base)
        let downhill = -objective.sample(at: base).gradient
        let length = simd_length(downhill)
        if length > 0 {
            let unit = downhill / length
            let tip = CGPoint(x: origin.x + 52 * unit.x,y: origin.y - 52 * unit.y)
            arrow(from: origin, to: tip, dashed: true, context: &context)
        }
        if records.count > 1 {
            let accepted = point(last.point)
            if last.backtracks > 0, let direction = last.direction {
                // Undo the exact powers of two used by Armijo, in world coordinates.
                let trial = base + (last.acceptedAlpha * exp2(Double(last.backtracks))) * direction
                let end = point(trial)
                if domain.contains(last.point), end.x.isFinite && end.y.isFinite {
                    var extensionPath = Path()
                    extensionPath.move(to: accepted)
                    // Bound dashed-path work when the rejected point lies far off screen.
                    let dx = end.x - accepted.x, dy = end.y - accepted.y
                    let fraction = min(1, hypot(frame.width, frame.height) / max(1, hypot(dx, dy)))
                    extensionPath.addLine(to: CGPoint(x: accepted.x + dx * fraction, y: accepted.y + dy * fraction))
                    context.stroke(extensionPath,with: .color(Design.secondary),
                                   style: StrokeStyle(lineWidth: 1.5,dash: [2,3]))
                }
            }
            arrow(from: origin, to: accepted, dashed: false, context: &context)
        }
    }

    func arrow(from a: CGPoint, to b: CGPoint, dashed: Bool, context: inout GraphicsContext) {
        let length = hypot(b.x-a.x,b.y-a.y)
        guard length > 2 else { return }
        let dx = (b.x-a.x)/length, dy = (b.y-a.y)/length
        let h = min(7, length * 0.4)
        var shaft = Path()
        shaft.move(to: a)
        shaft.addLine(to: b)
        let tint = GraphicsContext.Shading.color(dashed ? Design.accent : Design.primary)
        context.stroke(shaft,with: tint,style: StrokeStyle(lineWidth: 1.5,dash: dashed ? [4,3] : []))
        var tip = Path()
        tip.move(to: CGPoint(x: b.x-h*dx-h*dy/2,y: b.y-h*dy+h*dx/2))
        tip.addLine(to: b)
        tip.addLine(to: CGPoint(x: b.x-h*dx+h*dy/2,y: b.y-h*dy-h*dx/2))
        context.stroke(tip,with: tint,lineWidth: 1.5)
    }
}

struct OptimizationBench: View {
    @Bindable var session: OptimizationSession
    let research: Bool
    var body: some View {
        HStack(spacing: 24) {
            VStack(alignment: .leading, spacing: 8) {
                Picker("Objective",selection: Binding(get: { session.objective },set: { session.select($0) })) {
                    ForEach(ObjectivePreset.allCases) { Text($0.rawValue).tag($0) }
                }.accessibilityIdentifier("optimizationObjective")
                Picker("Method",selection: Binding(get: { session.settings.method },set: { session.settings.method = $0; session.restart() })) {
                    ForEach(OptimizationMethod.allCases) { Text($0.rawValue).tag($0) }
                }.accessibilityIdentifier("optimizationMethod")
                if research {
                    NumericControl(title: "Initial X",value: Binding(get: { session.start.x },set: { session.start.x = $0; session.restart() }),range: -5...5,step: 0.1)
                    NumericControl(title: "Initial Y",value: Binding(get: { session.start.y },set: { session.start.y = $0; session.restart() }),range: -5...5,step: 0.1)
                }
            }.frame(width: 248)
            Divider()
            OptimizationHistory(session: session)
            if let r = session.run?.current {
                VStack(alignment: .leading, spacing: 6) {
                    Text(String(format: "(%.5g, %.5g)", r.point.x, r.point.y))
                    Text(String(format: "f      %.6g", r.value))
                    Text(String(format: "‖∇f‖   %.5g", r.gradientNorm))
                    Text(r.iteration == 0 ? "Step   —" : String(format: "Step   %.5g", r.stepSize))
                }.font(Design.numeric)
            }
        }.fixedSize(horizontal: false, vertical: true)
    }
}
