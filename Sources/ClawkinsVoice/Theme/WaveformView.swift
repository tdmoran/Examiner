import SwiftUI

/// Smooth wavy lines that trace audio amplitude — symmetric above and below center.
struct LiveWaveform: View {
    let levels: [CGFloat] // Recent audio levels (0.0 - 1.0), newest last
    let isActive: Bool
    let color: Color

    private let maxHeight: CGFloat = 60

    var body: some View {
        Canvas { context, size in
            let midY = size.height / 2

            guard levels.count >= 2 else {
                var flat = Path()
                flat.move(to: CGPoint(x: 0, y: midY))
                flat.addLine(to: CGPoint(x: size.width, y: midY))
                context.stroke(flat, with: .color(color.opacity(0.3)), lineWidth: 1.5)
                return
            }

            let pointCount = levels.count
            let stepX = size.width / CGFloat(max(1, pointCount - 1))

            // Generate points: amplitude creates symmetric wave above and below center
            var topPoints: [CGPoint] = []
            var bottomPoints: [CGPoint] = []
            for i in 0..<pointCount {
                let x = CGFloat(i) * stepX
                let amplitude = levels[i] * maxHeight * 0.45
                topPoints.append(CGPoint(x: x, y: midY - amplitude))
                bottomPoints.append(CGPoint(x: x, y: midY + amplitude))
            }

            // Draw top line
            let topStroke = smoothPath(through: topPoints)
            context.stroke(topStroke, with: .color(color.opacity(0.9)), lineWidth: 2)

            // Draw bottom line
            let bottomStroke = smoothPath(through: bottomPoints)
            context.stroke(bottomStroke, with: .color(color.opacity(0.9)), lineWidth: 2)

            // Subtle fill between the two lines
            let bottomReversed = Array(bottomPoints.reversed())
            var filled = topStroke
            if let firstBottom = bottomReversed.first {
                filled.addLine(to: firstBottom)
            }
            for i in 0..<bottomReversed.count - 1 {
                let current = bottomReversed[i]
                let next = bottomReversed[i + 1]
                let controlX = (current.x + next.x) / 2
                filled.addCurve(
                    to: next,
                    control1: CGPoint(x: controlX, y: current.y),
                    control2: CGPoint(x: controlX, y: next.y)
                )
            }
            filled.closeSubpath()

            context.fill(filled, with: .color(color.opacity(0.1)))
        }
        .frame(height: maxHeight)
        .padding(.horizontal, 16)
        .opacity(isActive ? 1.0 : 0.0)
        .animation(.easeInOut(duration: 0.25), value: isActive)
    }

    private func smoothPath(through points: [CGPoint]) -> Path {
        var path = Path()
        guard points.count >= 2 else { return path }
        path.move(to: points[0])
        for i in 0..<points.count - 1 {
            let current = points[i]
            let next = points[i + 1]
            let controlX = (current.x + next.x) / 2
            path.addCurve(
                to: next,
                control1: CGPoint(x: controlX, y: current.y),
                control2: CGPoint(x: controlX, y: next.y)
            )
        }
        return path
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
