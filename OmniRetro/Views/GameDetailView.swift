//
//  GameDetailView.swift
//  OmniRetro
//

import SwiftUI
import SwiftData

struct GameDetailView: View {
    let game: RetroGame
    let onPlay: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var showingDelete = false

    private var system: RetroSystem { game.system }

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                artwork

                VStack(spacing: 4) {
                    Text(game.title)
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundStyle(RetroTheme.textPrimary)
                        .multilineTextAlignment(.center)
                    Text("\(system.maker) \u{00B7} \(String(system.year))")
                        .font(.system(size: 11))
                        .foregroundStyle(RetroTheme.textTertiary)
                }

                Button(action: onPlay) {
                    HStack(spacing: 7) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 12, weight: .bold))
                        Text(game.hasSaveState ? "Continue" : "Play")
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(system.accent, in: Capsule())
                }
                .padding(.horizontal, 30)

                infoCard

                AchievementsView(game: game)

                if game.hasSaveState {
                    sessionCard
                }

                Button(role: .destructive) {
                    showingDelete = true
                } label: {
                    Text("Remove from library")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.red.opacity(0.85))
                }
                .padding(.top, 6)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 20)
        }
        .background(RetroTheme.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Remove \(game.title)?", isPresented: $showingDelete, titleVisibility: .visible) {
            Button("Remove", role: .destructive) {
                RomStore.deleteFiles(for: game)
                context.delete(game)
                try? context.save()
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This deletes the game file, its save state and its battery save.")
        }
    }

    private var artwork: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(system.accent.opacity(0.10))
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(system.accent.opacity(0.20), lineWidth: 1)
            VStack(spacing: 8) {
                Text(system.mark)
                    .font(.system(size: 40, weight: .heavy, design: .rounded))
                    .foregroundStyle(system.accent)
                Text(system.core)
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundStyle(RetroTheme.textTertiary)
            }
        }
        .frame(height: 170)
        .padding(.top, 8)
    }

    private var infoCard: some View {
        VStack(spacing: 0) {
            infoRow("System", system.name)
            Divider().overlay(RetroTheme.hairline)
            infoRow("Core", system.core)
            Divider().overlay(RetroTheme.hairline)
            infoRow("Controls", controlLabel)
            Divider().overlay(RetroTheme.hairline)
            infoRow("File", (game.romFileName as NSString).pathExtension.uppercased())
            if game.playSeconds > 1 {
                Divider().overlay(RetroTheme.hairline)
                infoRow("Time played", formattedTime)
            }
        }
        .background(RetroTheme.surface, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .strokeBorder(RetroTheme.hairline, lineWidth: 1)
        )
    }

    private var sessionCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "bookmark.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(system.accent)
                Text("Save state ready")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(RetroTheme.textSecondary)
            }
            Text("Play resumes from where you left off. Saving again from the player overwrites it.")
                .font(.system(size: 10))
                .foregroundStyle(RetroTheme.textTertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(13)
        .background(RetroTheme.surface, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .strokeBorder(system.accent.opacity(0.20), lineWidth: 1)
        )
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(RetroTheme.textTertiary)
            Spacer()
            Text(value)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(RetroTheme.textPrimary)
                .lineLimit(1)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
    }

    private var controlLabel: String {
        switch system.padStyle {
        case .simple: "D-pad, 2 buttons"
        case .standard: "D-pad, 4 buttons, shoulders"
        case .sixButton: "D-pad, 6 buttons"
        case .fourFace: "D-pad, 4 buttons, shoulders"
        }
    }

    private var formattedTime: String {
        let total = Int(game.playSeconds)
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        return hours > 0 ? "\(hours)h \(minutes)m" : "\(minutes)m"
    }
}