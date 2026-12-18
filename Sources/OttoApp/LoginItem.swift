import AppKit
import ServiceManagement

/// "Start at login", through macOS's own login items. The first time, macOS may ask Brandon to allow it in
/// System Settings → General → Login Items & Extensions.
@MainActor
enum LoginItem {
    static var isOn: Bool { SMAppService.mainApp.status == .enabled }

    static var needsApproval: Bool { SMAppService.mainApp.status == .requiresApproval }

    /// Turns it on or off and says what happened.
    static func set(_ on: Bool) -> String {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            return on ? "Otto couldn't add itself to the login items." : "Otto couldn't remove itself from the login items."
        }
        if on, needsApproval {
            SMAppService.openSystemSettingsLoginItems()
            return "Allow Otto in System Settings → General → Login Items & Extensions to finish."
        }
        return on ? "Otto will start when you log in." : "Otto won't start at login."
    }
}
