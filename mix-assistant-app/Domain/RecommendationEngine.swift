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

    func detectTrackTypes(fileNames: [String]) -> [TrackType] {
        Self.detectTrackTypes(fileNames: fileNames)
    }

    static func detectTrackType(fileName: String) -> TrackType {
        let stem = normalizedClassificationStem(URL(fileURLWithPath: fileName).deletingPathExtension().lastPathComponent)
        let tokenizedStem = "_\(stem)_"
        let stemTokens = stem.split(separator: "_").map(String.init)

        if rackTomAmbiguityKind(fileName) == .ambiguous {
            return .tomHi
        }

        for (trackType, keywords) in trackRules {
            if keywords.contains(where: { keyword in
                let normalizedKeyword = normalizedClassificationStem(keyword)
                return tokenizedStem.contains("_\(normalizedKeyword)_")
                    || stemTokens.contains { tokenMatches(token: $0, keyword: normalizedKeyword) }
            }) {
                return trackType
            }
        }
        return .unknown
    }

    static func detectTrackTypes(fileNames: [String]) -> [TrackType] {
        var detectedTypes = fileNames.map(detectTrackType)
        let ambiguousRackTomIndices = fileNames.indices.filter { rackTomAmbiguityKind(fileNames[$0]) == .ambiguous }

        guard !ambiguousRackTomIndices.isEmpty else { return detectedTypes }

        if ambiguousRackTomIndices.count == 1 {
            detectedTypes[ambiguousRackTomIndices[0]] = .tomHi
        } else {
            detectedTypes[ambiguousRackTomIndices[0]] = .tomHi
            detectedTypes[ambiguousRackTomIndices[1]] = .tomMid
            for index in ambiguousRackTomIndices.dropFirst(2) {
                detectedTypes[index] = .tom
            }
        }

        return detectedTypes
    }

    func analyzeTrack(name: String, source: SourceMetadata, metrics: TrackMetrics, overrideType: TrackType? = nil) -> AnalyzedTrack {
        let trackType = overrideType ?? detectTrackType(fileName: name)
        let warnings = analysisWarnings(name: name, trackType: trackType, metrics: metrics)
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
        let primaryMelodyAnchor = leadAnchor ?? medianAdjustedLevel(for: tracks, types: [.guitarLead, .guitarLeadMic, .guitarLeadIR])
        let drumAnchor = medianAdjustedLevel(for: tracks, types: [.kick, .kickIn, .kickOut, .snare, .snareTop])
        let kickAnchor = medianAdjustedLevel(for: tracks, types: [.kick, .kickIn, .kickOut])
        let snareAnchor = medianAdjustedLevel(for: tracks, types: [.snare, .snareTop])
        let snareTopAnchor = medianAdjustedLevel(for: tracks, types: [.snareTop, .snare])
        let tomAnchor = medianAdjustedLevel(for: tracks, types: [.tom, .tomHi, .tomMid, .tomFloor])
        let audibleGuitarAnchor = medianAdjustedLevel(for: tracks, types: [.guitar, .guitarMic, .guitarIR])
        let audibleLeadGuitarAnchor = medianAdjustedLevel(for: tracks, types: [.guitarLead, .guitarLeadMic, .guitarLeadIR])
        let relationship = profile.relationshipPriorities
        let types = Set(tracks.map(\.trackType))
        let hasLeadVocal = types.contains(.vocalLead)
        let hasKick = !types.isDisjoint(with: [.kick, .kickIn, .kickOut, .kickSub])
        let hasBass = !types.isDisjoint(with: [.bass, .bassDI, .bassAmp, .bassSynth])
        let hasOverheads = types.contains(.overhead)
        let hasBassDIAndAmp = types.contains(.bassDI) && types.contains(.bassAmp)
        let hasGuitarDI = !types.isDisjoint(with: [.guitarDI, .guitarLeadDI])
        let hasGuitarMicOrIR = !types.isDisjoint(with: [.guitarMic, .guitarIR, .guitarLeadMic, .guitarLeadIR])
        let hasGuitarMicAndIR = !types.isDisjoint(with: [.guitarMic, .guitarLeadMic]) && !types.isDisjoint(with: [.guitarIR, .guitarLeadIR])
        let hasLiveStrings = !types.isDisjoint(with: [.violin, .viola, .cello, .stringSection, .stringEnsemble])

        return tracks.map { track in
            var finalized = track
            guard let lufs = finite(track.metrics.lufs) else {
                finalized.recommendation.warnings.append("LUFS unavailable; recommendation held at 0 dB.")
                finalized.recommendation.finalGainDB = 0.0
                finalized.recommendation.confidence = trackConfidence(warnings: finalized.recommendation.warnings, trackType: track.trackType)
                return finalized
            }

            var finalGain = track.recommendation.finalGainDB

            func applyRelationshipCap(maxLevel: Double, warning: String, track: inout AnalyzedTrack) {
                let adjusted = lufs + finalGain
                guard adjusted > maxLevel else { return }
                appendWarning(warning, to: &track)
                finalGain += maxLevel - adjusted
            }

            func adjustedBeforeRelationshipCaps(_ track: AnalyzedTrack) -> Double? {
                guard let trackLUFS = finite(track.metrics.lufs) else { return nil }
                return trackLUFS + track.recommendation.finalGainDB
            }

            func addContextWarning(_ warning: String) {
                appendWarning(warning, to: &finalized)
            }

            switch track.trackType {
            case .vocalBV where leadAnchor != nil:
                applyRelationshipCap(
                    maxLevel: leadAnchor! - (relationship["bv_below_lead"] ?? 6.0),
                    warning: "Backing vocal kept below lead vocal.",
                    track: &finalized
                )
            case .overhead where drumAnchor != nil, .room where drumAnchor != nil:
                let key = track.trackType == .overhead ? "overhead_below_drums" : "room_below_drums"
                applyRelationshipCap(
                    maxLevel: drumAnchor! - (relationship[key] ?? 6.0),
                    warning: "Drum ambience kept below kick/snare anchors.",
                    track: &finalized
                )
            case .hihat where drumAnchor != nil:
                applyRelationshipCap(
                    maxLevel: drumAnchor! - (relationship["hihat_below_drums"] ?? 10.0),
                    warning: "Hi-hat kept below drum anchors.",
                    track: &finalized
                )
            case .ride where drumAnchor != nil, .crash where drumAnchor != nil, .china where drumAnchor != nil:
                if track.role != .featured {
                    applyRelationshipCap(
                        maxLevel: drumAnchor! - (relationship["sparse_accent_below_drums"] ?? 12.0),
                        warning: "Sparse cymbal accent kept below drum anchors.",
                        track: &finalized
                    )
                }
            case .guitar where leadAnchor != nil, .guitarMic where leadAnchor != nil, .guitarIR where leadAnchor != nil:
                applyRelationshipCap(
                    maxLevel: leadAnchor! - (relationship["guitar_below_lead"] ?? 3.0),
                    warning: "Guitar kept below lead vocal context.",
                    track: &finalized
                )
            case .guitarLead where leadAnchor != nil, .guitarLeadMic where leadAnchor != nil, .guitarLeadIR where leadAnchor != nil:
                applyRelationshipCap(
                    maxLevel: leadAnchor! - (relationship["lead_guitar_below_lead"] ?? 1.0),
                    warning: "Guitar kept below lead vocal context.",
                    track: &finalized
                )
            default:
                break
            }

            switch track.trackType {
            case .snareBottom where snareTopAnchor != nil:
                applyRelationshipCap(
                    maxLevel: snareTopAnchor! - (relationship["snare_bottom_below_top"] ?? 8.0),
                    warning: "Snare bottom kept below snare top.",
                    track: &finalized
                )
            case .kickSample where kickAnchor != nil:
                applyRelationshipCap(
                    maxLevel: kickAnchor! - (relationship["sample_below_primary"] ?? 4.0),
                    warning: "Kick sample kept below acoustic kick source.",
                    track: &finalized
                )
            case .kickSub where kickAnchor != nil:
                applyRelationshipCap(
                    maxLevel: kickAnchor! - (relationship["kick_sub_below_primary"] ?? 6.0),
                    warning: "Kick sub kept below primary kick source.",
                    track: &finalized
                )
            case .snareSample where snareAnchor != nil:
                applyRelationshipCap(
                    maxLevel: snareAnchor! - (relationship["sample_below_primary"] ?? 4.0),
                    warning: "Snare sample kept below acoustic snare source.",
                    track: &finalized
                )
            case .tomSample where tomAnchor != nil:
                applyRelationshipCap(
                    maxLevel: tomAnchor! - (relationship["sample_below_primary"] ?? 4.0),
                    warning: "Tom sample kept below acoustic tom source.",
                    track: &finalized
                )
            case .guitarDI where audibleGuitarAnchor != nil:
                applyRelationshipCap(
                    maxLevel: audibleGuitarAnchor! - (relationship["guitar_di_below_audible_source"] ?? 12.0),
                    warning: "Guitar DI kept below audible mic/IR source.",
                    track: &finalized
                )
            case .guitarLeadDI where audibleLeadGuitarAnchor != nil:
                applyRelationshipCap(
                    maxLevel: audibleLeadGuitarAnchor! - (relationship["guitar_di_below_audible_source"] ?? 12.0),
                    warning: "Lead guitar DI kept below audible mic/IR source.",
                    track: &finalized
                )
            default:
                break
            }

            if let primaryMelodyAnchor, [.violin, .viola, .cello, .horn, .trumpet, .trombone, .tuba, .flute, .clarinet, .oboe, .bassoon].contains(track.trackType), track.role != .featured {
                applyRelationshipCap(
                    maxLevel: primaryMelodyAnchor - (relationship["counter_melody_below_lead"] ?? 3.0),
                    warning: "Counter-melody kept below primary melody.",
                    track: &finalized
                )
            }

            if let leadAnchor, [.stringSection, .stringEnsemble, .stringSample, .brassSection, .woodwindSection, .orchestralBass].contains(track.trackType), track.role != .featured {
                applyRelationshipCap(
                    maxLevel: leadAnchor - (relationship["orchestral_support_below_lead"] ?? 5.0),
                    warning: "Orchestral support kept below lead vocal context.",
                    track: &finalized
                )
            }

            switch track.trackType {
            case .snareBottom where types.contains(.snareTop) || types.contains(.snare):
                addContextWarning("Snare bottom should support snare top, not replace it.")
                if let snareTopAnchor, let bottomLevel = adjustedBeforeRelationshipCaps(track), bottomLevel > snareTopAnchor {
                    addContextWarning("Snare bottom is louder than snare top; check phase/polarity and balance.")
                }
            case .kickSample where kickAnchor != nil:
                if let kickAnchor, let sampleLevel = adjustedBeforeRelationshipCaps(track), sampleLevel > kickAnchor {
                    addContextWarning("Kick sample is louder than the acoustic kick source.")
                }
                addContextWarning("Sample reinforcement may dominate the original drum source.")
            case .kickSub:
                addContextWarning("Kick sub may over-emphasize low end.")
                if hasBass {
                    addContextWarning("Kick sub may conflict with bass guitar or bass synth.")
                }
                if let kickAnchor, let subLevel = adjustedBeforeRelationshipCaps(track), subLevel > kickAnchor {
                    addContextWarning("Kick sub is louder than the primary kick source.")
                }
            case .snareSample where snareAnchor != nil:
                if let snareAnchor, let sampleLevel = adjustedBeforeRelationshipCaps(track), sampleLevel > snareAnchor {
                    addContextWarning("Snare sample is louder than the acoustic snare source.")
                }
                addContextWarning("Sample reinforcement may dominate the original drum source.")
            case .tomSample where tomAnchor != nil:
                if let tomAnchor, let sampleLevel = adjustedBeforeRelationshipCaps(track), sampleLevel > tomAnchor {
                    addContextWarning("Tom sample is louder than the acoustic tom source.")
                }
                addContextWarning("Sample reinforcement may dominate the original drum source.")
            case .hihat where hasOverheads || drumAnchor != nil,
                 .ride where hasOverheads || drumAnchor != nil,
                 .crash where hasOverheads || drumAnchor != nil,
                 .china where hasOverheads || drumAnchor != nil:
                if let drumAnchor, let cymbalLevel = adjustedBeforeRelationshipCaps(track), cymbalLevel > drumAnchor - 3.0 {
                    addContextWarning("Close cymbal mic may be too loud relative to overheads/kick/snare.")
                }
            case .bassDI where hasBassDIAndAmp,
                 .bassAmp where hasBassDIAndAmp:
                addContextWarning("Bass DI and bass amp both detected; evaluate combined bass balance.")
            case .bassSynth where hasKick || hasBass:
                addContextWarning("Bass synth may conflict with kick/sub low end.")
            case .tomFloor where hasBass || hasKick:
                if hasBass {
                    addContextWarning("Floor tom may conflict with bass guitar.")
                }
                if hasKick {
                    addContextWarning("Floor tom may conflict with kick low end.")
                }
            case .guitarDI, .guitarLeadDI:
                if hasGuitarMicOrIR {
                    addContextWarning("Guitar DI and guitar mic/IR both detected; avoid double-counting.")
                }
            case .guitarMic, .guitarIR, .guitarLeadMic, .guitarLeadIR:
                if hasGuitarDI {
                    addContextWarning("Guitar DI and guitar mic/IR both detected; avoid double-counting.")
                }
                if hasGuitarMicAndIR {
                    addContextWarning("Guitar IR and guitar mic may represent alternate tones; check overlap/duplicates.")
                }
            case .guitarLead where hasLeadVocal,
                 .guitarLeadSample where hasLeadVocal:
                addContextWarning("Lead guitar may mask lead vocal if both are active.")
            case .violin where hasLeadVocal,
                 .viola where hasLeadVocal,
                 .stringSection where hasLeadVocal,
                 .stringEnsemble where hasLeadVocal,
                 .horn where hasLeadVocal,
                 .brassSection where hasLeadVocal:
                addContextWarning("Upper strings/brass may mask lead vocal if too forward.")
            case .cello where hasBass || hasKick,
                 .orchestralBass where hasBass || hasKick:
                addContextWarning("Low strings may conflict with bass/kick.")
            case .stringSample where hasLiveStrings:
                addContextWarning("String sample may dominate live strings if over-boosted.")
            case .trumpet where hasLeadVocal:
                addContextWarning("Trumpets may mask lead vocal.")
            case .tuba where hasBass || hasKick:
                addContextWarning("Tuba may conflict with bass guitar or kick.")
            case .flute where hasLeadVocal,
                 .clarinet where hasLeadVocal,
                 .oboe where hasLeadVocal,
                 .woodwindSection where hasLeadVocal:
                addContextWarning("Woodwind may mask lead vocal if too forward.")
            case .bassoon where hasBass || hasKick:
                addContextWarning("Bassoon may conflict with low-mid instruments.")
            case .piano where hasBass || hasKick:
                addContextWarning("Piano low end may conflict with bass/kick.")
            case .piano where hasLeadVocal:
                addContextWarning("Bright piano may mask lead vocal.")
            case .timpani where hasKick || hasBass:
                addContextWarning("Timpani may conflict with kick/bass low end.")
            default:
                break
            }

            if track.trackType == .piano, hasLeadVocal {
                addContextWarning("Bright piano may mask lead vocal.")
            }
            if [.guitarLeadMic, .guitarLeadIR].contains(track.trackType), hasLeadVocal {
                addContextWarning("Lead guitar may mask lead vocal if both are active.")
            }
            if track.trackType == .trumpet, hasLeadVocal {
                addContextWarning("Upper strings/brass may mask lead vocal if too forward.")
                addContextWarning("Trumpets may mask lead vocal.")
            }
            if track.trackType == .bassoon, hasLeadVocal {
                addContextWarning("Woodwind may mask lead vocal if too forward.")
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
            let anchors = levels([.kick, .kickIn, .kickOut, .snare, .snareTop])
            guard let anchor = median(anchors) else {
                return ("WARN", ["Drum bus has no kick/snare anchor."])
            }
            let checks: [([TrackType], Double, String)] = [
                ([.overhead], anchor - max(3.0, (relationship["overhead_below_drums"] ?? 6.0) - 2.0), "Overheads are too loud relative to kick/snare."),
                ([.hihat], anchor - max(6.0, (relationship["hihat_below_drums"] ?? 10.0) - 2.0), "Hi-hat is too loud relative to drum anchors."),
                ([.ride, .crash, .china], anchor - 8.0, "Sparse cymbal accents are too loud relative to drum anchors."),
                ([.room], anchor - max(4.0, (relationship["room_below_drums"] ?? 8.0) - 2.0), "Room/ambience is too loud relative to close mics."),
                ([.drumParallel], anchor - 3.0, "Parallel drum compression is too loud relative to close mics."),
                ([.drumFX], anchor - 10.0, "Drum verb/FX is too loud relative to close mics."),
                ([.kickSample, .kickSub, .snareBottom, .snareSample, .tomSample], anchor - 3.0, "Drum support or reinforcement layers are too loud relative to acoustic anchors."),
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
            let guitarLevels = levels([.guitar, .guitarMic, .guitarIR, .guitarLead, .guitarLeadMic, .guitarLeadIR])
            let leadLevels = (allByType[.vocalLead] ?? []).compactMap(adjustedLevel)
            if let lead = median(leadLevels), !guitarLevels.isEmpty, mean(guitarLevels) > lead - (relationship["guitar_below_lead"] ?? 3.0) + 5.0 {
                status = "FAIL"
                warnings.append("Guitar group is much louder than lead vocals.")
            } else if !guitarLevels.isEmpty, mean(guitarLevels) > -17.0 {
                status = "WARN"
                warnings.append("Guitar group is hot; verify it supports the vocal/drums before bus gain.")
            }
        case .bass:
            let bassLevels = levels([.bass, .bassDI, .bassAmp, .bassSynth])
            let kickLevels = [.kick, .kickIn, .kickOut].flatMap { allByType[$0] ?? [] }.compactMap(adjustedLevel)
            if let kick = median(kickLevels), !bassLevels.isEmpty, bassLevels.max()! > kick + 4.0 {
                status = "WARN"
                warnings.append("Bass is strong relative to kick; do not boost bass bus blindly.")
            }
        case .strings, .brass, .woodwinds:
            let leadLevels = (allByType[.vocalLead] ?? []).compactMap(adjustedLevel)
            let supportLevels = members.compactMap(adjustedLevel)
            if let lead = median(leadLevels), !supportLevels.isEmpty, supportLevels.max()! > lead - 2.0 {
                status = "WARN"
                warnings.append("\(groupName.rawValue) are close to the lead vocal; verify the arrangement before bus gain.")
            }
        case .orchestralPercussion:
            let kickLevels = [.kick, .kickIn, .kickOut].flatMap { allByType[$0] ?? [] }.compactMap(adjustedLevel)
            let percLevels = members.compactMap(adjustedLevel)
            if let kick = median(kickLevels), !percLevels.isEmpty, percLevels.max()! > kick + 2.0 {
                status = "WARN"
                warnings.append("Orchestral percussion is strong relative to kick; do not boost the bus blindly.")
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

    private func analysisWarnings(name: String, trackType: TrackType, metrics: TrackMetrics) -> [String] {
        var warnings: [String] = []
        if trackType == .unknown {
            warnings.append("Instrument classification is unknown.")
        }
        if trackType == .bass, Self.hasAmbiguousBassClassification(name) {
            warnings.append("Ambiguous bass classification; verify bass guitar vs orchestral bass.")
        }
        warnings.append(contentsOf: Self.typeWarnings[trackType] ?? [])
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

    private func appendWarning(_ warning: String, to track: inout AnalyzedTrack) {
        guard !track.recommendation.warnings.contains(warning) else { return }
        track.recommendation.warnings.append(warning)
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

nonisolated private func normalizedClassificationStem(_ value: String) -> String {
    var scalars: [UnicodeScalar] = []
    var previousWasLowercaseOrDigit = false

    for scalar in value.unicodeScalars {
        let isUppercase = scalar.value >= 65 && scalar.value <= 90
        let isLowercase = scalar.value >= 97 && scalar.value <= 122
        let isDigit = scalar.value >= 48 && scalar.value <= 57

        if isUppercase, previousWasLowercaseOrDigit, scalars.last != "_" {
            scalars.append("_")
        }

        if isUppercase {
            scalars.append(UnicodeScalar(scalar.value + 32)!)
        } else if isLowercase || isDigit {
            scalars.append(scalar)
        } else if scalars.last != "_" {
            scalars.append("_")
        }

        previousWasLowercaseOrDigit = isLowercase || isDigit
    }

    let normalized = String(String.UnicodeScalarView(scalars))
        .split(separator: "_")
        .joined(separator: "_")
    return normalized
}

nonisolated private func tokenMatches(token: String, keyword: String) -> Bool {
    guard keyword.count >= 3, token.hasPrefix(keyword) else { return false }
    let suffix = token.dropFirst(keyword.count)
    return !suffix.isEmpty && suffix.allSatisfy { $0.isNumber }
}

nonisolated private enum RackTomAmbiguityKind {
    case none
    case ambiguous
}

nonisolated private func rackTomAmbiguityKind(_ fileName: String) -> RackTomAmbiguityKind {
    let stem = normalizedClassificationStem(URL(fileURLWithPath: fileName).deletingPathExtension().lastPathComponent)
    let tokenizedStem = "_\(stem)_"
    let tokens = stem.split(separator: "_").map(String.init)

    let containsRack = tokens.contains("rack") || tokens.contains(where: { $0.hasPrefix("racktom") })
    let containsTom = tokens.contains("tom") || tokens.contains(where: { $0.hasPrefix("racktom") })
    let hasOrdinal = tokens.contains("1") || tokens.contains("2") || stem.hasSuffix("1") || stem.hasSuffix("2")
    let hasPosition = tokens.contains("hi") || tokens.contains("high") || tokens.contains("mid") || tokens.contains("middle") || tokens.contains("med")

    if tokenizedStem.contains("_rack_tom_"), !hasOrdinal, !hasPosition {
        return .ambiguous
    }
    if containsRack, containsTom, !hasOrdinal, !hasPosition {
        return .ambiguous
    }
    return .none
}

nonisolated private struct SuggestionKey: Hashable {
    var typeA: TrackType
    var typeB: TrackType
    var band: SpectralBand
}

nonisolated private extension RecommendationEngine {
    static let confidenceLevels: [ConfidenceLevel] = [.low, .medium, .high]

    static let typeWarnings: [TrackType: [String]] = [
        .ride: ["Ride is rhythmically important but should not dominate the drum image."],
        .crash: ["Sparse cymbal accent detected; avoiding aggressive normalization."],
        .china: [
            "Sparse cymbal accent detected; avoiding aggressive normalization.",
            "China cymbal can become harsh quickly; recommendation is conservative.",
        ],
        .kickSub: [
            "Kick sub should support low-end weight without dominating kick attack.",
        ],
        .tomHi: [
            "High tom provides attack and articulation; keep it slightly brighter than lower toms.",
        ],
        .tomMid: [
            "Mid tom carries the center body of tom fills.",
        ],
        .tomFloor: [
            "Floor tom provides low-end support and can build up quickly.",
        ],
        .guitarDI: ["Guitar DI detected; may be a reamp source and not intended for mix balance."],
        .guitarLeadDI: ["Guitar DI detected; may be a reamp source and not intended for mix balance."],
        .brassSection: ["Brass can dominate quickly; recommendation is conservative."],
        .trumpet: ["Brass can dominate quickly; recommendation is conservative."],
        .trombone: ["Brass can dominate quickly; recommendation is conservative."],
        .tuba: ["Brass can dominate quickly; recommendation is conservative."],
        .flute: ["Flute can become piercing."],
        .harp: ["Harp boost should be conservative unless featured."],
        .orchestralPercussion: ["Sparse orchestral accent detected; avoiding aggressive normalization."],
        .malletPercussion: [
            "Sparse orchestral accent detected; avoiding aggressive normalization.",
            "Mallet percussion may become too forward if normalized aggressively.",
        ],
    ]

    static let trackRules: [(TrackType, [String])] = [
        (.kickSample, ["kick_sample", "kick_samp", "kick_trigger", "kick_trig", "kick_repl", "kick_replacement"]),
        (.kickSub, ["kick_sub", "subkick", "sub_kick", "kick_low", "kick_lf", "kick_low_freq", "kick_low_frequency", "yamaha_skrm100", "skrm100", "sub_mic", "kick_sub_mic"]),
        (.kickIn, ["kick_in", "kick_inside", "kick_inn", "kick_inner", "kik_in", "bd_in"]),
        (.kickOut, ["kick_out", "kick_outside", "kick_outer", "kik_out", "bd_out"]),
        (.kick, ["kick", "kik", "bd", "bass_drum"]),
        (.snareSample, ["snare_sample", "snare_samp", "snare_trigger", "snare_trig", "snare_repl", "snare_replacement"]),
        (.snareTop, ["snare_top", "snare_up", "snare_upper", "snare_over", "snr_top", "snr_up", "sd_top", "sd_up", "sn_top", "sn_up"]),
        (.snareBottom, ["snare_bottom", "snare_down", "snare_lower", "snare_under", "snare_bot", "snr_bottom", "snr_down", "snr_bot", "sd_bottom", "sd_down", "sd_bot", "sn_bottom", "sn_down"]),
        (.snare, ["snare", "snr", "sd"]),
        (.tomSample, ["tom_sample", "tom_samp", "tom_trigger", "tom_trig", "tom_repl", "tom_replacement"]),
        (.tomFloor, ["floor_tom", "tom_floor", "floortom", "floor", "floor_1", "floor_tom_1", "floortom1", "floortom_1", "flr", "ft", "ftom", "tom_low", "low_tom", "floor_low"]),
        (.tomHi, ["hi_tom", "high_tom", "tom_hi", "tom_high", "rack_tom_1", "racktom1", "racktom_1", "rack_1", "tom_1", "tom1", "rack_high", "rack_tom_hi", "rack_hi"]),
        (.tomMid, ["mid_tom", "middle_tom", "med_tom", "tom_mid", "rack_tom_2", "racktom2", "racktom_2", "rack_2", "tom_2", "tom2", "rack_mid"]),
        (.tom, ["tom", "flr"]),
        (.hihat, ["hihat", "hi-hat", "hh", "chh", "ohh"]),
        (.ride, ["ride", "rd"]),
        (.crash, ["crash", "cr"]),
        (.china, ["china", "chn"]),
        (.overhead, ["oh", "overhead", "overheads", "cymbal", "cymbals"]),
        (.room, ["room", "rooms", "drums_room", "drum_room", "amb", "ambience"]),
        (.drumParallel, ["drums_comp", "drum_comp", "parallel", "crush", "smash"]),
        (.drumFX, ["drums_verb", "drum_verb", "drums_fx", "drum_fx", "verb", "reverb"]),
        (.bassSynth, ["bass_synth", "synth_bass", "sub_bass", "808_bass", "bass_sub"]),
        (.orchestralBass, ["orchestral_bass", "double_bass", "upright_bass", "contrabass", "basses", "string_bass"]),
        (.bassDI, ["bass_di", "bass_direct", "bass_d_i", "bdi"]),
        (.bassAmp, ["bass_amp", "bass_cab", "bass_mic", "bass_miked", "bass_amplifier"]),
        (.bass, ["bass", "bas", "di"]),
        (.guitarLeadSample, ["lead_guitar_sample", "lead_gtr_sample", "guitar_lead_sample", "gtr_lead_sample", "lead_guitar_samp", "lead_gtr_samp"]),
        (.guitarLeadIR, ["lead_guitar_ir", "lead_gtr_ir", "guitar_lead_ir", "gtr_lead_ir"]),
        (.guitarLeadDI, ["lead_guitar_di", "lead_gtr_di", "guitar_lead_di", "gtr_lead_di", "lead_guitar_direct", "lead_gtr_direct"]),
        (.guitarLeadMic, ["lead_guitar_mic", "lead_gtr_mic", "guitar_lead_mic", "gtr_lead_mic", "lead_guitar_amp", "lead_gtr_amp"]),
        (.guitarLead, ["gtr_lead", "guitar_lead", "lead_gtr", "lead_guitar"]),
        (.guitarSample, ["guitar_sample", "gtr_sample", "guitar_samp", "gtr_samp"]),
        (.guitarIR, ["guitar_ir", "gtr_ir"]),
        (.guitarDI, ["guitar_di", "gtr_di", "guitar_direct", "gtr_direct"]),
        (.guitarMic, ["guitar_mic", "gtr_mic", "guitar_amp", "gtr_amp"]),
        (.guitar, ["gtr", "guitar", "git", "elec_gtr", "elec_guitar", "electric_gtr", "electric_guitar"]),
        (.vocalBV, ["bv", "bgv", "backing", "backing_vox", "backing_vocal", "harmony", "choir", "bvox"]),
        (.vocalLead, ["vox", "vocal", "lead_vox", "lead_vocal", "ld_vox", "ld_vocal", "lead-vox"]),
        (.stringSection, ["string_section", "strings_section", "string_sec", "strings_sec"]),
        (.stringSample, ["string_sample", "strings_sample", "string_samp", "strings_samp"]),
        (.stringEnsemble, ["string_ensemble", "strings_ensemble", "str_ens"]),
        (.violin, ["violin", "violins", "vln"]),
        (.viola, ["viola", "violas", "vla"]),
        (.cello, ["cello", "cellos", "vlc"]),
        (.brassSection, ["brass_section", "brass_sec", "brass_ensemble", "brass"]),
        (.horn, ["horn", "french_horn", "fr_horn"]),
        (.trumpet, ["trumpet", "trumpets", "tpt", "trp"]),
        (.trombone, ["trombone", "trombones", "tbn", "trb"]),
        (.tuba, ["tuba", "tubas"]),
        (.woodwindSection, ["woodwind_section", "woodwinds_section", "woodwind_sec", "woodwinds", "winds"]),
        (.flute, ["flute", "flutes", "flt"]),
        (.clarinet, ["clarinet", "clarinets", "cl", "clari"]),
        (.oboe, ["oboe", "oboes"]),
        (.bassoon, ["bassoon", "bassoons", "bsn"]),
        (.piano, ["piano", "grand_piano", "upright_piano", "pno"]),
        (.harp, ["harp"]),
        (.timpani, ["timpani", "timp", "kettle_drum"]),
        (.malletPercussion, ["mallet_percussion", "mallets", "marimba", "vibraphone", "vibes", "xylophone", "glockenspiel"]),
        (.orchestralPercussion, ["orchestral_percussion", "orch_perc", "concert_percussion"]),
        (.keys, ["keys", "organ", "wurli", "rhodes", "clav"]),
        (.synth, ["synth", "pad", "syn", "arp", "lead_syn"]),
    ]

    static let competingPairs: [(TrackType, TrackType)] = [
        (.kick, .bass), (.kick, .keys), (.kick, .tom), (.kickSub, .bass), (.kickSub, .bassSynth), (.snare, .vocalLead), (.snare, .guitar),
        (.tom, .bass), (.tomFloor, .bass), (.tomFloor, .kick), (.tom, .guitar), (.bass, .guitar), (.bass, .keys), (.guitar, .vocalLead),
        (.guitar, .keys), (.vocalLead, .vocalBV), (.overhead, .vocalLead), (.overhead, .guitar),
        (.hihat, .overhead), (.hihat, .vocalLead), (.keys, .vocalLead), (.synth, .vocalLead), (.synth, .guitar),
        (.kick, .bassDI), (.kick, .bassAmp), (.kick, .bassSynth), (.kick, .orchestralBass), (.kick, .timpani),
        (.bass, .bassSynth), (.bassSynth, .orchestralBass), (.bassSynth, .timpani), (.bassSynth, .orchestralPercussion),
        (.guitarMic, .vocalLead), (.guitarIR, .vocalLead), (.guitarLead, .vocalLead), (.guitarLeadMic, .vocalLead),
        (.stringSection, .vocalLead), (.brassSection, .vocalLead), (.woodwindSection, .vocalLead),
        (.orchestralBass, .cello), (.orchestralBass, .bassoon), (.tuba, .bassoon),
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

    static func hasAmbiguousBassClassification(_ fileName: String) -> Bool {
        let stem = normalizedClassificationStem(URL(fileURLWithPath: fileName).deletingPathExtension().lastPathComponent)
        let tokens = Set(stem.split(separator: "_").map(String.init))
        return tokens.contains("bass") && tokens.isDisjoint(with: ["di", "direct", "amp", "cab", "mic", "miked", "synth", "sub", "808"])
    }
}
