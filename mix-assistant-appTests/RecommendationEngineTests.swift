import Foundation
import Testing
@testable import mix_assistant_app

struct RecommendationEngineTests {
    @Test func filenameDetectionMatchesReferenceRuleOrder() {
        #expect(RecommendationEngine.detectTrackType(fileName: "01 Kick.wav") == .kick)
        #expect(RecommendationEngine.detectTrackType(fileName: "drums parallel crush.aiff") == .drumParallel)
        #expect(RecommendationEngine.detectTrackType(fileName: "lead-vox main.wav") == .vocalLead)
        #expect(RecommendationEngine.detectTrackType(fileName: "gtr_lead hook.wav") == .guitarLead)
        #expect(RecommendationEngine.detectTrackType(fileName: "texture.wav") == .unknown)
    }

    @Test func expandedFilenameDetectionMatchesPhaseNinePhraseTable() {
        let cases: [(String, TrackType)] = [
            ("kick in.wav", .kickIn),
            ("kick out.wav", .kickOut),
            ("kick sample.wav", .kickSample),
            ("kick sub.wav", .kickSub),
            ("snare top.wav", .snareTop),
            ("snare bottom.wav", .snareBottom),
            ("snare sample.wav", .snareSample),
            ("tom hi.wav", .tomHi),
            ("tom mid.wav", .tomMid),
            ("tom floor.wav", .tomFloor),
            ("tom sample.wav", .tomSample),
            ("ride.wav", .ride),
            ("crash.wav", .crash),
            ("china.wav", .china),
            ("bass di.wav", .bassDI),
            ("bass amp.wav", .bassAmp),
            ("synth bass.wav", .bassSynth),
            ("808 bass.wav", .bassSynth),
            ("double bass.wav", .orchestralBass),
            ("lead guitar ir.wav", .guitarLeadIR),
            ("lead guitar di.wav", .guitarLeadDI),
            ("lead guitar mic.wav", .guitarLeadMic),
            ("lead guitar sample.wav", .guitarLeadSample),
            ("guitar ir.wav", .guitarIR),
            ("guitar di.wav", .guitarDI),
            ("guitar mic.wav", .guitarMic),
            ("guitar sample.wav", .guitarSample),
            ("violins.wav", .violin),
            ("viola.wav", .viola),
            ("cello.wav", .cello),
            ("string section.wav", .stringSection),
            ("string sample.wav", .stringSample),
            ("string ensemble.wav", .stringEnsemble),
            ("horn.wav", .horn),
            ("trumpet.wav", .trumpet),
            ("trombone.wav", .trombone),
            ("tuba.wav", .tuba),
            ("brass section.wav", .brassSection),
            ("flute.wav", .flute),
            ("clarinet.wav", .clarinet),
            ("oboe.wav", .oboe),
            ("bassoon.wav", .bassoon),
            ("woodwind section.wav", .woodwindSection),
            ("grand piano.wav", .piano),
            ("harp.wav", .harp),
            ("timpani.wav", .timpani),
            ("orchestral percussion.wav", .orchestralPercussion),
            ("mallet percussion.wav", .malletPercussion),
        ]

        for (fileName, expectedType) in cases {
            #expect(RecommendationEngine.detectTrackType(fileName: fileName) == expectedType)
        }
    }

    @Test func filenameDetectionHandlesCamelCaseNumbersAndCommonSessionNames() {
        let cases: [(String, TrackType)] = [
            ("KickSample.wav", .kickSample),
            ("SnareUp.wav", .snareTop),
            ("SnareDown.wav", .snareBottom),
            ("Tom1.wav", .tomHi),
            ("Tom2.wav", .tomMid),
            ("Tom3.wav", .tom),
            ("Tom4.wav", .tom),
            ("Overheads.wav", .overhead),
            ("DrumsRoomMono.wav", .room),
            ("DrumsRoomStereo.wav", .room),
            ("ElecGtr1.wav", .guitar),
            ("ElecGtr2.wav", .guitar),
            ("ElecGtr2DT.wav", .guitar),
            ("Synth1.wav", .synth),
            ("Synth2.wav", .synth),
            ("Synth3.wav", .synth),
            ("LeadVox.wav", .vocalLead),
            ("BackingVox1.wav", .vocalBV),
            ("BackingVox2.wav", .vocalBV),
            ("BackingVox3.wav", .vocalBV),
        ]

        for (fileName, expectedType) in cases {
            #expect(RecommendationEngine.detectTrackType(fileName: fileName) == expectedType)
        }
    }

