import Foundation
import OttoCore

/// Answers the `otto` command over a local message port. Only processes in this login on this Mac can reach it.
@MainActor
final class CommandServer {
    private static var handler: ((Request) -> Reply)?
    private var port: CFMessagePort?

    /// False if another Otto already owns the port.
    func start(handler: @escaping (Request) -> Reply) -> Bool {
        CommandServer.handler = handler
        var context = CFMessagePortContext(version: 0, info: nil, retain: nil, release: nil, copyDescription: nil)
        var shouldFree: DarwinBoolean = false
        port = CFMessagePortCreateLocal(nil, Wire.portName as CFString, { _, _, data, _ in
            // The port's run loop source is on the main run loop, so this runs on the main thread.
            let reply = MainActor.assumeIsolated { () -> Reply in
                guard let data = data as Data?, let request = Wire.request(from: data) else {
                    return Reply(.problem, "Otto didn't understand that request. Is the otto command older than the app?")
                }
                return CommandServer.handler?(request) ?? Reply(.problem, "Otto is still starting.")
            }
            return Unmanaged.passRetained(Wire.encode(reply) as CFData)
        }, &context, &shouldFree)
        guard let port else { return false }
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMessagePortCreateRunLoopSource(nil, port, 0), .commonModes)
        return true
    }
}
