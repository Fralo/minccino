import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    /// The global shortcut that triggers the polish action. Default: Control-Option-P.
    static let polish = Self("polish", initial: .init(.p, modifiers: [.control, .option]))
}
