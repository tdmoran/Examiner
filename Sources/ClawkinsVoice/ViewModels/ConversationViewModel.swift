@preconcurrency import AVFoundation
import SwiftUI

/// Main view model that coordinates WebSocket, audio capture, and playback.
///
/// Two modes:
/// - Manual: Press spacebar or tap orb to toggle recording on/off
/// - Continuous: Always listening, VAD auto-detects speech boundaries
@MainActor
@Observable
final class ConversationViewModel {
    // MARK: - State

    var messages: [Message] = []
    var connectionState: ConnectionState = .disconnected
    var voiceState: VoiceState = .idle
    var currentResponseText: String = ""
    var inputText: String = ""
    var speechDetected: Bool = false
    var audioLevel: CGFloat = 0
    var audioLevelHistory: [CGFloat] = Array(repeating: 0, count: 80)
    private static let maxHistoryLength = 80
    private var historyWriteIndex = 0
    private var historyCount = 0
    var micActive: Bool = false
    var continuousMode: Bool = false  // Toggle between manual and continuous
    var persona: PersonaLoader.Persona = .fallback
    var settings = AppSettings.load()
    var showSettings = false

    // MARK: - Managers

    private var webSocket: WebSocketManager?
    private let audioCapture = AudioCaptureManager()
    private let audioPlayback = AudioPlaybackManager()

    // MARK: - Private State

    private var isStreaming = false       // Sending audio to server
    private var hadSpeech = false         // VAD detected speech in current segment
    private var silenceStart: Date?
    private let silenceThreshold: TimeInterval = 1.2
    private var silenceTimer: Task<Void, Never>?
    private var safetyTimeout: Task<Void, Never>?
    private var pendingTranscript: String = ""

    init() {
        setupAudioCapture()
        setupPlaybackCallback()
        persona = PersonaLoader.load()

        if settings.autoConnect {
            connect()
        }
    }

    func tearDown() {
        silenceTimer?.cancel()
        safetyTimeout?.cancel()
        audioCapture.stopCapture()
        webSocket?.disconnect()
        webSocket = nil
    }

    // MARK: - Connection

    func connect() {
        connectionState = .connecting
        webSocket?.disconnect()
        webSocket = nil

        let ws = WebSocketManager(serverURL: settings.serverURL)
        ws.delegate = self
        webSocket = ws
        ws.connect()
    }

    func disconnect() {
        silenceTimer?.cancel()
        webSocket?.disconnect()
        webSocket = nil
        connectionState = .disconnected
        voiceState = .idle
        audioLevel = 0
        isStreaming = false
    }

    // MARK: - Mic

    func startMic() {
        guard !micActive else { return }
        do {
            try audioCapture.startCapture()
            micActive = true
        } catch {
            print("[VM] Mic error: \(error)")
        }
    }

    // MARK: - Mode Toggle

    func setContinuousMode(_ on: Bool) {
        continuousMode = on
        if on {
            // Start continuous listening
            beginContinuousListening()
        } else {
            // Stop if currently streaming in continuous mode
            if isStreaming {
                stopStreaming()
            }
            silenceTimer?.cancel()
            hadSpeech = false
            voiceState = .idle
        }
    }

    // MARK: - Manual Mode (spacebar / orb toggle)

    func toggleRecording() {
        guard !continuousMode else { return } // In continuous mode, orb/space is ignored
        if isStreaming {
            stopManualRecording()
        } else {
            startManualRecording()
        }
    }

    func startManualRecording() {
        guard connectionState.isConnected else { return }
        guard voiceState == .idle || voiceState == .speaking else { return }

        if voiceState == .speaking {
            audioPlayback.interrupt()
        }

        if !micActive { startMic() }

        isStreaming = true
        voiceState = .listening
        pendingTranscript = ""
        webSocket?.send(.startListening)
    }

    func stopManualRecording() {
        guard isStreaming else { return }
        finishListening()
    }

    // MARK: - Continuous Mode

    private func beginContinuousListening() {
        guard connectionState.isConnected else { return }
        if !micActive { startMic() }

        isStreaming = true
        hadSpeech = false
        silenceStart = nil
        silenceTimer?.cancel()
        voiceState = .idle
        pendingTranscript = ""
        webSocket?.send(.startListening)
    }

    private func handleVADStatus(detected: Bool) {
        speechDetected = detected
        guard continuousMode, isStreaming else { return }

        if detected {
            if !hadSpeech {
                hadSpeech = true
                voiceState = .listening
            }
            silenceStart = nil
            silenceTimer?.cancel()
        } else if hadSpeech {
            // Silence after speech — auto-stop after threshold
            if silenceStart == nil {
                silenceStart = Date()
                silenceTimer?.cancel()
                silenceTimer = Task { [weak self] in
                    try? await Task.sleep(for: .seconds(self?.silenceThreshold ?? 1.2))
                    guard let self, self.hadSpeech, self.isStreaming, self.continuousMode
                    else { return }
                    self.finishListening()
                }
            }
        }
    }

    // MARK: - Text Input

    func sendText() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, connectionState.isConnected else { return }

        if isStreaming { stopStreaming() }
        if voiceState == .speaking {
            audioPlayback.interrupt()
        }

