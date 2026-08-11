import Foundation

nonisolated struct WarningThresholds: Codable, Equatable, Hashable {
    var rmsLufsDeltaDB: Double
    var largeBoostDB: Double
    var hotPeakDBFS: Double
    var collisionNone: Double
    var collisionMedium: Double
    var collisionHigh: Double
    var lowEndCollisionModifier: Double
}

nonisolated struct MixProfile: Codable, Equatable, Hashable {
    var genre: Genre
    var mixIntent: MixIntent
    var description: String
    var targetOffsets: [TrackType: Double]
    var groupTargetOffsets: [GroupName: Double]
    var instrumentTargets: [TrackType: TargetRange]
    var genreAdjustedTargets: [TrackType: TargetRange]
    var groupTargets: [GroupName: TargetRange]
    var genreAdjustedGroupTargets: [GroupName: TargetRange]
    var relationshipPriorities: [String: Double]
    var maxBoostLimits: [String: Double]
    var warningThresholds: WarningThresholds
    var confidenceModifiers: [TrackType: Int]

    var name: String {
        mixIntent == .neutral ? genre.rawValue : "\(genre.rawValue) / \(mixIntent.rawValue)"
    }
}

nonisolated struct ProfileOffsetSet {
    var description: String = ""
    var targetOffsets: [TrackType: Double] = [:]
    var groupTargetOffsets: [GroupName: Double] = [:]
    var relationshipPriorities: [String: Double] = [:]
    var maxBoostLimits: [String: Double] = [:]
    var warningThresholds: [String: Double] = [:]
    var confidenceModifiers: [TrackType: Int] = [:]
}

