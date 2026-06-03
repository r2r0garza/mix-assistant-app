import SwiftUI
import UniformTypeIdentifiers

#if os(macOS)
import AppKit
#endif

struct ContentView: View {
    @State private var store = MixSessionStore()
    @State private var renamingSessionID: MixSession.ID?
    @State private var renamingFolderID: MixSessionFolder.ID?
    @State private var pendingSessionDeletion: MixSession?
    @State private var pendingFolderDeletion: MixSessionFolder?
    @State private var expandedFolderIDs: Set<MixSessionFolder.ID> = []
    @State private var renameDraft: String = ""

    var body: some View {
        NavigationSplitView {
            sidebar
        } detail: {
            if let session = store.selectedSession {
                SessionDetailView(mixSession: session, store: store)
                    .id(session.id)
            } else {
                ContentUnavailableView(
                    "No Session",
                    systemImage: "tray",
                    description: Text("Tap + to create a session.")
                )
            }
        }
        .alert("Rename Session", isPresented: renameSessionAlertBinding) {
            TextField("Name", text: $renameDraft)
            Button("Save") { commitSessionRename() }
            Button("Cancel", role: .cancel) { renamingSessionID = nil }
        }
        .alert("Rename Folder", isPresented: renameFolderAlertBinding) {
            TextField("Name", text: $renameDraft)
            Button("Save") { commitFolderRename() }
            Button("Cancel", role: .cancel) { renamingFolderID = nil }
        }
        .alert("Delete Session?", isPresented: deleteSessionAlertBinding, presenting: pendingSessionDeletion) { session in
            Button("Delete", role: .destructive) {
                store.delete(session)
                pendingSessionDeletion = nil
            }
            Button("Cancel", role: .cancel) { pendingSessionDeletion = nil }
        } message: { session in
            Text("\"\(session.name)\" will be permanently deleted.")
        }
        .alert("Delete Folder?", isPresented: deleteFolderAlertBinding, presenting: pendingFolderDeletion) { folder in
            Button("Delete", role: .destructive) {
                store.delete(folder)
                expandedFolderIDs.remove(folder.id)
                pendingFolderDeletion = nil
            }
            Button("Cancel", role: .cancel) { pendingFolderDeletion = nil }
        } message: { folder in
            let sessionCount = store.sessions(in: folder.id).count
            Text("\"\(folder.name)\" and \(sessionCount) contained session\(sessionCount == 1 ? "" : "s") will be permanently deleted.")
        }
    }

