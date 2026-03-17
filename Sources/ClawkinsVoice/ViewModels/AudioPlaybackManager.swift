@preconcurrency import AVFoundation
import Foundation

/// Plays PCM audio buffers received from the server (Int16, 24kHz -> Float32).
/// Schedules all queued buffers at once for gapless playback.
@MainActor
final class AudioPlaybackManager {
    private let engine = AVAudioEngine()
    private let playerNode = AVAudioPlayerNode()
    private var audioQueue: [AVAudioPCMBuffer] = []
    private var isPlaying = false
    private var isEngineRunning = false
    private var scheduledCount = 0

    /// Called when all queued audio finishes playing.
    var onPlaybackComplete: (() -> Void)?

    /// The playback format: 24kHz, mono, Float32 (ElevenLabs pcm_24000 output).
    private let playbackFormat = AVAudioFormat(
        commonFormat: .pcmFormatFloat32,
        sampleRate: 24000,
        channels: 1,
        interleaved: false
    )!

    init() {
        engine.attach(playerNode)
        engine.connect(playerNode, to: engine.mainMixerNode, format: playbackFormat)
    }

    /// Enqueue Int16 PCM audio data for playback.
    /// Converts Int16 directly into the AVAudioPCMBuffer to avoid a temporary array copy.
    func enqueue(int16Data: Data, sampleRate: Int) {
        guard sampleRate == 24000 else {
            print("[AudioPlayback] Unsupported sample rate: \(sampleRate), expected 24000")
            return
        }

        let sampleCount = int16Data.count / 2
        guard sampleCount > 0 else { return }

        let frameCount = AVAudioFrameCount(sampleCount)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: playbackFormat, frameCapacity: frameCount)
        else { return }
        buffer.frameLength = frameCount

        if let channelData = buffer.floatChannelData {
            int16Data.withUnsafeBytes { raw in
                let int16Buf = raw.bindMemory(to: Int16.self)
                let dest = channelData[0]
                for i in 0..<sampleCount {
                    dest[i] = Float(int16Buf[i]) / 32768.0
                }
            }
        }

        audioQueue.append(buffer)
        scheduleQueued()
    }

    /// Stop playback immediately and clear the queue (for interrupt).
    func interrupt() {
        audioQueue.removeAll()
        scheduledCount = 0
        playerNode.stop()
        isPlaying = false
    }

    /// Start the audio engine if needed.
    func ensureEngineRunning() throws {
        guard !isEngineRunning else { return }
        engine.prepare()
        try engine.start()
        isEngineRunning = true
    }

    /// Stop the audio engine.
    func stopEngine() {
        playerNode.stop()
        engine.stop()
        isEngineRunning = false
        isPlaying = false
        scheduledCount = 0
        audioQueue.removeAll()
    }

    // MARK: - Private

    /// Schedule all queued buffers at once for gapless playback.
    private func scheduleQueued() {
        guard !audioQueue.isEmpty else { return }

        do {
            try ensureEngineRunning()
        } catch {
            print("[AudioPlayback] Engine start error: \(error)")
            return
        }

        if !isPlaying {
            playerNode.play()
            isPlaying = true
        }

        // Schedule all pending buffers
        while !audioQueue.isEmpty {
            let buffer = audioQueue.removeFirst()
            scheduledCount += 1
            playerNode.scheduleBuffer(buffer) { [weak self] in
                Task { @MainActor in
                    guard let self else { return }
                    self.scheduledCount -= 1
                    if self.scheduledCount <= 0 && self.audioQueue.isEmpty {
                        self.scheduledCount = 0
                        self.isPlaying = false
                        self.onPlaybackComplete?()
                    }
                }
            }
        }
    }
}
