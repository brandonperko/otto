import CoreGraphics
import Testing
@testable import OttoCore

/// Plugging in and unplugging the Studio Display, sleep and wake, and the switch that turns it off.
@MainActor
struct SwitchingTests {
    let laptopSpot = CGRect(x: 43, y: 33, width: 1469, height: 949)
    let deskSpot = CGRect(x: -578, y: -1440, width: 1280, height: 1440)

    /// "Laptop" was saved and used with the built-in display alone, "Desk" with both. Brave is in its Desk spot.
    func setUp() -> (FakeMac, FakeStorage, Otto) {
        let mac = FakeMac(displays: [Desk.builtIn], windows: [.make(1, frame: laptopSpot)])
        let storage = FakeStorage()
        let otto = Otto(mac: mac, storage: storage)
        otto.handle(.saveLayout("Laptop", replace: false))
        mac.displays = [Desk.builtIn, Desk.studio]
        otto.handle(.displaysSettled)
        mac.windows[0].frame = deskSpot
        otto.handle(.saveLayout("Desk", replace: false))
        return (mac, storage, otto)
    }

    @Test func unpluggingTheStudioDisplayAppliesTheLayoutLastUsedWithTheBuiltInAlone() {
        let (mac, _, otto) = setUp()

        mac.displays = [Desk.builtIn]
        mac.windows[0].frame = CGRect(x: 100, y: 100, width: 800, height: 600)  // macOS pulls it over
        let reply = otto.handle(.displaysSettled)

        #expect(reply.text.contains("Laptop"))
        #expect(mac.frame(of: 1) == laptopSpot)
    }

    @Test func pluggingItBackAppliesTheLayoutLastUsedWithBoth() {
        let (mac, _, otto) = setUp()
        mac.displays = [Desk.builtIn]
        otto.handle(.displaysSettled)

        mac.displays = [Desk.builtIn, Desk.studio]
        otto.handle(.displaysSettled)

        #expect(mac.frame(of: 1) == deskSpot)
    }

    @Test func theLastLayoutAppliedByHandCountsAsLastUsed() {
        let (mac, _, otto) = setUp()
        mac.displays = [Desk.builtIn]
        otto.handle(.displaysSettled)
        mac.displays = [Desk.builtIn, Desk.studio]
        otto.handle(.displaysSettled)

        // With both displays, Brandon applies Laptop by hand; unplugging and replugging brings Laptop back.
        otto.handle(.applyLayout("Laptop"))
        mac.displays = [Desk.builtIn]
        otto.handle(.displaysSettled)
        mac.windows[0].frame = CGRect(x: 100, y: 100, width: 800, height: 600)
        mac.displays = [Desk.builtIn, Desk.studio]
        otto.handle(.displaysSettled)

        #expect(mac.frame(of: 1) == laptopSpot)
    }

    @Test func withNoLayoutForThatSetNothingMoves() {
        let mac = FakeMac(displays: [Desk.builtIn, Desk.studio], windows: [.make(1, frame: deskSpot)])
        let otto = Otto(mac: mac, storage: FakeStorage())
        otto.handle(.saveLayout("Desk", replace: false))

        mac.displays = [Desk.builtIn]
        mac.windows[0].frame = CGRect(x: 100, y: 100, width: 800, height: 600)
        let reply = otto.handle(.displaysSettled)

        #expect(reply.kind == .nothing)
        #expect(mac.moves.isEmpty)
    }

    @Test func settlingAgainWithTheSameDisplaysAppliesNothingMore() {
        let (mac, _, otto) = setUp()
        mac.displays = [Desk.builtIn]
        otto.handle(.displaysSettled)
        let moves = mac.moves.count

        mac.windows[0].frame = CGRect(x: 100, y: 100, width: 800, height: 600)  // arranged by hand
        otto.handle(.displaysSettled)

        #expect(mac.moves.count == moves)
    }

    @Test func sleepAndWakeDontUndoAHandArrangement() {
        let (mac, _, otto) = setUp()
        let byHand = CGRect(x: 200, y: -900, width: 900, height: 700)
        mac.windows[0].frame = byHand

        otto.handle(.goingToSleep)
        mac.displays = [Desk.builtIn]  // the Studio Display drops out while asleep
        otto.handle(.displaysSettled)
        mac.displays = [Desk.builtIn, Desk.studio]
        otto.handle(.wokeUp)
        otto.handle(.displaysSettled)

        #expect(mac.moves.isEmpty)
        #expect(mac.frame(of: 1) == byHand)
    }

    @Test func aDisplayUnpluggedDuringSleepIsNoticedOnWaking() {
        let (mac, _, otto) = setUp()

        otto.handle(.goingToSleep)
        mac.displays = [Desk.builtIn]
        mac.now = 100
        otto.handle(.wokeUp)
        let pulledOver = CGRect(x: 100, y: 100, width: 800, height: 600)
        mac.windows[0].frame = pulledOver
        mac.now = 103
        otto.handle(.displaysSettled)
        #expect(mac.frame(of: 1) == pulledOver)  // it might still come back

        mac.now = 121
        otto.handle(.displaysSettled)
        #expect(mac.frame(of: 1) == laptopSpot)
    }

