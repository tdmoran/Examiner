import SwiftUI

struct SettingsView: View {
    @Binding var settings: AppSettings
    @Binding var isPresented: Bool

    @State private var serverURL: String = ""
    @State private var autoConnect: Bool = true
    @State private var elevenLabsKey: String = ""
    @State private var openClawToken: String = ""
    @State private var validationError: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Header
            HStack {
                Text("Settings")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Button(action: { isPresented = false }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(Theme.textMuted)
                }
                .buttonStyle(.plain)
            }

            // Server section
            VStack(alignment: .leading, spacing: 8) {
                sectionLabel("Server")
                TextField("WebSocket URL", text: $serverURL)
                    .textFieldStyle(.plain)
                    .font(Theme.bodyFont)
                    .foregroundStyle(Theme.textPrimary)
                    .padding(10)
                    .background(Theme.surfaceDark)
                    .clipShape(RoundedRectangle(cornerRadius: 8))

                Toggle("Auto-connect on launch", isOn: $autoConnect)
                    .font(Theme.bodyFont)
                    .foregroundStyle(Theme.textSecondary)
                    .toggleStyle(.switch)
                    .tint(Theme.pawOrange)

                if let validationError {
                    Text(validationError)
                        .font(Theme.captionFont)
                        .foregroundStyle(Theme.errorRed)
                }
            }

            // API Keys section
            VStack(alignment: .leading, spacing: 8) {
                sectionLabel("API Keys (stored in Keychain)")

                SecureField("ElevenLabs API Key", text: $elevenLabsKey)
                    .textFieldStyle(.plain)
                    .font(Theme.bodyFont)
                    .foregroundStyle(Theme.textPrimary)
                    .padding(10)
                    .background(Theme.surfaceDark)
                    .clipShape(RoundedRectangle(cornerRadius: 8))

                SecureField("OpenClaw Gateway Token", text: $openClawToken)
                    .textFieldStyle(.plain)
                    .font(Theme.bodyFont)
                    .foregroundStyle(Theme.textPrimary)
                    .padding(10)
                    .background(Theme.surfaceDark)
                    .clipShape(RoundedRectangle(cornerRadius: 8))

                Text("Clear a field and save to remove the key.")
                    .font(Theme.captionFont)
                    .foregroundStyle(Theme.textMuted)
            }

            Spacer()

            // Save button
            Button(action: saveSettings) {
                Text("Save")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Theme.orangeGradient, in: RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .frostedBackground()
        .onAppear(perform: loadValues)
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(Theme.captionFont.weight(.semibold))
            .foregroundStyle(Theme.pawOrange)
            .textCase(.uppercase)
    }

    private func loadValues() {
        serverURL = settings.serverURL
        autoConnect = settings.autoConnect
        elevenLabsKey = KeychainService.load(key: KeychainService.elevenLabsAPIKey) ?? ""
        openClawToken = KeychainService.load(key: KeychainService.openClawToken) ?? ""
    }

    private func saveSettings() {
        // Validate URL
        let trimmedURL = serverURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedURL.isEmpty else {
            validationError = "Server URL cannot be empty"
            return
        }
        guard let url = URL(string: trimmedURL),
              let scheme = url.scheme,
              ["ws", "wss"].contains(scheme),
              url.host != nil
        else {
            validationError = "Invalid WebSocket URL — must start with ws:// or wss://"
            return
        }
        validationError = nil

        let updated = AppSettings(
            serverURL: trimmedURL,
            autoConnect: autoConnect,
            pushToTalkKey: settings.pushToTalkKey
        )
        updated.save()
        settings = updated

        // Save or delete API keys in Keychain
        if elevenLabsKey.isEmpty {
            _ = KeychainService.delete(key: KeychainService.elevenLabsAPIKey)
        } else {
            _ = KeychainService.save(key: KeychainService.elevenLabsAPIKey, value: elevenLabsKey)
        }

        if openClawToken.isEmpty {
            _ = KeychainService.delete(key: KeychainService.openClawToken)
        } else {
            _ = KeychainService.save(key: KeychainService.openClawToken, value: openClawToken)
        }

        isPresented = false
    }
}
