import CoreGraphics
import Testing
@testable import OttoCore

@MainActor
struct SnapTests {
    @Test func leftPutsTheFrontWindowOnTheLeftHalfOfTheBuiltInDisplay() {
        let mac = FakeMac(windows: [.make(1, frame: CGRect(x: 300, y: 200, width: 800, height: 600))])
        let otto = Otto(mac: mac, storage: FakeStorage())

        let reply = otto.handle(.snap(.left))

        #expect(reply.kind == .done)
        #expect(reply.text == "Snapped Brave Browser left.")
        // Usable area starts right of the Dock (x 43) and under the menu bar (y 33): 1469 x 949.
        #expect(mac.frame(of: 1) == CGRect(x: 43, y: 33, width: 734, height: 949))
    }

    @Test func leftUsesTheStudioDisplayWhenTheWindowIsThere() {
        let mac = FakeMac(windows: [.make(1, frame: CGRect(x: 200, y: -1200, width: 900, height: 700))])
        let otto = Otto(mac: mac, storage: FakeStorage())

        otto.handle(.snap(.left))

        #expect(mac.frame(of: 1) == CGRect(x: -578, y: -1440, width: 1280, height: 1440))
    }

    @Test func aWindowAcrossBothDisplaysSnapsOnTheOneHoldingMostOfIt() {
        // 100 pt on the Studio Display, 500 pt on the built-in one.
        let mac = FakeMac(windows: [.make(1, frame: CGRect(x: 100, y: -100, width: 600, height: 600))])
        let otto = Otto(mac: mac, storage: FakeStorage())

        otto.handle(.snap(.left))

        #expect(mac.frame(of: 1) == CGRect(x: 43, y: 33, width: 734, height: 949))
    }

    @Test func withNoFrontWindowNothingMoves() {
        let mac = FakeMac(windows: [])
        let otto = Otto(mac: mac, storage: FakeStorage())

        let reply = otto.handle(.snap(.left))

        #expect(reply.kind == .nothing)
        #expect(mac.moves.isEmpty)
    }

    @Test func withoutAccessibilityOttoSaysWhatIsMissingAndMovesNothing() {
        let mac = FakeMac(windows: [.make(1, frame: CGRect(x: 300, y: 200, width: 800, height: 600))])
        mac.canMoveWindows = false
        let otto = Otto(mac: mac, storage: FakeStorage())

        let reply = otto.handle(.snap(.left))

        #expect(reply.kind == .needsAccessibility)
        #expect(reply.text.contains("System & App Protection Override"))
        #expect(mac.moves.isEmpty)
    }
}
