import MinccinoCore
import Observation

/// Everything the menu and the settings window display.
@Observable
@MainActor
final class AppModel {
    /// True while a polish action is running.
    var isWorking = false
    /// The most recent message for the user; cleared by a successful action.
    var lastMessage: String?
    /// Whether Accessibility access is granted, as of the last check.
    var permissionGranted = true
    /// The prompt sent with every polish action.
    var prompt: PolishPrompt = SettingsStore.loadPrompt()
}
