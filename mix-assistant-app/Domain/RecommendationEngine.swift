import Foundation

nonisolated struct GroupMeasurement: Codable, Equatable, Hashable {
    var originalLevel: Double?
    var adjustedLevel: Double?
    var adjustedPeak: Double?
}

nonisolated struct RecommendationEngine {
    var profile: MixProfile

    init(profile: MixProfile = MixAssistantProfiles.resolveProfile()) {
        self.profile = profile
    }

    func detectTrackType(fileName: String) -> TrackType {
        Self.detectTrackType(fileName: fileName)
    }

    static func detectTrackType(fileName: String) -> TrackType {
        let stem = URL(fileURLWithPath: fileName).deletingPathExtension().lastPathComponent
            .lowercased()
            .replacingOccurrences(of: "-", with: "_")
            .replacingOccurrences(of: " ", with: "_")

        for (trackType, keywords) in trackRules {
            if keywords.contains(where: { stem.contains($0.replacingOccurrences(of: "-", with: "_")) }) {
                return trackType
            }
        }
        return .unknown
    }

    func analyzeTrack(name: String, source: SourceMetadata, metrics: TrackMetrics, overrideType: TrackType? = nil) -> AnalyzedTrack {
        let trackType = overrideType ?? detectTrackType(fileName: name)
        let warnings = analysisWarnings(trackType: trackType, metrics: metrics)
        return AnalyzedTrack(
            name: name,
            trackType: trackType,
            role: MixAssistantProfiles.role(for: trackType),
            source: source,
            metrics: metrics,
            recommendation: recommendation(for: trackType, metrics: metrics, existingWarnings: warnings)
        )
    }

    func recommendation(for trackType: TrackType, metrics: TrackMetrics, existingWarnings: [String] = []) -> GainRecommendation {
        let safetyPeak = finite(metrics.truePeakDBFS) ?? finite(metrics.peakDBFS) ?? .nan
        let lufs = finite(metrics.lufs)
        let baseTarget = MixAssistantProfiles.baseInstrumentTargets[trackType] ?? MixAssistantProfiles.baseInstrumentTargets[.unknown]!
        let genreTarget = MixAssistantProfiles.genreAdjustedTargetRange(for: trackType, profile: profile)
        let finalTarget = MixAssistantProfiles.targetRange(for: trackType, profile: profile)
        let gains = recommendTrackGain(trackType: trackType, measuredLUFS: lufs, measuredPeak: safetyPeak)
        var warnings = existingWarnings.filter {
            !$0.hasPrefix("Positive gain") && !$0.hasPrefix("Recommended gain")
        }

        if gains.raw > profile.warningThresholds.largeBoostDB {
            warnings.append(String(format: "Recommended gain is greater than +%.0f dB.", profile.warningThresholds.largeBoostDB))
        }
        if gains.capped < gains.raw - 0.01 {
            warnings.append("Positive gain was capped by peak headroom.")
        }
        if gains.final < gains.capped - 0.01 {
            warnings.append("Positive gain was capped by genre/profile max boost.")
        }

        return GainRecommendation(
            baseTargetRange: baseTarget,
            genreAdjustedTargetRange: genreTarget,
            finalTargetRange: finalTarget,
            rawGainDB: gains.raw,
            cappedGainDB: gains.capped,
            finalGainDB: gains.final,
            warnings: warnings,
            confidence: trackConfidence(warnings: warnings, trackType: trackType)
        )
    }

    func recommendTrackGain(trackType: TrackType, measuredLUFS: Double?, measuredPeak: Double?) -> (raw: Double, capped: Double, final: Double) {
        guard let measuredLUFS, measuredLUFS.isFinite else { return (0.0, 0.0, 0.0) }
        let rawGain = MixAssistantProfiles.targetRange(for: trackType, profile: profile).midpoint - measuredLUFS
        var cappedGain = rawGain
        if rawGain > 0, let measuredPeak, measuredPeak.isFinite {
            cappedGain = min(rawGain, max(0.0, MixAssistantProfiles.peakCeiling(for: trackType) - measuredPeak))
        }
        var finalGain = cappedGain
        if finalGain > 0 {
            finalGain = min(finalGain, MixAssistantProfiles.maxBoostLimit(for: trackType, profile: profile))
        }
        return (rawGain, cappedGain, finalGain)
    }

    func finalizeTrackRecommendations(_ tracks: [AnalyzedTrack]) -> [AnalyzedTrack] {
        let leadAnchor = medianAdjustedLevel(for: tracks, types: [.vocalLead])
        let drumAnchor = medianAdjustedLevel(for: tracks, types: [.kick, .snare])
        let relationship = profile.relationshipPriorities

        return tracks.map { track in
            var finalized = track
            guard let lufs = finite(track.metrics.lufs) else {
                finalized.recommendation.warnings.append("LUFS unavailable; recommendation held at 0 dB.")
                finalized.recommendation.finalGainDB = 0.0
                finalized.recommendation.confidence = trackConfidence(warnings: finalized.recommendation.warnings, trackType: track.trackType)
                return finalized
            }

            var finalGain = track.recommendation.finalGainDB
            let adjusted = lufs + finalGain
            switch track.trackType {
            case .vocalBV where leadAnchor != nil:
                finalGain = relationshipCappedGain(
                    currentGain: finalGain,
                    adjustedLevel: adjusted,
                    maxLevel: leadAnchor! - (relationship["bv_below_lead"] ?? 6.0),
                    warning: "Backing vocal kept below lead vocal.",
                    track: &finalized
                )
            case .overhead where drumAnchor != nil, .room where drumAnchor != nil:
                let key = track.trackType == .overhead ? "overhead_below_drums" : "room_below_drums"
                finalGain = relationshipCappedGain(
                    currentGain: finalGain,
                    adjustedLevel: adjusted,
                    maxLevel: drumAnchor! - (relationship[key] ?? 6.0),
                    warning: "Drum ambience kept below kick/snare anchors.",
                    track: &finalized
                )
            case .hihat where drumAnchor != nil:
                finalGain = relationshipCappedGain(
                    currentGain: finalGain,
                    adjustedLevel: adjusted,
                    maxLevel: drumAnchor! - (relationship["hihat_below_drums"] ?? 10.0),
                    warning: "Hi-hat kept below drum anchors.",
                    track: &finalized
                )
            case .guitar where leadAnchor != nil, .guitarLead where leadAnchor != nil:
                let key = track.trackType == .guitar ? "guitar_below_lead" : "lead_guitar_below_lead"
                finalGain = relationshipCappedGain(
                    currentGain: finalGain,
                    adjustedLevel: adjusted,
                    maxLevel: leadAnchor! - (relationship[key] ?? 3.0),
                    warning: "Guitar kept below lead vocal context.",
                    track: &finalized
                )
            default:
                break
            }

            finalized.recommendation.finalGainDB = finalGain
            finalized.recommendation.confidence = trackConfidence(warnings: finalized.recommendation.warnings, trackType: track.trackType)
            return finalized
        }
    }

    func computeGroups(
        tracks: [AnalyzedTrack],
        groupMeasurements: [GroupName: GroupMeasurement],
        groupOverrides: [String: GroupName] = [:]
    ) -> [GroupResult] {
        let trackToGroup = tracks.reduce(into: [String: GroupName]()) { result, track in
            result[track.name] = groupOverrides[track.name] ?? MixAssistantProfiles.groupName(for: track.trackType)
        }

        return GroupName.allCases.compactMap { groupName in
            let members = tracks.filter { trackToGroup[$0.name] == groupName }
            guard !members.isEmpty, let measurement = groupMeasurements[groupName] else { return nil }

            let targetRange = MixAssistantProfiles.groupTargetRange(for: groupName, profile: profile)
            let adjustedLevel = finite(measurement.adjustedLevel)
            let groupPeak = finite(measurement.adjustedPeak)
            let rawGain = adjustedLevel.map { targetRange.midpoint - $0 } ?? 0.0
            var cappedGain = rawGain
            var warnings: [String] = []

            if rawGain > 0, let groupPeak {
                cappedGain = min(rawGain, max(0.0, MixAssistantProfiles.peakCeiling(for: .unknown, bus: true) - groupPeak))
                if cappedGain < rawGain - 0.01 {
                    warnings.append("Positive bus gain was capped by peak headroom.")
                }
            }

            var finalCandidate = cappedGain
            if finalCandidate > 0 {
                let profileCap = MixAssistantProfiles.groupMaxBoostLimit(for: groupName, profile: profile)
                if profileCap < finalCandidate - 0.01 {
                    finalCandidate = profileCap
                    warnings.append("Positive bus gain was capped by genre/profile max boost.")
                }
            }
            if groupPeak == nil {
                warnings.append("Group peak unavailable; bus gain confidence reduced.")
            }

            let balance = internalBalanceStatus(groupName: groupName, members: members, allTracks: tracks)
            warnings.append(contentsOf: balance.warnings)
            let approvedGain = balance.status == "PASS" ? finalCandidate : 0.0
            if balance.status != "PASS" {
                warnings.append("Fix internal \(groupName.rawValue.lowercased()) balance before applying bus gain.")
            }

            return GroupResult(
                name: groupName,
                memberTypes: MixAssistantProfiles.memberTypes(for: groupName),
                trackNames: members.map(\.name),
                originalGroupLevel: finite(measurement.originalLevel).map(roundTwo),
                adjustedGroupLevelAfterTrackGains: adjustedLevel.map(roundTwo),
                baseTargetRange: MixAssistantProfiles.baseGroupTargets[groupName] ?? MixAssistantProfiles.baseGroupTargets[.unknown]!,
                genreAdjustedTargetRange: profile.genreAdjustedGroupTargets[groupName] ?? targetRange,
                finalTargetRange: targetRange,
                rawGroupGainDB: roundTwo(rawGain),
                cappedGroupGainDB: roundTwo(cappedGain),
                finalGroupGainDB: roundTwo(approvedGain),
                internalBalanceStatus: balance.status,
                confidence: balance.status != "PASS" || !warnings.isEmpty ? .low : .high,
                warnings: warnings
            )
        }
    }

    func internalBalanceStatus(groupName: GroupName, members: [AnalyzedTrack], allTracks: [AnalyzedTrack]) -> (status: String, warnings: [String]) {
        var warnings: [String] = []
        let relationship = profile.relationshipPriorities
        let byType = Dictionary(grouping: members, by: \.trackType)
        let allByType = Dictionary(grouping: allTracks, by: \.trackType)
        var status = "PASS"

        func levels(_ types: [TrackType]) -> [Double] {
            types.flatMap { byType[$0] ?? [] }.compactMap(adjustedLevel)
        }

        switch groupName {
        case .drums:
            let anchors = levels([.kick, .snare])
            guard let anchor = median(anchors) else {
                return ("WARN", ["Drum bus has no kick/snare anchor."])
            }
            let checks: [([TrackType], Double, String)] = [
                ([.overhead], anchor - max(3.0, (relationship["overhead_below_drums"] ?? 6.0) - 2.0), "Overheads are too loud relative to kick/snare."),
                ([.hihat], anchor - max(6.0, (relationship["hihat_below_drums"] ?? 10.0) - 2.0), "Hi-hat is too loud relative to drum anchors."),
                ([.room], anchor - max(4.0, (relationship["room_below_drums"] ?? 8.0) - 2.0), "Room/ambience is too loud relative to close mics."),
                ([.drumParallel], anchor - 3.0, "Parallel drum compression is too loud relative to close mics."),
                ([.drumFX], anchor - 10.0, "Drum verb/FX is too loud relative to close mics."),
            ]
            for (types, ceiling, message) in checks where levels(types).contains(where: { $0 > ceiling }) {
                status = "FAIL"
                warnings.append(message)
            }
        case .backgroundVocals:
            let leadLevels = (allByType[.vocalLead] ?? []).compactMap(adjustedLevel)
            let bvLevels = levels([.vocalBV])
            if let lead = median(leadLevels), !bvLevels.isEmpty, bvLevels.max()! > lead - max(3.0, (relationship["bv_below_lead"] ?? 6.0) - 3.0) {
                status = "FAIL"
                warnings.append("Backing vocals are close to or louder than lead vocals.")
            }
        case .guitars:
            let guitarLevels = levels([.guitar, .guitarLead])
            let leadLevels = (allByType[.vocalLead] ?? []).compactMap(adjustedLevel)
            if let lead = median(leadLevels), !guitarLevels.isEmpty, mean(guitarLevels) > lead - (relationship["guitar_below_lead"] ?? 3.0) + 5.0 {
                status = "FAIL"
                warnings.append("Guitar group is much louder than lead vocals.")
            } else if !guitarLevels.isEmpty, mean(guitarLevels) > -17.0 {
                status = "WARN"
                warnings.append("Guitar group is hot; verify it supports the vocal/drums before bus gain.")
            }
        case .bass:
            let bassLevels = levels([.bass])
            let kickLevels = (allByType[.kick] ?? []).compactMap(adjustedLevel)
            if let kick = median(kickLevels), !bassLevels.isEmpty, bassLevels.max()! > kick + 4.0 {
                status = "WARN"
                warnings.append("Bass is strong relative to kick; do not boost bass bus blindly.")
            }
        default:
            break
        }

        return (status, warnings)
    }

    func computeCollisions(tracks: [AnalyzedTrack]) -> [CollisionResult] {
        let byType = Dictionary(grouping: tracks, by: \.trackType)
        var seen = Set<Set<TrackType>>()
        var results: [CollisionResult] = []

        for (typeA, typeB) in Self.competingPairs {
            guard let tracksA = byType[typeA], let tracksB = byType[typeB] else { continue }
            let key: Set<TrackType> = [typeA, typeB]
            guard !seen.contains(key) else { continue }
            seen.insert(key)

            let specA = meanSpectrum(tracksA.map { $0.metrics.spectrum })
            let specB = meanSpectrum(tracksB.map { $0.metrics.spectrum })
            let scores = SpectralBand.allCases.reduce(into: [SpectralBand: Double]()) { result, band in
                result[band] = bandEnergy(specA, band: band) * bandEnergy(specB, band: band)
            }
            let total = scores.values.reduce(0, +)
            guard total != 0 else {
                results.append(CollisionResult(typeA: typeA, typeB: typeB, severity: .none, band: nil, frequencyHz: nil, score: nil, profileScore: nil, suggestion: nil))
                continue
            }

            let bestBand = scores.max { $0.value < $1.value }!.key
            let norm = (scores[bestBand] ?? 0.0) / total
            var severityNorm = norm
            if [.sub, .low, .lowMid].contains(bestBand) {
                severityNorm *= profile.warningThresholds.lowEndCollisionModifier
            }
            let severity: CollisionSeverity
            if severityNorm <= profile.warningThresholds.collisionNone {
                severity = .none
            } else if severityNorm <= profile.warningThresholds.collisionMedium {
                severity = .low
            } else if severityNorm <= profile.warningThresholds.collisionHigh {
                severity = .medium
            } else {
                severity = .high
            }

            results.append(CollisionResult(
                typeA: typeA,
                typeB: typeB,
                severity: severity,
                band: bestBand,
                frequencyHz: roundFrequency(collisionFrequency(specA: specA, specB: specB, band: bestBand)),
                score: roundThree(norm),
                profileScore: roundThree(severityNorm),
                suggestion: suggestion(typeA: typeA, typeB: typeB, band: bestBand)
            ))
        }

        return results
    }

    private func analysisWarnings(trackType: TrackType, metrics: TrackMetrics) -> [String] {
        var warnings: [String] = []
        if trackType == .unknown {
            warnings.append("Instrument classification is unknown.")
        }
        if metrics.activeRegion?.isReliable == false {
            warnings.append("Active-region analysis may be unreliable.")
        }
        if finite(metrics.transientPeakDBFS) == nil {
            warnings.append("Invalid transient measurement.")
        }
        if let activeRMS = finite(metrics.activeRMSDBFS),
           let activeLUFS = finite(metrics.activeLUFS),
           abs(activeRMS - activeLUFS) > profile.warningThresholds.rmsLufsDeltaDB {
            warnings.append(String(format: "RMS and LUFS differ by more than %.0f dB.", profile.warningThresholds.rmsLufsDeltaDB))
        }
        if let peak = finite(metrics.peakDBFS), peak > profile.warningThresholds.hotPeakDBFS {
            warnings.append(String(format: "Peak is already above %.0f dBFS.", profile.warningThresholds.hotPeakDBFS))
        }
        return warnings
    }

    private func trackConfidence(warnings: [String], trackType: TrackType? = nil) -> ConfidenceLevel {
        let base: ConfidenceLevel
        if warnings.contains(where: { warning in
            let lower = warning.lowercased()
            return lower.contains("unknown") || lower.contains("unreliable") || lower.contains("invalid")
        }) {
            base = .low
        } else if warnings.isEmpty {
            base = .high
        } else {
            base = .medium
        }

        guard let trackType, let modifier = profile.confidenceModifiers[trackType], let index = Self.confidenceLevels.firstIndex(of: base) else {
            return base
        }
        let modifiedIndex = min(Self.confidenceLevels.count - 1, max(0, index + modifier))
        return Self.confidenceLevels[modifiedIndex]
    }

    private func medianAdjustedLevel(for tracks: [AnalyzedTrack], types: Set<TrackType>) -> Double? {
        median(tracks.filter { types.contains($0.trackType) }.compactMap(adjustedLevel))
    }

    private func adjustedLevel(_ track: AnalyzedTrack) -> Double? {
        guard let lufs = finite(track.metrics.lufs) else { return nil }
        return lufs + track.recommendation.finalGainDB
    }

    private func relationshipCappedGain(currentGain: Double, adjustedLevel: Double, maxLevel: Double, warning: String, track: inout AnalyzedTrack) -> Double {
        guard adjustedLevel > maxLevel else { return currentGain }
        track.recommendation.warnings.append(warning)
        return currentGain + maxLevel - adjustedLevel
    }

    private func bandEnergy(_ spectrum: [Double], band: SpectralBand) -> Double {
        let indices = bandIndices(for: band, spectrumCount: spectrum.count)
        guard !indices.isEmpty else { return 0.0 }
        return indices.reduce(0.0) { $0 + spectrum[$1] * spectrum[$1] }
    }

    private func collisionFrequency(specA: [Double], specB: [Double], band: SpectralBand) -> Double {
        let count = min(specA.count, specB.count)
        let indices = bandIndices(for: band, spectrumCount: count)
        guard !indices.isEmpty else {
            let range = MixAssistantProfiles.frequencyRange(for: band)
            return (range.lowerHz + range.upperHz) / 2.0
        }
        let bestIndex = indices.max { specA[$0] * specB[$0] < specA[$1] * specB[$1] } ?? indices[0]
        return frequency(forBin: bestIndex)
    }

    private func bandIndices(for band: SpectralBand, spectrumCount: Int) -> [Int] {
        let range = MixAssistantProfiles.frequencyRange(for: band)
        return (0..<spectrumCount).filter { index in
            let frequency = frequency(forBin: index)
            return frequency >= range.lowerHz && frequency <= range.upperHz
        }
    }

    private func frequency(forBin index: Int) -> Double {
        Double(index) * AudioMeasurementConstants.targetSampleRate / Double(AudioMeasurementConstants.fftSize)
    }

    private func suggestion(typeA: TrackType, typeB: TrackType, band: SpectralBand) -> String {
        let key = SuggestionKey(typeA: typeA, typeB: typeB, band: band)
        if let suggestion = Self.suggestions[key] { return suggestion }
        let reverseKey = SuggestionKey(typeA: typeB, typeB: typeA, band: band)
        if let suggestion = Self.suggestions[reverseKey] { return suggestion }
        return Self.genericSuggestions[band] ?? "Reduce one instrument at the hottest frequency."
    }

    private func meanSpectrum(_ spectra: [[Double]]) -> [Double] {
        let count = spectra.map(\.count).min() ?? 0
        guard count > 0, !spectra.isEmpty else { return [] }
        var result = Array(repeating: 0.0, count: count)
        for spectrum in spectra {
            for index in 0..<count {
                result[index] += spectrum[index]
            }
        }
        return result.map { $0 / Double(spectra.count) }
    }
}

