import CoreGraphics

/// What to show while a window is being dragged.
public enum DragFeedback: Equatable, Sendable {
    case none
    /// The pointer is on an edge shared with the other display; ask again at this time, if it's still there.
    case waiting(until: Double)
    /// Where the window will land if let go now.
    case preview(CGRect)
}

struct DragState {
    var window: Window
    var startFrame: CGRect
    /// Nil until the window has moved or changed size. Only a move counts: text selection, resizing and file drags don't.
    var isWindowMove: Bool?
    var zone: DropZone?
    var zoneSince: Double = 0
}

struct DropZone: Equatable {
    var spot: SnapSpot
    var display: Display
    /// The pointer could carry on to the other display here, so the spot waits a moment before it counts.
    var onSharedEdge: Bool
}

/// How close to an edge the pointer must be, how far a corner reaches along each edge, and how long the pointer must
/// rest on an edge the two displays share.
private let edgeMargin: CGFloat = 6
private let cornerReach: CGFloat = 40
private let sharedEdgeWait: Double = 0.4

extension Otto {
    public func pointerDown(at point: CGPoint) {
        guard mac.canMoveWindows, let window = mac.window(at: point), window.canBeArranged else {
            drag = nil
            return
        }
        drag = DragState(window: window, startFrame: window.frame)
    }

    public func pointerDragged(to point: CGPoint, at time: Double) -> DragFeedback {
        guard var state = drag else { return .none }
        defer { drag = state }
        if state.isWindowMove == nil, let now = mac.currentFrame(of: state.window.id) {
            if now.size != state.startFrame.size {
                state.isWindowMove = false
            } else if now.origin != state.startFrame.origin {
                state.isWindowMove = true
            }
        }
        guard state.isWindowMove == true else { return .none }

        let zone = dropZone(at: point)
        if zone != state.zone {
            state.zone = zone
            state.zoneSince = time
        }
        guard let zone else { return .none }
        if zone.onSharedEdge, time < state.zoneSince + sharedEdgeWait {
            return .waiting(until: state.zoneSince + sharedEdgeWait)
        }
        return .preview(zone.spot.frame(in: zone.display.usable))
    }

    /// Nil when letting go here snaps nothing.
    public func pointerUp(at point: CGPoint, at time: Double) -> Reply? {
        let feedback = pointerDragged(to: point, at: time)
        defer { drag = nil }
        guard case .preview = feedback, let state = drag, let zone = state.zone else { return nil }
        return place(state.window, zone.spot, on: zone.display, before: state.startFrame)
    }

    func dropZone(at point: CGPoint) -> DropZone? {
        let displays = mac.displays
        // The pointer's last row or column can read as just past a display's frame.
        guard let display = displays.first(where: { $0.frame.contains(point) })
            ?? displays.first(where: { $0.frame.insetBy(dx: -1, dy: -1).contains(point) }) else { return nil }
        let f = display.frame
        func elsewhere(_ x: CGFloat, _ y: CGFloat) -> Bool {
            displays.contains { $0.id != display.id && $0.frame.contains(CGPoint(x: x, y: y)) }
        }
        let left = point.x < f.minX + edgeMargin, right = point.x >= f.maxX - edgeMargin
        let top = point.y < f.minY + edgeMargin, bottom = point.y >= f.maxY - edgeMargin
        let leftReach = point.x < f.minX + cornerReach, rightReach = point.x >= f.maxX - cornerReach
        let topReach = point.y < f.minY + cornerReach, bottomReach = point.y >= f.maxY - cornerReach
        let leftShared = elsewhere(f.minX - 1, point.y), rightShared = elsewhere(f.maxX, point.y)
        let topShared = elsewhere(point.x, f.minY - 1), bottomShared = elsewhere(point.x, f.maxY)

        func zone(_ spot: SnapSpot, _ shared: Bool) -> DropZone { DropZone(spot: spot, display: display, onSharedEdge: shared) }
        if (left && topReach) || (top && leftReach) { return zone(.topLeft, leftShared || topShared) }
        if (right && topReach) || (top && rightReach) { return zone(.topRight, rightShared || topShared) }
        if (left && bottomReach) || (bottom && leftReach) { return zone(.bottomLeft, leftShared || bottomShared) }
        if (right && bottomReach) || (bottom && rightReach) { return zone(.bottomRight, rightShared || bottomShared) }
        if left { return zone(.leftHalf, leftShared) }
        if right { return zone(.rightHalf, rightShared) }
        if top { return zone(.full, topShared) }
        return nil
    }
}
