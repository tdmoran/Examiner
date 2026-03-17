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
    var persona: PersonaLoader.Persona = .fallback
    var settings = AppSettings.load()
    var showSettings = false

    // MARK: - Managers

    private var webSocket: WebSocketManager?
    private let audioCapture = AudioCaptureManager()
    private let audioPlayback = AudioPlaybackManager()
    private let hotkeyService = HotkeyService()

    // MARK: - Private State

    private var recordingStartTime: Date?
    private let minimumRecordingDuration: TimeInterval = 0.5
    private var pendingTranscript: String = ""

    init() {
        setupAudioCapture()
        setupPlaybackCallback()
        setupHotkey()
        persona = PersonaLoader.load()

        if settings.autoConnect {
            connect()
        }
    }

    /// Call before the view model goes away to clean up resources.
    func tearDown() {
        hotkeyService.stop()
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

    // MARK: - Voice

    func startListening() {
        guard connectionState.isConnected else { return }
        guard voiceState == .idle || voiceState == .speaking else { return }

        // Interrupt any current playback
        if voiceState == .speaking {
            audioPlayback.interrupt()
        }

        do {
            print("[VM] startListening: calling startCapture...")
            try audioCapture.startCapture()
            print("[VM] startListening: capture started OK")
            voiceState = .listening
            recordingStartTime = Date()
            pendingTranscript = ""
            audioChunkCount = 0
            audioLevelHistory.removeAll()
            webSocket?.send(.startListening)
        } catch {
            print("[VM] startListening ERROR: \(error)")
            connectionState = .error(error.localizedDescription)
        }
    }

    func stopListening() {
        guard voiceState == .listening else { return }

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

    private var audioChunkCount = 0

    private func setupAudioCapture() {
        audioCapture.onAudioBuffer = { [weak self] samples in
            let base64 = Base64Audio.encodeFloat32Samples(samples)

            let sumOfSquares = samples.reduce(Float(0)) { $0 + $1 * $1 }
            let rms = sqrt(sumOfSquares / Float(max(1, samples.count)))
            let normalized = CGFloat(min(1.0, rms * 8.0))

            let sampleCount = samples.count

            // Dispatch all actor-isolated access to MainActor
            Task { @MainActor [weak self] in
                guard let self else { return }
                // Debug: log first few chunks
                if self.audioChunkCount < 5 {
                    print("[AudioCapture] chunk \(self.audioChunkCount): \(sampleCount) samples, rms=\(rms)")
                }
                self.audioChunkCount += 1
                self.audioLevel = normalized
                self.audioLevelHistory.append(normalized)
                if self.audioLevelHistory.count > Self.maxHistoryLength {
                    self.audioLevelHistory.removeFirst(
                        self.audioLevelHistory.count - Self.maxHistoryLength
                    )
                }
                self.webSocket?.send(.audio(base64: base64))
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

    private func setupHotkey() {
        hotkeyService.onKeyDown = { [weak self] in
            self?.startListening()
        }
        hotkeyService.onKeyUp = { [weak self] in
            self?.stopListening()
        }
        // Disabled for now — ad-hoc codesigning causes repeated accessibility prompts
        // hotkeyService.start()
    }

    private func finishListening() {
        audioCapture.stopCapture()
        voiceState = .processing
        audioLevel = 0
        webSocket?.send(.stopListening)

        // Safety timeout — if server doesn't respond within 15s, reset to idle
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
    }

    func webSocketDidDisconnect(error: (any Error)?) {
        if let error {
            connectionState = .error(error.localizedDescription)
        } else {
            connectionState = .disconnected
        }
        voiceState = .idle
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
                    // Empty transcript — nothing was said, go back to idle
                    voiceState = .idle
                    audioLevel = 0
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
