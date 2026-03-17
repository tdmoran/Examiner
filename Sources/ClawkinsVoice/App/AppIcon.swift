import Cocoa

enum AppIcon {
    /// Load icon.png as-is for the Dock. macOS applies its own rounded mask.
    static func generate() -> NSImage {
        loadIconPNG() ?? fallbackIcon()
    }

    /// Create a menubar silhouette by extracting the dog shape from icon.png.
    static func menubarIcon() -> NSImage {
        guard let source = loadIconPNG(),
              let tiff = source.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff)
        else {
            return fallbackMenubarIcon()
        }

        // The icon has a bright teal background with a dark dog.
        // Threshold: dark pixels (the dog) become black, bright pixels become transparent.
        let srcWidth = bitmap.pixelsWide
        let srcHeight = bitmap.pixelsHigh

        let outSize = NSSize(width: 20, height: 20)
        let image = NSImage(size: outSize, flipped: false) { rect in
            // Scale source to target size
            let scaleX = CGFloat(srcWidth) / rect.width
            let scaleY = CGFloat(srcHeight) / rect.height

            for py in 0..<Int(rect.height) {
                for px in 0..<Int(rect.width) {
                    let sx = Int(CGFloat(px) * scaleX)
                    let sy = Int(CGFloat(py) * scaleY)
                    guard sx < srcWidth, sy < srcHeight,
                          let color = bitmap.colorAt(x: sx, y: sy)?.usingColorSpace(.sRGB)
                    else { continue }

                    // Brightness: dark pixels are the dog
                    let brightness = color.redComponent * 0.299
                        + color.greenComponent * 0.587
                        + color.blueComponent * 0.114

                    if brightness < 0.45 {
                        // Dog pixel — draw black (will be tinted by template mode)
                        NSColor.black.setFill()
                        NSRect(x: CGFloat(px), y: CGFloat(py), width: 1, height: 1).fill()
                    }
                }
            }
            return true
        }
        return image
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
