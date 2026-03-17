import Foundation

/// Loads Clawkins persona info from ~/.openclaw/workspace/ for display in the UI.
enum PersonaLoader {
    struct Persona: Sendable {
        let name: String
        let tagline: String
        let identity: String

        static let fallback = Persona(
            name: "Clawkins",
            tagline: "Voice Assistant",
            identity: ""
        )
    }

    /// Load persona from IDENTITY.md in the OpenClaw workspace.
    static func load() -> Persona {
        let workspace = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".openclaw/workspace")

        let identityPath = workspace.appendingPathComponent("IDENTITY.md")

        guard let content = try? String(contentsOf: identityPath, encoding: .utf8),
              !content.isEmpty
        else {
            return .fallback
        }

        // Extract name from first heading or first line
        let lines = content.components(separatedBy: .newlines)
        let name = extractName(from: lines)
        let tagline = extractTagline(from: lines)

        return Persona(
            name: name,
            tagline: tagline,
            identity: content
        )
    }

    private static func extractName(from lines: [String]) -> String {
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("# ") {
                return String(trimmed.dropFirst(2)).trimmingCharacters(in: .whitespaces)
            }
        }
        return "Clawkins"
    }

    private static func extractTagline(from lines: [String]) -> String {
        // Look for a line after the heading that serves as a subtitle
        var foundHeading = false
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("# ") {
                foundHeading = true
                continue
            }
            if foundHeading && !trimmed.isEmpty {
                // Use first non-empty line after heading as tagline
                let cleaned = trimmed
                    .replacingOccurrences(of: "**", with: "")
                    .replacingOccurrences(of: "*", with: "")
                if cleaned.count < 80 {
                    return cleaned
                }
            }
        }
        return "Voice Assistant"
    }
}
