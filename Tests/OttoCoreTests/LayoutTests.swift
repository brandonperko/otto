import CoreGraphics
import Testing
@testable import OttoCore

@MainActor
struct LayoutTests {
    let browser = CGRect(x: 43, y: 33, width: 734, height: 949)
    let mail = CGRect(x: 100, y: -1300, width: 1200, height: 900)
    let notes = CGRect(x: 1300, y: -1000, width: 600, height: 700)

    func deskMac() -> FakeMac {
        FakeMac(windows: [
            .make(1, app: "Brave Browser", title: "News", frame: browser),
            .make(2, app: "Mail", title: "Inbox", frame: mail),
            .make(3, app: "Notes", title: "Notes", frame: notes),
        ])
    }

    @Test func applyingASavedLayoutPutsEveryWindowBack() {
        let mac = deskMac()
        let otto = Otto(mac: mac, storage: FakeStorage())
        #expect(otto.handle(.saveLayout("Desk", replace: false)).kind == .done)

        mac.windows[0].frame = CGRect(x: 500, y: 100, width: 400, height: 300)
        mac.windows[1].frame = CGRect(x: 0, y: 0, width: 800, height: 600)
        mac.windows[2].frame = CGRect(x: -500, y: -1400, width: 300, height: 300)
        let reply = otto.handle(.applyLayout("Desk"))

        #expect(reply.kind == .done)
        #expect(mac.frame(of: 1) == browser)
        #expect(mac.frame(of: 2) == mail)
        #expect(mac.frame(of: 3) == notes)
    }

    @Test func windowsFollowTheirDisplayWhenTheDisplaysAreRearranged() {
        let mac = deskMac()
        let otto = Otto(mac: mac, storage: FakeStorage())
        otto.handle(.saveLayout("Desk", replace: false))

        // The Studio Display moves from above the built-in one to its right.
        mac.displays[1].frame = CGRect(x: 1512, y: 0, width: 2560, height: 1440)
        mac.displays[1].usable = mac.displays[1].frame
        otto.handle(.applyLayout("Desk"))

        #expect(mac.frame(of: 1) == browser)
        // Mail was 678 pt in from the Studio Display's left edge and 140 pt down from its top.
        #expect(mac.frame(of: 2) == CGRect(x: 2190, y: 140, width: 1200, height: 900))
    }

    @Test func twoWindowsOfOneAppGoBackToTheirOwnSpotsByTitle() {
        let left = CGRect(x: -578, y: -1440, width: 1280, height: 1440)
        let right = CGRect(x: 702, y: -1440, width: 1280, height: 1440)
        let mac = FakeMac(windows: [
            .make(1, app: "Brave Browser", title: "Work", frame: left),
            .make(2, app: "Brave Browser", title: "Home", frame: right),
        ])
        let otto = Otto(mac: mac, storage: FakeStorage())
        otto.handle(.saveLayout("Desk", replace: false))

        // Home comes to the front and both windows move.
        mac.windows = [
            .make(2, app: "Brave Browser", title: "Home", frame: CGRect(x: 0, y: 0, width: 500, height: 500)),
            .make(1, app: "Brave Browser", title: "Work", frame: CGRect(x: 50, y: 50, width: 500, height: 500)),
        ]
        otto.handle(.applyLayout("Desk"))

        #expect(mac.frame(of: 1) == left)
        #expect(mac.frame(of: 2) == right)
    }

    @Test func windowsWhoseTitlesChangedMatchFrontToBackSoTheyDontStack() {
        let left = CGRect(x: -578, y: -1440, width: 1280, height: 1440)
        let right = CGRect(x: 702, y: -1440, width: 1280, height: 1440)
        let mac = FakeMac(windows: [
            .make(1, app: "Brave Browser", title: "Work", frame: left),
            .make(2, app: "Brave Browser", title: "Home", frame: right),
        ])
        let otto = Otto(mac: mac, storage: FakeStorage())
        otto.handle(.saveLayout("Desk", replace: false))

        mac.windows[0].title = "A new tab"
        mac.windows[1].title = "Another tab"
        otto.handle(.applyLayout("Desk"))

        #expect(mac.frame(of: 1) == left)
        #expect(mac.frame(of: 2) == right)
    }

