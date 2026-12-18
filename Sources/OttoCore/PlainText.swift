extension Otto {
    func setPlainText(_ on: Bool) -> Reply {
        settings.plainText = on
        return Reply(.done, on ? "Plain text is on: copies lose their formatting." : "Plain text is off: copies keep their formatting.")
    }

    /// Pastes what's on the clipboard as plain text, once, and leaves the clipboard as it was.
    func pastePlain() -> Reply {
        guard let text = textToPaste() else { return Reply(.nothing, "Nothing to paste as text.") }
        guard mac.canMoveWindows else { return .needsAccessibility }
        mac.pasteOnce(text)
        return Reply(.done, "Pasted as plain text.")
    }

    func printPlain() -> Reply {
        guard let text = textToPaste() else { return Reply(.nothing, "Nothing on the clipboard is text.") }
        return Reply(.done, text)
    }

    /// The clipboard's text, unless it's files or has no text worth pasting.
    private func textToPaste() -> String? {
        guard let copy = mac.clipboardNow(), !copy.isFiles, let text = copy.text, !text.allSatisfy(\.isWhitespace) else { return nil }
        return text
    }
}
