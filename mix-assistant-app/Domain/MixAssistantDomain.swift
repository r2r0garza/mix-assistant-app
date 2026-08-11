import Accelerate
import AVFoundation
import Compression
import Foundation

nonisolated enum TrackType: String, CaseIterable, Codable, Hashable, Identifiable {
    case kick
    case kickIn = "kick_in"
    case kickOut = "kick_out"
    case kickSample = "kick_sample"
    case kickSub = "kick_sub"
    case snare
    case snareTop = "snare_top"
    case snareBottom = "snare_bottom"
    case snareSample = "snare_sample"
    case tom
    case tomHi = "tom_hi"
    case tomMid = "tom_mid"
    case tomFloor = "tom_floor"
    case tomSample = "tom_sample"
    case hihat
    case overhead
    case ride
    case crash
    case china
    case room
    case drumParallel = "drum_parallel"
    case drumFX = "drum_fx"
    case bass
    case bassDI = "bass_di"
    case bassAmp = "bass_amp"
    case bassSynth = "bass_synth"
    case orchestralBass = "orchestral_bass"
    case guitar
    case guitarMic = "guitar_mic"
    case guitarIR = "guitar_ir"
    case guitarDI = "guitar_di"
    case guitarSample = "guitar_sample"
    case guitarLead = "guitar_lead"
    case guitarLeadMic = "guitar_lead_mic"
    case guitarLeadIR = "guitar_lead_ir"
    case guitarLeadDI = "guitar_lead_di"
    case guitarLeadSample = "guitar_lead_sample"
    case vocalLead = "vocal_lead"
    case vocalBV = "vocal_bv"
    case keys
    case piano
    case harp
    case synth
    case violin
    case viola
    case cello
    case stringSection = "string_section"
    case stringSample = "string_sample"
    case stringEnsemble = "string_ensemble"
    case horn
    case trumpet
    case trombone
    case tuba
    case brassSection = "brass_section"
    case flute
    case clarinet
    case oboe
    case bassoon
    case woodwindSection = "woodwind_section"
    case timpani
    case orchestralPercussion = "orchestral_percussion"
    case malletPercussion = "mallet_percussion"
    case unknown

    var id: String { rawValue }
}

nonisolated enum InstrumentFamily: String, CaseIterable, Codable, Hashable, Identifiable {
    case drums
    case cymbals
    case bass
    case guitars
    case vocals
    case keys
    case synths
    case strings
    case brass
    case woodwinds
    case orchestralPercussion = "orchestral_percussion"
    case fx
    case unknown

    var id: String { rawValue }
}

nonisolated enum SourceType: String, CaseIterable, Codable, Hashable, Identifiable {
    case acoustic
    case electric
    case di
    case amp
    case mic
    case ir
    case sample
    case synth
    case parallel
    case fx
    case room
    case overhead
    case unknown

    var id: String { rawValue }
}

nonisolated enum TrackRole: String, CaseIterable, Codable, Hashable {
    case anchor
    case support
    case featured
    case melody
    case counterMelody = "counter_melody"
    case pad
    case accent
    case reinforcement
    case reampSource = "reamp_source"
    case fx
    case parallel
    case ambience
    case lead
    case background
    case unknown
}

nonisolated extension TrackRole {
    var normalizedOutputRole: TrackRole {
        switch self {
        case .lead:
            return .featured
        case .background:
            return .support
        case .ambience:
            return .pad
        default:
            return self
        }
    }
}

nonisolated enum TrackMetadata {
    static func family(for trackType: TrackType) -> InstrumentFamily {
        switch trackType {
        case .kick, .kickIn, .kickOut, .kickSample, .kickSub,
             .snare, .snareTop, .snareBottom, .snareSample,
             .tom, .tomHi, .tomMid, .tomFloor, .tomSample,
             .drumParallel:
            return .drums
        case .hihat, .overhead, .ride, .crash, .china:
            return .cymbals
        case .room:
            return .drums
        case .drumFX:
            return .fx
        case .bass, .bassDI, .bassAmp, .bassSynth:
            return .bass
        case .guitar, .guitarMic, .guitarIR, .guitarDI, .guitarSample,
             .guitarLead, .guitarLeadMic, .guitarLeadIR, .guitarLeadDI, .guitarLeadSample:
            return .guitars
        case .vocalLead, .vocalBV:
            return .vocals
        case .keys, .piano, .harp:
            return .keys
        case .synth:
            return .synths
        case .violin, .viola, .cello, .orchestralBass, .stringSection, .stringSample, .stringEnsemble:
            return .strings
        case .horn, .trumpet, .trombone, .tuba, .brassSection:
            return .brass
        case .flute, .clarinet, .oboe, .bassoon, .woodwindSection:
            return .woodwinds
        case .timpani, .orchestralPercussion, .malletPercussion:
            return .orchestralPercussion
        case .unknown:
            return .unknown
        }
    }

    static func sourceType(for trackType: TrackType) -> SourceType {
        switch trackType {
        case .kick, .kickIn, .kickOut, .kickSub,
             .snare, .snareTop, .snareBottom,
             .tom, .tomHi, .tomMid, .tomFloor,
             .hihat, .ride, .crash, .china,
             .vocalLead, .vocalBV:
            return .mic
        case .kickSample, .snareSample, .tomSample, .guitarSample, .guitarLeadSample, .stringSample:
            return .sample
        case .overhead:
            return .overhead
        case .room:
            return .room
        case .drumParallel:
            return .parallel
        case .drumFX:
            return .fx
        case .bass, .bassDI:
            return .di
        case .bassAmp:
            return .amp
        case .bassSynth:
            return .synth
        case .guitarMic, .guitarLeadMic:
            return .mic
        case .guitar, .guitarLead:
            return .amp
        case .guitarIR, .guitarLeadIR:
            return .ir
        case .guitarDI, .guitarLeadDI:
            return .di
        case .keys, .piano, .harp,
             .violin, .viola, .cello, .orchestralBass, .stringSection, .stringEnsemble,
             .horn, .trumpet, .trombone, .tuba, .brassSection,
             .flute, .clarinet, .oboe, .bassoon, .woodwindSection,
             .timpani, .orchestralPercussion, .malletPercussion:
            return .acoustic
        case .synth:
            return .synth
        case .unknown:
            return .unknown
        }
    }

    static func role(for trackType: TrackType) -> TrackRole {
        switch trackType {
        case .kick, .kickIn, .kickOut,
             .snare, .snareTop,
             .bass, .bassDI, .bassAmp, .bassSynth:
            return .anchor
        case .kickSample, .kickSub, .snareSample, .tomSample:
            return .reinforcement
        case .snareBottom:
            return .support
        case .tom, .tomHi, .tomMid, .tomFloor,
             .ride, .crash, .china, .timpani, .orchestralPercussion, .malletPercussion:
            return .accent
        case .hihat, .overhead:
            return .support
        case .room:
            return .pad
        case .drumParallel:
            return .parallel
        case .drumFX:
            return .fx
        case .guitarDI, .guitarLeadDI:
            return .reampSource
        case .guitar, .guitarMic, .guitarIR, .guitarSample:
            return .support
        case .guitarLead, .guitarLeadMic, .guitarLeadIR, .guitarLeadSample:
            return .melody
        case .vocalLead:
            return .featured
        case .vocalBV:
            return .reinforcement
        case .keys, .piano, .harp, .stringSection, .stringEnsemble, .brassSection, .woodwindSection, .orchestralBass:
            return .support
        case .synth:
            return .pad
        case .violin, .viola, .cello, .horn, .trumpet, .trombone, .tuba, .flute, .clarinet, .oboe, .bassoon:
            return .melody
        case .stringSample:
            return .reinforcement
        case .unknown:
            return .unknown
        }
    }
}