        messages.append(Message(role: .user, text: text))
        inputText = ""
        currentResponseText = ""
        voiceState = .processing

        webSocket?.send(.textMessage(text: text))
    }

    // MARK: - Settings

    func applySettings(_ newSettings: AppSettings) {
        settings = newSettings
        if connectionState.isConnected {
            connect()
        }
    }

    // MARK: - Private

    private func setupAudioCapture() {
        audioCapture.onAudioBuffer = { [weak self] samples in
            let base64 = Base64Audio.encodeFloat32Samples(samples)

            let sumOfSquares = samples.reduce(Float(0)) { $0 + $1 * $1 }
            let rms = sqrt(sumOfSquares / Float(max(1, samples.count)))
            let normalized = CGFloat(min(1.0, rms * 8.0))

            Task { @MainActor [weak self] in
                guard let self else { return }
                self.audioLevel = normalized
                // O(1) ring buffer write
                self.audioLevelHistory[self.historyWriteIndex] = normalized
                self.historyWriteIndex = (self.historyWriteIndex + 1) % Self.maxHistoryLength
                self.historyCount = min(self.historyCount + 1, Self.maxHistoryLength)
            }

            // Send audio off the main thread — WebSocket send is thread-safe
            Task { [weak self] in
                guard let self else { return }
                // Read isStreaming/webSocket on MainActor quickly, then send
                let (streaming, ws) = await MainActor.run { (self.isStreaming, self.webSocket) }
                if streaming {
                    ws?.send(.audio(base64: base64))
                }
            }
        }
    }

    /// Returns audio level history in chronological order (oldest first).
    var orderedAudioLevelHistory: [CGFloat] {
        guard historyCount > 0 else { return [] }
        if historyCount < Self.maxHistoryLength {
            return Array(audioLevelHistory.prefix(historyCount))
        }
        // Ring buffer is full — read from writeIndex to end, then start to writeIndex
        return Array(audioLevelHistory[historyWriteIndex...])
            + Array(audioLevelHistory[..<historyWriteIndex])
    }

    private func setupPlaybackCallback() {
        audioPlayback.onPlaybackComplete = { [weak self] in
            guard let self else { return }
            if self.voiceState == .speaking {
                self.voiceState = .idle
                // In continuous mode, auto-restart listening after AI finishes
                if self.continuousMode {
                    self.beginContinuousListening()
                }
            }
        }
    }

    /// Stop streaming audio to server without changing mic state.
    private func stopStreaming() {
        silenceTimer?.cancel()
        isStreaming = false
        hadSpeech = false
        silenceStart = nil
        webSocket?.send(.stopListening)
    }

    private func finishListening() {
        silenceTimer?.cancel()
        isStreaming = false
        hadSpeech = false
        silenceStart = nil
        voiceState = .processing
        webSocket?.send(.stopListening)

        // Cancellable safety timeout
        safetyTimeout?.cancel()
        safetyTimeout = Task { [weak self] in
            try? await Task.sleep(for: .seconds(15))
            guard let self, !Task.isCancelled, self.voiceState == .processing else { return }
            self.voiceState = .idle
            if self.continuousMode {
                self.beginContinuousListening()
            }
        }
    }
}

// MARK: - WebSocketManagerDelegate

extension ConversationViewModel: WebSocketManagerDelegate {
    func webSocketDidConnect() {
        connectionState = .connected
        startMic()
        if continuousMode {
            beginContinuousListening()
        }
    }

    func webSocketDidDisconnect(error: (any Error)?) {
        if let error {
            connectionState = .error(error.localizedDescription)
        } else {
            connectionState = .disconnected
        }
        voiceState = .idle
        isStreaming = false
        audioLevel = 0
    }

    func webSocketDidReceive(message: ServerMessage) {
        handleServerMessage(message)
    }
}

// MARK: - Server Message Handling

extension ConversationViewModel {
    private func handleServerMessage(_ message: ServerMessage) {
        switch message {
        case .listeningStarted:
            break

        case .listeningStopped:
            break

        case .transcript(let text, let isFinal):
            if isFinal {
                let finalText = pendingTranscript + text
                pendingTranscript = ""
                if !finalText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    messages.append(Message(role: .user, text: finalText))
                } else {
                    // Empty transcript — restart if continuous
                    voiceState = .idle
                    if continuousMode {
                        beginContinuousListening()
                    }
                }
            } else {
                pendingTranscript += text
            }
            currentResponseText = ""

        case .responseChunk(let text):
            safetyTimeout?.cancel()
            currentResponseText += text
            voiceState = .speaking

        case .audioChunk(let data, let sampleRate):
            voiceState = .speaking
            do {
                try audioPlayback.ensureEngineRunning()
            } catch {
                print("[VM] Playback engine error: \(error)")
            }
            audioPlayback.enqueue(int16Data: data, sampleRate: sampleRate)

        case .responseComplete(let text):
            if !text.isEmpty {
                messages.append(Message(role: .assistant, text: text))
            }
            currentResponseText = ""
            // If no audio, restart now (otherwise playback completion restarts)
            if voiceState != .speaking && continuousMode {
                beginContinuousListening()
            }

        case .vadStatus(let detected):
            handleVADStatus(detected: detected)

        case .pong:
            break

        case .unknown:
            break
        }
    }
}
