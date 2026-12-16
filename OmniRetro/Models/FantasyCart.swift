//
//  FantasyCart.swift
//  OmniRetro
//

import Foundation
import SwiftData

@Model
final class FantasyCart {
    @Attribute(.unique) var id: UUID
    var title: String
    var consoleID: String
    var fileName: String
    var importedAt: Date
    var lastPlayedAt: Date?

    init(
        id: UUID = UUID(),
        title: String,
        consoleID: String,
        fileName: String,
        importedAt: Date = .now,
        lastPlayedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.consoleID = consoleID
        self.fileName = fileName
        self.importedAt = importedAt
        self.lastPlayedAt = lastPlayedAt
    }

    var console: FantasyConsole? {
        FantasyCatalog.console(id: consoleID)
    }
}

enum CartStore {
    static var folder: URL {
        let url = RomStore.documents.appendingPathComponent("Carts", isDirectory: true)
        if !FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) {
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        }
        return url
    }

    static func url(forFileName name: String) -> URL {
        folder.appendingPathComponent(name)
    }

    static func importCart(from source: URL) throws -> String {
        let scoped = source.startAccessingSecurityScopedResource()
        defer { if scoped { source.stopAccessingSecurityScopedResource() } }

        var ext = source.pathExtension.lowercased()
        if ext.isEmpty { ext = "ch8" }
        let stored = "\(UUID().uuidString).\(ext)"
        try FileManager.default.copyItem(at: source, to: url(forFileName: stored))
        return stored
    }

    static func deleteFiles(for cart: FantasyCart) {
        try? FileManager.default.removeItem(at: url(forFileName: cart.fileName))
    }
}