    @Test func ambiguousBassClassificationPreservesSpecificMeanings() {
        #expect(RecommendationEngine.detectTrackType(fileName: "bass.wav") == .bass)
        #expect(RecommendationEngine.detectTrackType(fileName: "double bass.wav") == .orchestralBass)
        #expect(RecommendationEngine.detectTrackType(fileName: "contrabass.wav") == .orchestralBass)
        #expect(RecommendationEngine.detectTrackType(fileName: "sub bass.wav") == .bassSynth)
        #expect(RecommendationEngine.detectTrackType(fileName: "bassoon.wav") == .bassoon)
    }

    @Test func phaseThirteenTomAndKickSubPhraseTableIsDeterministic() {
        let cases: [(String, TrackType)] = [
            ("rack tom.wav", .tomHi),
            ("racktom.wav", .tomHi),
            ("rack tom 1.wav", .tomHi),
            ("racktom1.wav", .tomHi),
            ("racktom 1.wav", .tomHi),
            ("rack 1.wav", .tomHi),
            ("tom 1.wav", .tomHi),
            ("tom1.wav", .tomHi),
            ("high tom.wav", .tomHi),
            ("hi tom.wav", .tomHi),
            ("tom high.wav", .tomHi),
            ("rack high.wav", .tomHi),
            ("rack tom 2.wav", .tomMid),
            ("racktom2.wav", .tomMid),
            ("racktom 2.wav", .tomMid),
            ("rack 2.wav", .tomMid),
            ("tom 2.wav", .tomMid),
            ("tom2.wav", .tomMid),
            ("mid tom.wav", .tomMid),
            ("middle tom.wav", .tomMid),
            ("med tom.wav", .tomMid),
            ("rack mid.wav", .tomMid),
            ("floor tom.wav", .tomFloor),
            ("floortom.wav", .tomFloor),
            ("floor.wav", .tomFloor),
            ("floor 1.wav", .tomFloor),
            ("floor tom 1.wav", .tomFloor),
            ("floortom1.wav", .tomFloor),
            ("floortom 1.wav", .tomFloor),
            ("low tom.wav", .tomFloor),
            ("tom low.wav", .tomFloor),
            ("floor low.wav", .tomFloor),
            ("ft.wav", .tomFloor),
            ("ftom.wav", .tomFloor),
            ("kick sub.wav", .kickSub),
            ("kick_sub.wav", .kickSub),
            ("subkick.wav", .kickSub),
            ("sub kick.wav", .kickSub),
            ("kick low.wav", .kickSub),
            ("kick lf.wav", .kickSub),
            ("kick low freq.wav", .kickSub),
            ("kick low frequency.wav", .kickSub),
            ("yamaha skrm100.wav", .kickSub),
            ("skrm100.wav", .kickSub),
            ("sub mic.wav", .kickSub),
            ("kick sub mic.wav", .kickSub),
        ]

        for (fileName, expectedType) in cases {
            #expect(RecommendationEngine.detectTrackType(fileName: fileName) == expectedType)
        }
    }

    @Test func phaseThirteenRackTomAmbiguityUsesSetOrdering() {
        #expect(RecommendationEngine.detectTrackTypes(fileNames: ["rack tom.wav"]) == [.tomHi])
        #expect(RecommendationEngine.detectTrackTypes(fileNames: ["rack tom.wav", "racktom.wav"]) == [.tomHi, .tomMid])
        #expect(RecommendationEngine.detectTrackTypes(fileNames: ["rack tom 2.wav", "rack tom.wav"]) == [.tomMid, .tomHi])
    }

    @Test func trackGainUsesLUFSMidpointAndPeakHeadroomCaps() {
        let engine = RecommendationEngine()
        let metrics = trackMetrics(lufs: -40.0, peak: -4.0, truePeak: -4.0)

        let recommendation = engine.recommendation(for: .kick, metrics: metrics)

        #expect(recommendation.rawGainDB == 9.0)
        #expect(recommendation.cappedGainDB == 0.0)
        #expect(recommendation.finalGainDB == 0.0)
        #expect(recommendation.warnings.contains("Positive gain was capped by peak headroom."))
        #expect(recommendation.confidence == .medium)
    }

