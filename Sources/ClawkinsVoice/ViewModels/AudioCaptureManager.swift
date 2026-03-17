@preconcurrency import AVFoundation
import Foundation

/// Captures microphone audio at 16kHz mono Float32, suitable for the voice server.
/// The `onAudioBuffer` callback fires on the realtime audio thread — NOT on MainActor.
final class AudioCaptureManager: @unchecked Sendable {
    private let engine = AVAudioEngine()
    private var converter: AVAudioConverter?
    private var isCapturing = false

    /// Called with each buffer of Float32 samples at 16kHz.
    /// WARNING: This fires on the audio thread. Callers must dispatch to MainActor themselves.
    nonisolated(unsafe) var onAudioBuffer: (@Sendable ([Float]) -> Void)?

    /// Target format: 16kHz, mono, Float32 (what the server's Whisper expects).
    private let targetFormat = AVAudioFormat(
        commonFormat: .pcmFormatFloat32,
        sampleRate: 16000,
        channels: 1,
        interleaved: false
    )!

    /// Request microphone permission. Returns true if granted.
    @MainActor
    func requestPermission() async -> Bool {
        await withCheckedContinuation { continuation in
            AVCaptureDevice.requestAccess(for: .audio) { granted in
                continuation.resume(returning: granted)
            }
        }
    }

    @MainActor
    func startCapture() throws {
        guard !isCapturing else { return }

        // Check mic permission
        let authStatus = AVCaptureDevice.authorizationStatus(for: .audio)
        guard authStatus == .authorized else {
            if authStatus == .notDetermined {
                Task {
                    let granted = await requestPermission()
                    if granted {
                        try? startCapture()
                    }
                }
                return
            }
            throw AudioCaptureError.noPermission
        }

        let inputNode = engine.inputNode
        let nativeFormat = inputNode.outputFormat(forBus: 0)

        guard nativeFormat.sampleRate > 0 else {
            throw AudioCaptureError.noMicrophone
        }

        // Set up converter if native rate differs from 16kHz
        let capturedConverter: AVAudioConverter?
        if nativeFormat.sampleRate != targetFormat.sampleRate
            || nativeFormat.channelCount != targetFormat.channelCount
        {
            capturedConverter = AVAudioConverter(from: nativeFormat, to: targetFormat)
            guard capturedConverter != nil else {
                throw AudioCaptureError.converterFailed
            }
        } else {
            capturedConverter = nil
        }
        converter = capturedConverter

        let bufferSize: AVAudioFrameCount = 4096
        let targetFmt = targetFormat

        // Capture callback as a local to avoid any actor-isolated access in the tap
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

        engine.prepare()
        try engine.start()
        isCapturing = true
    }

    @MainActor
    func stopCapture() {
        guard isCapturing else { return }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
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
