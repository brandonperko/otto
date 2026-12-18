/// What the words after `otto` mean.
public enum Command: Equatable, Sendable {
    /// Send this to the running app.
    case request(Request)
    /// The words didn't make sense; print this.
    case usage(String)

    public static func parse(_ arguments: [String]) -> Command {
        let words = arguments.map { $0.lowercased() }
        switch words.first {
        case nil:
            return .request(.status)
        case "snap":
            guard words.count == 2, let direction = SnapDirection(rawValue: words[1]) else {
                return .usage("Say which way: " + SnapDirection.allCases.map { "otto snap \($0.rawValue)" }.joined(separator: ", "))
            }
            return .request(.snap(direction))
        case "save":
            let name = arguments.dropFirst().joined(separator: " ")
            guard !name.isEmpty else { return .usage("Say what to call it: otto save <name>") }
            return .request(.saveLayout(name, replace: false))
        case "layouts":
            return .request(.listLayouts)
        case "grab" where words.count == 1:
            return .request(.grab)
        case "plain":
            guard words.count == 2, ["on", "off"].contains(words[1]) else { return .usage("Say on or off: otto plain on") }
            return .request(.setPlainText(words[1] == "on"))
        case "paste" where words.count == 1:
            return .request(.printPlain)
        case "clips":
            guard words.count > 1 else { return .request(.listClips) }
            guard words.count == 2, let number = Int(words[1]), number > 0 else {
                return .usage("Say which copy by its number: otto clips 3")
            }
            return .request(.copyClip(number))
        default:
            return .request(.applyLayout(arguments.joined(separator: " ")))
        }
    }

    public static let help = """
        Commands:
          otto              Shows whether Otto is running, and these commands
          otto <name>       Applies the layout with that name (capitals don't matter)
          otto save <name>  Saves where the open windows are as a layout
          otto layouts      Lists the layouts
          otto snap left    Snaps the front window left: half, then two-thirds, then one-third
          otto snap right   The same on the right
          otto snap up      Fills the screen, leaving the menu bar and Dock
          otto snap down    Puts the window back where it was before snapping
          otto grab         Drag a box around text on screen to copy it
          otto clips        Lists recent copies, newest first
          otto clips 3      Copies the third one again
          otto plain on     Removes formatting from every copy (otto plain off stops)
          otto paste        Prints the clipboard as plain text
        """
}
