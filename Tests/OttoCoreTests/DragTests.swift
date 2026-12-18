import CoreGraphics
import Testing
@testable import OttoCore

/// Dragging a window to an edge or corner. Points are where the pointer is, in the same top-left coordinates as frames.
/// The built-in display is x 0...1512, y 0...982; the Studio Display sits above it, x -578...1982, y -1440...0.
@MainActor
struct DragTests {
    let start = CGRect(x: 300, y: 200, width: 800, height: 600)

    /// Brave is picked up by its title bar at (500, 210).
    func pickUp() -> (FakeMac, Otto) {
        let mac = FakeMac(windows: [.make(1, frame: start)])
        let otto = Otto(mac: mac, storage: FakeStorage())
        otto.pointerDown(at: CGPoint(x: 500, y: 210))
        return (mac, otto)
    }

    /// Moves the pointer, and the window with it, as a window drag does.
    @discardableResult
    func drag(_ mac: FakeMac, _ otto: Otto, to point: CGPoint, at time: Double) -> DragFeedback {
        mac.windows[0].frame.origin = CGPoint(x: point.x - 200, y: max(point.y - 10, 33))
        return otto.pointerDragged(to: point, at: time)
    }

    func preview(_ feedback: DragFeedback) -> CGRect? {
        if case .preview(let frame) = feedback { return frame }
        return nil
    }

    @Test(arguments: [
        // Built-in display
        (CGPoint(x: 1, y: 500), CGRect(x: 43, y: 33, width: 734, height: 949)),        // left edge: left half
        (CGPoint(x: 1511, y: 500), CGRect(x: 777, y: 33, width: 735, height: 949)),    // right edge: right half
        (CGPoint(x: 1, y: 960), CGRect(x: 43, y: 507, width: 734, height: 475)),       // bottom-left corner
        (CGPoint(x: 1511, y: 970), CGRect(x: 777, y: 507, width: 735, height: 475)),   // bottom-right corner
        (CGPoint(x: 20, y: 981), CGRect(x: 43, y: 507, width: 734, height: 475)),      // bottom-left, along the bottom
        (CGPoint(x: 1512, y: 982), CGRect(x: 777, y: 507, width: 735, height: 475)),   // the very last pixel reads as past it
        // Studio Display
        (CGPoint(x: -578, y: -700), CGRect(x: -578, y: -1440, width: 1280, height: 1440)),   // left edge
        (CGPoint(x: 1981, y: -700), CGRect(x: 702, y: -1440, width: 1280, height: 1440)),    // right edge
        (CGPoint(x: 400, y: -1440), CGRect(x: -578, y: -1440, width: 2560, height: 1440)),   // top: fills it
        (CGPoint(x: -577, y: -1430), CGRect(x: -578, y: -1440, width: 1280, height: 720)),   // top-left corner
        (CGPoint(x: 1981, y: -1420), CGRect(x: 702, y: -1440, width: 1280, height: 720)),    // top-right corner
        (CGPoint(x: -577, y: -10), CGRect(x: -578, y: -720, width: 1280, height: 720)),      // bottom-left corner
        (CGPoint(x: 1981, y: -1), CGRect(x: 702, y: -720, width: 1280, height: 720)),        // bottom-right corner
    ])
    func eachEdgeAndCornerShowsItsSpotStraightAway(_ pointer: CGPoint, _ spot: CGRect) {
        let (mac, otto) = pickUp()
        drag(mac, otto, to: CGPoint(x: 700, y: 400), at: 0)

        #expect(preview(drag(mac, otto, to: pointer, at: 0.1)) == spot)
    }

    @Test func lettingGoInASpotSnapsTheWindowThere() {
        let (mac, otto) = pickUp()
        drag(mac, otto, to: CGPoint(x: 700, y: 400), at: 0)
        drag(mac, otto, to: CGPoint(x: 1, y: 500), at: 0.1)

        let reply = otto.pointerUp(at: CGPoint(x: 1, y: 500), at: 0.2)

        #expect(reply?.kind == .done)
        #expect(mac.frame(of: 1) == CGRect(x: 43, y: 33, width: 734, height: 949))
    }

