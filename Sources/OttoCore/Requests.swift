/// Everything the ways in (shortcuts, menu, dragging, terminal) can ask of the core.
public enum Request: Equatable, Sendable, Codable {
    case status
    case snap(SnapDirection)
    /// Save the open windows under this name. Without `replace`, an existing name is asked about first.
    case saveLayout(String, replace: Bool)
    case applyLayout(String)
    /// Control + Option + 1, 2 or 3: the layout in that place in the list.
    case applyLayoutNumber(Int)
    case listLayouts
    case renameLayout(String, to: String)
    /// Moves a layout up (negative) or down (positive) in the list, which changes its number.
    case moveLayout(String, by: Int)
    case deleteLayout(String)
    case setSwitchLayoutsAutomatically(Bool)
    /// Starts a text grab: Brandon drags a box and its text goes on the clipboard.
    case grab
    /// `otto clips`: the history, newest first, numbered.
    case listClips
    /// `otto clips 3`: puts that copy on the clipboard.
    case copyClip(Int)
    /// Picking a copy in the list: puts it on the clipboard and pastes it into the app in front.
    case pasteClip(Int)
    case clearClips
    /// The plain text switch: while on, every copy loses its formatting.
    case setPlainText(Bool)
    /// Control + Option + P: pastes the clipboard as plain text, once.
    case pastePlain
    /// `otto paste`: the clipboard as plain text, printed.
    case printPlain

    // From the Mac itself, not from Brandon.
    /// The displays changed a moment ago and have stayed the same since.
    case displaysSettled
    case goingToSleep
    case wokeUp
}

public enum SnapDirection: String, Equatable, Sendable, Codable, CaseIterable {
    /// Left half, then two-thirds, then one-third.
    case left
    case right
    /// Fills the usable area.
    case up
    /// Puts the window back where it was before snapping.
    case down
}

/// The core's answer: what happened, in words Brandon reads in the terminal or a short sign on screen.
public struct Reply: Equatable, Sendable, Codable {
    public enum Kind: String, Sendable, Codable {
        /// It worked.
        case done
        /// Nothing to do, and that is fine (no window in front, say).
        case nothing
        /// Something went wrong; the text says what.
        case problem
        /// Accessibility is off, so windows can't move.
        case needsAccessibility
        /// A layout with that name exists; ask before replacing it.
        case askToReplace
        /// Screen Recording is off, so a grab can't read the screen.
        case needsScreenRecording
    }

    public var kind: Kind
    public var text: String

    public init(_ kind: Kind, _ text: String) {
        self.kind = kind
        self.text = text
    }

    public var ok: Bool { kind == .done || kind == .nothing }

    static let needsAccessibility = Reply(
        .needsAccessibility,
        "Otto can't move windows yet: it needs Accessibility. Turn on Otto in System Settings → Privacy & Security → System & App Protection Override, and choose Override System Protections so it works with every app.")

    static let needsScreenRecording = Reply(
        .needsScreenRecording,
        "Otto can't read the screen yet: text grab needs Screen Recording. Turn on Otto in System Settings → Privacy & Security → Screen & System Audio Recording. Everything else works without it.")
}