nonisolated enum GroupName: String, CaseIterable, Codable, Hashable, Identifiable {
    case drums = "Drums"
    case bass = "Bass"
    case guitars = "Guitars"
    case keysSynths = "Keys / Synths"
    case strings = "Strings"
    case brass = "Brass"
    case woodwinds = "Woodwinds"
    case orchestralPercussion = "Orchestral Percussion"
    case leadVocals = "Lead Vocals"
    case backgroundVocals = "Background Vocals"
    case unknown = "Unknown"

    var id: String { rawValue }
}

nonisolated enum Genre: String, CaseIterable, Codable, Hashable, Identifiable {
    case neutral
    case rock
    case punk
    case metal
    case pop
    case acoustic
    case ballad

    var id: String { rawValue }
}

nonisolated enum MixIntent: String, CaseIterable, Codable, Hashable, Identifiable {
    case neutral
    case vocalForward = "vocal_forward"
    case aggressive
    case natural

    var id: String { rawValue }
}

nonisolated enum SpectralBand: String, CaseIterable, Codable, Hashable, Identifiable {
    case sub
    case low
    case lowMid = "low_mid"
    case mid
    case upperMid = "upper_mid"
    case hi
    case air

    var id: String { rawValue }
}

nonisolated enum ConfidenceLevel: String, CaseIterable, Codable, Hashable {
    case low = "LOW"
    case medium = "MEDIUM"
    case high = "HIGH"
}

nonisolated enum CollisionSeverity: String, CaseIterable, Codable, Hashable {
    case none = "NONE"
    case low = "LOW"
    case medium = "MEDIUM"
    case high = "HIGH"
}

nonisolated struct TargetRange: Codable, Equatable, Hashable {
    let lower: Double
    let upper: Double

    var midpoint: Double { (lower + upper) / 2.0 }

    func offset(by value: Double) -> TargetRange {
        TargetRange(lower: lower + value, upper: upper + value)
    }
}

nonisolated struct FrequencyRange: Codable, Equatable, Hashable {
    let lowerHz: Double
    let upperHz: Double
}

nonisolated struct SourceMetadata: Codable, Equatable, Hashable {
    var fileName: String
    var fileExtension: String?
    var sampleRate: Double?
    var channelCount: Int?
    var frameCount: Int?
    var durationSeconds: Double?
    var fileType: String?
    var formatDetails: String?
    var originalURL: URL?

    enum CodingKeys: String, CodingKey {
        case fileName
        case fileExtension
        case sampleRate
        case channelCount
        case frameCount
        case durationSeconds
        case fileType
        case formatDetails
    }

    init(
        fileName: String,
        fileExtension: String? = nil,
        sampleRate: Double? = nil,
        channelCount: Int? = nil,
        frameCount: Int? = nil,
        durationSeconds: Double? = nil,
        fileType: String? = nil,
        formatDetails: String? = nil,
        originalURL: URL? = nil
    ) {
        self.fileName = fileName
        self.fileExtension = fileExtension
        self.sampleRate = sampleRate
        self.channelCount = channelCount
        self.frameCount = frameCount
        self.durationSeconds = durationSeconds
        self.fileType = fileType
        self.formatDetails = formatDetails
        self.originalURL = originalURL
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        fileName = try container.decodeIfPresent(String.self, forKey: .fileName) ?? "Unknown"
        fileExtension = try container.decodeIfPresent(String.self, forKey: .fileExtension)
        sampleRate = try container.decodeIfPresent(Double.self, forKey: .sampleRate)
        channelCount = try container.decodeIfPresent(Int.self, forKey: .channelCount)
        frameCount = try container.decodeIfPresent(Int.self, forKey: .frameCount)
        durationSeconds = try container.decodeIfPresent(Double.self, forKey: .durationSeconds)
        fileType = try container.decodeIfPresent(String.self, forKey: .fileType)
        formatDetails = try container.decodeIfPresent(String.self, forKey: .formatDetails)
        originalURL = nil
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(fileName, forKey: .fileName)
        try container.encodeIfPresent(fileExtension, forKey: .fileExtension)
        try container.encodeIfPresent(sampleRate, forKey: .sampleRate)
        try container.encodeIfPresent(channelCount, forKey: .channelCount)
        try container.encodeIfPresent(frameCount, forKey: .frameCount)
        try container.encodeIfPresent(durationSeconds, forKey: .durationSeconds)
        try container.encodeIfPresent(fileType, forKey: .fileType)
        try container.encodeIfPresent(formatDetails, forKey: .formatDetails)
    }
}

