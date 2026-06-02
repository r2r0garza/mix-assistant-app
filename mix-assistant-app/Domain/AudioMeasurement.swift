import Accelerate
@preconcurrency import AVFoundation
import Foundation

nonisolated struct AnalysisAudioBuffer: Equatable {
    static let targetSampleRate = 44_100.0

    var samples: [Float]
    var sampleRate: Double

    var durationSeconds: Double {
        guard sampleRate > 0 else { return 0 }
        return Double(samples.count) / sampleRate
    }
}

nonisolated struct LoadedAudioFile: Equatable {
    var analysisBuffer: AnalysisAudioBuffer
    var source: SourceMetadata
}

nonisolated enum AudioLoadingError: Error, Equatable, LocalizedError {
    case unsupportedFormat(String)
    case unreadableFile(String)
    case conversionFailed(String)
    case emptyFile

    var errorDescription: String? {
        switch self {
        case .unsupportedFormat(let ext):
            let displayExtension = ext.isEmpty ? "this file" : ".\(ext)"
            return "Unsupported audio format: \(displayExtension). Import WAV, AIFF, AIF, FLAC, MP3, or a ZIP archive containing those files."
        case .unreadableFile(let reason):
            return "The audio file could not be read. \(reason)"
        case .conversionFailed(let reason):
            return "The audio file could not be converted for analysis. \(reason)"
        case .emptyFile:
            return "The audio file is empty."
        }
    }
}

nonisolated enum AudioMeasurementConstants {
    static let targetSampleRate = 44_100.0
    static let fftSize = 2_048
    static let spectrumHopSize = 512
    static let activeHopSeconds = 0.05
    static let activeFrameSeconds = 0.10
    static let activeTopPercent = 30.0
    static let nonsilentThresholdDBFS = -80.0
    static let activeReliabilityMinimumFrames = 3
    static let activeReliabilityMinimumSeconds = 0.4

    static let guaranteedExtensions: Set<String> = ["wav", "aiff", "aif"]
    static let bestEffortExtensions: Set<String> = ["flac", "mp3"]
    static let supportedExtensions = guaranteedExtensions.union(bestEffortExtensions)
}

nonisolated struct AudioFileLoader {
    nonisolated init() {}

    nonisolated func load(url: URL) async throws -> LoadedAudioFile {
        try loadSynchronously(url: url)
    }
}

