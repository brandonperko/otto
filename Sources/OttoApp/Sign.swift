import AppKit

/// A short sign near the bottom of the screen the pointer is on, gone after a moment. It never shows copied text.
@MainActor
final class Sign {
    private var panel: NSPanel?
    private var hide: DispatchWorkItem?

    func show(_ text: String, seconds: Double = 1.6) {
        let panel = self.panel ?? makePanel()
        self.panel = panel
        let label = panel.contentView?.subviews.first?.subviews.first as? NSTextField
        label?.stringValue = text
        label?.sizeToFit()
        let size = CGSize(width: min((label?.frame.width ?? 200) + 36, 560), height: (label?.frame.height ?? 20) + 22)
        let screen = NSScreen.screens.first { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) } ?? NSScreen.main
        let area = screen?.visibleFrame ?? .zero
        panel.setFrame(CGRect(x: area.midX - size.width / 2, y: area.minY + 90, width: size.width, height: size.height), display: true)
        label?.frame = CGRect(x: 18, y: 11, width: size.width - 36, height: size.height - 22)
        panel.alphaValue = 1
        panel.orderFrontRegardless()

        hide?.cancel()
        let work = DispatchWorkItem { [weak panel] in
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = 0.3
                panel?.animator().alphaValue = 0
            }, completionHandler: { MainActor.assumeIsolated { panel?.orderOut(nil) } })
        }
        hide = work
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
    }

    private func makePanel() -> NSPanel {
        let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .statusBar
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .transient, .ignoresCycle]
        let background = NSVisualEffectView()
        background.material = .hudWindow
        background.state = .active
        background.wantsLayer = true
        background.layer?.cornerRadius = 12
        background.autoresizingMask = [.width, .height]
        let label = NSTextField(labelWithString: "")
        label.font = .systemFont(ofSize: 14, weight: .medium)
        label.alignment = .center
        label.lineBreakMode = .byTruncatingTail
        background.addSubview(label)
        panel.contentView = NSView()
        background.frame = panel.contentView!.bounds
        panel.contentView!.addSubview(background)
        return panel
    }
}
