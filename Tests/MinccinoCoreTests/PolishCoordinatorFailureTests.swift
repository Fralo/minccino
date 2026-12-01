import Testing
@testable import MinccinoCore

@MainActor
private func coordinator(_ f: Fakes) -> PolishCoordinator {
    PolishCoordinator(
        permissions: f.permissions, clipboard: f.clipboard, frontApp: f.frontApp,
        agent: f.agent, feedback: f.feedback, pause: f.pause, prompt: { .default }
    )
}

private let tooLongCount = Limits.maxSelectionLength + 1

/// Every failed case of data-model.md `PolishOutcome`, with the setup that causes it.
enum FailureCase: CaseIterable, Sendable {
    case permissionMissing, noTarget, nothingSelected, nonTextSelection, emptySelection, tooLong
    case agentMissing, agentFailed, agentEmpty, whitespaceReply, agentTimedOut

    static let agentCases: [FailureCase] = [.agentMissing, .agentFailed, .agentEmpty, .whitespaceReply, .agentTimedOut]

    var expected: PolishOutcome {
        switch self {
        case .permissionMissing: .failed(.permissionMissing)
        case .noTarget, .nothingSelected, .nonTextSelection, .emptySelection: .failed(.noSelection)
        case .tooLong: .failed(.selectionTooLong(count: tooLongCount))
        case .agentMissing: .failed(.agentMissing)
        case .agentFailed: .failed(.agentFailed(message: "boom: exit 1"))
        case .agentEmpty, .whitespaceReply: .failed(.agentEmpty)
        case .agentTimedOut: .failed(.agentTimedOut)
        }
    }

    var reachesAgent: Bool { Self.agentCases.contains(self) }

    @MainActor func apply(to f: Fakes) {
        switch self {
        case .permissionMissing: f.permissions.isGranted = false
        case .noTarget: f.frontApp.target = nil
        case .nothingSelected: f.frontApp.selection = nil
        case .nonTextSelection: f.frontApp.selection = .other("image")
        case .emptySelection: f.frontApp.selection = .text("")
        case .tooLong: f.frontApp.selection = .text(String(repeating: "a", count: tooLongCount))
        case .agentMissing: f.agent.result = .failure(.missing)
        case .agentFailed: f.agent.result = .failure(.failed(message: "boom: exit 1"))
        case .agentEmpty: f.agent.result = .failure(.empty)
        case .whitespaceReply: f.agent.result = .success(" \n\t \n")
        case .agentTimedOut: f.agent.result = .failure(.timedOut)
        }
    }
}

private let clipboards: [FakeClipboardContents] = [.text("marker"), .other("image")]

@MainActor @Suite struct PolishCoordinatorFailureTests {
    @Test(arguments: FailureCase.allCases, clipboards)
    func failureLeavesEverythingAsItWas(failure: FailureCase, before: FakeClipboardContents) async {
        let f = Fakes(clipboard: before)
        failure.apply(to: f)
        let outcome = await coordinator(f).trigger()
        #expect(outcome == failure.expected)
        #expect(f.feedback.outcomes == [failure.expected])
        #expect(f.frontApp.pasteCount == 0)
        #expect(f.clipboard.contents == before) // SC-005
        #expect(f.clipboard.writes.isEmpty)
        #expect(f.feedback.workingChanges == [true, false])
        #expect(f.agent.calls.count == (failure.reachesAgent ? 1 : 0))
    }

    @Test func permissionMissingTouchesNothing() async {
        let f = Fakes()
        FailureCase.permissionMissing.apply(to: f)
        await coordinator(f).trigger()
        #expect(f.frontApp.copyCount == 0)
        #expect(f.clipboard.changeCount == 0)
        #expect(f.clipboard.restoreCount == 0)
        #expect(f.permissions.requestCount == 0)
    }

    @Test func noTargetSendsNoCopy() async {
        let f = Fakes()
        FailureCase.noTarget.apply(to: f)
        await coordinator(f).trigger()
        #expect(f.frontApp.copyCount == 0)
    }

    @Test func nothingSelectedWaitsExactlyTheCopyWait() async {
        let f = Fakes()
        FailureCase.nothingSelected.apply(to: f)
        await coordinator(f).trigger()
        #expect(f.pause.total == Timing.copyWait)
    }

    @Test func selectionAtTheLimitIsAccepted() async {
        let atLimit = String(repeating: "a", count: Limits.maxSelectionLength)
        let f = Fakes(selection: .text(atLimit))
        #expect(await coordinator(f).trigger() == .replaced)
        #expect(f.agent.calls.first?.text == atLimit)
    }

    @Test(arguments: FailureCase.agentCases, clipboards)
    func clipboardIsRestoredBeforeTheAgentRuns(failure: FailureCase, before: FakeClipboardContents) async {
        let f = Fakes(clipboard: before)
        failure.apply(to: f)
        var duringAgent: FakeClipboardContents?
        f.agent.whileRunning = { duringAgent = f.clipboard.contents }
        await coordinator(f).trigger()
        #expect(duringAgent == before)
    }

    @Test(arguments: FailureCase.allCases)
    func nextTriggerSucceedsAfterFailure(failure: FailureCase) async {
        let f = Fakes()
        let target = f.frontApp.target
        let c = coordinator(f)
        failure.apply(to: f)
        #expect(await c.trigger() == failure.expected)

        f.permissions.isGranted = true
        f.frontApp.target = target
        f.frontApp.selection = .text("original")
        f.agent.result = .success("polished")
        #expect(await c.trigger() == .replaced)
        #expect(f.feedback.outcomes == [failure.expected, .replaced])
        #expect(f.feedback.workingChanges == [true, false, true, false])
    }
}
