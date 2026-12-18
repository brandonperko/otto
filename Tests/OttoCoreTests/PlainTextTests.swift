import Testing
@testable import OttoCore

@MainActor
struct PlainTextTests {
    /// A copy as the Mac layer reports it, with the clipboard holding the same thing.
    func copy(_ mac: FakeMac, _ text: String?, formatting: Bool = false, files: Bool = false,
              concealed: Bool = false, picture: Bool = false, richText: Bool = false,
              app: String = "com.microsoft.Word") -> Copy {
        mac.clipboard = text
        mac.clipboardHasFormatting = formatting
        mac.clipboardIsFiles = files
        return Copy(text: text, frontApp: app, isConcealed: concealed, isFiles: files, hasFormatting: formatting,
                    hasPicture: picture, hasRichText: richText)
    }

    @Test func theSwitchStartsOffAndIsRemembered() {
        let storage = FakeStorage()
        let otto = Otto(mac: FakeMac(), storage: storage)
        #expect(otto.pastesPlainText == false)

        #expect(otto.handle(.setPlainText(true)).kind == .done)

        #expect(Otto(mac: FakeMac(), storage: storage).pastesPlainText == true)
    }

    @Test func withTheSwitchOnAFormattedCopyLosesItsFormatting() {
        let mac = FakeMac()
        let otto = Otto(mac: mac, storage: FakeStorage())
        otto.handle(.setPlainText(true))

        otto.copied(copy(mac, "Quarterly total\t$4,120", formatting: true))

        #expect(mac.clipboard == "Quarterly total\t$4,120")
        #expect(mac.clipboardHasFormatting == false)
    }

    @Test func withTheSwitchOffTheCopyKeepsItsFormatting() {
        let mac = FakeMac()
        let otto = Otto(mac: mac, storage: FakeStorage())

        otto.copied(copy(mac, "Quarterly total\t$4,120", formatting: true))

        #expect(mac.clipboardHasFormatting == true)
    }

    @Test(arguments: [
        (text: "Report.pdf" as String?, files: true, concealed: false),   // files copied in Finder
        (text: nil, files: false, concealed: false),                      // a picture with no text
        (text: "hunter2", files: false, concealed: true),                 // a password manager's copy
    ])
    func theSwitchNeverTouchesFilesPicturesOrPrivateCopies(_ text: String?, _ files: Bool, _ concealed: Bool) {
        let mac = FakeMac()
        let otto = Otto(mac: mac, storage: FakeStorage())
        otto.handle(.setPlainText(true))

        otto.copied(copy(mac, text, formatting: true, files: files, concealed: concealed))

        #expect(mac.clipboardHasFormatting == true)
    }

    @Test func aPictureCarryingALinkOrAPlaceholderKeepsThePicture() {
        let mac = FakeMac()
        let otto = Otto(mac: mac, storage: FakeStorage())
        otto.handle(.setPlainText(true))

        // A browser's Copy Image: the picture plus its address as text.
        otto.copied(copy(mac, "https://example.com/cat.png", formatting: true, picture: true, app: "com.apple.Safari"))
        #expect(mac.clipboardHasFormatting == true)

        // A picture copied out of a Word document: rich text holding only the picture's placeholder.
        otto.copied(copy(mac, "\u{FFFC}", formatting: true, picture: true, richText: true))
        #expect(mac.clipboardHasFormatting == true)
    }

    @Test func wordTextWithAPictureOfItselfStillLosesItsFormatting() {
        // Word and Excel add a picture of the selection to every copy, beside the rich text.
        let mac = FakeMac()
        let otto = Otto(mac: mac, storage: FakeStorage())
        otto.handle(.setPlainText(true))

        otto.copied(copy(mac, "Quarterly total\t$4,120", formatting: true, picture: true, richText: true))

        #expect(mac.clipboard == "Quarterly total\t$4,120")
        #expect(mac.clipboardHasFormatting == false)
    }

    @Test func pastingPlainOnceLeavesTheOriginalOnTheClipboard() {
        let mac = FakeMac()
        let otto = Otto(mac: mac, storage: FakeStorage())
        _ = copy(mac, "Café Lumière, 4 Rue Oberkampf", formatting: true)

        let reply = otto.handle(.pastePlain)

        #expect(reply.kind == .done)
        #expect(mac.pastedOnce == ["Café Lumière, 4 Rue Oberkampf"])
        #expect(mac.clipboardHasFormatting == true)
    }

    @Test(arguments: [(text: nil as String?, files: false), (text: "Report.pdf", files: true), (text: " \n", files: false)])
    func withNothingToPasteAsTextNothingHappens(_ text: String?, _ files: Bool) {
        let mac = FakeMac()
        let otto = Otto(mac: mac, storage: FakeStorage())
        _ = copy(mac, text, files: files)

        #expect(otto.handle(.pastePlain).kind == .nothing)
        #expect(mac.pastedOnce.isEmpty)
    }

    @Test func ottoPastePrintsTheClipboardAsPlainText() {
        let mac = FakeMac()
        let otto = Otto(mac: mac, storage: FakeStorage())
        _ = copy(mac, "line one\nline two", formatting: true)

        #expect(otto.handle(.printPlain) == Reply(.done, "line one\nline two"))
    }

    @Test func theCommands() {
        #expect(Command.parse(["plain", "on"]) == .request(.setPlainText(true)))
        #expect(Command.parse(["plain", "OFF"]) == .request(.setPlainText(false)))
        #expect(Command.parse(["paste"]) == .request(.printPlain))
        if case .usage = Command.parse(["plain"]) {} else { Issue.record("expected usage") }
    }
}
