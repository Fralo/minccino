import AppKit

/// A small message near the menu bar that never takes keyboard focus.
@MainActor
enum ToastPanel {
    private final class Panel: NSPanel {
        override var canBecomeKey: Bool { false }
        override var canBecomeMain: Bool { false }
    }

    private static let margin: CGFloat = 12
    private static let padding: CGFloat = 12
    private static let maxTextWidth: CGFloat = 360

    private static let label: NSTextField = {
        let label = NSTextField(wrappingLabelWithString: "")
        label.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        label.preferredMaxLayoutWidth = maxTextWidth
        return label
    }()

    private static let panel: Panel = {
        let panel = Panel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                          backing: .buffered, defer: true)
        panel.level = .statusBar
        panel.hidesOnDeactivate = false
        panel.ignoresMouseEvents = true
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true

        let background = NSVisualEffectView()
        background.material = .hudWindow
        background.blendingMode = .behindWindow
        background.state = .active
        background.wantsLayer = true
        background.layer?.cornerRadius = 10
        background.layer?.masksToBounds = true
        background.addSubview(label)
        panel.contentView = background
        return panel
    }()

    private static var dismissal: Task<Void, Never>?

    static func show(_ text: String) {
        dismissal?.cancel()

        label.stringValue = text
        let textSize = label.sizeThatFits(NSSize(width: maxTextWidth, height: .greatestFiniteMagnitude))
        label.frame = NSRect(x: padding, y: padding, width: ceil(textSize.width), height: ceil(textSize.height))
        let size = NSSize(width: label.frame.width + 2 * padding, height: label.frame.height + 2 * padding)

        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 800, height: 600)
        panel.setFrame(NSRect(x: visible.maxX - size.width - margin,
                              y: visible.maxY - size.height - margin,
                              width: size.width, height: size.height), display: true)
        panel.alphaValue = 1
        panel.orderFrontRegardless()

        dismissal = Task { @MainActor in
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            await NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.3
                panel.animator().alphaValue = 0
            }
            guard !Task.isCancelled else { return }
            panel.orderOut(nil)
        }
    }
}
