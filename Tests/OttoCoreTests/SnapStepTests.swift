import CoreGraphics
import Testing
@testable import OttoCore

/// Every size by hand from the usable areas: built-in x 43, y 33, 1469 x 949; Studio x -578, y -1440, 2560 x 1440.
/// Left parts take the rounded-down share and right parts the rest, so a left and a right snap tile exactly.
@MainActor
struct SnapStepTests {
    let somewhere = CGRect(x: 300, y: 200, width: 800, height: 600)
    let onStudio = CGRect(x: 200, y: -1200, width: 900, height: 700)

    func mac(_ frame: CGRect) -> (FakeMac, Otto) {
        let mac = FakeMac(windows: [.make(1, frame: frame), .make(2, app: "Mail", frame: CGRect(x: 60, y: 60, width: 500, height: 400))])
        return (mac, Otto(mac: mac, storage: FakeStorage()))
    }

    @Test func leftStepsThroughHalfTwoThirdsAndOneThirdOnTheBuiltInDisplay() {
        let (mac, otto) = mac(somewhere)
        var widths: [CGFloat] = []
        for _ in 0..<4 {
            otto.handle(.snap(.left))
            #expect(mac.frame(of: 1)?.origin == CGPoint(x: 43, y: 33))
            #expect(mac.frame(of: 1)?.height == 949)
            widths.append(mac.frame(of: 1)!.width)
        }
        #expect(widths == [734, 979, 489, 734])
    }

    @Test func rightStepsThroughHalfTwoThirdsAndOneThirdOnTheBuiltInDisplay() {
        let (mac, otto) = mac(somewhere)
        var frames: [CGRect] = []
        for _ in 0..<4 {
            otto.handle(.snap(.right))
            frames.append(mac.frame(of: 1)!)
        }
        #expect(frames == [
            CGRect(x: 777, y: 33, width: 735, height: 949),
            CGRect(x: 532, y: 33, width: 980, height: 949),
            CGRect(x: 1022, y: 33, width: 490, height: 949),
            CGRect(x: 777, y: 33, width: 735, height: 949),
        ])
    }

    @Test func everySizeOnTheStudioDisplay() {
        let (mac, otto) = mac(onStudio)
        var frames: [CGRect] = []
        for direction in [SnapDirection.left, .left, .left, .right, .right, .right, .up] {
            otto.handle(.snap(direction))
            frames.append(mac.frame(of: 1)!)
        }
        #expect(frames == [
            CGRect(x: -578, y: -1440, width: 1280, height: 1440),
            CGRect(x: -578, y: -1440, width: 1706, height: 1440),
            CGRect(x: -578, y: -1440, width: 853, height: 1440),
            CGRect(x: 702, y: -1440, width: 1280, height: 1440),
            CGRect(x: 275, y: -1440, width: 1707, height: 1440),
            CGRect(x: 1128, y: -1440, width: 854, height: 1440),
            CGRect(x: -578, y: -1440, width: 2560, height: 1440),
        ])
    }

    @Test func upFillsTheUsableAreaLeavingTheMenuBarAndDock() {
        let (mac, otto) = mac(somewhere)

        otto.handle(.snap(.up))

        #expect(mac.frame(of: 1) == CGRect(x: 43, y: 33, width: 1469, height: 949))
    }

    @Test func stepsStartOverAfterTheWindowIsMovedByHand() {
        let (mac, otto) = mac(somewhere)
        otto.handle(.snap(.left))
        mac.windows[0].frame.origin.x += 50

        otto.handle(.snap(.left))

        #expect(mac.frame(of: 1)?.width == 734)
    }

    @Test func stepsStartOverAfterAnotherWindowWasInFront() {
        let (mac, otto) = mac(somewhere)
        otto.handle(.snap(.left))
        mac.frontWindowID = 2
        otto.handle(.snap(.right))
        mac.frontWindowID = 1

        otto.handle(.snap(.left))

        #expect(mac.frame(of: 1)?.width == 734)
    }

    @Test func switchingSidesStartsAtHalf() {
        let (mac, otto) = mac(somewhere)
        otto.handle(.snap(.left))
        otto.handle(.snap(.left))

        otto.handle(.snap(.right))

        #expect(mac.frame(of: 1) == CGRect(x: 777, y: 33, width: 735, height: 949))
    }

    @Test func downPutsTheWindowBackWhereItWasBeforeTheFirstSnap() {
        let (mac, otto) = mac(somewhere)
        otto.handle(.snap(.left))
        otto.handle(.snap(.left))
        otto.handle(.snap(.right))
        otto.handle(.snap(.up))

        #expect(otto.handle(.snap(.down)).kind == .done)

        #expect(mac.frame(of: 1) == somewhere)
    }

    @Test func downWorksOnTheStudioDisplayToo() {
        let (mac, otto) = mac(onStudio)
        otto.handle(.snap(.right))

        otto.handle(.snap(.down))

        #expect(mac.frame(of: 1) == onStudio)
    }

    @Test func downDoesNothingOnceTheWindowWasMovedByHand() {
        let (mac, otto) = mac(somewhere)
        otto.handle(.snap(.left))
        mac.windows[0].frame = CGRect(x: 400, y: 300, width: 700, height: 500)
        let moves = mac.moves.count

        #expect(otto.handle(.snap(.down)).kind == .nothing)
        #expect(mac.moves.count == moves)
    }

    @Test func downWithNoSnapToUndoDoesNothing() {
        let (mac, otto) = mac(somewhere)

        #expect(otto.handle(.snap(.down)).kind == .nothing)
        #expect(mac.moves.isEmpty)
    }

    @Test func aWindowThatCantShrinkEnoughStaysFullyOnScreen() {
        let (mac, otto) = mac(somewhere)
        mac.minimumSizes[1] = CGSize(width: 600, height: 400)

        otto.handle(.snap(.right))
        otto.handle(.snap(.right))
        otto.handle(.snap(.right))  // a third is 490 wide; the window won't go below 600

        let frame = mac.frame(of: 1)!
        #expect(frame.width == 600)
        #expect(frame.maxX == 1512)
        #expect(frame.minX >= 43)
    }

    @Test func aWindowTallerThanTheScreenIsKeptOnIt() {
        let (mac, otto) = mac(somewhere)
        mac.minimumSizes[1] = CGSize(width: 300, height: 1100)

        otto.handle(.snap(.left))

        let frame = mac.frame(of: 1)!
        #expect(frame.minY == 33)
        #expect(frame.minX == 43)
    }
}