    @Test func profileMaxBoostCapsPositiveGainAndWarnings() {
        let profile = MixAssistantProfiles.resolveProfile(genre: .metal)
        let engine = RecommendationEngine(profile: profile)
        let metrics = trackMetrics(lufs: -50.0, peak: -30.0, truePeak: -30.0)

        let recommendation = engine.recommendation(for: .room, metrics: metrics)

        #expect(recommendation.rawGainDB == 9.5)
        #expect(recommendation.cappedGainDB == 9.5)
        #expect(recommendation.finalGainDB == 3.0)
        #expect(recommendation.warnings.contains("Positive gain was capped by genre/profile max boost."))
        #expect(recommendation.confidence == .low)
    }

    @Test func unavailableLUFSIsHeldAtZeroWhenFinalized() {
        let engine = RecommendationEngine()
        let track = analyzedTrack(name: "mystery.wav", type: .unknown, lufs: nil, finalGain: 0.0)

        let finalized = engine.finalizeTrackRecommendations([track])[0]

        #expect(finalized.recommendation.finalGainDB == 0.0)
        #expect(finalized.recommendation.warnings.contains("LUFS unavailable; recommendation held at 0 dB."))
        #expect(finalized.recommendation.confidence == .medium)
    }

    @Test func typeOverrideRecomputesTargetAndRecommendation() {
        let engine = RecommendationEngine()
        let source = sourceMetadata(fileName: "texture_01.wav")
        let metrics = trackMetrics(lufs: -25.0, peak: -20.0, truePeak: -20.0)

        let detected = engine.analyzeTrack(name: "texture_01.wav", source: source, metrics: metrics)
        let overridden = engine.analyzeTrack(name: "texture_01.wav", source: source, metrics: metrics, overrideType: .vocalLead)

        #expect(detected.trackType == .unknown)
        #expect(detected.recommendation.finalTargetRange == TargetRange(lower: -28.0, upper: -24.0))
        #expect(detected.recommendation.rawGainDB == -1.0)
        #expect(overridden.trackType == .vocalLead)
        #expect(overridden.recommendation.finalTargetRange == TargetRange(lower: -22.0, upper: -18.0))
        #expect(overridden.recommendation.rawGainDB == 5.0)
    }

    @Test func analyzedTrackIncludesExpandedRecommendationOutputMetadata() throws {
        let engine = RecommendationEngine()
        let source = sourceMetadata(fileName: "lead_vox.wav")
        let metrics = trackMetrics(lufs: -25.0, peak: -18.0, truePeak: -18.0)

        let track = engine.analyzeTrack(name: "lead_vox.wav", source: source, metrics: metrics)
        let encoded = try JSONEncoder().encode(track)
        let decoded = try JSONDecoder().decode(AnalyzedTrack.self, from: encoded)

        #expect(track.instrumentType == .vocalLead)
        #expect(track.family == .vocals)
        #expect(track.sourceType == .mic)
        #expect(track.role == .featured)
        #expect(track.recommendation.targetRange == TargetRange(lower: -22.0, upper: -18.0))
        #expect(track.recommendation.genreAdjustedTarget == TargetRange(lower: -22.0, upper: -18.0))
        #expect(track.recommendation.rawGainRecommendation == 5.0)
        #expect(track.recommendation.cappedGainRecommendation == 5.0)
        #expect(track.recommendation.finalGainRecommendation == 5.0)
        #expect(decoded.instrumentType == .vocalLead)
        #expect(decoded.family == .vocals)
        #expect(decoded.sourceType == .mic)
        #expect(decoded.role == .featured)
    }

    @Test func finalRelationshipsKeepBackingVocalsBelowLead() {
        let engine = RecommendationEngine()
        let lead = analyzedTrack(name: "lead_vox.wav", type: .vocalLead, lufs: -20.0, finalGain: 0.0)
        let backing = analyzedTrack(name: "bgv.wav", type: .vocalBV, lufs: -24.0, finalGain: 0.0)

        let finalized = engine.finalizeTrackRecommendations([lead, backing])
        let bv = finalized.first { $0.trackType == .vocalBV }!

        #expect(bv.recommendation.finalGainDB == -2.0)
        #expect(bv.recommendation.warnings.contains("Backing vocal kept below lead vocal."))
    }

