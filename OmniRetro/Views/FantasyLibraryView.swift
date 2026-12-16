//
//  FantasyLibraryView.swift
//  OmniRetro
//
//  The fantasy console browser. Playable consoles open their runtime; the rest
//  say plainly why they cannot run here instead of failing silently.
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct FantasyLibraryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \FantasyCart.lastPlayedAt, order: .reverse) private var carts: [FantasyCart]

    @State private var activeConsole: FantasyConsole?
    @State private var activeCart: FantasyCart?
    @State private var showingImporter = false
    @State private var importConsole: FantasyConsole?
    @State private var importError: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header
                cartSection
                playableSection
                unavailableSection
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 40)
        }
        .background(RetroTheme.background.ignoresSafeArea())
        .navigationTitle("Fantasy consoles")
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(item: $activeConsole) { console in
            FantasyRuntimeView(console: console, cart: activeCart)
        }
        .fileImporter(
            isPresented: $showingImporter,
            allowedContentTypes: [.data],
            allowsMultipleSelection: false
        ) { result in
            handleImport(result)
        }
        .alert("Could not import", isPresented: .init(
            get: { importError != nil },
            set: { if !$0 { importError = nil } }
        )) {
            Button("OK") { importError = nil }
        } message: {
            Text(importError ?? "")
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("Fantasy consoles")
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundStyle(RetroTheme.textPrimary)
            Text("\(FantasyCatalog.playable.count) runnable here \u{00B7} \(FantasyCatalog.all.count) catalogued")
                .font(.system(size: 11))
                .foregroundStyle(RetroTheme.textTertiary)
        }
        .padding(.top, 6)
    }

    // MARK: - Cartridges

    private var cartSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("CARTRIDGES")
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .tracking(1.1)
                .foregroundStyle(RetroTheme.textTertiary)

            if carts.isEmpty {
                Text("Import a .ch8 cartridge to run it in the built-in CHIP-8 runtime.")
                    .font(.system(size: 11))
                    .foregroundStyle(RetroTheme.textTertiary)
            } else {
                ForEach(carts) { cart in
                    Button {
                        guard let console = cart.console, console.host.isPlayable else { return }
                        activeCart = cart
                        activeConsole = console
                    } label: {
                        HStack(spacing: 11) {
                            SystemTile(mark: cart.console?.mark ?? "?", accent: cart.console?.accent ?? .gray)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(cart.title)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(RetroTheme.textPrimary)
                                    .lineLimit(1)
                                Text(cart.console?.name ?? cart.consoleID)
                                    .font(.system(size: 10))
                                    .foregroundStyle(RetroTheme.textTertiary)
                            }
                            Spacer()
                            Image(systemName: "play.circle")
                                .font(.system(size: 16))
                                .foregroundStyle(RetroTheme.textTertiary)
                        }
                        .padding(10)
                        .background(RetroTheme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button("Delete", role: .destructive) {
                            CartStore.deleteFiles(for: cart)
                            context.delete(cart)
                            try? context.save()
                        }
                    }
                }
            }
        }
    }

    // MARK: - Playable

    private var playableSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("RUNNABLE")
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .tracking(1.1)
                .foregroundStyle(RetroTheme.textTertiary)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 108), spacing: 10)], spacing: 10) {
                ForEach(FantasyCatalog.playable) { console in
                    Button {
                        activeCart = nil
                        activeConsole = console
                    } label: {
                        FantasyTile(console: console)
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        if case .bundled = console.host {
                            Button("Import cartridge") {
                                importConsole = console
                                showingImporter = true
                            }
                        }
                    }
                }
            }
        }
    }

    private var unavailableSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("NOT RUNNABLE HERE")
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .tracking(1.1)
                .foregroundStyle(RetroTheme.textTertiary)

            Text("Commercial consoles cannot be redistributed, and desktop-only ones have no web runtime. They are listed so the catalogue is complete and honest.")
                .font(.system(size: 10))
                .foregroundStyle(RetroTheme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)

            LazyVStack(spacing: 6) {
                ForEach(FantasyCatalog.unavailable) { console in
                    HStack(spacing: 10) {
                        SystemTile(mark: console.mark, accent: console.accent, size: 30)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(console.name)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(RetroTheme.textSecondary)
                            Text("\(console.author) \u{00B7} \(console.language)")
                                .font(.system(size: 9))
                                .foregroundStyle(RetroTheme.textTertiary)
                                .lineLimit(1)
                        }
                        Spacer()
                        Text(console.host.label)
                            .font(.system(size: 8, weight: .semibold))
                            .foregroundStyle(RetroTheme.textTertiary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(RetroTheme.surfaceRaised, in: Capsule())
                    }
                    .padding(.vertical, 3)
                }
            }
        }
    }

    // MARK: - Import

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first, let console = importConsole else { return }
            do {
                let stored = try CartStore.importCart(from: url)
                let cart = FantasyCart(
                    title: RomStore.title(fromFileName: url.lastPathComponent),
                    consoleID: console.id,
                    fileName: stored
                )
                context.insert(cart)
                try? context.save()
            } catch {
                importError = error.localizedDescription
            }
            importConsole = nil
        case .failure(let error):
            importError = error.localizedDescription
        }
    }
}

// MARK: - Tiles

struct SystemTile: View {
    let mark: String
    let accent: Color
    var size: CGFloat = 38

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
            .fill(accent.opacity(0.16))
            .overlay(
                RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                    .strokeBorder(accent.opacity(0.32), lineWidth: 1)
            )
            .overlay(
                Text(mark)
                    .font(.system(size: size * 0.30, weight: .heavy, design: .rounded))
                    .foregroundStyle(accent)
                    .minimumScaleFactor(0.6)
                    .padding(2)
            )
            .frame(width: size, height: size)
    }
}

struct FantasyTile: View {
    let console: FantasyConsole

    var body: some View {
        VStack(spacing: 7) {
            SystemTile(mark: console.mark, accent: console.accent, size: 44)
            Text(console.name)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(RetroTheme.textPrimary)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .frame(height: 26, alignment: .top)
            Text(console.host.label)
                .font(.system(size: 8, weight: .semibold))
                .foregroundStyle(console.host.isPlayable ? console.accent : RetroTheme.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(RetroTheme.surface, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .strokeBorder(RetroTheme.hairline, lineWidth: 1)
        )
    }
}