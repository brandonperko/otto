import Foundation
import OttoCore

// The `otto` command. It parses the words, hands the request to the running app, and prints the reply.
// It starts Otto if needed, except for bare `otto`, which only says whether Otto is running.

func send(_ request: Request) -> Reply? {
    guard let port = CFMessagePortCreateRemote(nil, Wire.portName as CFString) else { return nil }
    var answer: Unmanaged<CFData>?
    let status = CFMessagePortSendRequest(port, 0, Wire.encode(request) as CFData, 2, 30,
                                          CFRunLoopMode.defaultMode.rawValue, &answer)
    guard status == kCFMessagePortSuccess, let data = answer?.takeRetainedValue() as Data? else { return nil }
    return Wire.reply(from: data)
}

func startOtto() -> Bool {
    let open = Process()
    open.executableURL = URL(fileURLWithPath: "/usr/bin/open")
    open.arguments = ["-g", "-b", Wire.bundleID]
    guard (try? open.run()) != nil else { return false }
    open.waitUntilExit()
    return open.terminationStatus == 0
}

func finish(_ reply: Reply) -> Never {
    if reply.ok {
        print(reply.text)
        exit(0)
    }
    FileHandle.standardError.write(Data((reply.text + "\n").utf8))
    exit(1)
}

switch Command.parse(Array(CommandLine.arguments.dropFirst())) {
case .usage(let text):
    FileHandle.standardError.write(Data((text + "\n").utf8))
    exit(2)
case .request(.status):
    guard var reply = send(.status) else {
        print("Otto isn't running. Any other command starts it.\n\n" + Command.help)
        exit(1)
    }
    reply.text += "\n\n" + Command.help
    finish(reply)
case .request(let request):
    let reply = sendStartingOtto(request)
    if reply.kind == .askToReplace, case .saveLayout(let name, _) = request {
        print(reply.text + " [y/N] ", terminator: "")
        guard readLine()?.lowercased().hasPrefix("y") == true else {
            print("Kept the old one.")
            exit(0)
        }
        finish(sendStartingOtto(.saveLayout(name, replace: true)))
    }
    finish(reply)
}

func sendStartingOtto(_ request: Request) -> Reply {
    if let reply = send(request) { return reply }
    guard startOtto() else { return Reply(.problem, "Otto isn't installed in Applications.") }
    for _ in 0..<50 {
        if CFMessagePortCreateRemote(nil, Wire.portName as CFString) != nil, let reply = send(request) { return reply }
        Thread.sleep(forTimeInterval: 0.1)
    }
    return Reply(.problem, "Otto didn't start in time.")
}
