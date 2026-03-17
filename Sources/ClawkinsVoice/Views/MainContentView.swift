import SwiftUI

struct MainContentView: View {
    @State private var viewModel = ConversationViewModel()

    var body: some View {
        ZStack {
            // Main content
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

                // Animated orb (push-to-talk)
                AnimatedOrb(
                    voiceState: viewModel.voiceState,
                    audioLevel: viewModel.audioLevel,
                    isConnected: viewModel.connectionState.isConnected,
                    onPress: { viewModel.startListening() },
                    onRelease: { viewModel.stopListening() }
                )
                .padding(.vertical, 8)

                // Live waveform — visible while recording
                LiveWaveform(
                    levels: viewModel.audioLevelHistory,
                    isActive: viewModel.voiceState == .listening,
                    color: Theme.speakingGreen
                )
                .padding(.bottom, 4)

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
    }
}
