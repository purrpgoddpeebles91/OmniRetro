//
//  RetroAchievements.swift
//  OmniRetro
//
//  Client for the RetroAchievements Web API. Credentials live in the keychain
//  through ApiKeyManager, never in the project.
//

import Foundation
import SwiftUI

// MARK: - Credentials

struct RACredentials: Equatable {
    var username: String
    var webAPIKey: String

    var isValid: Bool {
        !username.trimmingCharacters(in: .whitespaces).isEmpty &&
        !webAPIKey.trimmingCharacters(in: .whitespaces).isEmpty
    }

    static let usernameKey = "RETROACHIEVEMENTS_USERNAME"
    static let apiKeyName = "RETROACHIEVEMENTS_API_KEY"

    static func load() -> RACredentials? {
        guard
            let user = ApiKeyManager.shared.get(key: usernameKey),
            let key = ApiKeyManager.shared.get(key: apiKeyName),
            !user.isEmpty, !key.isEmpty
        else { return nil }
        return RACredentials(username: user, webAPIKey: key)
    }
}

// MARK: - Models

struct RAAchievement: Identifiable, Decodable, Hashable {
    let id: Int
    let title: String
    let description: String?
    let points: Int
    let badgeName: String?
    let displayOrder: Int?
    let type: String?
    let dateEarned: String?
    let dateEarnedHardcore: String?

    enum CodingKeys: String, CodingKey {
        case id = "ID"
        case title = "Title"
        case description = "Description"
        case points = "Points"
        case badgeName = "BadgeName"
        case displayOrder = "DisplayOrder"
        case type = "type"
        case dateEarned = "DateEarned"
        case dateEarnedHardcore = "DateEarnedHardcore"
    }

    var isEarned: Bool {
        dateEarned != nil || dateEarnedHardcore != nil
    }

    var badgeURL: URL? {
        guard let badgeName, !badgeName.isEmpty else { return nil }
        // Locked badges use the _lock suffix on the same name.
        let suffix = isEarned ? "" : "_lock"
        return URL(string: "https://media.retroachievements.org/Badge/\(badgeName)\(suffix).png")
    }
}

struct RAGameProgress: Decodable {
    let id: Int
    let title: String
    let consoleID: Int?
    let consoleName: String?
    let imageBoxArt: String?
    let imageIcon: String?
    let developer: String?
    let publisher: String?
    let genre: String?
    let numAchievements: Int?
    let numAwardedToUser: Int?
    let numAwardedToUserHardcore: Int?
    let userCompletion: String?
    let userCompletionHardcore: String?
    let achievements: [String: RAAchievement]?

    enum CodingKeys: String, CodingKey {
        case id = "ID"
        case title = "Title"
        case consoleID = "ConsoleID"
        case consoleName = "ConsoleName"
        case imageBoxArt = "ImageBoxArt"
        case imageIcon = "ImageIcon"
        case developer = "Developer"
        case publisher = "Publisher"
        case genre = "Genre"
        case numAchievements = "NumAchievements"
        case numAwardedToUser = "NumAwardedToUser"
        case numAwardedToUserHardcore = "NumAwardedToUserHardcore"
        case userCompletion = "UserCompletion"
        case userCompletionHardcore = "UserCompletionHardcore"
        case achievements = "Achievements"
    }

    var sortedAchievements: [RAAchievement] {
        let values = achievements.map { Array($0.values) } ?? []
        return values.sorted {
            ($0.displayOrder ?? 0, $0.id) < ($1.displayOrder ?? 0, $1.id)
        }
    }

    var earnedCount: Int { sortedAchievements.filter(\.isEarned).count }

    var boxArtURL: URL? {
        guard let imageBoxArt else { return nil }
        return URL(string: "https://media.retroachievements.org\(imageBoxArt)")
    }
}

/// Minimal RA game summary from the games list for a console.
struct RAGameListEntry: Decodable, Hashable {
    let id: Int
    let title: String
    let numAchievements: Int?
    let consoleID: Int?

    enum CodingKeys: String, CodingKey {
        case id = "ID"
        case title = "Title"
        case numAchievements = "NumAchievements"
        case consoleID = "ConsoleID"
    }

    enum DynamicKeys: String, CodingKey {
        case achievements = "Achievements"
    }
}

// MARK: - Errors

enum RAError: LocalizedError {
    case notConfigured
    case badResponse(Int)
    case decoding
    case network(String)

    var errorDescription: String? {
        switch self {
        case .notConfigured: "Add your RetroAchievements username and web API key."
        case .badResponse(let code): "RetroAchievements returned status \(code)."
        case .decoding: "RetroAchievements sent data this app could not read."
        case .network(let message): message
        }
    }
}

// MARK: - Client