    @Test func groupOverridesAffectMembershipAndPassingBalanceApprovesBusGain() {
        let engine = RecommendationEngine()
        let kick = analyzedTrack(name: "kick.wav", type: .kick, lufs: -31.0, finalGain: 0.0)
        let snare = analyzedTrack(name: "snare.wav", type: .snare, lufs: -27.0, finalGain: 0.0)
        let piano = analyzedTrack(name: "piano.wav", type: .keys, lufs: -30.0, finalGain: 0.0)

        let groups = engine.computeGroups(
            tracks: [kick, snare, piano],
            groupMeasurements: [
                .drums: GroupMeasurement(originalLevel: -20.0, adjustedLevel: -19.0, adjustedPeak: -12.0)
            ],
            groupOverrides: ["piano.wav": .drums]
        )

        let drums = groups.first { $0.name == .drums }!
        #expect(drums.trackNames == ["kick.wav", "snare.wav", "piano.wav"])
        #expect(drums.rawGroupGainDB == 1.0)
        #expect(drums.finalGroupGainDB == 1.0)
        #expect(drums.internalBalanceStatus == "PASS")
        #expect(drums.confidence == .high)
    }

    @Test func failedInternalBalanceBlocksBusGain() {
        let engine = RecommendationEngine()
        let kick = analyzedTrack(name: "kick.wav", type: .kick, lufs: -31.0, finalGain: 0.0)
        let hihat = analyzedTrack(name: "hat.wav", type: .hihat, lufs: -32.0, finalGain: 0.0)

        let groups = engine.computeGroups(
            tracks: [kick, hihat],
            groupMeasurements: [.drums: GroupMeasurement(originalLevel: -22.0, adjustedLevel: -22.0, adjustedPeak: -18.0)]
        )

        let drums = groups.first { $0.name == .drums }!
        #expect(drums.internalBalanceStatus == "FAIL")
        #expect(drums.finalGroupGainDB == 0.0)
        #expect(drums.warnings.contains("Hi-hat is too loud relative to drum anchors."))
        #expect(drums.warnings.contains("Fix internal drums balance before applying bus gain."))
    }

    @Test func collisionSeverityBandFrequencyAndSuggestionMatchReference() {
        let engine = RecommendationEngine()
        let kick = analyzedTrack(name: "kick.wav", type: .kick, lufs: -31.0, finalGain: 0.0, spectrum: spectrum(withPeakAtHz: 100.0))
        let bass = analyzedTrack(name: "bass.wav", type: .bass, lufs: -22.0, finalGain: 0.0, spectrum: spectrum(withPeakAtHz: 100.0))

        let collision = engine.computeCollisions(tracks: [kick, bass])[0]

        #expect(collision.typeA == .kick)
        #expect(collision.typeB == .bass)
        #expect(collision.severity == .high)
        #expect(collision.band == .low)
        #expect(collision.frequencyHz == 110)
        #expect(collision.score == 1.0)
        #expect(collision.profileScore == 1.0)
        #expect(collision.suggestion == "Sidechain bass to kick. Consider a narrow cut on bass at the hottest frequency to give kick fundamental room.")
    }

    @Test func snareBottomStaysBelowSnareTop() {
        let engine = RecommendationEngine()
        let top = analyzedTrack(name: "snare_top.wav", type: .snareTop, lufs: -27.0, finalGain: 0.0)
        let bottom = analyzedTrack(name: "snare_bottom.wav", type: .snareBottom, lufs: -30.0, finalGain: 0.0)

        let finalized = engine.finalizeTrackRecommendations([top, bottom])
        let bottomResult = finalized.first { $0.trackType == .snareBottom }!

        #expect(bottomResult.recommendation.finalGainDB == -5.0)
        #expect(bottomResult.recommendation.warnings.contains("Snare bottom kept below snare top."))
    }

