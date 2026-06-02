import Foundation
import Testing
@testable import mix_assistant_app

struct AudioMeasurementTests {
    @Test func sineWaveRMSAndPeakMatchReferenceFormula() {
        let samples = sineWave(frequency: 440, amplitude: 0.5, seconds: 1.0)

        #expect(abs(AudioMeasurementEngine.peakDBFS(samples) - -6.0206) < 0.01)
        #expect(abs(AudioMeasurementEngine.rmsDBFS(samples) - -9.0309) < 0.01)
    }

    @Test func silenceUsesReferenceDBFloor() {
        let samples = Array(repeating: Float(0), count: 44_100)

        #expect(AudioMeasurementEngine.peakDBFS(samples) == -180.0)
        #expect(AudioMeasurementEngine.rmsDBFS(samples) == -180.0)
    }

    @Test func activeFrameSelectionUsesTopThirtyPercentOfNonsilentFrames() {
        let quiet = Array(repeating: Float(0.01), count: 22_050)
        let loud = Array(repeating: Float(0.5), count: 22_050)
        let samples = quiet + loud

        let active = AudioMeasurementEngine.activeFrameInfo(samples)

        #expect(active.indices.count == 7)
        #expect(active.info.frameCount == 21)
        #expect(active.info.isReliable)
        #expect(AudioMeasurementEngine.rmsDBFS(active.samples) > AudioMeasurementEngine.rmsDBFS(samples))
    }

    @Test func activeRegionIsUnreliableForShortAudio() {
        let samples = sineWave(frequency: 440, amplitude: 0.5, seconds: 0.2)

        let active = AudioMeasurementEngine.activeFrameInfo(samples)

        #expect(!active.info.isReliable)
        #expect(AudioMeasurementEngine.activeLUFS(samples) == nil)
    }

    @Test func integratedMeasurementDefersActiveLoudnessUntilRequested() {
        let samples = sineWave(frequency: 1_000, amplitude: 0.25, seconds: 1.0)
        let buffer = AnalysisAudioBuffer(samples: samples, sampleRate: 44_100)

        let metrics = AudioMeasurementEngine().measure(buffer)

        #expect(metrics.spectrum.count == 1_025)
        #expect(metrics.rmsDBFS == metrics.fullRMSDBFS)
        #expect(metrics.activeRMSDBFS == nil)
        #expect(metrics.peakDBFS != nil)
        #expect(metrics.truePeakDBFS != nil)
        #expect(metrics.lufs == metrics.fullLUFS)
        #expect(metrics.activeLUFS == nil)
    }

    @Test func activeMeasurementDefersFullLoudnessUntilRequested() {
        let samples = sineWave(frequency: 1_000, amplitude: 0.25, seconds: 1.0)
        let buffer = AnalysisAudioBuffer(samples: samples, sampleRate: 44_100)

        let metrics = AudioMeasurementEngine().measure(buffer, usesActiveRegion: true)

        #expect(metrics.spectrum.count == 1_025)
        #expect(metrics.rmsDBFS == metrics.activeRMSDBFS)
        #expect(metrics.fullRMSDBFS == nil)
        #expect(metrics.lufs == metrics.activeLUFS)
        #expect(metrics.fullLUFS == nil)
        #expect(metrics.activeRegion?.isReliable == true)
    }

    @Test func truePeakUsesFourTimesOversampling() {
        let samples = sineWave(frequency: 18_000, amplitude: 0.9, seconds: 1.0)

        let samplePeak = AudioMeasurementEngine.peakDBFS(samples)
        let truePeak = AudioMeasurementEngine.truePeakDBFS(samples)

        #expect(truePeak != nil)
        #expect((truePeak ?? -180.0) >= samplePeak - 0.01)
    }

    @Test func supportedExtensionPolicyDocumentsPlatformBehavior() {
        #expect(AudioMeasurementConstants.guaranteedExtensions == ["wav", "aiff", "aif"])
        #expect(AudioMeasurementConstants.bestEffortExtensions == ["flac", "mp3"])
    }

    @Test func phaseSixSyntheticFixtureMeasurementsMatchReferenceFormulas() {
        let quiet = Array(repeating: Float(0.001), count: 44_100)
        let hotPeak = [Float(1.0)] + Array(repeating: Float(0.0), count: 44_099)
        let short = sineWave(frequency: 440, amplitude: 0.5, seconds: 0.2)
        let sparse = Array(repeating: Float(0.0), count: 22_050)
            + sineWave(frequency: 220, amplitude: 0.4, seconds: 0.5)
            + Array(repeating: Float(0.0), count: 22_050)

        #expect(abs(AudioMeasurementEngine.rmsDBFS(quiet) - -60.0) < 0.01)
        #expect(abs(AudioMeasurementEngine.peakDBFS(quiet) - -60.0) < 0.01)
        #expect(AudioMeasurementEngine.peakDBFS(hotPeak) == 0.0)
        #expect(AudioMeasurementEngine.integratedLUFS(short) == nil)

        let sparseFull = AudioMeasurementEngine.rmsDBFS(sparse)
        let sparseActive = AudioMeasurementEngine.activeFrameInfo(sparse)
        #expect(sparseActive.info.isReliable)
        #expect(AudioMeasurementEngine.rmsDBFS(sparseActive.samples) > sparseFull + 3.0)
        #expect(AudioMeasurementEngine.activeLUFS(sparse) != nil)
    }

    private func sineWave(frequency: Double, amplitude: Float, seconds: Double, sampleRate: Double = 44_100) -> [Float] {
        let count = Int(sampleRate * seconds)
        return (0..<count).map { index in
            let phase = 2.0 * Double.pi * frequency * Double(index) / sampleRate
            return amplitude * Float(sin(phase))
        }
    }
}
