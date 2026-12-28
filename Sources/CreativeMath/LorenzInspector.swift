import SwiftUI
import WorkspaceCore

struct LorenzInspector: View {
    var session: LorenzSession
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Picker("Preset", selection: Binding(get: { session.preset }, set: { session.select($0) })) {
                ForEach(LorenzPreset.allCases) { Text($0.title).tag($0) }
            }
            .accessibilityIdentifier("lorenzPreset")
            Text(session.preset.summary)
                .font(Design.body).foregroundStyle(Design.secondary)
                .fixedSize(horizontal: false, vertical: true)
            .help("Trails can disappear near equilibrium as older samples fade.")
            Button("Restore Preset Defaults") { session.select(session.preset) }
                .help("Restore this preset's parameters, appearance, speed and camera, then restart its seeded paths. Keeps the current pause state.")
                .accessibilityIdentifier("restorePresetDefaults")
            NumericControl(title: "Trajectories", value: Binding(get: { Double(session.configuration.trajectoryCount) }, set: { session.configuration.trajectoryCount = Int($0.rounded()) }), range: 1...128, step: 1, deferred: true, helpText: "Number of independent paths, starting slightly apart. More paths reveal how nearby motions separate. Changing this restarts the paths.")
            NumericControl(title: "Trail points", value: Binding(get: { Double(session.configuration.trailLength) }, set: { session.configuration.trailLength = Int($0.rounded()) }), range: 256...8192, step: 256, deferred: true, helpText: "Maximum history kept for each path, sampled 240 times per simulation-time unit. More points show longer trails and use more memory. Changing this restarts the paths.")
            NumericControl(title: "Speed", value: Binding(get: { session.speed }, set: { session.speed = $0 }), range: 0.125...4, step: 0.125, helpText: "Simulation-time units advanced per second. This changes playback speed, while each integration step stays the same size.")
            NumericControl(title: "Fade Delay", value: Binding(get: { session.appearance.fade.delay }, set: { session.appearance.fade.delay = $0 }), range: 0...30, step: 0.1, helpText: "Simulation-time units at full preset opacity before fading starts. Pausing freezes age.")
            NumericControl(title: "Fade Duration", value: Binding(get: { session.appearance.fade.duration }, set: { session.appearance.fade.duration = $0 }), range: 0...30, step: 0.1, helpText: "Simulation-time units for a smooth fade to zero. Zero gives an immediate cut after the delay.")
            if session.appearance.representation == .ribbon {
                NumericControl(title: "Ribbon Width", value: Binding(get: { session.appearance.ribbonWidth }, set: { session.appearance.ribbonWidth = $0 }), range: 0.04...1.2, step: 0.02, helpText: "Width in Lorenz world units. The ribbon turns in three dimensions; its apparent width depends on orientation and distance.")
            }
            Text("Visible history: \((Double(session.configuration.trailLength-1)*LorenzConfiguration.timestep).formatted(.number.precision(.fractionLength(2)))) time units. Older samples leave the buffer with a short taper.")
                .font(Design.body).foregroundStyle(Design.secondary)
                .fixedSize(horizontal: false, vertical: true)
            DisclosureGroup("Diagnostics") {
                VStack(alignment: .leading, spacing: 8) {
                    Text("RK4 · Δt = 1/240")
                    Text("Seed \(String(session.configuration.seed, radix: 16).uppercased())")
                    Text(String(format: "History %.2f MiB", Double(session.configuration.historyBytes)/1048576))
                    Text(session.isPaused ? "Paused" : session.timing)
                    Text("Non-finite paths restart individually; their old trails are discarded.")
                }
                .font(Design.numeric).foregroundStyle(Design.secondary)
                .fixedSize(horizontal: false, vertical: true)
            }
            Text("Drag to orbit · Shift-drag to pan\nScroll or pinch to zoom")
                .font(Design.body).foregroundStyle(Design.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("inspectorCameraHelp")
        }
        .buttonStyle(.bordered)
        .controlSize(.regular)
        .disabled(session.failure != nil)
    }
}