nonisolated struct AudioMeasurementEngine {
    nonisolated init() {}

    nonisolated func measure(_ buffer: AnalysisAudioBuffer, usesActiveRegion: Bool = false) -> TrackMetrics {
        let peak = Self.peakDBFS(buffer.samples)
        let truePeak = Self.truePeakDBFS(buffer.samples, sampleRate: buffer.sampleRate)
        let transientPeak = Self.transientPeakDBFS(buffer.samples, sampleRate: buffer.sampleRate)

        if usesActiveRegion {
            let activeInfo = Self.activeFrameInfo(buffer.samples, sampleRate: buffer.sampleRate)
            let activeRMS = Self.rmsDBFS(activeInfo.samples)
            let activeLUFS: Double? = Double(activeInfo.samples.count) >= buffer.sampleRate * AudioMeasurementConstants.activeReliabilityMinimumSeconds
                ? Self.integratedLUFS(activeInfo.samples, sampleRate: buffer.sampleRate)
                : nil
            return TrackMetrics(
                rmsDBFS: activeRMS,
                fullRMSDBFS: nil,
                activeRMSDBFS: activeRMS,
                peakDBFS: peak,
                truePeakDBFS: truePeak,
                transientPeakDBFS: transientPeak,
                lufs: activeLUFS,
                fullLUFS: nil,
                activeLUFS: activeLUFS,
                activeRegion: activeInfo.info,
                spectrum: Self.activeFramesSpectrum(buffer.samples, sampleRate: buffer.sampleRate)
            )
        }

        let fullRMS = Self.rmsDBFS(buffer.samples)
        let fullLUFS = Self.integratedLUFS(buffer.samples, sampleRate: buffer.sampleRate)
        return TrackMetrics(
            rmsDBFS: fullRMS,
            fullRMSDBFS: fullRMS,
            activeRMSDBFS: nil,
            peakDBFS: peak,
            truePeakDBFS: truePeak,
            transientPeakDBFS: transientPeak,
            lufs: fullLUFS,
            fullLUFS: fullLUFS,
            activeLUFS: nil,
            activeRegion: nil,
            spectrum: Self.longTermSpectrum(buffer.samples)
        )
    }

    static func rmsDBFS(_ samples: [Float]) -> Double {
        guard !samples.isEmpty else { return -180.0 }
        var rms: Float = 0
        samples.withUnsafeBufferPointer { pointer in
            vDSP_rmsqv(pointer.baseAddress!, 1, &rms, vDSP_Length(samples.count))
        }
        return dbFS(Double(rms))
    }

    static func peakDBFS(_ samples: [Float]) -> Double {
        guard !samples.isEmpty else { return -180.0 }
        var peak: Float = 0
        samples.withUnsafeBufferPointer { pointer in
            vDSP_maxmgv(pointer.baseAddress!, 1, &peak, vDSP_Length(samples.count))
        }
        return dbFS(Double(peak))
    }

    static func activeRMSDBFS(_ samples: [Float], sampleRate: Double = AudioMeasurementConstants.targetSampleRate) -> Double {
        rmsDBFS(activeFrameInfo(samples, sampleRate: sampleRate).samples)
    }

    static func truePeakDBFS(_ samples: [Float], sampleRate: Double = AudioMeasurementConstants.targetSampleRate) -> Double? {
        guard !samples.isEmpty, sampleRate > 0 else { return nil }
        do {
            let oversampled = try resampleIfNeeded(samples, sourceSampleRate: sampleRate, targetSampleRate: sampleRate * 4.0)
            return max(peakDBFS(samples), peakDBFS(oversampled))
        } catch {
            return nil
        }
    }

    static func transientPeakDBFS(_ samples: [Float], sampleRate: Double = AudioMeasurementConstants.targetSampleRate) -> Double? {
        let hop = max(1, Int(sampleRate * AudioMeasurementConstants.activeHopSeconds))
        let frameLength = hop * 2
        let rmsFrames = frameRMS(samples, frameLength: frameLength, hopLength: hop)
        guard !rmsFrames.isEmpty else { return nil }
        let sorted = rmsFrames.sorted()
        let index = min(sorted.count - 1, Int((Double(sorted.count - 1) * 0.95).rounded(.up)))
        let p95 = sorted[index]
        guard p95.isFinite, p95 > 1e-8 else { return nil }
        return 20.0 * log10(Double(p95))
    }

    static func activeFrameInfo(
        _ samples: [Float],
        sampleRate: Double = AudioMeasurementConstants.targetSampleRate,
        topPercent: Double = AudioMeasurementConstants.activeTopPercent
    ) -> (samples: [Float], indices: [Int], info: ActiveRegionInfo) {
        let hop = max(1, Int(sampleRate * AudioMeasurementConstants.activeHopSeconds))
        let frameLength = max(1, Int(sampleRate * AudioMeasurementConstants.activeFrameSeconds))
        let rmsFrames = frameRMS(samples, frameLength: frameLength, hopLength: hop)
        var info = ActiveRegionInfo(startSeconds: nil, endSeconds: nil, frameCount: rmsFrames.count, isReliable: true)

        guard !rmsFrames.isEmpty else {
            info.isReliable = false
            return (samples, [], info)
        }

        let nonsilent = rmsFrames.indices.filter { dbFS(Double(rmsFrames[$0])) > AudioMeasurementConstants.nonsilentThresholdDBFS }
        guard !nonsilent.isEmpty else {
            info.isReliable = false
            return (samples, [], info)
        }

        let sorted = nonsilent.sorted { rmsFrames[$0] < rmsFrames[$1] }
        let selectedCount = max(1, Int(ceil(Double(sorted.count) * topPercent / 100.0)))
        let activeIndices = Array(sorted.suffix(selectedCount)).sorted()
        var activeSamples: [Float] = []
        activeSamples.reserveCapacity(activeIndices.count * frameLength)

        for index in activeIndices {
            let start = index * hop
            let end = min(start + frameLength, samples.count)
            guard start < end else { continue }
            activeSamples.append(contentsOf: samples[start..<end])
        }

        if activeSamples.isEmpty {
            activeSamples = samples
        }

        let firstStart = activeIndices.first.map { Double($0 * hop) / sampleRate }
        let lastEnd = activeIndices.last.map { Double(min($0 * hop + frameLength, samples.count)) / sampleRate }
        info.startSeconds = firstStart
        info.endSeconds = lastEnd
        info.isReliable = activeIndices.count >= AudioMeasurementConstants.activeReliabilityMinimumFrames
            && Double(activeSamples.count) >= sampleRate * AudioMeasurementConstants.activeReliabilityMinimumSeconds

        return (activeSamples, activeIndices, info)
    }

    static func activeLUFS(_ samples: [Float], sampleRate: Double = AudioMeasurementConstants.targetSampleRate) -> Double? {
        let active = activeFrameInfo(samples, sampleRate: sampleRate).samples
        guard Double(active.count) >= sampleRate * AudioMeasurementConstants.activeReliabilityMinimumSeconds else { return nil }
        return integratedLUFS(active, sampleRate: sampleRate)
    }

    static func integratedLUFS(_ samples: [Float], sampleRate: Double = AudioMeasurementConstants.targetSampleRate) -> Double? {
        guard Double(samples.count) >= sampleRate * AudioMeasurementConstants.activeReliabilityMinimumSeconds else { return nil }
        let filtered = kWeighted(samples, sampleRate: sampleRate)
        let blockSize = max(1, Int(sampleRate * 0.400))
        let hopSize = max(1, Int(sampleRate * 0.100))
        var blockEnergies: [Double] = []

        var start = 0
        while start + blockSize <= filtered.count {
            let block = filtered[start..<(start + blockSize)]
            let energy = block.reduce(0.0) { $0 + Double($1 * $1) } / Double(blockSize)
            let loudness = -0.691 + 10.0 * log10(max(energy, 1e-12))
            if loudness >= -70.0 {
                blockEnergies.append(energy)
            }
            start += hopSize
        }

        guard !blockEnergies.isEmpty else { return nil }
        let ungatedEnergy = blockEnergies.reduce(0, +) / Double(blockEnergies.count)
        let relativeThreshold = -0.691 + 10.0 * log10(max(ungatedEnergy, 1e-12)) - 10.0
        let gated = blockEnergies.filter { -0.691 + 10.0 * log10(max($0, 1e-12)) >= relativeThreshold }
        guard !gated.isEmpty else { return nil }
        let gatedEnergy = gated.reduce(0, +) / Double(gated.count)
        return -0.691 + 10.0 * log10(max(gatedEnergy, 1e-12))
    }

    static func longTermSpectrum(_ samples: [Float]) -> [Double] {
        stftMagnitudeSpectrum(samples, selectedFrameIndices: nil)
    }

    static func activeFramesSpectrum(_ samples: [Float], sampleRate: Double = AudioMeasurementConstants.targetSampleRate) -> [Double] {
        let rmsFrames = frameRMS(samples, frameLength: AudioMeasurementConstants.fftSize, hopLength: AudioMeasurementConstants.spectrumHopSize)
        guard !rmsFrames.isEmpty else { return longTermSpectrum(samples) }
        let nonsilent = rmsFrames.indices.filter { dbFS(Double(rmsFrames[$0])) > AudioMeasurementConstants.nonsilentThresholdDBFS }
        guard !nonsilent.isEmpty else { return longTermSpectrum(samples) }
        let sorted = nonsilent.sorted { rmsFrames[$0] < rmsFrames[$1] }
        let selectedCount = max(1, Int(ceil(Double(sorted.count) * 0.30)))
        let activeIndices = Array(sorted.suffix(selectedCount)).sorted()
        return stftMagnitudeSpectrum(samples, selectedFrameIndices: Set(activeIndices))
    }

    private static func dbFS(_ amplitude: Double) -> Double {
        20.0 * log10(max(amplitude, 1e-9))
    }

    private static func frameRMS(_ samples: [Float], frameLength: Int, hopLength: Int) -> [Float] {
        guard !samples.isEmpty else { return [] }
        let padded = centeredPadded(samples, frameLength: frameLength)
        var frames: [Float] = []
        var start = 0
        while start + frameLength <= padded.count {
            var sum: Float = 0
            padded[start..<(start + frameLength)].withContiguousStorageIfAvailable { buffer in
                vDSP_svesq(buffer.baseAddress!, 1, &sum, vDSP_Length(frameLength))
            }
            if sum == 0 {
                for value in padded[start..<(start + frameLength)] {
                    sum += value * value
                }
            }
            frames.append(sqrt(sum / Float(frameLength)))
            start += hopLength
        }
        return frames
    }

    private static func centeredPadded(_ samples: [Float], frameLength: Int) -> [Float] {
        let padding = frameLength / 2
        return Array(repeating: Float(0), count: padding) + samples + Array(repeating: Float(0), count: padding)
    }

    private static func stftMagnitudeSpectrum(_ samples: [Float], selectedFrameIndices: Set<Int>?) -> [Double] {
        let fftSize = AudioMeasurementConstants.fftSize
        let hopSize = AudioMeasurementConstants.spectrumHopSize
        let binCount = fftSize / 2 + 1
        var accumulated = Array(repeating: 0.0, count: binCount)
        var includedFrames = 0

        guard let setup = vDSP_create_fftsetup(vDSP_Length(log2(Double(fftSize))), FFTRadix(kFFTRadix2)) else {
            return accumulated
        }
        defer { vDSP_destroy_fftsetup(setup) }

        var window = Array(repeating: Float(0), count: fftSize)
        vDSP_hann_window(&window, vDSP_Length(fftSize), Int32(vDSP_HANN_NORM))

        let padded = centeredPadded(samples, frameLength: fftSize)
        var frameIndex = 0
        var start = 0
        while start + fftSize <= padded.count {
            if selectedFrameIndices == nil || selectedFrameIndices?.contains(frameIndex) == true {
                var frame = Array(padded[start..<(start + fftSize)])
                vDSP_vmul(frame, 1, window, 1, &frame, 1, vDSP_Length(fftSize))
                let magnitudes = fftMagnitudes(frame, setup: setup)
                for index in 0..<binCount {
                    accumulated[index] += Double(magnitudes[index])
                }
                includedFrames += 1
            }
            frameIndex += 1
            start += hopSize
        }

        guard includedFrames > 0 else { return accumulated }
        return accumulated.map { $0 / Double(includedFrames) }
    }

    private static func fftMagnitudes(_ frame: [Float], setup: FFTSetup) -> [Float] {
        let fftSize = frame.count
        let halfCount = fftSize / 2
        var real = Array(repeating: Float(0), count: halfCount)
        var imaginary = Array(repeating: Float(0), count: halfCount)
        var magnitudes = Array(repeating: Float(0), count: halfCount + 1)

        real.withUnsafeMutableBufferPointer { realPointer in
            imaginary.withUnsafeMutableBufferPointer { imaginaryPointer in
                var split = DSPSplitComplex(realp: realPointer.baseAddress!, imagp: imaginaryPointer.baseAddress!)
                frame.withUnsafeBufferPointer { framePointer in
                    framePointer.baseAddress!.withMemoryRebound(to: DSPComplex.self, capacity: halfCount) { complexPointer in
                        vDSP_ctoz(complexPointer, 2, &split, 1, vDSP_Length(halfCount))
                    }
                }
                vDSP_fft_zrip(setup, &split, 1, vDSP_Length(log2(Double(fftSize))), FFTDirection(FFT_FORWARD))
                split.realp[0] *= 0.5
                split.imagp[0] = 0
                vDSP_zvabs(&split, 1, &magnitudes, 1, vDSP_Length(halfCount))
                magnitudes[halfCount] = abs(split.imagp[0])
            }
        }

        return magnitudes
    }

    private static func kWeighted(_ samples: [Float], sampleRate: Double) -> [Float] {
        let highPass = Biquad.highPass(sampleRate: sampleRate, frequency: 38.0, q: 0.5)
        let highShelf = Biquad.highShelf(sampleRate: sampleRate, frequency: 1_500.0, gainDB: 4.0, q: 1.0 / sqrt(2.0))
        return highShelf.process(highPass.process(samples))
    }
}

