import CoreGraphics

/// A saved arrangement: where each window was, relative to the display it was on.
public struct Layout: Equatable, Sendable, Codable {
    public var name: String
    /// The displays connected when it was saved.
    public var displays: [SavedDisplay]
    public var windows: [SavedWindow]
}

/// Every layout in its order, and which one was last used with each set of displays.
public struct LayoutBook: Equatable, Sendable, Codable {
    public var layouts: [Layout] = []
    /// Keyed by `DisplaySet.key`.
    public var lastUsed: [String: String] = [:]

    public init(layouts: [Layout] = [], lastUsed: [String: String] = [:]) {
        self.layouts = layouts
        self.lastUsed = lastUsed
    }
}

public struct SavedDisplay: Equatable, Sendable, Codable {
    public var id: String
    public var name: String
}

public struct SavedWindow: Equatable, Sendable, Codable {
    public var app: App
    public var title: String
    public var display: String
    /// Measured from the display's top-left corner, so it survives the displays being rearranged.
    public var frame: CGRect
}

enum LayoutName {
    /// Whether `otto <name>` would run a command instead of applying the layout. The command's own parser decides, so
    /// the two can't disagree.
    static func isCommand(_ name: String) -> Bool {
        if case .request(.applyLayout) = Command.parse(name.split(separator: " ").map(String.init)) { return false }
        return true
    }

    static func same(_ a: String, _ b: String) -> Bool {
        a.compare(b, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
    }
}

/// How far a window may land from where it was asked to go and still count as moved. Some apps round a window's size
/// to whole lines or characters, which isn't a refusal.
private let tolerance: CGFloat = 24

extension Otto {
    /// Where the layout with this name is, capitals and accents aside.
    private func index(ofLayout name: String) -> Int? {
        layouts.firstIndex { LayoutName.same($0.name, name) }
    }

    /// Nil if the name will do.
    private func problem(with name: String) -> Reply? {
        guard !name.isEmpty else { return Reply(.problem, "Give the layout a name.") }
        if LayoutName.isCommand(name) {
            return Reply(.problem, "A layout can't be called \"\(name)\": `otto \(name.lowercased())` is an otto command, so it couldn't apply the layout.")
        }
        return nil
    }

    func saveLayout(_ rawName: String, replace: Bool) -> Reply {
        guard mac.canMoveWindows else { return .needsAccessibility }
        let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        if let problem = problem(with: name) { return problem }
        let existing = index(ofLayout: name)
        if existing != nil, !replace {
            return Reply(.askToReplace, "There's already a layout called \(layouts[existing!].name). Replace it?")
        }

        let displays = mac.displays
        let saved = mac.allWindows().filter(\.canBeArranged).compactMap { window -> SavedWindow? in
            guard let display = mac.display(for: window.frame) else { return nil }
            return SavedWindow(app: window.app, title: window.title, display: display.id,
                               frame: window.frame.offsetBy(dx: -display.frame.minX, dy: -display.frame.minY))
        }
        let layout = Layout(name: name, displays: displays.map { SavedDisplay(id: $0.id, name: $0.name) }, windows: saved)
        if let existing {
            let oldName = layouts[existing].name
            layouts[existing] = layout
            renameInLastUsed(oldName, to: name)
        } else {
            layouts.append(layout)
        }
        noteUsed(name)
        let apps = Set(saved.map(\.app)).count
        return Reply(.done, "Saved \(name): \(count(saved.count, "window")) from \(count(apps, "app")) on \(count(displays.count, "display")).")
    }

    func applyLayout(named name: String) -> Reply {
        guard let layout = layouts.first(where: { LayoutName.same($0.name, name) }) else {
            let names = layouts.map(\.name)
            return Reply(.problem, "There's no layout called \(name)." + (names.isEmpty ? " None are saved yet." : " Layouts: \(names.joined(separator: ", "))."))
        }
        return apply(layout)
    }

    func applyLayout(number: Int) -> Reply {
        guard layouts.indices.contains(number - 1) else { return Reply(.nothing, "There's no layout \(number) yet.") }
        return apply(layouts[number - 1])
    }