    @Test func draggingAwayCancelsThePreviewAndLettingGoDoesNothing() {
        let (mac, otto) = pickUp()
        drag(mac, otto, to: CGPoint(x: 1, y: 500), at: 0.1)

        #expect(drag(mac, otto, to: CGPoint(x: 600, y: 500), at: 0.2) == .none)
        #expect(otto.pointerUp(at: CGPoint(x: 600, y: 500), at: 0.3) == nil)
        #expect(mac.moves.isEmpty)
    }

    @Test func crossingFromTheStudioDisplayToTheBuiltInOneDoesntSnap() {
        let (mac, otto) = pickUp()
        drag(mac, otto, to: CGPoint(x: 700, y: -300), at: 0)

        // Down across the shared edge, through the built-in display's top, and on.
        #expect(drag(mac, otto, to: CGPoint(x: 700, y: -2), at: 0.05) == .none)
        #expect(preview(drag(mac, otto, to: CGPoint(x: 700, y: 2), at: 0.1)) == nil)
        drag(mac, otto, to: CGPoint(x: 700, y: 120), at: 0.15)

        #expect(otto.pointerUp(at: CGPoint(x: 700, y: 120), at: 0.2) == nil)
        #expect(mac.moves.isEmpty)
    }

    @Test func lettingGoRightAfterCrossingDoesntSnapEither() {
        let (mac, otto) = pickUp()
        drag(mac, otto, to: CGPoint(x: 700, y: -300), at: 0)
        drag(mac, otto, to: CGPoint(x: 700, y: 2), at: 0.1)

        #expect(otto.pointerUp(at: CGPoint(x: 700, y: 2), at: 0.15) == nil)
        #expect(mac.moves.isEmpty)
    }

    @Test func holdingAtTheBuiltInDisplaysTopFillsItAfterAMoment() {
        let (mac, otto) = pickUp()
        drag(mac, otto, to: CGPoint(x: 700, y: 300), at: 0)

        guard case .waiting(let until) = drag(mac, otto, to: CGPoint(x: 700, y: 1), at: 1.0) else {
            Issue.record("the shared edge should wait before showing the spot")
            return
        }
        #expect(until > 1.0)
        #expect(preview(otto.pointerDragged(to: CGPoint(x: 700, y: 1), at: until)) == CGRect(x: 43, y: 33, width: 1469, height: 949))
        otto.pointerUp(at: CGPoint(x: 700, y: 1), at: until + 0.1)
        #expect(mac.frame(of: 1) == CGRect(x: 43, y: 33, width: 1469, height: 949))
    }

    @Test func selectingTextNeverShowsThePreview() {
        let (mac, otto) = pickUp()

        // The pointer moves but the window doesn't.
        #expect(otto.pointerDragged(to: CGPoint(x: 1, y: 500), at: 0.1) == .none)
        #expect(otto.pointerUp(at: CGPoint(x: 1, y: 500), at: 0.2) == nil)
        #expect(mac.moves.isEmpty)
    }

    @Test func resizingNeverShowsThePreview() {
        let (mac, otto) = pickUp()

        mac.windows[0].frame = CGRect(x: 0, y: 200, width: 1100, height: 600)  // dragging the left edge outward
        #expect(otto.pointerDragged(to: CGPoint(x: 1, y: 500), at: 0.1) == .none)
        #expect(otto.pointerUp(at: CGPoint(x: 1, y: 500), at: 0.2) == nil)
    }

    @Test func draggingAFileFromTheDesktopNeverShowsThePreview() {
        let mac = FakeMac(windows: [.make(1, frame: start)])
        let otto = Otto(mac: mac, storage: FakeStorage())
        otto.pointerDown(at: CGPoint(x: 1300, y: 900))  // no window there

        #expect(otto.pointerDragged(to: CGPoint(x: 1, y: 500), at: 0.1) == .none)
        #expect(otto.pointerUp(at: CGPoint(x: 1, y: 500), at: 0.2) == nil)
    }

    @Test func downUndoesADraggedSnap() {
        let (mac, otto) = pickUp()
        drag(mac, otto, to: CGPoint(x: 1511, y: 500), at: 0.1)
        otto.pointerUp(at: CGPoint(x: 1511, y: 500), at: 0.2)

        otto.handle(.snap(.down))

        #expect(mac.frame(of: 1) == start)
    }
}
