import SwiftUI

struct ConversationView: View {
    let messages: [Message]
    let streamingText: String

    @State private var scrollThrottleTask: Task<Void, Never>?
    private static let scrollThrottleInterval: Duration = .milliseconds(200)

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(messages) { message in
                        MessageBubble(message: message)
                            .id(message.id)
                    }

                    // Show streaming response
                    if !streamingText.isEmpty {
                        streamingBubble
                            .id("streaming")
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .onChange(of: messages.count) { _, _ in
                scrollToBottom(proxy: proxy)
            }
            .onChange(of: streamingText) { _, _ in
                throttledScroll(proxy: proxy)
            }
        }
    }

    private var streamingBubble: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(streamingText)
                    .font(Theme.bodyFont)
                    .foregroundStyle(Theme.textPrimary)
                    .textSelection(.enabled)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Theme.clawBlue.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(Theme.clawBlue.opacity(0.2), lineWidth: 1)
            )

            Spacer(minLength: 60)
        }
    }

    /// Throttled scroll during streaming — prevents overlapping animations.
    private func throttledScroll(proxy: ScrollViewProxy) {
        guard scrollThrottleTask == nil else { return }
        // Scroll immediately without animation during streaming for instant "follow"
        proxy.scrollTo("streaming", anchor: .bottom)
        scrollThrottleTask = Task {
            try? await Task.sleep(for: Self.scrollThrottleInterval)
            scrollThrottleTask = nil
        }
    }

    private func scrollToBottom(proxy: ScrollViewProxy) {
        withAnimation(.easeOut(duration: 0.2)) {
            if !streamingText.isEmpty {
                proxy.scrollTo("streaming", anchor: .bottom)
            } else if let last = messages.last {
                proxy.scrollTo(last.id, anchor: .bottom)
            }
        }
    }
}
