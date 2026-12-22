import AppKit

// The clipboard as it was before Redraft pressed ⌘C to read the selection.
struct ClipboardBackup {
    private let items: [NSPasteboardItem]
    private let originalChangeCount: Int
    private var copyChangeCount: Int?

    init(of pasteboard: NSPasteboard) {
        originalChangeCount = pasteboard.changeCount
        items = (pasteboard.pasteboardItems ?? []).map { item in
            let copy = NSPasteboardItem()
            for type in item.types {
                if let data = item.data(forType: type) {
                    copy.setData(data, forType: type)
                }
            }
            return copy
        }
    }

    // Record that the clipboard now holds the selection Redraft copied.
    mutating func noteCopy(on pasteboard: NSPasteboard) {
        guard pasteboard.changeCount != originalChangeCount else { return }
        copyChangeCount = pasteboard.changeCount
    }

    // Undo Redraft's own copy, and nothing else: anything copied or cleared since then is the user's.
    func restore(to pasteboard: NSPasteboard) {
        guard pasteboard.changeCount == copyChangeCount else { return }
        pasteboard.clearContents()
        if !items.isEmpty {
            pasteboard.writeObjects(items)
        }
    }
}
