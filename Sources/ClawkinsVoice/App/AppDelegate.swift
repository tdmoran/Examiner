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

    /// Draw a tiny barking dachshund outline for the menubar.
    /// Faces right, fits within 18x18, template image (black on clear).
    static func makeDachshundIcon() -> NSImage {
        let size = NSSize(width: 22, height: 18)
        let image = NSImage(size: size, flipped: true) { _ in
            NSColor.black.setFill()
            NSColor.black.setStroke()

            // Dachshund facing right. All coords within 1..21 x 2..16.

            // Body — long sausage
            let body = NSBezierPath()
            body.move(to: NSPoint(x: 3, y: 8))
            body.line(to: NSPoint(x: 13, y: 8))
            body.curve(to: NSPoint(x: 13, y: 12),
                       controlPoint1: NSPoint(x: 15, y: 8),
                       controlPoint2: NSPoint(x: 15, y: 12))
            body.line(to: NSPoint(x: 4, y: 12))
            body.curve(to: NSPoint(x: 3, y: 8),
                       controlPoint1: NSPoint(x: 2, y: 12),
                       controlPoint2: NSPoint(x: 2, y: 8))
            body.close()
            body.fill()

            // Head — oval at front (right side)
            let head = NSBezierPath(ovalIn: NSRect(x: 12, y: 5, width: 5, height: 5))
            head.fill()

            // Snout — open mouth (barking right)
            let snout = NSBezierPath()
            snout.lineWidth = 1.2
            snout.move(to: NSPoint(x: 16.5, y: 6.5))
            snout.line(to: NSPoint(x: 19, y: 5.5))
            snout.move(to: NSPoint(x: 16.5, y: 8))
            snout.line(to: NSPoint(x: 19, y: 9))
            snout.stroke()

            // Ear — floppy, hangs from back of head
            let ear = NSBezierPath()
            ear.lineWidth = 1.4
            ear.move(to: NSPoint(x: 13, y: 5.5))
            ear.curve(to: NSPoint(x: 12, y: 9),
                      controlPoint1: NSPoint(x: 11, y: 5),
                      controlPoint2: NSPoint(x: 10.5, y: 8))
            ear.stroke()

            // Tail — curves up from left rear
            let tail = NSBezierPath()
            tail.lineWidth = 1.4
            tail.move(to: NSPoint(x: 3, y: 10))
            tail.curve(to: NSPoint(x: 1, y: 4),
                       controlPoint1: NSPoint(x: 2, y: 9.5),
                       controlPoint2: NSPoint(x: 1.5, y: 6))
            tail.stroke()

            // Legs — four short stubby lines
            let legs = NSBezierPath()
            legs.lineWidth = 1.3
            legs.move(to: NSPoint(x: 5, y: 12)); legs.line(to: NSPoint(x: 4.5, y: 15.5))
            legs.move(to: NSPoint(x: 7, y: 12)); legs.line(to: NSPoint(x: 7, y: 15.5))
            legs.move(to: NSPoint(x: 10, y: 12)); legs.line(to: NSPoint(x: 9.5, y: 15.5))
            legs.move(to: NSPoint(x: 12, y: 12)); legs.line(to: NSPoint(x: 12.5, y: 15.5))
            legs.stroke()

            // Bark lines — small rays from snout
            let bark = NSBezierPath()
            bark.lineWidth = 0.9
            bark.move(to: NSPoint(x: 19.5, y: 5)); bark.line(to: NSPoint(x: 21, y: 4))
            bark.move(to: NSPoint(x: 19.5, y: 7)); bark.line(to: NSPoint(x: 21, y: 7))
            bark.move(to: NSPoint(x: 19.5, y: 9.5)); bark.line(to: NSPoint(x: 21, y: 10.5))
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
