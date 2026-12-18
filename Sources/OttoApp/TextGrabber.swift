import AppKit
import OttoCore
import ScreenCaptureKit
import Vision

/// Lets Brandon drag a box anywhere on screen, takes a picture of it, and has macOS read its text. The picture stays in
/// memory and is dropped as soon as it has been read; neither it nor the text is saved or logged.
@MainActor
final class TextGrabber {
    enum Outcome {
        /// Escape, or a click without a box.
        case backedOut
        /// macOS wouldn't give Otto the picture, which means Screen Recording is off or needs Otto restarted.
        case couldNotRead
        case read([OttoCore.RecognizedText])
    }

    private var overlays: [GrabOverlay] = []
    private let finished: (Outcome) -> Void

    init(finished: @escaping (Outcome) -> Void) {
        self.finished = finished
    }

    func begin() {
        guard overlays.isEmpty else { return }
        overlays = NSScreen.screens.map { GrabOverlay(screen: $0, grabber: self) }
        for overlay in overlays { overlay.orderFrontRegardless() }
        // The overlay under the pointer takes the keyboard, so Escape reaches Otto without taking focus from the app.
        let pointer = NSEvent.mouseLocation
        (overlays.first { $0.frame.contains(pointer) } ?? overlays.first)?.makeKey()
    }

    func backOut() {
        close()
        finished(.backedOut)
    }

    /// The box, in AppKit's screen coordinates.
    func selected(_ box: CGRect) {
        close()
        guard box.width >= 4, box.height >= 4 else {
            finished(.backedOut)
            return
        }
        let area = Flip.toTopLeft(box)
        Task { @MainActor in
            // Give the overlay a moment to leave the screen, so it isn't in the picture.
            try? await Task.sleep(for: .milliseconds(80))
            finished(await Self.read(area))
        }
    }

    private func close() {
        for overlay in overlays { overlay.orderOut(nil) }
        overlays = []
    }

    /// `area` is in top-left screen coordinates, the space ScreenCaptureKit takes for a region across displays.
    private static func read(_ area: CGRect) async -> Outcome {
        guard let picture = try? await SCScreenshotManager.captureImage(in: area) else { return .couldNotRead }
        var request = RecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.automaticallyDetectsLanguage = true
        guard let observations = try? await request.perform(on: picture) else { return .read([]) }
        return .read(observations.compactMap { observation in
            guard let best = observation.topCandidates(1).first else { return nil }
            // Vision's boxes start at the bottom-left; the core's start at the top-left.
            let box = observation.boundingBox.cgRect
            return OttoCore.RecognizedText(text: best.string,
                                           box: CGRect(x: box.minX, y: 1 - box.maxY, width: box.width, height: box.height))
        })
    }
}

/// A see-through sheet over one display that draws the box being dragged.
@MainActor
private final class GrabOverlay: NSPanel {
    init(screen: NSScreen, grabber: TextGrabber) {
        super.init(contentRect: screen.frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        level = .screenSaver
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        setFrame(screen.frame, display: false)
        contentView = GrabView(grabber: grabber)
    }

    override var canBecomeKey: Bool { true }
}

@MainActor
private final class GrabView: NSView {
    private weak var grabber: TextGrabber?
    private var start: CGPoint?
    private var end: CGPoint?

    init(grabber: TextGrabber) {
        self.grabber = grabber
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) { nil }

    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.cursorUpdate, .activeAlways, .inVisibleRect],
                                       owner: self, userInfo: nil))
    }

    override func cursorUpdate(with event: NSEvent) { NSCursor.crosshair.set() }

    private var box: CGRect? {
        guard let start, let end else { return nil }
        return CGRect(x: min(start.x, end.x), y: min(start.y, end.y), width: abs(end.x - start.x), height: abs(end.y - start.y))
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.black.withAlphaComponent(0.12).setFill()
        bounds.fill()
        guard let box else { return }
        NSColor.clear.setFill()
        box.fill(using: .copy)
        NSColor.white.withAlphaComponent(0.9).setStroke()
        let edge = NSBezierPath(rect: box.insetBy(dx: -0.5, dy: -0.5))
        edge.lineWidth = 1
        edge.stroke()
    }

    private func point(_ event: NSEvent) -> CGPoint {
        let p = convert(event.locationInWindow, from: nil)
        return CGPoint(x: min(max(p.x, bounds.minX), bounds.maxX), y: min(max(p.y, bounds.minY), bounds.maxY))
    }

    override func mouseDown(with event: NSEvent) {
        window?.makeKey()
        NSCursor.crosshair.set()
        start = point(event)
        end = start
        needsDisplay = true
    }

    override func mouseDragged(with event: NSEvent) {
        end = point(event)
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        end = point(event)
        guard let box, let window else { return }
        grabber?.selected(window.convertToScreen(convert(box, to: nil)))
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 { grabber?.backOut() } else { super.keyDown(with: event) }
    }

    override func cancelOperation(_ sender: Any?) { grabber?.backOut() }
}