nonisolated private func loadSynchronously(url: URL) throws -> LoadedAudioFile {
    let fileExtension = url.pathExtension.lowercased()
    guard AudioMeasurementConstants.supportedExtensions.contains(fileExtension) else {
        throw AudioLoadingError.unsupportedFormat(fileExtension)
    }

    let file: AVAudioFile
    do {
        file = try AVAudioFile(forReading: url)
    } catch {
        throw AudioLoadingError.unreadableFile(error.localizedDescription)
    }

    guard file.length > 0 else { throw AudioLoadingError.emptyFile }
    guard let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)) else {
        throw AudioLoadingError.conversionFailed("Could not allocate source buffer.")
    }

    do {
        try file.read(into: buffer)
    } catch {
        throw AudioLoadingError.unreadableFile(error.localizedDescription)
    }

    let monoSamples = downmixedMonoSamples(from: buffer)
    let analysisSamples = try resampleIfNeeded(monoSamples, sourceSampleRate: file.processingFormat.sampleRate)
    let source = SourceMetadata(
        fileName: url.lastPathComponent,
        fileExtension: fileExtension,
        sampleRate: file.fileFormat.sampleRate,
        channelCount: Int(file.fileFormat.channelCount),
        frameCount: Int(file.length),
        durationSeconds: file.fileFormat.sampleRate > 0 ? Double(file.length) / file.fileFormat.sampleRate : nil,
        fileType: fileExtension,
        formatDetails: file.fileFormat.settings.description,
        originalURL: url
    )

    return LoadedAudioFile(
        analysisBuffer: AnalysisAudioBuffer(samples: analysisSamples, sampleRate: AudioMeasurementConstants.targetSampleRate),
        source: source
    )
}

