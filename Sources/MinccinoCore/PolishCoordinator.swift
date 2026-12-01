import Foundation

/// Runs one polish action: copy the selection, send it to the agent, paste the reply back
/// (data-model.md "Action state"). No logging: user text must never reach a log.
@MainActor
public final class PolishCoordinator {
    private let permissions: any Permissions
    private let clipboard: any Clipboard
    private let frontApp: any FrontApp
    private let agent: any Agent
    private let feedback: any Feedback
    private let pause: any Pause
    private let prompt: @MainActor () -> PolishPrompt
    private var isRunning = false

    public init(
        permissions: any Permissions,
        clipboard: any Clipboard,
        frontApp: any FrontApp,
        agent: any Agent,
        feedback: any Feedback,
        pause: any Pause,
        prompt: @escaping @MainActor () -> PolishPrompt
    ) {
        self.permissions = permissions
        self.clipboard = clipboard
        self.frontApp = frontApp
        self.agent = agent
        self.feedback = feedback
        self.pause = pause
        self.prompt = prompt
    }

    /// Runs one polish action. Returns `.ignored` immediately if one is already running.
    @discardableResult
    public func trigger() async -> PolishOutcome {
        guard !isRunning else { return .ignored }
        isRunning = true
        feedback.setWorking(true)
        let outcome = await run()
        feedback.setWorking(false)
        feedback.finished(outcome)
        isRunning = false
        return outcome
    }

    private func run() async -> PolishOutcome {
        guard permissions.isGranted else { return .failed(.permissionMissing) }
        guard let target = frontApp.currentTarget() else { return .failed(.noSelection) }

        let original = clipboard.snapshot()
        let countBeforeCopy = clipboard.changeCount
        await frontApp.sendCopy()

        var waited = Duration.zero
        while clipboard.changeCount == countBeforeCopy && waited < Timing.copyWait {
            await pause.wait(Timing.copyPollInterval)
            waited += Timing.copyPollInterval
        }
        // Nothing was copied, so the clipboard is untouched and needs no restore.
        guard clipboard.changeCount != countBeforeCopy else { return .failed(.noSelection) }

        let text = clipboard.readText() ?? ""
        // Put the user's clipboard back before the (slow) agent runs; later failures need no clipboard work.
        clipboard.restore(original)
        guard !text.isEmpty else { return .failed(.noSelection) }
        guard text.count <= Limits.maxSelectionLength else {
            return .failed(.selectionTooLong(count: text.count))
        }

        let reply: String
        do {
            reply = try await agent.polish(prompt: prompt().text, text: text)
        } catch {
            switch error {
            case .missing: return .failed(.agentMissing)
            case .failed(let message): return .failed(.agentFailed(message: message))
            case .empty: return .failed(.agentEmpty)
            case .timedOut: return .failed(.agentTimedOut)
            }
        }
        let result = reply.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !result.isEmpty else { return .failed(.agentEmpty) }

        let current = frontApp.currentTarget()
        guard let current, current.matches(target) else {
            clipboard.writeText(result)
            return .leftOnClipboard(.targetChanged)
        }
        if target.acceptsText == false || current.acceptsText == false {
            clipboard.writeText(result)
            return .leftOnClipboard(.targetReadOnly)
        }

        // Fresh snapshot: the user may have copied something while the agent ran.
        let beforePaste = clipboard.snapshot()
        clipboard.writeText(result)
        frontApp.sendPaste()
        await pause.wait(Timing.pasteSettle)
        clipboard.restore(beforePaste)
        return .replaced
    }
}
