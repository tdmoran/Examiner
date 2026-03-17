import Foundation

enum VoiceState: Sendable {
    case idle
    case listening
    case processing
    case speaking

    var label: String {
        switch self {
        case .idle: "Ready"
        case .listening: "Listening..."
        case .processing: "Thinking..."
        case .speaking: "Speaking..."
        }
    }
}
