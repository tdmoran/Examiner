import SwiftUI

struct StatusBar: View {
    let connectionState: ConnectionState
    let voiceState: VoiceState
    let audioLevel: CGFloat
    let persona: PersonaLoader.Persona
    let onReconnect: () -> Void
    let onSettings: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            // Paw icon + persona name
            Text("\u{1F43E}")
                .font(.system(size: 18))

            VStack(alignment: .leading, spacing: 1) {
                Text(persona.name)
                    .font(Theme.headlineFont)
                    .foregroundStyle(Theme.textPrimary)
                Text(persona.tagline)
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.textMuted)
            }

            Spacer()

            // Waveform when active
            if voiceState == .listening || voiceState == .speaking {
                MiniWaveform(
                    audioLevel: audioLevel,
                    isActive: true,
                    color: voiceStateColor
                )
            }

            // Voice state pill
            if voiceState != .idle {
                HStack(spacing: 4) {
                    Circle()
                        .fill(voiceStateColor)
                        .frame(width: 6, height: 6)

                    Text(voiceState.label)
                        .font(Theme.captionFont)
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(voiceStateColor.opacity(0.1))
                .clipShape(Capsule())
            }

            // Connection indicator
            Button(action: {
                if !connectionState.isConnected {
                    onReconnect()
                }
            }) {
                HStack(spacing: 4) {
                    Circle()
                        .fill(connectionColor)
                        .frame(width: 8, height: 8)

                    Text(connectionState.label)
                        .font(Theme.captionFont)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .buttonStyle(.plain)

            // Settings gear
            Button(action: onSettings) {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.textMuted)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }

    private var connectionColor: Color {
        switch connectionState {
        case .connected: Theme.speakingGreen
        case .connecting: Theme.pawOrange
        case .disconnected: Theme.textMuted
        case .error: Theme.errorRed
        }
    }

    private var voiceStateColor: Color {
        switch voiceState {
        case .idle: Theme.clawBlue
        case .listening: Theme.pawOrange
        case .processing: Theme.pawOrange
        case .speaking: Theme.speakingGreen
        }
    }
}
