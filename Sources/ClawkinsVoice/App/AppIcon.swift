import Cocoa

enum AppIcon {
    /// Load icon.png and clip to a macOS-style squircle so baked-in rounded
    /// corners in the PNG don't leave a white rim under macOS's own Dock mask.
    static func generate() -> NSImage {
        guard let source = loadIconPNG() else { return fallbackIcon() }
        return clipToSquircle(source)
    }

    /// Inset the image slightly and clip to a continuous-curvature rounded rect
    /// (squircle) that matches the macOS Dock icon shape.
    private static func clipToSquircle(_ source: NSImage) -> NSImage {
        let size: CGFloat = 512
        let imageSize = NSSize(width: size, height: size)

        return NSImage(size: imageSize, flipped: false) { _ in
            let rect = CGRect(origin: .zero, size: CGSize(width: size, height: size))

            // Inset to crop past the baked-in rounded corners / white edge
            let inset: CGFloat = size * 0.02
            let drawRect = rect.insetBy(dx: -inset, dy: -inset)

            // macOS icon corner radius is ~22.37% of icon size
            let cornerRadius = size * 0.2237
            let clipPath = NSBezierPath(roundedRect: rect, xRadius: cornerRadius, yRadius: cornerRadius)
            clipPath.addClip()

            source.draw(in: drawRect, from: .zero, operation: .copy, fraction: 1.0)
            return true
        }
    }

    /// Paw print menubar icon — clean and recognizable at small sizes.
    static func menubarIcon() -> NSImage {
        if let img = NSImage(systemSymbolName: "pawprint.fill", accessibilityDescription: "ClawkinsVoice") {
            let config = NSImage.SymbolConfiguration(pointSize: 15, weight: .medium)
            return img.withSymbolConfiguration(config) ?? img
        }
        return fallbackMenubarIcon()
    }

    // MARK: - Private

    private static func loadIconPNG() -> NSImage? {
        if let path = Bundle.main.path(forResource: "icon", ofType: "png") {
            return NSImage(contentsOfFile: path)
        }
        let execURL = Bundle.main.executableURL?
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Resources/icon.png")
        if let url = execURL {
            return NSImage(contentsOf: url)
        }
        return nil
    }

    private static func fallbackIcon() -> NSImage {
        let size = NSSize(width: 512, height: 512)
        return NSImage(size: size, flipped: false) { rect in
            NSColor(red: 0.15, green: 0.70, blue: 0.65, alpha: 1).setFill()
            NSBezierPath(ovalIn: rect.insetBy(dx: 20, dy: 20)).fill()
            return true
        }
    }

    private static func fallbackMenubarIcon() -> NSImage {
        let size = NSSize(width: 18, height: 18)
        return NSImage(size: size, flipped: false) { rect in
            let text = "\u{1F43E}" as NSString
            text.draw(at: .zero, withAttributes: [.font: NSFont.systemFont(ofSize: 14)])
            return true
        }
    }
}
