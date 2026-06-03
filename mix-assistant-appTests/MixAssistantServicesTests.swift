import AVFoundation
import Foundation
import Testing
@testable import mix_assistant_app

struct MixAssistantServicesTests {
    @Test func fileImportDiscoversLooseAudioFilesAndSkipsUnsupportedFiles() async throws {
        let directory = try temporaryDirectory()
        let kick = directory.appendingPathComponent("kick.wav")
        let notes = directory.appendingPathComponent("notes.txt")
        try writeSineWave(to: kick)
        try "ignore".write(to: notes, atomically: true, encoding: .utf8)

        let candidates = try await MixAssistantFileImportService().importCandidates(from: [directory])

        #expect(candidates.map { $0.url.lastPathComponent } == ["kick.wav"])
        #expect(candidates[0].sourceArchiveURL == nil)
    }

    @Test func zipImportExtractsStoredAudioEntries() async throws {
        let directory = try temporaryDirectory()
        let source = directory.appendingPathComponent("snare.wav")
        try writeSineWave(to: source, frequency: 220)
        let archive = directory.appendingPathComponent("stems.zip")
        try writeStoredZip(entries: ["Drums/snare.wav": Data(contentsOf: source)], to: archive)

        let service = MixAssistantFileImportService(temporaryDirectory: directory.appendingPathComponent("extract", isDirectory: true))
        let candidates = try await service.importCandidates(from: [archive])

        #expect(candidates.count == 1)
        #expect(candidates[0].url.lastPathComponent == "snare.wav")
        #expect(candidates[0].sourceArchiveURL == archive)
        #expect(FileManager.default.fileExists(atPath: candidates[0].url.path))
    }

    @Test func zipImportExtractsEntriesWithDataDescriptors() async throws {
        let directory = try temporaryDirectory()
        let source = directory.appendingPathComponent("vocal.wav")
        try writeSineWave(to: source, frequency: 330)
        let archive = directory.appendingPathComponent("streamed-stems.zip")
        try writeStoredZipWithDataDescriptor(entries: ["Vocals/vocal.wav": Data(contentsOf: source)], to: archive)

        let service = MixAssistantFileImportService(temporaryDirectory: directory.appendingPathComponent("extract", isDirectory: true))
        let candidates = try await service.importCandidates(from: [archive])

        #expect(candidates.count == 1)
        #expect(candidates[0].url.lastPathComponent == "vocal.wav")
        #expect(candidates[0].sourceArchiveURL == archive)
        #expect(FileManager.default.fileExists(atPath: candidates[0].url.path))
    }

    @Test func zipImportSkipsMacOSAppleDoubleMetadataEntries() async throws {
        let directory = try temporaryDirectory()
        let source = directory.appendingPathComponent("kick.wav")
        try writeSineWave(to: source, frequency: 80)
        let archive = directory.appendingPathComponent("macos-stems.zip")
        let audioData = try Data(contentsOf: source)
        try writeStoredZip(entries: [
            "Stems/kick.wav": audioData,
            "Stems/._kick.wav": Data("metadata".utf8),
            "__MACOSX/Stems/._kick.wav": Data("metadata".utf8)
        ], to: archive)

        let service = MixAssistantFileImportService(temporaryDirectory: directory.appendingPathComponent("extract", isDirectory: true))
        let candidates = try await service.importCandidates(from: [archive])

        #expect(candidates.count == 1)
        #expect(candidates.map { $0.url.lastPathComponent } == ["kick.wav"])
    }

    @Test func unsupportedSelectionReportsClearRecoverableImportError() async throws {
        let directory = try temporaryDirectory()
        let notes = directory.appendingPathComponent("notes.txt")
        try "not audio".write(to: notes, atomically: true, encoding: .utf8)

        do {
            _ = try await MixAssistantFileImportService().importCandidates(from: [notes])
            Issue.record("Expected unsupported input to be rejected.")
        } catch let error as MixAssistantImportError {
            #expect(error.localizedDescription.contains("No supported audio files were found"))
            #expect(error.localizedDescription.contains("WAV"))
        }
    }

    @Test func emptyZipReportsNoImportableFiles() async throws {
        let directory = try temporaryDirectory()
        let archive = directory.appendingPathComponent("empty.zip")
        try writeStoredZip(entries: [:], to: archive)

        do {
            _ = try await MixAssistantFileImportService(temporaryDirectory: directory.appendingPathComponent("extract", isDirectory: true)).importCandidates(from: [archive])
            Issue.record("Expected empty ZIP to be rejected.")
        } catch let error as MixAssistantImportError {
            #expect(error == .noImportableFiles)
            #expect(error.localizedDescription.contains("No supported audio files were found"))
        }
    }

