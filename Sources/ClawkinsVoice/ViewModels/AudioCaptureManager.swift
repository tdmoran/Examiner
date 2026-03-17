@preconcurrency import AVFoundation
import Foundation

/// Captures microphone audio at 16kHz mono Float32, suitable for the voice server.
/// Only claims the microphone while actively capturing (press-to-talk).
/// Engine is created lazily and destroyed on stop to avoid blocking other mic apps.
final class AudioCaptureManager: @unchecked Sendable {
    private var engine: AVAudioEngine?
    private var converter: AVAudioConverter?
    private var isCapturing = false

    /// Called with each buffer of Float32 samples at 16kHz.
    /// Fires on the audio thread. Callers must dispatch to MainActor themselves.
    var onAudioBuffer: (@Sendable ([Float]) -> Void)?

    private let targetFormat = AVAudioFormat(
        commonFormat: .pcmFormatFloat32,
        sampleRate: 16000,
        channels: 1,
        interleaved: false
    )!

    func startCapture() throws {
        guard !isCapturing else { return }

        // Create engine fresh each time — releases mic fully on stop
        let eng = AVAudioEngine()
        engine = eng

        let inputNode = eng.inputNode
        let nativeFormat = inputNode.outputFormat(forBus: 0)

        guard nativeFormat.sampleRate > 0 else {
            engine = nil
            throw AudioCaptureError.noMicrophone
        }

        let capturedConverter: AVAudioConverter?
        if nativeFormat.sampleRate != targetFormat.sampleRate
            || nativeFormat.channelCount != targetFormat.channelCount
        {
            capturedConverter = AVAudioConverter(from: nativeFormat, to: targetFormat)
            guard capturedConverter != nil else {
                engine = nil
                throw AudioCaptureError.converterFailed
            }
        } else {
            capturedConverter = nil
        }
        converter = capturedConverter

        let bufferSize: AVAudioFrameCount = 4096
        let targetFmt = targetFormat
        let callback = onAudioBuffer

        inputNode.installTap(onBus: 0, bufferSize: bufferSize, format: nativeFormat) {
            buffer, _ in
            let samples: [Float]
            if let conv = capturedConverter {
                samples = AudioCaptureManager.convert(
                    buffer: buffer, using: conv, targetFormat: targetFmt
                )
            } else {
                samples = AudioCaptureManager.extractSamples(from: buffer)
            }
            guard !samples.isEmpty else { return }
            callback?(samples)
        }

        eng.prepare()
        try eng.start()
        isCapturing = true
    }

    func stopCapture() {
        guard isCapturing, let eng = engine else { return }
        eng.inputNode.removeTap(onBus: 0)
        eng.stop()
        engine = nil  // Release engine entirely — frees mic for other apps
        converter = nil
        isCapturing = false
    }

    // MARK: - Static helpers (safe to call from any thread)

    private static func convert(
        buffer: AVAudioPCMBuffer,
        using converter: AVAudioConverter,
        targetFormat: AVAudioFormat
    ) -> [Float] {
        let ratio = targetFormat.sampleRate / buffer.format.sampleRate
        let outputFrameCount = AVAudioFrameCount(Double(buffer.frameLength) * ratio)
        guard let outputBuffer = AVAudioPCMBuffer(
            pcmFormat: targetFormat,
            frameCapacity: outputFrameCount
        ) else {
            return []
        }

        var error: NSError?
        var consumed = false
        converter.convert(to: outputBuffer, error: &error) { _, outStatus in
            if consumed {
                outStatus.pointee = .noDataNow
                return nil
            }
            consumed = true
            outStatus.pointee = .haveData
            return buffer
        }

        if error != nil { return [] }
        return extractSamples(from: outputBuffer)
    }

    private static func extractSamples(from buffer: AVAudioPCMBuffer) -> [Float] {
        guard let channelData = buffer.floatChannelData else { return [] }
        let frameCount = Int(buffer.frameLength)
        return Array(UnsafeBufferPointer(start: channelData[0], count: frameCount))
    }
}

enum AudioCaptureError: LocalizedError {
    case noMicrophone
    case converterFailed
    case noPermission

    var errorDescription: String? {
        switch self {
        case .noMicrophone: "No microphone available"
        case .converterFailed: "Failed to create audio format converter"
        case .noPermission: "Microphone permission denied — check System Settings > Privacy"
        }
    }
}
