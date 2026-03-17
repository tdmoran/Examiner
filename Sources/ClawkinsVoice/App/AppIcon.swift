import Cocoa

enum AppIcon {
    /// Load icon.png and clip to rounded rect (removes white corners).
    static func generate() -> NSImage {
        guard let source = loadIconPNG() else { return fallbackIcon() }

        let size = NSSize(width: 512, height: 512)
        let image = NSImage(size: size, flipped: false) { rect in
            let clipPath = NSBezierPath(roundedRect: rect, xRadius: 100, yRadius: 100)
            clipPath.addClip()
            source.draw(in: rect)
            return true
        }
        return image
    }

    /// Create a white silhouette of the sitting dachshund for the menubar (18x18 template).
    static func menubarIcon() -> NSImage {
        let size = NSSize(width: 20, height: 18)
        let image = NSImage(size: size, flipped: true) { _ in
            NSColor.black.setFill()
            NSColor.black.setStroke()

            // Sitting dachshund silhouette facing right — matches Dock icon pose
            let body = NSBezierPath()
            // Rump/back (sitting, left side is lower)
            body.move(to: NSPoint(x: 2, y: 10))
            // Back curves up
            body.curve(to: NSPoint(x: 10, y: 5),
                       controlPoint1: NSPoint(x: 2, y: 6),
                       controlPoint2: NSPoint(x: 6, y: 4))
            // Chest/neck rises to head
            body.curve(to: NSPoint(x: 13, y: 3),
                       controlPoint1: NSPoint(x: 11, y: 4),
                       controlPoint2: NSPoint(x: 12, y: 3))
            // Head — round bump
            body.curve(to: NSPoint(x: 17, y: 4),
                       controlPoint1: NSPoint(x: 15, y: 2),
                       controlPoint2: NSPoint(x: 17, y: 2.5))
            // Snout
            body.curve(to: NSPoint(x: 19, y: 5.5),
                       controlPoint1: NSPoint(x: 18, y: 4),
                       controlPoint2: NSPoint(x: 19, y: 4.5))
            // Under jaw back to chest
            body.curve(to: NSPoint(x: 14, y: 7),
                       controlPoint1: NSPoint(x: 19, y: 6.5),
                       controlPoint2: NSPoint(x: 16, y: 7))
            // Ear hangs down
            body.curve(to: NSPoint(x: 12, y: 9),
                       controlPoint1: NSPoint(x: 13, y: 7.5),
                       controlPoint2: NSPoint(x: 12, y: 8))
            // Chest down to front paws
            body.curve(to: NSPoint(x: 11, y: 15),
                       controlPoint1: NSPoint(x: 12, y: 11),
                       controlPoint2: NSPoint(x: 11.5, y: 13))
            // Front paws
            body.line(to: NSPoint(x: 9, y: 15))
            // Under belly back to rump
            body.curve(to: NSPoint(x: 5, y: 16),
                       controlPoint1: NSPoint(x: 9, y: 13),
                       controlPoint2: NSPoint(x: 7, y: 14))
            // Back legs/paws
            body.line(to: NSPoint(x: 5, y: 17))
            body.line(to: NSPoint(x: 3, y: 17))
            // Tail curving up from rump
            body.curve(to: NSPoint(x: 2, y: 10),
                       controlPoint1: NSPoint(x: 2, y: 16),
                       controlPoint2: NSPoint(x: 1, y: 12))
            body.close()
            body.fill()

            // Tail — thin curve going up-left
            let tail = NSBezierPath()
            tail.lineWidth = 1.5
            tail.lineCapStyle = .round
            tail.move(to: NSPoint(x: 2.5, y: 11))
            tail.curve(to: NSPoint(x: 1, y: 5),
                       controlPoint1: NSPoint(x: 1.5, y: 10),
                       controlPoint2: NSPoint(x: 1, y: 7))
            tail.stroke()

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
            NSBezierPath(roundedRect: rect, xRadius: 100, yRadius: 100).fill()
            return true
        }
    }
}
