import AppKit
import SwiftUI

/// Shown inside the menu; visible only while `AppModel.permissionGranted` is false.
struct PermissionMenuItem: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Group {
            if !model.permissionGranted {
                Text(SystemPermissions.reason)
                Button("Grant Accessibility Access…") {
                    let permissions = SystemPermissions()
                    permissions.request()  // makes the app appear in the system's list
                    permissions.openSettings()
                }
                Divider()
            }
        }
        // Menu-style MenuBarExtra does not reliably call onAppear on each opening, so also
        // refresh whenever any menu starts tracking. If the Group is empty (permission granted)
        // these may not fire; a later revocation is then caught by the shortcut's own check.
        .onReceive(NotificationCenter.default.publisher(for: NSMenu.didBeginTrackingNotification)) { _ in
            refresh()
        }
        .onAppear(perform: refresh)
        .task { refresh() }
    }

    private func refresh() {
        model.permissionGranted = SystemPermissions().isGranted
    }
}
