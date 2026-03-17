@preconcurrency import AVFoundation
import SwiftUI

/// Main view model that coordinates WebSocket, audio capture, and playback.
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
    var audioLevelHistory: [CGFloat] = []
    private static let maxHistoryLength = 80
    var micActive: Bool = false  // Whether mic is capturing (always on)
    var persona: PersonaLoader.Persona = .fallback
    var settings = AppSettings.load()
    var showSettings = false

    // MARK: - Managers

    private var webSocket: WebSocketManager?
    private let audioCapture = AudioCaptureManager()
    private let audioPlayback = AudioPlaybackManager()

    // MARK: - Private State

    private var recordingStartTime: Date?
    private let minimumRecordingDuration: TimeInterval = 0.5
    private var pendingTranscript: String = ""
    private var isRecording = false  // Whether we're sending audio to server

    init() {
        setupAudioCapture()
        setupPlaybackCallback()
        persona = PersonaLoader.load()

        if settings.autoConnect {
            connect()
        }
    }

    func tearDown() {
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
        webSocket?.disconnect()
        webSocket = nil
        connectionState = .disconnected
        voiceState = .idle
        audioLevel = 0
    }

    // MARK: - Always-on Mic

    /// Start the mic for waveform visualization. Called once when connected.
    func startMic() {
        guard !micActive else { return }
        do {
            try audioCapture.startCapture()
            micActive = true
        } catch {
            print("[VM] Mic start error: \(error)")
        }
    }

    /// Stop the mic (on disconnect or teardown).
    func stopMic() {
        audioCapture.stopCapture()
        micActive = false
        audioLevel = 0
        audioLevelHistory.removeAll()
    }

    // MARK: - Voice (spacebar toggle)

    /// Toggle recording on/off. Spacebar triggers this.
    func toggleRecording() {
        if isRecording {
            stopListening()
        } else {
            startListening()
        }
    }

    func startListening() {
        guard connectionState.isConnected else { return }
        guard voiceState == .idle || voiceState == .speaking else { return }

        // Interrupt any current playback
        if voiceState == .speaking {
            audioPlayback.interrupt()
        }

        // Mic is already running — just start sending to server
        if !micActive {
            startMic()
        }

        isRecording = true
        voiceState = .listening
        recordingStartTime = Date()
        pendingTranscript = ""
        webSocket?.send(.startListening)
    }

    func stopListening() {
        guard voiceState == .listening, isRecording else { return }

        // Enforce minimum recording duration
        if let start = recordingStartTime,
           Date().timeIntervalSince(start) < minimumRecordingDuration
        {
            let remaining = minimumRecordingDuration - Date().timeIntervalSince(start)
            Task { [weak self] in
                try? await Task.sleep(for: .seconds(remaining))
                guard let self, self.voiceState == .listening else { return }
                self.finishListening()
            }
            return
        }

        finishListening()
    }

    func sendText() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, connectionState.isConnected else { return }

        if voiceState == .speaking {
            audioPlayback.interrupt()
            voiceState = .idle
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
            let sumOfSquares = samples.reduce(Float(0)) { $0 + $1 * $1 }
            let rms = sqrt(sumOfSquares / Float(max(1, samples.count)))
            let normalized = CGFloat(min(1.0, rms * 8.0))

            // Always encode — we'll decide on MainActor whether to send
            let base64 = Base64Audio.encodeFloat32Samples(samples)

            Task { @MainActor [weak self] in
                guard let self else { return }
                self.audioLevel = normalized
                self.audioLevelHistory.append(normalized)
                if self.audioLevelHistory.count > Self.maxHistoryLength {
                    self.audioLevelHistory.removeFirst(
                        self.audioLevelHistory.count - Self.maxHistoryLength
                    )
                }
                // Only send audio to server when recording
                if self.isRecording {
                    self.webSocket?.send(.audio(base64: base64))
                }
            }
        }
    }

    private func setupPlaybackCallback() {
        audioPlayback.onPlaybackComplete = { [weak self] in
            guard let self else { return }
            if self.voiceState == .speaking {
                self.voiceState = .idle
                self.audioLevel = 0
            }
        }
    }

    private func finishListening() {
        isRecording = false
        voiceState = .processing
        webSocket?.send(.stopListening)

        // Safety timeout
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(15))
            guard let self, self.voiceState == .processing else { return }
            self.voiceState = .idle
        }
    }
}

// MARK: - WebSocketManagerDelegate

extension ConversationViewModel: WebSocketManagerDelegate {
    func webSocketDidConnect() {
        connectionState = .connected
        // Start mic as soon as connected
        startMic()
    }

    func webSocketDidDisconnect(error: (any Error)?) {
        if let error {
            connectionState = .error(error.localizedDescription)
        } else {
            connectionState = .disconnected
        }
        voiceState = .idle
        isRecording = false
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
                    voiceState = .idle
                }
            } else {
                pendingTranscript += text
            }
            currentResponseText = ""

        case .responseChunk(let text):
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

        case .vadStatus(let detected):
            speechDetected = detected

        case .pong:
            break

        case .unknown:
            break
        }
    }
}