    @Test @MainActor func analysisCoordinatorRecordsReadableFileErrors() async throws {
        let directory = try temporaryDirectory()
        let corrupt = directory.appendingPathComponent("kick.wav")
        try "not a wave file".write(to: corrupt, atomically: true, encoding: .utf8)

        let session = try await MixAssistantAnalysisCoordinator().analyze(candidates: [ImportCandidate(url: corrupt, sourceArchiveURL: nil)])

        #expect(session.result.tracks.isEmpty)
        #expect(session.result.fileErrors.count == 1)
        #expect(session.result.fileErrors[0].fileName == "kick.wav")
        #expect(session.result.fileErrors[0].message.contains("audio file could not be read"))
        #expect(session.result.warnings.contains("Some files could not be analyzed."))
    }

    @Test @MainActor func analysisCoordinatorProducesResultAndReanalysisUsesCachedSources() async throws {
        let directory = try temporaryDirectory()
        let vocal = directory.appendingPathComponent("texture.wav")
        try writeSineWave(to: vocal, frequency: 440, seconds: 0.6)
        let coordinator = MixAssistantAnalysisCoordinator()

        let session = try await coordinator.analyze(candidates: [ImportCandidate(url: vocal, sourceArchiveURL: nil)])
        let reanalyzed = try await coordinator.reanalyze(
            session: session,
            options: AnalysisOptions(typeOverrides: ["texture.wav": .vocalLead])
        )

        #expect(session.result.tracks.count == 1)
        #expect(session.result.tracks[0].trackType == .unknown)
        #expect(reanalyzed.sources.count == session.sources.count)
        #expect(reanalyzed.result.tracks[0].trackType == .vocalLead)
        #expect(reanalyzed.result.tracks[0].recommendation.finalTargetRange == TargetRange(lower: -22.0, upper: -18.0))
    }

    @Test @MainActor func cancellationStopsAnalysisBeforeLoadingAllFiles() async throws {
        let directory = try temporaryDirectory()
        let first = directory.appendingPathComponent("kick.wav")
        let second = directory.appendingPathComponent("bass.wav")
        try writeSineWave(to: first, seconds: 0.6)
        try writeSineWave(to: second, frequency: 110, seconds: 0.6)
        let coordinator = MixAssistantAnalysisCoordinator()

        let task = Task {
            try await coordinator.analyze(candidates: [
                ImportCandidate(url: first, sourceArchiveURL: nil),
                ImportCandidate(url: second, sourceArchiveURL: nil)
            ]) { progress in
                if progress.phase == .decoding, progress.currentFileName == "kick.wav" {
                    Task { }.cancel()
                }
            }
        }
        task.cancel()

        do {
            _ = try await task.value
            Issue.record("Expected analysis cancellation.")
        } catch is CancellationError {
            #expect(true)
        }
    }

    @Test func reportExporterIncludesCoreTrackFieldsWithoutGroupTable() {
        let result = AnalysisResult(
            genre: .rock,
            mixIntent: .aggressive,
            usesActiveRegionLUFS: true,
            tracks: [sampleTrack(name: "lead,vox.wav", type: .vocalLead, lufs: -20, gain: 1.5)],
            groups: [GroupResult(
                name: .leadVocals,
                memberTypes: [.vocalLead],
                trackNames: ["lead,vox.wav"],
                originalGroupLevel: -20,
                adjustedGroupLevelAfterTrackGains: -18.5,
                baseTargetRange: TargetRange(lower: -20, upper: -16),
                genreAdjustedTargetRange: TargetRange(lower: -20, upper: -16),
                finalTargetRange: TargetRange(lower: -19, upper: -15),
                rawGroupGainDB: 0,
                cappedGroupGainDB: 0,
                finalGroupGainDB: 0,
                internalBalanceStatus: "PASS",
                confidence: .high,
                warnings: []
            )],
            collisions: [CollisionResult(typeA: .guitar, typeB: .vocalLead, severity: .medium, band: .upperMid, frequencyHz: 3200, score: 0.5, profileScore: 0.5, suggestion: "Cut guitar.")],
            fileErrors: [],
            warnings: []
        )

        let exporter = MixAssistantReportExporter()
        let csv = exporter.csvReport(for: result)
        let text = exporter.textReport(for: result)

        #expect(csv.contains("\"lead,vox.wav\""))
        #expect(csv.contains("Final Gain dB"))
        #expect(csv.contains("Lead Vocals"))
        #expect(!csv.contains("\nGroup,Tracks,Original LUFS"))
        #expect(text.contains("LUFS Mode: Active region"))
        #expect(text.contains("guitar / vocal_lead: MEDIUM"))
    }

