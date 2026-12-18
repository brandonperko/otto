import AppKit
import ApplicationServices
import OttoCore

/// The real Mac: reads displays from AppKit and reads and moves windows through Accessibility.
@MainActor
final class AXMac: MacPort {
    /// Windows Otto has seen, so the same window keeps the same id between requests.
    private var known: [(id: WindowID, element: AXUIElement)] = []
    private var nextID: WindowID = 1

    var canMoveWindows: Bool { AXIsProcessTrusted() }
    var canReadScreen: Bool { Permissions.screenRecording }
    var now: Double { ProcessInfo.processInfo.systemUptime }
    /// Set by the app: shows the box to drag.
    var startTextGrab: (() -> Void)?

    func beginTextGrab() { startTextGrab?() }

    func paste() {
        // Command-V and nothing else, even while Control and Option are still held from a shortcut.
        let source = CGEventSource(stateID: .privateState)
        for down in [true, false] {
            let event = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: down)
            event?.flags = .maskCommand
            event?.post(tap: .cghidEventTap)
        }
    }

    func clipboardNow() -> Copy? { ClipboardWatcher.current(withText: true) }

    func pasteOnce(_ text: String) {
        let board = NSPasteboard.general
        // Keep everything that's on the clipboard, every kind of content, to put back after the paste.
        let saved = (board.pasteboardItems ?? []).map { item in
            let copy = NSPasteboardItem()
            for type in item.types { if let data = item.data(forType: type) { copy.setData(data, forType: type) } }
            return copy
        }
        let plain = NSPasteboardItem()
        plain.setString(text, forType: .string)
        // Marked temporary, so clipboard history (Otto's or any other) skips it.
        plain.setString("", forType: .transient)
        let ours = OwnClipboard.write([plain])
        paste()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            // Unless something new was copied meanwhile.
            guard board.changeCount == ours else { return }
            OwnClipboard.write(saved)
        }
    }

    func putOnClipboard(_ text: String) {
        OwnClipboard.write([text as NSString])
    }

    init() {
        // An app that has stopped answering must not hold Otto up for long.
        AXUIElementSetMessagingTimeout(AXUIElementCreateSystemWide(), 1.0)
    }

    var displays: [Display] {
        NSScreen.screens.map { screen in
            Display(id: screen.uuid, name: screen.localizedName,
                    frame: Flip.toTopLeft(screen.frame), usable: Flip.toTopLeft(screen.visibleFrame))
        }
    }

    func frontWindow() -> Window? {
        guard let app = NSWorkspace.shared.frontmostApplication else { return nil }
        let axApp = AXUIElementCreateApplication(app.processIdentifier)
        guard let element = axApp.element(kAXFocusedWindowAttribute) ?? axApp.element(kAXMainWindowAttribute) else {
            return nil
        }
        return window(element, app: app)
    }

    func allWindows() -> [Window] {
        NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular && !$0.isTerminated }
            .flatMap { app -> [Window] in
                let axApp = AXUIElementCreateApplication(app.processIdentifier)
                return axApp.elements(kAXWindowsAttribute).compactMap { element in
                    // Dialogs, palettes and sheets aren't part of a layout.
                    guard element.string(kAXSubroleAttribute) == kAXStandardWindowSubrole else { return nil }
                    return window(element, app: app)
                }
            }
    }

    func window(at point: CGPoint) -> Window? {
        var hit: AXUIElement?
        guard AXUIElementCopyElementAtPosition(AXUIElementCreateSystemWide(), Float(point.x), Float(point.y), &hit) == .success,
              let hit else { return nil }
        let element = hit.string(kAXRoleAttribute) == kAXWindowRole ? hit : hit.element(kAXWindowAttribute)
        var pid: pid_t = 0
        guard let element, AXUIElementGetPid(element, &pid) == .success, pid != getpid(),
              let app = NSRunningApplication(processIdentifier: pid), app.activationPolicy == .regular,
              element.string(kAXSubroleAttribute) == kAXStandardWindowSubrole else { return nil }
        return window(element, app: app)
    }

    func currentFrame(of id: WindowID) -> CGRect? {
        guard let element = known.first(where: { $0.id == id })?.element,
              let origin = element.point(kAXPositionAttribute), let size = element.size(kAXSizeAttribute) else { return nil }
        return CGRect(origin: origin, size: size)
    }

    func setFrame(_ frame: CGRect, of id: WindowID) -> CGRect? {
        guard let element = known.first(where: { $0.id == id })?.element else { return nil }
        var pid: pid_t = 0
        AXUIElementGetPid(element, &pid)
        let axApp = AXUIElementCreateApplication(pid)
        // Apps with this on animate each change and can end up in the wrong place; turn it off while moving.
        let enhanced = axApp.bool("AXEnhancedUserInterface") == true
        if enhanced { axApp.set("AXEnhancedUserInterface", kCFBooleanFalse) }
        defer { if enhanced { axApp.set("AXEnhancedUserInterface", kCFBooleanTrue) } }

        // Size first, while the window is still where it was: an app won't resize a window that hangs off the screen,
        // which it would after moving first. Then position, then size again in case the old display held it back.
        _ = element.set(kAXSizeAttribute, frame.size)
        let moved = element.set(kAXPositionAttribute, frame.origin)
        _ = element.set(kAXSizeAttribute, frame.size)
        guard let origin = element.point(kAXPositionAttribute), let size = element.size(kAXSizeAttribute) else {
            return moved ? frame : nil
        }
        return CGRect(origin: origin, size: size)
    }

    private func window(_ element: AXUIElement, app: NSRunningApplication) -> Window? {
        guard let origin = element.point(kAXPositionAttribute), let size = element.size(kAXSizeAttribute) else {
            return nil
        }
        let name = app.localizedName ?? "An app"
        return Window(id: id(for: element), app: App(id: app.bundleIdentifier ?? name, name: name),
                      title: element.string(kAXTitleAttribute) ?? "", frame: CGRect(origin: origin, size: size),
                      isMinimized: element.bool(kAXMinimizedAttribute) == true,
                      isFullScreen: element.bool("AXFullScreen") == true)
    }

    private func id(for element: AXUIElement) -> WindowID {
        if let match = known.first(where: { CFEqual($0.element, element) }) { return match.id }
        if known.count > 400 { known.removeAll { $0.element.point(kAXPositionAttribute) == nil } }
        defer { nextID += 1 }
        known.append((nextID, element))
        return nextID
    }
}