    private var sidebar: some View {
        List(selection: $store.selectedID) {
            Section {
                ForEach(store.sessions(in: nil)) { session in
                    sessionRow(session)
                }
                .onMove { source, destination in
                    reorderSessions(in: nil, fromOffsets: source, toOffset: destination)
                }
            } header: {
                unfiledHeader
            }

            ForEach(store.folders) { folder in
                DisclosureGroup(isExpanded: folderExpansionBinding(for: folder)) {
                    ForEach(store.sessions(in: folder.id)) { session in
                        sessionRow(session)
                    }
                    .onMove { source, destination in
                        reorderSessions(in: folder.id, fromOffsets: source, toOffset: destination)
                    }

                    if store.sessions(in: folder.id).isEmpty {
                        Text("No sessions")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .dropDestination(for: String.self) { ids, _ in
                                return moveDroppedSessions(ids, to: folder.id)
                            }
                    }
                } label: {
                    folderHeader(folder)
                }
            }
            .onMove { source, destination in
                reorderFolders(fromOffsets: source, toOffset: destination)
            }
        }
        .navigationTitle("Sessions")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                addMenu
            }
        }
        .onAppear {
            expandSelectedSessionFolder()
        }
        .onChange(of: store.selectedID) { _, _ in
            expandSelectedSessionFolder()
        }
    }

    private var addMenu: some View {
        Menu {
            Button {
                store.addSession()
            } label: {
                Label("New Session", systemImage: "doc.badge.plus")
            }

            Button {
                let folder = store.addFolder()
                expandedFolderIDs.insert(folder.id)
            } label: {
                Label("New Folder", systemImage: "folder.badge.plus")
            }
        } label: {
            Label("Add", systemImage: "plus")
        }
    }

    private func sessionRow(_ session: MixSession) -> some View {
        Label(session.name, systemImage: "doc.text")
            .tag(Optional(session.id))
            .draggable(session.id.uuidString)
            .contextMenu {
                Button("Rename") { startRename(session) }
                Button("Delete", role: .destructive) { pendingSessionDeletion = session }
            }
    }

    private var unfiledHeader: some View {
        Label("Sessions", systemImage: "tray")
            .dropDestination(for: String.self) { ids, _ in
                return moveDroppedSessions(ids, to: nil)
            }
    }

    private func folderHeader(_ folder: MixSessionFolder) -> some View {
        Label(folder.name, systemImage: "folder")
            .contextMenu {
                Button("New Session") { store.addSession(folderID: folder.id) }
                Button("Rename") { startRename(folder) }
                Button("Delete", role: .destructive) { pendingFolderDeletion = folder }
            }
            .dropDestination(for: String.self) { ids, _ in
                return moveDroppedSessions(ids, to: folder.id)
            }
    }

    private func folderExpansionBinding(for folder: MixSessionFolder) -> Binding<Bool> {
        Binding(
            get: { expandedFolderIDs.contains(folder.id) },
            set: { isExpanded in
                if isExpanded {
                    expandedFolderIDs.insert(folder.id)
                } else {
                    expandedFolderIDs.remove(folder.id)
                }
            }
        )
    }

    private func expandSelectedSessionFolder() {
        guard let selectedID = store.selectedID,
              let folderID = store.sessions.first(where: { $0.id == selectedID })?.folderID else { return }
        expandedFolderIDs.insert(folderID)
    }

    private var renameSessionAlertBinding: Binding<Bool> {
        Binding(
            get: { renamingSessionID != nil },
            set: { if !$0 { renamingSessionID = nil } }
        )
    }

    private var renameFolderAlertBinding: Binding<Bool> {
        Binding(
            get: { renamingFolderID != nil },
            set: { if !$0 { renamingFolderID = nil } }
        )
    }

    private var deleteSessionAlertBinding: Binding<Bool> {
        Binding(
            get: { pendingSessionDeletion != nil },
            set: { if !$0 { pendingSessionDeletion = nil } }
        )
    }

    private var deleteFolderAlertBinding: Binding<Bool> {
        Binding(
            get: { pendingFolderDeletion != nil },
            set: { if !$0 { pendingFolderDeletion = nil } }
        )
    }

    private func startRename(_ session: MixSession) {
        renameDraft = session.name
        renamingSessionID = session.id
    }

    private func startRename(_ folder: MixSessionFolder) {
        renameDraft = folder.name
        renamingFolderID = folder.id
    }

    private func commitSessionRename() {
        defer { renamingSessionID = nil }
        guard let id = renamingSessionID,
              let session = store.sessions.first(where: { $0.id == id }) else { return }
        store.rename(session, to: renameDraft)
    }

    private func commitFolderRename() {
        defer { renamingFolderID = nil }
        guard let id = renamingFolderID,
              let folder = store.folders.first(where: { $0.id == id }) else { return }
        store.rename(folder, to: renameDraft)
    }

    private func moveDroppedSessions(_ ids: [String], to folderID: MixSessionFolder.ID?) -> Bool {
        var movedSession = false
        for idString in ids {
            guard let id = UUID(uuidString: idString),
                  let session = store.sessions.first(where: { $0.id == id }) else { continue }
            store.move(session, to: folderID)
            movedSession = true
        }
        if movedSession, let folderID {
            expandedFolderIDs.insert(folderID)
        }
        return movedSession
    }

    private func reorderSessions(in folderID: MixSessionFolder.ID?, fromOffsets source: IndexSet, toOffset destination: Int) {
        var reorderedSessions = store.sessions(in: folderID)
        reorderedSessions.move(fromOffsets: source, toOffset: destination)
        store.reorderSessions(in: folderID, matching: reorderedSessions.map(\.id))
    }

    private func reorderFolders(fromOffsets source: IndexSet, toOffset destination: Int) {
        var reorderedFolders = store.folders
        reorderedFolders.move(fromOffsets: source, toOffset: destination)
        store.reorderFolders(matching: reorderedFolders.map(\.id))
    }
}

struct SessionDetailView: View {
    @Bindable var mixSession: MixSession
    var store: MixSessionStore

    @State private var isFileImporterPresented = false
    @State private var isFolderImporterPresented = false
    @State private var isGainExportFolderPresented = false
    @State private var exportDocument: MixAssistantExportDocument?
    @State private var exportContentType: UTType = .plainText
    @State private var exportFileName = "MixAssistantReport.txt"
    #if os(macOS)
    @State private var activeMacPanel: NSSavePanel?
    #endif

