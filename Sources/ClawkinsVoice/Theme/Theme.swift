import SwiftUI

enum Theme {
    // MARK: - Colors (Dark Glassmorphism)

    static let background = Color(red: 0.06, green: 0.06, blue: 0.10)
    static let surfaceDark = Color(red: 0.10, green: 0.10, blue: 0.16)
    static let surfaceLight = Color(red: 0.14, green: 0.14, blue: 0.22)

    // Clawkins accent colors
    static let pawOrange = Color(red: 0.95, green: 0.55, blue: 0.20)
    static let clawBlue = Color(red: 0.30, green: 0.55, blue: 0.95)
    static let speakingGreen = Color(red: 0.25, green: 0.85, blue: 0.45)
    static let errorRed = Color(red: 0.91, green: 0.30, blue: 0.24)

    // Text
    static let textPrimary = Color(red: 0.94, green: 0.94, blue: 0.96)
    static let textSecondary = Color(red: 0.94, green: 0.94, blue: 0.96).opacity(0.6)
    static let textMuted = Color(red: 0.94, green: 0.94, blue: 0.96).opacity(0.35)

    // MARK: - Gradients

    static let orangeGradient = LinearGradient(
        colors: [pawOrange, Color(red: 0.90, green: 0.40, blue: 0.15)],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )

    static let blueGradient = LinearGradient(
        colors: [clawBlue, Color(red: 0.20, green: 0.40, blue: 0.80)],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )

    static let greenGradient = LinearGradient(
        colors: [speakingGreen, Color(red: 0.15, green: 0.65, blue: 0.35)],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )

    static let backgroundGradient = LinearGradient(
        colors: [background, Color(red: 0.04, green: 0.04, blue: 0.08)],
        startPoint: .top, endPoint: .bottom
    )

    // MARK: - Font Helpers

    static let headlineFont = Font.system(size: 16, weight: .semibold)
    static let bodyFont = Font.system(size: 14)
    static let captionFont = Font.system(size: 12)
}
