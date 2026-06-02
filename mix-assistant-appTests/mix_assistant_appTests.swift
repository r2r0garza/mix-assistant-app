import Testing
@testable import mix_assistant_app

struct MixAssistantDomainTests {
    @Test func trackTypesMatchReference() {
        let rawValues = TrackType.allCases.map(\.rawValue)

        #expect(rawValues == [
            "kick", "snare", "tom", "hihat", "overhead", "room", "drum_parallel", "drum_fx",
            "bass", "guitar", "guitar_lead", "vocal_lead", "vocal_bv", "keys", "synth", "unknown",
        ])
    }

    @Test func groupsMatchReferenceMembership() {
        #expect(GroupName.allCases.map(\.rawValue) == [
            "Drums", "Bass", "Guitars", "Keys / Synths", "Lead Vocals", "Background Vocals", "Unknown",
        ])
        #expect(MixAssistantProfiles.memberTypes(for: .drums) == [.kick, .snare, .tom, .hihat, .overhead, .room, .drumParallel, .drumFX])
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
}