    private let importService = MixAssistantFileImportService()
    private let analysisCoordinator = MixAssistantAnalysisCoordinator()
    private let reportExporter = MixAssistantReportExporter()
    private let audioExporter = GainAppliedAudioExporter()

    private var profile: MixProfile {
        MixAssistantProfiles.resolveProfile(genre: mixSession.selectedGenre, mixIntent: mixSession.selectedMixIntent)
    }

    private var result: AnalysisResult? {
        mixSession.analysisSession?.result ?? mixSession.persistedResult
    }

    private var isAnalyzing: Bool {
        mixSession.analysisTask != nil
    }

    var body: some View {
        TabView {
            importAndAnalyzeTab
                .tabItem { Label("Import & Analyze", systemImage: "square.and.arrow.down") }

            individualTracksTab
                .tabItem { Label("Individual Tracks", systemImage: "waveform") }

            groupsTab
                .tabItem { Label("Groups", systemImage: "rectangle.3.group") }

            frequencyAnalysisTab
                .tabItem { Label("Frequency Analysis", systemImage: "waveform.path") }

            exportsTab
                .tabItem { Label("Exports", systemImage: "square.and.arrow.up") }
        }
        .navigationTitle(mixSession.name)
        .toolbar {
            ToolbarItemGroup {
                Button {
                    runAnalysis()
                } label: {
                    Label(result == nil ? "Analyze" : "Reanalyze", systemImage: "waveform.path.ecg")
                }
                .disabled(mixSession.importedCandidates.isEmpty || isAnalyzing)

                Button(role: .cancel) {
                    cancelAnalysis()
                } label: {
                    Label("Cancel", systemImage: "xmark.circle")
                }
                .disabled(!isAnalyzing)
            }
        }
        .fileImporter(
            isPresented: $isFileImporterPresented,
            allowedContentTypes: [.audio, .zip],
            allowsMultipleSelection: true,
            onCompletion: handleFileImport
        )
        .fileImporter(
            isPresented: $isFolderImporterPresented,
            allowedContentTypes: [.folder],
            allowsMultipleSelection: false,
            onCompletion: handleFolderImport
        )
        .fileImporter(
            isPresented: $isGainExportFolderPresented,
            allowedContentTypes: [.folder],
            allowsMultipleSelection: false,
            onCompletion: handleGainExportFolder
        )
        .fileExporter(
            isPresented: Binding(
                get: { exportDocument != nil },
                set: { if !$0 { exportDocument = nil } }
            ),
            document: exportDocument,
            contentType: exportContentType,
            defaultFilename: exportFileName
        ) { exportResult in
            switch exportResult {
            case .success(let url):
                mixSession.statusMessage = "Exported \(url.lastPathComponent)."
            case .failure(let error):
                mixSession.statusMessage = "Export failed: \(error.localizedDescription)"
            }
            exportDocument = nil
        }
    }

    private var importAndAnalyzeTab: some View {
        tabScrollContainer {
            profilePanel
            progressPanel
            importPanel
            if let result {
                summaryPanel(result)
            }
        }
    }

    private var individualTracksTab: some View {
        tabScrollContainer {
            if let result {
                trackPanel(result)
            } else {
                emptyResultPanel
            }
        }
    }

    private var groupsTab: some View {
        tabScrollContainer {
            if let result {
                groupPanel(result)
            } else {
                emptyResultPanel
            }
        }
    }

    private var frequencyAnalysisTab: some View {
        tabScrollContainer {
            if let result {
                collisionPanel(result)
            } else {
                emptyResultPanel
            }
        }
    }

    private var exportsTab: some View {
        tabScrollContainer {
            if let result {
                exportPanel(result)
            } else {
                emptyResultPanel
            }
        }
    }

