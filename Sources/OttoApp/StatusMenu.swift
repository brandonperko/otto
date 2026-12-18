import AppKit
import OttoCore

/// The menu bar icon and its menu.
@MainActor
final class StatusMenu: NSObject, NSMenuDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let menu = NSMenu()
    private unowned let controller: AppController

    init(controller: AppController) {
        self.controller = controller
        super.init()
        item.button?.image = Self.mark()
        menu.delegate = self
        menu.autoenablesItems = false
        item.menu = menu
        refresh()
    }

    /// Otto's mark: the rounded-square O from the app icon, on its own because the full "OttO" is unreadable at
    /// menu bar size. A template image,
    /// so macOS tints it for light and dark menu bars. Whole-point edges keep it crisp at 1x and 2x.
    private static func mark() -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            let shape = NSBezierPath(roundedRect: NSRect(x: 2, y: 2, width: 14, height: 14), xRadius: 2.6, yRadius: 2.6)
            shape.append(NSBezierPath(ovalIn: NSRect(x: 4.8, y: 4.8, width: 8.4, height: 8.4)))
            shape.windingRule = .evenOdd
            NSColor.black.setFill()
            shape.fill()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Otto"
        return image
    }

    func refresh() {
        item.button?.appearsDisabled = !Permissions.accessibility
        rebuild()
    }

    func menuNeedsUpdate(_ menu: NSMenu) { rebuild() }

    private func rebuild() {
        menu.removeAllItems()
        if !Permissions.accessibility {
            menu.addItem(line("Otto needs Accessibility…", action: #selector(openAccessibility)))
            menu.addItem(.separator())
        }
        for (index, name) in controller.layoutNames.enumerated() {
            let item = line(name, action: #selector(applyLayout(_:)), key: index < 3 ? "\(index + 1)" : "")
            item.keyEquivalentModifierMask = [.control, .option]
            item.representedObject = name
            menu.addItem(item)
        }
        menu.addItem(line("Save layout…", action: #selector(saveLayout)))
        let names = controller.layoutNames
        if !names.isEmpty {
            let manage = NSMenuItem(title: "Manage layouts", action: nil, keyEquivalent: "")
            let submenu = NSMenu()
            for (index, name) in names.enumerated() {
                let entry = NSMenuItem(title: name, action: nil, keyEquivalent: "")
                let actions = NSMenu()
                actions.autoenablesItems = false
                actions.addItem(line("Rename…", action: #selector(renameLayout(_:)), object: name))
                let up = line("Move Up", action: #selector(moveLayoutUp(_:)), object: name)
                up.isEnabled = index > 0
                actions.addItem(up)
                let down = line("Move Down", action: #selector(moveLayoutDown(_:)), object: name)
                down.isEnabled = index < names.count - 1
                actions.addItem(down)
                actions.addItem(.separator())
                actions.addItem(line("Delete…", action: #selector(deleteLayout(_:)), object: name))
                entry.submenu = actions
                submenu.addItem(entry)
            }
            manage.submenu = submenu
            menu.addItem(manage)
        }
        let switching = line("Switch layouts automatically", action: #selector(toggleSwitching))
        switching.state = controller.switchesLayoutsAutomatically ? .on : .off
        menu.addItem(switching)
        menu.addItem(.separator())
        let grab = line("Grab text", action: #selector(grabText), key: "g")
        grab.keyEquivalentModifierMask = [.control, .option]
        menu.addItem(grab)
        let history = line("Clipboard history", action: #selector(openHistory), key: "v")
        history.keyEquivalentModifierMask = [.control, .option]
        menu.addItem(history)
        menu.addItem(line("Clear history", action: #selector(clearHistory)))
        let plain = line("Plain text", action: #selector(togglePlainText))
        plain.state = controller.pastesPlainText ? .on : .off
        menu.addItem(plain)
        let login = line("Start at login", action: #selector(toggleStartAtLogin))
        login.state = LoginItem.isOn ? .on : (LoginItem.needsApproval ? .mixed : .off)
        menu.addItem(login)
        menu.addItem(.separator())
        menu.addItem(line("Quit Otto", action: #selector(quit), key: "q"))
    }

    private func line(_ title: String, action: Selector, key: String = "", object: Any? = nil) -> NSMenuItem {
        let line = NSMenuItem(title: title, action: action, keyEquivalent: key)
        line.target = self
        line.representedObject = object
        return line
    }

    @objc private func openAccessibility() { controller.askForAccessibility() }
    @objc private func applyLayout(_ sender: NSMenuItem) {
        guard let name = sender.representedObject as? String else { return }
        controller.fromShortcut(.applyLayout(name))
    }
    @objc private func saveLayout() { controller.saveLayoutFromMenu() }
    @objc private func grabText() { controller.fromShortcut(.grab) }
    @objc private func openHistory() { controller.openClipboardHistory() }
    @objc private func clearHistory() { controller.clearClipboardHistory() }
    @objc private func togglePlainText() { controller.setPlainText(!controller.pastesPlainText) }
    @objc private func toggleStartAtLogin() { controller.setStartAtLogin(!LoginItem.isOn) }
    @objc private func renameLayout(_ sender: NSMenuItem) { (sender.representedObject as? String).map(controller.renameLayout) }
    @objc private func moveLayoutUp(_ sender: NSMenuItem) { (sender.representedObject as? String).map { controller.moveLayout($0, by: -1) } }
    @objc private func moveLayoutDown(_ sender: NSMenuItem) { (sender.representedObject as? String).map { controller.moveLayout($0, by: 1) } }
    @objc private func deleteLayout(_ sender: NSMenuItem) { (sender.representedObject as? String).map(controller.deleteLayout) }
    @objc private func toggleSwitching() { controller.setSwitchLayoutsAutomatically(!controller.switchesLayoutsAutomatically) }
    @objc private func quit() { NSApp.terminate(nil) }
}
