/// Which displays are connected, as one comparable value.
enum DisplaySet {
    static func ids(_ displays: [Display]) -> Set<String> { Set(displays.map(\.id)) }
    /// How a set is written in the saved layouts file.
    static func key(_ ids: Set<String>) -> String { ids.sorted().joined(separator: "+") }
    static func key(_ displays: [Display]) -> String { key(ids(displays)) }
}

extension Otto {
    /// Seconds a display missing after sleep gets to come back before Otto treats it as unplugged.
    public static let waitAfterWaking: Double = 20

    /// After the displays settle, bring back the layout last used with this set, if the set really changed.
    /// Changes while asleep don't count: on waking, the set is compared with the one from before sleep.
    func displaysSettled() -> Reply {
        guard !asleep else { return Reply(.nothing, "") }
        let now = DisplaySet.ids(mac.displays)
        guard now != knownDisplays else { return Reply(.nothing, "") }
        // A display can take a while to come back after waking (the Studio Display often does). Until it has had the
        // chance, a set missing it isn't a real change, so the hand arrangement from before sleep stays.
        if let wokeAt, mac.now < wokeAt + Self.waitAfterWaking, !knownDisplays.isSubset(of: now) {
            return Reply(.nothing, "Waiting for the displays to come back after sleep.")
        }
        knownDisplays = now
        guard settings.switchLayoutsAutomatically else { return Reply(.nothing, "Switching layouts automatically is off.") }
        guard let name = book.lastUsed[DisplaySet.key(now)], let layout = layouts.first(where: { $0.name == name }) else {
            return Reply(.nothing, "No layout has been used with these displays yet.")
        }
        return apply(layout)
    }

    /// Remembers the layout as the one used with the displays connected now.
    func noteUsed(_ name: String) {
        book.lastUsed[DisplaySet.key(mac.displays)] = name
    }
}
