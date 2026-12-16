//
//  RomStore.swift
//  OmniRetro
//

import Foundation
import SwiftData

/// Owns the on-disk layout for ROMs, save states and battery saves.
enum RomStore {
    static var documents: URL {
        URL.documentsDirectory
    }

    static var roms: URL { folder("ROMs") }
    static var states: URL { folder("States") }
    static var saves: URL { folder("Saves") }

    private static func folder(_ name: String) -> URL {
        let url = documents.appendingPathComponent(name, isDirectory: true)
        if !FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) {
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        }
        return url
    }

    static func romURL(forFileName name: String) -> URL {
        roms.appendingPathComponent(name)
    }

    static func stateURL(forFileName name: String) -> URL {
        states.appendingPathComponent(name)
    }

    static func saveURL(forFileName name: String) -> URL {
        saves.appendingPathComponent(name)
    }

    static func stateFileName(for game: RetroGame) -> String {
        "\(game.id.uuidString).state"
    }

    static func saveFileName(for game: RetroGame) -> String {
        "\(game.id.uuidString).sav"
    }

    /// Copies a picked file into the library and returns the stored name.
    static func importROM(from source: URL, extension fallbackExtension: String) throws -> String {
        let scoped = source.startAccessingSecurityScopedResource()
        defer { if scoped { source.stopAccessingSecurityScopedResource() } }

        var ext = source.pathExtension.lowercased()
        if ext.isEmpty { ext = fallbackExtension }
        let storedName = "\(UUID().uuidString).\(ext)"
        let destination = romURL(forFileName: storedName)

        if FileManager.default.fileExists(atPath: destination.path(percentEncoded: false)) {
            try FileManager.default.removeItem(at: destination)
        }
        try FileManager.default.copyItem(at: source, to: destination)
        return storedName
    }

    static func deleteFiles(for game: RetroGame) {
        try? FileManager.default.removeItem(at: romURL(forFileName: game.romFileName))
        if let state = game.stateFileName {
            try? FileManager.default.removeItem(at: stateURL(forFileName: state))
        }
        if let battery = game.batteryFileName {
            try? FileManager.default.removeItem(at: saveURL(forFileName: battery))
        }
    }

    /// Cleans up a human title from a file name.
    static func title(fromFileName name: String) -> String {
        let base = (name as NSString).deletingPathExtension
        let cleaned = base
            .replacingOccurrences(of: "_", with: " ")
            .replacingOccurrences(of: "-", with: " ")
            .split(separator: " ")
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        // Drop common scene tagging like (USA), [!], (Rev 1) from a display title.
        let stripped = cleaned.replacingOccurrences(
            of: #"\s*[\(\[][^\)\]]*[\)\]]"#,
            with: "",
            options: .regularExpression
        )
        let final = stripped.trimmingCharacters(in: .whitespaces)
        return final.isEmpty ? cleaned : final
    }
}

struct ImportOutcome {
    let game: RetroGame
}

enum ImportError: LocalizedError {
    case unknownSystem(String)
    case emptyFile

    var errorDescription: String? {
        switch self {
        case .unknownSystem(let ext):
            "No supported system handles .\(ext) files."
        case .emptyFile:
            "That file is empty or could not be read."
        }
    }
}

enum ImportService {
    /// Imports a picked file. When `system` is nil the system is detected from the extension.
    @discardableResult
    static func importFile(
        from url: URL,
        system selected: RetroSystem?,
        into context: ModelContext
    ) throws -> RetroGame {
        let ext = url.pathExtension.lowercased()
        let system = selected ?? SystemCatalog.system(forExtension: ext)
        guard let system else { throw ImportError.unknownSystem(ext) }

        let storedName = try RomStore.importROM(from: url, extension: system.extensions.first ?? "bin")
        let storedURL = RomStore.romURL(forFileName: storedName)
        let size = (try? FileManager.default.attributesOfItem(atPath: storedURL.path(percentEncoded: false))[.size] as? Int) ?? 0
        guard size > 0 else {
            try? FileManager.default.removeItem(at: storedURL)
            throw ImportError.emptyFile
        }

        let game = RetroGame(
            title: RomStore.title(fromFileName: url.lastPathComponent),
            systemID: system.id,
            romFileName: storedName
        )
        context.insert(game)
        try? context.save()
        return game
    }
}