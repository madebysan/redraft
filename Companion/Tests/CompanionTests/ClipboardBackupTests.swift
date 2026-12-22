import AppKit
import XCTest
@testable import Companion

// Uses a private named pasteboard, never the user's clipboard.
final class ClipboardBackupTests: XCTestCase {
    private var pasteboard: NSPasteboard!

    override func setUp() {
        pasteboard = NSPasteboard(name: NSPasteboard.Name("CompanionTests-\(UUID().uuidString)"))
        copy("original")
    }

    override func tearDown() {
        pasteboard.releaseGlobally()
    }

    func testCancelBringsBackTheClipboardAfterRedraftsOwnCopy() {
        pasteboard.clearContents()
        let item = NSPasteboardItem()
        item.setString("original", forType: .string)
        item.setString("<b>original</b>", forType: .html)
        pasteboard.writeObjects([item])
        var backup = ClipboardBackup(of: pasteboard)
        copy("selection")
        backup.noteCopy(on: pasteboard)
        backup.restore(to: pasteboard)
        XCTAssertEqual(pasteboard.string(forType: .string), "original")
        XCTAssertEqual(pasteboard.string(forType: .html), "<b>original</b>")
    }

    func testCancelKeepsWhatTheUserCopiedSince() {
        var backup = ClipboardBackup(of: pasteboard)
        copy("selection")
        backup.noteCopy(on: pasteboard)
        copy("copied by the user")
        backup.restore(to: pasteboard)
        XCTAssertEqual(pasteboard.string(forType: .string), "copied by the user")
    }

    func testAClipboardClearedSinceStaysCleared() {
        var backup = ClipboardBackup(of: pasteboard)
        copy("selection")
        backup.noteCopy(on: pasteboard)
        pasteboard.clearContents()
        backup.restore(to: pasteboard)
        XCTAssertNil(pasteboard.string(forType: .string))
    }

    func testNothingIsRestoredWhenRedraftsCopyDidNothing() {
        var backup = ClipboardBackup(of: pasteboard)
        backup.noteCopy(on: pasteboard)
        copy("copied by the user")
        backup.restore(to: pasteboard)
        XCTAssertEqual(pasteboard.string(forType: .string), "copied by the user")
    }

    private func copy(_ text: String) {
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }
}
