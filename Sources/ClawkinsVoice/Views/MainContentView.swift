import SwiftUI

struct MainContentView: View {
    @State private var viewModel = ConversationViewModel()

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                StatusBar(
                    connectionState: viewModel.connectionState,
                    voiceState: viewModel.voiceState,
                    audioLevel: viewModel.audioLevel,
                    persona: viewModel.persona,
                    onReconnect: { viewModel.connect() },
                    onSettings: { viewModel.showSettings = true }
                )

                Divider()
                    .background(Color.white.opacity(0.06))

                // Conversation area
                ConversationView(
                    messages: viewModel.messages,
                    streamingText: viewModel.currentResponseText
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Live waveform — always visible when mic is active
                LiveWaveform(
                    levels: viewModel.audioLevelHistory,
                    isActive: viewModel.micActive,
                    color: Theme.speakingGreen
                )
                .padding(.bottom, 4)

                // Animated orb — tap to toggle recording
                AnimatedOrb(
                    voiceState: viewModel.voiceState,
                    audioLevel: viewModel.audioLevel,
                    isConnected: viewModel.connectionState.isConnected,
                    onPress: { viewModel.toggleRecording() },
                    onRelease: { } // No-op: toggle mode, not push-to-hold
                )
                .padding(.vertical, 8)

                // Spacebar hint
                if viewModel.voiceState == .idle && viewModel.connectionState.isConnected {
                    Text("Press Space to talk")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.textMuted)
                        .padding(.bottom, 4)
                }

                Divider()
                    .background(Color.white.opacity(0.06))

                // Text input
                InputBar(
                    text: $viewModel.inputText,
                    isConnected: viewModel.connectionState.isConnected,
                    onSend: { viewModel.sendText() }
                )
            }
            .frostedBackground()

            // Settings overlay
            if viewModel.showSettings {
                SettingsView(
                    settings: $viewModel.settings,
                    isPresented: $viewModel.showSettings
                )
                .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.25), value: viewModel.showSettings)
        .frame(minWidth: 380, minHeight: 500)
        .onDisappear {
            viewModel.tearDown()
        }
        // Spacebar handler
        .onKeyPress(.space) {
            // Don't capture space if text field is focused
            guard viewModel.inputText.isEmpty else { return .ignored }
            viewModel.toggleRecording()
            return .handled
        }
    }
}