    func renameLayout(_ name: String, to rawNewName: String) -> Reply {
        guard let index = index(ofLayout: name) else {
            return Reply(.problem, "There's no layout called \(name).")
        }
        let newName = rawNewName.trimmingCharacters(in: .whitespacesAndNewlines)
        if let problem = problem(with: newName) { return problem }
        if let other = self.index(ofLayout: newName), other != index {
            return Reply(.problem, "There's already a layout called \(layouts[other].name).")
        }
        let oldName = layouts[index].name
        layouts[index].name = newName
        renameInLastUsed(oldName, to: newName)
        return Reply(.done, "Renamed \(oldName) to \(newName).")
    }

    func moveLayout(_ name: String, by steps: Int) -> Reply {
        guard let index = index(ofLayout: name) else {
            return Reply(.problem, "There's no layout called \(name).")
        }
        let target = min(max(index + steps, 0), layouts.count - 1)
        let layout = layouts.remove(at: index)
        layouts.insert(layout, at: target)
        return Reply(.done, "\(layout.name) is number \(target + 1).")
    }

    func deleteLayout(_ name: String) -> Reply {
        guard let index = index(ofLayout: name) else {
            return Reply(.problem, "There's no layout called \(name).")
        }
        let removed = layouts.remove(at: index)
        book.lastUsed = book.lastUsed.filter { $0.value != removed.name }
        return Reply(.done, "Deleted \(removed.name).")
    }

    private func renameInLastUsed(_ oldName: String, to newName: String) {
        book.lastUsed = book.lastUsed.mapValues { $0 == oldName ? newName : $0 }
    }

    func listLayouts() -> Reply {
        guard !layouts.isEmpty else { return Reply(.nothing, "No layouts yet. Arrange your windows, then `otto save <name>`.") }
        return Reply(.done, layouts.enumerated().map { "\($0.offset + 1)  \($0.element.name)" }.joined(separator: "\n"))
    }

    func apply(_ layout: Layout) -> Reply {
        guard mac.canMoveWindows else { return .needsAccessibility }
        noteUsed(layout.name)
        let displays = Dictionary(mac.displays.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var refused: [String] = []
        var missingDisplays: [String: Int] = [:]
        var moved = 0

        // Minimized and full screen windows still claim their own spots, so another window of the app can't take them,
        // but they don't move.
        for (entry, window) in match(layout.windows, mac.allWindows()) where window.canBeArranged {
            guard let display = displays[entry.display] else {
                let name = layout.displays.first { $0.id == entry.display }?.name ?? "A display"
                missingDisplays[name, default: 0] += 1
                continue
            }
            let target = entry.frame.offsetBy(dx: display.frame.minX, dy: display.frame.minY)
            if window.frame == target { continue }
            let landed = mac.setFrame(target, of: window.id)
            if let landed, landed.isNear(target, within: tolerance) {
                moved += 1
            } else if !refused.contains(window.app.name) {
                refused.append(window.app.name)
            }
        }

        var text = "Applied \(layout.name): moved \(count(moved, "window"))."
        for (name, skipped) in missingDisplays.sorted(by: { $0.key < $1.key }) {
            text += " Skipped \(count(skipped, "window")) because the \(name) isn't connected."
        }
        if !refused.isEmpty {
            text += " Wouldn't move or resize: \(refused.joined(separator: ", "))."
            return Reply(.problem, text)
        }
        return Reply(.done, text)
    }

    /// Pairs saved spots with open windows: by app, then by title, then front to back.
    private func match(_ saved: [SavedWindow], _ open: [Window]) -> [(SavedWindow, Window)] {
        var pairs: [(SavedWindow, Window)] = []
        var free = open
        var unmatched: [SavedWindow] = []
        for entry in saved {
            if let i = free.firstIndex(where: { $0.app.id == entry.app.id && $0.title == entry.title }) {
                pairs.append((entry, free.remove(at: i)))
            } else {
                unmatched.append(entry)
            }
        }
        for entry in unmatched {
            if let i = free.firstIndex(where: { $0.app.id == entry.app.id }) {
                pairs.append((entry, free.remove(at: i)))
            }
        }
        return pairs
    }
}

extension Window {
    /// Minimized windows and windows in macOS full screen are left alone.
    var canBeArranged: Bool { !isMinimized && !isFullScreen }
}

func count(_ n: Int, _ noun: String) -> String { n == 1 ? "1 \(noun)" : "\(n) \(noun)s" }
