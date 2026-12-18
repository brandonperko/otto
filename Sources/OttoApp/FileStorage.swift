import Foundation
import OttoCore

/// Keeps layouts and settings in `~/Library/Application Support/Otto/`, readable only by Brandon's account.
/// The layouts file holds window titles, so it stays on this Mac: it is outside the repo and isn't synced.
@MainActor
final class FileStorage: StoragePort {
    private let folder: URL

    init() {
        folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appending(path: "Otto")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true,
                                                 attributes: [.posixPermissions: 0o700])
    }

    func loadLayouts() -> LayoutBook {
        guard let data = try? Data(contentsOf: file("layouts.json")) else { return LayoutBook() }
        if let book = try? JSONDecoder().decode(LayoutBook.self, from: data) { return book }
        // The first days' file was a bare list of layouts.
        return LayoutBook(layouts: (try? JSONDecoder().decode([Layout].self, from: data)) ?? [])
    }

    func saveLayouts(_ book: LayoutBook) { write(book, to: "layouts.json") }

    func loadSettings() -> Settings {
        guard let data = try? Data(contentsOf: file("settings.json")) else { return Settings() }
        return (try? JSONDecoder().decode(Settings.self, from: data)) ?? Settings()
    }

    func saveSettings(_ settings: Settings) { write(settings, to: "settings.json") }

    private func file(_ name: String) -> URL { folder.appending(path: name) }

    private func write(_ value: some Encodable, to name: String) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(value) else { return }
        try? data.write(to: file(name), options: [.atomic])
        try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file(name).path)
    }
}
