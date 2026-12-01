import SwiftUI

@main
struct MinccinoApp: App {
    @State private var model: AppModel

    init() {
        let model = AppModel()
        _model = State(initialValue: model)
        AppServices.start(model: model)
    }

    var body: some Scene {
        MenuBarExtra {
            MenuContent()
                .environment(model)
        } label: {
            MenuBarIcon()
                .environment(model)
        }
        Settings {
            SettingsView()
                .environment(model)
        }
    }
}

/// A view of its own, so that it is redrawn when the model changes; state read directly in
/// the `App` body does not reliably update a `MenuBarExtra` label.
private struct MenuBarIcon: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Image(systemName: iconName)
    }

    private var iconName: String {
        if model.isWorking { return "ellipsis.circle" }
        return model.permissionGranted ? "wand.and.stars" : "exclamationmark.triangle"
    }
}