    @Test func closedAppsAreSkippedAndWindowsNotInTheLayoutStayPut() {
        let mac = deskMac()
        let otto = Otto(mac: mac, storage: FakeStorage())
        otto.handle(.saveLayout("Desk", replace: false))

        let calculator = CGRect(x: 600, y: 300, width: 230, height: 400)
        mac.windows.removeAll { $0.app.name == "Mail" }
        mac.windows.append(.make(9, app: "Calculator", title: "Calculator", frame: calculator))
        let reply = otto.handle(.applyLayout("Desk"))

        #expect(reply.kind == .done)
        #expect(mac.frame(of: 9) == calculator)
        #expect(!mac.moves.contains { $0.0 == 9 })
    }

    @Test func minimizedAndFullScreenWindowsAreNeitherSavedNorMoved() {
        let mac = FakeMac(windows: [
            .make(1, app: "Brave Browser", title: "News", frame: browser),
            .make(2, app: "Mail", title: "Inbox", frame: mail, minimized: true),
            .make(3, app: "Notes", title: "Notes", frame: notes, fullScreen: true),
        ])
        let otto = Otto(mac: mac, storage: FakeStorage())
        otto.handle(.saveLayout("Desk", replace: false))
        mac.windows[1].isMinimized = false
        mac.windows[2].isFullScreen = false

        // Brave is now minimized and the other two are back in normal windows elsewhere.
        mac.windows[0].isMinimized = true
        mac.windows[1].frame = CGRect(x: 0, y: 0, width: 300, height: 300)
        otto.handle(.applyLayout("Desk"))

        #expect(mac.moves.isEmpty)
    }

    @Test func windowsSavedOnADisplayThatIsGoneAreSkippedAndOttoSaysWhy() {
        let mac = deskMac()
        let otto = Otto(mac: mac, storage: FakeStorage())
        otto.handle(.saveLayout("Desk", replace: false))

        mac.displays = [Desk.builtIn]
        mac.windows[0].frame = CGRect(x: 500, y: 100, width: 400, height: 300)
        let reply = otto.handle(.applyLayout("Desk"))

        #expect(mac.frame(of: 1) == browser)
        #expect(mac.moves.count == 1)
        #expect(reply.text.contains("Studio Display isn't connected"))
    }

    @Test func aWindowThatWontMoveIsNamed() {
        let mac = deskMac()
        let otto = Otto(mac: mac, storage: FakeStorage())
        otto.handle(.saveLayout("Desk", replace: false))

        mac.windows[1].frame = CGRect(x: 0, y: 0, width: 300, height: 300)
        mac.stuck = [2]
        let reply = otto.handle(.applyLayout("Desk"))

        #expect(reply.kind == .problem)
        #expect(reply.text.contains("Mail"))
    }

    @Test func aWindowThatWontShrinkIsNamedToo() {
        let mac = deskMac()
        let otto = Otto(mac: mac, storage: FakeStorage())
        otto.handle(.saveLayout("Desk", replace: false))

        mac.windows[2].frame = CGRect(x: 0, y: 0, width: 900, height: 900)
        mac.minimumSizes[3] = CGSize(width: 900, height: 900)
        let reply = otto.handle(.applyLayout("Desk"))

        #expect(reply.text.contains("Notes"))
    }

    @Test func layoutNamesIgnoreCapitals() {
        let mac = deskMac()
        let otto = Otto(mac: mac, storage: FakeStorage())
        otto.handle(.saveLayout("Desk", replace: false))
        mac.windows[0].frame = CGRect(x: 500, y: 100, width: 400, height: 300)

        #expect(otto.handle(.applyLayout("dESK")).kind == .done)
        #expect(mac.frame(of: 1) == browser)
    }

    @Test func savingUnderAnExistingNameAsksFirst() {
        let mac = deskMac()
        let storage = FakeStorage()
        let otto = Otto(mac: mac, storage: storage)
        otto.handle(.saveLayout("Desk", replace: false))
        mac.windows[0].frame = CGRect(x: 500, y: 100, width: 400, height: 300)

        let ask = otto.handle(.saveLayout("desk", replace: false))
        #expect(ask.kind == .askToReplace)
        #expect(storage.layouts.count == 1)
        #expect(storage.layouts[0].windows[0].frame == browser)

        #expect(otto.handle(.saveLayout("desk", replace: true)).kind == .done)
        #expect(storage.layouts.count == 1)
        #expect(storage.layouts[0].windows[0].frame == CGRect(x: 500, y: 100, width: 400, height: 300))
    }