    @Test func guitarDIStaysConservativeWhenAudibleSourceExists() {
        let engine = RecommendationEngine()
        let mic = analyzedTrack(name: "guitar_mic.wav", type: .guitarMic, lufs: -24.0, finalGain: 0.0)
        let di = analyzedTrack(name: "guitar_di.wav", type: .guitarDI, lufs: -30.0, finalGain: 0.0)

        let finalized = engine.finalizeTrackRecommendations([mic, di])
        let diResult = finalized.first { $0.trackType == .guitarDI }!

        #expect(diResult.recommendation.finalGainDB == -6.0)
        #expect(diResult.recommendation.warnings.contains("Guitar DI kept below audible mic/IR source."))
    }

    @Test func sampleReinforcementDoesNotRiseAboveAcousticPrimary() {
        let engine = RecommendationEngine()
        let kick = analyzedTrack(name: "kick.wav", type: .kick, lufs: -31.0, finalGain: 0.0)
        let sample = analyzedTrack(name: "kick_sample.wav", type: .kickSample, lufs: -33.0, finalGain: 0.0)

        let finalized = engine.finalizeTrackRecommendations([kick, sample])
        let sampleResult = finalized.first { $0.trackType == .kickSample }!

        #expect(sampleResult.recommendation.finalGainDB == -2.0)
        #expect(sampleResult.recommendation.warnings.contains("Kick sample kept below acoustic kick source."))
    }

    @Test func kickSubUsesReinforcementMetadataTargetCapsAndWarnings() {
        let engine = RecommendationEngine()
        let metrics = trackMetrics(lufs: -50.0, peak: -30.0, truePeak: -30.0)
        let recommendation = engine.recommendation(for: .kickSub, metrics: metrics)
        let kick = analyzedTrack(name: "kick_in.wav", type: .kickIn, lufs: -31.0, finalGain: 0.0)
        let sub = analyzedTrack(name: "kick_sub.wav", type: .kickSub, lufs: -29.0, finalGain: 0.0)
        let bass = analyzedTrack(name: "bass.wav", type: .bass, lufs: -22.0, finalGain: 0.0)

        let finalized = engine.finalizeTrackRecommendations([kick, sub, bass])
        let subResult = finalized.first { $0.trackType == .kickSub }!

        #expect(MixAssistantProfiles.family(for: .kickSub) == .drums)
        #expect(MixAssistantProfiles.sourceType(for: .kickSub) == .mic)
        #expect(MixAssistantProfiles.role(for: .kickSub) == .reinforcement)
        #expect(MixAssistantProfiles.targetRange(for: .kickSub) == TargetRange(lower: -38.0, upper: -32.0))
        #expect(MixAssistantProfiles.maxBoostLimit(for: .kickSub) == 4.0)
        #expect(recommendation.rawGainDB == 15.0)
        #expect(recommendation.finalGainDB == 4.0)
        #expect(subResult.recommendation.finalGainDB == -8.0)
        #expect(subResult.recommendation.warnings.contains("Kick sub kept below primary kick source."))
        #expect(subResult.recommendation.warnings.contains("Kick sub may over-emphasize low end."))
        #expect(subResult.recommendation.warnings.contains("Kick sub may conflict with bass guitar or bass synth."))
        #expect(subResult.recommendation.warnings.contains("Kick sub is louder than the primary kick source."))
    }

    @Test func floorTomAddsLowEndConflictWarningsOnlyWhenContextExists() {
        let engine = RecommendationEngine()
        let floor = analyzedTrack(name: "floor_tom.wav", type: .tomFloor, lufs: -29.0, finalGain: 0.0)
        let alone = engine.finalizeTrackRecommendations([floor])[0]
        let withLowEnd = engine.finalizeTrackRecommendations([
            floor,
            analyzedTrack(name: "kick.wav", type: .kick, lufs: -31.0, finalGain: 0.0),
            analyzedTrack(name: "bass.wav", type: .bass, lufs: -22.0, finalGain: 0.0),
        ]).first { $0.trackType == .tomFloor }!

        #expect(!alone.recommendation.warnings.contains("Floor tom may conflict with bass guitar."))
        #expect(!alone.recommendation.warnings.contains("Floor tom may conflict with kick low end."))
        #expect(withLowEnd.recommendation.warnings.contains("Floor tom may conflict with bass guitar."))
        #expect(withLowEnd.recommendation.warnings.contains("Floor tom may conflict with kick low end."))
    }