nonisolated struct ActiveRegionInfo: Codable, Equatable, Hashable {
    var startSeconds: Double?
    var endSeconds: Double?
    var frameCount: Int
    var isReliable: Bool
}

nonisolated struct TrackMetrics: Codable, Equatable {
    var rmsDBFS: Double?
    var fullRMSDBFS: Double?
    var activeRMSDBFS: Double?
    var peakDBFS: Double?
    var truePeakDBFS: Double?
    var transientPeakDBFS: Double?
    var lufs: Double?
    var fullLUFS: Double?
    var activeLUFS: Double?
    var activeRegion: ActiveRegionInfo?
    var spectrum: [Double]
}

nonisolated struct GainRecommendation: Codable, Equatable, Hashable {
    var baseTargetRange: TargetRange
    var genreAdjustedTargetRange: TargetRange
    var finalTargetRange: TargetRange
    var rawGainDB: Double
    var cappedGainDB: Double
    var finalGainDB: Double
    var warnings: [String]
    var confidence: ConfidenceLevel

    var targetRange: TargetRange { finalTargetRange }
    var genreAdjustedTarget: TargetRange { genreAdjustedTargetRange }
    var rawGainRecommendation: Double { rawGainDB }
    var cappedGainRecommendation: Double { cappedGainDB }
    var finalGainRecommendation: Double { finalGainDB }
}

nonisolated struct AnalyzedTrack: Codable, Equatable {
    var name: String
    var trackType: TrackType
    var instrumentType: TrackType
    var family: InstrumentFamily
    var sourceType: SourceType
    var role: TrackRole
    var source: SourceMetadata
    var metrics: TrackMetrics
    var recommendation: GainRecommendation

    enum CodingKeys: String, CodingKey {
        case name
        case trackType
        case instrumentType
        case family
        case sourceType
        case role
        case source
        case metrics
        case recommendation
    }

    init(
        name: String,
        trackType: TrackType,
        instrumentType: TrackType? = nil,
        family: InstrumentFamily? = nil,
        sourceType: SourceType? = nil,
        role: TrackRole? = nil,
        source: SourceMetadata,
        metrics: TrackMetrics,
        recommendation: GainRecommendation
    ) {
        let resolvedInstrumentType = instrumentType ?? trackType
        self.name = name
        self.trackType = trackType
        self.instrumentType = resolvedInstrumentType
        self.family = family ?? TrackMetadata.family(for: resolvedInstrumentType)
        self.sourceType = sourceType ?? TrackMetadata.sourceType(for: resolvedInstrumentType)
        self.role = (role ?? TrackMetadata.role(for: resolvedInstrumentType)).normalizedOutputRole
        self.source = source
        self.metrics = metrics
        self.recommendation = recommendation
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let trackType = try container.decodeIfPresent(TrackType.self, forKey: .trackType)
            ?? container.decodeIfPresent(TrackType.self, forKey: .instrumentType)
            ?? .unknown
        let instrumentType = try container.decodeIfPresent(TrackType.self, forKey: .instrumentType) ?? trackType
        self.init(
            name: try container.decode(String.self, forKey: .name),
            trackType: trackType,
            instrumentType: instrumentType,
            family: try container.decodeIfPresent(InstrumentFamily.self, forKey: .family),
            sourceType: try container.decodeIfPresent(SourceType.self, forKey: .sourceType),
            role: try container.decodeIfPresent(TrackRole.self, forKey: .role),
            source: try container.decode(SourceMetadata.self, forKey: .source),
            metrics: try container.decode(TrackMetrics.self, forKey: .metrics),
            recommendation: try container.decode(GainRecommendation.self, forKey: .recommendation)
        )
    }
}

nonisolated struct GroupResult: Codable, Equatable, Hashable {
    var name: GroupName
    var memberTypes: [TrackType]
    var trackNames: [String]
    var originalGroupLevel: Double?
    var adjustedGroupLevelAfterTrackGains: Double?
    var baseTargetRange: TargetRange
    var genreAdjustedTargetRange: TargetRange
    var finalTargetRange: TargetRange
    var rawGroupGainDB: Double
    var cappedGroupGainDB: Double
    var finalGroupGainDB: Double
    var internalBalanceStatus: String
    var confidence: ConfidenceLevel
    var warnings: [String]
}

nonisolated struct CollisionResult: Codable, Equatable, Hashable {
    var typeA: TrackType
    var typeB: TrackType
    var severity: CollisionSeverity
    var band: SpectralBand?
    var frequencyHz: Int?
    var score: Double?
    var profileScore: Double?
    var suggestion: String?
}

nonisolated struct FileAnalysisError: Codable, Equatable, Hashable, Identifiable {
    var id: String { fileName }
    var fileName: String
    var message: String
}

nonisolated struct AnalysisResult: Codable, Equatable {
    var genre: Genre
    var mixIntent: MixIntent
    var usesActiveRegionLUFS: Bool
    var tracks: [AnalyzedTrack]
    var groups: [GroupResult]
    var collisions: [CollisionResult]
    var fileErrors: [FileAnalysisError]
    var warnings: [String]
}

nonisolated struct ImportCandidate: Equatable, Hashable {
    var url: URL
    var sourceArchiveURL: URL?
}

nonisolated enum MixAssistantImportError: Error, Equatable, LocalizedError {
    case noImportableFiles
    case unsupportedZipEntry(String)
    case unsafeZipEntry(String)
    case zipExtractionFailed(String)

    var errorDescription: String? {
        switch self {
        case .noImportableFiles:
            return "No supported audio files were found. Import WAV, AIFF, AIF, FLAC, MP3, or a ZIP archive containing those files."
        case .unsupportedZipEntry(let name):
            return "ZIP entry \(name) uses an unsupported compression method."
        case .unsafeZipEntry(let name):
            return "ZIP entry \(name) is unsafe and was blocked."
        case .zipExtractionFailed(let reason):
            return "ZIP extraction failed: \(reason)."
        }
    }
}

