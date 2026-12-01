import AppKit
import ApplicationServices
import MinccinoCore

@MainActor
final class SystemPermissions: Permissions {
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
