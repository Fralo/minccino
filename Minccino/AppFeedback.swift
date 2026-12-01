import MinccinoCore

/// Shows the coordinator's progress and results in the menu bar and the message panel.
@MainActor
final class AppFeedback: Feedback {
    private let model: AppModel

    init(model: AppModel) {
        self.model = model
    }

    func setWorking(_ working: Bool) {
        model.isWorking = working
    }

    func finished(_ outcome: PolishOutcome) {
        let message = Messages.text(for: outcome)
        model.lastMessage = message
        if let message {
            ToastPanel.show(message)
        }
    }
}
