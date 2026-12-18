import Testing
@testable import OttoCore

struct CommandTests {
    @Test func bareOttoAsksForStatus() {
        #expect(Command.parse([]) == .request(.status))
    }

    @Test func snapLeftIsASnapRequest() {
        #expect(Command.parse(["snap", "left"]) == .request(.snap(.left)))
        #expect(Command.parse(["Snap", "LEFT"]) == .request(.snap(.left)))
        #expect(Command.parse(["snap", "right"]) == .request(.snap(.right)))
        #expect(Command.parse(["snap", "up"]) == .request(.snap(.up)))
        #expect(Command.parse(["snap", "down"]) == .request(.snap(.down)))
    }

    @Test func snapWithoutAKnownDirectionExplainsItself() {
        guard case .usage(let text) = Command.parse(["snap", "sideways"]) else {
            Issue.record("expected a usage message")
            return
        }
        #expect(text.contains("otto snap left"))
    }

    @Test func helpListsTheCommandsThatWork() {
        #expect(Command.help.contains("otto snap left"))
    }

    @Test func aNameAppliesThatLayout() {
        #expect(Command.parse(["desk"]) == .request(.applyLayout("desk")))
        #expect(Command.parse(["my", "desk"]) == .request(.applyLayout("my desk")))
    }

    @Test func saveTakesTheRestAsTheName() {
        #expect(Command.parse(["save", "desk"]) == .request(.saveLayout("desk", replace: false)))
        #expect(Command.parse(["save", "My", "Desk"]) == .request(.saveLayout("My Desk", replace: false)))
        guard case .usage = Command.parse(["save"]) else {
            Issue.record("save needs a name")
            return
        }
    }

    @Test func layoutsListsThem() {
        #expect(Command.parse(["layouts"]) == .request(.listLayouts))
    }
}
