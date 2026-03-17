import SwiftUI

/// Full-width waveform that shows during recording — a rolling sound wave.
struct LiveWaveform: View {
    let levels: [CGFloat] // Recent audio levels (0.0 - 1.0), newest last
    let isActive: Bool
    let color: Color

    private let barCount = 40
    private let barWidth: CGFloat = 4
    private let barSpacing: CGFloat = 2
    private let maxHeight: CGFloat = 48

    var body: some View {
        HStack(spacing: barSpacing) {
            ForEach(0..<barCount, id: \.self) { index in
                RoundedRectangle(cornerRadius: barWidth / 2)
                    .fill(barColor(for: index))
                    .frame(width: barWidth, height: barHeight(for: index))
                    .animation(
                        .easeOut(duration: 0.08),
                        value: levelForBar(index)
                    )
            }
        }
        .frame(height: maxHeight)
        .padding(.horizontal, 16)
        .opacity(isActive ? 1.0 : 0.0)
        .animation(.easeInOut(duration: 0.25), value: isActive)
    }

    private func levelForBar(_ index: Int) -> CGFloat {
        // Map bar index to levels array (levels may be shorter than barCount)
        guard !levels.isEmpty else { return 0 }
        let levelsOffset = max(0, levels.count - barCount)
        let levelIndex = levelsOffset + index
        guard levelIndex >= 0, levelIndex < levels.count else { return 0 }
        return levels[levelIndex]
    }

    private func barHeight(for index: Int) -> CGFloat {
        guard isActive else { return 2 }
        let level = levelForBar(index)
        return max(2, level * maxHeight)
    }

    private func barColor(for index: Int) -> Color {
        let level = levelForBar(index)
        // Brighter when louder
        return color.opacity(0.4 + level * 0.6)
    }
}

/// Real-time audio level visualization with animated bars.
struct WaveformView: View {
    let audioLevel: CGFloat // 0.0 - 1.0
    let isActive: Bool
    let color: Color

    private let barCount = 5
    private let barWidth: CGFloat = 3
    private let barSpacing: CGFloat = 2
    private let maxHeight: CGFloat = 20

    var body: some View {
        HStack(spacing: barSpacing) {
            ForEach(0..<barCount, id: \.self) { index in
                RoundedRectangle(cornerRadius: barWidth / 2)
                    .fill(color)
                    .frame(width: barWidth, height: barHeight(for: index))
                    .animation(
                        .easeInOut(duration: 0.1)
                            .delay(Double(index) * 0.02),
                        value: audioLevel
                    )
            }
        }
        .frame(height: maxHeight)
        .opacity(isActive ? 1.0 : 0.3)
        .animation(.easeInOut(duration: 0.2), value: isActive)
    }

    private func barHeight(for index: Int) -> CGFloat {
        guard isActive else { return 3 }
        let centerDistance = abs(CGFloat(index) - CGFloat(barCount - 1) / 2.0)
        let normalizedDistance = centerDistance / (CGFloat(barCount - 1) / 2.0)
        let baseScale = 1.0 - normalizedDistance * 0.4
        let level = max(0.15, audioLevel * baseScale)
        return max(3, level * maxHeight)
    }
}

/// Compact inline waveform for the status bar.
struct MiniWaveform: View {
    let audioLevel: CGFloat
    let isActive: Bool
    let color: Color

    private let barCount = 3
    private let barWidth: CGFloat = 2
    private let maxHeight: CGFloat = 12

    var body: some View {
        HStack(spacing: 1.5) {
            ForEach(0..<barCount, id: \.self) { index in
                RoundedRectangle(cornerRadius: 1)
                    .fill(color)
                    .frame(width: barWidth, height: miniBarHeight(for: index))
                    .animation(
                        .easeInOut(duration: 0.08)
                            .delay(Double(index) * 0.015),
                        value: audioLevel
                    )
            }
        }
        .frame(height: maxHeight)
    }

    private func miniBarHeight(for index: Int) -> CGFloat {
        guard isActive else { return 2 }
        let pattern: [CGFloat] = [0.6, 1.0, 0.7]
        let scale = pattern[index]
        return max(2, audioLevel * scale * maxHeight)
    }
}
