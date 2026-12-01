import SwiftUI

struct SettingsView: View {
    var body: some View {
        Form {
            PromptSettingsSection()
            ShortcutSettingsSection()
        }
        .formStyle(.grouped)
        .frame(width: 480)
        .fixedSize(horizontal: false, vertical: true)
    }
}
