import Foundation

/// How the `otto` command and the app talk: one JSON request, one JSON reply, over a local message port
/// that only exists inside this login on this Mac.
public enum Wire {
    public static let bundleID = "com.brandonperko.otto"
    public static let portName = "com.brandonperko.otto.commands"

    public static func encode(_ request: Request) -> Data { (try? JSONEncoder().encode(request)) ?? Data() }
    public static func encode(_ reply: Reply) -> Data { (try? JSONEncoder().encode(reply)) ?? Data() }
    public static func request(from data: Data) -> Request? { try? JSONDecoder().decode(Request.self, from: data) }
    public static func reply(from data: Data) -> Reply? { try? JSONDecoder().decode(Reply.self, from: data) }
}
