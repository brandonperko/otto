import CoreGraphics
import Testing
@testable import OttoCore

/// Pieces of text macOS read in a grabbed box. Boxes are fractions of the picture, top-left first.
@MainActor
struct GrabTests {
    func piece(_ text: String, x: CGFloat, y: CGFloat, width: CGFloat = 0.3, height: CGFloat = 0.1) -> RecognizedText {
        RecognizedText(text: text, box: CGRect(x: x, y: y, width: width, height: height))
    }

    @Test func linesGoOnTheClipboardTopToBottomWithTheirLineBreaks() {
        let mac = FakeMac()
        let otto = Otto(mac: mac, storage: FakeStorage())

        // macOS doesn't promise an order.
        let reply = otto.grabbed([
            piece("Springfield, IL 62701", x: 0.05, y: 0.45),
            piece("Ada Lovelace", x: 0.05, y: 0.05),
            piece("12 Analytical Way", x: 0.05, y: 0.25),
        ])

        #expect(reply.kind == .done)
        #expect(mac.clipboard == "Ada Lovelace\n12 Analytical Way\nSpringfield, IL 62701")
        #expect(reply.text == "Copied 3 lines.")
    }

    @Test func piecesOnOneLineJoinLeftToRight() {
        let mac = FakeMac()
        let otto = Otto(mac: mac, storage: FakeStorage())

        otto.grabbed([
            piece("$12.50", x: 0.7, y: 0.11, height: 0.08),
            piece("Lunch", x: 0.05, y: 0.1),
            piece("Coffee", x: 0.05, y: 0.3),
            piece("$3.00", x: 0.7, y: 0.31, height: 0.08),
        ])

        #expect(mac.clipboard == "Lunch $12.50\nCoffee $3.00")
    }

    @Test func noTextLeavesTheClipboardAsItWas() {
        let mac = FakeMac()
        mac.clipboard = "what Brandon copied before"
        let otto = Otto(mac: mac, storage: FakeStorage())

        let reply = otto.grabbed([piece("   ", x: 0.1, y: 0.1)])

        #expect(reply.kind == .nothing)
        #expect(reply.text == "No text found.")
        #expect(mac.clipboard == "what Brandon copied before")
    }

    @Test func aGrabStartsOnlyWithScreenRecordingOn() {
        let mac = FakeMac()
        mac.canReadScreen = false
        let otto = Otto(mac: mac, storage: FakeStorage())

        let reply = otto.handle(.grab)

        #expect(reply.kind == .needsScreenRecording)
        #expect(reply.text.contains("Privacy & Security → Screen & System Audio Recording"))
        #expect(mac.grabsStarted == 0)
    }

    @Test func aGrabStartsWithItOn() {
        let mac = FakeMac()
        let otto = Otto(mac: mac, storage: FakeStorage())

        #expect(otto.handle(.grab).kind == .done)
        #expect(mac.grabsStarted == 1)
    }

    @Test func grabIsACommand() {
        #expect(Command.parse(["grab"]) == .request(.grab))
    }
}
