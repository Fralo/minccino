/// The instruction sent to the agent before the selected text (FR-012, FR-014).
public struct PolishPrompt: Equatable, Sendable {
    public let text: String

    /// Fails when `text` is empty or whitespace-only. Stores the text as given (not trimmed).
    public init?(_ text: String) {
        guard !text.allSatisfy(\.isWhitespace) else { return nil }
        self.text = text
    }

    public static let `default` = PolishPrompt(
        "Fix the grammar, spelling, and clarity of the text between the <text> tags. "
            + "Preserve its original meaning, tone, and language. "
            + "Return only the revised text, with no explanations, quotes, or tags."
    )!

    public var isDefault: Bool { self == .default }
}
