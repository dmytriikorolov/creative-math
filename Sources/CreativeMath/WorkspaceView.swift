import SwiftUI
import WorkspaceCore
import UniformTypeIdentifiers

struct WorkspaceView: View {
    @State private var scene: WorkspaceScene? = .lorenz
    @State private var previousScene = WorkspaceScene.lorenz
    @State private var research = false
    @State private var showEquations = false
    @State private var compactStudio = false
    @State private var benchOpen = true
    @State private var libraryVisible = false
    @State private var hoveredEntry: String?
    @State private var librarySearch = ""
    @State private var libraryCategory = LibraryCategory.all
    @FocusState private var librarySearchFocused: Bool
    @State private var inspectorVisible = false
    @State private var floatingInspector = false
    @State private var preferLibrary = false
    @State private var presenting = false
    @State private var export: TraceFile?
    @State private var saving = false
    @State private var exporting = false
    @State private var exportError: String?
    @State private var renderFailure: String?
    @State private var lorenz = LorenzSession()
    @State private var surface = SurfaceSession()
    @State private var geodesic = GeodesicSession()
    @State private var wormhole = WormholeSession()
    @State private var optimization = OptimizationSession()
    @State private var vectors = VectorFieldSession()
    @State private var savedPanelFrame: CGRect?
    @State private var livePanelFrame: CGRect?
    @State private var interactionStart: CGRect?
    @FocusState private var panelFocused: Bool

    private var activePlanar: (any PlanarTransportSession)? {
        if scene == .optimization { return optimization }
        if scene == .vectorFields { return vectors }
        return nil
    }
    private var activeMotion: (any SurfaceMotionSession)? {
        if scene == .torusGeodesics { return geodesic }
        if scene == .wormholeGeodesics { return wormhole }
        return nil
    }
    var body: some View {
        layout
            .frame(minWidth: 900, minHeight: 600)
            .background(Design.canvas)
            .foregroundStyle(Design.primary)
            .fileExporter(isPresented: $saving, document: export, contentType: .commaSeparatedText,
                          defaultFilename: scene?.title ?? "Trace") { result in
                if case .failure(let error) = result { exportError = error.localizedDescription }
                export = nil
            }
            .alert("Export unavailable", isPresented: Binding(get: { exportError != nil }, set: { if !$0 { exportError = nil } })) {
                Button("OK") { exportError = nil }
            } message: { Text(exportError ?? "") }
            .focusedSceneValue(\.planarSession, activePlanar)
            .focusedSceneValue(\.lorenzSession, scene == .lorenz ? lorenz : nil)
            .focusedSceneValue(\.surfaceSession, scene == .surface ? surface : activeMotion?.surface)
            .focusedSceneValue(\.geodesicSession, activeMotion)
    }

    private var currentFailure: String? {
        switch scene {
        case .optimization: optimization.failure
        case .vectorFields: vectors.failure
        case .lorenz: lorenz.failure
        case .surface: surface.failure
        case .torusGeodesics, .wormholeGeodesics: activeMotion?.surface.failure
        default: renderFailure
        }
    }

