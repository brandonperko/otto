// swift-tools-version: 6.2
import PackageDescription

// Otto: one small menu bar app for one Mac. See README.md for how to build, test and install.
let package = Package(
    name: "Otto",
    platforms: [.macOS("27.3")],
    targets: [
        // Every rule lives here. It knows nothing about AppKit and is tested against a pretend Mac.
        .target(name: "OttoCore"),
        // The app: the Mac layer (windows, screen, clipboard) and the ways in (shortcuts, menu, dragging, terminal).
        .executableTarget(name: "OttoApp", dependencies: ["OttoCore"]),
        // The `otto` command. It only talks to the running app.
        .executableTarget(name: "otto", dependencies: ["OttoCore"]),
        .testTarget(name: "OttoCoreTests", dependencies: ["OttoCore"]),
    ]
)
