import Foundation

// MARK: - Client Messages (Codable, safe JSON encoding)

private struct AudioPayload: Encodable {
    let type = "audio"
    let data: String
}

private struct TextPayload: Encodable {
    let type = "text_message"
    let text: String
}

private struct SimplePayload: Encodable {
    let type: String
}

/// Messages sent from client to server.
enum ClientMessage: Sendable {
    case startListening
    case stopListening
    case audio(base64: String)
    case textMessage(text: String)
    case ping

    private static let encoder = JSONEncoder()

    func toJSON() -> String {
        let data: Data? = switch self {
        case .startListening:
            try? Self.encoder.encode(SimplePayload(type: "start_listening"))
        case .stopListening:
            try? Self.encoder.encode(SimplePayload(type: "stop_listening"))
        case .audio(let base64):
            try? Self.encoder.encode(AudioPayload(data: base64))
        case .textMessage(let text):
            try? Self.encoder.encode(TextPayload(text: text))
        case .ping:
            try? Self.encoder.encode(SimplePayload(type: "ping"))
        }
        return data.flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
    }
}

/// Messages received from server.
enum ServerMessage: Sendable {
    case listeningStarted
    case listeningStopped
    case transcript(text: String, isFinal: Bool)
    case responseChunk(text: String)
    case audioChunk(data: Data, sampleRate: Int)
    case responseComplete(text: String)
    case vadStatus(speechDetected: Bool)
    case pong
    case unknown(type: String)
}

/// Delegate protocol for WebSocket events.
@MainActor
protocol WebSocketManagerDelegate: AnyObject {
    func webSocketDidConnect()
    func webSocketDidDisconnect(error: (any Error)?)
    func webSocketDidReceive(message: ServerMessage)
}

/// Manages the URLSessionWebSocketTask connection to the Python voice server.
/// All mutable state is protected by a lock for thread safety.
final class WebSocketManager: NSObject, @unchecked Sendable {
    private let serverURL: String
    private let lock = NSLock()
    private var _task: URLSessionWebSocketTask?
    private var _session: URLSession?
    private var _pingTimer: Timer?
    weak var delegate: (any WebSocketManagerDelegate)?

    init(serverURL: String = "ws://localhost:8765/ws") {
        self.serverURL = serverURL
        super.init()
    }

    func connect() {
        guard let url = URL(string: serverURL) else {
            print("[WS] Invalid URL: \(serverURL)")
            Task { @MainActor in
                self.delegate?.webSocketDidDisconnect(
                    error: URLError(.badURL)
                )
            }
            return
        }

        let config = URLSessionConfiguration.default
        config.waitsForConnectivity = true
        let session = URLSession(configuration: config, delegate: self, delegateQueue: nil)
        let task = session.webSocketTask(with: url)

        lock.withLock {
            _session = session
            _task = task
        }

        task.resume()
        startReceiving(task: task)
        startPingTimer()
    }

    func disconnect() {
        stopPingTimer()
        lock.withLock {
            _task?.cancel(with: .goingAway, reason: nil)
            _task = nil
            _session?.invalidateAndCancel()
            _session = nil
        }
    }

    func send(_ message: ClientMessage) {
        let json = message.toJSON()
        let task = lock.withLock { _task }
        task?.send(.string(json)) { error in
            if let error {
                print("[WS] Send error: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Private

    private func startReceiving(task: URLSessionWebSocketTask) {
        task.receive { [weak self] result in
            guard let self else { return }

            switch result {
            case .success(let message):
                switch message {
                case .string(let text):
                    if let parsed = self.parseMessage(text) {
                        Task { @MainActor in
                            self.delegate?.webSocketDidReceive(message: parsed)
                        }
                    }
                case .data:
                    break
                @unknown default:
                    break
                }
                // Continue receiving only if task is still active
                let currentTask = self.lock.withLock { self._task }
                if currentTask === task {
                    self.startReceiving(task: task)
                }

            case .failure(let error):
                Task { @MainActor in
                    self.delegate?.webSocketDidDisconnect(error: error)
                }
            }
        }
    }

    private func parseMessage(_ text: String) -> ServerMessage? {
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let type = json["type"] as? String
        else {
            return nil
        }

        switch type {
        case "listening_started":
            return .listeningStarted
        case "listening_stopped":
            return .listeningStopped
        case "transcript":
            let text = json["text"] as? String ?? ""
            let isFinal = json["final"] as? Bool ?? false
            return .transcript(text: text, isFinal: isFinal)
        case "response_chunk":
            let text = json["text"] as? String ?? ""
            return .responseChunk(text: text)
        case "audio_chunk":
            guard let base64 = json["data"] as? String,
                  let audioData = Data(base64Encoded: base64)
            else { return nil }
            let sampleRate = json["sample_rate"] as? Int ?? 24000
            return .audioChunk(data: audioData, sampleRate: sampleRate)
        case "response_complete":
            let text = json["text"] as? String ?? ""
            return .responseComplete(text: text)
        case "vad_status":
            let detected = json["speech_detected"] as? Bool ?? false
            return .vadStatus(speechDetected: detected)
        case "pong":
            return .pong
        default:
            return .unknown(type: type)
        }
    }

    private func startPingTimer() {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            let timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
                self?.send(.ping)
            }
            self.lock.withLock { self._pingTimer = timer }
        }
    }

    private func stopPingTimer() {
        let timer = lock.withLock { () -> Timer? in
            let t = _pingTimer
            _pingTimer = nil
            return t
        }
        if Thread.isMainThread {
            timer?.invalidate()
        } else {
            DispatchQueue.main.async { timer?.invalidate() }
        }
    }
}

// MARK: - URLSessionWebSocketDelegate

extension WebSocketManager: URLSessionWebSocketDelegate {
    nonisolated func urlSession(
        _ session: URLSession,
        webSocketTask: URLSessionWebSocketTask,
        didOpenWithProtocol protocol: String?
    ) {
        Task { @MainActor in
            self.delegate?.webSocketDidConnect()
        }
    }

    nonisolated func urlSession(
        _ session: URLSession,
        webSocketTask: URLSessionWebSocketTask,
        didCloseWith closeCode: URLSessionWebSocketTask.CloseCode,
        reason: Data?
    ) {
        Task { @MainActor in
            self.delegate?.webSocketDidDisconnect(error: nil)
        }
    }
}
