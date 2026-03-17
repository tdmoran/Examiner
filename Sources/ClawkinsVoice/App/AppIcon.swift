import Cocoa

enum AppIcon {
    /// Load icon.png as-is for the Dock. macOS applies its own rounded mask.
    static func generate() -> NSImage {
        loadIconPNG() ?? fallbackIcon()
    }

    /// Create a menubar silhouette by extracting the dog shape from icon.png.
    /// Uses CGContext for fast bitmap threshold instead of per-pixel NSColor reads.
    static func menubarIcon() -> NSImage {
        guard let source = loadIconPNG(),
              let tiff = source.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff)
        else {
            return fallbackMenubarIcon()
        }

        let outWidth = 20
        let outHeight = 20

        // Create a 20x20 RGBA CGContext
        guard let ctx = CGContext(
            data: nil,
            width: outWidth,
            height: outHeight,
            bitsPerComponent: 8,
            bytesPerRow: outWidth * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return fallbackMenubarIcon()
        }

        // Draw source image scaled into the context to get pixel data
        guard let srcCG = bitmap.cgImage else { return fallbackMenubarIcon() }
        ctx.draw(srcCG, in: CGRect(x: 0, y: 0, width: outWidth, height: outHeight))

        guard let pixelData = ctx.data else { return fallbackMenubarIcon() }
        let pixels = pixelData.bindMemory(to: UInt8.self, capacity: outWidth * outHeight * 4)

        // Threshold: dark pixels become black opaque, bright pixels become transparent
        for i in 0..<(outWidth * outHeight) {
            let offset = i * 4
            let r = Float(pixels[offset]) / 255.0
            let g = Float(pixels[offset + 1]) / 255.0
            let b = Float(pixels[offset + 2]) / 255.0
            let brightness = r * 0.299 + g * 0.587 + b * 0.114

            if brightness < 0.45 {
                pixels[offset] = 0       // R
                pixels[offset + 1] = 0   // G
                pixels[offset + 2] = 0   // B
                pixels[offset + 3] = 255 // A — opaque (dog pixel)
            } else {
                pixels[offset] = 0
                pixels[offset + 1] = 0
                pixels[offset + 2] = 0
                pixels[offset + 3] = 0   // A — transparent (background)
            }
        }

        guard let outCG = ctx.makeImage() else { return fallbackMenubarIcon() }

        let outSize = NSSize(width: outWidth, height: outHeight)
        let image = NSImage(cgImage: outCG, size: outSize)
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
