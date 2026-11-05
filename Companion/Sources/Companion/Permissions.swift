import AppKit
import ApplicationServices

// The one permission Redraft needs, listed under Privacy & Security → Accessibility. Redraft uses
// the Accessibility API to read and verify the selection before sending ⌘C and ⌘V.
enum Permissions {
    static var isGranted: Bool {
        AXIsProcessTrusted()
    }

    // Shows the system prompt and adds Redraft to the Accessibility list if it is missing.
    @discardableResult
    static func request() -> Bool {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        return AXIsProcessTrustedWithOptions(options as CFDictionary)
    }
}
