/// The core. Every request from every way in comes here, and every rule lives behind it.
@MainActor
public final class Otto {
    let mac: MacPort
    let storage: StoragePort
    var book: LayoutBook {
        didSet { storage.saveLayouts(book) }
    }
    var settings: Settings {
        didSet { storage.saveSettings(settings) }
    }
    var layouts: [Layout] {
        get { book.layouts }
        set { book.layouts = newValue }
    }
    /// The set of displays Otto last saw settle; a change from it is what switches layouts.
    var knownDisplays: Set<String>
    var asleep = false
    /// When the Mac last woke, so displays that were there before sleep get a while to come back.
    var wokeAt: Double?
    /// Where each snapped window landed and where it was before its first snap.
    var snaps: [WindowID: SnapRecord] = [:]
    /// The window snapped last, so the steps start over once another window has been in front.
    var lastSnapped: WindowID?
    /// Recent text copies, newest first. In memory only: never saved, never logged.
    public internal(set) var clips: [String] = []
    /// The window being dragged, from pointer down to pointer up.
    var drag: DragState?

    public init(mac: MacPort, storage: StoragePort) {
        self.mac = mac
        self.storage = storage
        self.book = storage.loadLayouts()
        self.settings = storage.loadSettings()
        self.knownDisplays = DisplaySet.ids(mac.displays)
    }

    public var switchesLayoutsAutomatically: Bool { settings.switchLayoutsAutomatically }
    public var pastesPlainText: Bool { settings.plainText }

    /// In their order: the first three are Control + Option + 1, 2 and 3.
    public var layoutNames: [String] { layouts.map(\.name) }

    @discardableResult
    public func handle(_ request: Request) -> Reply {
        switch request {
        case .status: return Reply(.done, "Otto is running.")
        case .snap(let direction): return snap(direction)
        case .saveLayout(let name, let replace): return saveLayout(name, replace: replace)
        case .applyLayout(let name): return applyLayout(named: name)
        case .applyLayoutNumber(let number): return applyLayout(number: number)
        case .listLayouts: return listLayouts()
        case .renameLayout(let name, let newName): return renameLayout(name, to: newName)
        case .moveLayout(let name, let steps): return moveLayout(name, by: steps)
        case .deleteLayout(let name): return deleteLayout(name)
        case .setSwitchLayoutsAutomatically(let on):
            settings.switchLayoutsAutomatically = on
            return Reply(.done, on ? "Otto will switch layouts when the displays change." : "Otto won't switch layouts by itself.")
        case .grab: return startGrab()
        case .listClips: return listClips()
        case .copyClip(let number): return copyClip(number)
        case .pasteClip(let number): return pasteClip(number)
        case .clearClips: return clearClips()
        case .setPlainText(let on): return setPlainText(on)
        case .pastePlain: return pastePlain()
        case .printPlain: return printPlain()
        case .displaysSettled: return displaysSettled()
        case .goingToSleep:
            asleep = true
            return Reply(.nothing, "")
        case .wokeUp:
            asleep = false
            wokeAt = mac.now
            return Reply(.nothing, "")
        }
    }
}