nonisolated enum AnalysisProgressPhase: String, Codable, Equatable, Hashable {
    case importing
    case decoding
    case measuring
    case analyzing
    case exporting
    case finished
}

nonisolated struct AnalysisProgress: Codable, Equatable, Hashable {
    var phase: AnalysisProgressPhase
    var completedUnitCount: Int
    var totalUnitCount: Int
    var currentFileName: String?

    var fractionCompleted: Double {
        guard totalUnitCount > 0 else { return 0 }
        return min(1.0, max(0.0, Double(completedUnitCount) / Double(totalUnitCount)))
    }
}

nonisolated struct AnalysisOptions: Codable, Equatable, Hashable {
    var genre: Genre
    var mixIntent: MixIntent
    var usesActiveRegionLUFS: Bool
    var typeOverrides: [String: TrackType]
    var groupOverrides: [String: GroupName]

    nonisolated init(
        genre: Genre = .neutral,
        mixIntent: MixIntent = .neutral,
        usesActiveRegionLUFS: Bool = true,
        typeOverrides: [String: TrackType] = [:],
        groupOverrides: [String: GroupName] = [:]
    ) {
        self.genre = genre
        self.mixIntent = mixIntent
        self.usesActiveRegionLUFS = usesActiveRegionLUFS
        self.typeOverrides = typeOverrides
        self.groupOverrides = groupOverrides
    }
}

nonisolated struct ImportedTrackSource: Equatable {
    var url: URL
    var sourceArchiveURL: URL?
    var loadedFile: LoadedAudioFile
    var metricsByMode: [Bool: TrackMetrics]
}

nonisolated struct AnalysisSession: Equatable {
    var sources: [ImportedTrackSource]
    var options: AnalysisOptions
    var result: AnalysisResult
}

nonisolated struct ExportedAudioFile: Equatable, Hashable {
    var sourceFileName: String
    var gainDB: Double
    var url: URL
}

