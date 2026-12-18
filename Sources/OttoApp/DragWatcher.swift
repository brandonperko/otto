import AppKit
import OttoCore

/// Watches the mouse anywhere on screen and passes window drags to the core, showing where the window will land.
@MainActor
final class DragWatcher {
    private let otto: Otto
    private let preview = SnapPreview()
    private let report: (Reply) -> Void
    private var monitor: Any?
    private var waitTimer: Timer?
    private var lastPoint = CGPoint.zero

    init(otto: Otto, report: @escaping (Reply) -> Void) {
        self.otto = otto
        self.report = report
    }

    func start() {
        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .leftMouseDragged, .leftMouseUp]) { [weak self] event in
            let type = event.type
            MainActor.assumeIsolated { self?.handle(type) }
        }
    }

    private func handle(_ type: NSEvent.EventType) {
        let point = Flip.pointToTopLeft(NSEvent.mouseLocation)
        let now = ProcessInfo.processInfo.systemUptime
        lastPoint = point
        switch type {
        case .leftMouseDown:
            waitTimer?.invalidate()
            preview.hide()
            otto.pointerDown(at: point)
        case .leftMouseDragged:
            show(otto.pointerDragged(to: point, at: now))
        case .leftMouseUp:
            waitTimer?.invalidate()
            preview.hide()
            // Let the window server finish its own drag before moving the window.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
                guard let self, let reply = self.otto.pointerUp(at: point, at: now) else { return }
                self.report(reply)
            }
        default:
            break
        }
    }

    private func show(_ feedback: DragFeedback) {
        waitTimer?.invalidate()
        switch feedback {
        case .none:
            preview.hide()
        case .preview(let frame):
            preview.show(frame)
        case .waiting(let until):
            preview.hide()
            // The pointer may rest without moving, so ask again once the wait is over.
            let delay = max(until - ProcessInfo.processInfo.systemUptime, 0)
            waitTimer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.show(self.otto.pointerDragged(to: self.lastPoint, at: until))
                }
            }
        }
    }
}

/// The see-through box showing where a dragged window will land.
@MainActor
final class SnapPreview {
    private lazy var window: NSWindow = {
        let window = NSWindow(contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: false)
        window.level = .floating
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.ignoresMouseEvents = true
        window.collectionBehavior = [.canJoinAllSpaces, .transient, .ignoresCycle]
        let box = NSView()
        box.wantsLayer = true
        box.layer?.cornerRadius = 14
        box.layer?.backgroundColor = NSColor.controlAccentColor.withAlphaComponent(0.18).cgColor
        box.layer?.borderColor = NSColor.controlAccentColor.withAlphaComponent(0.7).cgColor
        box.layer?.borderWidth = 2
        window.contentView = box
        return window
    }()

    func show(_ frame: CGRect) {
        let target = Flip.toAppKit(frame).insetBy(dx: 6, dy: 6)
        if window.isVisible, window.frame != target {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.12
                window.animator().setFrame(target, display: true)
            }
        } else {
            window.setFrame(target, display: true)
        }
        window.orderFrontRegardless()
    }

    func hide() {
        window.orderOut(nil)
    }
}
