import Carbon.HIToolbox

// Apps match shortcuts by the character a key types, and layouts such as Dvorak or Turkish F
// put C and V on other keys.
enum KeyboardLayout {
    // The key that types `character` with ⌘ held. The ANSI key wins whenever it does, and is
    // also the fallback for layouts that don't type the character at all.
    static func commandKeyCode(
        for character: Character,
        ansi: Int,
        layout: TISInputSource? = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue()
    ) -> UInt16 {
        let ansi = UInt16(ansi)
        guard let layout, let property = TISGetInputSourceProperty(layout, kTISPropertyUnicodeKeyLayoutData) else {
            return ansi
        }
        let data = Unmanaged<CFData>.fromOpaque(property).takeUnretainedValue() as Data
        let candidates = [ansi] + (0..<128).filter { $0 != ansi }
        return candidates.first { self.character(for: $0, in: data) == String(character) } ?? ansi
    }

    private static func character(for keyCode: UInt16, in layoutData: Data) -> String? {
        layoutData.withUnsafeBytes { bytes in
            guard let layout = bytes.bindMemory(to: UCKeyboardLayout.self).baseAddress else { return nil }
            var deadKeys: UInt32 = 0
            var length = 0
            var characters = [UniChar](repeating: 0, count: 4)
            let status = UCKeyTranslate(
                layout, keyCode, UInt16(kUCKeyActionDown), UInt32(cmdKey >> 8), UInt32(LMGetKbdType()),
                OptionBits(kUCKeyTranslateNoDeadKeysMask), &deadKeys, characters.count, &length, &characters
            )
            guard status == noErr, length > 0 else { return nil }
            return String(utf16CodeUnits: characters, count: length)
        }
    }
}
