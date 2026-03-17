import Cocoa
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private static let defaultWindowSize = NSSize(width: 400, height: 600)
    private static let minimumWindowSize = NSSize(width: 340, height: 450)

    var statusItem: NSStatusItem!
    var window: NSWindow!
    var pinned = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Menubar button
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.image = Self.makeDachshundIcon()
            button.image?.isTemplate = true
            button.action = #selector(onMenuClick)
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        // SwiftUI content
        let contentView = MainContentView()
        let hostingView = NSHostingView(rootView: contentView)

        // Window setup — position near top-right (safe fallback if no screen)
        let screen = NSScreen.main?.visibleFrame
            ?? NSRect(x: 0, y: 0, width: 1280, height: 800)
        let w = Self.defaultWindowSize.width
        let h = Self.defaultWindowSize.height
        let x = screen.maxX - w - 20
        let y = screen.maxY - h - 20

        window = NSWindow(
            contentRect: NSRect(x: x, y: y, width: w, height: h),
            styleMask: [.titled, .closable, .resizable, .miniaturizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "ClawkinsVoice"
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isMovableByWindowBackground = true
        window.minSize = Self.minimumWindowSize
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.backgroundColor = NSColor(red: 0.06, green: 0.06, blue: 0.10, alpha: 1)

        hostingView.frame = NSRect(x: 0, y: 0, width: w, height: h)
        window.contentView = hostingView

        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc func onMenuClick() {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp {
            showContextMenu()
        } else {
            toggleWindow()
        }
    }

    func toggleWindow() {
        if window.isVisible {
            window.orderOut(nil)
        } else {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    func showContextMenu() {
        let menu = NSMenu()
        menu.addItem(
            withTitle: window.isVisible ? "Hide" : "Show",
            action: #selector(menuToggle),
            keyEquivalent: ""
        )
        menu.addItem(.separator())

        let pinItem = NSMenuItem(
            title: pinned ? "Unpin" : "Pin on Top",
            action: #selector(menuPin),
            keyEquivalent: "p"
        )
        menu.addItem(pinItem)
        menu.addItem(.separator())
        menu.addItem(
            withTitle: "Quit ClawkinsVoice",
            action: #selector(menuQuit),
            keyEquivalent: "q"
        )

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc func menuToggle() { toggleWindow() }
    @objc func menuQuit() { NSApp.terminate(nil) }

    @objc func menuPin() {
        pinned.toggle()
        window.level = pinned ? .floating : .normal
    }

    /// Draw a tiny barking dachshund silhouette for the menubar.
    static func makeDachshundIcon() -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            NSColor.black.setFill()
            NSColor.black.setStroke()

            let path = NSBezierPath()
            path.lineWidth = 1.2
            path.lineCapStyle = .round
            path.lineJoinStyle = .round

            // Body — long low sausage shape
            let bodyY: CGFloat = 7.0
            let bodyH: CGFloat = 4.5
            path.move(to: NSPoint(x: 3.5, y: bodyY))
            // Bottom of body
            path.line(to: NSPoint(x: 13.5, y: bodyY))
            // Rear rump curves up
            path.curve(to: NSPoint(x: 14.5, y: bodyY + bodyH),
                       controlPoint1: NSPoint(x: 15, y: bodyY),
                       controlPoint2: NSPoint(x: 15, y: bodyY + bodyH))
            // Top of back
            path.line(to: NSPoint(x: 5, y: bodyY + bodyH))
            // Chest curves down to front
            path.curve(to: NSPoint(x: 3.5, y: bodyY),
                       controlPoint1: NSPoint(x: 3.5, y: bodyY + bodyH),
                       controlPoint2: NSPoint(x: 3.0, y: bodyY))
            path.close()
            path.fill()

            // Head — small circle/oval at front, slightly up
            let headRect = NSRect(x: 1.0, y: 9.5, width: 5, height: 4.5)
            let head = NSBezierPath(ovalIn: headRect)
            head.fill()

            // Snout — open mouth (barking!)
            let snout = NSBezierPath()
            snout.lineWidth = 1.2
            // Upper jaw
            snout.move(to: NSPoint(x: 1.5, y: 12))
            snout.line(to: NSPoint(x: -0.5, y: 12.5))
            // Lower jaw (open for bark)
            snout.move(to: NSPoint(x: 1.5, y: 11))
            snout.line(to: NSPoint(x: -0.5, y: 10))
            snout.stroke()

            // Ear — floppy, hangs down from top of head
            let ear = NSBezierPath()
            ear.move(to: NSPoint(x: 3.5, y: 14))
            ear.curve(to: NSPoint(x: 2, y: 10.5),
                      controlPoint1: NSPoint(x: 1.5, y: 14.5),
                      controlPoint2: NSPoint(x: 0.5, y: 11.5))
            ear.lineWidth = 1.3
            ear.stroke()

            // Tail — short upward curve at rear
            let tail = NSBezierPath()
            tail.lineWidth = 1.3
            tail.move(to: NSPoint(x: 14.5, y: 11))
            tail.curve(to: NSPoint(x: 16.5, y: 15),
                       controlPoint1: NSPoint(x: 15.5, y: 11.5),
                       controlPoint2: NSPoint(x: 16, y: 13.5))
            tail.stroke()

            // Front legs — two short lines
            let legs = NSBezierPath()
            legs.lineWidth = 1.3
            // Front left leg
            legs.move(to: NSPoint(x: 5, y: 7))
            legs.line(to: NSPoint(x: 4.5, y: 3))
            // Front right leg
            legs.move(to: NSPoint(x: 7, y: 7))
            legs.line(to: NSPoint(x: 7, y: 3))
            // Back left leg
            legs.move(to: NSPoint(x: 11, y: 7))
            legs.line(to: NSPoint(x: 10.5, y: 3))
            // Back right leg
            legs.move(to: NSPoint(x: 13, y: 7))
            legs.line(to: NSPoint(x: 13.5, y: 3))
            legs.stroke()

            // Bark lines — little sound waves from mouth
            let bark = NSBezierPath()
            bark.lineWidth = 0.8
            bark.move(to: NSPoint(x: -1, y: 12.5))
            bark.line(to: NSPoint(x: -2, y: 13))
            bark.move(to: NSPoint(x: -1, y: 11.5))
            bark.line(to: NSPoint(x: -2.5, y: 11.5))
            bark.move(to: NSPoint(x: -1, y: 10.5))
            bark.line(to: NSPoint(x: -2, y: 10))
            bark.stroke()

            return true
        }
        return image
    }
}

extension AppDelegate: NSWindowDelegate {
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        window.orderOut(nil)
        return false
    }
}