nonisolated private func finite(_ value: Double?) -> Double? {
    guard let value, value.isFinite else { return nil }
    return value
}

nonisolated private func median(_ values: [Double]) -> Double? {
    guard !values.isEmpty else { return nil }
    let sorted = values.sorted()
    let middle = sorted.count / 2
    if sorted.count.isMultiple(of: 2) {
        return (sorted[middle - 1] + sorted[middle]) / 2.0
    }
    return sorted[middle]
}

nonisolated private func mean(_ values: [Double]) -> Double {
    values.reduce(0, +) / Double(values.count)
}

nonisolated private func roundTwo(_ value: Double) -> Double {
    (value * 100).rounded() / 100
}

nonisolated private func roundThree(_ value: Double) -> Double {
    (value * 1000).rounded() / 1000
}

nonisolated private func roundFrequency(_ hz: Double) -> Int {
    if hz < 200 {
        return Int((hz / 5).rounded() * 5)
    }
    if hz < 1000 {
        return Int((hz / 10).rounded() * 10)
    }
    return Int((hz / 100).rounded() * 100)
}

nonisolated private struct SuggestionKey: Hashable {
    var typeA: TrackType
    var typeB: TrackType
    var band: SpectralBand
}

nonisolated private extension RecommendationEngine {
    static let confidenceLevels: [ConfidenceLevel] = [.low, .medium, .high]

    static let trackRules: [(TrackType, [String])] = [
        (.kick, ["kick", "kik", "bd", "bass_drum"]),
        (.snare, ["snare", "snr", "sd"]),
        (.tom, ["tom", "flr"]),
        (.hihat, ["hihat", "hi-hat", "hh", "chh", "ohh"]),
        (.overhead, ["oh", "overhead", "cymbal"]),
        (.room, ["room", "amb", "ambience"]),
        (.drumParallel, ["drums_comp", "drum_comp", "parallel", "crush", "smash"]),
        (.drumFX, ["drums_verb", "drum_verb", "drums_fx", "drum_fx", "verb", "reverb"]),
        (.bass, ["bass", "bas", "di"]),
        (.guitarLead, ["gtr_lead", "guitar_lead", "lead_gtr", "lead_guitar"]),
        (.guitar, ["gtr", "guitar", "git"]),
        (.vocalBV, ["bv", "bgv", "backing", "harmony", "choir", "bvox"]),
        (.vocalLead, ["vox", "vocal", "lead_vox", "ld_vox", "lead-vox"]),
        (.keys, ["keys", "piano", "pno", "organ", "wurli", "rhodes", "clav"]),
        (.synth, ["synth", "pad", "syn", "arp", "lead_syn"]),
    ]

    static let competingPairs: [(TrackType, TrackType)] = [
        (.kick, .bass), (.kick, .keys), (.kick, .tom), (.snare, .vocalLead), (.snare, .guitar),
        (.tom, .bass), (.tom, .guitar), (.bass, .guitar), (.bass, .keys), (.guitar, .vocalLead),
        (.guitar, .keys), (.vocalLead, .vocalBV), (.overhead, .vocalLead), (.overhead, .guitar),
        (.hihat, .overhead), (.hihat, .vocalLead), (.keys, .vocalLead), (.synth, .vocalLead), (.synth, .guitar),
    ]

    static let suggestions: [SuggestionKey: String] = [
        SuggestionKey(typeA: .kick, typeB: .bass, band: .sub): "Choose one to own the sub. Route kick below 80 Hz, bass from 80-250 Hz. Sidechain compress bass to kick.",
        SuggestionKey(typeA: .kick, typeB: .bass, band: .low): "Sidechain bass to kick. Consider a narrow cut on bass at the hottest frequency to give kick fundamental room.",
        SuggestionKey(typeA: .kick, typeB: .bass, band: .lowMid): "High-pass kick above 100 Hz if bass carries the low end.",
        SuggestionKey(typeA: .kick, typeB: .keys, band: .low): "Left-hand piano vs kick fundamentals. High-pass piano left hand above 120 Hz.",
        SuggestionKey(typeA: .kick, typeB: .keys, band: .sub): "High-pass piano below 80 Hz - kick owns the sub.",
        SuggestionKey(typeA: .snare, typeB: .vocalLead, band: .mid): "Snare crack washing into vocal presence. High-pass snare reverb tail above 900 Hz.",
        SuggestionKey(typeA: .snare, typeB: .vocalLead, band: .upperMid): "Snare and vocal competing for presence. Narrow cut on snare at the hottest frequency.",
        SuggestionKey(typeA: .snare, typeB: .guitar, band: .upperMid): "Upper mids fighting. Cut guitar 2-3 dB at the hottest frequency to let snare crack through.",
        SuggestionKey(typeA: .snare, typeB: .guitar, band: .mid): "Mid-range fighting. A gentle dip on guitar around the hottest frequency can help.",
        SuggestionKey(typeA: .bass, typeB: .guitar, band: .lowMid): "Classic mud zone (200-400 Hz). Cut one or both here - typically a shelf or bell on guitar.",
        SuggestionKey(typeA: .bass, typeB: .guitar, band: .low): "Low-end war. High-pass guitar above 80 Hz and let bass own the low.",
        SuggestionKey(typeA: .bass, typeB: .keys, band: .lowMid): "Left-hand piano muddying the bass. Cut keys in the 200-400 Hz range.",
        SuggestionKey(typeA: .bass, typeB: .keys, band: .low): "High-pass piano below 120 Hz. Bass owns the low end.",
        SuggestionKey(typeA: .guitar, typeB: .vocalLead, band: .upperMid): "Cut guitar 2-3 dB at the hottest frequency. This is the vocal presence range - the #1 mix move.",
        SuggestionKey(typeA: .guitar, typeB: .vocalLead, band: .mid): "Low-mid guitar cut (200-500 Hz) to reduce boxiness competing with vocal body.",
        SuggestionKey(typeA: .guitar, typeB: .keys, band: .mid): "Mid-range congestion. Cut the less important instrument 2-3 dB at the hottest frequency.",
        SuggestionKey(typeA: .guitar, typeB: .keys, band: .upperMid): "Both competing for presence. Decide which leads the mix and cut the other at the hottest frequency.",
        SuggestionKey(typeA: .vocalLead, typeB: .vocalBV, band: .upperMid): "BVs eating lead presence. Low-pass BVs below 8 kHz and cut BVs around 3-5 kHz.",
        SuggestionKey(typeA: .vocalLead, typeB: .vocalBV, band: .mid): "BVs competing with lead body. Cut BVs around the hottest frequency.",
        SuggestionKey(typeA: .overhead, typeB: .vocalLead, band: .hi): "Both competing for air above 6 kHz. High-shelf cut on OHs or use a de-esser on the vocal.",
        SuggestionKey(typeA: .overhead, typeB: .vocalLead, band: .air): "Competing for air above 16 kHz. High-shelf cut on OHs is usually the move.",
        SuggestionKey(typeA: .overhead, typeB: .guitar, band: .hi): "Top-end fight. Cut OHs or guitar presence above 6 kHz.",
        SuggestionKey(typeA: .overhead, typeB: .guitar, band: .upperMid): "OHs and guitar competing in the presence range. Cut guitar at the hottest frequency.",
        SuggestionKey(typeA: .keys, typeB: .vocalLead, band: .mid): "Piano body filling vocal space. Cut keys around the vocal fundamental frequency.",
        SuggestionKey(typeA: .keys, typeB: .vocalLead, band: .upperMid): "Keys eating vocal presence. Cut keys 2-3 dB at the hottest frequency.",
        SuggestionKey(typeA: .synth, typeB: .vocalLead, band: .mid): "Pad wash vs vocal clarity. High-pass synth above 200 Hz and cut around the vocal fundamental.",
        SuggestionKey(typeA: .synth, typeB: .vocalLead, band: .upperMid): "Synth eating vocal presence. Automate a 2-3 dB cut on synth when vocal is active.",
        SuggestionKey(typeA: .synth, typeB: .guitar, band: .mid): "Electronic + organic mid war. Cut the synth in the guitar's body range (200-800 Hz).",
        SuggestionKey(typeA: .synth, typeB: .guitar, band: .upperMid): "Both competing for presence. Cut synth at the hottest frequency to let guitar cut through.",
        SuggestionKey(typeA: .kick, typeB: .tom, band: .low): "Kick and toms competing in the lows. Gate toms tightly and high-pass toms above 80 Hz to separate them from the kick.",
        SuggestionKey(typeA: .kick, typeB: .tom, band: .lowMid): "Kick low-mid and tom ring-out overlapping. Use a tight gate on toms and cut the shared frequency on whichever hits less often.",
        SuggestionKey(typeA: .tom, typeB: .bass, band: .lowMid): "Tom ring-out competing with bass in the low-mid. Gate the toms to control sustain, and cut 2-3 dB around the hottest frequency on bass.",
        SuggestionKey(typeA: .tom, typeB: .bass, band: .low): "Tom fundamentals competing with bass. High-pass toms above 60 Hz - bass owns the low end.",
        SuggestionKey(typeA: .tom, typeB: .guitar, band: .lowMid): "Tom body competing with guitar in the low-mid. Cut guitar 2-3 dB around the hottest frequency to let toms punch through on hits.",
        SuggestionKey(typeA: .tom, typeB: .guitar, band: .mid): "Tom ring-out competing with guitar body. Gate toms and cut guitar around the hottest frequency.",
        SuggestionKey(typeA: .hihat, typeB: .overhead, band: .hi): "Close hi-hat mic and overheads competing in the highs. Roll off the hi-hat close mic above 12 kHz - the overheads already capture the air.",
        SuggestionKey(typeA: .hihat, typeB: .overhead, band: .upperMid): "Hi-hat close mic and OHs fighting in the presence range. Low-pass the hi-hat mic below 8 kHz.",
        SuggestionKey(typeA: .hihat, typeB: .vocalLead, band: .hi): "Hi-hat air eating into vocal presence. High-shelf cut on the hi-hat above 8 kHz or use a de-esser on the vocal.",
        SuggestionKey(typeA: .hihat, typeB: .vocalLead, band: .upperMid): "Hi-hat close mic cutting through the vocal presence range. Cut hi-hat 2-3 dB around the hottest frequency.",
    ]

    static let genericSuggestions: [SpectralBand: String] = [
        .sub: "Cut one instrument below 80 Hz - typically leave only kick and bass in the sub.",
        .low: "One instrument should own the low end. High-pass the less important one.",
        .lowMid: "Classic mud zone. Cut one or both instruments at the hottest frequency.",
        .mid: "Mid-range competition. A surgical cut on the less important instrument at the hottest frequency.",
        .upperMid: "Presence range competition. Cut the supporting instrument 2-3 dB at the hottest frequency.",
        .hi: "High-frequency fight. A gentle high-shelf cut on the denser instrument.",
        .air: "Both competing for air. High-shelf cut on the less important instrument above 16 kHz.",
    ]
}
