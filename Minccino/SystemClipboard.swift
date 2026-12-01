import AppKit
import MinccinoCore

/// The `Clipboard` port over the general pasteboard. Never logs contents (Principle II).
@MainActor
final class SystemClipboard: Clipboard {
    private let pasteboard = NSPasteboard.general
    private static let transientType = NSPasteboard.PasteboardType("org.nspasteboard.TransientType")

    init() {}

    var changeCount: Int { pasteboard.changeCount }

    func snapshot() -> ClipboardSnapshot {
        // Reading every type's data now also resolves lazily promised data.
        let items: [[String: Data]] = (pasteboard.pasteboardItems ?? []).map { item in
            var types: [String: Data] = [:]
            for type in item.types {
                if let data = item.data(forType: type) { types[type.rawValue] = data }
            }
            return types
        }
        return ClipboardSnapshot(items)
    }

    func restore(_ snapshot: ClipboardSnapshot) {
        pasteboard.clearContents()
        guard let items = snapshot.storage as? [[String: Data]], !items.isEmpty else { return }
        let restored = items.map { types in
            let item = NSPasteboardItem()
            for (type, data) in types {
                item.setData(data, forType: NSPasteboard.PasteboardType(type))
            }
            return item
        }
        pasteboard.writeObjects(restored)
    }

    func readText() -> String? {
        pasteboard.string(forType: .string)
    }

    func writeText(_ text: String) {
        pasteboard.clearContents()
        let item = NSPasteboardItem()
        item.setString(text, forType: .string)
        item.setData(Data(), forType: Self.transientType)
        pasteboard.writeObjects([item])
    }
}
