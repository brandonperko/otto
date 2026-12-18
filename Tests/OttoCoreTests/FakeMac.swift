import CoreGraphics
@testable import OttoCore

/// A pretend Mac with Brandon's two displays, as they were on 2026-12-17, in the top-left coordinates
/// Accessibility uses. The built-in display has the menu bar (33 pt) and the Dock on its left (43 pt).
/// The Studio Display sits above it, 578 pt further left, with nothing taken off. The ids are made up.
enum Desk {
    static let builtIn = Display(
        id: "11111111-1111-1111-1111-111111111111", name: "Built-in Retina Display",
        frame: CGRect(x: 0, y: 0, width: 1512, height: 982),
        usable: CGRect(x: 43, y: 33, width: 1469, height: 949))
    static let studio = Display(
        id: "22222222-2222-2222-2222-222222222222", name: "Studio Display",
        frame: CGRect(x: -578, y: -1440, width: 2560, height: 1440),
        usable: CGRect(x: -578, y: -1440, width: 2560, height: 1440))
}

@MainActor
final class FakeMac: MacPort {
    var displays: [Display]
    var windows: [Window]
    var frontWindowID: WindowID?
    var canMoveWindows = true
    var canReadScreen = true
    var now: Double = 0
    /// What's on the clipboard, as text. Nil when it holds no text.
    var clipboard: String?
    private(set) var grabsStarted = 0
    /// How many times Otto pressed Command-V in the app in front.
    private(set) var pastes = 0
    /// What's on the clipboard besides its text.
    var clipboardIsFiles = false
    var clipboardHasFormatting = false
    /// Text Otto pasted once, leaving the clipboard as it was.
    private(set) var pastedOnce: [String] = []
    /// Each frame Otto asked for, in order.
    private(set) var moves: [(WindowID, CGRect)] = []
    /// Smallest size a window will take, like an app that refuses to shrink further.
    var minimumSizes: [WindowID: CGSize] = [:]
    /// Windows whose app ignores requests to move, like some games and installers.
    var stuck: Set<WindowID> = []

    init(displays: [Display] = [Desk.builtIn, Desk.studio], windows: [Window] = []) {
        self.displays = displays
        self.windows = windows
        self.frontWindowID = windows.first?.id
    }

    func frontWindow() -> Window? { windows.first { $0.id == frontWindowID } }

    func allWindows() -> [Window] { windows }

    func beginTextGrab() { grabsStarted += 1 }

    func putOnClipboard(_ text: String) {
        clipboard = text
        clipboardIsFiles = false
        clipboardHasFormatting = false
    }

    func paste() { pastes += 1 }

    func clipboardNow() -> Copy? {
        Copy(text: clipboard, frontApp: nil, isFiles: clipboardIsFiles, hasFormatting: clipboardHasFormatting)
    }

    func pasteOnce(_ text: String) { pastedOnce.append(text) }

    func window(at point: CGPoint) -> Window? { windows.first { $0.frame.contains(point) } }

    func currentFrame(of id: WindowID) -> CGRect? { frame(of: id) }

    func setFrame(_ frame: CGRect, of id: WindowID) -> CGRect? {
        guard let i = windows.firstIndex(where: { $0.id == id }) else { return nil }
        moves.append((id, frame))
        if stuck.contains(id) { return windows[i].frame }
        var landed = frame
        if let min = minimumSizes[id] {
            landed.size.width = max(landed.width, min.width)
            landed.size.height = max(landed.height, min.height)
        }
        windows[i].frame = landed
        return landed
    }

    /// Where the window is now.
    func frame(of id: WindowID) -> CGRect? { windows.first { $0.id == id }?.frame }
}

extension Window {
    static func make(_ id: WindowID, app: String = "Brave Browser", title: String = "Untitled",
                     frame: CGRect, minimized: Bool = false, fullScreen: Bool = false) -> Window {
        Window(id: id, app: App(id: "id.\(app)", name: app), title: title, frame: frame,
               isMinimized: minimized, isFullScreen: fullScreen)
    }
}

/// Keeps what Otto saves in memory, the way the real one keeps it in a file.
@MainActor
final class FakeStorage: StoragePort {
    var book = LayoutBook()
    var settings = Settings()
    var layouts: [Layout] { book.layouts }
    func loadLayouts() -> LayoutBook { book }
    func saveLayouts(_ book: LayoutBook) { self.book = book }
    func loadSettings() -> Settings { settings }
    func saveSettings(_ settings: Settings) { self.settings = settings }
}
