import SwiftUI

/// A smooth, wavy line that traces audio amplitude over time — like an oscilloscope.
struct LiveWaveform: View {
    let levels: [CGFloat] // Recent audio levels (0.0 - 1.0), newest last
    let isActive: Bool
    let color: Color

    private let maxHeight: CGFloat = 60

    var body: some View {
        Canvas { context, size in
            guard levels.count >= 2 else { return }

            let midY = size.height / 2
            let pointCount = levels.count
            let stepX = size.width / CGFloat(max(1, pointCount - 1))

            // Build smooth wave path using catmull-rom style control points
            var topPath = Path()

            // Generate points: amplitude creates symmetric wave above and below center
            var points: [(top: CGPoint, bottom: CGPoint)] = []
            for i in 0..<pointCount {
                let x = CGFloat(i) * stepX
                let amplitude = levels[i] * maxHeight * 0.45
                points.append((
                    top: CGPoint(x: x, y: midY - amplitude),
                    bottom: CGPoint(x: x, y: midY + amplitude)
                ))
            }

            // Smooth top curve
            topPath.move(to: points[0].top)
            for i in 0..<points.count - 1 {
                let current = points[i].top
                let next = points[i + 1].top
                let controlX = (current.x + next.x) / 2
                topPath.addCurve(
                    to: next,
                    control1: CGPoint(x: controlX, y: current.y),
                    control2: CGPoint(x: controlX, y: next.y)
                )
            }

            // Continue path along bottom curve (reversed) to form a filled shape
            let lastTop = points[points.count - 1]
            topPath.addLine(to: lastTop.bottom)

            for i in stride(from: points.count - 1, through: 1, by: -1) {
                let current = points[i].bottom
                let prev = points[i - 1].bottom
                let controlX = (current.x + prev.x) / 2
                topPath.addCurve(
                    to: prev,
                    control1: CGPoint(x: controlX, y: current.y),
                    control2: CGPoint(x: controlX, y: prev.y)
                )
            }
            topPath.closeSubpath()

            // Draw filled shape with gradient
            let gradient = Gradient(colors: [
                color.opacity(0.5),
                color.opacity(0.2),
            ])
            context.fill(
                topPath,
                with: .linearGradient(
                    gradient,
                    startPoint: CGPoint(x: 0, y: midY - maxHeight * 0.4),
                    endPoint: CGPoint(x: 0, y: midY + maxHeight * 0.4)
                )
            )

            // Draw the outline strokes (top and bottom lines)
            var topStroke = Path()
            topStroke.move(to: points[0].top)
            for i in 0..<points.count - 1 {
                let current = points[i].top
                let next = points[i + 1].top
                let controlX = (current.x + next.x) / 2
                topStroke.addCurve(
                    to: next,
                    control1: CGPoint(x: controlX, y: current.y),
                    control2: CGPoint(x: controlX, y: next.y)
                )
            }

            var bottomStroke = Path()
            bottomStroke.move(to: points[0].bottom)
            for i in 0..<points.count - 1 {
                let current = points[i].bottom
                let next = points[i + 1].bottom
                let controlX = (current.x + next.x) / 2
                bottomStroke.addCurve(
                    to: next,
                    control1: CGPoint(x: controlX, y: current.y),
                    control2: CGPoint(x: controlX, y: next.y)
                )
            }

            context.stroke(topStroke, with: .color(color.opacity(0.9)), lineWidth: 2)
            context.stroke(bottomStroke, with: .color(color.opacity(0.9)), lineWidth: 2)

            // Center line (subtle)
            var centerLine = Path()
            centerLine.move(to: CGPoint(x: 0, y: midY))
            centerLine.addLine(to: CGPoint(x: size.width, y: midY))
            context.stroke(centerLine, with: .color(color.opacity(0.15)), lineWidth: 1)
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