    @Test func gainAppliedExportNamesFilesWithSignedOneDecimalGain() throws {
        let exporter = GainAppliedAudioExporter()

        #expect(exporter.outputFileName(for: "Kick.wav", gainDB: 2.49) == "Kick_+2.5dB.wav")
        #expect(exporter.outputFileName(for: "Bass.aiff", gainDB: -3.01) == "Bass_-3.0dB.aiff")
    }

    @Test @MainActor func failedGainAppliedExportDoesNotOverwriteExistingDestination() async throws {
        let directory = try temporaryDirectory()
        let corruptSource = directory.appendingPathComponent("kick.wav")
        let destination = directory.appendingPathComponent("exports", isDirectory: true)
        try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)
        try "not audio".write(to: corruptSource, atomically: true, encoding: .utf8)
        let existingOutput = destination.appendingPathComponent("kick_+2.0dB.wav")
        try "existing".write(to: existingOutput, atomically: true, encoding: .utf8)

        let track = sampleTrack(name: "kick.wav", type: .kick, lufs: -33, gain: 2.0)
        let loaded = LoadedAudioFile(
            analysisBuffer: AnalysisAudioBuffer(samples: [0], sampleRate: 44_100),
            source: track.source
        )
        let session = AnalysisSession(
            sources: [ImportedTrackSource(url: corruptSource, sourceArchiveURL: nil, loadedFile: loaded, metricsByMode: [false: track.metrics])],
            options: AnalysisOptions(),
            result: AnalysisResult(genre: .neutral, mixIntent: .neutral, usesActiveRegionLUFS: false, tracks: [track], groups: [], collisions: [], fileErrors: [], warnings: [])
        )

