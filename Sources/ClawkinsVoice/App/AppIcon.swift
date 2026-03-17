import Cocoa

/// Generates the app's Dock icon — a black and tan dachshund on a dark background.
enum AppIcon {
    static func generate() -> NSImage {
        let size = NSSize(width: 512, height: 512)
        let image = NSImage(size: size, flipped: true) { rect in
            // Background — rounded dark square
            let bgColor = NSColor(red: 0.08, green: 0.08, blue: 0.12, alpha: 1)
            bgColor.setFill()
            let bg = NSBezierPath(roundedRect: rect.insetBy(dx: 8, dy: 8), xRadius: 80, yRadius: 80)
            bg.fill()

            // Subtle border
            NSColor(white: 0.25, alpha: 1).setStroke()
            bg.lineWidth = 3
            bg.stroke()

            let cx: CGFloat = 256  // center x
            let cy: CGFloat = 270  // center y (slightly above center)

            // Colors
            let tanColor = NSColor(red: 0.72, green: 0.45, blue: 0.20, alpha: 1)
            let darkBrown = NSColor(red: 0.22, green: 0.12, blue: 0.06, alpha: 1)
            let black = NSColor(red: 0.10, green: 0.08, blue: 0.06, alpha: 1)
            let nosePink = NSColor(red: 0.15, green: 0.10, blue: 0.08, alpha: 1)

            // Shadow under dog
            NSColor(white: 0, alpha: 0.3).setFill()
            let shadow = NSBezierPath(ovalIn: NSRect(x: cx - 130, y: cy + 70, width: 260, height: 30))
            shadow.fill()

            // === BODY — long sausage shape ===
            darkBrown.setFill()
            let body = NSBezierPath()
            // Start at chest (right side — dog faces right)
            body.move(to: NSPoint(x: cx + 80, y: cy + 10))
            // Belly (bottom)
            body.curve(to: NSPoint(x: cx - 100, y: cy + 10),
                       controlPoint1: NSPoint(x: cx + 20, y: cy + 55),
                       controlPoint2: NSPoint(x: cx - 40, y: cy + 55))
            // Rump (left, curves up)
            body.curve(to: NSPoint(x: cx - 110, y: cy - 30),
                       controlPoint1: NSPoint(x: cx - 130, y: cy + 10),
                       controlPoint2: NSPoint(x: cx - 135, y: cy - 15))
            // Back (top)
            body.curve(to: NSPoint(x: cx + 80, y: cy - 35),
                       controlPoint1: NSPoint(x: cx - 60, y: cy - 45),
                       controlPoint2: NSPoint(x: cx + 20, y: cy - 50))
            // Chest (right, curves down)
            body.curve(to: NSPoint(x: cx + 80, y: cy + 10),
                       controlPoint1: NSPoint(x: cx + 110, y: cy - 25),
                       controlPoint2: NSPoint(x: cx + 110, y: cy + 5))
            body.close()
            body.fill()

            // Tan belly/chest highlight
            tanColor.setFill()
            let belly = NSBezierPath()
            belly.move(to: NSPoint(x: cx + 70, y: cy + 5))
            belly.curve(to: NSPoint(x: cx - 80, y: cy + 5),
                        controlPoint1: NSPoint(x: cx + 20, y: cy + 40),
                        controlPoint2: NSPoint(x: cx - 30, y: cy + 40))
            belly.curve(to: NSPoint(x: cx - 70, y: cy - 10),
                        controlPoint1: NSPoint(x: cx - 95, y: cy + 5),
                        controlPoint2: NSPoint(x: cx - 90, y: cy - 5))
            belly.line(to: NSPoint(x: cx + 60, y: cy - 10))
            belly.curve(to: NSPoint(x: cx + 70, y: cy + 5),
                        controlPoint1: NSPoint(x: cx + 80, y: cy - 5),
                        controlPoint2: NSPoint(x: cx + 80, y: cy + 0))
            belly.close()
            belly.fill()

            // === LEGS — short stubby ===
            // Front legs (right side)
            darkBrown.setFill()
            let frontLeg1 = NSBezierPath(roundedRect: NSRect(x: cx + 40, y: cy + 15, width: 22, height: 60),
                                         xRadius: 10, yRadius: 8)
            frontLeg1.fill()
            let frontLeg2 = NSBezierPath(roundedRect: NSRect(x: cx + 60, y: cy + 12, width: 22, height: 55),
                                         xRadius: 10, yRadius: 8)
            frontLeg2.fill()

            // Back legs (left side)
            let backLeg1 = NSBezierPath(roundedRect: NSRect(x: cx - 80, y: cy + 15, width: 24, height: 58),
                                        xRadius: 11, yRadius: 8)
            backLeg1.fill()
            let backLeg2 = NSBezierPath(roundedRect: NSRect(x: cx - 58, y: cy + 12, width: 24, height: 55),
                                        xRadius: 11, yRadius: 8)
            backLeg2.fill()

            // Tan paws
            tanColor.setFill()
            for x in [cx + 40, cx + 60, cx - 80, cx - 58] {
                let paw = NSBezierPath(ovalIn: NSRect(x: x - 1, y: cy + 60, width: 24, height: 16))
                paw.fill()
            }

            // === HEAD — oval, positioned right ===
            darkBrown.setFill()
            let headPath = NSBezierPath(ovalIn: NSRect(x: cx + 75, y: cy - 65, width: 80, height: 70))
            headPath.fill()

            // Tan eyebrow dots (dachshund markings)
            tanColor.setFill()
            let eyebrow1 = NSBezierPath(ovalIn: NSRect(x: cx + 108, y: cy - 42, width: 16, height: 12))
            eyebrow1.fill()

            // Tan muzzle
            tanColor.setFill()
            let muzzle = NSBezierPath(ovalIn: NSRect(x: cx + 120, y: cy - 30, width: 50, height: 35))
            muzzle.fill()

            // Snout/nose
            darkBrown.setFill()
            let snout = NSBezierPath(ovalIn: NSRect(x: cx + 130, y: cy - 25, width: 40, height: 22))
            snout.fill()

            // Nose
            nosePink.setFill()
            let nose = NSBezierPath(ovalIn: NSRect(x: cx + 155, y: cy - 22, width: 14, height: 10))
            nose.fill()

            // Eye
            NSColor.white.setFill()
            let eyeWhite = NSBezierPath(ovalIn: NSRect(x: cx + 110, y: cy - 48, width: 18, height: 16))
            eyeWhite.fill()
            black.setFill()
            let eyePupil = NSBezierPath(ovalIn: NSRect(x: cx + 116, y: cy - 46, width: 10, height: 10))
            eyePupil.fill()
            NSColor.white.setFill()
            let eyeHighlight = NSBezierPath(ovalIn: NSRect(x: cx + 118, y: cy - 48, width: 4, height: 4))
            eyeHighlight.fill()

            // === EAR — floppy, hanging down ===
            darkBrown.setFill()
            let ear = NSBezierPath()
            ear.move(to: NSPoint(x: cx + 85, y: cy - 45))
            ear.curve(to: NSPoint(x: cx + 65, y: cy + 5),
                      controlPoint1: NSPoint(x: cx + 60, y: cy - 55),
                      controlPoint2: NSPoint(x: cx + 50, y: cy - 10))
            ear.curve(to: NSPoint(x: cx + 90, y: cy - 30),
                      controlPoint1: NSPoint(x: cx + 75, y: cy + 5),
                      controlPoint2: NSPoint(x: cx + 85, y: cy - 15))
            ear.close()
            ear.fill()

            // === TAIL — curves up from left ===
            darkBrown.setStroke()
            let tail = NSBezierPath()
            tail.lineWidth = 10
            tail.lineCapStyle = .round
            tail.move(to: NSPoint(x: cx - 105, y: cy - 20))
            tail.curve(to: NSPoint(x: cx - 135, y: cy - 70),
                       controlPoint1: NSPoint(x: cx - 120, y: cy - 25),
                       controlPoint2: NSPoint(x: cx - 140, y: cy - 50))
            tail.stroke()

            // === "Clawkins" text at bottom ===
            let textAttr: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 36, weight: .bold),
                .foregroundColor: NSColor(red: 0.85, green: 0.85, blue: 0.90, alpha: 1),
            ]
            let text = "Clawkins" as NSString
            let textSize = text.size(withAttributes: textAttr)
            let textX = (size.width - textSize.width) / 2
            text.draw(at: NSPoint(x: textX, y: 420), withAttributes: textAttr)

            return true
        }
        return image
    }
}
