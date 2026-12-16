//
//  PlayerView.swift
//  OmniRetro
//

import SwiftUI
import SwiftData

struct PlayerView: View {
    let game: RetroGame
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @State private var bridge = EmulatorBridge()
    @State private var relay = GameInputRelay()
    @State private var pageURL: URL?
    @State private var port: UInt16?
    @State private var failure: String?
    @State private var chromeVisible = true
    @State private var sessionStart = Date()
    @State private var isPaused = false

    private var system: RetroSystem { game.system }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if let pageURL {
                EmulatorWebView(url: pageURL, bridge: bridge, relay: relay)
                    .ignoresSafeArea()
                    .onTapGesture { withAnimation(.easeInOut(duration: 0.2)) { chromeVisible.toggle() } }
            }

            if let failure {
                failureView(failure)
            } else if pageURL == nil {
                loadingView
            }

            if bridge.isStarted && chromeVisible && failure == nil {
                chrome
                    .transition(.opacity)
            }
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .task { await boot() }
        .onChange(of: bridge.isStarted) { _, started in
            // Auto-fade the chrome once the core is running.
            guard started else { return }
            Task {
                try? await Task.sleep(for: .seconds(2))
                if bridge.isStarted {
                    withAnimation(.easeInOut(duration: 0.3)) { chromeVisible = false }
                }
            }
        }
        .onDisappear { finishSession() }
    }

    // MARK: - Chrome

    private var chrome: some View {
        VStack {
            HStack(spacing: 12) {
                Button {
                    finishSession()
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(.ultraThinMaterial, in: Circle())
                }

                VStack(alignment: .leading, spacing: 1) {
                    Text(game.title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(system.name)
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.55))
                }

                Spacer()

                Button {
                    relay.togglePause()
                    isPaused.toggle()
                } label: {
                    Image(systemName: isPaused ? "play.fill" : "pause.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(.ultraThinMaterial, in: Circle())
                }

                Button {
                    relay.saveState()
                } label: {
                    Image(systemName: "square.and.arrow.down")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(.ultraThinMaterial, in: Circle())
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)

            Spacer()

            TouchGamepad(style: system.padStyle, accent: system.accent) { control, down in
                relay.press(control, down: down)
            }
        }
    }

    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .tint(system.accent)
            Text(failure == nil ? "Starting \(system.core) core\u{2026}" : "")
                .font(.system(size: 12))
                .foregroundStyle(RetroTheme.textTertiary)
        }
    }

    private func failureView(_ message: String) -> some View {
        VStack(spacing: 14) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 28))
                .foregroundStyle(.orange)
            Text("The core did not start")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
            Text(message)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(RetroTheme.textTertiary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Button("Close") { dismiss() }
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.black)
                .padding(.horizontal, 20)
                .padding(.vertical, 9)
                .background(system.accent, in: Capsule())
        }
    }

    // MARK: - Boot

    private func boot() async {
        let stateName = game.stateFileName ?? RomStore.stateFileName(for: game)
        let stateExists = RomStore.stateURL(forFileName: stateName).existsOnDisk
        let session = PlayerSession(
            gameID: game.id,
            title: game.title,
            core: system.core,
            controlScheme: system.controlScheme,
            romFileName: game.romFileName,
            stateFileName: stateName,
            accentHex: system.accentHex,
            padStyle: system.padStyle,
            hasState: stateExists
        )

        let boundPort: UInt16? = await withCheckedContinuation { continuation in
            LocalWebServer.shared.start { continuation.resume(returning: $0) }
        }

        guard let boundPort, let base = URL(string: "http://127.0.0.1:\(boundPort)") else {
            failure = "The local server did not start. Check that the app has file access."
            return
        }

        LocalWebServer.shared.session = session
        port = boundPort
        sessionStart = .now
        pageURL = base.appendingPathComponent("play")

        // A core that never reports in still has a usable page; surface it after a wait.
        try? await Task.sleep(for: .seconds(25))
        if !bridge.isStarted && bridge.lastError == nil && failure == nil {
            failure = "The core stopped responding while loading.\nThe ROM may need a BIOS file, or the first load timed out."
        }
    }

    private func finishSession() {
        let elapsed = Date.now.timeIntervalSince(sessionStart)
        if elapsed > 1 {
            game.playSeconds += elapsed
        }
        game.lastPlayedAt = .now
        if game.stateFileName == nil {
            let name = RomStore.stateFileName(for: game)
            if RomStore.stateURL(forFileName: name).existsOnDisk {
                game.stateFileName = name
            }
        }
        try? context.save()
        relay.detach()
        LocalWebServer.shared.session = nil
    }
}