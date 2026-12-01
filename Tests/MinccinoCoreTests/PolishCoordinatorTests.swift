import Testing
@testable import MinccinoCore

@MainActor
private func coordinator(_ f: Fakes, prompt: PolishPrompt = .default) -> PolishCoordinator {
    PolishCoordinator(
        permissions: f.permissions, clipboard: f.clipboard, frontApp: f.frontApp,
        agent: f.agent, feedback: f.feedback, pause: f.pause, prompt: { prompt }
    )
}

@MainActor @Suite struct PolishCoordinatorTests {
    @Test(arguments: [FakeClipboardContents.text("marker"), .other("image")])
    func successReplacesAndRestoresClipboard(before: FakeClipboardContents) async {
        let f = Fakes(clipboard: before)
        let outcome = await coordinator(f).trigger()
        #expect(outcome == .replaced)
        #expect(f.frontApp.pasteCount == 1)
        #expect(f.frontApp.pasted == ["polished"])
        #expect(f.agent.calls.count == 1)
        #expect(f.agent.calls.first?.prompt == PolishPrompt.default.text)
        #expect(f.agent.calls.first?.text == "original")
        #expect(f.clipboard.contents == before)
        #expect(f.feedback.outcomes == [.replaced])
    }

    @Test func replyIsTrimmedAndOtherwiseUnchanged() async {
        let f = Fakes()
        f.agent.result = .success("\n  Line one.\n\n  Line  two.  \n\n")
        await coordinator(f).trigger()
        #expect(f.frontApp.pasted == ["Line one.\n\n  Line  two."])
    }

    @Test func customPromptIsSent() async {
        let f = Fakes()
        await coordinator(f, prompt: PolishPrompt("Translate to Italian")!).trigger()
        #expect(f.agent.calls.first?.prompt == "Translate to Italian")
    }

    @Test func userCopyDuringAgentIsKeptAfterPaste() async {
        let f = Fakes()
        f.agent.whileRunning = { f.clipboard.simulateExternalCopy(.text("copied meanwhile")) }
        #expect(await coordinator(f).trigger() == .replaced)
        #expect(f.clipboard.contents == .text("copied meanwhile"))
    }

    @Test(arguments: [
        Target(processID: 2, focusedElement: FocusToken("field"), acceptsText: true),
        Target(processID: 1, focusedElement: FocusToken("other"), acceptsText: true),
    ])
    func targetChangedLeavesResultOnClipboard(newTarget: Target) async {
        let f = Fakes()
        f.agent.whileRunning = { f.frontApp.target = newTarget }
        #expect(await coordinator(f).trigger() == .leftOnClipboard(.targetChanged))
        #expect(f.frontApp.pasteCount == 0)
        #expect(f.clipboard.contents == .text("polished"))
    }

    @Test func readOnlyTargetLeavesResultOnClipboard() async {
        let f = Fakes()
        f.frontApp.target = Target(processID: 1, focusedElement: FocusToken("field"), acceptsText: false)
        #expect(await coordinator(f).trigger() == .leftOnClipboard(.targetReadOnly))
        #expect(f.frontApp.pasteCount == 0)
        #expect(f.clipboard.contents == .text("polished"))
    }

    @Test func secondTriggerWhileRunningIsIgnored() async {
        let f = Fakes()
        let c = coordinator(f)
        var second: PolishOutcome?
        f.agent.whileRunning = { second = await c.trigger() }
        #expect(await c.trigger() == .replaced)
        #expect(second == .ignored)
        #expect(f.agent.calls.count == 1)
        #expect(f.frontApp.pasteCount == 1)
        #expect(f.feedback.outcomes == [.replaced])
    }

    @Test func workingIndicationWrapsTheAction() async {
        let f = Fakes()
        var workingDuringAgent = false
        f.agent.whileRunning = { workingDuringAgent = f.feedback.isWorking }
        await coordinator(f).trigger()
        #expect(workingDuringAgent)
        #expect(f.feedback.workingChanges == [true, false])
        #expect(f.feedback.outcomes.count == 1)
    }

    @Test func runsAgainAfterCompleting() async {
        let f = Fakes()
        let c = coordinator(f)
        #expect(await c.trigger() == .replaced)
        #expect(await c.trigger() == .replaced)
        #expect(f.agent.calls.count == 2)
        #expect(f.feedback.outcomes == [.replaced, .replaced])
    }

    @Test func noSelectionFailsWithoutTouchingClipboard() async {
        let f = Fakes(selection: nil)
        #expect(await coordinator(f).trigger() == .failed(.noSelection))
        #expect(f.agent.calls.isEmpty)
        #expect(f.clipboard.changeCount == 0)
        #expect(f.pause.total >= Timing.copyWait)
    }
}
