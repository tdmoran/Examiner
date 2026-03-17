import SwiftUI

/// A single oscilloscope line that traces audio amplitude over time.
struct LiveWaveform: View {
    let levels: [CGFloat] // Recent audio levels (0.0 - 1.0), newest last
    let isActive: Bool
    let color: Color

    private let maxHeight: CGFloat = 60

    var body: some View {
        Canvas { context, size in
            let midY = size.height / 2

            guard levels.count >= 2 else {
                // Flat line when no data
                var flat = Path()
                flat.move(to: CGPoint(x: 0, y: midY))
                flat.addLine(to: CGPoint(x: size.width, y: midY))
                context.stroke(flat, with: .color(color.opacity(0.3)), lineWidth: 1.5)
                return
            }

            let pointCount = levels.count
            let stepX = size.width / CGFloat(max(1, pointCount - 1))

            // Build points — alternate above/below center to create a true oscilloscope wave
            var points: [CGPoint] = []
            for i in 0..<pointCount {
                let x = CGFloat(i) * stepX
                let amplitude = levels[i] * maxHeight * 0.45
                // Alternate sign to create wave oscillation
                let sign: CGFloat = i % 2 == 0 ? -1 : 1
                points.append(CGPoint(x: x, y: midY + sign * amplitude))
            }

            // Draw smooth curve through points
            var line = Path()
            line.move(to: points[0])
            for i in 0..<points.count - 1 {
                let current = points[i]
                let next = points[i + 1]
                let controlX = (current.x + next.x) / 2
                line.addCurve(
                    to: next,
                    control1: CGPoint(x: controlX, y: current.y),
                    control2: CGPoint(x: controlX, y: next.y)
                )
            }

            // Glow effect — wider, dimmer stroke behind
            context.stroke(line, with: .color(color.opacity(0.25)), lineWidth: 6)

            // Main line
            context.stroke(line, with: .color(color), lineWidth: 2)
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
