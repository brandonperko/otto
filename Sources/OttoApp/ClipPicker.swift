import AppKit
import OttoCore

/// The list Control + Option + V opens: type to search, arrows to move, Return to paste, Escape to back out. It never
/// takes focus from the app Brandon is typing in, so the paste lands there.
@MainActor
final class ClipPicker: NSObject, NSSearchFieldDelegate, NSTableViewDataSource, NSTableViewDelegate {
    private let otto: Otto
    private let picked: (String) -> Void
    private var shown: [NumberedClip] = []
    private var panel: NSPanel?
    private let search = NSSearchField()
    private let table = NSTableView()

    init(otto: Otto, picked: @escaping (String) -> Void) {
        self.otto = otto
        self.picked = picked
    }

    var isOpen: Bool { panel != nil }

    func open() {
        guard panel == nil else { return }
        let width: CGFloat = 560, rowHeight: CGFloat = 26, rows = 12
        let height = 44 + rowHeight * CGFloat(rows) + 8
        let panel = PickerPanel(contentRect: CGRect(x: 0, y: 0, width: width, height: height),
                                styleMask: [.nonactivatingPanel, .titled, .fullSizeContentView], backing: .buffered, defer: false)
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isMovableByWindowBackground = true
        panel.level = .modalPanel
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.standardWindowButton(.closeButton)?.isHidden = true
        panel.standardWindowButton(.miniaturizeButton)?.isHidden = true
        panel.standardWindowButton(.zoomButton)?.isHidden = true

        let background = NSVisualEffectView(frame: panel.contentLayoutRect)
        background.material = .popover
        background.state = .active
        background.autoresizingMask = [.width, .height]
        panel.contentView = background

        search.frame = CGRect(x: 12, y: height - 40, width: width - 24, height: 28)
        search.placeholderString = "Search copies"
        search.font = .systemFont(ofSize: 15)
        search.delegate = self
        search.stringValue = ""
        background.addSubview(search)

        let column = NSTableColumn(identifier: .init("clip"))
        column.width = width - 24
        if table.tableColumns.isEmpty { table.addTableColumn(column) }
        table.headerView = nil
        table.rowHeight = rowHeight
        table.style = .plain
        table.backgroundColor = .clear
        table.dataSource = self
        table.delegate = self
        table.target = self
        table.action = #selector(clicked)
        let scroll = NSScrollView(frame: CGRect(x: 12, y: 8, width: width - 24, height: rowHeight * CGFloat(rows)))
        scroll.documentView = table
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        background.addSubview(scroll)

        let pointer = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(pointer) } ?? NSScreen.main
        if let area = screen?.visibleFrame {
            panel.setFrameOrigin(CGPoint(x: area.midX - width / 2, y: area.maxY - area.height / 4 - height))
        }
        NotificationCenter.default.addObserver(self, selector: #selector(lostFocus), name: NSWindow.didResignKeyNotification,
                                               object: panel)
        self.panel = panel
        refresh()
        panel.makeKeyAndOrderFront(nil)
        panel.makeFirstResponder(search)
    }

    func close() {
        guard let panel else { return }
        NotificationCenter.default.removeObserver(self, name: NSWindow.didResignKeyNotification, object: panel)
        self.panel = nil
        panel.orderOut(nil)
    }

    private func refresh() {
        shown = otto.clips(matching: search.stringValue)
        table.reloadData()
        if !shown.isEmpty { table.selectRowIndexes([0], byExtendingSelection: false) }
    }

    private func pick(_ row: Int) {
        guard shown.indices.contains(row) else { return }
        let text = shown[row].text
        close()
        // Let the app in front have its keyboard back before pasting into it.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { [picked] in picked(text) }
    }

    @objc private func clicked() { pick(table.clickedRow) }
    @objc private func lostFocus() { close() }

    // MARK: Search field

    func controlTextDidChange(_ notification: Notification) { refresh() }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        switch selector {
        case #selector(NSResponder.moveDown(_:)): move(by: 1)
        case #selector(NSResponder.moveUp(_:)): move(by: -1)
        case #selector(NSResponder.insertNewline(_:)): pick(table.selectedRow)
        case #selector(NSResponder.cancelOperation(_:)): close()
        default: return false
        }
        return true
    }

    private func move(by step: Int) {
        guard !shown.isEmpty else { return }
        let row = min(max(table.selectedRow + step, 0), shown.count - 1)
        table.selectRowIndexes([row], byExtendingSelection: false)
        table.scrollRowToVisible(row)
    }

    // MARK: Table

    func numberOfRows(in tableView: NSTableView) -> Int { shown.count }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let label = NSTextField(labelWithString: Otto.oneLine(shown[row].text, limit: 90))
        label.lineBreakMode = .byTruncatingTail
        label.font = .systemFont(ofSize: 13)
        return label
    }
}

/// A panel that takes the keyboard without making Otto the active app.
private final class PickerPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}
