import AppKit
import OttoCore

/// Wires the Mac layer, the core and the ways in together.
@MainActor
final class AppController: NSObject, NSApplicationDelegate {
    private let mac = AXMac()
    private lazy var otto = Otto(mac: mac, storage: FileStorage())
    private let sign = Sign()
    private let hotkeys = Hotkeys()
    private let server = CommandServer()
    private var menu: StatusMenu!
    private var accessibilityWatch: Timer?
    private var settleTimer: Timer?
    private var wakeTimer: Timer?
    private var dragWatcher: DragWatcher?
    private lazy var grabber = TextGrabber { [unowned self] outcome in self.grabFinished(outcome) }
    private lazy var picker = ClipPicker(otto: otto) { [unowned self] text in
        // Found by its text: a copy made while the list was open renumbers the history.
        guard let index = self.otto.clips.firstIndex(of: text) else { return }
        self.fromShortcut(.pasteClip(index + 1))
    }
    private var clipboardWatcher: ClipboardWatcher?

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard server.start(handler: { [unowned self] request in self.fromTerminal(request) }) else {
            // Another Otto already owns the command port.
            NSApp.terminate(nil)
            return
        }
        menu = StatusMenu(controller: self)
        _ = otto  // notes which displays are connected now
        mac.startTextGrab = { [unowned self] in self.grabber.begin() }
        registerShortcuts()
        watchDisplaysAndSleep()
        dragWatcher = DragWatcher(otto: otto) { [weak self] reply in
            if reply.kind == .problem { self?.sign.show(reply.text, seconds: 4) }
        }
        dragWatcher?.start()
        clipboardWatcher = ClipboardWatcher(otto: otto) { [unowned self] problem, then in
            self.explainClipboard(problem, then: then)
        }
        clipboardWatcher?.start()
        if !Permissions.accessibility {
            watchForAccessibility()
            askForAccessibility()
        }
    }

    // MARK: Ways in

    private func registerShortcuts() {
        hotkeys.register(.leftArrow) { [unowned self] in self.fromShortcut(.snap(.left)) }
        hotkeys.register(.rightArrow) { [unowned self] in self.fromShortcut(.snap(.right)) }
        hotkeys.register(.upArrow) { [unowned self] in self.fromShortcut(.snap(.up)) }
        hotkeys.register(.downArrow) { [unowned self] in self.fromShortcut(.snap(.down)) }
        hotkeys.register(.g) { [unowned self] in self.fromShortcut(.grab) }
        hotkeys.register(.v) { [unowned self] in self.openClipboardHistory() }
        hotkeys.register(.p) { [unowned self] in self.fromShortcut(.pastePlain) }
        hotkeys.register(.one) { [unowned self] in self.fromShortcut(.applyLayoutNumber(1)) }
        hotkeys.register(.two) { [unowned self] in self.fromShortcut(.applyLayoutNumber(2)) }
        hotkeys.register(.three) { [unowned self] in self.fromShortcut(.applyLayoutNumber(3)) }
        if !hotkeys.failed.isEmpty {
            sign.show("Some shortcuts are taken by another app: " + hotkeys.failed.joined(separator: ", "))
        }
    }

    /// A shortcut or menu line: anything short of plain success shows on screen.
    func fromShortcut(_ request: Request) {
        let reply = otto.handle(request)
        switch reply.kind {
        case .done: break
        case .nothing, .problem, .askToReplace: sign.show(reply.text, seconds: reply.kind == .problem ? 4 : 1.6)
        case .needsAccessibility: askForAccessibility()
        case .needsScreenRecording: askForScreenRecording()
        }
    }

    func openClipboardHistory() {
        if picker.isOpen { return picker.close() }
        guard !otto.clips.isEmpty else { return sign.show("No copies yet.", seconds: 1.6) }
        picker.open()
    }

    var pastesPlainText: Bool { otto.pastesPlainText }

    func setPlainText(_ on: Bool) {
        sign.show(otto.handle(.setPlainText(on)).text, seconds: 2)
    }

    func setStartAtLogin(_ on: Bool) {
        sign.show(LoginItem.set(on), seconds: 3)
    }

    func clearClipboardHistory() {
        sign.show(otto.handle(.clearClips).text, seconds: 1.6)
    }

    private func explainClipboard(_ problem: ClipboardWatcher.Problem, then: @escaping () -> Void) {
        let alert = NSAlert()
        alert.messageText = "Otto keeps your clipboard history"
        switch problem {
        case .aboutToAsk:
            alert.informativeText = "To list your recent copies, Otto reads each text you copy and keeps the last 100 in memory only, never on disk. macOS is about to ask whether Otto may paste from other apps: choose Allow. Copies marked private, and anything copied in Proton Pass or Proton Authenticator, are skipped."
            alert.addButton(withTitle: "Continue")
        case .asksEveryTime:
            alert.informativeText = "macOS is set to ask every time Otto reads a copy, so Otto has paused clipboard history and the Plain text switch rather than ask you over and over. To turn them back on, allow Otto in System Settings → Privacy & Security → Paste from Other Apps."
            alert.addButton(withTitle: "Open Settings")
            alert.addButton(withTitle: "Not Now")
        case .denied:
            alert.informativeText = "macOS doesn't let Otto read copies, so clipboard history and the Plain text switch are off. To turn them on, allow Otto in System Settings → Privacy & Security → Paste from Other Apps."
            alert.addButton(withTitle: "Open Settings")
            alert.addButton(withTitle: "Not Now")
        }
        let answer = showInFront(alert)
        if problem != .aboutToAsk, answer == .alertFirstButtonReturn { Permissions.openPasteSettings() }
        then()
    }

    private func grabFinished(_ outcome: TextGrabber.Outcome) {
        switch outcome {
        case .backedOut: break
        case .couldNotRead: askForScreenRecording()
        case .read(let pieces): sign.show(otto.grabbed(pieces).text, seconds: 1.6)
        }
    }

    var layoutNames: [String] { otto.layoutNames }

    /// "Save layout…" in the menu.
    func saveLayoutFromMenu() {
        let previous = NSWorkspace.shared.frontmostApplication
        defer { previous?.activate() }
        let field = NSTextField(frame: CGRect(x: 0, y: 0, width: 260, height: 24))
        field.placeholderString = "Desk"
        let alert = NSAlert()
        alert.messageText = "Save layout"
        alert.informativeText = "Otto saves where every open window is, on both displays. What should it be called?"
        alert.accessoryView = field
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        alert.window.initialFirstResponder = field
        NSApp.activate()
        guard alert.runModal() == .alertFirstButtonReturn else { return }

        var reply = otto.handle(.saveLayout(field.stringValue, replace: false))
        if reply.kind == .askToReplace {
            let confirm = NSAlert()
            confirm.messageText = reply.text
            confirm.informativeText = "The windows' places now take the old ones' place."
            confirm.addButton(withTitle: "Replace")
            confirm.addButton(withTitle: "Cancel")
            guard confirm.runModal() == .alertFirstButtonReturn else { return }
            reply = otto.handle(.saveLayout(field.stringValue, replace: true))
        }
        switch reply.kind {
        case .needsAccessibility: askForAccessibility()
        case .problem:
            let problem = NSAlert()
            problem.messageText = reply.text
            problem.runModal()
        default: sign.show(reply.text, seconds: 2.5)
        }
        menu.refresh()
    }

    /// The `otto` command: the reply is printed there.
    private func fromTerminal(_ request: Request) -> Reply {
        var reply = otto.handle(request)
        switch request {
        case .status:
            reply.text += "\nAccessibility: " + Permissions.accessibilityDescription
            reply.text += "\nScreen Recording: " + Permissions.screenRecordingDescription
            reply.text += "\nReading copies: " + ClipboardWatcher.accessDescription
            reply.text += "\nStart at login: " + (LoginItem.isOn ? "on" : LoginItem.needsApproval ? "waiting for you to allow it in Login Items" : "off")
        default: break
        }
        if reply.kind == .needsAccessibility {
            reply.text += "\nOpening that page in System Settings now."
            Permissions.openAccessibilitySettings()
            watchForAccessibility()
        }
        if reply.kind == .needsScreenRecording {
            reply.text += "\nOpening that page in System Settings now."
            Permissions.openScreenRecordingSettings()
        }
        return reply
    }

    // MARK: Displays and sleep

    private func watchDisplaysAndSleep() {
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil,
                                               queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.displaysChanged(settleAfter: 2) }
        }
        let workspace = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.willSleepNotification, NSWorkspace.screensDidSleepNotification] {
            workspace.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.settleTimer?.invalidate()
                    self?.wakeTimer?.invalidate()
                    self?.otto.handle(.goingToSleep)
                }
            }
        }
        for name in [NSWorkspace.didWakeNotification, NSWorkspace.screensDidWakeNotification] {
            workspace.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.otto.handle(.wokeUp)
                    self.displaysChanged(settleAfter: 3)
                    // A display still missing then gets a while to come back; this last look decides.
                    self.wakeTimer?.invalidate()
                    self.wakeTimer = Timer.scheduledTimer(withTimeInterval: Otto.waitAfterWaking + 1, repeats: false) { [weak self] _ in
                        MainActor.assumeIsolated { self?.displaysChanged(settleAfter: 0) }
                    }
                }
            }
        }
    }

    /// Waits until the displays have stopped changing, then lets the core decide whether to switch layouts.
    private func displaysChanged(settleAfter seconds: Double) {
        settleTimer?.invalidate()
        settleTimer = Timer.scheduledTimer(withTimeInterval: seconds, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                let reply = self.otto.handle(.displaysSettled)
                if reply.kind == .problem { self.sign.show(reply.text, seconds: 4) }
                self.menu.refresh()
            }
        }
    }

    // MARK: Managing layouts

    var switchesLayoutsAutomatically: Bool { otto.switchesLayoutsAutomatically }

    func setSwitchLayoutsAutomatically(_ on: Bool) { otto.handle(.setSwitchLayoutsAutomatically(on)) }

    func moveLayout(_ name: String, by steps: Int) { otto.handle(.moveLayout(name, by: steps)) }

    func renameLayout(_ name: String) {
        let previous = NSWorkspace.shared.frontmostApplication
        defer { previous?.activate() }
        let field = NSTextField(frame: CGRect(x: 0, y: 0, width: 260, height: 24))
        field.stringValue = name
        let alert = NSAlert()
        alert.messageText = "Rename \(name)"
        alert.accessoryView = field
        alert.addButton(withTitle: "Rename")
        alert.addButton(withTitle: "Cancel")
        alert.window.initialFirstResponder = field
        NSApp.activate()
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        let reply = otto.handle(.renameLayout(name, to: field.stringValue))
        if reply.kind == .problem {
            let problem = NSAlert()
            problem.messageText = reply.text
            problem.runModal()
        }
    }

    func deleteLayout(_ name: String) {
        let alert = NSAlert()
        alert.messageText = "Delete \(name)?"
        alert.informativeText = "Its windows stay where they are. The layout itself can't be brought back."
        alert.addButton(withTitle: "Delete")
        alert.addButton(withTitle: "Cancel")
        alert.buttons.first?.hasDestructiveAction = true
        guard showInFront(alert) == .alertFirstButtonReturn else { return }
        otto.handle(.deleteLayout(name))
    }

    // MARK: Accessibility

    func askForAccessibility() {
        let alert = NSAlert()
        alert.messageText = "Otto needs Accessibility"
        alert.informativeText = "Otto moves windows and pastes for you through Accessibility, which is off. Turn on Otto in System Settings → Privacy & Security → System & App Protection Override, and choose Override System Protections so it works with every app. Otto notices as soon as it's on."
        alert.addButton(withTitle: "Open Settings")
        alert.addButton(withTitle: "Not Now")
        if showInFront(alert) == .alertFirstButtonReturn {
            Permissions.openAccessibilitySettings()
        }
        watchForAccessibility()
    }

    func askForScreenRecording() {
        let alert = NSAlert()
        alert.messageText = "Otto needs Screen Recording for text grab"
        alert.informativeText = "To read text off the screen, Otto takes a picture of the box you drag, reads it on this Mac and throws the picture away. Turn on Otto in System Settings → Privacy & Security → Screen & System Audio Recording. If macOS offers to quit and reopen Otto, say yes. Everything else in Otto works without it."
        alert.addButton(withTitle: "Open Settings")
        alert.addButton(withTitle: "Not Now")
        if showInFront(alert) == .alertFirstButtonReturn {
            Permissions.openScreenRecordingSettings()
        }
    }

    /// Otto has no windows of its own to come back to, so after an alert the app that was in front gets the keyboard
    /// back. Opening System Settings afterwards brings Settings forward over it.
    private func showInFront(_ alert: NSAlert) -> NSApplication.ModalResponse {
        let previous = NSWorkspace.shared.frontmostApplication
        defer { previous?.activate() }
        NSApp.activate()
        return alert.runModal()
    }

    private func watchForAccessibility() {
        guard accessibilityWatch == nil else { return }
        accessibilityWatch = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, Permissions.accessibility else { return }
                self.accessibilityWatch?.invalidate()
                self.accessibilityWatch = nil
                self.menu.refresh()
                self.sign.show("Accessibility is on. Otto can move windows now.")
            }
        }
    }
}