    @Test func sparseCymbalAccentsUseConservativeCaps() {
        let engine = RecommendationEngine()
        let kick = analyzedTrack(name: "kick.wav", type: .kick, lufs: -31.0, finalGain: 0.0)
        let snare = analyzedTrack(name: "snare.wav", type: .snare, lufs: -27.0, finalGain: 0.0)
        let crash = analyzedTrack(name: "crash.wav", type: .crash, lufs: -32.0, finalGain: 0.0)
        let china = analyzedTrack(name: "china.wav", type: .china, lufs: -31.0, finalGain: 0.0)

        let finalized = engine.finalizeTrackRecommendations([kick, snare, crash, china])
        let crashResult = finalized.first { $0.trackType == .crash }!
        let chinaResult = finalized.first { $0.trackType == .china }!

        #expect(crashResult.recommendation.finalGainDB == -9.0)
        #expect(chinaResult.recommendation.finalGainDB == -10.0)
        #expect(crashResult.recommendation.warnings.contains("Sparse cymbal accent kept below drum anchors."))
        #expect(chinaResult.recommendation.warnings.contains("Sparse cymbal accent kept below drum anchors."))
    }

    @Test func orchestralSupportStaysBehindLeadVocalUnlessFeatured() {
        let engine = RecommendationEngine(profile: MixAssistantProfiles.resolveProfile(genre: .pop))
        let lead = analyzedTrack(name: "lead_vox.wav", type: .vocalLead, lufs: -18.0, finalGain: 0.0)
        let strings = analyzedTrack(name: "strings.wav", type: .stringSection, lufs: -20.0, finalGain: 0.0)

        let finalized = engine.finalizeTrackRecommendations([lead, strings])
        let stringResult = finalized.first { $0.trackType == .stringSection }!

        #expect(stringResult.recommendation.finalGainDB == -3.0)
        #expect(stringResult.recommendation.warnings.contains("Orchestral support kept below lead vocal context."))
    }

    @Test func pianoCanAnchorBalladAndAcousticProfilesThroughKeysOffsets() {
        let ballad = MixAssistantProfiles.resolveProfile(genre: .ballad)
        let acoustic = MixAssistantProfiles.resolveProfile(genre: .acoustic)

        #expect(MixAssistantProfiles.targetRange(for: .piano, profile: ballad) == TargetRange(lower: -25.5, upper: -21.5))
        #expect(MixAssistantProfiles.targetRange(for: .piano, profile: acoustic) == TargetRange(lower: -25.5, upper: -21.5))
    }

    @Test func expandedCollisionPairsIncludeBassSynthKickAndOrchestralLowEnd() {
        let engine = RecommendationEngine()
        let kick = analyzedTrack(name: "kick.wav", type: .kick, lufs: -31.0, finalGain: 0.0, spectrum: spectrum(withPeakAtHz: 60.0))
        let bassSynth = analyzedTrack(name: "bass_synth.wav", type: .bassSynth, lufs: -22.0, finalGain: 0.0, spectrum: spectrum(withPeakAtHz: 60.0))
        let orchestralBass = analyzedTrack(name: "double_bass.wav", type: .orchestralBass, lufs: -26.0, finalGain: 0.0, spectrum: spectrum(withPeakAtHz: 60.0))

        let collisions = engine.computeCollisions(tracks: [kick, bassSynth, orchestralBass])

        #expect(collisions.contains { $0.typeA == .kick && $0.typeB == .bassSynth && $0.severity == .high })
        #expect(collisions.contains { $0.typeA == .bassSynth && $0.typeB == .orchestralBass && $0.severity == .high })
    }

