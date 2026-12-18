import AppKit
import ApplicationServices

/// The macOS permissions Otto needs. Brandon turns them on himself; Otto only says which and opens the page.
///
/// Since macOS 27.3, Accessibility can be given for every app ("Override System Protections") or for chosen apps
/// only. Otto moves windows of every app, so it checks for the first and tells the difference.
@MainActor
enum Permissions {
    enum Access { case everyApp, chosenApps, off }

    static var accessibilityAccess: Access {
        if AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionTargetBundleIdentifier: kAXTrustedCheckTargetAllApplications] as CFDictionary) {
            return .everyApp
        }
        return AXIsProcessTrusted() ? .chosenApps : .off
    }

    /// Otto can control at least some apps.
    static var accessibility: Bool { AXIsProcessTrusted() }

    static var accessibilityDescription: String {
        switch accessibilityAccess {
        case .everyApp: "on for every app"
        case .chosenApps: "on for chosen apps only, so windows of other apps won't move (choose Override System Protections to fix)"
        case .off: "off (turn it on in System Settings → Privacy & Security → System & App Protection Override)"
        }
    }

    static func openAccessibilitySettings() {
        // Asking once puts Otto in the list, so there is a switch to turn on.
        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": false] as CFDictionary)
        open("x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
    }

    /// Otto may read the screen, for text grab.
    static var screenRecording: Bool { CGPreflightScreenCaptureAccess() }

    static var screenRecordingDescription: String {
        screenRecording ? "on" : "off (text grab needs it: System Settings → Privacy & Security → Screen & System Audio Recording)"
    }

    static func openScreenRecordingSettings() {
        // Asking once puts Otto in the list, so there is a switch to turn on.
        _ = CGRequestScreenCaptureAccess()
        open("x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")
    }

    static func openPasteSettings() {
        open("x-apple.systempreferences:com.apple.preference.security?Privacy_Pasteboard")
    }

    private static func open(_ address: String) {
        if let url = URL(string: address) { NSWorkspace.shared.open(url) }
    }
}
