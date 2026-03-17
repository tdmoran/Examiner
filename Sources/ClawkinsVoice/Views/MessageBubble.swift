import SwiftUI

struct MessageBubble: View {
    let message: Message

    private var isUser: Bool { message.role == .user }

    var body: some View {
        HStack {
            if isUser { Spacer(minLength: 60) }

            VStack(alignment: isUser ? .trailing : .leading, spacing: 4) {
                Text(message.text)
                    .font(Theme.bodyFont)
                    .foregroundStyle(Theme.textPrimary)
                    .textSelection(.enabled)

                Text(message.timestamp, style: .time)
                    .font(Theme.captionFont)
                    .foregroundStyle(Theme.textMuted)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                isUser
                    ? AnyShapeStyle(Theme.pawOrange.opacity(0.15))
                    : AnyShapeStyle(Theme.clawBlue.opacity(0.12))
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(
                        isUser
                            ? Theme.pawOrange.opacity(0.3)
                            : Theme.clawBlue.opacity(0.2),
                        lineWidth: 1
                    )
            )
            .shadow(color: .black.opacity(0.1), radius: 4, y: 2)

            if !isUser { Spacer(minLength: 60) }
        }
    }
}
