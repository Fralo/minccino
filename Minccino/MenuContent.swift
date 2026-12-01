import AppKit
import KeyboardShortcuts
import SwiftUI

struct MenuContent: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        if let message = model.lastMessage {
            Text(message)
            Divider()
        }
        PermissionMenuItem()
        // Informational only: opening the menu moves focus away from the selection.
        Button("Polish Selection") {}
            .globalKeyboardShortcut(.polish)
            .disabled(true)
        Divider()
        Button("Settings…") {
            // A menu bar app is not active, so its settings window would open behind others.
            NSApp.activate(ignoringOtherApps: true)
            openSettings()
        }
        .keyboardShortcut(",")
        Button("Quit Minccino") {
            NSApp.terminate(nil)
        }
        .keyboardShortcut("q")
    }
}
