import Foundation
import Testing
@testable import mix_assistant_app

struct RecommendationEngineTests {
    @Test func filenameDetectionMatchesReferenceRuleOrder() {
        #expect(RecommendationEngine.detectTrackType(fileName: "01 Kick In.wav") == .kick)
        #expect(RecommendationEngine.detectTrackType(fileName: "drums parallel crush.aiff") == .drumParallel)
        #expect(RecommendationEngine.detectTrackType(fileName: "lead-vox main.wav") == .vocalLead)
        #expect(RecommendationEngine.detectTrackType(fileName: "gtr_lead hook.wav") == .guitarLead)
        #expect(RecommendationEngine.detectTrackType(fileName: "texture.wav") == .unknown)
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

    private func spectrum(withPeakAtHz frequency: Double) -> [Double] {
        let bin = Int((frequency / (44_100.0 / 2_048.0)).rounded())
        var spectrum = Array(repeating: 0.0, count: 1_025)
        spectrum[bin] = 1.0
        return spectrum
    }
}
