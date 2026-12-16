//
//  RetroGame.swift
//  OmniRetro
//

import Foundation
import SwiftData

@Model
final class RetroGame {
    @Attribute(.unique) var id: UUID
    var title: String
    var systemID: String
    /// File name inside Documents/ROMs.
    var romFileName: String
    var importedAt: Date
    var lastPlayedAt: Date?
    /// File name inside Documents/States, holding the most recent save state.
    var stateFileName: String?
    /// File name inside Documents/Saves, holding in-game battery saves.
    var batteryFileName: String?
    var playSeconds: Double

    init(
        id: UUID = UUID(),
        title: String,
        systemID: String,
        romFileName: String,
        importedAt: Date = .now,
        lastPlayedAt: Date? = nil,
        stateFileName: String? = nil,
        batteryFileName: String? = nil,
        playSeconds: Double = 0
    ) {
        self.id = id
        self.title = title
        self.systemID = systemID
        self.romFileName = romFileName
        self.importedAt = importedAt
        self.lastPlayedAt = lastPlayedAt
        self.stateFileName = stateFileName
        self.batteryFileName = batteryFileName
        self.playSeconds = playSeconds
    }

    var system: RetroSystem {
        SystemCatalog.system(id: systemID)
            ?? RetroSystem(id: systemID, name: systemID, maker: "", year: 0, core: systemID,
                           controlScheme: systemID, extensions: [], accentHex: "#8A8A8A",
                           family: .console, padStyle: .standard, mark: "?")
    }

    var hasSaveState: Bool { stateFileName != nil }
}