nonisolated struct MixAssistantFileImportService {
    var temporaryDirectory: URL = FileManager.default.temporaryDirectory

    func importCandidates(from urls: [URL]) async throws -> [ImportCandidate] {
        var candidates: [ImportCandidate] = []
        for url in urls {
            try Task.checkCancellation()
            candidates.append(contentsOf: try importCandidates(from: url))
        }
        let unique = deduplicate(candidates)
        guard !unique.isEmpty else { throw MixAssistantImportError.noImportableFiles }
        return unique
    }

    #if os(macOS)
    func importCandidatesFromFolder(_ folderURL: URL) async throws -> [ImportCandidate] {
        try await importCandidates(from: [folderURL])
    }
    #endif

    private func importCandidates(from url: URL) throws -> [ImportCandidate] {
        let resourceValues = try? url.resourceValues(forKeys: [.isDirectoryKey])
        if resourceValues?.isDirectory == true {
            return try audioFiles(in: url).map { ImportCandidate(url: $0, sourceArchiveURL: nil) }
        }

        if url.pathExtension.lowercased() == "zip" {
            let extractionDirectory = temporaryDirectory
                .appendingPathComponent("MixAssistantZip-\(UUID().uuidString)", isDirectory: true)
            let extracted = try ZipArchiveExtractor().extractArchive(at: url, to: extractionDirectory)
            return extracted.map { ImportCandidate(url: $0, sourceArchiveURL: url) }
        }

        guard AudioMeasurementConstants.supportedExtensions.contains(url.pathExtension.lowercased()) else {
            return []
        }
        return [ImportCandidate(url: url, sourceArchiveURL: nil)]
    }

    private func audioFiles(in directoryURL: URL) throws -> [URL] {
        guard let enumerator = FileManager.default.enumerator(
            at: directoryURL,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else { return [] }

        var urls: [URL] = []
        for case let fileURL as URL in enumerator {
            let values = try? fileURL.resourceValues(forKeys: [.isRegularFileKey])
            guard values?.isRegularFile == true else { continue }
            if AudioMeasurementConstants.supportedExtensions.contains(fileURL.pathExtension.lowercased()) {
                urls.append(fileURL)
            }
        }
        return urls.sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
    }

    private func deduplicate(_ candidates: [ImportCandidate]) -> [ImportCandidate] {
        var seen = Set<URL>()
        return candidates.filter { candidate in
            if seen.contains(candidate.url) { return false }
            seen.insert(candidate.url)
            return true
        }
    }
}

nonisolated struct MixAssistantAnalysisCoordinator {
    var loader: AudioFileLoader
    var measurementEngine: AudioMeasurementEngine

    nonisolated init(loader: AudioFileLoader = AudioFileLoader(), measurementEngine: AudioMeasurementEngine = AudioMeasurementEngine()) {
        self.loader = loader
        self.measurementEngine = measurementEngine
    }

    nonisolated func analyze(
        candidates: [ImportCandidate],
        options: AnalysisOptions = AnalysisOptions(),
        progress: (@Sendable (AnalysisProgress) async -> Void)? = nil
    ) async throws -> AnalysisSession {
        guard !candidates.isEmpty else { throw MixAssistantImportError.noImportableFiles }
        var sources: [ImportedTrackSource] = []
        var fileErrors: [FileAnalysisError] = []

        let loader = self.loader
        let engine = self.measurementEngine
        let usesActive = options.usesActiveRegionLUFS

        await progress?(AnalysisProgress(phase: .importing, completedUnitCount: 0, totalUnitCount: candidates.count, currentFileName: nil))
        for (index, candidate) in candidates.enumerated() {
            try Task.checkCancellation()
            await progress?(AnalysisProgress(
                phase: .decoding,
                completedUnitCount: index,
                totalUnitCount: candidates.count,
                currentFileName: candidate.url.lastPathComponent
            ))

            do {
                let url = candidate.url
                let archive = candidate.sourceArchiveURL

                var loaded = try await Task.detached {
                    try await loader.load(url: url)
                }.value
                if loaded.source.originalURL == nil {
                    loaded.source.originalURL = url
                }
                await progress?(AnalysisProgress(
                    phase: .measuring,
                    completedUnitCount: index,
                    totalUnitCount: candidates.count,
                    currentFileName: url.lastPathComponent
                ))
                let buffer = loaded.analysisBuffer
                let metrics = await Task.detached {
                    engine.measure(buffer, usesActiveRegion: usesActive)
                }.value
                sources.append(ImportedTrackSource(
                    url: url,
                    sourceArchiveURL: archive,
                    loadedFile: loaded,
                    metricsByMode: [usesActive: metrics]
                ))
            } catch {
                fileErrors.append(FileAnalysisError(fileName: candidate.url.lastPathComponent, message: error.localizedDescription))
            }
        }

        await progress?(AnalysisProgress(phase: .analyzing, completedUnitCount: candidates.count, totalUnitCount: candidates.count, currentFileName: nil))
        let postSources = sources
        let postErrors = fileErrors
        let postOptions = options
        let postSelf = self
        let result = await Task.detached {
            postSelf.result(from: postSources, options: postOptions, fileErrors: postErrors)
        }.value
        await progress?(AnalysisProgress(phase: .finished, completedUnitCount: candidates.count, totalUnitCount: candidates.count, currentFileName: nil))
        return AnalysisSession(sources: sources, options: options, result: result)
    }

    nonisolated func reanalyze(
        session: AnalysisSession,
        options: AnalysisOptions,
        progress: (@Sendable (AnalysisProgress) async -> Void)? = nil
    ) async throws -> AnalysisSession {
        var sources = session.sources
        let engine = self.measurementEngine
        let usesActive = options.usesActiveRegionLUFS

        for index in sources.indices {
            try Task.checkCancellation()
            if sources[index].metricsByMode[usesActive] == nil {
                await progress?(AnalysisProgress(
                    phase: .measuring,
                    completedUnitCount: index,
                    totalUnitCount: sources.count,
                    currentFileName: sources[index].loadedFile.source.fileName
                ))
                let buffer = sources[index].loadedFile.analysisBuffer
                let metrics = await Task.detached {
                    engine.measure(buffer, usesActiveRegion: usesActive)
                }.value
                sources[index].metricsByMode[usesActive] = metrics
            }
        }

        await progress?(AnalysisProgress(phase: .analyzing, completedUnitCount: sources.count, totalUnitCount: sources.count, currentFileName: nil))
        let postSources = sources
        let postErrors = session.result.fileErrors
        let postOptions = options
        let postSelf = self
        let result = await Task.detached {
            postSelf.result(from: postSources, options: postOptions, fileErrors: postErrors)
        }.value
        await progress?(AnalysisProgress(phase: .finished, completedUnitCount: sources.count, totalUnitCount: sources.count, currentFileName: nil))
        return AnalysisSession(sources: sources, options: options, result: result)
    }

    private nonisolated func result(from sources: [ImportedTrackSource], options: AnalysisOptions, fileErrors: [FileAnalysisError]) -> AnalysisResult {
        let profile = MixAssistantProfiles.resolveProfile(genre: options.genre, mixIntent: options.mixIntent)
        let engine = RecommendationEngine(profile: profile)
        let detectedTypes = engine.detectTrackTypes(fileNames: sources.map { $0.loadedFile.source.fileName })
        var tracks = zip(sources, detectedTypes).map { source, detectedType in
            let name = source.loadedFile.source.fileName
            let metrics = source.metricsByMode[options.usesActiveRegionLUFS]
                ?? measurementEngine.measure(source.loadedFile.analysisBuffer, usesActiveRegion: options.usesActiveRegionLUFS)
            return engine.analyzeTrack(
                name: name,
                source: source.loadedFile.source,
                metrics: metrics,
                overrideType: options.typeOverrides[name] ?? detectedType
            )
        }
        tracks = engine.finalizeTrackRecommendations(tracks)

        let groupMeasurements = estimateGroupMeasurements(sources: sources, tracks: tracks, groupOverrides: options.groupOverrides)
        return AnalysisResult(
            genre: options.genre,
            mixIntent: options.mixIntent,
            usesActiveRegionLUFS: options.usesActiveRegionLUFS,
            tracks: tracks,
            groups: engine.computeGroups(tracks: tracks, groupMeasurements: groupMeasurements, groupOverrides: options.groupOverrides),
            collisions: engine.computeCollisions(tracks: tracks),
            fileErrors: fileErrors,
            warnings: resultWarnings(tracks: tracks, fileErrors: fileErrors)
        )
    }

    private nonisolated func estimateGroupMeasurements(
        sources: [ImportedTrackSource],
        tracks: [AnalyzedTrack],
        groupOverrides: [String: GroupName]
    ) -> [GroupName: GroupMeasurement] {
        let bufferByName = Dictionary(uniqueKeysWithValues: sources.map { source in
            (source.loadedFile.source.fileName, source.loadedFile.analysisBuffer)
        })
        let grouped = Dictionary(grouping: tracks) { track in
            groupOverrides[track.name] ?? MixAssistantProfiles.groupName(for: track.trackType)
        }

        return grouped.reduce(into: [GroupName: GroupMeasurement]()) { result, entry in
            var originalWaveforms: [[Float]] = []
            var adjustedWaveforms: [[Float]] = []
            var sampleRate = AudioMeasurementConstants.targetSampleRate

            for track in entry.value {
                guard let buffer = bufferByName[track.name], !buffer.samples.isEmpty else { continue }
                sampleRate = buffer.sampleRate
                originalWaveforms.append(buffer.samples)
                adjustedWaveforms.append(scaledWaveform(buffer.samples, gainDB: track.recommendation.finalGainDB))
            }

            guard !adjustedWaveforms.isEmpty else {
                result[entry.key] = GroupMeasurement(originalLevel: nil, adjustedLevel: nil, adjustedPeak: nil)
                return
            }

            let originalBus = sumWaveforms(originalWaveforms)
            let adjustedBus = sumWaveforms(adjustedWaveforms)

            let originalLevel = AudioMeasurementEngine.activeLUFS(originalBus, sampleRate: sampleRate)
                ?? AudioMeasurementEngine.activeRMSDBFS(originalBus, sampleRate: sampleRate)
            let adjustedLevel = AudioMeasurementEngine.activeLUFS(adjustedBus, sampleRate: sampleRate)
                ?? AudioMeasurementEngine.activeRMSDBFS(adjustedBus, sampleRate: sampleRate)
            let adjustedPeak = AudioMeasurementEngine.peakDBFS(adjustedBus)

            result[entry.key] = GroupMeasurement(
                originalLevel: finiteServiceValue(originalLevel),
                adjustedLevel: finiteServiceValue(adjustedLevel),
                adjustedPeak: finiteServiceValue(adjustedPeak)
            )
        }
    }

    private nonisolated func scaledWaveform(_ samples: [Float], gainDB: Double) -> [Float] {
        guard !samples.isEmpty else { return [] }
        if abs(gainDB) < 1e-9 { return samples }
        var gain = Float(pow(10.0, gainDB / 20.0))
        var output = [Float](repeating: 0, count: samples.count)
        samples.withUnsafeBufferPointer { input in
            output.withUnsafeMutableBufferPointer { out in
                vDSP_vsmul(input.baseAddress!, 1, &gain, out.baseAddress!, 1, vDSP_Length(samples.count))
            }
        }
        return output
    }

    private nonisolated func sumWaveforms(_ waveforms: [[Float]]) -> [Float] {
        let maxLength = waveforms.map(\.count).max() ?? 0
        guard maxLength > 0 else { return [] }
        var bus = [Float](repeating: 0, count: maxLength)
        for waveform in waveforms where !waveform.isEmpty {
            let count = waveform.count
            bus.withUnsafeMutableBufferPointer { busPointer in
                waveform.withUnsafeBufferPointer { wavePointer in
                    vDSP_vadd(busPointer.baseAddress!, 1, wavePointer.baseAddress!, 1, busPointer.baseAddress!, 1, vDSP_Length(count))
                }
            }
        }
        return bus
    }

    private nonisolated func resultWarnings(tracks: [AnalyzedTrack], fileErrors: [FileAnalysisError]) -> [String] {
        var warnings = tracks.flatMap { track in track.recommendation.warnings.map { "\(track.name): \($0)" } }
        if !fileErrors.isEmpty {
            warnings.append("Some files could not be analyzed.")
        }
        return warnings
    }
}

nonisolated struct MixAssistantReportExporter {
    func csvReport(for result: AnalysisResult) -> String {
        var rows = [[
            "Name", "Instrument Type", "Family", "Source Type", "Role", "Group", "LUFS", "Full LUFS",
            "Active LUFS", "RMS dBFS", "Peak dBFS", "True Peak dBFS", "Target Lower LUFS",
            "Target Upper LUFS", "Genre Target Lower LUFS", "Genre Target Upper LUFS", "Raw Gain dB",
            "Capped Gain dB", "Final Gain dB", "Confidence", "Warnings"
        ].joined(separator: ",")]

        for track in result.tracks {
            let group = MixAssistantProfiles.groupName(for: track.trackType).rawValue
            rows.append([
                csv(track.name),
                csv(track.instrumentType.rawValue),
                csv(track.family.rawValue),
                csv(track.sourceType.rawValue),
                csv(track.role.rawValue),
                csv(group),
                csv(format(track.metrics.lufs)),
                csv(format(track.metrics.fullLUFS)),
                csv(format(track.metrics.activeLUFS)),
                csv(format(track.metrics.rmsDBFS)),
                csv(format(track.metrics.peakDBFS)),
                csv(format(track.metrics.truePeakDBFS)),
                csv(format(track.recommendation.finalTargetRange.lower)),
                csv(format(track.recommendation.finalTargetRange.upper)),
                csv(format(track.recommendation.genreAdjustedTargetRange.lower)),
                csv(format(track.recommendation.genreAdjustedTargetRange.upper)),
                csv(format(track.recommendation.rawGainDB)),
                csv(format(track.recommendation.cappedGainDB)),
                csv(format(track.recommendation.finalGainDB)),
                csv(track.recommendation.confidence.rawValue),
                csv(track.recommendation.warnings.joined(separator: "; "))
            ].joined(separator: ","))
        }

        return rows.joined(separator: "\n") + "\n"
    }

    func textReport(for result: AnalysisResult) -> String {
        var lines = [
            "Mix Assistant Analysis",
            "Genre: \(result.genre.rawValue)",
            "Mix Intent: \(result.mixIntent.rawValue)",
            "LUFS Mode: \(result.usesActiveRegionLUFS ? "Active region" : "Integrated")",
            ""
        ]

        for track in result.tracks {
            lines.append("\(track.name) [\(track.instrumentType.rawValue)]")
            lines.append("  Family: \(track.family.rawValue); Source: \(track.sourceType.rawValue); Role: \(track.role.rawValue)")
            lines.append("  LUFS: \(format(track.metrics.lufs)); Peak: \(format(track.metrics.peakDBFS)); True Peak: \(format(track.metrics.truePeakDBFS))")
            lines.append("  Target: \(format(track.recommendation.finalTargetRange.lower)) to \(format(track.recommendation.finalTargetRange.upper)) LUFS; Genre target: \(format(track.recommendation.genreAdjustedTargetRange.lower)) to \(format(track.recommendation.genreAdjustedTargetRange.upper)) LUFS")
            lines.append("  Gain: raw \(format(track.recommendation.rawGainDB)) dB; capped \(format(track.recommendation.cappedGainDB)) dB; final \(format(track.recommendation.finalGainDB)) dB; Confidence: \(track.recommendation.confidence.rawValue)")
            if !track.recommendation.warnings.isEmpty {
                lines.append("  Warnings: \(track.recommendation.warnings.joined(separator: "; "))")
            }
        }

        if !result.collisions.isEmpty {
            lines.append("")
            lines.append("Collisions")
            for collision in result.collisions {
                let band = collision.band.map { MixAssistantProfiles.label(for: $0) } ?? "none"
                lines.append("  \(collision.typeA.rawValue) / \(collision.typeB.rawValue): \(collision.severity.rawValue) at \(band)")
            }
        }

        return lines.joined(separator: "\n") + "\n"
    }

    func writeCSVReport(for result: AnalysisResult, to url: URL) throws {
        try csvReport(for: result).write(to: url, atomically: true, encoding: .utf8)
    }

    func writeTextReport(for result: AnalysisResult, to url: URL) throws {
        try textReport(for: result).write(to: url, atomically: true, encoding: .utf8)
    }

    private func format(_ value: Double?) -> String {
        guard let value, value.isFinite else { return "" }
        return String(format: "%.2f", value)
    }

    private func csv(_ value: String) -> String {
        let escaped = value.replacingOccurrences(of: "\"", with: "\"\"")
        if escaped.contains(",") || escaped.contains("\n") || escaped.contains("\"") {
            return "\"\(escaped)\""
        }
        return escaped
    }
}

nonisolated struct GainAppliedAudioExporter {
    func outputFileName(for sourceFileName: String, gainDB: Double) -> String {
        let url = URL(fileURLWithPath: sourceFileName)
        let baseName = url.deletingPathExtension().lastPathComponent
        let ext = url.pathExtension.isEmpty ? "wav" : url.pathExtension
        return "\(baseName)_\(formattedSignedGain(gainDB))dB.\(ext)"
    }

    func exportAdjustedTracks(from session: AnalysisSession, to destinationDirectory: URL) async throws -> [ExportedAudioFile] {
        try FileManager.default.createDirectory(at: destinationDirectory, withIntermediateDirectories: true)
        var exports: [ExportedAudioFile] = []
        for track in session.result.tracks {
            try Task.checkCancellation()
            guard let source = session.sources.first(where: { $0.loadedFile.source.fileName == track.name }) else { continue }
            let outputURL = destinationDirectory.appendingPathComponent(outputFileName(
                for: track.name,
                gainDB: track.recommendation.finalGainDB
            ))
            try export(sourceURL: source.url, destinationURL: outputURL, gainDB: track.recommendation.finalGainDB)
            exports.append(ExportedAudioFile(sourceFileName: track.name, gainDB: track.recommendation.finalGainDB, url: outputURL))
        }
        return exports
    }

    private func export(sourceURL: URL, destinationURL: URL, gainDB: Double) throws {
        let inputFile = try AVAudioFile(forReading: sourceURL)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: inputFile.processingFormat, frameCapacity: AVAudioFrameCount(inputFile.length)) else {
            throw AudioLoadingError.conversionFailed("Could not allocate export buffer.")
        }
        try inputFile.read(into: buffer)
        applyGain(pow(10.0, gainDB / 20.0), to: buffer)

        let settings = inputFile.fileFormat.settings
        let temporaryURL = destinationURL.deletingLastPathComponent()
            .appendingPathComponent(".\(destinationURL.lastPathComponent).tmp-\(UUID().uuidString)")
        do {
            let outputFile = try AVAudioFile(forWriting: temporaryURL, settings: settings)
            try outputFile.write(from: buffer)
            if FileManager.default.fileExists(atPath: destinationURL.path) {
                try FileManager.default.removeItem(at: destinationURL)
            }
            try FileManager.default.moveItem(at: temporaryURL, to: destinationURL)
        } catch {
            try? FileManager.default.removeItem(at: temporaryURL)
            throw error
        }
    }

    private func applyGain(_ gain: Double, to buffer: AVAudioPCMBuffer) {
        let frameCount = Int(buffer.frameLength)
        guard frameCount > 0 else { return }

        if let channels = buffer.floatChannelData {
            for channel in 0..<Int(buffer.format.channelCount) {
                var scalar = Float(gain)
                vDSP_vsmul(channels[channel], 1, &scalar, channels[channel], 1, vDSP_Length(frameCount))
            }
        }
    }

    private func formattedSignedGain(_ gainDB: Double) -> String {
        String(format: "%+.1f", gainDB)
    }
}

