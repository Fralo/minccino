import Foundation
import MinccinoCore

/// Persists the user's prompt.
@MainActor
enum SettingsStore {
    private static let promptKey = "polishPrompt"

    /// The stored prompt, or the default when none is stored.
    static func loadPrompt() -> PolishPrompt {
        UserDefaults.standard.string(forKey: promptKey).flatMap(PolishPrompt.init) ?? .default
    }

    /// Stores `prompt`; storing the default removes the stored value.
    static func savePrompt(_ prompt: PolishPrompt) {
        if prompt.isDefault {
            resetPrompt()
        } else {
            UserDefaults.standard.set(prompt.text, forKey: promptKey)
        }
    }

    /// Removes the stored prompt, so the default applies.
    static func resetPrompt() {
        UserDefaults.standard.removeObject(forKey: promptKey)
    }
}
