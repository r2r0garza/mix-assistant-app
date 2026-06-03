import Foundation
import Observation

@MainActor
@Observable
final class MixSession: Identifiable, Codable {
    let id: UUID
    var name: String
    var folderID: MixSessionFolder.ID?

    var selectedGenre: Genre = .neutral
    var selectedMixIntent: MixIntent = .neutral
    var usesActiveRegionLUFS: Bool = true

    var importedCandidates: [ImportCandidate] = []
    var analysisSession: AnalysisSession?
    var persistedResult: AnalysisResult?
    var progress: AnalysisProgress?
    var analysisTask: Task<Void, Never>?

    var typeOverrides: [String: TrackType] = [:]
    var groupOverrides: [String: GroupName] = [:]

    var statusMessage: String = "Import audio files or a ZIP archive to begin."
    var lastAnalysisDate: Date?
    var exportedAudioFiles: [ExportedAudioFile] = []
    var securityScopedResourceURLs: [URL] = []

    init(id: UUID = UUID(), name: String, folderID: MixSessionFolder.ID? = nil) {
        self.id = id
        self.name = name
        self.folderID = folderID
    }

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case folderID
        case selectedGenre
        case selectedMixIntent
        case usesActiveRegionLUFS
        case lastAnalysisDate
        case persistedResult
        case typeOverrides
        case groupOverrides
    }

    required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? "Session"
        folderID = try container.decodeIfPresent(MixSessionFolder.ID.self, forKey: .folderID)
        selectedGenre = try container.decodeIfPresent(Genre.self, forKey: .selectedGenre) ?? .neutral
        selectedMixIntent = try container.decodeIfPresent(MixIntent.self, forKey: .selectedMixIntent) ?? .neutral
        usesActiveRegionLUFS = try container.decodeIfPresent(Bool.self, forKey: .usesActiveRegionLUFS) ?? true
        lastAnalysisDate = try container.decodeIfPresent(Date.self, forKey: .lastAnalysisDate)
        persistedResult = try container.decodeIfPresent(AnalysisResult.self, forKey: .persistedResult)
        typeOverrides = try container.decodeIfPresent([String: TrackType].self, forKey: .typeOverrides) ?? [:]
        groupOverrides = try container.decodeIfPresent([String: GroupName].self, forKey: .groupOverrides) ?? [:]
        statusMessage = persistedResult == nil ? "Import audio files or a ZIP archive to begin." : "Loaded saved analysis. Import audio files to reanalyze or export gain-applied tracks."
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encodeIfPresent(folderID, forKey: .folderID)
        try container.encode(selectedGenre, forKey: .selectedGenre)
        try container.encode(selectedMixIntent, forKey: .selectedMixIntent)
        try container.encode(usesActiveRegionLUFS, forKey: .usesActiveRegionLUFS)
        try container.encodeIfPresent(lastAnalysisDate, forKey: .lastAnalysisDate)
        try container.encodeIfPresent(persistedResult, forKey: .persistedResult)
        try container.encode(typeOverrides, forKey: .typeOverrides)
        try container.encode(groupOverrides, forKey: .groupOverrides)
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
final class MixSessionFolder: Identifiable, Codable {
    let id: UUID
    var name: String

    init(id: UUID = UUID(), name: String) {
        self.id = id
        self.name = name
    }
}

@MainActor
@Observable
final class MixSessionStore: Codable {
    var sessions: [MixSession]
    var folders: [MixSessionFolder]
    var selectedID: MixSession.ID? {
        didSet {
            guard selectedID != oldValue else { return }
            save()
        }
    }

    private let persistenceURL: URL

    init(persistenceURL: URL? = nil) {
        self.persistenceURL = persistenceURL ?? Self.defaultPersistenceURL()
        if let stored = Self.load(from: self.persistenceURL) {
            self.sessions = stored.sessions
            self.folders = stored.folders
            Self.removeStaleFolderAssignments(from: self.sessions, folders: self.folders)
            self.selectedID = stored.selectedID.flatMap { selectedID in
                stored.sessions.contains(where: { $0.id == selectedID }) ? selectedID : stored.sessions.first?.id
            } ?? stored.sessions.first?.id
        } else {
            let first = MixSession(name: "Session 1")
            self.sessions = [first]
            self.folders = []
            self.selectedID = first.id
        }
    }

    enum CodingKeys: String, CodingKey {
        case sessions
        case folders
        case selectedID
    }