actor RAClient {
    static let shared = RAClient()

    private let base = URL(string: "https://retroachievements.org/API")!
    private let session: URLSession
    private var cache: [String: RAGameProgress] = [:]

    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 20
        config.requestCachePolicy = .returnCacheDataElseLoad
        session = URLSession(configuration: config)
    }

    /// Maps an OmniRetro system id to RetroAchievements' console id.
    static func consoleID(forSystem systemID: String) -> Int? {
        switch systemID {
        case "gb": 4
        case "gba": 5
        case "gbc": 6
        case "nes": 7
        case "snes": 3
        case "n64": 2
        case "nds": 18
        case "segaMD": 1
        case "segaMS": 11
        case "segaGG": 15
        case "segaCD": 9
        case "sega32x": 10
        case "segaSaturn": 39
        case "psx": 12
        case "psp": 41
        case "atari2600": 25
        case "atari7800": 51
        case "atari5200": 40
        case "jaguar": 17
        case "lynx": 13
        case "vb": 28
        case "pce": 8
        case "pcfx": 49
        case "3do": 43
        case "coleco": 44
        case "ngp": 14
        case "ws": 53
        case "arcade": 27
        case "c64": 16
        case "amiga": 35
        default: nil
        }
    }

    /// Games on a console that actually have an achievement set.
    func gamesWithAchievements(
        systemID: String,
        credentials: RACredentials
    ) async throws -> [RAGameListEntry] {
        guard let consoleID = Self.consoleID(forSystem: systemID) else { return [] }
        let url = try buildURL(
            "API_GetGameList.php",
            credentials,
            extra: ["i": "1", "f": "1", "c": String(consoleID)]
        )
        var request = URLRequest(url: url)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        let data = try await fetch(request)
        return (try? JSONDecoder().decode([RAGameListEntry?].self, from: data))?
            .compactMap { $0 } ?? []
    }

    func gameProgress(
        gameID: Int,
        credentials: RACredentials
    ) async throws -> RAGameProgress {
        let cacheKey = "\(credentials.username)-\(gameID)"
        if let cached = cache[cacheKey] { return cached }

        let url = try buildURL(
            "API_GetGameInfoAndUserProgress.php",
            credentials,
            extra: ["g": String(gameID), "u": credentials.username]
        )
        var request = URLRequest(url: url)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        let data = try await fetch(request)
        guard let progress = try? JSONDecoder().decode(RAGameProgress.self, from: data) else {
            throw RAError.decoding
        }
        cache[cacheKey] = progress
        return progress
    }

    func userProfile(credentials: RACredentials) async throws -> [String: AnyDecodable] {
        let url = try buildURL("API_GetUserProfile.php", credentials,
                               extra: ["u": credentials.username])
        var request = URLRequest(url: url)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        let data = try await fetch(request)
        return (try? JSONDecoder().decode([String: AnyDecodable].self, from: data)) ?? [:]
    }

    // MARK: - Plumbing

    private var userAgent: String {
        "OmniRetro/1.0 (iOS) Integration/1.0"
    }

    private func buildURL(
        _ endpoint: String,
        _ credentials: RACredentials,
        extra: [String: String] = [:]
    ) throws -> URL {
        guard var components = URLComponents(
            url: base.appendingPathComponent(endpoint),
            resolvingAgainstBaseURL: false
        ) else { throw RAError.decoding }

        // Array form keeps the key out of any accidental string building.
        var items = [URLQueryItem(name: "z", value: credentials.username),
                     URLQueryItem(name: "y", value: credentials.webAPIKey)]
        for (key, value) in extra.sorted(by: { $0.key < $1.key }) {
            items.append(URLQueryItem(name: key, value: value))
        }
        components.queryItems = items
        guard let url = components.url else { throw RAError.decoding }
        return url
    }

    private func fetch(_ request: URLRequest) async throws -> Data {
        do {
            let (data, response) = try await session.data(for: request)
            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                throw RAError.badResponse(http.statusCode)
            }
            return data
        } catch let error as RAError {
            throw error
        } catch {
            throw RAError.network(error.localizedDescription)
        }
    }
}

/// Loose JSON value so a profile can be read without a full model.
struct AnyDecodable: Decodable {
    let value: Any

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let int = try? container.decode(Int.self) { value = int }
        else if let double = try? container.decode(Double.self) { value = double }
        else if let string = try? container.decode(String.self) { value = string }
        else if let bool = try? container.decode(Bool.self) { value = bool }
        else if let array = try? container.decode([AnyDecodable].self) { value = array.map(\.value) }
        else if let dict = try? container.decode([String: AnyDecodable].self) {
            value = dict.mapValues(\.value)
        }
        else { value = "" }
    }

    var stringValue: String {
        if let string = value as? String { return string }
        if let int = value as? Int { return String(int) }
        return ""
    }
}