        do {
            _ = try await GainAppliedAudioExporter().exportAdjustedTracks(from: session, to: destination)
            Issue.record("Expected export to fail for unreadable source audio.")
        } catch {
            let preserved = try String(contentsOf: existingOutput, encoding: .utf8)
            #expect(preserved == "existing")
        }
    }

    @Test @MainActor func sessionStorePersistsMetadataAndResultsWithoutImportedURLs() throws {
        let directory = try temporaryDirectory()
        let persistenceURL = directory.appendingPathComponent("sessions.json")
        let audioURL = directory.appendingPathComponent("kick.wav")
        let store = MixSessionStore(persistenceURL: persistenceURL)
        let session = try #require(store.selectedSession)
        var track = sampleTrack(name: "kick.wav", type: .kick, lufs: -31, gain: 1.0)
        track.source.originalURL = audioURL

        session.name = "Saved Mix"
        session.selectedGenre = .rock
        session.selectedMixIntent = .aggressive
        session.usesActiveRegionLUFS = false
        session.importedCandidates = [ImportCandidate(url: audioURL, sourceArchiveURL: nil)]
        session.securityScopedResourceURLs = [audioURL]
        session.lastAnalysisDate = Date(timeIntervalSince1970: 123)
        session.persistedResult = AnalysisResult(
            genre: .rock,
            mixIntent: .aggressive,
            usesActiveRegionLUFS: false,
            tracks: [track],
            groups: [],
            collisions: [],
            fileErrors: [],
            warnings: ["Saved warning"]
        )
        store.save()

        let savedJSON = try String(contentsOf: persistenceURL, encoding: .utf8)
        #expect(!savedJSON.contains(audioURL.path))

        let reloaded = MixSessionStore(persistenceURL: persistenceURL)
        let restored = try #require(reloaded.selectedSession)
        #expect(restored.name == "Saved Mix")
        #expect(restored.selectedGenre == .rock)
        #expect(restored.selectedMixIntent == .aggressive)
        #expect(restored.usesActiveRegionLUFS == false)
        #expect(restored.importedCandidates.isEmpty)
        #expect(restored.securityScopedResourceURLs.isEmpty)
        #expect(restored.analysisSession == nil)
        #expect(restored.persistedResult?.tracks.first?.name == "kick.wav")
        #expect(restored.persistedResult?.tracks.first?.source.originalURL == nil)
        #expect(restored.lastAnalysisDate == Date(timeIntervalSince1970: 123))
    }

    @Test @MainActor func sessionStorePersistsFoldersAndMovesSessions() throws {
        let directory = try temporaryDirectory()
        let persistenceURL = directory.appendingPathComponent("sessions.json")
        let store = MixSessionStore(persistenceURL: persistenceURL)
        let session = try #require(store.selectedSession)

        store.addFolder()
        let folder = try #require(store.folders.first)
        store.rename(folder, to: "Folder 1")
        store.addFolder()
        let secondFolder = try #require(store.folders.last)
        store.rename(secondFolder, to: "Folder 0")
        store.reorderFolders(matching: [secondFolder.id, folder.id])
        store.move(session, to: folder.id)
        store.rename(session, to: "Session 1")
        store.addSession(folderID: folder.id)
        let secondSession = try #require(store.selectedSession)
        store.rename(secondSession, to: "Session 0")
        store.reorderSessions(in: folder.id, matching: [secondSession.id, session.id])
        store.save()

        let reloaded = MixSessionStore(persistenceURL: persistenceURL)
        #expect(reloaded.folders.map(\.name) == ["Folder 0", "Folder 1"])
        let restoredFolder = try #require(reloaded.folders.last)
        let restoredSessionIDs = reloaded.sessions(in: restoredFolder.id).map(\.id)
        #expect(restoredFolder.name == "Folder 1")
        #expect(restoredSessionIDs == [secondSession.id, session.id])
        #expect(reloaded.sessions(in: restoredFolder.id).map(\.name) == ["Session 0", "Session 1"])

        reloaded.delete(restoredFolder)
        #expect(reloaded.folders.map(\.name) == ["Folder 0"])
        #expect(!reloaded.sessions.contains { restoredSessionIDs.contains($0.id) })
    }

    private func sampleTrack(name: String, type: TrackType, lufs: Double, gain: Double) -> AnalyzedTrack {
        AnalyzedTrack(
            name: name,
            trackType: type,
            role: MixAssistantProfiles.role(for: type),
            source: SourceMetadata(fileName: name, fileExtension: "wav", sampleRate: 44_100, channelCount: 1, frameCount: 44_100, durationSeconds: 1, fileType: "wav", formatDetails: nil, originalURL: nil),
            metrics: TrackMetrics(rmsDBFS: -23, fullRMSDBFS: -23, activeRMSDBFS: -22, peakDBFS: -6, truePeakDBFS: -5.9, transientPeakDBFS: nil, lufs: lufs, fullLUFS: lufs, activeLUFS: lufs + 1, activeRegion: nil, spectrum: Array(repeating: 0, count: 1_025)),
            recommendation: GainRecommendation(
                baseTargetRange: MixAssistantProfiles.baseInstrumentTargets[type]!,
                genreAdjustedTargetRange: MixAssistantProfiles.genreAdjustedTargetRange(for: type),
                finalTargetRange: MixAssistantProfiles.targetRange(for: type),
                rawGainDB: gain,
                cappedGainDB: gain,
                finalGainDB: gain,
                warnings: [],
                confidence: .high
            )
        )
    }

    private func temporaryDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("MixAssistantServicesTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private func writeSineWave(to url: URL, frequency: Double = 440, seconds: Double = 0.5, sampleRate: Double = 44_100) throws {
        let format = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: sampleRate, channels: 1, interleaved: false)!
        let frameCount = AVAudioFrameCount(sampleRate * seconds)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount)!
        buffer.frameLength = frameCount
        for index in 0..<Int(frameCount) {
            let phase = 2.0 * Double.pi * frequency * Double(index) / sampleRate
            buffer.floatChannelData![0][index] = Float(0.2 * sin(phase))
        }
        let file = try AVAudioFile(forWriting: url, settings: format.settings)
        try file.write(from: buffer)
    }

    private func writeStoredZip(entries: [String: Data], to url: URL) throws {
        var data = Data()
        var centralDirectory = Data()
        for (name, contents) in entries.sorted(by: { $0.key < $1.key }) {
            let nameData = Data(name.utf8)
            let crc = crc32(contents)
            let localOffset = UInt32(data.count)

            data.appendUInt32(0x04034b50)
            data.appendUInt16(20)
            data.appendUInt16(0)
            data.appendUInt16(0)
            data.appendUInt16(0)
            data.appendUInt16(0)
            data.appendUInt32(crc)
            data.appendUInt32(UInt32(contents.count))
            data.appendUInt32(UInt32(contents.count))
            data.appendUInt16(UInt16(nameData.count))
            data.appendUInt16(0)
            data.append(nameData)
            data.append(contents)

            centralDirectory.appendUInt32(0x02014b50)
            centralDirectory.appendUInt16(20)
            centralDirectory.appendUInt16(20)
            centralDirectory.appendUInt16(0)
            centralDirectory.appendUInt16(0)
            centralDirectory.appendUInt16(0)
            centralDirectory.appendUInt16(0)
            centralDirectory.appendUInt32(crc)
            centralDirectory.appendUInt32(UInt32(contents.count))
            centralDirectory.appendUInt32(UInt32(contents.count))
            centralDirectory.appendUInt16(UInt16(nameData.count))
            centralDirectory.appendUInt16(0)
            centralDirectory.appendUInt16(0)
            centralDirectory.appendUInt16(0)
            centralDirectory.appendUInt16(0)
            centralDirectory.appendUInt32(0)
            centralDirectory.appendUInt32(localOffset)
            centralDirectory.append(nameData)
        }

        let centralDirectoryOffset = UInt32(data.count)
        data.append(centralDirectory)
        data.appendUInt32(0x06054b50)
        data.appendUInt16(0)
        data.appendUInt16(0)
        data.appendUInt16(UInt16(entries.count))
        data.appendUInt16(UInt16(entries.count))
        data.appendUInt32(UInt32(centralDirectory.count))
        data.appendUInt32(centralDirectoryOffset)
        data.appendUInt16(0)
        try data.write(to: url)
    }

    private func writeStoredZipWithDataDescriptor(entries: [String: Data], to url: URL) throws {
        var data = Data()
        var centralDirectory = Data()
        for (name, contents) in entries.sorted(by: { $0.key < $1.key }) {
            let nameData = Data(name.utf8)
            let crc = crc32(contents)
            let localOffset = UInt32(data.count)

            data.appendUInt32(0x04034b50)
            data.appendUInt16(20)
            data.appendUInt16(0x0008)
            data.appendUInt16(0)
            data.appendUInt16(0)
            data.appendUInt16(0)
            data.appendUInt32(0)
            data.appendUInt32(0)
            data.appendUInt32(0)
            data.appendUInt16(UInt16(nameData.count))
            data.appendUInt16(0)
            data.append(nameData)
            data.append(contents)
            data.appendUInt32(0x08074b50)
            data.appendUInt32(crc)
            data.appendUInt32(UInt32(contents.count))
            data.appendUInt32(UInt32(contents.count))

            centralDirectory.appendUInt32(0x02014b50)
            centralDirectory.appendUInt16(20)
            centralDirectory.appendUInt16(20)
            centralDirectory.appendUInt16(0x0008)
            centralDirectory.appendUInt16(0)
            centralDirectory.appendUInt16(0)
            centralDirectory.appendUInt16(0)
            centralDirectory.appendUInt32(crc)
            centralDirectory.appendUInt32(UInt32(contents.count))
            centralDirectory.appendUInt32(UInt32(contents.count))
            centralDirectory.appendUInt16(UInt16(nameData.count))
            centralDirectory.appendUInt16(0)
            centralDirectory.appendUInt16(0)
            centralDirectory.appendUInt16(0)
            centralDirectory.appendUInt16(0)
            centralDirectory.appendUInt32(0)
            centralDirectory.appendUInt32(localOffset)
            centralDirectory.append(nameData)
        }

        let centralDirectoryOffset = UInt32(data.count)
        data.append(centralDirectory)
        data.appendUInt32(0x06054b50)
        data.appendUInt16(0)
        data.appendUInt16(0)
        data.appendUInt16(UInt16(entries.count))
        data.appendUInt16(UInt16(entries.count))
        data.appendUInt32(UInt32(centralDirectory.count))
        data.appendUInt32(centralDirectoryOffset)
        data.appendUInt16(0)
        try data.write(to: url)
    }

    private func crc32(_ data: Data) -> UInt32 {
        var crc: UInt32 = 0xffffffff
        for byte in data {
            crc ^= UInt32(byte)
            for _ in 0..<8 {
                let mask = 0 &- (crc & 1)
                crc = (crc >> 1) ^ (0xedb88320 & mask)
            }
        }
        return ~crc
    }
}

private extension Data {
    mutating func appendUInt16(_ value: UInt16) {
        append(UInt8(value & 0x00ff))
        append(UInt8((value >> 8) & 0x00ff))
    }

    mutating func appendUInt32(_ value: UInt32) {
        append(UInt8(value & 0x000000ff))
        append(UInt8((value >> 8) & 0x000000ff))
        append(UInt8((value >> 16) & 0x000000ff))
        append(UInt8((value >> 24) & 0x000000ff))
    }
}