nonisolated private func downmixedMonoSamples(from buffer: AVAudioPCMBuffer) -> [Float] {
    let frameCount = Int(buffer.frameLength)
    guard frameCount > 0 else { return [] }
    guard let channelData = buffer.floatChannelData else { return [] }
    let channelCount = Int(buffer.format.channelCount)
    var mono = Array(repeating: Float(0), count: frameCount)

    for channel in 0..<channelCount {
        vDSP_vadd(mono, 1, channelData[channel], 1, &mono, 1, vDSP_Length(frameCount))
    }

    var divisor = Float(max(channelCount, 1))
    vDSP_vsdiv(mono, 1, &divisor, &mono, 1, vDSP_Length(frameCount))
    return mono
}

nonisolated private func resampleIfNeeded(
    _ samples: [Float],
    sourceSampleRate: Double,
    targetSampleRate: Double = AudioMeasurementConstants.targetSampleRate
) throws -> [Float] {
    guard !samples.isEmpty else { return [] }
    guard abs(sourceSampleRate - targetSampleRate) > 0.5 else { return samples }

    guard let inputFormat = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: sourceSampleRate, channels: 1, interleaved: false),
          let outputFormat = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: targetSampleRate, channels: 1, interleaved: false),
          let inputBuffer = AVAudioPCMBuffer(pcmFormat: inputFormat, frameCapacity: AVAudioFrameCount(samples.count)) else {
        throw AudioLoadingError.conversionFailed("Could not allocate resampling formats.")
    }

    inputBuffer.frameLength = AVAudioFrameCount(samples.count)
    samples.withUnsafeBufferPointer { pointer in
        inputBuffer.floatChannelData![0].update(from: pointer.baseAddress!, count: samples.count)
    }

    guard let converter = AVAudioConverter(from: inputFormat, to: outputFormat) else {
        throw AudioLoadingError.conversionFailed("Could not create AVAudioConverter.")
    }

    let outputCapacity = AVAudioFrameCount(ceil(Double(samples.count) * targetSampleRate / sourceSampleRate)) + 1_024
    guard let outputBuffer = AVAudioPCMBuffer(pcmFormat: outputFormat, frameCapacity: outputCapacity) else {
        throw AudioLoadingError.conversionFailed("Could not allocate output buffer.")
    }

    var didProvideInput = false
    var conversionError: NSError?
    converter.convert(to: outputBuffer, error: &conversionError) { _, status in
        if didProvideInput {
            status.pointee = .endOfStream
            return nil
        }
        didProvideInput = true
        status.pointee = .haveData
        return inputBuffer
    }

    if let conversionError {
        throw AudioLoadingError.conversionFailed(conversionError.localizedDescription)
    }

    let frameLength = Int(outputBuffer.frameLength)
    guard let outputData = outputBuffer.floatChannelData, frameLength > 0 else { return [] }
    return Array(UnsafeBufferPointer(start: outputData[0], count: frameLength))
}