nonisolated private struct ZipArchiveExtractor {
    private struct CentralDirectoryEntry {
        var fileName: String
        var compressionMethod: UInt16
        var compressedSize: Int
        var uncompressedSize: Int
        var localHeaderOffset: Int
    }

    private struct EndOfCentralDirectory {
        var centralDirectoryOffset: Int
        var centralDirectorySize: Int
        var entryCount: Int
    }

    func extractArchive(at archiveURL: URL, to destinationDirectory: URL) throws -> [URL] {
        let data = try Data(contentsOf: archiveURL)
        try FileManager.default.createDirectory(at: destinationDirectory, withIntermediateDirectories: true)
        var extracted: [URL] = []

        let entries = try centralDirectoryEntries(in: data)
        for entry in entries {
            try Task.checkCancellation()
            guard !entry.fileName.hasSuffix("/") else { continue }
            guard !isMacOSArchiveMetadata(entry.fileName) else { continue }
            guard AudioMeasurementConstants.supportedExtensions.contains(URL(fileURLWithPath: entry.fileName).pathExtension.lowercased()) else { continue }
            let outputURL = try safeOutputURL(for: entry.fileName, in: destinationDirectory)
            try FileManager.default.createDirectory(at: outputURL.deletingLastPathComponent(), withIntermediateDirectories: true)

            let dataOffset = try localFileDataOffset(in: data, entry: entry)
            let nextOffset = dataOffset + entry.compressedSize
            guard nextOffset <= data.count else { throw MixAssistantImportError.zipExtractionFailed(entry.fileName) }
            let compressed = data.subdata(in: dataOffset..<nextOffset)
            let outputData: Data
            switch entry.compressionMethod {
            case 0:
                outputData = compressed
            case 8:
                outputData = try inflate(compressed, uncompressedSize: entry.uncompressedSize, name: entry.fileName)
            default:
                throw MixAssistantImportError.unsupportedZipEntry(entry.fileName)
            }
            try outputData.write(to: outputURL, options: .atomic)
            extracted.append(outputURL)
        }

        return extracted.sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
    }

    private func centralDirectoryEntries(in data: Data) throws -> [CentralDirectoryEntry] {
        let eocd = try endOfCentralDirectory(in: data)
        let centralDirectoryEnd = eocd.centralDirectoryOffset + eocd.centralDirectorySize
        guard centralDirectoryEnd <= data.count else {
            throw MixAssistantImportError.zipExtractionFailed("central directory")
        }

        var offset = eocd.centralDirectoryOffset
        var entries: [CentralDirectoryEntry] = []
        entries.reserveCapacity(eocd.entryCount)

        for _ in 0..<eocd.entryCount {
            guard offset + 46 <= centralDirectoryEnd, data.uint32(at: offset) == 0x02014b50 else {
                throw MixAssistantImportError.zipExtractionFailed("central directory")
            }

            let compressionMethod = data.uint16(at: offset + 10)
            let compressedSize = Int(data.uint32(at: offset + 20))
            let uncompressedSize = Int(data.uint32(at: offset + 24))
            let fileNameLength = Int(data.uint16(at: offset + 28))
            let extraLength = Int(data.uint16(at: offset + 30))
            let commentLength = Int(data.uint16(at: offset + 32))
            let localHeaderOffset = Int(data.uint32(at: offset + 42))
            let fileNameStart = offset + 46
            let fileNameEnd = fileNameStart + fileNameLength
            let nextOffset = fileNameEnd + extraLength + commentLength

            guard fileNameEnd <= centralDirectoryEnd, nextOffset <= centralDirectoryEnd else {
                throw MixAssistantImportError.zipExtractionFailed("filename")
            }
            let fileNameData = data.subdata(in: fileNameStart..<fileNameEnd)
            guard let fileName = String(data: fileNameData, encoding: .utf8) else {
                throw MixAssistantImportError.zipExtractionFailed("filename")
            }

            entries.append(CentralDirectoryEntry(
                fileName: fileName,
                compressionMethod: compressionMethod,
                compressedSize: compressedSize,
                uncompressedSize: uncompressedSize,
                localHeaderOffset: localHeaderOffset
            ))
            offset = nextOffset
        }

        return entries
    }

    private func endOfCentralDirectory(in data: Data) throws -> EndOfCentralDirectory {
        guard data.count >= 22 else { throw MixAssistantImportError.zipExtractionFailed("end of central directory") }
        let minimumOffset = max(0, data.count - 22 - 65_535)
        var offset = data.count - 22

        while offset >= minimumOffset {
            if data.uint32(at: offset) == 0x06054b50 {
                let diskNumber = data.uint16(at: offset + 4)
                let centralDirectoryDisk = data.uint16(at: offset + 6)
                let entryCountOnDisk = data.uint16(at: offset + 8)
                let entryCount = data.uint16(at: offset + 10)
                guard diskNumber == 0, centralDirectoryDisk == 0, entryCountOnDisk == entryCount else {
                    throw MixAssistantImportError.zipExtractionFailed("split ZIP archives are not supported")
                }
                return EndOfCentralDirectory(
                    centralDirectoryOffset: Int(data.uint32(at: offset + 16)),
                    centralDirectorySize: Int(data.uint32(at: offset + 12)),
                    entryCount: Int(entryCount)
                )
            }
            if offset == 0 { break }
            offset -= 1
        }

        throw MixAssistantImportError.zipExtractionFailed("end of central directory")
    }

    private func localFileDataOffset(in data: Data, entry: CentralDirectoryEntry) throws -> Int {
        let offset = entry.localHeaderOffset
        guard offset + 30 <= data.count, data.uint32(at: offset) == 0x04034b50 else {
            throw MixAssistantImportError.zipExtractionFailed(entry.fileName)
        }
        let fileNameLength = Int(data.uint16(at: offset + 26))
        let extraLength = Int(data.uint16(at: offset + 28))
        let dataOffset = offset + 30 + fileNameLength + extraLength
        guard dataOffset <= data.count else { throw MixAssistantImportError.zipExtractionFailed(entry.fileName) }
        return dataOffset
    }

    private func isMacOSArchiveMetadata(_ fileName: String) -> Bool {
        fileName.split(separator: "/").contains { part in
            part == "__MACOSX" || part.hasPrefix("._")
        }
    }

    private func safeOutputURL(for fileName: String, in destinationDirectory: URL) throws -> URL {
        let parts = fileName.split(separator: "/").map(String.init)
        guard !parts.isEmpty, !parts.contains(".."), !fileName.hasPrefix("/") else {
            throw MixAssistantImportError.unsafeZipEntry(fileName)
        }
        return parts.reduce(destinationDirectory) { partial, part in
            partial.appendingPathComponent(part)
        }
    }

    private func inflate(_ data: Data, uncompressedSize: Int, name: String) throws -> Data {
        let outputCapacity = max(uncompressedSize, 1)
        let inputCount = data.count
        var output = Data(count: outputCapacity)
        let decodedCount = output.withUnsafeMutableBytes { outputPointer in
            data.withUnsafeBytes { inputPointer in
                compression_decode_buffer(
                    outputPointer.bindMemory(to: UInt8.self).baseAddress!,
                    outputCapacity,
                    inputPointer.bindMemory(to: UInt8.self).baseAddress!,
                    inputCount,
                    nil,
                    COMPRESSION_ZLIB
                )
            }
        }
        guard decodedCount > 0 else { throw MixAssistantImportError.zipExtractionFailed(name) }
        output.removeSubrange(decodedCount..<output.count)
        return output
    }
}

nonisolated private extension Data {
    func uint16(at offset: Int) -> UInt16 {
        UInt16(self[offset]) | (UInt16(self[offset + 1]) << 8)
    }

    func uint32(at offset: Int) -> UInt32 {
        UInt32(self[offset])
            | (UInt32(self[offset + 1]) << 8)
            | (UInt32(self[offset + 2]) << 16)
            | (UInt32(self[offset + 3]) << 24)
    }
}

nonisolated private func finiteServiceValue(_ value: Double?) -> Double? {
    guard let value, value.isFinite else { return nil }
    return value
}
