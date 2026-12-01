// FROZEN after T003: do not edit. See specs/001-text-polish-shortcut/data-model.md.

/// The single result of one polish action.
public enum PolishOutcome: Equatable, Sendable {
    /// The selection was replaced in place and the clipboard restored.
    case replaced
    /// The result could not be inserted safely; it is on the clipboard instead.
    case leftOnClipboard(LeftOnClipboardReason)
    /// Nothing changed in the document; the clipboard is as it was before.
    case failed(PolishFailure)
    /// A trigger arrived while another action was running; nothing happened.
    case ignored
}

public enum LeftOnClipboardReason: Equatable, Sendable {
    /// The app or field that was focused at trigger time no longer is.
    case targetChanged
    /// The target reports that its selection cannot be replaced.
    case targetReadOnly
}

public enum PolishFailure: Equatable, Sendable {
    case permissionMissing
    /// Nothing selected, or the selection is not text.
    case noSelection
    case selectionTooLong(count: Int)
    case agentMissing
    case agentFailed(message: String)
    case agentEmpty
    case agentTimedOut
}

/// What the `Agent` port throws.
public enum AgentError: Error, Equatable, Sendable {
    /// The agent executable was not found.
    case missing
    /// The agent could not be started or exited with an error.
    case failed(message: String)
    /// The agent succeeded but returned no text.
    case empty
    case timedOut
}

public enum Limits {
    /// Longest selection accepted, in characters (`String.count`).
    public static let maxSelectionLength = 20_000
    /// How long the agent may run before the action fails.
    public static let agentTimeout: Duration = .seconds(60)
}

/// Waits used around the synthetic copy and paste (research.md item 4).
public enum Timing {
    /// How long to wait for the clipboard to change after the copy keystroke.
    public static let copyWait: Duration = .milliseconds(500)
    /// How often to check the clipboard while waiting for the copy.
    public static let copyPollInterval: Duration = .milliseconds(25)
    /// How long to wait after the paste keystroke before restoring the clipboard.
    public static let pasteSettle: Duration = .milliseconds(300)
    /// How long `FrontApp.sendCopy()` waits for the shortcut's modifiers to be released.
    public static let modifierReleaseWait: Duration = .seconds(1)
}