struct NumericControl: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    var deferred = false
    var instrument = false
    var significantDigits = 6
    var helpText = ""
    @State private var text = ""
    @State private var originalText = ""
    @State private var invalid = false
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title).font(instrument ? Design.equation : Design.body).help(helpText)
                Spacer()
                let field = TextField(title, text: $text)
                Group {
                    if instrument {
                        field
                    .font(Design.readout).multilineTextAlignment(.trailing)
                    .textFieldStyle(.plain)
                    .padding(.horizontal, 8).frame(width: 88, height: 28)
                    .background(Design.canvas, in: RoundedRectangle(cornerRadius: 5))
                    .overlay {
                        RoundedRectangle(cornerRadius: 5)
                            .strokeBorder(invalid ? Design.error : focused ? Design.accent : Design.rule,
                                          lineWidth: focused ? 2 : 1)
                            .allowsHitTesting(false)
                    }
                    } else {
                        field.font(Design.numeric).multilineTextAlignment(.trailing)
                            .textFieldStyle(.roundedBorder).frame(width: 88).frame(minHeight: 28)
                    }
                }
                    .focused($focused)
                    .foregroundStyle(invalid ? Design.error : Design.primary)
                    .accessibilityLabel(title)
                    .help(helpText)
                    .accessibilityHint(helpText)
                    .onSubmit { commit() }
                    .onExitCommand { synchronize(); focused = false }
                    .onChange(of: focused) { _, active in
                        if !active { commit() }
                    }
                Stepper(title, value: $value, in: range, step: step)
                    .labelsHidden().controlSize(.small)
                    .help(helpText)
            }
            if invalid {
                Text("\(deferred ? "Enter a whole number in" : "Enter") \(range.lowerBound.formatted())–\(range.upperBound.formatted()).")
                    .font(Design.metadata).foregroundStyle(Design.secondary)
            }
        }
        .onAppear { synchronize() }
        .onChange(of: value) { _, _ in
            if !focused { synchronize() }
        }
    }
    private func synchronize() {
        text = String(format: "%.\(significantDigits)g", value)
        originalText = text
        invalid = false
    }
    private func commit() {
        guard text != originalText else { synchronize(); return }
        guard let parsed = Double(text), parsed.isFinite, range.contains(parsed) else { invalid = true; return }
        guard !deferred || parsed.rounded() == parsed else { invalid = true; return }
        value = parsed; synchronize()
    }
}

struct LorenzClock: View {
    let session: LorenzSession
    var body: some View {
        Text(String(format: "t = %.3f", Double(session.integratedSteps) * LorenzConfiguration.timestep))
            .font(Design.readout).help("Integration time including warm-up and prefilled history")
    }
}

struct LorenzBench: View {
    let session: LorenzSession
    let research: Bool
    @State private var trail: [SIMD3<Double>] = []
    @State private var axis = 0
    @State private var loading = false
    @State private var failed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            LorenzParametersRow(session: session)
            if research {
                Text("\(session.configuration.trajectoryCount) paths · RK4 · Δt = 1/240")
                    .font(Design.numeric).foregroundStyle(Design.secondary)
                HStack(spacing: 24) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Trajectory 1").font(Design.section)
                        let initial = LorenzMath.initialPoint(index: 0, seed: session.configuration.seed)
                        Text(String(format: "p₀ ≈ (%.4f, %.4f, %.4f)", initial.x, initial.y, initial.z)).font(Design.numeric)
                        Text("Seed \(String(session.configuration.seed, radix: 16)) · Float32").font(Design.numeric)
                        Button(session.isPaused ? "Sample trail" : "Pause to sample") {
                            if !session.isPaused { session.isPaused = true }
                            else { sample() }
                        }.disabled(loading || session.failure != nil)
                    }
                    if !trail.isEmpty {
                        Picker("Coordinate", selection: $axis) {
                            Text("x").tag(0)
                            Text("y").tag(1)
                            Text("z").tag(2)
                            Text("x–z").tag(3)
                        }.pickerStyle(.segmented).labelsHidden().frame(width: 160)
                        HistoryPlot(points: trail.enumerated().map { i, p in
                            axis == 3 ? SIMD2(p.x, p.z) : SIMD2(Double(i + 1 - trail.count) * LorenzConfiguration.timestep, p[axis])
                        }, label: axis == 3 ? "z against x" : "Time relative to latest sample")
                    } else {
                        Text(failed ? "Trail unavailable. Try again after the frame updates." :
                                "Inspect a paused path in time or in the x–z plane. Editing the system clears the trail.")
                            .foregroundStyle(Design.secondary)
                        Spacer()
                    }
                }.frame(height: 104)
            }
        }
        .onChange(of: session.revision) { trail = []; failed = false }
    }

    private func sample() {
        let revision = session.revision
        loading = true
        Task { @MainActor in
            defer { loading = false }
            let result = try? await session.sampleTrail?()
            guard session.revision == revision else { return }
            trail = result ?? []
            failed = trail.isEmpty
        }
    }
}

