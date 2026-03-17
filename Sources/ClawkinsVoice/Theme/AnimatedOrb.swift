import SwiftUI

/// A pulsing, animated orb that changes appearance based on voice state.
/// Blue = idle, Orange = listening, Green = speaking, dim orange = processing.
struct AnimatedOrb: View {
    let voiceState: VoiceState
    let audioLevel: CGFloat // 0.0 - 1.0
    let isConnected: Bool
    let onPress: () -> Void
    let onRelease: () -> Void

    @State private var pulsePhase: CGFloat = 0
    @State private var isPressed = false

    private let orbSize: CGFloat = 80

    var body: some View {
        ZStack {
            // Outer ripple rings (appear when active)
            ForEach(0..<3, id: \.self) { ring in
                Circle()
                    .stroke(orbColor.opacity(ringOpacity(ring: ring)), lineWidth: 1.5)
                    .frame(
                        width: orbSize + rippleOffset(ring: ring),
                        height: orbSize + rippleOffset(ring: ring)
                    )
                    .scaleEffect(isActive ? 1.0 + CGFloat(ring) * 0.08 * (1 + audioLevel * 0.5) : 1.0)
                    .animation(
                        isActive
                            ? .easeInOut(duration: 1.2 + Double(ring) * 0.3)
                              .repeatForever(autoreverses: true)
                              .delay(Double(ring) * 0.15)
                            : .easeOut(duration: 0.3),
                        value: isActive
                    )
            }

            // Glow backdrop
            Circle()
                .fill(
                    RadialGradient(
                        colors: [orbColor.opacity(0.3), orbColor.opacity(0.0)],
                        center: .center,
                        startRadius: orbSize * 0.3,
                        endRadius: orbSize * 0.8
                    )
                )
                .frame(width: orbSize * 1.8, height: orbSize * 1.8)
                .scaleEffect(isActive ? 1.0 + audioLevel * 0.3 : 0.8)
                .animation(.easeInOut(duration: 0.15), value: audioLevel)

            // Main orb body
            Circle()
                .fill(orbGradient)
                .frame(width: orbSize, height: orbSize)
                .overlay(
                    // Inner highlight
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [.white.opacity(0.25), .clear],
                                center: .topLeading,
                                startRadius: 0,
                                endRadius: orbSize * 0.5
                            )
                        )
                )
                .shadow(color: orbColor.opacity(0.5), radius: isActive ? 16 : 8)
                .scaleEffect(isPressed ? 0.92 : 1.0)
                .scaleEffect(voiceState == .speaking ? 1.0 + audioLevel * 0.08 : 1.0)
                .animation(.spring(response: 0.25, dampingFraction: 0.6), value: isPressed)
                .animation(.easeInOut(duration: 0.1), value: audioLevel)

            // Icon + label
            VStack(spacing: 4) {
                Image(systemName: orbIcon)
                    .font(.system(size: 24, weight: .semibold))
                    .symbolEffect(.variableColor, isActive: voiceState == .listening)
                    .contentTransition(.symbolEffect(.replace))

                Text(orbLabel)
                    .font(.system(size: 10, weight: .medium))
                    .contentTransition(.numericText())
            }
            .foregroundStyle(.white)
        }
        .frame(width: orbSize * 2, height: orbSize * 2)
        .opacity(isConnected ? 1.0 : 0.35)
        .allowsHitTesting(isConnected && voiceState != .processing)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !isPressed && (voiceState == .idle || voiceState == .speaking) {
                        isPressed = true
                        onPress()
                    }
                }
                .onEnded { _ in
                    isPressed = false
                    if voiceState == .listening {
                        onRelease()
                    }
                }
        )
    }

    // MARK: - Computed

    private var isActive: Bool {
        voiceState == .listening || voiceState == .speaking
    }

    private var orbColor: Color {
        switch voiceState {
        case .idle: Theme.clawBlue
        case .listening: Theme.pawOrange
        case .processing: Theme.pawOrange.opacity(0.5)
        case .speaking: Theme.speakingGreen
        }
    }

    private var orbGradient: LinearGradient {
        switch voiceState {
        case .idle: Theme.blueGradient
        case .listening: Theme.orangeGradient
        case .processing: Theme.orangeGradient
        case .speaking: Theme.greenGradient
        }
    }

    private var orbIcon: String {
        switch voiceState {
        case .idle: "mic.fill"
        case .listening: "waveform"
        case .processing: "ellipsis"
        case .speaking: "speaker.wave.2.fill"
        }
    }

    private var orbLabel: String {
        switch voiceState {
        case .idle: "TALK"
        case .listening: "LISTENING"
        case .processing: "THINKING"
        case .speaking: "SPEAKING"
        }
    }

    private func ringOpacity(ring: Int) -> Double {
        guard isActive else { return 0 }
        return 0.3 - Double(ring) * 0.08
    }

    private func rippleOffset(ring: Int) -> CGFloat {
        CGFloat(ring + 1) * 16
    }
}
