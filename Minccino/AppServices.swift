import KeyboardShortcuts
import MinccinoCore

/// Builds the coordinator with the system adapters and connects the global shortcut.
@MainActor
enum AppServices {
    private static var coordinator: PolishCoordinator?

    /// Called once from `MinccinoApp.init`, before the application has finished launching.
    static func start(model: AppModel) {
        let permissions = SystemPermissions()
        model.permissionGranted = permissions.isGranted

        let coordinator = PolishCoordinator(
            permissions: permissions,
            clipboard: SystemClipboard(),
            frontApp: SystemFrontApp(),
            agent: ClaudeAgent(),
            feedback: AppFeedback(model: model),
            pause: TaskPause(),
            prompt: { model.prompt }
        )
        self.coordinator = coordinator

        KeyboardShortcuts.onKeyDown(for: .polish) {
            Task { @MainActor in
                model.permissionGranted = permissions.isGranted
                await coordinator.trigger()
            }
        }

        // The system's permission dialog needs a running application, so ask after launch.
        // Its own text does not say why, so show the reason alongside it (Principle II, FR-017).
        if !permissions.isGranted {
            Task { @MainActor in
                ToastPanel.show(SystemPermissions.reason)
                permissions.request()
            }
        }
    }
}

/// The `Agent` port: Claude Code run as a child process, interpreted by `AgentRequest`.
extension ClaudeAgent: Agent {
    func polish(prompt: String, text: String) async throws(AgentError) -> String {
        guard let executable = await locateExecutable() else {
            throw .missing
        }
        let request = AgentRequest(prompt: prompt, text: text)
        let result: ProcessResult
        do {
            result = try await run(
                executable: executable,
                arguments: AgentRequest.arguments,
                input: request.input,
                timeout: request.timeout
            )
        } catch {
            switch error {
            case .couldNotStart(let description):
                throw AgentRequest.launchFailure(description)
            }
        }
        return try AgentRequest.reply(
            exitStatus: result.exitStatus,
            standardOutput: result.standardOutput,
            standardError: result.standardError,
            timedOut: result.timedOut
        )
    }
}

private struct TaskPause: Pause {
    func wait(_ duration: Duration) async {
        try? await Task.sleep(for: duration)
    }
}
