import CoreGraphics

/// Where a snap puts a window, inside a display's usable area. Widths are whole points; the left part takes the
/// rounded-down share and the right part the rest, so a left and a right snap tile the area exactly.
enum SnapSpot: Equatable, Sendable {
    case leftHalf, leftTwoThirds, leftThird
    case rightHalf, rightTwoThirds, rightThird
    case full
    /// Quarters: by dragging to a corner only.
    case topLeft, topRight, bottomLeft, bottomRight

    func frame(in area: CGRect) -> CGRect {
        let half = (area.width / 2).rounded(.down)
        let third = (area.width / 3).rounded(.down)
        let twoThirds = (area.width * 2 / 3).rounded(.down)
        let top = (area.height / 2).rounded(.down)
        func column(_ x: CGFloat, _ width: CGFloat) -> CGRect {
            CGRect(x: area.minX + x, y: area.minY, width: width, height: area.height)
        }
        func quarter(right: Bool, bottom: Bool) -> CGRect {
            CGRect(x: area.minX + (right ? half : 0), y: area.minY + (bottom ? top : 0),
                   width: right ? area.width - half : half, height: bottom ? area.height - top : top)
        }
        return switch self {
        case .leftHalf: column(0, half)
        case .leftTwoThirds: column(0, twoThirds)
        case .leftThird: column(0, third)
        case .rightHalf: column(half, area.width - half)
        case .rightTwoThirds: column(third, area.width - third)
        case .rightThird: column(twoThirds, area.width - twoThirds)
        case .full: area
        case .topLeft: quarter(right: false, bottom: false)
        case .topRight: quarter(right: true, bottom: false)
        case .bottomLeft: quarter(right: false, bottom: true)
        case .bottomRight: quarter(right: true, bottom: true)
        }
    }

    /// A window too wide for a right-hand spot keeps its right edge on the screen's right edge.
    var keepsRightEdge: Bool { [.rightHalf, .rightTwoThirds, .rightThird, .topRight, .bottomRight].contains(self) }

    /// The shortcut that would step on from here, so Left after dragging to the left edge goes to two-thirds.
    var direction: SnapDirection? {
        switch self {
        case .leftHalf, .leftTwoThirds, .leftThird: .left
        case .rightHalf, .rightTwoThirds, .rightThird: .right
        case .full: .up
        case .topLeft, .topRight, .bottomLeft, .bottomRight: nil
        }
    }

    /// Pressing the same direction again moves to the next spot.
    static func steps(_ direction: SnapDirection) -> [SnapSpot] {
        switch direction {
        case .left: [.leftHalf, .leftTwoThirds, .leftThird]
        case .right: [.rightHalf, .rightTwoThirds, .rightThird]
        case .up, .down: [.full]
        }
    }
}

struct SnapRecord: Equatable, Sendable {
    var direction: SnapDirection?
    var step: Int
    var landed: CGRect
    /// Where the window was before its first snap, for Down.
    var before: CGRect
}

/// How far a snapped window may drift and still count as where the snap left it.
private let stillSnapped: CGFloat = 4

extension Otto {
    func snap(_ direction: SnapDirection) -> Reply {
        guard mac.canMoveWindows else { return .needsAccessibility }
        guard let window = mac.frontWindow() else { return Reply(.nothing, "There's no window in front to snap.") }
        let record = snaps[window.id].flatMap { window.frame.isNear($0.landed, within: stillSnapped) ? $0 : nil }
        if direction == .down { return putBack(window, record) }
        guard let display = mac.display(for: window.frame) else { return Reply(.problem, "Otto can't see any display.") }

        let continuing = record != nil && lastSnapped == window.id && record?.direction == direction
        let steps = SnapSpot.steps(direction)
        let step = continuing ? (record!.step + 1) % steps.count : 0
        var reply = place(window, steps[step], step: step, on: display, before: record?.before ?? window.frame)
        if reply.kind == .done { reply.text = "Snapped \(window.app.name) \(direction.rawValue)." }
        return reply
    }

    /// Puts a window in a spot and remembers where it was before, for Down.
    func place(_ window: Window, _ spot: SnapSpot, step: Int = 0, on display: Display, before: CGRect) -> Reply {
        let target = spot.frame(in: display.usable)
        guard var landed = mac.setFrame(target, of: window.id) else {
            return Reply(.problem, "\(window.app.name) wouldn't move.")
        }
        landed = keepOnScreen(window.id, landed, target: target, area: display.usable, keepRightEdge: spot.keepsRightEdge)
        snaps[window.id] = SnapRecord(direction: spot.direction, step: step, landed: landed, before: before)
        lastSnapped = window.id
        return Reply(.done, "Snapped \(window.app.name).")
    }

    private func putBack(_ window: Window, _ record: SnapRecord?) -> Reply {
        snaps[window.id] = nil
        guard let record else { return Reply(.nothing, "Nothing to undo: \(window.app.name) hasn't been snapped since it was last moved.") }
        lastSnapped = nil
        _ = mac.setFrame(record.before, of: window.id)
        return Reply(.done, "Put \(window.app.name) back.")
    }

    /// An app that won't shrink its window enough leaves it hanging off the screen; slide it back on.
    private func keepOnScreen(_ id: WindowID, _ landed: CGRect, target: CGRect, area: CGRect, keepRightEdge: Bool) -> CGRect {
        var origin = landed.origin
        if keepRightEdge, landed.width > target.width { origin.x = target.maxX - landed.width }
        origin.x = min(max(origin.x, area.minX), max(area.maxX - landed.width, area.minX))
        origin.y = min(max(origin.y, area.minY), max(area.maxY - landed.height, area.minY))
        guard origin != landed.origin else { return landed }
        return mac.setFrame(CGRect(origin: origin, size: landed.size), of: id) ?? landed
    }
}

extension CGRect {
    /// Whether every edge and side is within `points` of the other's.
    func isNear(_ other: CGRect, within points: CGFloat) -> Bool {
        abs(minX - other.minX) <= points && abs(minY - other.minY) <= points
            && abs(width - other.width) <= points && abs(height - other.height) <= points
    }
}