    @Test func aDisplaySlowToComeBackAfterSleepDoesntUndoAHandArrangement() {
        let (mac, _, otto) = setUp()
        let byHand = CGRect(x: 200, y: -900, width: 900, height: 700)
        mac.windows[0].frame = byHand

        otto.handle(.goingToSleep)
        mac.displays = [Desk.builtIn]
        mac.now = 100
        otto.handle(.wokeUp)
        mac.now = 103
        otto.handle(.displaysSettled)  // the Studio Display isn't back yet
        mac.displays = [Desk.builtIn, Desk.studio]
        mac.now = 110
        otto.handle(.displaysSettled)
        mac.now = 121
        otto.handle(.displaysSettled)

        #expect(mac.moves.isEmpty)
        #expect(mac.frame(of: 1) == byHand)
    }

    @Test func aDisplayPluggedInRightAfterWakingSwitchesStraightAway() {
        let (mac, _, otto) = setUp()
        mac.displays = [Desk.builtIn]
        otto.handle(.displaysSettled)
        mac.windows[0].frame = laptopSpot

        otto.handle(.goingToSleep)
        mac.now = 100
        otto.handle(.wokeUp)
        mac.displays = [Desk.builtIn, Desk.studio]
        mac.now = 103
        otto.handle(.displaysSettled)

        #expect(mac.frame(of: 1) == deskSpot)
    }

    @Test func theSwitchStartsOnTurnsSwitchingOffAndIsRemembered() {
        let (mac, storage, otto) = setUp()
        #expect(otto.switchesLayoutsAutomatically)

        otto.handle(.setSwitchLayoutsAutomatically(false))
        let restarted = Otto(mac: mac, storage: storage)
        restarted.handle(.displaysSettled)
        mac.displays = [Desk.builtIn]
        mac.windows[0].frame = CGRect(x: 100, y: 100, width: 800, height: 600)
        restarted.handle(.displaysSettled)

        #expect(!restarted.switchesLayoutsAutomatically)
        #expect(mac.frame(of: 1) == CGRect(x: 100, y: 100, width: 800, height: 600))
    }
}

@MainActor
struct ManagingLayoutsTests {
    func threeLayouts() -> (FakeMac, Otto) {
        let mac = FakeMac(windows: [.make(1, frame: CGRect(x: 43, y: 33, width: 734, height: 949))])
        let otto = Otto(mac: mac, storage: FakeStorage())
        for name in ["Desk", "Reading", "Calls"] {
            otto.handle(.saveLayout(name, replace: false))
            mac.windows[0].frame.origin.x += 100
        }
        return (mac, otto)
    }

    @Test func renamingKeepsTheLayoutAndItsPlace() {
        let (_, otto) = threeLayouts()

        #expect(otto.handle(.renameLayout("reading", to: "Focus")).kind == .done)

        #expect(otto.layoutNames == ["Desk", "Focus", "Calls"])
    }

    @Test func renamingRefusesACommandsNameOrAnotherLayoutsName() {
        let (_, otto) = threeLayouts()

        #expect(otto.handle(.renameLayout("Reading", to: "clips")).kind == .problem)
        #expect(otto.handle(.renameLayout("Reading", to: "desk")).kind == .problem)
        #expect(otto.handle(.renameLayout("Reading", to: "READING")).kind == .done)
        #expect(otto.layoutNames == ["Desk", "READING", "Calls"])
    }

    @Test func movingALayoutUpChangesWhichNumberAppliesIt() {
        let (mac, otto) = threeLayouts()

        otto.handle(.moveLayout("Calls", by: -2))
        #expect(otto.layoutNames == ["Calls", "Desk", "Reading"])

        otto.handle(.applyLayoutNumber(1))
        #expect(mac.frame(of: 1)?.minX == 243)
    }

    @Test func movingPastTheEndStopsThere() {
        let (_, otto) = threeLayouts()

        otto.handle(.moveLayout("Desk", by: -1))
        otto.handle(.moveLayout("Reading", by: 5))

        #expect(otto.layoutNames == ["Desk", "Calls", "Reading"])
    }

    @Test func deletingRemovesItAndTheNumbersFollow() {
        let (mac, otto) = threeLayouts()

        #expect(otto.handle(.deleteLayout("Desk")).kind == .done)

        #expect(otto.layoutNames == ["Reading", "Calls"])
        otto.handle(.applyLayoutNumber(1))
        #expect(mac.frame(of: 1)?.minX == 143)
    }

    @Test func renamingFollowsIntoLastUsedAndDeletingForgetsIt() {
        let mac = FakeMac(displays: [Desk.builtIn], windows: [.make(1, frame: CGRect(x: 43, y: 33, width: 1469, height: 949))])
        let otto = Otto(mac: mac, storage: FakeStorage())
        otto.handle(.saveLayout("Laptop", replace: false))
        mac.displays = [Desk.builtIn, Desk.studio]
        otto.handle(.displaysSettled)
        otto.handle(.renameLayout("Laptop", to: "Couch"))

        mac.displays = [Desk.builtIn]
        mac.windows[0].frame = CGRect(x: 100, y: 100, width: 800, height: 600)
        #expect(otto.handle(.displaysSettled).text.contains("Couch"))

        otto.handle(.deleteLayout("Couch"))
        mac.displays = [Desk.builtIn, Desk.studio]
        otto.handle(.displaysSettled)
        mac.displays = [Desk.builtIn]
        #expect(otto.handle(.displaysSettled).kind == .nothing)
    }
}
