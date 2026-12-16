//
//  LibraryView.swift
//  OmniRetro
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct LibraryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \RetroGame.lastPlayedAt, order: .reverse) private var games: [RetroGame]

    @State private var showingImporter = false
    @State private var importTarget: RetroSystem?
    @State private var playerGame: RetroGame?
    @State private var detailGame: RetroGame?
    @State private var importError: String?
    @State private var showingBrowser = false

    private let columns = [GridItem(.adaptive(minimum: 104), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    header

                    if games.isEmpty {
                        emptyState
                    } else {
                        recentSection
                    }

                    systemsSection
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 40)
            }
            .background(RetroTheme.background.ignoresSafeArea())
            .navigationDestination(item: $detailGame) { game in
                GameDetailView(game: game) { playerGame = game }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .fullScreenCover(item: $playerGame) { game in
            PlayerView(game: game)
                .interactiveDismissDisabled()
        }
        .sheet(isPresented: $showingBrowser) {
            SystemBrowserView { system in
                importTarget = system
                showingImporter = true
            }
        }
        .fileImporter(
            isPresented: $showingImporter,
            allowedContentTypes: importContentTypes,
            allowsMultipleSelection: true
        ) { result in
            handleImport(result)
        }
        .alert("Import failed", isPresented: .init(
            get: { importError != nil },
            set: { if !$0 { importError = nil } }
        )) {
            Button("OK") { importError = nil }
        } message: {
            Text(importError ?? "")
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("OmniRetro")
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(RetroTheme.textPrimary)
            Text("\(SystemCatalog.all.count) systems \u{00B7} \(games.count) \(games.count == 1 ? "game" : "games")")
                .font(.system(size: 12))
                .foregroundStyle(RetroTheme.textTertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }

    // MARK: - Empty state

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "opticaldiscdrive")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(RetroTheme.textTertiary)
            Text("Your library is empty")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(RetroTheme.textSecondary)
            Text("Add a ROM from Files or iCloud Drive. You supply the games \u{2014} the app ships with the cores only.")
                .font(.system(size: 12))
                .foregroundStyle(RetroTheme.textTertiary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            Button {
                showingImporter = true
            } label: {
                Text("Add games")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 11)
                    .background(RetroTheme.textPrimary, in: Capsule())
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 46)
        .background(RetroTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(RetroTheme.hairline, lineWidth: 1)
        )
    }

    // MARK: - Recent games

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Library")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(RetroTheme.textSecondary)
                Spacer()
                Button {
                    importTarget = nil
                    showingImporter = true
                } label: {
                    Label("Add", systemImage: "plus")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(RetroTheme.textSecondary)
                }
            }

            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(games) { game in
                    Button {
                        detailGame = game
                    } label: {
                        GameTile(game: game)
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button("Play") { playerGame = game }
                        Button("Delete", role: .destructive) { delete(game) }
                    }
                }
            }
        }
    }

    // MARK: - Systems

    private var systemsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Systems")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(RetroTheme.textSecondary)
                Spacer()
                Button {
                    showingBrowser = true
                } label: {
                    Text("All")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(RetroTheme.textSecondary)
                }
            }

            ForEach(SystemFamily.allCases) { family in
                let systems = SystemCatalog.systems(in: family)
                if !systems.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(family.title.uppercased())
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                            .tracking(1.1)
                            .foregroundStyle(RetroTheme.textTertiary)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(systems) { system in
                                    Button {
                                        importTarget = system
                                        showingImporter = true
                                    } label: {
                                        SystemChip(system: system)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .scrollClipDisabled()
                    }
                }
            }
        }
    }

    // MARK: - Import

    private var importContentTypes: [UTType] {
        if let target = importTarget {
            return target.extensions.compactMap { UTType(filenameExtension: $0) }
        }
        var types: [UTType] = [.data, .archive]
        for ext in Set(SystemCatalog.all.flatMap(\.extensions)) {
            if let type = UTType(filenameExtension: ext) {
                types.append(type)
            }
        }
        return Array(Set(types))
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            var failures: [String] = []
            for url in urls {
                do {
                    try ImportService.importFile(from: url, system: importTarget, into: context)
                } catch {
                    failures.append("\(url.lastPathComponent): \(error.localizedDescription)")
                }
            }
            importTarget = nil
            if !failures.isEmpty {
                importError = failures.joined(separator: "\n")
            }
        case .failure(let error):
            importError = error.localizedDescription
        }
    }

    private func delete(_ game: RetroGame) {
        RomStore.deleteFiles(for: game)
        context.delete(game)
        try? context.save()
    }
}

// MARK: - Tiles

struct GameTile: View {
    let game: RetroGame

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(game.system.accent.opacity(0.12))
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(game.system.accent.opacity(0.22), lineWidth: 1)
                Text(game.system.mark)
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                    .foregroundStyle(game.system.accent)
                if game.hasSaveState {
                    VStack {
                        HStack {
                            Spacer()
                            Image(systemName: "bookmark.fill")
                                .font(.system(size: 9))
                                .foregroundStyle(game.system.accent)
                                .padding(6)
                        }
                        Spacer()
                    }
                }
            }
            .aspectRatio(1, contentMode: .fit)

            Text(game.title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(RetroTheme.textPrimary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .frame(height: 28, alignment: .top)
        }
    }
}

struct SystemChip: View {
    let system: RetroSystem

    var body: some View {
        VStack(spacing: 7) {
            SystemBadge(system: system, size: 40)
            Text(system.mark)
                .font(.system(size: 9, weight: .semibold, design: .rounded))
                .foregroundStyle(RetroTheme.textTertiary)
        }
        .frame(width: 62)
    }
}