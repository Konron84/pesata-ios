// Pesata. Copyright (C) 2026 Konron84
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Cartella scelta dall'utente (di solito in iCloud Drive). Non serve l'entitlement iCloud:
/// il permesso arriva dal selettore di file e viene ricordato con un bookmark.
struct BackupFolder: Sendable {
    enum FolderError: LocalizedError {
        case unavailable
        var errorDescription: String? { String(localized: "La cartella del backup non è più disponibile. Sceglila di nuovo.") }
    }

    static let fileName = "Pesata backup.json"
    let bookmark: Data

    init(bookmark: Data) { self.bookmark = bookmark }

    /// `url` arriva dal selettore di file.
    init(picked url: URL) throws {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        bookmark = try url.bookmarkData()
    }

    struct Info: Sendable {
        let name: String
        let isInICloud: Bool
    }

    func info() async throws -> Info {
        try await access { folder in
            Info(name: FileManager.default.displayName(atPath: folder.path),
                 isInICloud: FileManager.default.isUbiquitousItem(at: folder))
        }
    }

    /// `nil` solo se il file non esiste; se c'è ma non si riesce a leggere (per esempio
    /// non è ancora scaricato e manca la rete) lancia un errore, così non viene sovrascritto.
    func read() async throws -> Data? {
        try await access { folder in
            do {
                return try Self.read(folder.appending(path: Self.fileName))
            } catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {
                return nil
            }
        }
    }

    func write(_ data: Data) async throws {
        try await access { folder in
            var coordination: NSError?
            var result = Result<Void, Error>.success(())
            NSFileCoordinator().coordinate(writingItemAt: folder.appending(path: Self.fileName),
                                           options: .forReplacing, error: &coordination) { url in
                result = Result { try data.write(to: url, options: .atomic) }
            }
            if let coordination { throw coordination }
            try result.get()
        }
    }

    /// File scelto a mano per il ripristino.
    static func readPicked(_ url: URL) async throws -> Data {
        try await Task.detached {
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            return try read(url)
        }.value
    }

    private static func read(_ file: URL) throws -> Data {
        var coordination: NSError?
        var result = Result<Data, Error>.failure(CocoaError(.fileReadUnknown))
        NSFileCoordinator().coordinate(readingItemAt: file, error: &coordination) { url in
            result = Result { try Data(contentsOf: url) }
        }
        if let coordination { throw coordination }
        return try result.get()
    }

    /// Fuori dal main actor: la coordinazione dei file può attendere iCloud.
    private func access<T: Sendable>(_ body: @escaping @Sendable (URL) throws -> T) async throws -> T {
        let bookmark = bookmark
        return try await Task.detached {
            var stale = false
            guard let url = try? URL(resolvingBookmarkData: bookmark, bookmarkDataIsStale: &stale),
                  // Una cartella eliminata resta raggiungibile nel cestino.
                  !url.pathComponents.contains(".Trash")
            else { throw FolderError.unavailable }
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            var isFolder: ObjCBool = false
            guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isFolder), isFolder.boolValue
            else { throw FolderError.unavailable }
            return try body(url)
        }.value
    }
}
