import Foundation

enum TextCleaner {
    // MARK: - Precompiled Regexes

    private static let codeBlockRegex = try! NSRegularExpression(pattern: "```[\\s\\S]*?```")
    private static let inlineCodeRegex = try! NSRegularExpression(pattern: "`([^`]+)`")
    private static let headersRegex = try! NSRegularExpression(pattern: "(?m)^#{1,6}\\s*")
    private static let boldStarRegex = try! NSRegularExpression(pattern: "\\*\\*([^*]+)\\*\\*")
    private static let italicStarRegex = try! NSRegularExpression(pattern: "\\*([^*]+)\\*")
    private static let boldUnderRegex = try! NSRegularExpression(pattern: "__([^_]+)__")
    private static let italicUnderRegex = try! NSRegularExpression(pattern: "_([^_]+)_")
    private static let hashtagRegex = try! NSRegularExpression(pattern: "#(\\w+)")
    private static let urlRegex = try! NSRegularExpression(pattern: "https?://\\S+")
    private static let linkRegex = try! NSRegularExpression(pattern: "\\[([^\\]]+)\\]\\([^)]+\\)")
    private static let bulletRegex = try! NSRegularExpression(pattern: "(?m)^\\s*[-\u{2022}]\\s*")
    private static let numberedRegex = try! NSRegularExpression(pattern: "(?m)^\\s*\\d+\\.\\s*")
    private static let multiNewlineRegex = try! NSRegularExpression(pattern: "\\n{2,}")
    private static let singleNewlineRegex = try! NSRegularExpression(pattern: "\\n")
    private static let multiSpaceRegex = try! NSRegularExpression(pattern: "\\s{2,}")

    /// Clean text for TTS rendering — port of Python text_utils.clean_for_speech.
    ///
    /// Removes markdown formatting, URLs, technical emojis, etc.
    /// Converts bullet points to spoken equivalents.
    static func cleanForSpeech(_ text: String) -> String {
        guard !text.isEmpty else { return text }

        var result = text

        result = replace(result, regex: codeBlockRegex, with: " code block omitted ")
        result = replace(result, regex: inlineCodeRegex, with: "$1")
        result = replace(result, regex: headersRegex, with: "")
        result = replace(result, regex: boldStarRegex, with: "$1")
        result = replace(result, regex: italicStarRegex, with: "$1")
        result = replace(result, regex: boldUnderRegex, with: "$1")
        result = replace(result, regex: italicUnderRegex, with: "$1")
        result = replace(result, regex: hashtagRegex, with: "$1")
        result = replace(result, regex: urlRegex, with: "")
        result = replace(result, regex: linkRegex, with: "$1")
        result = replace(result, regex: bulletRegex, with: "Next, ")
        result = replace(result, regex: numberedRegex, with: "")
        result = replace(result, regex: multiNewlineRegex, with: ". ")
        result = replace(result, regex: singleNewlineRegex, with: " ")
        result = replace(result, regex: multiSpaceRegex, with: " ")

        result = result.trimmingCharacters(in: .whitespacesAndNewlines)

        if result.hasSuffix("Next,") {
            result = String(result.dropLast(5)).trimmingCharacters(in: .whitespacesAndNewlines)
        }

        return result
    }

    private static func replace(
        _ string: String,
        regex: NSRegularExpression,
        with replacement: String
    ) -> String {
        let range = NSRange(string.startIndex..., in: string)
        return regex.stringByReplacingMatches(in: string, range: range, withTemplate: replacement)
    }
}
