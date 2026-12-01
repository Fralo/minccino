import AppKit
import ApplicationServices
import Carbon.HIToolbox
import MinccinoCore

@MainActor
final class SystemFrontApp: FrontApp {
    init() {}

    func currentTarget() -> Target? {
        guard let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier else { return nil }
        let app = AXUIElementCreateApplication(pid)
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, kAXFocusedUIElementAttribute as CFString, &value) == .success,
              let value, CFGetTypeID(value) == AXUIElementGetTypeID() else {
            return Target(processID: pid)
        }
        let element = value as! AXUIElement
        return Target(processID: pid, focusedElement: FocusToken(element), acceptsText: acceptsText(element))
    }

    func sendCopy() async {
        let held: CGEventFlags = [.maskCommand, .maskAlternate, .maskControl, .maskShift]
        let deadline = ContinuousClock.now + Timing.modifierReleaseWait
        while !CGEventSource.flagsState(.combinedSessionState).intersection(held).isEmpty,
              ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(20))
        }
        postCommand(CGKeyCode(kVK_ANSI_C))
    }

    func sendPaste() {
        postCommand(CGKeyCode(kVK_ANSI_V))
    }

    // Web views and Electron apps often report selected text "not settable" even in editable
    // fields, so `false` is reported only for roles that are clearly non-editable content.
    private func acceptsText(_ element: AXUIElement) -> Bool? {
        var settable: DarwinBoolean = false
        guard AXUIElementIsAttributeSettable(element, kAXSelectedTextAttribute as CFString, &settable) == .success
        else { return nil }
        if settable.boolValue { return true }
        var role: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &role) == .success,
              let role = role as? String else { return nil }
        return role == kAXStaticTextRole || role == "AXWebArea" ? false : nil
    }

    // Virtual key codes are positional: on non-QWERTY layouts the physical key differs.
    private func postCommand(_ key: CGKeyCode) {
        let source = CGEventSource(stateID: .combinedSessionState)
        for down in [true, false] {
            let event = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: down)
            event?.flags = .maskCommand
            event?.post(tap: .cgSessionEventTap)
        }
    }
}
