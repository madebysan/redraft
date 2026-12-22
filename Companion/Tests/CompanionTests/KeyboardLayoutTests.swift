import Carbon.HIToolbox
import XCTest
@testable import Companion

// Reads layouts macOS ships with. Never switches the active one and never posts a key.
final class KeyboardLayoutTests: XCTestCase {
    func testLayoutsWithCopyAndPasteOnTheAnsiKeysAreUnchanged() throws {
        for name in ["US", "ABC", "British", "French", "German", "Colemak", "DVORAK-QWERTYCMD", "Turkish-QWERTY-PC"] {
            let keys = try copyAndPaste(on: name)
            XCTAssertEqual(keys.copy, UInt16(kVK_ANSI_C), name)
            XCTAssertEqual(keys.paste, UInt16(kVK_ANSI_V), name)
        }
    }

    func testRemappedLayoutsUseTheKeysThatTypeCAndV() throws {
        let expected: [(String, Int, Int)] = [
            ("Dvorak", kVK_ANSI_I, kVK_ANSI_Period),
            ("Dvorak-Left", kVK_ANSI_D, kVK_ANSI_V),
            ("Dvorak-Right", kVK_ANSI_L, kVK_ANSI_Comma),
            ("Turkish", kVK_ANSI_V, kVK_ANSI_C),
            ("Turkish-Standard", kVK_ANSI_V, kVK_ANSI_C),
        ]
        for (name, copy, paste) in expected {
            let keys = try copyAndPaste(on: name)
            XCTAssertEqual(keys.copy, UInt16(copy), name)
            XCTAssertEqual(keys.paste, UInt16(paste), name)
        }
    }

    func testLayoutsWithoutTheCharacterFallBackToTheAnsiKeys() throws {
        XCTAssertEqual(KeyboardLayout.commandKeyCode(for: "c", ansi: kVK_ANSI_C, layout: nil), UInt16(kVK_ANSI_C))
        let us = try layout("US")
        XCTAssertEqual(KeyboardLayout.commandKeyCode(for: "ж", ansi: kVK_ANSI_V, layout: us), UInt16(kVK_ANSI_V))
    }

    private func copyAndPaste(on name: String) throws -> (copy: UInt16, paste: UInt16) {
        let source = try layout(name)
        return (KeyboardLayout.commandKeyCode(for: "c", ansi: kVK_ANSI_C, layout: source),
                KeyboardLayout.commandKeyCode(for: "v", ansi: kVK_ANSI_V, layout: source))
    }

    private func layout(_ name: String) throws -> TISInputSource {
        let filter = [kTISPropertyInputSourceID as String: "com.apple.keylayout.\(name)"] as CFDictionary
        let sources = TISCreateInputSourceList(filter, true)?.takeRetainedValue() as? [TISInputSource]
        return try XCTUnwrap(sources?.first, "missing layout \(name)")
    }
}
