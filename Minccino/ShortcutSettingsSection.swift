import KeyboardShortcuts
import SwiftUI

struct ShortcutSettingsSection: View {
    @State private var lastAccepted = KeyboardShortcuts.getShortcut(for: .polish)
    @State private var note: String?

    var body: some View {
        Section("Shortcut") {
            KeyboardShortcuts.Recorder("Polish selection", name: .polish) { shortcut in
                guard let shortcut else {
                    // There must always be a shortcut (FR-016).
                    KeyboardShortcuts.reset(.polish)
                    lastAccepted = KeyboardShortcuts.getShortcut(for: .polish)
                    note = "Default shortcut restored."
                    return
                }
                // The recorder lets bare function keys (F1–F20) through; FR-015 needs a modifier.
                if shortcut.modifiers.isDisjoint(with: [.command, .option, .control, .shift]) {
                    KeyboardShortcuts.setShortcut(lastAccepted ?? KeyboardShortcuts.Name.polish.initialShortcut, for: .polish)
                    note = "Add at least one modifier key (⌘ ⌥ ⌃ ⇧)."
                    return
                }
                lastAccepted = shortcut
                note = nil
            }
            if let note {
                Text(note)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
