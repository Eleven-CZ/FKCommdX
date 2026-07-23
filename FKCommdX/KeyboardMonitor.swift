import AppKit
import ApplicationServices

final class KeyboardMonitor {
    var onCut: (() -> Void)?
    var shouldInterceptPaste: (() -> Bool)?
    var onPaste: (() -> Void)?
    var onCancel: (() -> Void)?

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?

    var isRunning: Bool {
        eventTap != nil
    }

    private enum KeyCode {
        static let x: Int64 = 7
        static let c: Int64 = 8
        static let v: Int64 = 9
        static let escape: Int64 = 53
    }

    @discardableResult
    func start() -> Bool {
        guard eventTap == nil else { return true }

        let eventMask = CGEventMask(1) << CGEventType.keyDown.rawValue
        let opaqueSelf = Unmanaged.passUnretained(self).toOpaque()

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: eventMask,
            callback: Self.eventTapCallback,
            userInfo: opaqueSelf
        ) else {
            return false
        }

        guard let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0) else {
            CFMachPortInvalidate(tap)
            return false
        }

        eventTap = tap
        runLoopSource = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return true
    }

    func stop() {
        if let eventTap {
            CGEvent.tapEnable(tap: eventTap, enable: false)
            CFMachPortInvalidate(eventTap)
        }

        if let runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        }

        eventTap = nil
        runLoopSource = nil
    }

    deinit {
        stop()
    }

    private static let eventTapCallback: CGEventTapCallBack = { _, type, event, userInfo in
        guard let userInfo else {
            return Unmanaged.passUnretained(event)
        }

        let monitor = Unmanaged<KeyboardMonitor>.fromOpaque(userInfo).takeUnretainedValue()

        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap = monitor.eventTap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
            return Unmanaged.passUnretained(event)
        }

        guard type == .keyDown else {
            return Unmanaged.passUnretained(event)
        }

        return monitor.handleKeyDown(event)
    }

    private func handleKeyDown(_ event: CGEvent) -> Unmanaged<CGEvent>? {
        if event.getIntegerValueField(.eventSourceUserData) == KeyboardEventSynthesizer.syntheticEventMarker {
            return Unmanaged.passUnretained(event)
        }

        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)

        if keyCode == KeyCode.escape && significantFlags(in: event).isEmpty {
            onCancel?()
            return Unmanaged.passUnretained(event)
        }

        guard significantFlags(in: event) == .maskCommand else {
            return Unmanaged.passUnretained(event)
        }

        if keyCode == KeyCode.c {
            onCancel?()
            return Unmanaged.passUnretained(event)
        }

        if keyCode == KeyCode.x {
            guard FinderContext.isFinderFrontmost, !FinderContext.isEditingText else {
                onCancel?()
                return Unmanaged.passUnretained(event)
            }

            onCut?()
            return nil
        }

        if keyCode == KeyCode.v,
           FinderContext.isFinderFrontmost,
           !FinderContext.isEditingText,
           shouldInterceptPaste?() == true {
            onPaste?()
            return nil
        }

        return Unmanaged.passUnretained(event)
    }

    private func significantFlags(in event: CGEvent) -> CGEventFlags {
        event.flags.intersection([.maskCommand, .maskShift, .maskControl, .maskAlternate])
    }
}