    @Test func phaseElevenTypeWarningsAndAmbiguousBassClassificationAreDeterministic() {
        let engine = RecommendationEngine()
        let metrics = trackMetrics(lufs: -24.0, peak: -12.0, truePeak: -12.0)

        let bass = engine.analyzeTrack(name: "bass.wav", source: sourceMetadata(fileName: "bass.wav"), metrics: metrics)
        let china = engine.analyzeTrack(name: "china.wav", source: sourceMetadata(fileName: "china.wav"), metrics: metrics)
        let guitarDI = engine.analyzeTrack(name: "guitar_di.wav", source: sourceMetadata(fileName: "guitar_di.wav"), metrics: metrics)
        let flute = engine.analyzeTrack(name: "flute.wav", source: sourceMetadata(fileName: "flute.wav"), metrics: metrics)
        let mallets = engine.analyzeTrack(name: "mallets.wav", source: sourceMetadata(fileName: "mallets.wav"), metrics: metrics)

        #expect(bass.recommendation.warnings.contains("Ambiguous bass classification; verify bass guitar vs orchestral bass."))
        #expect(bass.recommendation.confidence == .medium)
        #expect(china.recommendation.warnings.contains("China cymbal can become harsh quickly; recommendation is conservative."))
        #expect(guitarDI.recommendation.warnings.contains("Guitar DI detected; may be a reamp source and not intended for mix balance."))
        #expect(flute.recommendation.warnings.contains("Flute can become piercing."))
        #expect(mallets.recommendation.warnings.contains("Mallet percussion may become too forward if normalized aggressively."))
    }

    @Test func phaseElevenContextWarningsCoverExpandedTaxonomyRelationships() {
        let engine = RecommendationEngine()
        let tracks = [
            analyzedTrack(name: "lead_vox.wav", type: .vocalLead, lufs: -18.0, finalGain: 0.0),
            analyzedTrack(name: "snare_top.wav", type: .snareTop, lufs: -27.0, finalGain: 0.0),
            analyzedTrack(name: "snare_bottom.wav", type: .snareBottom, lufs: -20.0, finalGain: 0.0),
            analyzedTrack(name: "kick.wav", type: .kick, lufs: -31.0, finalGain: 0.0),
            analyzedTrack(name: "kick_sample.wav", type: .kickSample, lufs: -26.0, finalGain: 0.0),
            analyzedTrack(name: "kick_sub.wav", type: .kickSub, lufs: -26.0, finalGain: 0.0),
            analyzedTrack(name: "bass_di.wav", type: .bassDI, lufs: -22.0, finalGain: 0.0),
            analyzedTrack(name: "bass_amp.wav", type: .bassAmp, lufs: -23.0, finalGain: 0.0),
            analyzedTrack(name: "bass_synth.wav", type: .bassSynth, lufs: -22.0, finalGain: 0.0),
            analyzedTrack(name: "guitar_di.wav", type: .guitarDI, lufs: -35.0, finalGain: 0.0),
            analyzedTrack(name: "guitar_mic.wav", type: .guitarMic, lufs: -24.0, finalGain: 0.0),
            analyzedTrack(name: "guitar_ir.wav", type: .guitarIR, lufs: -25.0, finalGain: 0.0),
            analyzedTrack(name: "lead_guitar.wav", type: .guitarLead, lufs: -22.0, finalGain: 0.0),
            analyzedTrack(name: "violins.wav", type: .violin, lufs: -24.0, finalGain: 0.0),
            analyzedTrack(name: "string_sample.wav", type: .stringSample, lufs: -24.0, finalGain: 0.0),
            analyzedTrack(name: "trumpet.wav", type: .trumpet, lufs: -24.0, finalGain: 0.0),
            analyzedTrack(name: "flute.wav", type: .flute, lufs: -24.0, finalGain: 0.0),
            analyzedTrack(name: "piano.wav", type: .piano, lufs: -24.0, finalGain: 0.0),
            analyzedTrack(name: "timpani.wav", type: .timpani, lufs: -24.0, finalGain: 0.0),
        ]

        let finalized = engine.finalizeTrackRecommendations(tracks)

        #expect(warnings(for: .snareBottom, in: finalized).contains("Snare bottom should support snare top, not replace it."))
        #expect(warnings(for: .snareBottom, in: finalized).contains("Snare bottom is louder than snare top; check phase/polarity and balance."))
        #expect(warnings(for: .kickSample, in: finalized).contains("Kick sample is louder than the acoustic kick source."))
        #expect(warnings(for: .kickSample, in: finalized).contains("Sample reinforcement may dominate the original drum source."))
        #expect(warnings(for: .kickSub, in: finalized).contains("Kick sub may over-emphasize low end."))
        #expect(warnings(for: .kickSub, in: finalized).contains("Kick sub may conflict with bass guitar or bass synth."))
        #expect(warnings(for: .bassDI, in: finalized).contains("Bass DI and bass amp both detected; evaluate combined bass balance."))
        #expect(warnings(for: .bassSynth, in: finalized).contains("Bass synth may conflict with kick/sub low end."))
        #expect(warnings(for: .guitarDI, in: finalized).contains("Guitar DI and guitar mic/IR both detected; avoid double-counting."))
        #expect(warnings(for: .guitarMic, in: finalized).contains("Guitar IR and guitar mic may represent alternate tones; check overlap/duplicates."))
        #expect(warnings(for: .guitarLead, in: finalized).contains("Lead guitar may mask lead vocal if both are active."))
        #expect(warnings(for: .violin, in: finalized).contains("Upper strings/brass may mask lead vocal if too forward."))
        #expect(warnings(for: .stringSample, in: finalized).contains("String sample may dominate live strings if over-boosted."))
        #expect(warnings(for: .trumpet, in: finalized).contains("Trumpets may mask lead vocal."))
        #expect(warnings(for: .flute, in: finalized).contains("Woodwind may mask lead vocal if too forward."))
        #expect(warnings(for: .piano, in: finalized).contains("Piano low end may conflict with bass/kick."))
        #expect(warnings(for: .piano, in: finalized).contains("Bright piano may mask lead vocal."))
        #expect(warnings(for: .timpani, in: finalized).contains("Timpani may conflict with kick/bass low end."))
    }

