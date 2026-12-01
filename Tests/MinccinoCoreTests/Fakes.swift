import Testing
@testable import MinccinoCore

// In-memory fakes of the six ports (Ports.swift), for coordinator tests.

@MainActor final class FakePermissions: Permissions {
    var isGranted = true
    private(set) var requestCount = 0

    func request() { requestCount += 1 }
}

/// What the clipboard holds. `.other` stands for non-text content such as an image.
enum FakeClipboardContents: Equatable, Sendable { case empty, text(String), other(String) }

@MainActor final class FakeClipboard: Clipboard {
    /// Settable by tests directly (no change count bump); the port methods bump `changeCount`.
    var contents: FakeClipboardContents
    private(set) var changeCount = 0
    /// Every `writeText` argument, in order.
    private(set) var writes: [String] = []
    private(set) var restoreCount = 0

    init(contents: FakeClipboardContents = .text("marker")) {
        self.contents = contents
    }

    func snapshot() -> ClipboardSnapshot { ClipboardSnapshot(contents) }

    func restore(_ snapshot: ClipboardSnapshot) {
        contents = snapshot.storage as! FakeClipboardContents
        changeCount += 1
        restoreCount += 1
    }

    func readText() -> String? {
        if case .text(let text) = contents { return text }
        return nil
    }

    func writeText(_ text: String) {
        writes.append(text)
        contents = .text(text)
        changeCount += 1
    }

    /// Simulates another app putting content on the clipboard (used by FakeFrontApp's copy).
    func simulateExternalCopy(_ contents: FakeClipboardContents) {
        self.contents = contents
        changeCount += 1
    }
}

@MainActor final class FakeFrontApp: FrontApp {
    /// What currentTarget() returns; tests change it mid-action to simulate the user switching away.
    var target: Target? = Target(processID: 1, focusedElement: FocusToken("field"), acceptsText: true)
    /// What the frontmost app has selected. nil = nothing selected (the copy keystroke changes nothing).
    var selection: FakeClipboardContents?
    private(set) var copyCount = 0
    private(set) var pasteCount = 0
    /// The clipboard text at the moment of each paste keystroke.
    private(set) var pasted: [String?] = []
    private let clipboard: FakeClipboard

    init(clipboard: FakeClipboard, selection: FakeClipboardContents? = .text("original")) {
        self.clipboard = clipboard
        self.selection = selection
    }

    func currentTarget() -> Target? { target }

    func sendCopy() async {
        copyCount += 1
        if let selection { clipboard.simulateExternalCopy(selection) }
    }

    func sendPaste() {
        pasteCount += 1
        pasted.append(clipboard.readText())
    }
}

@MainActor final class FakeAgent: Agent {
    /// What polish returns or throws.
    var result: Result<String, AgentError> = .success("polished")
    private(set) var calls: [(prompt: String, text: String)] = []
    /// Runs inside polish before it returns, so a test can act "while the agent is working"
    /// (switch the front app's target, fire a second trigger, inspect the working flag).
    var whileRunning: (@MainActor () async -> Void)?

    func polish(prompt: String, text: String) async throws(AgentError) -> String {
        calls.append((prompt, text))
        await whileRunning?()
        return try result.get()
    }
}

@MainActor final class FakeFeedback: Feedback {
    /// Every setWorking argument, in order.
    private(set) var workingChanges: [Bool] = []
    /// Every finished argument, in order.
    private(set) var outcomes: [PolishOutcome] = []
    var isWorking: Bool { workingChanges.last ?? false }

    func setWorking(_ working: Bool) { workingChanges.append(working) }
    func finished(_ outcome: PolishOutcome) { outcomes.append(outcome) }
}

@MainActor final class FakePause: Pause {
    /// Every wait, in order; each returns immediately.
    private(set) var waits: [Duration] = []
    var total: Duration { waits.reduce(.zero, +) }

    func wait(_ duration: Duration) async {
        waits.append(duration)
        await Task.yield() // let polling loops and concurrent triggers interleave
    }
}

/// A consistent set of fakes sharing one clipboard.
@MainActor struct Fakes {
    let permissions = FakePermissions()
    let clipboard: FakeClipboard
    let frontApp: FakeFrontApp
    let agent = FakeAgent()
    let feedback = FakeFeedback()
    let pause = FakePause()

    init(clipboard: FakeClipboardContents = .text("marker"), selection: FakeClipboardContents? = .text("original")) {
        self.clipboard = FakeClipboard(contents: clipboard)
        self.frontApp = FakeFrontApp(clipboard: self.clipboard, selection: selection)
    }
}

@MainActor @Suite struct FakesSelfTests {
    @Test func copyPasteAndRestoreRoundTrip() async throws {
        let f = Fakes()
        let snapshot = f.clipboard.snapshot()
        let before = f.clipboard.changeCount
        await f.frontApp.sendCopy()
        #expect(f.clipboard.changeCount > before)
        #expect(f.clipboard.readText() == "original")
        f.clipboard.writeText("result")
        f.frontApp.sendPaste()
        #expect(f.frontApp.pasted == ["result"])
        f.clipboard.restore(snapshot)
        #expect(f.clipboard.contents == .text("marker"))
        #expect(f.clipboard.writes == ["result"])
        #expect(f.clipboard.restoreCount == 1)
    }

    @Test func noSelectionLeavesClipboardUnchanged() async {
        let f = Fakes(clipboard: .other("image"), selection: nil)
        await f.frontApp.sendCopy()
        #expect(f.clipboard.changeCount == 0)
        #expect(f.clipboard.readText() == nil)
        #expect(f.frontApp.copyCount == 1)
    }

    @Test func agentRecordsCallsAndThrows() async {
        let f = Fakes()
        var ran = false
        f.agent.whileRunning = { ran = true }
        f.agent.result = .failure(.timedOut)
        await #expect(throws: AgentError.timedOut) {
            try await f.agent.polish(prompt: "p", text: "t")
        }
        #expect(ran)
        #expect(f.agent.calls.count == 1 && f.agent.calls[0].text == "t")
    }

    @Test func pauseAndFeedbackRecord() async {
        let f = Fakes()
        await f.pause.wait(.milliseconds(25))
        await f.pause.wait(.milliseconds(300))
        #expect(f.pause.total == .milliseconds(325))
        f.feedback.setWorking(true)
        #expect(f.feedback.isWorking)
        f.feedback.setWorking(false)
        f.feedback.finished(.replaced)
        #expect(!f.feedback.isWorking && f.feedback.outcomes == [.replaced])
    }
}
