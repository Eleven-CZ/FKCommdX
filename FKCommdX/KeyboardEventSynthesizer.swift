import ApplicationServices

enum KeyboardEventSynthesizer {
    static let syntheticEventMarker: Int64 = 0x464B434D4458

    private enum KeyCode {
        static let c: CGKeyCode = 8
        static let v: CGKeyCode = 9
    }

    static func copy() {
        postKeyStroke(keyCode: KeyCode.c, flags: .maskCommand)
    }

    static func moveFinderItemsHere() {
        postKeyStroke(keyCode: KeyCode.v, flags: [.maskCommand, .maskAlternate])
    }

    private static func postKeyStroke(keyCode: CGKeyCode, flags: CGEventFlags) {
        guard let source = CGEventSource(stateID: .hidSystemState),
              let keyDown = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: true),
              let keyUp = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: false) else {
            return
        }

        keyDown.flags = flags
        keyUp.flags = flags
        keyDown.setIntegerValueField(.eventSourceUserData, value: syntheticEventMarker)
        keyUp.setIntegerValueField(.eventSourceUserData, value: syntheticEventMarker)
        keyDown.post(tap: .cghidEventTap)
        keyUp.post(tap: .cghidEventTap)
    }
}

