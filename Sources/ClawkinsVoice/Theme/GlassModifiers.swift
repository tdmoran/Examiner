import SwiftUI

// MARK: - Glass Panel Modifier

struct GlassPanelModifier: ViewModifier {
    var cornerRadius: CGFloat = 16
    var borderOpacity: Double = 0.08

    func body(content: Content) -> some View {
        content
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                .white.opacity(borderOpacity),
                                .white.opacity(borderOpacity * 0.3),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
    }
}

// MARK: - Glass Card Modifier

struct GlassCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 14
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .modifier(GlassPanelModifier(cornerRadius: cornerRadius))
    }
}

// MARK: - Frosted Background Modifier

struct FrostedBackgroundModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background {
                ZStack {
                    Theme.backgroundGradient
                    Rectangle()
                        .fill(.ultraThinMaterial)
                        .opacity(0.3)
                }
                .ignoresSafeArea()
            }
    }
}

// MARK: - View Extensions

extension View {
    func glassPanel(cornerRadius: CGFloat = 16, borderOpacity: Double = 0.08) -> some View {
        modifier(GlassPanelModifier(cornerRadius: cornerRadius, borderOpacity: borderOpacity))
    }

    func glassCard(cornerRadius: CGFloat = 14, padding: CGFloat = 16) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius, padding: padding))
    }

    func frostedBackground() -> some View {
        modifier(FrostedBackgroundModifier())
    }
}