/// AppKit puts (0, 0) at the bottom-left of the main display with y growing up; Accessibility puts it at the
/// top-left with y growing down. The core uses Accessibility's.
enum Flip {
    @MainActor static var mainHeight: CGFloat {
        NSScreen.screens.first { $0.frame.origin == .zero }?.frame.height ?? NSScreen.screens.first?.frame.height ?? 0
    }

    @MainActor static func toTopLeft(_ rect: CGRect) -> CGRect {
        CGRect(x: rect.minX, y: mainHeight - rect.maxY, width: rect.width, height: rect.height)
    }

    /// The same flip works both ways.
    @MainActor static func toAppKit(_ rect: CGRect) -> CGRect { toTopLeft(rect) }

    @MainActor static func pointToTopLeft(_ point: CGPoint) -> CGPoint { CGPoint(x: point.x, y: mainHeight - point.y) }
}

extension NSScreen {
    var displayID: CGDirectDisplayID {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
    }

    var uuid: String {
        guard let uuid = CGDisplayCreateUUIDFromDisplayID(displayID)?.takeRetainedValue() else { return "\(displayID)" }
        return CFUUIDCreateString(nil, uuid) as String
    }
}

extension AXUIElement {
    private func raw(_ attribute: String) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(self, attribute as CFString, &value) == .success else { return nil }
        return value
    }

    func element(_ attribute: String) -> AXUIElement? {
        guard let value = raw(attribute), CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }

    func elements(_ attribute: String) -> [AXUIElement] {
        guard let array = raw(attribute) as? [AnyObject] else { return [] }
        return array.compactMap { CFGetTypeID($0) == AXUIElementGetTypeID() ? ($0 as! AXUIElement) : nil }
    }

    func string(_ attribute: String) -> String? { raw(attribute) as? String }

    func bool(_ attribute: String) -> Bool? { (raw(attribute) as? NSNumber)?.boolValue }

    func point(_ attribute: String) -> CGPoint? {
        guard let value = raw(attribute), CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
        var point = CGPoint.zero
        return AXValueGetValue(value as! AXValue, .cgPoint, &point) ? point : nil
    }

    func size(_ attribute: String) -> CGSize? {
        guard let value = raw(attribute), CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
        var size = CGSize.zero
        return AXValueGetValue(value as! AXValue, .cgSize, &size) ? size : nil
    }

    @discardableResult
    func set(_ attribute: String, _ value: CFTypeRef) -> Bool {
        AXUIElementSetAttributeValue(self, attribute as CFString, value) == .success
    }

    @discardableResult
    func set(_ attribute: String, _ point: CGPoint) -> Bool {
        var point = point
        guard let value = AXValueCreate(.cgPoint, &point) else { return false }
        return set(attribute, value)
    }

    @discardableResult
    func set(_ attribute: String, _ size: CGSize) -> Bool {
        var size = size
        guard let value = AXValueCreate(.cgSize, &size) else { return false }
        return set(attribute, value)
    }
}
