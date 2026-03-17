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

        let lines = content.components(separatedBy: .newlines)
        let name = extractField(from: lines, key: "Name") ?? "Clawkins"
        let creature = extractField(from: lines, key: "Creature")
        let vibe = extractField(from: lines, key: "Vibe")

        // Build tagline from available fields
        let tagline = creature ?? vibe ?? "Voice Assistant"

        return Persona(
            name: name,
            tagline: tagline,
            identity: content
        )
    }

    /// Extract a markdown field like "- **Key:** Value" or "**Key:** Value"
    private static func extractField(from lines: [String], key: String) -> String? {
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            // Match patterns like "- **Name:** Clawkins" or "**Name:** Clawkins"
            let patterns = [
                "- **\(key):** ",
                "- **\(key):**",
                "**\(key):** ",
                "**\(key):**",
            ]
            for pattern in patterns {
                if trimmed.hasPrefix(pattern) {
                    let value = String(trimmed.dropFirst(pattern.count))
                        .trimmingCharacters(in: .whitespaces)
                    if !value.isEmpty {
                        return value
                    }
                }
            }
        }
        return nil
    }
}
