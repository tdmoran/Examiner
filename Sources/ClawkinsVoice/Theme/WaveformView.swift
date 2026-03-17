import SwiftUI

/// A single oscilloscope line — amplitude-modulated sine wave, like a real scope trace.
struct LiveWaveform: View {
    let levels: [CGFloat] // Recent audio levels (0.0 - 1.0), newest last
    let isActive: Bool
    let color: Color

    private let maxHeight: CGFloat = 50
    /// How many sine wave cycles fit across the full width.
    private let frequency: CGFloat = 12

    var body: some View {
        Canvas { context, size in
            let midY = size.height / 2
            let width = size.width

            guard levels.count >= 2 else {
                var flat = Path()
                flat.move(to: CGPoint(x: 0, y: midY))
                flat.addLine(to: CGPoint(x: width, y: midY))
                context.stroke(flat, with: .color(color.opacity(0.3)), lineWidth: 1)
                return
            }

            // Draw a sine wave whose amplitude is modulated by the level history.
            // Each pixel-step along x samples the sine and scales by interpolated level.
            let steps = Int(width)
            var line = Path()

            for i in 0...steps {
                let x = CGFloat(i)
                let t = x / width // 0..1 across the view

                // Interpolate amplitude from levels array at position t
                let levelPos = t * CGFloat(levels.count - 1)
                let lo = Int(levelPos)
                let hi = min(lo + 1, levels.count - 1)
                let frac = levelPos - CGFloat(lo)
                let amplitude = (levels[lo] * (1 - frac) + levels[hi] * frac) * maxHeight * 0.45

                // Sine oscillation
                let phase = t * frequency * 2 * .pi
                let y = midY + sin(phase) * amplitude

                if i == 0 {
                    line.move(to: CGPoint(x: x, y: y))
                } else {
                    line.addLine(to: CGPoint(x: x, y: y))
                }
            }

            // Subtle glow
            context.stroke(line, with: .color(color.opacity(0.2)), lineWidth: 3)

            // Main line — fine
            context.stroke(line, with: .color(color), lineWidth: 1.2)
        }
        .frame(height: maxHeight)
        .padding(.horizontal, 16)
        .opacity(isActive ? 1.0 : 0.0)
        .animation(.easeInOut(duration: 0.25), value: isActive)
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
