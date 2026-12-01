// FROZEN after T003: do not edit. See specs/001-text-polish-shortcut/data-model.md.

/// An opaque identity for the focused UI element. Compared for equality only.
public struct FocusToken: Equatable, @unchecked Sendable {
    private let value: AnyHashable

    public init(_ value: some Hashable) {
        self.value = AnyHashable(value)
    }
}

/// Where a polish action was triggered.
public struct Target: Equatable, Sendable {
    /// Process id of the frontmost application.
    public let processID: Int32
    /// The focused element, when the application exposes one.
    public let focusedElement: FocusToken?
    /// `false` when the application reports the selection cannot be replaced; `nil` when unknown.
    public let acceptsText: Bool?

    public init(processID: Int32, focusedElement: FocusToken? = nil, acceptsText: Bool? = nil) {
        self.processID = processID
        self.focusedElement = focusedElement
        self.acceptsText = acceptsText
    }

    /// Same application and, when both sides know their focused element, the same element.
    /// `acceptsText` plays no part in matching.
    public func matches(_ other: Target) -> Bool {
        guard processID == other.processID else { return false }
        if let mine = focusedElement, let theirs = other.focusedElement {
            return mine == theirs
        }
        return true
    }
}
