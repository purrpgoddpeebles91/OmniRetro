//
//  AchievementsView.swift
//  OmniRetro
//

import SwiftUI
import SwiftData

struct AchievementsView: View {
    let game: RetroGame

    @State private var credentials = RACredentials.load()
    @State private var progress: RAGameProgress?
    @State private var candidates: [RAGameListEntry] = []
    @State private var matchedGameID: Int?
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header

            if credentials == nil {
                setupPrompt
            } else if isLoading {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small).tint(game.system.accent)
                    Text("Looking up \(game.title)\u{2026}")
                        .font(.system(size: 11))
                        .foregroundStyle(RetroTheme.textTertiary)
                }
                .padding(.vertical, 6)
            } else if let progress {
                summary(progress)
                achievementList(progress)
            } else if let errorMessage {
                Text(errorMessage)
                    .font(.system(size: 11))
                    .foregroundStyle(.orange.opacity(0.9))
            } else {
                Text("No achievement set matched this file.")
                    .font(.system(size: 11))
                    .foregroundStyle(RetroTheme.textTertiary)
            }
        }
        .task { await load() }
    }

    // MARK: - Pieces

    private var header: some View {
        HStack {
            Label("Achievements", systemImage: "trophy")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(RetroTheme.textSecondary)
            Spacer()
            if let credentials {
                Text(credentials.username)
                    .font(.system(size: 10))
                    .foregroundStyle(RetroTheme.textTertiary)
            }
        }
    }

    private var setupPrompt: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Connect RetroAchievements")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(RetroTheme.textPrimary)
            Text("Add your username and web API key to see achievement progress here. Your key is stored in the keychain.")
                .font(.system(size: 10))
                .foregroundStyle(RetroTheme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RetroTheme.surface, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .strokeBorder(RetroTheme.hairline, lineWidth: 1)
        )
    }

    private func summary(_ progress: RAGameProgress) -> some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .stroke(RetroTheme.surfaceRaised, lineWidth: 5)
                Circle()
                    .trim(from: 0, to: completion(progress))
                    .stroke(game.system.accent, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("\(Int(completion(progress) * 100))")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(RetroTheme.textPrimary)
            }
            .frame(width: 52, height: 52)

            VStack(alignment: .leading, spacing: 3) {
                Text(progress.title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(RetroTheme.textPrimary)
                    .lineLimit(1)
                Text("\(progress.earnedCount) of \(progress.numAchievements ?? 0) unlocked")
                    .font(.system(size: 10))
                    .foregroundStyle(RetroTheme.textTertiary)
                if let total = progress.numAchievements, total == 0 {
                    Text("This game has no achievements yet.")
                        .font(.system(size: 10))
                        .foregroundStyle(RetroTheme.textTertiary)
                }
            }
            Spacer()
        }
    }

    private func achievementList(_ progress: RAGameProgress) -> some View {
        VStack(spacing: 6) {
            ForEach(progress.sortedAchievements.prefix(20)) { achievement in
                AchievementRow(achievement: achievement)
            }
            if progress.sortedAchievements.count > 20 {
                Text("+ \(progress.sortedAchievements.count - 20) more")
                    .font(.system(size: 10))
                    .foregroundStyle(RetroTheme.textTertiary)
                    .padding(.top, 2)
            }
        }
    }

    private func completion(_ progress: RAGameProgress) -> Double {
        let string = progress.userCompletionHardcore ?? progress.userCompletion ?? "0"
        let numeric = string.replacingOccurrences(of: "%", with: "")
        return min(max((Double(numeric) ?? 0) / 100, 0), 1)
    }

    // MARK: - Loading

    private func load() async {
        guard let credentials, progress == nil, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }

        do {
            // Find the game on this console whose title matches the ROM name.
            let list = try await RAClient.shared.gamesWithAchievements(
                systemID: game.systemID,
                credentials: credentials
            )
            candidates = list

            let normalised = Self.normalise(game.title)
            let best = list
                .filter { !($0.title.isEmpty) }
                .max { a, b in
                    Self.similarity(Self.normalise(a.title), normalised)
                    < Self.similarity(Self.normalise(b.title), normalised)
                }
            guard let best, Self.similarity(Self.normalise(best.title), normalised) > 0.55 else {
                errorMessage = nil
                return
            }
            matchedGameID = best.id
            progress = try await RAClient.shared.gameProgress(
                gameID: best.id,
                credentials: credentials
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private static func normalise(_ text: String) -> String {
        let lowered = text.lowercased()
        let stripped = lowered.replacingOccurrences(
            of: #"[^a-z0-9 ]"#,
            with: "",
            options: .regularExpression
        )
        return stripped
            .split(separator: " ")
            .filter { !["the", "a", "and", "of", "usa", "eur", "jpn"].contains(String($0)) }
            .joined(separator: " ")
    }

    /// Cheap token overlap; enough to pick the right entry from a console list.
    private static func similarity(_ a: String, _ b: String) -> Double {
        if a.isEmpty || b.isEmpty { return 0 }
        let tokensA = Set(a.split(separator: " ").map(String.init))
        let tokensB = Set(b.split(separator: " ").map(String.init))
        let shared = tokensA.intersection(tokensB).count
        let total = max(tokensA.count, tokensB.count)
        return total == 0 ? 0 : Double(shared) / Double(total)
    }
}

struct AchievementRow: View {
    let achievement: RAAchievement

    var body: some View {
        HStack(spacing: 10) {
            AsyncImage(url: achievement.badgeURL) { image in
                image.resizable().scaledToFit()
            } placeholder: {
                RoundedRectangle(cornerRadius: 6)
                    .fill(RetroTheme.surfaceRaised)
            }
            .frame(width: 32, height: 32)
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(achievement.title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(achievement.isEarned ? RetroTheme.textPrimary : RetroTheme.textSecondary)
                    .lineLimit(1)
                Text(achievement.description ?? "")
                    .font(.system(size: 9))
                    .foregroundStyle(RetroTheme.textTertiary)
                    .lineLimit(1)
            }

            Spacer()

            Text("\(achievement.points)")
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .foregroundStyle(RetroTheme.textTertiary)
        }
        .opacity(achievement.isEarned ? 1 : 0.55)
    }
}