nonisolated enum MixAssistantProfiles {
    static let baseInstrumentTargets: [TrackType: TargetRange] = [
        .kick: TargetRange(lower: -34.0, upper: -28.0),
        .kickIn: TargetRange(lower: -34.0, upper: -28.0),
        .kickOut: TargetRange(lower: -34.0, upper: -28.0),
        .kickSample: TargetRange(lower: -40.0, upper: -34.0),
        .kickSub: TargetRange(lower: -38.0, upper: -32.0),
        .snare: TargetRange(lower: -30.0, upper: -24.0),
        .snareTop: TargetRange(lower: -30.0, upper: -24.0),
        .snareBottom: TargetRange(lower: -38.0, upper: -32.0),
        .snareSample: TargetRange(lower: -36.0, upper: -30.0),
        .tom: TargetRange(lower: -32.0, upper: -26.0),
        .tomHi: TargetRange(lower: -32.0, upper: -26.0),
        .tomMid: TargetRange(lower: -32.0, upper: -26.0),
        .tomFloor: TargetRange(lower: -32.0, upper: -26.0),
        .tomSample: TargetRange(lower: -38.0, upper: -32.0),
        .hihat: TargetRange(lower: -42.0, upper: -36.0),
        .overhead: TargetRange(lower: -38.0, upper: -32.0),
        .ride: TargetRange(lower: -42.0, upper: -36.0),
        .crash: TargetRange(lower: -42.0, upper: -36.0),
        .china: TargetRange(lower: -42.0, upper: -36.0),
        .room: TargetRange(lower: -42.0, upper: -34.0),
        .drumParallel: TargetRange(lower: -36.0, upper: -30.0),
        .drumFX: TargetRange(lower: -46.0, upper: -38.0),
        .bass: TargetRange(lower: -24.0, upper: -20.0),
        .bassDI: TargetRange(lower: -24.0, upper: -20.0),
        .bassAmp: TargetRange(lower: -24.0, upper: -20.0),
        .bassSynth: TargetRange(lower: -24.0, upper: -20.0),
        .orchestralBass: TargetRange(lower: -30.0, upper: -24.0),
        .guitar: TargetRange(lower: -26.0, upper: -22.0),
        .guitarMic: TargetRange(lower: -26.0, upper: -22.0),
        .guitarIR: TargetRange(lower: -26.0, upper: -22.0),
        .guitarDI: TargetRange(lower: -38.0, upper: -32.0),
        .guitarSample: TargetRange(lower: -32.0, upper: -26.0),
        .guitarLead: TargetRange(lower: -24.0, upper: -20.0),
        .guitarLeadMic: TargetRange(lower: -24.0, upper: -20.0),
        .guitarLeadIR: TargetRange(lower: -24.0, upper: -20.0),
        .guitarLeadDI: TargetRange(lower: -36.0, upper: -30.0),
        .guitarLeadSample: TargetRange(lower: -30.0, upper: -24.0),
        .vocalLead: TargetRange(lower: -22.0, upper: -18.0),
        .vocalBV: TargetRange(lower: -30.0, upper: -24.0),
        .keys: TargetRange(lower: -26.0, upper: -22.0),
        .piano: TargetRange(lower: -26.0, upper: -22.0),
        .harp: TargetRange(lower: -28.0, upper: -22.0),
        .synth: TargetRange(lower: -28.0, upper: -22.0),
        .violin: TargetRange(lower: -30.0, upper: -24.0),
        .viola: TargetRange(lower: -30.0, upper: -24.0),
        .cello: TargetRange(lower: -30.0, upper: -24.0),
        .stringSection: TargetRange(lower: -30.0, upper: -24.0),
        .stringSample: TargetRange(lower: -30.0, upper: -24.0),
        .stringEnsemble: TargetRange(lower: -30.0, upper: -24.0),
        .horn: TargetRange(lower: -30.0, upper: -24.0),
        .trumpet: TargetRange(lower: -30.0, upper: -24.0),
        .trombone: TargetRange(lower: -30.0, upper: -24.0),
        .tuba: TargetRange(lower: -30.0, upper: -24.0),
        .brassSection: TargetRange(lower: -30.0, upper: -24.0),
        .flute: TargetRange(lower: -30.0, upper: -24.0),
        .clarinet: TargetRange(lower: -30.0, upper: -24.0),
        .oboe: TargetRange(lower: -30.0, upper: -24.0),
        .bassoon: TargetRange(lower: -30.0, upper: -24.0),
        .woodwindSection: TargetRange(lower: -30.0, upper: -24.0),
        .timpani: TargetRange(lower: -32.0, upper: -26.0),
        .orchestralPercussion: TargetRange(lower: -34.0, upper: -28.0),
        .malletPercussion: TargetRange(lower: -32.0, upper: -26.0),
        .unknown: TargetRange(lower: -28.0, upper: -24.0),
    ]

    static let trackRoles: [TrackType: TrackRole] = [
        .kick: .anchor, .kickSub: .reinforcement, .snare: .anchor, .tom: .accent, .hihat: .support,
        .overhead: .support, .room: .pad, .drumParallel: .parallel, .drumFX: .fx,
        .bass: .anchor, .guitar: .support, .guitarLead: .melody, .vocalLead: .featured,
        .vocalBV: .reinforcement, .keys: .support, .synth: .pad, .unknown: .unknown,
    ]

    static let baseGroupTargets: [GroupName: TargetRange] = [
        .drums: TargetRange(lower: -20.0, upper: -16.0),
        .bass: TargetRange(lower: -22.0, upper: -18.0),
        .guitars: TargetRange(lower: -22.0, upper: -18.0),
        .keysSynths: TargetRange(lower: -24.0, upper: -18.0),
        .strings: TargetRange(lower: -26.0, upper: -20.0),
        .brass: TargetRange(lower: -26.0, upper: -20.0),
        .woodwinds: TargetRange(lower: -28.0, upper: -22.0),
        .orchestralPercussion: TargetRange(lower: -26.0, upper: -20.0),
        .leadVocals: TargetRange(lower: -20.0, upper: -16.0),
        .backgroundVocals: TargetRange(lower: -28.0, upper: -22.0),
        .unknown: TargetRange(lower: -28.0, upper: -24.0),
    ]

    static let basePeakCeilings: [TrackType: Double] = [
        .hihat: -8.0,
        .overhead: -8.0,
        .room: -10.0,
        .drumParallel: -8.0,
        .drumFX: -10.0,
    ]

    static let baseRelationshipPriorities: [String: Double] = [
        "bv_below_lead": 6.0,
        "overhead_below_drums": 6.0,
        "room_below_drums": 8.0,
        "hihat_below_drums": 10.0,
        "guitar_below_lead": 3.0,
        "lead_guitar_below_lead": 1.0,
        "counter_melody_below_lead": 3.0,
        "snare_bottom_below_top": 8.0,
        "sample_below_primary": 4.0,
        "kick_sub_below_primary": 6.0,
        "guitar_di_below_audible_source": 12.0,
        "sparse_accent_below_drums": 12.0,
        "orchestral_support_below_lead": 5.0,
    ]

    static let baseWarningThresholds = WarningThresholds(
        rmsLufsDeltaDB: 10.0,
        largeBoostDB: 10.0,
        hotPeakDBFS: -6.0,
        collisionNone: 0.15,
        collisionMedium: 0.40,
        collisionHigh: 0.75,
        lowEndCollisionModifier: 1.0
    )

    static let baseMaxBoostLimits: [String: Double] = [
        "default": 12.0,
        "group_default": 12.0,
        TrackType.overhead.rawValue: 6.0,
        TrackType.ride.rawValue: 4.0,
        TrackType.crash.rawValue: 3.0,
        TrackType.china.rawValue: 3.0,
        TrackType.kickSample.rawValue: 4.0,
        TrackType.kickSub.rawValue: 4.0,
        TrackType.snareBottom.rawValue: 4.0,
        TrackType.snareSample.rawValue: 4.0,
        TrackType.tomSample.rawValue: 4.0,
        TrackType.room.rawValue: 5.0,
        TrackType.drumFX.rawValue: 5.0,
        TrackType.guitarDI.rawValue: 0.0,
        TrackType.guitarLeadDI.rawValue: 0.0,
        TrackType.guitarSample.rawValue: 4.0,
        TrackType.guitarLeadSample.rawValue: 4.0,
        TrackType.stringSample.rawValue: 4.0,
    ]

    static let groupTypes: [GroupName: [TrackType]] = [
        .drums: [
            .kick, .kickIn, .kickOut, .kickSample, .kickSub,
            .snare, .snareTop, .snareBottom, .snareSample,
            .tom, .tomHi, .tomMid, .tomFloor, .tomSample,
            .hihat, .overhead, .ride, .crash, .china, .room, .drumParallel, .drumFX,
        ],
        .bass: [.bass, .bassDI, .bassAmp, .bassSynth],
        .guitars: [
            .guitar, .guitarMic, .guitarIR, .guitarDI, .guitarSample,
            .guitarLead, .guitarLeadMic, .guitarLeadIR, .guitarLeadDI, .guitarLeadSample,
        ],
        .keysSynths: [
            .keys, .piano, .harp, .synth,
        ],
        .strings: [.violin, .viola, .cello, .orchestralBass, .stringSection, .stringSample, .stringEnsemble],
        .brass: [.horn, .trumpet, .trombone, .tuba, .brassSection],
        .woodwinds: [.flute, .clarinet, .oboe, .bassoon, .woodwindSection],
        .orchestralPercussion: [.timpani, .orchestralPercussion, .malletPercussion],
        .leadVocals: [.vocalLead],
        .backgroundVocals: [.vocalBV],
        .unknown: [.unknown],
    ]

    static let bandRanges: [SpectralBand: FrequencyRange] = [
        .sub: FrequencyRange(lowerHz: 20.0, upperHz: 80.0),
        .low: FrequencyRange(lowerHz: 80.0, upperHz: 250.0),
        .lowMid: FrequencyRange(lowerHz: 250.0, upperHz: 800.0),
        .mid: FrequencyRange(lowerHz: 800.0, upperHz: 2500.0),
        .upperMid: FrequencyRange(lowerHz: 2500.0, upperHz: 6000.0),
        .hi: FrequencyRange(lowerHz: 6000.0, upperHz: 16000.0),
        .air: FrequencyRange(lowerHz: 16000.0, upperHz: 20000.0),
    ]

    static let bandLabels: [SpectralBand: String] = [
        .sub: "SUB (20-80 Hz)",
        .low: "LOW (80-250 Hz)",
        .lowMid: "LOW_MID (250-800 Hz)",
        .mid: "MID (800 Hz-2.5 kHz)",
        .upperMid: "UPPER_MID (2.5-6 kHz)",
        .hi: "HI (6-16 kHz)",
        .air: "AIR (16-20 kHz)",
    ]

    static let genreProfiles: [Genre: ProfileOffsetSet] = [
        .neutral: ProfileOffsetSet(description: "Neutral console-style static mix starting point."),
        .rock: ProfileOffsetSet(
            description: "Strong kick/snare/bass, guitars forward, controlled ambience.",
            targetOffsets: [.kick: 1.0, .snare: 1.0, .bass: 1.0, .guitar: 1.5, .guitarLead: 1.0, .overhead: -1.0, .room: -1.5],
            groupTargetOffsets: [.drums: 1.0, .bass: 1.0, .guitars: 1.5],
            relationshipPriorities: ["guitar_below_lead": 2.0, "lead_guitar_below_lead": 0.0, "overhead_below_drums": 7.0, "room_below_drums": 9.0],
            maxBoostLimits: ["group_default": 10.0, TrackType.guitar.rawValue: 10.0, TrackType.guitarLead.rawValue: 10.0, TrackType.room.rawValue: 4.0]
        ),
        .punk: ProfileOffsetSet(
            description: "Aggressive guitars/drums, louder bass, less pristine ambience.",
            targetOffsets: [.kick: 1.0, .snare: 1.5, .bass: 1.5, .guitar: 2.0, .guitarLead: 1.0, .vocalLead: -0.5, .overhead: -0.5, .room: -0.5],
            groupTargetOffsets: [.drums: 1.5, .bass: 1.5, .guitars: 2.0, .leadVocals: -0.5],
            relationshipPriorities: ["guitar_below_lead": 1.0, "lead_guitar_below_lead": 0.0, "room_below_drums": 7.0],
            maxBoostLimits: ["group_default": 11.0, TrackType.guitar.rawValue: 11.0, TrackType.snare.rawValue: 11.0, TrackType.room.rawValue: 6.0],
            warningThresholds: ["large_boost_db": 11.0],
            confidenceModifiers: [.room: -1]
        ),
        .metal: ProfileOffsetSet(
            description: "Forward guitars, tight drums, controlled bass and ambience.",
            targetOffsets: [.kick: 0.5, .snare: 0.5, .bass: -0.5, .guitar: 2.5, .guitarLead: 2.0, .overhead: -2.0, .room: -2.5, .drumFX: -1.5],
            groupTargetOffsets: [.drums: 0.5, .bass: -0.5, .guitars: 2.0],
            relationshipPriorities: ["guitar_below_lead": 0.5, "lead_guitar_below_lead": -0.5, "overhead_below_drums": 8.0, "room_below_drums": 10.0, "hihat_below_drums": 11.0],
            maxBoostLimits: ["group_default": 9.0, TrackType.bass.rawValue: 8.0, TrackType.overhead.rawValue: 4.0, TrackType.room.rawValue: 3.0, TrackType.drumFX.rawValue: 3.0],
            warningThresholds: ["collision_none": 0.12, "collision_medium": 0.35, "collision_high": 0.65, "low_end_collision_modifier": 1.25],
            confidenceModifiers: [.bass: -1, .room: -1]
        ),
        .pop: ProfileOffsetSet(
            description: "Lead vocal forward, consistent bass, polished support instruments.",
            targetOffsets: [.vocalLead: 2.0, .vocalBV: 1.0, .bass: 1.0, .kick: 0.5, .snare: 0.5, .guitar: -0.5, .synth: -0.5, .keys: -0.5, .overhead: -1.0, .room: -1.0],
            groupTargetOffsets: [.leadVocals: 2.0, .backgroundVocals: 1.0, .bass: 1.0],
            relationshipPriorities: ["bv_below_lead": 7.0, "guitar_below_lead": 4.0, "lead_guitar_below_lead": 2.0],
            maxBoostLimits: ["group_default": 9.0, TrackType.vocalLead.rawValue: 10.0, TrackType.vocalBV.rawValue: 8.0, TrackType.synth.rawValue: 8.0],
            warningThresholds: ["large_boost_db": 9.0]
        ),
        .acoustic: ProfileOffsetSet(
            description: "Vocal and main acoustic instrument anchor; natural ambience, gentle moves.",
            targetOffsets: [.vocalLead: 1.5, .guitar: 0.5, .guitarLead: 0.5, .keys: 0.5, .kick: -2.0, .snare: -2.0, .tom: -2.0, .bass: -0.5, .overhead: 0.5, .room: 1.0, .drumParallel: -2.0, .drumFX: 0.5],
            groupTargetOffsets: [.drums: -2.0, .leadVocals: 1.5, .guitars: 0.5],
            relationshipPriorities: ["guitar_below_lead": 2.0, "overhead_below_drums": 5.0, "room_below_drums": 6.0],
            maxBoostLimits: ["default": 6.0, "group_default": 6.0, TrackType.vocalLead.rawValue: 7.0, TrackType.guitar.rawValue: 7.0, TrackType.room.rawValue: 4.0],
            warningThresholds: ["large_boost_db": 7.0],
            confidenceModifiers: [.drumParallel: -1]
        ),
        .ballad: ProfileOffsetSet(
            description: "Vocal very upfront, softer drums, warm bass, more present ambience.",
            targetOffsets: [.vocalLead: 2.5, .vocalBV: 0.5, .kick: -1.5, .snare: -1.5, .tom: -1.0, .bass: 0.0, .overhead: 0.5, .room: 1.5, .drumFX: 1.0, .guitar: -0.5, .keys: 0.5, .synth: 0.0],
            groupTargetOffsets: [.drums: -1.5, .leadVocals: 2.5, .backgroundVocals: 0.5],
            relationshipPriorities: ["bv_below_lead": 7.0, "guitar_below_lead": 4.0, "overhead_below_drums": 5.0, "room_below_drums": 5.0, "hihat_below_drums": 11.0],
            maxBoostLimits: ["default": 7.0, "group_default": 7.0, TrackType.vocalLead.rawValue: 9.0, TrackType.room.rawValue: 5.0, TrackType.drumFX.rawValue: 5.0],
            warningThresholds: ["large_boost_db": 8.0]
        ),
    ]

    static let mixIntentProfiles: [MixIntent: ProfileOffsetSet] = [
        .neutral: ProfileOffsetSet(),
        .vocalForward: ProfileOffsetSet(
            targetOffsets: [.vocalLead: 1.0, .vocalBV: 0.5, .guitar: -0.5, .synth: -0.5, .keys: -0.5],
            groupTargetOffsets: [.leadVocals: 1.0, .backgroundVocals: 0.5],
            relationshipPriorities: ["guitar_below_lead": 4.0, "bv_below_lead": 7.0]
        ),
        .aggressive: ProfileOffsetSet(
            targetOffsets: [.kick: 1.0, .snare: 1.0, .bass: 0.5, .guitar: 1.0, .guitarLead: 1.0],
            groupTargetOffsets: [.drums: 1.0, .bass: 0.5, .guitars: 1.0],
            relationshipPriorities: ["guitar_below_lead": 1.5, "lead_guitar_below_lead": 0.0],
            maxBoostLimits: ["default": 11.0],
            warningThresholds: ["large_boost_db": 11.0]
        ),
        .natural: ProfileOffsetSet(
            targetOffsets: [.room: 0.5, .overhead: 0.5, .drumFX: 0.5, .kick: -0.5, .snare: -0.5],
            groupTargetOffsets: [.drums: -0.5],
            relationshipPriorities: ["room_below_drums": 6.0, "overhead_below_drums": 5.0],
            maxBoostLimits: ["default": 7.0],
            warningThresholds: ["large_boost_db": 8.0]
        ),
    ]

    static func resolveProfile(genre: Genre = .neutral, mixIntent: MixIntent = .neutral) -> MixProfile {
        let genreData = genreProfiles[genre] ?? ProfileOffsetSet()
        let intentData = mixIntentProfiles[mixIntent] ?? ProfileOffsetSet()
        let genreTargetOffsets = expandedTargetOffsets(genreData.targetOffsets)
        let intentTargetOffsets = expandedTargetOffsets(intentData.targetOffsets)
        let finalOffsets = sumOffsets(genreTargetOffsets, intentTargetOffsets)
        let finalGroupOffsets = sumOffsets(genreData.groupTargetOffsets, intentData.groupTargetOffsets)

        let genreAdjustedTargets = baseInstrumentTargets.mapValues { target in target }
            .offsetting(with: genreTargetOffsets)
        let instrumentTargets = genreAdjustedTargets.offsetting(with: intentTargetOffsets)
        let genreAdjustedGroupTargets = baseGroupTargets.mapValues { target in target }
            .offsetting(with: genreData.groupTargetOffsets)
        let groupTargets = genreAdjustedGroupTargets.offsetting(with: intentData.groupTargetOffsets)

        var relationshipPriorities = baseRelationshipPriorities
        relationshipPriorities.merge(genreData.relationshipPriorities) { _, new in new }
        relationshipPriorities.merge(intentData.relationshipPriorities) { _, new in new }

        var maxBoostLimits = baseMaxBoostLimits
        maxBoostLimits.merge(genreData.maxBoostLimits) { _, new in new }
        maxBoostLimits.merge(intentData.maxBoostLimits) { _, new in new }

        var thresholds = baseWarningThresholds
        thresholds.apply(overrides: genreData.warningThresholds)
        thresholds.apply(overrides: intentData.warningThresholds)

        var confidenceModifiers = genreData.confidenceModifiers
        confidenceModifiers.merge(intentData.confidenceModifiers) { _, new in new }

        return MixProfile(
            genre: genre,
            mixIntent: mixIntent,
            description: genreData.description,
            targetOffsets: finalOffsets,
            groupTargetOffsets: finalGroupOffsets,
            instrumentTargets: instrumentTargets,
            genreAdjustedTargets: genreAdjustedTargets,
            groupTargets: groupTargets,
            genreAdjustedGroupTargets: genreAdjustedGroupTargets,
            relationshipPriorities: relationshipPriorities,
            maxBoostLimits: maxBoostLimits,
            warningThresholds: thresholds,
            confidenceModifiers: confidenceModifiers
        )
    }

    static func targetRange(for trackType: TrackType, profile: MixProfile = resolveProfile()) -> TargetRange {
        profile.instrumentTargets[trackType] ?? profile.instrumentTargets[.unknown] ?? baseInstrumentTargets[.unknown]!
    }

    static func genreAdjustedTargetRange(for trackType: TrackType, profile: MixProfile = resolveProfile()) -> TargetRange {
        profile.genreAdjustedTargets[trackType] ?? profile.genreAdjustedTargets[.unknown] ?? baseInstrumentTargets[.unknown]!
    }

    static func groupTargetRange(for groupName: GroupName, profile: MixProfile = resolveProfile()) -> TargetRange {
        profile.groupTargets[groupName] ?? profile.groupTargets[.unknown] ?? baseGroupTargets[.unknown]!
    }

    static func maxBoostLimit(for trackType: TrackType, profile: MixProfile = resolveProfile()) -> Double {
        profile.maxBoostLimits[trackType.rawValue] ?? profile.maxBoostLimits["default"] ?? baseMaxBoostLimits["default"]!
    }

    static func groupMaxBoostLimit(for groupName: GroupName, profile: MixProfile = resolveProfile()) -> Double {
        profile.maxBoostLimits["group:\(groupName.rawValue)"] ?? profile.maxBoostLimits["group_default"] ?? baseMaxBoostLimits["group_default"]!
    }

    static func groupName(for trackType: TrackType) -> GroupName {
        groupTypes.first { _, members in members.contains(trackType) }?.key ?? .unknown
    }

    static func memberTypes(for groupName: GroupName) -> [TrackType] {
        groupTypes[groupName] ?? []
    }

    static func role(for trackType: TrackType) -> TrackRole {
        trackRoles[trackType] ?? TrackMetadata.role(for: trackType)
    }

    static func family(for trackType: TrackType) -> InstrumentFamily {
        TrackMetadata.family(for: trackType)
    }

    static func sourceType(for trackType: TrackType) -> SourceType {
        TrackMetadata.sourceType(for: trackType)
    }

    static func frequencyRange(for band: SpectralBand) -> FrequencyRange {
        bandRanges[band]!
    }

    static func label(for band: SpectralBand) -> String {
        bandLabels[band] ?? band.rawValue
    }

    static func peakCeiling(for trackType: TrackType, bus: Bool = false) -> Double {
        bus ? -7.0 : (basePeakCeilings[trackType] ?? -6.0)
    }

    private static func sumOffsets<Key: Hashable>(_ lhs: [Key: Double], _ rhs: [Key: Double]) -> [Key: Double] {
        var result = lhs
        for (key, value) in rhs {
            result[key] = (result[key] ?? 0.0) + value
        }
        return result
    }

    private static func expandedTargetOffsets(_ offsets: [TrackType: Double]) -> [TrackType: Double] {
        let variantMap: [(TrackType, [TrackType])] = [
            (.kick, [.kickIn, .kickOut, .kickSub]),
            (.snare, [.snareTop]),
            (.tom, [.tomHi, .tomMid, .tomFloor]),
            (.bass, [.bassDI, .bassAmp, .bassSynth]),
            (.guitar, [.guitarMic, .guitarIR]),
            (.guitarLead, [.guitarLeadMic, .guitarLeadIR]),
            (.keys, [.piano, .harp]),
            (.synth, [.bassSynth]),
            (.stringSection, [.stringEnsemble]),
            (.brassSection, [.horn, .trumpet, .trombone]),
            (.woodwindSection, [.flute, .clarinet, .oboe, .bassoon]),
            (.orchestralPercussion, [.timpani, .malletPercussion]),
        ]
        var expanded = offsets
        for (source, variants) in variantMap {
            guard let offset = offsets[source] else { continue }
            for variant in variants where expanded[variant] == nil {
                expanded[variant] = offset
            }
        }
        return expanded
    }
}

nonisolated private extension Dictionary where Value == TargetRange {
    func offsetting(with offsets: [Key: Double]) -> [Key: TargetRange] {
        mapValues { range in range }.map { key, range in
            (key, range.offset(by: offsets[key] ?? 0.0))
        }.reduce(into: [:]) { result, pair in
            result[pair.0] = pair.1
        }
    }
}

nonisolated private extension WarningThresholds {
    mutating func apply(overrides: [String: Double]) {
        for (key, value) in overrides {
            switch key {
            case "rms_lufs_delta_db": rmsLufsDeltaDB = value
            case "large_boost_db": largeBoostDB = value
            case "hot_peak_dbfs": hotPeakDBFS = value
            case "collision_none": collisionNone = value
            case "collision_medium": collisionMedium = value
            case "collision_high": collisionHigh = value
            case "low_end_collision_modifier": lowEndCollisionModifier = value
            default: break
            }
        }
    }
}
