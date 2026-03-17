import Cocoa
import Carbon.HIToolbox

/// Manages a global hotkey (Ctrl+Space) for push-to-talk via CGEvent tap.
/// Thread safety: mutable state protected by lock; UI callbacks dispatched to MainActor.
final class HotkeyService: @unchecked Sendable {
    @MainActor var onKeyDown: (() -> Void)?
    @MainActor var onKeyUp: (() -> Void)?

    private let lock = NSLock()
    private var _eventTap: CFMachPort?
    private var _runLoopSource: CFRunLoopSource?
    private var _isKeyHeld = false

    fileprivate let targetKeyCode: CGKeyCode = 49 // Space
    fileprivate let targetModifier: CGEventFlags = .maskControl

    fileprivate var eventTap: CFMachPort? {
        lock.withLock { _eventTap }
    }

    fileprivate var isKeyHeld: Bool {
        get { lock.withLock { _isKeyHeld } }
        set { lock.withLock { _isKeyHeld = newValue } }
    }

    @MainActor
    init() {}

    @MainActor
    func start() {
        guard lock.withLock({ _eventTap }) == nil else { return }

        let optionKey = "AXTrustedCheckOptionPrompt" as CFString
        let trusted = AXIsProcessTrustedWithOptions(
            [optionKey: true] as CFDictionary
        )
        if !trusted {
            print("[Hotkey] Accessibility permission not granted — hotkey disabled")
            return
        }

        let eventMask: CGEventMask = (1 << CGEventType.keyDown.rawValue)
            | (1 << CGEventType.keyUp.rawValue)
            | (1 << CGEventType.flagsChanged.rawValue)

        // Use passRetained to prevent dangling pointer if dealloc races
        let selfPtr = Unmanaged.passRetained(self).toOpaque()

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: eventMask,
            callback: hotkeyCallback,
            userInfo: selfPtr
        ) else {
            // Balance the retain since tap creation failed
            Unmanaged<HotkeyService>.fromOpaque(selfPtr).release()
            print("[Hotkey] Failed to create event tap — check accessibility permissions")
            return
        }

        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)

        lock.withLock {
            _eventTap = tap
            _runLoopSource = source
        }

        if let source {
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        }

        CGEvent.tapEnable(tap: tap, enable: true)
        print("[Hotkey] Global Ctrl+Space hotkey active")
    }

    @MainActor
    func stop() {
        let (tap, source) = lock.withLock {
            let t = _eventTap
            let s = _runLoopSource
            _eventTap = nil
            _runLoopSource = nil
            _isKeyHeld = false
            return (t, s)
        }

        if let tap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        if let source {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }

        // Balance the passRetained from start()
        if tap != nil {
            Unmanaged<HotkeyService>.passUnretained(self).release()
        }
    }

    /// Called from the C callback on the system event thread.
    fileprivate func handleEvent(_ event: CGEvent) -> CGEvent? {
        let keyCode = CGKeyCode(event.getIntegerValueField(.keyboardEventKeycode))
        let flags = event.flags
        let type = event.type

        guard keyCode == targetKeyCode, flags.contains(targetModifier) else {
            if isKeyHeld && type == .flagsChanged && !flags.contains(targetModifier) {
                isKeyHeld = false
                Task { @MainActor in self.onKeyUp?() }
            }
            return event
        }

        switch type {
        case .keyDown:
            if !isKeyHeld {
                isKeyHeld = true
                Task { @MainActor in self.onKeyDown?() }
            }
            return nil

        case .keyUp:
            if isKeyHeld {
                isKeyHeld = false
                Task { @MainActor in self.onKeyUp?() }
            }
            return nil

        default:
            return event
        }
    }
}

/// C-compatible callback for the CGEvent tap.
private func hotkeyCallback(
    proxy: CGEventTapProxy,
    type: CGEventType,
    event: CGEvent,
    userInfo: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        if let userInfo {
            let service = Unmanaged<HotkeyService>.fromOpaque(userInfo).takeUnretainedValue()
            if let tap = service.eventTap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
        }
        return Unmanaged.passRetained(event)
    }

    guard let userInfo else {
        return Unmanaged.passRetained(event)
    }

    let service = Unmanaged<HotkeyService>.fromOpaque(userInfo).takeUnretainedValue()

    if let result = service.handleEvent(event) {
        return Unmanaged.passRetained(result)
    }

    return nil
}