    private var layout: some View {
        // Keep sidebar preferences intact across resize and presentation.
        let exclusive = scene != nil && libraryVisible && inspectorVisible
        let showLibrary = !presenting && libraryVisible && (!exclusive || preferLibrary)
        let showInspector = !presenting && inspectorVisible && (!exclusive || !preferLibrary)
        return HStack(spacing: 0) {
            if showLibrary {
                experimentLibrary
                Rectangle().fill(Design.border).frame(width: 1)
            }
            VStack(spacing: 0) {
                if let failure = currentFailure {
                    HStack {
                        Image(systemName: "exclamationmark.triangle")
                        Text(failure)
                        Spacer()
                    }
                    .font(Design.body)
                    .padding(16)
                    .foregroundStyle(Design.primary)
                    .background(Design.surface)
                    .accessibilityIdentifier("renderFailure")
                }
                if let scene {
                    if research && !presenting {
                        researchHeading(scene)
                    }
                    workspace(scene, showFloating: showInspector && floatingInspector)
                    if scene == .lorenz && !presenting && !research {
                        studioControls
                    } else {
                        transport(scene)
                        if !presenting && benchOpen && scene != .blank && scene != .triangle {
                            workbench(scene)
                        }
                    }
                } else {
                    gallery
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            if let scene, showInspector && !floatingInspector {
                Rectangle().fill(Design.border).frame(width: 1)
                dockedInspector(scene)
            }
        }
        .onChange(of: showInspector) { _, visible in
            if !visible { finishInteraction() }
        }
        .toolbar { workspaceToolbar(showLibrary: showLibrary, showInspector: showInspector) }
    }

    @ToolbarContentBuilder
    private func workspaceToolbar(showLibrary: Bool, showInspector: Bool) -> some ToolbarContent {
        ToolbarItemGroup(placement: .navigation) {
            if !presenting {
                Button {
                    presenting = false
                    preferLibrary = true
                    libraryVisible = !showLibrary
                } label: {
                    Label(showLibrary ? "Hide Library" : "Show Library", systemImage: "sidebar.left")
                }
                .keyboardShortcut("l", modifiers: [.command, .shift])
                .accessibilityIdentifier("libraryToggle")
                Button {
                    presenting = false
                    preferLibrary = true
                    libraryVisible = true
                    librarySearchFocused = true
                } label: {
                    Label("Search Experiments", systemImage: "magnifyingglass")
                }
                .keyboardShortcut("l", modifiers: .command)
                .accessibilityIdentifier("librarySearchButton")
            }
        }
        ToolbarItemGroup(placement: .primaryAction) {
            if let scene {
                if !presenting {
                    Button {
                        presenting = false
                        previousScene = scene
                        libraryVisible = false
                        self.scene = nil
                    } label: {
                        Label("Explore", systemImage: "square.grid.2x2").labelStyle(.titleAndIcon)
                    }
                    .keyboardShortcut("g", modifiers: .command)
                    .accessibilityIdentifier("galleryButton")
                    Picker("Workspace", selection: Binding(
                        get: { research && !presenting },
                        set: { research = $0; presenting = false; benchOpen = true }
                    )) {
                        Text("Studio").tag(false)
                        Text("Research").tag(true)
                    }
                    .pickerStyle(.segmented).labelsHidden()
                    if scene == .lorenz || activePlanar != nil {
                        Button("Export CSV", systemImage: "square.and.arrow.up") {
                            Task { await exportTrace(scene) }
                        }
                        .help(scene == .lorenz ? "Pause to export trajectory 1 as CSV" : "Export computed history as CSV")
                        .disabled(exporting || (scene == .lorenz && !lorenz.isPaused))
                    }
                    Button {
                        presenting = false
                        preferLibrary = false
                        inspectorVisible = !showInspector
                    } label: {
                        Label(showInspector ? "Hide Inspector" : "Show Inspector", systemImage: "sidebar.right")
                    }
                    .keyboardShortcut("i", modifiers: .command)
                    .accessibilityIdentifier("inspectorToggle")
                }
                Button {
                    presenting.toggle()
                } label: {
                    Label(presenting ? "Exit Focus" : "Focus",
                          systemImage: presenting ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                }
                .keyboardShortcut("f", modifiers: [.command, .shift])
                .accessibilityIdentifier("presentationToggle")
            } else {
                Button("Return to Studio", systemImage: "arrow.right") { research = false; open(previousScene) }
            }
        }
    }

    private func exportTrace(_ scene: WorkspaceScene) async {
        exporting = true
        defer { exporting = false }
        let csv: String
        if scene == .optimization, let run = optimization.run {
            csv = "iteration,x,y,objective,gradient_norm,step_size\n" + run.records.map { r in
                let step = r.iteration == 0 ? "" : String(r.stepSize)
                return "\(r.iteration),\(r.point.x),\(r.point.y),\(r.value),\(r.gradientNorm),\(step)\n"
            }.joined()
        } else if scene == .vectorFields, let run = vectors.run {
            csv = "time,x,y\n" + run.history.map { "\($0.time),\($0.point.x),\($0.point.y)\n" }.joined()
        } else if scene == .lorenz {
            let revision = lorenz.revision
            guard let samples = try? await lorenz.sampleTrail?(), revision == lorenz.revision else {
                exportError = "Pause and wait for the frame to finish, then try again."
                return
            }
            csv = "relative_time,x,y,z\n" + samples.enumerated().map { index, p in
                let t = Double(index + 1 - samples.count) * LorenzConfiguration.timestep
                return "\(t),\(p.x),\(p.y),\(p.z)\n"
            }.joined()
        } else {
            exportError = "No computed history is available."
            return
        }
        guard self.scene == scene else { return }
        export = TraceFile(data: Data(csv.utf8))
        saving = true
    }

    private var experimentLibrary: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Library").font(Design.title).accessibilityAddTraits(.isHeader)
            TextField("Search experiments", text: $librarySearch)
                .textFieldStyle(.roundedBorder)
                .focused($librarySearchFocused)
                .accessibilityLabel("Search experiments")
                .accessibilityIdentifier("experimentSearch")
            Picker("Category", selection: $libraryCategory) {
                ForEach(LibraryCategory.allCases) { Text($0.rawValue).tag($0) }
            }
            .labelsHidden().accessibilityLabel("Experiment category")
            .accessibilityIdentifier("experimentCategory")
            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(LibraryCategory.allCases.filter { $0 != .all }) { category in
                        let entries = LibraryExperiment.entries.filter {
                            $0.category == category && (libraryCategory == .all || libraryCategory == category) && $0.matches(librarySearch)
                        }
                        if !entries.isEmpty {
                            Text(category.rawValue).font(Design.metadata)
                                .foregroundStyle(Design.secondary).padding(.top, 16).padding(.bottom, 4)
                            ForEach(entries) { entry in
                                Button {
                                    if let preset = entry.surface, surface.preset != preset { surface.select(preset) }
                                    open(entry.scene)
                                } label: {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(entry.title).font(Design.section)
                                        Text(entry.detail).font(Design.metadata).foregroundStyle(Design.secondary)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(8)
                                    .background(isSelected(entry) ? Design.selected : hoveredEntry == entry.id ? Design.hover : Color.clear)
                                    .onHover { inside in hoveredEntry = inside ? entry.id : nil }
                                    .overlay(alignment: .leading) {
                                        if isSelected(entry) { Rectangle().fill(Design.accent).frame(width: 2) }
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("library."+entry.id)
                                .accessibilityAddTraits(isSelected(entry) ? .isSelected : [])
                            }
                        }
                    }
                    if !LibraryExperiment.entries.contains(where: {
                        (libraryCategory == .all || $0.category == libraryCategory) && $0.matches(librarySearch)
                    }) {
                        Text("No matching experiments").font(Design.section).padding(.top, 16)
                        Text("Try another name, model or category.").font(Design.body).foregroundStyle(Design.secondary)
                        Button("Clear filters") { librarySearch = ""; libraryCategory = .all }
                            .padding(.top, 8).accessibilityIdentifier("clearLibraryFilters")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Spacer(minLength: 0)
            Rectangle().fill(Design.border).frame(height: 1)
            Button("Blank Scene", systemImage: "plus") { open(.blank) }
                .accessibilityIdentifier("library.blank")
            Text("⌘L Search · ⇧⌘L Hide library").font(Design.metadata).foregroundStyle(Design.secondary)
        }
        .padding(16)
        .frame(width: 216)
        .frame(maxHeight: .infinity)
        .background(Design.surface)
        .accessibilityElement(children: .contain)
    }

    private func isSelected(_ entry: LibraryExperiment) -> Bool {
        scene == entry.scene && (entry.surface == nil || surface.preset == entry.surface)
    }

    private var gallery: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    HStack(alignment: .center, spacing: 24) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Explore").font(Design.title)
                                .accessibilityAddTraits(.isHeader)
                        }
                        Spacer(minLength: 16)
                        Button("Blank Scene", systemImage: "plus") { open(.blank) }
                            .buttonStyle(.bordered)
                            .controlSize(.regular)
                            .keyboardShortcut("n", modifiers: .command)
                            .accessibilityIdentifier("blankScene")
                    }
                    Rectangle().fill(Design.border).frame(height: 1)
                    Text("Dynamical systems").font(Design.section).foregroundStyle(Design.secondary)
                    LorenzGalleryStudy { preset in
                        lorenz.select(preset)
                        open(.lorenz)
                    }
                    Rectangle().fill(Design.border).frame(height: 1)
                    AtlasPlane(optimization: false) {
                        vectors.select(.vanDerPol)
                        open(.vectorFields)
                    }
                    Divider()
                    Text("Optimization").font(Design.section).foregroundStyle(Design.secondary)
                    AtlasPlane(optimization: true) {
                        optimization.select(.rosenbrock)
                        open(.optimization)
                    }
                    Divider()
                    Text("Geometry").font(Design.section).foregroundStyle(Design.secondary)
                    SurfaceGalleryStudy { preset in
                        surface.select(preset)
                        open(.surface)
                    }
                    Rectangle().fill(Design.border).frame(height: 1)
                    GeodesicGalleryStudy {
                        geodesic.restart()
                        open(.torusGeodesics)
                    }
                    Rectangle().fill(Design.border).frame(height: 1)
                    WormholeGalleryStudy {
                        wormhole.restart()
                        open(.wormholeGeodesics)
                    }
                    Rectangle().fill(Design.border).frame(height: 1)
                    if geometry.size.width >= 1040 {
                        HStack(alignment: .center, spacing: 32) {
                            studyPreview
                            studyDetails.frame(width: 256, alignment: .leading)
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 24) {
                            studyPreview
                            studyDetails
                        }
                    }
                }
                .frame(maxWidth: 1040, alignment: .leading)
                .padding(geometry.size.width >= 1040 ? 48 : 24)
                .frame(maxWidth: .infinity, alignment: .center)
            }
        }
        .accessibilityIdentifier("gallery")
    }

    private var studyPreview: some View {
        Button { open(.triangle) } label: {
            MetalViewport(scene: .triangle, onFailure: reportFailure)
                .aspectRatio(8 / 5, contentMode: .fit)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open Triangle Study")
        .accessibilityIdentifier("trianglePreview")
    }

    private var studyDetails: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Triangle Study").font(Design.title)
                    .accessibilityAddTraits(.isHeader)
                Text("A single triangle, defined by three vertices. A study in shape and proportion.")
                    .font(Design.body).foregroundStyle(Design.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text("3 vertices · 1 triangle").font(Design.numeric).foregroundStyle(Design.secondary)
            Button("Open Study", systemImage: "arrow.right") { open(.triangle) }
                .buttonStyle(.borderless)
                .controlSize(.regular)
                .accessibilityLabel("Open Triangle Study")
                .accessibilityIdentifier("trianglePreset")
        }
    }

    private func workspace(_ scene: WorkspaceScene, showFloating: Bool) -> some View {
        GeometryReader { geometry in
            ZStack(alignment: .topLeading) {
                if scene == .vectorFields {
                    VectorFieldWorkspace(session: vectors, inspectorVisible: showFloating)
                } else if scene == .optimization {
                    OptimizationWorkspace(session: optimization, inspectorVisible: showFloating)
                } else if scene == .lorenz {
                    LorenzViewport(session: lorenz, revision: lorenz.revision)
                } else if scene == .torusGeodesics {
                    SurfaceViewport(session: geodesic.surface, revision: geodesic.revision &+ geodesic.surface.revision, geodesic: geodesic)
                        .overlay { if geodesic.surface.grid.visible { GeodesicAxisLabels(session: geodesic) } }
                } else if scene == .wormholeGeodesics {
                    SurfaceViewport(session: wormhole.surface,revision: wormhole.revision &+ wormhole.surface.revision,geodesic: wormhole)
                        .overlay { if wormhole.surface.grid.visible { GeodesicAxisLabels(session: wormhole) } }
                } else if scene == .surface {
                    SurfaceViewport(session: surface, revision: surface.revision)
                        .overlay { if surface.grid.visible { SurfaceAxisLabels(camera: surface.camera) } }
                } else {
                    MetalViewport(scene: scene, onFailure: reportFailure)
                }
                if presenting && scene != .lorenz && scene != .optimization && scene != .vectorFields {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(scene == .surface ? surface.preset.title : scene.title).font(Design.title)
                        Text(scene == .surface ? surface.parameters.formula : caption(scene))
                            .font(Design.body).foregroundStyle(Design.secondary)
                    }.padding(24).allowsHitTesting(false)
                }
                if scene == .lorenz && !research && !presenting {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(scene.title).font(Design.title).accessibilityAddTraits(.isHeader)
                        Menu {
                            ForEach(LorenzPreset.allCases) { preset in
                                Button(preset.title) { lorenz.select(preset) }
                            }
                        } label: {
                            Text(lorenz.preset.title).font(Design.body)
                        }
                        .menuStyle(.borderlessButton).fixedSize()
                        .help("Choose appearance and restore preset defaults")
                        if geometry.size.width >= 1040 && geometry.size.height >= 560 {
                            studioEquations.padding(.top, 12).allowsHitTesting(false)
                        } else {
                            Button("Equations", systemImage: "function") { showEquations = true }
                                .buttonStyle(.borderless)
                                .popover(isPresented: $showEquations) { studioEquations.padding(16) }
                        }
                    }
                    .padding(geometry.size.width >= 1040 ? 32 : 16)
                }
                if scene == .lorenz && presenting {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(scene.title).font(Design.title)
                        Text("ẋ = σ(y − x)\nẏ = x(ρ − z) − y\nż = xy − βz")
                            .font(Design.equation).lineSpacing(4)
                        Text(caption(scene)).font(Design.numeric).foregroundStyle(Design.secondary)
                    }
                    .padding(32).allowsHitTesting(false)
                }
                if showFloating {
                    let frame = panelFrame(in: geometry.size)
                    inspector(scene, size: geometry.size)
                        .offset(x: frame.minX, y: frame.minY)
                }
            }
            .clipped()
            .onDisappear { finishInteraction() }
            .onChange(of: geometry.size) { _, size in
                guard showFloating, interactionStart != nil else { return }
                // A dock or sidebar resize must not overwrite remembered floating placement.
                store(PanelPlacement.constrained(panelFrame(in: size), in: size))
                interactionStart = nil
                livePanelFrame = nil
            }
        }
        .accessibilityIdentifier("workspace")
    }

    private var studioEquations: some View {
        Text("ẋ = σ(y − x)\nẏ = x(ρ − z) − y\nż = xy − βz")
            .font(Design.equation).lineSpacing(4).foregroundStyle(Design.line)
    }

    private var studioControls: some View {
        let arrangement = compactStudio ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 24))
        return arrangement {
            transport(.lorenz)
            if benchOpen {
                LorenzParametersRow(session: lorenz).padding(.horizontal, 24)
            }
        }
        .onGeometryChange(for: Bool.self) { $0.size.width < 1080 } action: { compactStudio = $0 }
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(Design.instrument)
        .overlay(alignment: .top) { Rectangle().fill(Design.rule).frame(height: 1) }
    }

    private func transport(_ scene: WorkspaceScene) -> some View {
        let studio = scene == .lorenz && !research && !presenting
        let planar = activePlanar
        let motion = activeMotion
        let paused = planar.map { !$0.isRunning } ?? motion?.isPaused ?? lorenz.isPaused
        let enabled = planar?.canStep ?? motion.map { $0.canAdvance && $0.surface.failure == nil } ?? (lorenz.failure == nil)
        let key = scene == .torusGeodesics ? "geodesic" : scene == .wormholeGeodesics ? "wormhole" : scene == .vectorFields ? "vector" : scene.rawValue
        return HStack(spacing: 16) {
            if !presenting && !research && scene != .lorenz {
                Text(scene == .surface ? surface.preset.title : scene.title).font(Design.section).lineLimit(1)
            }
            if !studio { Spacer(minLength: 0) }
            if planar != nil || motion != nil || scene == .lorenz {
                Button("Restart", systemImage: "arrow.counterclockwise") {
                    if let planar { planar.restart() }
                    else if let motion { motion.restart() }
                    else { lorenz.reset() }
                }.accessibilityIdentifier(scene == .lorenz ? "lorenzReset" : key + "Restart").help("Restart (⌘R)")
                let play = Button(paused ? "Play" : "Pause", systemImage: paused ? "play.fill" : "pause.fill") {
                    if let planar { planar.isRunning.toggle() }
                    else if let motion { motion.isPaused.toggle() }
                    else { lorenz.isPaused.toggle() }
                }
                    .disabled(!enabled).accessibilityIdentifier(key + (planar == nil ? "Pause" : "Run")).help("Play or pause (Space)")
                if studio { play.buttonStyle(StudioPlayStyle()) } else { play }
                Button("Step", systemImage: "forward.end.fill") {
                    if let planar { planar.step() }
                    else if let motion { motion.step() }
                    else { lorenz.step() }
                }.disabled(!paused || !enabled).accessibilityIdentifier(key + "Step").help("Single step (⌘])")
            }
            if scene == .lorenz {
                LorenzClock(session: lorenz).frame(minWidth: 88)
                Menu("\(lorenz.speed.formatted())×") {
                    ForEach([0.125, 0.25, 0.5, 1, 2, 4], id: \.self) { rate in
                        Button("\(rate.formatted())×") { lorenz.speed = rate }
                    }
                }.fixedSize().frame(minWidth: 64).help("Playback speed")
            } else if scene == .optimization, let run = optimization.run {
                Menu("\(optimization.speed.formatted())×") {
                    ForEach(OptimizationPlayback.speeds, id: \.self) { rate in
                        Button("\(rate.formatted())×") { optimization.speed = rate }
                    }
                }.fixedSize().help("Playback speed")
                Text("k = \(run.current.iteration)").font(Design.numeric)
                Text(run.status == .running && !optimization.isRunning ? "Paused" : run.status.rawValue)
            } else if motion != nil {
                let torus = scene == .torusGeodesics
                let speed = torus ? geodesic.playbackRate : wormhole.playbackRate
                Menu("\(speed.formatted())×") {
                    ForEach([0.125, 0.25, 0.5, 1, 2, 4], id: \.self) { rate in
                        Button("\(rate.formatted())×") {
                            if torus { geodesic.playbackRate = rate } else { wormhole.playbackRate = rate }
                        }
                    }
                }.fixedSize().help("Playback speed")
            }
            Spacer(minLength: 0)
            if motion != nil || scene == .lorenz || scene == .surface {
                Button("Reset camera", systemImage: "viewfinder") {
                    if let motion { motion.resetCamera() }
                    else if scene == .surface { surface.resetCamera() }
                    else { lorenz.resetCamera() }
                }.help("Reset camera (⌘0)").accessibilityIdentifier(scene == .lorenz ? "cameraReset" : key + "CameraReset")
            }
            if !presenting && scene != .triangle && scene != .blank {
                Button("Workbench", systemImage: benchOpen ? "chevron.down" : "chevron.up") { benchOpen.toggle() }
                    .keyboardShortcut("b", modifiers: .command).help("Toggle workbench (⌘B)")
                    .accessibilityIdentifier("workbenchToggle")
            }
        }
        .buttonStyle(.borderless).labelStyle(.iconOnly).font(Design.body).controlSize(.regular)
        .padding(.horizontal, 24).frame(minHeight: studio ? 36 : 40)
        .background(studio ? Color.clear : presenting ? Design.canvas : Design.toolbar)
    }

    private func researchHeading(_ scene: WorkspaceScene) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 24) {
            Text(scene.title).font(Design.title)
            if scene == .lorenz {
                Text("ẋ = σ(y − x)     ẏ = x(ρ − z) − y     ż = xy − βz").font(Design.equation)
            } else {
                Text(scene == .surface ? surface.parameters.formula : caption(scene)).font(Design.body).foregroundStyle(Design.secondary)
            }
            Spacer()
        }.padding(.horizontal, 24).padding(.vertical, 12)
    }

    @ViewBuilder private func workbench(_ scene: WorkspaceScene) -> some View {
        HStack(spacing: 24) {
            if scene == .lorenz {
                LorenzBench(session: lorenz, research: research)
            } else if scene == .optimization {
                OptimizationBench(session: optimization, research: research)
            } else if scene == .vectorFields {
                VectorBench(session: vectors, research: research)
            } else {
                if scene == .torusGeodesics && research {
                    Toggle("Follow particle", isOn: Binding(get: { geodesic.isFollowing }, set: { geodesic.isFollowing = $0 }))
                } else if scene == .wormholeGeodesics && research {
                    Picker("Ball", selection: Binding(get: { wormhole.selectedBall }, set: { wormhole.selectBall($0) })) {
                        ForEach(wormhole.beam.starts.indices, id: \.self) { Text("\($0 + 1)").tag($0) }
                    }.fixedSize()
                } else if scene == .surface {
                    Picker("Surface", selection: Binding(get: { surface.preset }, set: { surface.select($0) })) {
                        ForEach(SurfacePreset.allCases) { Text($0.title).tag($0) }
                    }.fixedSize()
                }
                Text(scene == .torusGeodesics ? geodesic.diagnostics : scene == .wormholeGeodesics ? wormhole.diagnostics : caption(scene))
                    .font(Design.numeric)
                Spacer()
                Button("Configure", systemImage: "slider.horizontal.3") {
                    preferLibrary = false
                    inspectorVisible = true
                }
            }
        }
        .padding(.horizontal, 24).padding(.vertical, 12)
        .frame(maxWidth: .infinity).background(Design.surface)
    }

    private func caption(_ scene: WorkspaceScene) -> String {
        switch scene {
        case .vectorFields: "Fixed-step integration · Double precision"
        case .optimization: "Discrete iterations · Double precision · safeguarded steps"
        case .wormholeGeodesics: wormhole.summary
        case .torusGeodesics: "Metric-driven motion · RK4 · Δt = 1/240 s"
        case .surface: "\(surface.style.title) · u × v parameter grid"
        case .lorenz: "σ = \(lorenz.configuration.parameters.sigma.formatted()) · ρ = \(lorenz.configuration.parameters.rho.formatted()) · β = \(lorenz.configuration.parameters.beta.formatted())"
        case .triangle: "Three vertices. One surface."
        case .blank: "An empty canvas."
        }
    }

    private func dockedInspector(_ scene: WorkspaceScene) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Text("Inspector").font(Design.section).accessibilityAddTraits(.isHeader)
                Spacer()
                Button { floatingInspector = true } label: {
                    Label("Float Inspector", systemImage: "macwindow.on.rectangle")
                }
                .help("Float Inspector")
                .accessibilityIdentifier("floatInspector")
                Button { inspectorVisible = false } label: {
                    Label("Close Inspector", systemImage: "xmark")
                }
                .help("Close Inspector")
            }
            .buttonStyle(.plain)
            .labelStyle(.iconOnly)
            .padding(.horizontal, 16)
            .frame(height: 44)
            Rectangle().fill(Design.border).frame(height: 1)
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    inspectorControls(for: scene)
                }
                .font(Design.body)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding(16)
            }
            .id(scene)
        }
        .frame(width: 304)
        .frame(maxHeight: .infinity)
        .background(Design.surface)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Scene inspector")
        .accessibilityIdentifier("sceneInspector")
    }

    private func inspectorHeader(in size: CGSize) -> some View {
        let handle = HStack(spacing: 8) {
                Image(systemName: "line.3.horizontal").foregroundStyle(Design.secondary)
                Text("Scene").font(Design.section)
                Spacer()
                Button { inspectorVisible = false } label: {
                    Image(systemName: "xmark").frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close Inspector")
            }
            .padding(.horizontal, 12)
            .frame(height: 40)
            .overlay(alignment: .leading) {
                mouseRegion(in: size)
            }
            .contentShape(Rectangle())
            .focusable()
            .focused($panelFocused)
            .focusEffectDisabled()
            .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(panelFocused ? Design.accent : .clear, lineWidth: 2).allowsHitTesting(false))
        let movable = handle
            .onKeyPress(.leftArrow) { movePanel(dx: -16, dy: 0, in: size); return .handled }
            .onKeyPress(.rightArrow) { movePanel(dx: 16, dy: 0, in: size); return .handled }
            .onKeyPress(.upArrow) { movePanel(dx: 0, dy: -16, in: size); return .handled }
            .onKeyPress(.downArrow) { movePanel(dx: 0, dy: 16, in: size); return .handled }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Move scene inspector")
            .accessibilityHint("Arrow keys move. Double-click the header to restore default size.")
            .accessibilityIdentifier("inspectorHandle")
        return movable
            .accessibilityAction(named: "Move left") { movePanel(dx: -16, dy: 0, in: size) }
            .accessibilityAction(named: "Move right") { movePanel(dx: 16, dy: 0, in: size) }
            .accessibilityAction(named: "Move up") { movePanel(dx: 0, dy: -16, in: size) }
            .accessibilityAction(named: "Move down") { movePanel(dx: 0, dy: 16, in: size) }
            .accessibilityAction(named: "Restore default size") { restoreSize(in: size) }
            .accessibilityAction(named: "Increase width") { resizeBy(width: 16, height: 0, in: size) }
            .accessibilityAction(named: "Decrease width") { resizeBy(width: -16, height: 0, in: size) }
            .accessibilityAction(named: "Increase height") { resizeBy(width: 0, height: 16, in: size) }
            .accessibilityAction(named: "Decrease height") { resizeBy(width: 0, height: -16, in: size) }
    }

    @ViewBuilder
    private func inspectorControls(for scene: WorkspaceScene) -> some View {
        if scene == .vectorFields {
            VectorFieldInspector(session: vectors)
        } else if scene == .optimization {
            OptimizationInspector(session: optimization)
        } else if scene == .lorenz {
            LorenzInspector(session: lorenz)
        } else if scene == .torusGeodesics {
            GeodesicInspector(session: geodesic)
        } else if scene == .wormholeGeodesics {
            WormholeInspector(session: wormhole)
        } else if scene == .surface {
            SurfaceInspector(session: surface)
        } else {
            HStack {
                Text("Study").foregroundStyle(Design.secondary)
                Spacer()
                Text(scene.title)
            }
            HStack {
                Text("Geometry").foregroundStyle(Design.secondary)
                Spacer()
                Text(scene == .triangle ? "3 vertices / 1 triangle" : "Empty").font(Design.numeric)
            }
            Text("Drag the header to move. Drag an edge to resize.")
                .font(Design.metadata).foregroundStyle(Design.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func inspector(_ scene: WorkspaceScene, size: CGSize) -> some View {
        let frame = panelFrame(in: size)
        return VStack(alignment: .leading, spacing: 0) {
            inspectorHeader(in: size)
            Rectangle().fill(Design.border).frame(height: 1)
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Button("Dock Inspector", systemImage: "sidebar.right") {
                        finishInteraction()
                        floatingInspector = false
                    }
                    .accessibilityIdentifier("dockInspector")
                    inspectorControls(for: scene)
                    Button("Restore Placement") {
                        let origin = CGPoint(x: size.width - frame.width - PanelPlacement.margin, y: PanelPlacement.margin)
                        store(PanelPlacement.constrained(CGRect(origin: origin, size: frame.size), in: size))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.regular)
                    .accessibilityIdentifier("restorePlacement")
                }
                .font(Design.body)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding(16)
                .padding(.bottom, 16)
            }
            .frame(maxHeight: .infinity)
            .scrollIndicators(.visible)
            .padding([.trailing, .bottom], 8)
        }
        .frame(width: frame.width, height: frame.height)
        .background(Design.instrument)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .shadow(color: .black.opacity(0.35), radius: 12, y: 6)
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(interactionStart == nil ? Design.border : Design.accent).allowsHitTesting(false))
        .overlay {
            ZStack(alignment: .topLeading) {
                ForEach(Array(PanelPlacement.Edges.handles.enumerated()), id: \.offset) { _, edges in
                    let corner = edges.intersection([.left, .right]).isEmpty == false && edges.intersection([.top, .bottom]).isEmpty == false
                    let horizontal = edges == .top || edges == .bottom
                    let width: CGFloat = corner ? 12 : (horizontal ? max(0, frame.width - 24) : 6)
                    let height: CGFloat = corner ? 12 : (horizontal ? 6 : max(0, frame.height - 24))
                    mouseRegion(edges: edges, in: size)
                        .frame(width: width, height: height)
                        .position(x: edges.contains(.left) ? width / 2 : (edges.contains(.right) ? frame.width - width / 2 : frame.width / 2),
                                  y: edges.contains(.top) ? height / 2 : (edges.contains(.bottom) ? frame.height - height / 2 : frame.height / 2))
                        .accessibilityHidden(true)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Scene inspector")
        .accessibilityIdentifier("sceneInspector")
    }

    private func mouseRegion(edges: PanelPlacement.Edges = [], in size: CGSize) -> some View {
        PanelMouseRegion(edges: edges, onBegin: {
            interactionStart = panelFrame(in: size)
            if edges.isEmpty { panelFocused = true }
        }, onChange: { translation in
            guard let start = interactionStart else { return }
            livePanelFrame = edges.isEmpty
                ? PanelPlacement.moved(start, by: translation, in: size)
                : PanelPlacement.resized(start, by: translation, edges: edges, in: size)
        }, onEnd: {
            finishInteraction()
        }, onDoubleClick: edges.isEmpty ? { restoreSize(in: size) } : nil,
                         excludesCloseButton: edges.isEmpty)
    }

    private func panelFrame(in size: CGSize) -> CGRect {
        PanelPlacement.constrained(livePanelFrame ?? savedPanelFrame ?? PanelPreferences.load(from: .standard, in: size), in: size)
    }

    private func store(_ frame: CGRect) {
        savedPanelFrame = frame
        PanelPreferences.save(frame, to: .standard)
    }

    private func finishInteraction() {
        if let frame = livePanelFrame { store(frame) }
        interactionStart = nil
        livePanelFrame = nil
    }

    private func restoreSize(in size: CGSize) {
        store(PanelPlacement.constrained(CGRect(origin: panelFrame(in: size).origin, size: PanelPlacement.panelSize), in: size))
    }

    private func resizeBy(width: CGFloat, height: CGFloat, in size: CGSize) {
        var frame = panelFrame(in: size)
        frame.size.width += width
        frame.size.height += height
        store(PanelPlacement.constrained(frame, in: size))
    }

    private func movePanel(dx: CGFloat, dy: CGFloat, in size: CGSize) {
        store(PanelPlacement.moved(panelFrame(in: size), by: CGSize(width: dx, height: dy), in: size))
    }

    private func open(_ scene: WorkspaceScene) {
        librarySearchFocused = false
        libraryVisible = false
        renderFailure = nil
        self.scene = scene
        preferLibrary = false
        presenting = false
        inspectorVisible = scene == .blank
        benchOpen = true
    }

    private func reportFailure(_ message: String) { renderFailure = message }
}


private enum LibraryCategory: String, CaseIterable, Identifiable {
    case all = "All experiments", dynamics = "Dynamical systems", geometry = "Geometry", optimization = "Optimization"
    var id: String { rawValue }
}

private struct LibraryExperiment: Identifiable {
    let id: String
    let title: String
    let detail: String
    let category: LibraryCategory
    let scene: WorkspaceScene
    var surface: SurfacePreset? = nil
    private var keywords: String {
        switch scene {
        case .optimization:
            let objectives = ObjectivePreset.allCases.map { $0.rawValue + " " + $0.formula }
            let methods = OptimizationMethod.allCases.map(\.rawValue)
            return (objectives + methods + ["Armijo backtracking Hessian steepest descent banana"]).joined(separator: " ")
        case .vectorFields:
            let fields = VectorFieldPreset.allCases.map { $0.rawValue + " " + $0.formula }
            return (fields + ["Euler RK4 Runge Kutta ODE"]).joined(separator: " ")
        case .lorenz: return "strange attractor butterfly chaos RK4 sigma rho beta"
        case .torusGeodesics, .wormholeGeodesics: return "geodesic RK4 Runge Kutta particle trajectory"
        case .surface: return "parametric grid wireframe coordinates"
        default: return ""
        }
    }

    func matches(_ query: String) -> Bool {
        let text = [title, detail, category.rawValue, keywords].joined(separator: " ")
        return query.split(whereSeparator: { $0.isWhitespace }).allSatisfy { text.localizedStandardContains(String($0)) }
    }
    static let entries: [Self] = [
        Self(id: "vectorFields", title: "Vector Fields", detail: "Phase plane · direction and trajectories", category: .dynamics, scene: .vectorFields),
        Self(id: "optimization", title: "Optimization Lab", detail: "Level sets · gradient, momentum, Newton", category: .optimization, scene: .optimization),
        Self(id: "lorenz", title: "Lorenz Attractor", detail: "Chaos · Classic, Filament, Sculpture", category: .dynamics, scene: .lorenz),
        Self(id: "torusGeodesics", title: "Torus Geodesics", detail: "Motion on a curved surface · RK4", category: .dynamics, scene: .torusGeodesics),
        Self(id: "wormholeGeodesics", title: "Wormhole Geodesics", detail: "Parallel launches · rounded return", category: .dynamics, scene: .wormholeGeodesics),
        Self(id: "wormhole", title: "Wormhole Surface", detail: "Funnel · wireframe and coordinates", category: .geometry, scene: .surface, surface: .wormhole),
        Self(id: "torus", title: "Torus Surface", detail: "Parametric ring · coordinates", category: .geometry, scene: .surface, surface: .torus),
        Self(id: "triangle", title: "Triangle Study", detail: "Three vertices · one surface", category: .geometry, scene: .triangle)
    ]
}

// These short runs belong to Explore. Opening a study always starts at its
// initial point, independent of how far the preview was advanced.
private struct AtlasPlane: View {
    let optimization: Bool
    let open: () -> Void
    @State private var method: OptimizationSession?
    @State private var field: VectorFieldSession?

    var body: some View {
        HStack(spacing: 32) {
            Group {
                if let method {
                    OptimizationWorkspace(session: method, inspectorVisible: false, preview: true)
                } else if let field {
                    VectorFieldWorkspace(session: field, inspectorVisible: false)
                }
            }.frame(maxWidth: .infinity).frame(height: 384).allowsHitTesting(false)
            VStack(alignment: .leading, spacing: 12) {
                Text(optimization ? "Follow the narrow valley toward (1, 1). Compare the accepted steps of gradient descent, momentum and Newton’s method." :
                        "Watch nearby orbits approach a limit cycle. Change μ to see how the oscillation changes shape.")
                    .foregroundStyle(Design.secondary).fixedSize(horizontal: false, vertical: true)
                Button(optimization ? "Open Optimization Lab" : "Open Vector Fields", systemImage: "arrow.right", action: open)
                    .buttonStyle(.borderless)
            }.frame(width: 212)
        }
        .task {
            if optimization && method == nil {
                let preview = OptimizationSession()
                preview.select(.rosenbrock)
                preview.showVectors = false
                for _ in 0..<48 where preview.canStep { preview.step() }
                method = preview
            } else if !optimization && field == nil {
                let preview = VectorFieldSession()
                preview.select(.vanDerPol)
                for _ in 0..<1200 where preview.canStep { preview.step() }
                field = preview
            }
        }
    }
}

private struct TraceFile: FileDocument {
    static var readableContentTypes: [UTType] { [.commaSeparatedText] }
    let data: Data

    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let contents = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        data = contents
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