    private func analyzedTrack(
        name: String,
        type: TrackType,
        lufs: Double?,
        finalGain: Double,
        spectrum: [Double] = Array(repeating: 0.0, count: 1_025)
    ) -> AnalyzedTrack {
        let metrics = trackMetrics(lufs: lufs, peak: -12.0, truePeak: -12.0, spectrum: spectrum)
        let recommendation = GainRecommendation(
            baseTargetRange: MixAssistantProfiles.baseInstrumentTargets[type] ?? MixAssistantProfiles.baseInstrumentTargets[.unknown]!,
            genreAdjustedTargetRange: MixAssistantProfiles.genreAdjustedTargetRange(for: type),
            finalTargetRange: MixAssistantProfiles.targetRange(for: type),
            rawGainDB: finalGain,
            cappedGainDB: finalGain,
            finalGainDB: finalGain,
            warnings: [],
            confidence: .high
        )
        return AnalyzedTrack(
            name: name,
            trackType: type,
            role: MixAssistantProfiles.role(for: type),
            source: sourceMetadata(fileName: name),
            metrics: metrics,
            recommendation: recommendation
        )
    }

    private func trackMetrics(
        lufs: Double?,
        peak: Double,
        truePeak: Double?,
        spectrum: [Double] = Array(repeating: 0.0, count: 1_025)
    ) -> TrackMetrics {
        TrackMetrics(
            rmsDBFS: nil,
            fullRMSDBFS: nil,
            activeRMSDBFS: nil,
            peakDBFS: peak,
            truePeakDBFS: truePeak,
            transientPeakDBFS: nil,
            lufs: lufs,
            fullLUFS: lufs,
            activeLUFS: nil,
            activeRegion: nil,
            spectrum: spectrum
        )
    }

    private func sourceMetadata(fileName: String) -> SourceMetadata {
        SourceMetadata(
            fileName: fileName,
            fileExtension: URL(fileURLWithPath: fileName).pathExtension,
            sampleRate: nil,
            channelCount: nil,
            frameCount: nil,
            durationSeconds: nil,
            fileType: nil,
            formatDetails: nil,
            originalURL: nil
        )
    }

    private func warnings(for type: TrackType, in tracks: [AnalyzedTrack]) -> [String] {
        tracks.first { $0.trackType == type }?.recommendation.warnings ?? []
    }

    private func spectrum(withPeakAtHz frequency: Double) -> [Double] {
        let bin = Int((frequency / (44_100.0 / 2_048.0)).rounded())
        var spectrum = Array(repeating: 0.0, count: 1_025)
        spectrum[bin] = 1.0
        return spectrum
    }
}
