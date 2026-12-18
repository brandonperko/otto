import CoreGraphics

/// A display as Otto sees it. Frames are in the global top-left coordinates Accessibility uses:
/// the built-in display's top-left corner is (0, 0) and y grows downward.
public struct Display: Equatable, Hashable, Sendable, Codable {
    /// Stable across restarts and replugging (the display's UUID).
    public var id: String
    public var name: String
    public var frame: CGRect
    /// The frame less the menu bar and the Dock.
    public var usable: CGRect

    public init(id: String, name: String, frame: CGRect, usable: CGRect) {
        self.id = id
        self.name = name
        self.frame = frame
        self.usable = usable
    }
}

public typealias WindowID = Int

public struct App: Equatable, Hashable, Sendable, Codable {
    /// The bundle identifier, or the name for an app without one.
    public var id: String
    public var name: String

    public init(id: String, name: String) {
        self.id = id
        self.name = name
    }
}

public struct Window: Equatable, Sendable {
    public var id: WindowID
    public var app: App
    public var title: String
    public var frame: CGRect
    public var isMinimized: Bool
    /// In macOS full screen mode, not just filling the screen.
    public var isFullScreen: Bool

    public init(id: WindowID, app: App, title: String, frame: CGRect, isMinimized: Bool = false, isFullScreen: Bool = false) {
        self.id = id
        self.app = app
        self.title = title
        self.frame = frame
        self.isMinimized = isMinimized
        self.isFullScreen = isFullScreen
    }
}

/// What the core needs from the Mac. The real one reads and moves windows through Accessibility;
/// the tests use a pretend one.
@MainActor
public protocol MacPort: AnyObject {
    var displays: [Display] { get }
    /// False while Accessibility is off for Otto.
    var canMoveWindows: Bool { get }
    func frontWindow() -> Window?
    /// Every window of every open app, each app's windows front to back.
    func allWindows() -> [Window]
    /// The window under the pointer, if any.
    func window(at point: CGPoint) -> Window?
    /// Where a window is right now.
    func currentFrame(of window: WindowID) -> CGRect?
    /// Screen Recording is on, so a grab can read what's on screen.
    var canReadScreen: Bool { get }
    /// Seconds on a clock that only moves forward, for waits like the one after waking.
    var now: Double { get }
    /// Lets Brandon drag a box; whatever macOS reads in it comes back through `Otto.grabbed`.
    func beginTextGrab()
    /// Replaces what's on the clipboard with this text.
    func putOnClipboard(_ text: String)
    /// Presses Command-V in the app in front.
    func paste()
    /// What's on the clipboard now, read only when Brandon asks for it.
    func clipboardNow() -> Copy?
    /// Pastes this text into the app in front, then puts back what was on the clipboard.
    func pasteOnce(_ text: String)
    /// Asks the window to take this frame and returns where it actually landed, or nil if it refused.
    func setFrame(_ frame: CGRect, of window: WindowID) -> CGRect?
}

/// Where Otto keeps what must survive a restart. The real one is two files in Otto's own support folder.
@MainActor
public protocol StoragePort: AnyObject {
    func loadLayouts() -> LayoutBook
    func saveLayouts(_ book: LayoutBook)
    func loadSettings() -> Settings
    func saveSettings(_ settings: Settings)
}

/// The switches in the menu, as they were left.
public struct Settings: Equatable, Sendable, Codable {
    /// Starts on.
    public var switchLayoutsAutomatically = true
    /// Starts off.
    public var plainText = false

    public init() {}

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        switchLayoutsAutomatically = try values.decodeIfPresent(Bool.self, forKey: .switchLayoutsAutomatically) ?? true
        plainText = try values.decodeIfPresent(Bool.self, forKey: .plainText) ?? false
    }
}

extension MacPort {
    /// The display holding most of the frame, or the nearest one if it is on none.
    func display(for frame: CGRect) -> Display? {
        let overlaps = displays.map { ($0, $0.frame.intersection(frame)) }
            .filter { !$0.1.isNull }
            .map { ($0.0, $0.1.width * $0.1.height) }
        if let best = overlaps.max(by: { $0.1 < $1.1 }), best.1 > 0 { return best.0 }
        let center = CGPoint(x: frame.midX, y: frame.midY)
        return displays.min { distance($0.frame, center) < distance($1.frame, center) }
    }
}

private func distance(_ rect: CGRect, _ point: CGPoint) -> CGFloat {
    let dx = max(rect.minX - point.x, 0, point.x - rect.maxX)
    let dy = max(rect.minY - point.y, 0, point.y - rect.maxY)
    return (dx * dx + dy * dy).squareRoot()
}