struct HistoryPlot: View {
    let points: [SIMD2<Double>]
    let label: String
    var body: some View {
        Canvas { context, size in
            guard let first = points.first, size.width > 112, size.height > 32 else { return }
            var low = first, high = first
            for point in points {
                guard point.x.isFinite, point.y.isFinite else { return }
                low = SIMD2(min(low.x, point.x), min(low.y, point.y))
                high = SIMD2(max(high.x, point.x), max(high.y, point.y))
            }
            let span = high - low
            guard span.x.isFinite, span.y.isFinite else { return }
            let bounds = CGRect(x: 60, y: 8, width: size.width - 88, height: size.height - 32)
            func tick(_ value: Double) -> Text {
                Text(String(format: "%.3g", value)).font(Design.metadata).foregroundColor(Design.secondary)
            }
            context.stroke(Path(bounds), with: .color(Design.rule), lineWidth: 0.6)
            context.draw(tick(high.y), at: CGPoint(x: 54, y: bounds.minY), anchor: .trailing)
            context.draw(tick(low.y), at: CGPoint(x: 54, y: bounds.maxY), anchor: .trailing)
            context.draw(tick(low.x), at: CGPoint(x: bounds.minX, y: size.height - 9))
            context.draw(tick(high.x), at: CGPoint(x: bounds.maxX, y: size.height - 9))
            if size.width > 320 {
                context.draw(Text(label).font(Design.metadata), at: CGPoint(x: bounds.midX, y: size.height - 9))
            }
            var path = Path()
            for (index, point) in points.enumerated() {
                let x = span.x > 0 ? (point.x - low.x) / span.x : 0.5
                let y = span.y > 0 ? (high.y - point.y) / span.y : 0.5
                let p = CGPoint(x: bounds.minX + x * bounds.width, y: bounds.minY + y * bounds.height)
                if index == 0 { path.move(to: p) } else { path.addLine(to: p) }
                if index == points.count - 1 {
                    context.fill(Path(ellipseIn: CGRect(x: p.x-2, y: p.y-2, width: 4, height: 4)), with: .color(Design.primary))
                }
            }
            context.stroke(path, with: .color(Design.line), lineWidth: 1)
        }.accessibilityLabel(label)
    }
}

struct LorenzParametersRow: View {
    let session: LorenzSession

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            NumericControl(title: "σ", value: Binding(get: { session.configuration.parameters.sigma }, set: { session.configuration.parameters.sigma = $0 }), range: 1...30, step: 0.1, instrument: true, helpText: "Sigma controls how quickly x follows y: dx/dt = σ(y − x).").frame(width: 152)
            NumericControl(title: "ρ", value: Binding(get: { session.configuration.parameters.rho }, set: { session.configuration.parameters.rho = $0 }), range: 0...60, step: 0.1, instrument: true, helpText: "Rho controls the drive in the y direction through x(ρ − z). Changing it changes the flow's structure.").frame(width: 152)
            NumericControl(title: "β", value: Binding(get: { session.configuration.parameters.beta }, set: { session.configuration.parameters.beta = $0 }), range: 0.1...10, step: 0.01, instrument: true, helpText: "Beta controls how strongly z decays through −βz in dz/dt = xy − βz.").frame(width: 152)
        }
    }
}