    private func tabScrollContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                content()
            }
            .padding()
            .frame(maxWidth: 1180, alignment: .leading)
        }
    }

    private var profilePanel: some View {
        panel("Profile - \(mixSession.name)") {
            VStack(alignment: .leading, spacing: 12) {
                ViewThatFits {
                    HStack(alignment: .top, spacing: 12) {
                        profileControls
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        profileControls
                    }
                }

                Text(profile.description)
                    .font(.callout)
                    .foregroundStyle(.secondary)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 190), spacing: 10)], spacing: 10) {
                    targetSummary("Lead Vocal", type: .vocalLead)
                    targetSummary("Kick", type: .kick)
                    targetSummary("Bass", type: .bass)
                    targetSummary("Guitar", type: .guitar)
                }
            }
        }
    }

    private var profileControls: some View {
        Group {
            Picker("Genre", selection: $mixSession.selectedGenre) {
                ForEach(Genre.allCases) { genre in
                    Text(displayName(genre.rawValue)).tag(genre)
                }
            }
            .pickerStyle(.menu)
            .onChange(of: mixSession.selectedGenre) { _, _ in
                store.save()
                reanalyzeIfPossible()
            }

            Picker("Mix Intent", selection: $mixSession.selectedMixIntent) {
                ForEach(MixIntent.allCases) { intent in
                    Text(displayName(intent.rawValue)).tag(intent)
                }
            }
            .pickerStyle(.menu)
            .onChange(of: mixSession.selectedMixIntent) { _, _ in
                store.save()
                reanalyzeIfPossible()
            }

            Toggle("Active LUFS", isOn: $mixSession.usesActiveRegionLUFS)
                .toggleStyle(.switch)
                .onChange(of: mixSession.usesActiveRegionLUFS) { _, _ in
                    store.save()
                    reanalyzeIfPossible()
                }
        }
    }

    private var importPanel: some View {
        panel("Import") {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    Button {
                        #if os(macOS)
                        presentMacFileOpenPanel()
                        #else
                        isFileImporterPresented = true
                        #endif
                    } label: {
                        Label("Files or ZIP", systemImage: "plus")
                    }

                    #if os(macOS)
                    Button {
                        presentMacFolderOpenPanel()
                    } label: {
                        Label("Folder", systemImage: "folder")
                    }
                    #endif

                    Button {
                        releaseSecurityScopedResources()
                        mixSession.importedCandidates = []
                        mixSession.analysisSession = nil
                        mixSession.persistedResult = nil
                        mixSession.typeOverrides = [:]
                        mixSession.groupOverrides = [:]
                        mixSession.exportedAudioFiles = []
                        mixSession.statusMessage = "Import audio files or a ZIP archive to begin."
                        store.save()
                    } label: {
                        Label("Clear", systemImage: "trash")
                    }
                    .disabled(mixSession.importedCandidates.isEmpty && result == nil)
                }
                .buttonStyle(.bordered)

                if mixSession.importedCandidates.isEmpty {
                    Text("Supported formats: WAV, AIFF, AIF, FLAC, MP3, and ZIP archives containing those files.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 210), spacing: 8)], spacing: 8) {
                        ForEach(mixSession.importedCandidates, id: \.url) { candidate in
                            Label(candidate.url.lastPathComponent, systemImage: candidate.sourceArchiveURL == nil ? "waveform" : "archivebox")
                                .lineLimit(1)
                                .truncationMode(.middle)
                                .padding(8)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
                        }
                    }
                }
            }
        }
    }

    private var progressPanel: some View {
        panel("Status") {
            VStack(alignment: .leading, spacing: 8) {
                Text(mixSession.statusMessage)
                    .foregroundStyle(.secondary)

                if let progress = mixSession.progress {
                    ProgressView(value: progress.fractionCompleted) {
                        Text(displayName(progress.phase.rawValue))
                    } currentValueLabel: {
                        Text(progress.currentFileName ?? "\(progress.completedUnitCount) of \(progress.totalUnitCount)")
                    }
                }
            }
        }
    }

    private var emptyResultPanel: some View {
        panel("Results") {
            Text("No analysis result yet.")
                .foregroundStyle(.secondary)
        }
    }

    private func summaryPanel(_ result: AnalysisResult) -> some View {
        panel("Summary") {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 10)], spacing: 10) {
                metricTile("Tracks", "\(result.tracks.count)")
                metricTile("Groups", "\(result.groups.count)")
                metricTile("Average Gain", formatDB(averageGain(result)))
                metricTile("Profile", "\(displayName(result.genre.rawValue)) / \(displayName(result.mixIntent.rawValue))")
                metricTile("LUFS Mode", result.usesActiveRegionLUFS ? "Active" : "Integrated")
                metricTile("Timestamp", mixSession.lastAnalysisDate.map { DateFormatter.mixAssistant.string(from: $0) } ?? "")
            }

            if !result.warnings.isEmpty || !result.fileErrors.isEmpty {
                warningList(result.warnings + result.fileErrors.map { "\($0.fileName): \($0.message)" })
                    .padding(.top, 8)
            }
        }
    }

    private func trackPanel(_ result: AnalysisResult) -> some View {
        panel("Track Gains") {
            LazyVStack(spacing: 10) {
                ForEach(result.tracks, id: \.name) { track in
                    trackRow(track)
                }
            }
        }
    }

    private func trackRow(_ track: AnalyzedTrack) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(track.name)
                        .font(.headline)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Text("\(displayName(track.instrumentType.rawValue)) / \(displayName(track.family.rawValue)) / \(displayName(track.sourceType.rawValue)) / \(displayName(track.role.rawValue))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                Spacer(minLength: 8)

                Text(formatDB(track.recommendation.finalGainDB))
                    .font(.title3.monospacedDigit().weight(.semibold))
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 8)], spacing: 8) {
                metricTile("LUFS", formatNumber(track.metrics.lufs))
                metricTile("Full", formatNumber(track.metrics.fullLUFS))
                metricTile("Active", formatNumber(track.metrics.activeLUFS))
                metricTile("RMS", formatNumber(track.metrics.rmsDBFS))
                metricTile("Peak", formatNumber(track.metrics.peakDBFS))
                metricTile("True Peak", formatNumber(track.metrics.truePeakDBFS))
                metricTile("Target", "\(formatNumber(track.recommendation.finalTargetRange.lower)) to \(formatNumber(track.recommendation.finalTargetRange.upper))")
                metricTile("Genre Target", "\(formatNumber(track.recommendation.genreAdjustedTargetRange.lower)) to \(formatNumber(track.recommendation.genreAdjustedTargetRange.upper))")
                metricTile("Raw Gain", formatDB(track.recommendation.rawGainDB))
                metricTile("Capped Gain", formatDB(track.recommendation.cappedGainDB))
                metricTile("Confidence", track.recommendation.confidence.rawValue)
            }

            ViewThatFits {
                HStack(spacing: 10) {
                    overridePickers(for: track)
                    reanalyzeButton
                }
                VStack(alignment: .leading, spacing: 8) {
                    overridePickers(for: track)
                    reanalyzeButton
                }
            }

            if !track.recommendation.warnings.isEmpty {
                warningList(track.recommendation.warnings)
            }
        }
        .padding(12)
        .background(Color.secondary.opacity(0.07), in: RoundedRectangle(cornerRadius: 8))
    }

    private func overridePickers(for track: AnalyzedTrack) -> some View {
        Group {
            Picker("Type", selection: Binding(
                get: { mixSession.typeOverrides[track.name] ?? track.trackType },
                set: {
                    mixSession.typeOverrides[track.name] = $0
                    store.save()
                }
            )) {
                ForEach(TrackType.allCases) { type in
                    Text(displayName(type.rawValue)).tag(type)
                }
            }
            .pickerStyle(.menu)

            Picker("Group", selection: Binding(
                get: { mixSession.groupOverrides[track.name] ?? MixAssistantProfiles.groupName(for: track.trackType) },
                set: {
                    mixSession.groupOverrides[track.name] = $0
                    store.save()
                }
            )) {
                ForEach(GroupName.allCases) { group in
                    Text(group.rawValue).tag(group)
                }
            }
            .pickerStyle(.menu)
        }
    }

    private var reanalyzeButton: some View {
        Button {
            reanalyzeIfPossible()
        } label: {
            Label("Reanalyze", systemImage: "arrow.clockwise")
        }
        .disabled(mixSession.analysisSession == nil || mixSession.importedCandidates.isEmpty || isAnalyzing)
        .buttonStyle(.bordered)
    }

    private func groupPanel(_ result: AnalysisResult) -> some View {
        panel("Groups") {
            if result.groups.isEmpty {
                Text("No group recommendations were generated.")
                    .foregroundStyle(.secondary)
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(result.groups, id: \.name) { group in
                        groupRow(group)
                    }
                }
            }
        }
    }

    private func groupRow(_ group: GroupResult) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                Text(group.name.rawValue)
                    .font(.headline)
                Spacer(minLength: 8)
                Text(formatDB(group.finalGroupGainDB))
                    .font(.title3.monospacedDigit().weight(.semibold))
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 8)], spacing: 8) {
                metricTile("Internal Balance", group.internalBalanceStatus)
                metricTile("Tracks", "\(group.trackNames.count)")
            }

            if !group.trackNames.isEmpty {
                Text(group.trackNames.joined(separator: ", "))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if !group.warnings.isEmpty {
                warningList(group.warnings)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.secondary.opacity(0.07), in: RoundedRectangle(cornerRadius: 8))
    }

    private func collisionPanel(_ result: AnalysisResult) -> some View {
        panel("Collisions") {
            if result.collisions.isEmpty {
                Text("No collision guidance was generated.")
                    .foregroundStyle(.secondary)
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(Array(result.collisions.enumerated()), id: \.offset) { _, collision in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("\(displayName(collision.typeA.rawValue)) / \(displayName(collision.typeB.rawValue))")
                                    .font(.headline)
                                Spacer()
                                Text(collision.severity.rawValue)
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(severityColor(collision.severity).opacity(0.18), in: Capsule())
                            }
                            Text(collision.band.map { MixAssistantProfiles.label(for: $0) } ?? "No dominant band")
                                .font(.callout)
                                .foregroundStyle(.secondary)
                            if let frequencyHz = collision.frequencyHz {
                                Text("Context frequency: \(frequencyHz) Hz")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            if let suggestion = collision.suggestion {
                                Text(suggestion)
                                    .font(.callout)
                            }
                        }
                        .padding(12)
                        .background(Color.secondary.opacity(0.07), in: RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
        }
    }

    private func exportPanel(_ result: AnalysisResult) -> some View {
        panel("Export") {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    Button {
                        exportReport(result, format: .csv)
                    } label: {
                        Label("CSV", systemImage: "tablecells")
                    }

                    Button {
                        exportReport(result, format: .text)
                    } label: {
                        Label("Text", systemImage: "doc.text")
                    }

                    Button {
                        isGainExportFolderPresented = true
                    } label: {
                        Label("Gain-Applied Tracks", systemImage: "slider.horizontal.3")
                    }
                    .disabled(mixSession.analysisSession == nil || isAnalyzing)
                }
                .buttonStyle(.bordered)

                if !mixSession.exportedAudioFiles.isEmpty {
                    Text("Exported \(mixSession.exportedAudioFiles.count) gain-applied tracks.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func panel<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.title3.weight(.semibold))
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background)
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.secondary.opacity(0.18))
        }
    }

    private func targetSummary(_ title: String, type: TrackType) -> some View {
        let range = MixAssistantProfiles.targetRange(for: type, profile: profile)
        return metricTile(title, "\(formatNumber(range.lower)) to \(formatNumber(range.upper)) LUFS")
    }

    private func metricTile(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value.isEmpty ? "-" : value)
                .font(.callout.monospacedDigit())
                .lineLimit(2)
                .minimumScaleFactor(0.82)
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
    }

    private func warningList(_ warnings: [String]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(warnings, id: \.self) { warning in
                Label(warning, systemImage: "exclamationmark.triangle")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
    }

    #if os(macOS)
    @MainActor
    private func presentMacFileOpenPanel() {
        let panel = NSOpenPanel()
        activeMacPanel = panel
        panel.allowedContentTypes = [.audio, .zip]
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.begin { response in
            defer { activeMacPanel = nil }
            guard response == .OK else {
                mixSession.statusMessage = "Import cancelled."
                return
            }
            importURLs(panel.urls)
        }
    }

    @MainActor
    private func presentMacFolderOpenPanel() {
        let panel = NSOpenPanel()
        activeMacPanel = panel
        panel.allowedContentTypes = [.folder]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.begin { response in
            defer { activeMacPanel = nil }
            guard response == .OK else {
                mixSession.statusMessage = "Folder import cancelled."
                return
            }
            importURLs(panel.urls)
        }
    }

    @MainActor
    private func presentMacReportSavePanel(text: String, contentType: UTType, fileName: String) {
        let panel = NSSavePanel()
        activeMacPanel = panel
        panel.allowedContentTypes = [contentType]
        panel.nameFieldStringValue = fileName
        panel.canCreateDirectories = true
        panel.begin { response in
            defer { activeMacPanel = nil }
            guard response == .OK, let url = panel.url else {
                mixSession.statusMessage = "Export cancelled."
                return
            }

            do {
                try text.write(to: url, atomically: true, encoding: .utf8)
                mixSession.statusMessage = "Exported \(url.lastPathComponent)."
            } catch {
                mixSession.statusMessage = "Export failed: \(error.localizedDescription)"
            }
        }
    }
    #endif

    private func handleFileImport(_ completion: Result<[URL], Error>) {
        switch completion {
        case .success(let urls):
            importURLs(urls)
        case .failure(let error):
            mixSession.statusMessage = "Import failed: \(error.localizedDescription)"
        }
    }

    private func handleFolderImport(_ completion: Result<[URL], Error>) {
        switch completion {
        case .success(let urls):
            importURLs(urls)
        case .failure(let error):
            mixSession.statusMessage = "Folder import failed: \(error.localizedDescription)"
        }
    }

    private func importURLs(_ urls: [URL]) {
        mixSession.analysisTask?.cancel()
        releaseSecurityScopedResources()
        mixSession.securityScopedResourceURLs = urls.filter { $0.startAccessingSecurityScopedResource() }
        mixSession.progress = AnalysisProgress(phase: .importing, completedUnitCount: 0, totalUnitCount: urls.count, currentFileName: nil)
        mixSession.statusMessage = "Importing \(urls.count) selection\(urls.count == 1 ? "" : "s")..."

        let target = mixSession
        mixSession.analysisTask = Task {
            do {
                let candidates = try await importService.importCandidates(from: urls)
                await MainActor.run {
                    target.importedCandidates = candidates
                    target.analysisSession = nil
                    target.persistedResult = nil
                    target.typeOverrides = [:]
                    target.groupOverrides = [:]
                    target.exportedAudioFiles = []
                    target.progress = nil
                    target.statusMessage = "Imported \(candidates.count) audio file\(candidates.count == 1 ? "" : "s")."
                    target.analysisTask = nil
                    store.save()
                }
            } catch is CancellationError {
                await MainActor.run {
                    target.progress = nil
                    target.statusMessage = "Import cancelled."
                    target.analysisTask = nil
                }
            } catch {
                await MainActor.run {
                    target.progress = nil
                    target.statusMessage = "Import failed: \(error.localizedDescription)"
                    target.analysisTask = nil
                }
            }
        }
    }

    private func runAnalysis() {
        let candidates = mixSession.importedCandidates
        guard !candidates.isEmpty else { return }
        let coordinator = analysisCoordinator
        let options = currentAnalysisOptions()
        let target = mixSession
        prepareAnalysis(totalUnitCount: candidates.count)

        mixSession.analysisTask = Task.detached(priority: .userInitiated) {
            do {
                let newSession = try await coordinator.analyze(candidates: candidates, options: options) { progress in
                    await MainActor.run {
                        target.progress = progress
                    }
                }
                await MainActor.run {
                    target.analysisSession = newSession
                    target.persistedResult = newSession.result
                    target.lastAnalysisDate = Date()
                    target.progress = nil
                    target.statusMessage = "Analysis complete."
                    target.analysisTask = nil
                    store.save()
                }
            } catch is CancellationError {
                await MainActor.run {
                    target.progress = nil
                    target.statusMessage = "Analysis cancelled."
                    target.analysisTask = nil
                }
            } catch {
                await MainActor.run {
                    target.progress = nil
                    target.statusMessage = "Analysis failed: \(error.localizedDescription)"
                    target.analysisTask = nil
                }
            }
        }
    }

    private func reanalyzeIfPossible() {
        guard let analysisSession = mixSession.analysisSession, !mixSession.importedCandidates.isEmpty else { return }
        let coordinator = analysisCoordinator
        let options = currentAnalysisOptions()
        let target = mixSession
        prepareAnalysis(totalUnitCount: analysisSession.sources.count)

        mixSession.analysisTask = Task.detached(priority: .userInitiated) {
            do {
                let newSession = try await coordinator.reanalyze(session: analysisSession, options: options) { progress in
                    await MainActor.run {
                        target.progress = progress
                    }
                }
                await MainActor.run {
                    target.analysisSession = newSession
                    target.persistedResult = newSession.result
                    target.lastAnalysisDate = Date()
                    target.progress = nil
                    target.statusMessage = "Analysis complete."
                    target.analysisTask = nil
                    store.save()
                }
            } catch is CancellationError {
                await MainActor.run {
                    target.progress = nil
                    target.statusMessage = "Analysis cancelled."
                    target.analysisTask = nil
                }
            } catch {
                await MainActor.run {
                    target.progress = nil
                    target.statusMessage = "Analysis failed: \(error.localizedDescription)"
                    target.analysisTask = nil
                }
            }
        }
    }

    private func currentAnalysisOptions() -> AnalysisOptions {
        AnalysisOptions(
            genre: mixSession.selectedGenre,
            mixIntent: mixSession.selectedMixIntent,
            usesActiveRegionLUFS: mixSession.usesActiveRegionLUFS,
            typeOverrides: mixSession.typeOverrides,
            groupOverrides: mixSession.groupOverrides
        )
    }

    private func prepareAnalysis(totalUnitCount: Int) {
        mixSession.analysisTask?.cancel()
        mixSession.exportedAudioFiles = []
        mixSession.statusMessage = "Analyzing..."
        mixSession.progress = AnalysisProgress(phase: .analyzing, completedUnitCount: 0, totalUnitCount: totalUnitCount, currentFileName: nil)
    }

    private func cancelAnalysis() {
        mixSession.analysisTask?.cancel()
        mixSession.analysisTask = nil
        mixSession.progress = nil
        mixSession.statusMessage = "Cancelled."
    }

    private func releaseSecurityScopedResources() {
        for url in mixSession.securityScopedResourceURLs {
            url.stopAccessingSecurityScopedResource()
        }
        mixSession.securityScopedResourceURLs = []
    }

    private func exportReport(_ result: AnalysisResult, format: ReportFormat) {
        let text: String
        let contentType: UTType
        let fileName: String

        switch format {
        case .csv:
            text = reportExporter.csvReport(for: result)
            contentType = .commaSeparatedText
            fileName = "MixAssistantReport.csv"
        case .text:
            text = reportExporter.textReport(for: result)
            contentType = .plainText
            fileName = "MixAssistantReport.txt"
        }

        #if os(macOS)
        presentMacReportSavePanel(text: text, contentType: contentType, fileName: fileName)
        #else
        exportDocument = MixAssistantExportDocument(text: text)
        exportContentType = contentType
        exportFileName = fileName
        #endif
    }

    private func handleGainExportFolder(_ completion: Result<[URL], Error>) {
        guard let analysisSession = mixSession.analysisSession else { return }
        switch completion {
        case .success(let urls):
            guard let folder = urls.first else { return }
            exportGainAppliedTracks(from: analysisSession, to: folder)
        case .failure(let error):
            mixSession.statusMessage = "Audio export failed: \(error.localizedDescription)"
        }
    }

    private func exportGainAppliedTracks(from analysisSession: AnalysisSession, to folder: URL) {
        mixSession.analysisTask?.cancel()
        mixSession.statusMessage = "Exporting gain-applied tracks..."
        mixSession.progress = AnalysisProgress(phase: .exporting, completedUnitCount: 0, totalUnitCount: analysisSession.result.tracks.count, currentFileName: nil)

        let target = mixSession
        mixSession.analysisTask = Task {
            let scoped = folder.startAccessingSecurityScopedResource()
            defer {
                if scoped {
                    folder.stopAccessingSecurityScopedResource()
                }
            }

            do {
                let exports = try await audioExporter.exportAdjustedTracks(from: analysisSession, to: folder)
                await MainActor.run {
                    target.exportedAudioFiles = exports
                    target.progress = nil
                    target.statusMessage = "Exported \(exports.count) gain-applied track\(exports.count == 1 ? "" : "s")."
                    target.analysisTask = nil
                }
            } catch is CancellationError {
                await MainActor.run {
                    target.progress = nil
                    target.statusMessage = "Audio export cancelled."
                    target.analysisTask = nil
                }
            } catch {
                await MainActor.run {
                    target.progress = nil
                    target.statusMessage = "Audio export failed: \(error.localizedDescription)"
                    target.analysisTask = nil
                }
            }
        }
    }

    private func averageGain(_ result: AnalysisResult) -> Double {
        guard !result.tracks.isEmpty else { return 0 }
        return result.tracks.map { $0.recommendation.finalGainDB }.reduce(0, +) / Double(result.tracks.count)
    }

    private func formatDB(_ value: Double) -> String {
        String(format: "%+.2f dB", value)
    }

    private func formatNumber(_ value: Double?) -> String {
        guard let value, value.isFinite else { return "-" }
        return String(format: "%.2f", value)
    }

    private func displayName(_ value: String) -> String {
        value
            .replacingOccurrences(of: "_", with: " ")
            .split(separator: " ")
            .map { word in word.prefix(1).uppercased() + word.dropFirst() }
            .joined(separator: " ")
    }

    private func severityColor(_ severity: CollisionSeverity) -> Color {
        switch severity {
        case .none:
            .secondary
        case .low:
            .blue
        case .medium:
            .orange
        case .high:
            .red
        }
    }
}

struct MixAssistantExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.plainText, .commaSeparatedText] }

    var text: String

    init(text: String = "") {
        self.text = text
    }

    init(configuration: ReadConfiguration) throws {
        text = configuration.file.regularFileContents.flatMap { String(data: $0, encoding: .utf8) } ?? ""
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(text.utf8))
    }
}

private enum ReportFormat {
    case csv
    case text
}

private extension DateFormatter {
    static let mixAssistant: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return formatter
    }()
}
