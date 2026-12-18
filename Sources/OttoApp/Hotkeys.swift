import Carbon.HIToolbox

/// Global shortcuts, all Control + Option, through the system's hot key service. It needs no permission.
@MainActor
final class Hotkeys {
    enum Key: UInt32 {
        case leftArrow = 0x7B, rightArrow = 0x7C, downArrow = 0x7D, upArrow = 0x7E
        case g = 0x05, v = 0x09, p = 0x23, one = 0x12, two = 0x13, three = 0x14

        var name: String {
            switch self {
            case .leftArrow: "⌃⌥←"
            case .rightArrow: "⌃⌥→"
            case .downArrow: "⌃⌥↓"
            case .upArrow: "⌃⌥↑"
            case .g: "⌃⌥G"
            case .v: "⌃⌥V"
            case .p: "⌃⌥P"
            case .one: "⌃⌥1"
            case .two: "⌃⌥2"
            case .three: "⌃⌥3"
            }
        }
    }

    private static var current: Hotkeys?
    private var actions: [UInt32: () -> Void] = [:]
    private var refs: [EventHotKeyRef] = []
    private var handler: EventHandlerRef?
    /// Shortcuts another app already holds.
    private(set) var failed: [String] = []

    func register(_ key: Key, action: @escaping () -> Void) {
        installHandlerOnce()
        let id = UInt32(actions.count + 1)
        var ref: EventHotKeyRef?
        let status = RegisterEventHotKey(key.rawValue, UInt32(controlKey | optionKey),
                                         EventHotKeyID(signature: 0x4F54_544F /* OTTO */, id: id),
                                         GetEventDispatcherTarget(), 0, &ref)
        guard status == noErr, let ref else {
            failed.append(key.name)
            return
        }
        refs.append(ref)
        actions[id] = action
    }

    private func installHandlerOnce() {
        guard handler == nil else { return }
        Hotkeys.current = self
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetEventDispatcherTarget(), { _, event, _ in
            var hotKey = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                              nil, MemoryLayout<EventHotKeyID>.size, nil, &hotKey)
            let id = hotKey.id
            MainActor.assumeIsolated { Hotkeys.current?.actions[id]?() }
            return noErr
        }, 1, &spec, nil, &handler)
    }
}
