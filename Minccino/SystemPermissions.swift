import AppKit
import ApplicationServices
import MinccinoCore

@MainActor
final class SystemPermissions: Permissions {
    /// Why the permission is needed; shown when it is requested and next to the menu item.
    static let reason = "Minccino needs Accessibility access to copy your selected text and paste the polished version back."

    init() {}

    var isGranted: Bool { AXIsProcessTrusted() }

    func request() {
        // Literal value of kAXTrustedCheckOptionPrompt; the global is shared mutable state under Swift 6.
        AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
    }

    func openSettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }
}
