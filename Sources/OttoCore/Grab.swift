import CoreGraphics

/// A piece of text macOS read in a grabbed picture, and where it was: fractions of the picture, top-left first.
/// macOS reads a line at a time, but a line split into columns, like a price beside its label, comes as several pieces.
public struct RecognizedText: Equatable, Sendable {
    public var text: String
    public var box: CGRect

    public init(text: String, box: CGRect) {
        self.text = text
        self.box = box
    }
}

extension Otto {
    func startGrab() -> Reply {
        guard mac.canReadScreen else { return .needsScreenRecording }
        mac.beginTextGrab()
        return Reply(.done, "Drag a box around the text. Escape backs out.")
    }

    /// What macOS read in the box. The text goes on the clipboard line by line, top to bottom; with none, the clipboard
    /// keeps what it had. Neither the reply nor anything else holds on to the text.
    public func grabbed(_ pieces: [RecognizedText]) -> Reply {
        let lines = Self.lines(from: pieces)
        guard !lines.isEmpty else { return Reply(.nothing, "No text found.") }
        let text = lines.joined(separator: "\n")
        mac.putOnClipboard(text)
        // A grab counts as a copy.
        remember(text)
        return Reply(.done, lines.count == 1 ? "Copied 1 line." : "Copied \(lines.count) lines.")
    }

    /// Pieces that sit mostly side by side make one line, joined left to right.
    static func lines(from pieces: [RecognizedText]) -> [String] {
        var lines: [[RecognizedText]] = []
        for piece in pieces.sorted(by: { $0.box.midY < $1.box.midY }) {
            if piece.text.allSatisfy(\.isWhitespace) { continue }
            if let last = lines.last, let first = last.first, sameLine(first.box, piece.box) {
                lines[lines.count - 1].append(piece)
            } else {
                lines.append([piece])
            }
        }
        return lines.map { line in
            line.sorted { $0.box.minX < $1.box.minX }
                .map { $0.text.trimmingCharacters(in: .whitespaces) }
                .joined(separator: " ")
        }
    }

    private static func sameLine(_ a: CGRect, _ b: CGRect) -> Bool {
        let overlap = min(a.maxY, b.maxY) - max(a.minY, b.minY)
        return overlap >= min(a.height, b.height) / 2
    }
}