    @Test(arguments: ["save", "Layouts", "grab", "clips", "plain", "paste", "snap",
                      "Snap left", "Save the day", "Clips 2", "plain on", "Layouts 2"])
    func aLayoutCantTakeACommandsName(_ name: String) {
        let storage = FakeStorage()
        let otto = Otto(mac: deskMac(), storage: storage)

        let reply = otto.handle(.saveLayout(name, replace: false))

        #expect(reply.kind == .problem)
        #expect(reply.text.contains("command"))
        #expect(storage.layouts.isEmpty)
    }

    @Test(arguments: ["Saved work", "Snapshot", "Desk", "Paste-up board"])
    func aNameThatOnlyStartsLikeACommandIsFine(_ name: String) {
        let otto = Otto(mac: deskMac(), storage: FakeStorage())

        #expect(otto.handle(.saveLayout(name, replace: false)).kind == .done)
    }

    @Test func anEmptyNameIsRefused() {
        let storage = FakeStorage()
        let otto = Otto(mac: deskMac(), storage: storage)

        #expect(otto.handle(.saveLayout("   ", replace: false)).kind == .problem)
        #expect(storage.layouts.isEmpty)
    }

    @Test func layoutsSurviveARestart() {
        let mac = deskMac()
        let storage = FakeStorage()
        Otto(mac: mac, storage: storage).handle(.saveLayout("Desk", replace: false))
        mac.windows[0].frame = CGRect(x: 500, y: 100, width: 400, height: 300)

        let restarted = Otto(mac: mac, storage: storage)
        restarted.handle(.applyLayout("Desk"))

        #expect(mac.frame(of: 1) == browser)
    }

    @Test func numbersApplyTheLayoutsInTheirOrder() {
        let mac = deskMac()
        let otto = Otto(mac: mac, storage: FakeStorage())
        otto.handle(.saveLayout("Desk", replace: false))
        mac.windows[0].frame = CGRect(x: 500, y: 100, width: 400, height: 300)
        otto.handle(.saveLayout("Reading", replace: false))

        otto.handle(.applyLayoutNumber(1))
        #expect(mac.frame(of: 1) == browser)
        otto.handle(.applyLayoutNumber(2))
        #expect(mac.frame(of: 1) == CGRect(x: 500, y: 100, width: 400, height: 300))
        #expect(otto.handle(.applyLayoutNumber(3)).kind == .nothing)
    }

    @Test func listingShowsEachLayoutWithItsNumber() {
        let otto = Otto(mac: deskMac(), storage: FakeStorage())
        otto.handle(.saveLayout("Desk", replace: false))
        otto.handle(.saveLayout("Reading", replace: false))

        let reply = otto.handle(.listLayouts)

        #expect(reply.text.contains("1  Desk"))
        #expect(reply.text.contains("2  Reading"))
    }

    @Test func applyingAnUnknownNameSaysWhichLayoutsThereAre() {
        let otto = Otto(mac: deskMac(), storage: FakeStorage())
        otto.handle(.saveLayout("Desk", replace: false))

        let reply = otto.handle(.applyLayout("Kitchen"))

        #expect(reply.kind == .problem)
        #expect(reply.text.contains("Desk"))
    }

    @Test func aMinimizedWindowKeepsItsSpotFromAnotherWindowOfItsApp() {
        let mac = FakeMac(windows: [
            .make(1, app: "TextEdit", title: "Notes A", frame: CGRect(x: -578, y: -1440, width: 1280, height: 1440)),
            .make(2, app: "TextEdit", title: "Notes B", frame: CGRect(x: 181, y: 102, width: 656, height: 422)),
        ])
        let otto = Otto(mac: mac, storage: FakeStorage())
        otto.handle(.saveLayout("Desk", replace: false))

        // B is minimized and a new TextEdit window opens in front.
        let newWindow = CGRect(x: 210, y: 131, width: 656, height: 422)
        mac.windows[1].isMinimized = true
        mac.windows.insert(.make(3, app: "TextEdit", title: "Notes C", frame: newWindow), at: 0)
        otto.handle(.applyLayout("Desk"))

        #expect(mac.frame(of: 3) == newWindow)
        #expect(!mac.moves.contains { $0.0 == 2 || $0.0 == 3 })
    }
}
