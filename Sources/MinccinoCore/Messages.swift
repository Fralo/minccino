import Foundation

/// User-facing wording for each outcome (contracts/user-interface.md "Messages").
public enum Messages {
    /// The message to show the user for an outcome, or nil when none is shown
    /// (`.replaced` and `.ignored`).
    public static func text(for outcome: PolishOutcome) -> String? {
        switch outcome {
        case .replaced, .ignored:
            return nil
        case .leftOnClipboard(.targetChanged):
            return "Polished text is on your clipboard. You switched away, so it was not pasted."
        case .leftOnClipboard(.targetReadOnly):
            return "Polished text is on your clipboard. The selection can't be replaced here."
        case .failed(.permissionMissing):
            return "Minccino needs Accessibility access to read and replace your selection. Use \"Grant Accessibility Access…\" in the menu."
        case .failed(.noSelection):
            return "No text is selected."
        case .failed(.selectionTooLong(let count)):
            return "The selection is too long (\(count.formatted()) characters; the limit is \(Limits.maxSelectionLength.formatted()))."
        case .failed(.agentMissing):
            return "Claude Code was not found. Install it and make sure the `claude` command works in Terminal."
        case .failed(.agentFailed(let message)):
            return "Claude Code reported an error: \(message)"
        case .failed(.agentEmpty):
            return "Claude Code returned no text."
        case .failed(.agentTimedOut):
            return "Claude Code did not answer within \(Limits.agentTimeout.components.seconds) seconds."
        }
    }
}