nonisolated private struct Biquad {
    let b0: Double
    let b1: Double
    let b2: Double
    let a1: Double
    let a2: Double

    static func highPass(sampleRate: Double, frequency: Double, q: Double) -> Biquad {
        let omega = 2.0 * Double.pi * frequency / sampleRate
        let alpha = sin(omega) / (2.0 * q)
        let cosOmega = cos(omega)
        let b0 = (1.0 + cosOmega) / 2.0
        let b1 = -(1.0 + cosOmega)
        let b2 = (1.0 + cosOmega) / 2.0
        let a0 = 1.0 + alpha
        let a1 = -2.0 * cosOmega
        let a2 = 1.0 - alpha
        return Biquad(b0: b0 / a0, b1: b1 / a0, b2: b2 / a0, a1: a1 / a0, a2: a2 / a0)
    }

    static func highShelf(sampleRate: Double, frequency: Double, gainDB: Double, q: Double) -> Biquad {
        let amplitude = pow(10.0, gainDB / 40.0)
        let omega = 2.0 * Double.pi * frequency / sampleRate
        let sinOmega = sin(omega)
        let cosOmega = cos(omega)
        let alpha = sinOmega / (2.0 * q)
        let beta = 2.0 * sqrt(amplitude) * alpha
        let a0 = (amplitude + 1.0) - (amplitude - 1.0) * cosOmega + beta
        let b0 = amplitude * ((amplitude + 1.0) + (amplitude - 1.0) * cosOmega + beta)
        let b1 = -2.0 * amplitude * ((amplitude - 1.0) + (amplitude + 1.0) * cosOmega)
        let b2 = amplitude * ((amplitude + 1.0) + (amplitude - 1.0) * cosOmega - beta)
        let a1 = 2.0 * ((amplitude - 1.0) - (amplitude + 1.0) * cosOmega)
        let a2 = (amplitude + 1.0) - (amplitude - 1.0) * cosOmega - beta
        return Biquad(b0: b0 / a0, b1: b1 / a0, b2: b2 / a0, a1: a1 / a0, a2: a2 / a0)
    }

    func process(_ input: [Float]) -> [Float] {
        var output = Array(repeating: Float(0), count: input.count)
        var x1 = 0.0
        var x2 = 0.0
        var y1 = 0.0
        var y2 = 0.0

        for index in input.indices {
            let x0 = Double(input[index])
            let y0 = b0 * x0 + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
            output[index] = Float(y0)
            x2 = x1
            x1 = x0
            y2 = y1
            y1 = y0
        }

        return output
    }
}
