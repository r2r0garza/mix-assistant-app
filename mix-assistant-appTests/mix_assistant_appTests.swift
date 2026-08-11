import Testing
@testable import mix_assistant_app

struct MixAssistantDomainTests {
    @Test func trackTypesMatchReference() {
        let rawValues = TrackType.allCases.map(\.rawValue)

        #expect(rawValues == [
            "kick", "kick_in", "kick_out", "kick_sample", "kick_sub",
            "snare", "snare_top", "snare_bottom", "snare_sample",
            "tom", "tom_hi", "tom_mid", "tom_floor", "tom_sample",
            "hihat", "overhead", "ride", "crash", "china", "room", "drum_parallel", "drum_fx",
            "bass", "bass_di", "bass_amp", "bass_synth", "orchestral_bass",
            "guitar", "guitar_mic", "guitar_ir", "guitar_di", "guitar_sample",
            "guitar_lead", "guitar_lead_mic", "guitar_lead_ir", "guitar_lead_di", "guitar_lead_sample",
            "vocal_lead", "vocal_bv", "keys", "piano", "harp", "synth",
            "violin", "viola", "cello", "string_section", "string_sample", "string_ensemble",
            "horn", "trumpet", "trombone", "tuba", "brass_section",
            "flute", "clarinet", "oboe", "bassoon", "woodwind_section",
            "timpani", "orchestral_percussion", "mallet_percussion", "unknown",
        ])
    }

    @Test func expandedRecommendationTaxonomyMatchesPhaseEight() {
        #expect(InstrumentFamily.allCases.map(\.rawValue) == [
            "drums", "cymbals", "bass", "guitars", "vocals", "keys", "synths", "strings",
            "brass", "woodwinds", "orchestral_percussion", "fx", "unknown",
        ])
        #expect(SourceType.allCases.map(\.rawValue) == [
            "acoustic", "electric", "di", "amp", "mic", "ir", "sample", "synth", "parallel",
            "fx", "room", "overhead", "unknown",
        ])
        #expect(TrackRole.allCases.map(\.rawValue).containsAll([
            "anchor", "support", "featured", "melody", "counter_melody", "pad", "accent",
            "reinforcement", "reamp_source", "fx", "parallel",
        ]))
    }

    @Test func everySupportedTrackTypeHasDefaultMetadata() {
        for trackType in TrackType.allCases {
            #expect(MixAssistantProfiles.family(for: trackType) == expectedFamily[trackType])
            #expect(MixAssistantProfiles.sourceType(for: trackType) == expectedSourceType[trackType])
            #expect(MixAssistantProfiles.role(for: trackType) == expectedRole[trackType])
        }
    }

    @Test func groupsMatchReferenceMembership() {
        #expect(GroupName.allCases.map(\.rawValue) == [
            "Drums", "Bass", "Guitars", "Keys / Synths", "Strings", "Brass", "Woodwinds",
            "Orchestral Percussion", "Lead Vocals", "Background Vocals", "Unknown",
        ])
        #expect(MixAssistantProfiles.memberTypes(for: .drums).containsAll([
            .kick, .kickIn, .kickOut, .kickSample, .kickSub, .snare, .snareTop, .snareBottom, .snareSample,
            .tom, .tomHi, .tomMid, .tomFloor, .tomSample, .hihat, .overhead, .ride, .crash, .china,
            .room, .drumParallel, .drumFX,
        ]))
        #expect(MixAssistantProfiles.groupName(for: .bassSynth) == .bass)
        #expect(MixAssistantProfiles.groupName(for: .orchestralBass) == .strings)
        #expect(MixAssistantProfiles.groupName(for: .brassSection) == .brass)
        #expect(MixAssistantProfiles.groupName(for: .woodwindSection) == .woodwinds)
        #expect(MixAssistantProfiles.groupName(for: .timpani) == .orchestralPercussion)
        #expect(MixAssistantProfiles.groupName(for: .guitarLead) == .guitars)
        #expect(MixAssistantProfiles.groupName(for: .vocalBV) == .backgroundVocals)
        #expect(MixAssistantProfiles.groupName(for: .unknown) == .unknown)
    }

    @Test func profileOptionsMatchPhaseOne() {
        #expect(Genre.allCases.map(\.rawValue) == ["neutral", "rock", "punk", "metal", "pop", "acoustic", "ballad"])
        #expect(MixIntent.allCases.map(\.rawValue) == ["neutral", "vocal_forward", "aggressive", "natural"])
    }

    @Test func neutralProfileUsesBaseTargets() {
        let profile = MixAssistantProfiles.resolveProfile()

        #expect(profile.name == "neutral")
        #expect(MixAssistantProfiles.targetRange(for: .kick, profile: profile) == TargetRange(lower: -34.0, upper: -28.0))
        #expect(MixAssistantProfiles.targetRange(for: .vocalLead, profile: profile) == TargetRange(lower: -22.0, upper: -18.0))
        #expect(MixAssistantProfiles.groupTargetRange(for: .drums, profile: profile) == TargetRange(lower: -20.0, upper: -16.0))
        #expect(MixAssistantProfiles.maxBoostLimit(for: .room, profile: profile) == 5.0)
        #expect(MixAssistantProfiles.groupMaxBoostLimit(for: .drums, profile: profile) == 12.0)
    }

    @Test func representativeGenreProfilesResolveExpectedOffsets() {
        let rock = MixAssistantProfiles.resolveProfile(genre: .rock)
        #expect(MixAssistantProfiles.targetRange(for: .guitar, profile: rock) == TargetRange(lower: -24.5, upper: -20.5))
        #expect(MixAssistantProfiles.groupTargetRange(for: .guitars, profile: rock) == TargetRange(lower: -20.5, upper: -16.5))

        let pop = MixAssistantProfiles.resolveProfile(genre: .pop)
        #expect(MixAssistantProfiles.targetRange(for: .vocalLead, profile: pop) == TargetRange(lower: -20.0, upper: -16.0))
        #expect(MixAssistantProfiles.targetRange(for: .keys, profile: pop) == TargetRange(lower: -26.5, upper: -22.5))

        let metal = MixAssistantProfiles.resolveProfile(genre: .metal)
        #expect(MixAssistantProfiles.targetRange(for: .guitarLead, profile: metal) == TargetRange(lower: -22.0, upper: -18.0))
        #expect(metal.warningThresholds.collisionHigh == 0.65)

        let acoustic = MixAssistantProfiles.resolveProfile(genre: .acoustic)
        #expect(MixAssistantProfiles.targetRange(for: .kick, profile: acoustic) == TargetRange(lower: -36.0, upper: -30.0))
        #expect(MixAssistantProfiles.maxBoostLimit(for: .guitar, profile: acoustic) == 7.0)

        let ballad = MixAssistantProfiles.resolveProfile(genre: .ballad)
        #expect(MixAssistantProfiles.targetRange(for: .vocalLead, profile: ballad) == TargetRange(lower: -19.5, upper: -15.5))
        #expect(MixAssistantProfiles.groupTargetRange(for: .backgroundVocals, profile: ballad) == TargetRange(lower: -27.5, upper: -21.5))

        let punk = MixAssistantProfiles.resolveProfile(genre: .punk)
        #expect(MixAssistantProfiles.targetRange(for: .snare, profile: punk) == TargetRange(lower: -28.5, upper: -22.5))
        #expect(MixAssistantProfiles.groupTargetRange(for: .leadVocals, profile: punk) == TargetRange(lower: -20.5, upper: -16.5))
    }

    @Test func mixIntentOffsetsAreAddedAfterGenreOffsets() {
        let profile = MixAssistantProfiles.resolveProfile(genre: .pop, mixIntent: .vocalForward)

        #expect(profile.name == "pop / vocal_forward")
        #expect(MixAssistantProfiles.genreAdjustedTargetRange(for: .vocalLead, profile: profile) == TargetRange(lower: -20.0, upper: -16.0))
        #expect(MixAssistantProfiles.targetRange(for: .vocalLead, profile: profile) == TargetRange(lower: -19.0, upper: -15.0))
        #expect(MixAssistantProfiles.targetRange(for: .guitar, profile: profile) == TargetRange(lower: -27.0, upper: -23.0))
        #expect(profile.relationshipPriorities["bv_below_lead"] == 7.0)
    }

    @Test func spectralBandsMatchReferenceRangesAndLabels() {
        let expected: [(SpectralBand, FrequencyRange, String)] = [
            (.sub, FrequencyRange(lowerHz: 20, upperHz: 80), "SUB (20-80 Hz)"),
            (.low, FrequencyRange(lowerHz: 80, upperHz: 250), "LOW (80-250 Hz)"),
            (.lowMid, FrequencyRange(lowerHz: 250, upperHz: 800), "LOW_MID (250-800 Hz)"),
            (.mid, FrequencyRange(lowerHz: 800, upperHz: 2500), "MID (800 Hz-2.5 kHz)"),
            (.upperMid, FrequencyRange(lowerHz: 2500, upperHz: 6000), "UPPER_MID (2.5-6 kHz)"),
            (.hi, FrequencyRange(lowerHz: 6000, upperHz: 16000), "HI (6-16 kHz)"),
            (.air, FrequencyRange(lowerHz: 16000, upperHz: 20000), "AIR (16-20 kHz)"),
        ]

        for (band, range, label) in expected {
            #expect(MixAssistantProfiles.frequencyRange(for: band) == range)
            #expect(MixAssistantProfiles.label(for: band) == label)
        }
    }

    private var expectedFamily: [TrackType: InstrumentFamily] {
        [
            .kick: .drums, .kickIn: .drums, .kickOut: .drums, .kickSample: .drums, .kickSub: .drums,
            .snare: .drums, .snareTop: .drums, .snareBottom: .drums, .snareSample: .drums,
            .tom: .drums, .tomHi: .drums, .tomMid: .drums, .tomFloor: .drums, .tomSample: .drums,
            .hihat: .cymbals, .overhead: .cymbals, .ride: .cymbals, .crash: .cymbals, .china: .cymbals,
            .room: .drums, .drumParallel: .drums, .drumFX: .fx,
            .bass: .bass, .bassDI: .bass, .bassAmp: .bass, .bassSynth: .bass,
            .orchestralBass: .strings,
            .guitar: .guitars, .guitarMic: .guitars, .guitarIR: .guitars, .guitarDI: .guitars,
            .guitarSample: .guitars, .guitarLead: .guitars, .guitarLeadMic: .guitars,
            .guitarLeadIR: .guitars, .guitarLeadDI: .guitars, .guitarLeadSample: .guitars,
            .vocalLead: .vocals, .vocalBV: .vocals, .keys: .keys, .piano: .keys, .harp: .keys,
            .synth: .synths, .violin: .strings, .viola: .strings, .cello: .strings,
            .stringSection: .strings, .stringSample: .strings, .stringEnsemble: .strings,
            .horn: .brass, .trumpet: .brass, .trombone: .brass, .tuba: .brass, .brassSection: .brass,
            .flute: .woodwinds, .clarinet: .woodwinds, .oboe: .woodwinds, .bassoon: .woodwinds,
            .woodwindSection: .woodwinds, .timpani: .orchestralPercussion,
            .orchestralPercussion: .orchestralPercussion, .malletPercussion: .orchestralPercussion,
            .unknown: .unknown,
        ]
    }

    private var expectedSourceType: [TrackType: SourceType] {
        [
            .kick: .mic, .kickIn: .mic, .kickOut: .mic, .kickSample: .sample, .kickSub: .mic,
            .snare: .mic, .snareTop: .mic, .snareBottom: .mic, .snareSample: .sample,
            .tom: .mic, .tomHi: .mic, .tomMid: .mic, .tomFloor: .mic, .tomSample: .sample,
            .hihat: .mic, .overhead: .overhead, .ride: .mic, .crash: .mic, .china: .mic,
            .room: .room, .drumParallel: .parallel, .drumFX: .fx,
            .bass: .di, .bassDI: .di, .bassAmp: .amp, .bassSynth: .synth, .orchestralBass: .acoustic,
            .guitar: .amp, .guitarMic: .mic, .guitarIR: .ir, .guitarDI: .di, .guitarSample: .sample,
            .guitarLead: .amp, .guitarLeadMic: .mic, .guitarLeadIR: .ir, .guitarLeadDI: .di,
            .guitarLeadSample: .sample, .vocalLead: .mic, .vocalBV: .mic,
            .keys: .acoustic, .piano: .acoustic, .harp: .acoustic, .synth: .synth,
            .violin: .acoustic, .viola: .acoustic, .cello: .acoustic, .stringSection: .acoustic,
            .stringSample: .sample, .stringEnsemble: .acoustic, .horn: .acoustic,
            .trumpet: .acoustic, .trombone: .acoustic, .tuba: .acoustic, .brassSection: .acoustic,
            .flute: .acoustic, .clarinet: .acoustic, .oboe: .acoustic, .bassoon: .acoustic,
            .woodwindSection: .acoustic, .timpani: .acoustic, .orchestralPercussion: .acoustic,
            .malletPercussion: .acoustic, .unknown: .unknown,
        ]
    }

    private var expectedRole: [TrackType: TrackRole] {
        [
            .kick: .anchor, .kickIn: .anchor, .kickOut: .anchor, .kickSample: .reinforcement, .kickSub: .reinforcement,
            .snare: .anchor, .snareTop: .anchor, .snareBottom: .support, .snareSample: .reinforcement,
            .tom: .accent, .tomHi: .accent, .tomMid: .accent, .tomFloor: .accent, .tomSample: .reinforcement,
            .hihat: .support, .overhead: .support, .ride: .accent, .crash: .accent, .china: .accent,
            .room: .pad, .drumParallel: .parallel, .drumFX: .fx,
            .bass: .anchor, .bassDI: .anchor, .bassAmp: .anchor, .bassSynth: .anchor,
            .orchestralBass: .support, .guitar: .support, .guitarMic: .support, .guitarIR: .support,
            .guitarDI: .reampSource, .guitarSample: .support, .guitarLead: .melody,
            .guitarLeadMic: .melody, .guitarLeadIR: .melody, .guitarLeadDI: .reampSource,
            .guitarLeadSample: .melody, .vocalLead: .featured, .vocalBV: .reinforcement,
            .keys: .support, .piano: .support, .harp: .support, .synth: .pad,
            .violin: .melody, .viola: .melody, .cello: .melody, .stringSection: .support,
            .stringSample: .reinforcement, .stringEnsemble: .support, .horn: .melody,
            .trumpet: .melody, .trombone: .melody, .tuba: .melody, .brassSection: .support,
            .flute: .melody, .clarinet: .melody, .oboe: .melody, .bassoon: .melody,
            .woodwindSection: .support, .timpani: .accent, .orchestralPercussion: .accent,
            .malletPercussion: .accent, .unknown: .unknown,
        ]
    }
}

private extension Array where Element: Equatable {
    func containsAll(_ values: [Element]) -> Bool {
        values.allSatisfy { contains($0) }
    }
}
