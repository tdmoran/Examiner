import Foundation

enum MessageRole: String, Codable, Sendable {
    case user
    case assistant
}

struct Message: Identifiable, Codable, Sendable {
    let id: UUID
    let role: MessageRole
    let text: String
    let timestamp: Date

    init(role: MessageRole, text: String) {
        self.id = UUID()
        self.role = role
        self.text = text
        self.timestamp = Date()
    }
}