    required init(from decoder: Decoder) throws {
        persistenceURL = Self.defaultPersistenceURL()
        let container = try decoder.container(keyedBy: CodingKeys.self)
        sessions = try container.decodeIfPresent([MixSession].self, forKey: .sessions) ?? []
        folders = try container.decodeIfPresent([MixSessionFolder].self, forKey: .folders) ?? []
        Self.removeStaleFolderAssignments(from: sessions, folders: folders)
        selectedID = try container.decodeIfPresent(MixSession.ID.self, forKey: .selectedID)
        if sessions.isEmpty {
            let first = MixSession(name: "Session 1")
            sessions = [first]
            folders = []
            selectedID = first.id
        } else if let selectedID, !sessions.contains(where: { $0.id == selectedID }) {
            self.selectedID = sessions.first?.id
        } else if selectedID == nil {
            self.selectedID = sessions.first?.id
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(sessions, forKey: .sessions)
        try container.encode(folders, forKey: .folders)
        try container.encodeIfPresent(selectedID, forKey: .selectedID)
    }

    var selectedSession: MixSession? {
        guard let selectedID else { return nil }
        return sessions.first(where: { $0.id == selectedID })
    }

    func addSession(folderID: MixSessionFolder.ID? = nil) {
        let targetFolderID = validFolderID(folderID)
        let next = MixSession(name: nextUntitledName(), folderID: targetFolderID)
        sessions.append(next)
        selectedID = next.id
        save()
    }

    @discardableResult
    func addFolder() -> MixSessionFolder {
        let folder = MixSessionFolder(name: nextUntitledFolderName())
        folders.append(folder)
        save()
        return folder
    }

    func delete(_ session: MixSession) {
        session.releaseResources()
        sessions.removeAll { $0.id == session.id }
        if selectedID == session.id {
            selectedID = sessions.first?.id
        }
        save()
    }

    func delete(_ folder: MixSessionFolder) {
        for session in sessions where session.folderID == folder.id {
            session.releaseResources()
        }
        sessions.removeAll { $0.folderID == folder.id }
        folders.removeAll { $0.id == folder.id }
        if let selectedID, !sessions.contains(where: { $0.id == selectedID }) {
            self.selectedID = sessions.first?.id
        }
        save()
    }

    func rename(_ session: MixSession, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        session.name = trimmed
        save()
    }

    func rename(_ folder: MixSessionFolder, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        folder.name = trimmed
        save()
    }

    func move(_ session: MixSession, to folderID: MixSessionFolder.ID?) {
        session.folderID = validFolderID(folderID)
        save()
    }

    func reorderSessions(in folderID: MixSessionFolder.ID?, matching orderedSessionIDs: [MixSession.ID]) {
        let targetFolderID = validFolderID(folderID)
        let reorderedSessions = orderedSessionIDs.compactMap { id in
            sessions.first { $0.id == id && $0.folderID == targetFolderID }
        }
        guard reorderedSessions.count == sessions(in: targetFolderID).count else { return }

        var iterator = reorderedSessions.makeIterator()
        sessions = sessions.map { session in
            session.folderID == targetFolderID ? iterator.next() ?? session : session
        }
        save()
    }

    func reorderFolders(matching orderedFolderIDs: [MixSessionFolder.ID]) {
        let reorderedFolders = orderedFolderIDs.compactMap { id in
            folders.first { $0.id == id }
        }
        guard reorderedFolders.count == folders.count else { return }
        folders = reorderedFolders
        save()
    }

    func sessions(in folderID: MixSessionFolder.ID?) -> [MixSession] {
        sessions.filter { $0.folderID == folderID }
    }

    func save() {
        do {
            let directory = persistenceURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(self)
            try data.write(to: persistenceURL, options: [.atomic])
        } catch {
            print("MixSessionStore save failed: \(error.localizedDescription)")
        }
    }

    private static func load(from url: URL) -> MixSessionStore? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(MixSessionStore.self, from: data)
    }

    private static func defaultPersistenceURL() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base
            .appendingPathComponent("MixAssistant", isDirectory: true)
            .appendingPathComponent("sessions.json")
    }

    private func nextUntitledName() -> String {
        var index = sessions.count + 1
        let existing = Set(sessions.map(\.name))
        while existing.contains("Session \(index)") {
            index += 1
        }
        return "Session \(index)"
    }

    private func nextUntitledFolderName() -> String {
        var index = folders.count + 1
        let existing = Set(folders.map(\.name))
        while existing.contains("Folder \(index)") {
            index += 1
        }
        return "Folder \(index)"
    }

    private func validFolderID(_ folderID: MixSessionFolder.ID?) -> MixSessionFolder.ID? {
        guard let folderID, folders.contains(where: { $0.id == folderID }) else { return nil }
        return folderID
    }

    private static func removeStaleFolderAssignments(from sessions: [MixSession], folders: [MixSessionFolder]) {
        let folderIDs = Set(folders.map(\.id))
        for session in sessions where session.folderID.map({ !folderIDs.contains($0) }) == true {
            session.folderID = nil
        }
    }
}
