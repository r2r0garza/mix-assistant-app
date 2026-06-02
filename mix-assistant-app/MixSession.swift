import Foundation
import Observation

@MainActor
@Observable
final class MixSession: Identifiable {
    let id = UUID()
    var name: String

    var selectedGenre: Genre = .neutral
    var selectedMixIntent: MixIntent = .neutral
    var usesActiveRegionLUFS: Bool = true

    var importedCandidates: [ImportCandidate] = []
    var analysisSession: AnalysisSession?
    var progress: AnalysisProgress?
    var analysisTask: Task<Void, Never>?

    var typeOverrides: [String: TrackType] = [:]
    var groupOverrides: [String: GroupName] = [:]

    var statusMessage: String = "Import audio files or a ZIP archive to begin."
    var lastAnalysisDate: Date?
    var exportedAudioFiles: [ExportedAudioFile] = []
    var securityScopedResourceURLs: [URL] = []

    init(name: String) {
        self.name = name
    }

    func releaseResources() {
        analysisTask?.cancel()
        analysisTask = nil
        for url in securityScopedResourceURLs {
            url.stopAccessingSecurityScopedResource()
        }
        securityScopedResourceURLs = []
    }
}

@MainActor
@Observable
final class MixSessionStore {
    var sessions: [MixSession]
    var selectedID: MixSession.ID?

    init() {
        let first = MixSession(name: "Session 1")
        self.sessions = [first]
        self.selectedID = first.id
    }

    var selectedSession: MixSession? {
        guard let selectedID else { return nil }
        return sessions.first(where: { $0.id == selectedID })
    }

    func addSession() {
        let next = MixSession(name: nextUntitledName())
        sessions.append(next)
        selectedID = next.id
    }

    func delete(_ session: MixSession) {
        session.releaseResources()
        sessions.removeAll { $0.id == session.id }
        if selectedID == session.id {
            selectedID = sessions.first?.id
        }
    }

    func rename(_ session: MixSession, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        session.name = trimmed
    }

    private func nextUntitledName() -> String {
        var index = sessions.count + 1
        let existing = Set(sessions.map(\.name))
        while existing.contains("Session \(index)") {
            index += 1
        }
        return "Session \(index)"
    }
}
