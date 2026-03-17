import Cocoa

/// Loads the Dock icon from the bundled icon.png.
enum AppIcon {
    static func generate() -> NSImage {
        // Try to load from the bundle or from alongside the binary
        let bundlePath = Bundle.main.path(forResource: "icon", ofType: "png")
        let executableURL = Bundle.main.executableURL?
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Resources/icon.png")

        if let path = bundlePath, let image = NSImage(contentsOfFile: path) {
            return image
        }
        if let url = executableURL, let image = NSImage(contentsOf: url) {
            return image
        }

        // Fallback — simple colored circle with paw emoji
        let size = NSSize(width: 512, height: 512)
        return NSImage(size: size, flipped: false) { rect in
            NSColor(red: 0.15, green: 0.70, blue: 0.65, alpha: 1).setFill()
            NSBezierPath(ovalIn: rect.insetBy(dx: 20, dy: 20)).fill()

            let text = "\u{1F43E}" as NSString
            let attr: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 280),
            ]
            let textSize = text.size(withAttributes: attr)
            text.draw(
                at: NSPoint(
                    x: (rect.width - textSize.width) / 2,
                    y: (rect.height - textSize.height) / 2
                ),
                withAttributes: attr
            )
            return true
        }
    }
}
