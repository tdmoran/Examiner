import SwiftUI

struct MainContentView: View {
    @State private var viewModel = ConversationViewModel()
    @State private var keyMonitor: Any?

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

                // Animated orb — tap to toggle recording
                AnimatedOrb(
                    voiceState: viewModel.voiceState,
                    audioLevel: viewModel.audioLevel,
                    isConnected: viewModel.connectionState.isConnected,
                    onPress: { viewModel.toggleRecording() },
                    onRelease: { }
                )
                .padding(.vertical, 8)

                // Spacebar hint
                if viewModel.voiceState == .idle && viewModel.connectionState.isConnected {
                    Text("Press Space to talk")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.textMuted)
                }

                // Live waveform — below the orb, always visible when mic is active
                LiveWaveform(
                    levels: viewModel.audioLevelHistory,
                    isActive: viewModel.micActive,
                    color: Theme.speakingGreen
                )
                .padding(.vertical, 4)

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
        .onAppear {
            setupSpacebarMonitor()
        }
        .onDisappear {
            if let monitor = keyMonitor {
                NSEvent.removeMonitor(monitor)
            }
            viewModel.tearDown()
        }
    }

    private func setupSpacebarMonitor() {
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            // Space = keyCode 49
            guard event.keyCode == 49 else { return event }

            // Don't capture if the text field is the first responder
            if let responder = event.window?.firstResponder,
               responder is NSTextView
            {
                return event // Let the text field handle it
            }

            viewModel.toggleRecording()
            return nil // Consume the event
        }
    }
}
