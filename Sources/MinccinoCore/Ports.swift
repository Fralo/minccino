// FROZEN after T003: do not edit. See specs/001-text-polish-shortcut/data-model.md "Ports".
//
// The protocols through which MinccinoCore reaches the system. The app target provides the
// real implementations; tests provide fakes. Everything runs on the main actor.

/// The Accessibility permission needed to read and replace text in other applications.
@MainActor
public protocol Permissions {
    var isGranted: Bool { get }
    /// Shows the system's permission prompt. The coordinator never calls this.
    func request()
}

/// Everything that was on the clipboard at one moment. Only the `Clipboard` that made it
/// knows what `storage` holds.
public struct ClipboardSnapshot: Sendable {
    public let storage: any Sendable

    public init(_ storage: any Sendable) {
        self.storage = storage
    }
}

@MainActor
public protocol Clipboard {
    /// Increases every time the clipboard's contents change.
    var changeCount: Int { get }
    func snapshot() -> ClipboardSnapshot
    func restore(_ snapshot: ClipboardSnapshot)
    /// The clipboard's plain text, or `nil` when it holds none (empty, image, file).
    func readText() -> String?
    /// Replaces the clipboard with `text`, marked so clipboard managers skip it.
    func writeText(_ text: String)
}

@MainActor
public protocol FrontApp {
    /// The frontmost application and its focused element, or `nil` when there is none.
    func currentTarget() -> Target?
    /// Waits for the shortcut's modifier keys to be released (up to
    /// `Timing.modifierReleaseWait`), then posts the copy keystroke.
    func sendCopy() async
    /// Posts the paste keystroke.
    func sendPaste()
}

@MainActor
public protocol Agent {
    /// Sends the prompt and the selected text to the agent and returns its reply,
    /// already trimmed and never empty.
    func polish(prompt: String, text: String) async throws(AgentError) -> String
}

@MainActor
public protocol Feedback {
    /// On when an action starts, off when it ends. Not called for an ignored trigger.
    func setWorking(_ working: Bool)
    /// Called once per action with its outcome. Not called for `.ignored`.
    func finished(_ outcome: PolishOutcome)
}

@MainActor
public protocol Pause {
    func wait(_ duration: Duration) async
}
