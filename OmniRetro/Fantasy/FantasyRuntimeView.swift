//
//  FantasyRuntimeView.swift
//  OmniRetro
//
//  One host for every fantasy console. A bundled runtime is served from the
//  local server; a web runtime is loaded from its own site. Both get the same
//  pad, the same reset control and the same bezel so they feel like one app.
//

import SwiftUI
import WebKit

struct FantasySession: Equatable {
    let consoleID: String
    let title: String
    let cartFileName: String?
    let accentHex: String
}

struct FantasyRuntimeView: View {
    let console: FantasyConsole
    let cart: FantasyCart?

    @Environment(\.dismiss) private var dismiss
    @State private var pageURL: URL?
    @State private var failure: String?
    @State private var chromeVisible = true
    @State private var bridge = EmulatorBridge()
    @State private var relay = GameInputRelay()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if let pageURL {
                EmulatorWebView(url: pageURL, bridge: bridge, relay: relay)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.easeInOut(duration: 0.2)) { chromeVisible.toggle() }
                    }
            } else if let failure {
                failureView(failure)
            } else {
                ProgressView().tint(console.accent)
            }

            if chromeVisible {
                chrome
            }
        }
        .statusBarHidden(true)
        .task { boot() }
        .onDisappear { LocalWebServer.shared.fantasySession = nil }
    }

    private var chrome: some View {
        VStack {
            HStack(spacing: 12) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(.ultraThinMaterial, in: Circle())
                }

                VStack(alignment: .leading, spacing: 1) {
                    Text(cart?.title ?? console.name)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(console.host.label)
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.55))
                }

                Spacer()

                Button {
                    relay.evaluate("window.omniReset && window.omniReset();")
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(.ultraThinMaterial, in: Circle())
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)

            Spacer()

            TouchGamepad(style: .simple, accent: console.accent) { control, down in
                relay.press(control, down: down)
            }
        }
    }

    private func failureView(_ message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 26))
                .foregroundStyle(.orange)
            Text(message)
                .font(.system(size: 12))
                .foregroundStyle(RetroTheme.textTertiary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)
            Button("Close") { dismiss() }
                .font(.system(size: 13, weight: .semibold))
        }
    }

    private func boot() {
        switch console.host {
        case .bundled(let runtimeID):
            guard runtimeID == "chip8" else {
                failure = "No bundled runtime named \(runtimeID)."
                return
            }
            LocalWebServer.shared.fantasySession = FantasySession(
                consoleID: console.id,
                title: cart?.title ?? console.name,
                cartFileName: cart?.fileName,
                accentHex: console.accentHex
            )
            Task {
                let port: UInt16? = await withCheckedContinuation { c in
                    LocalWebServer.shared.start { c.resume(returning: $0) }
                }
                if let port, let base = URL(string: "http://127.0.0.1:\(port)") {
                    pageURL = base.appendingPathComponent("fantasy/chip8")
                } else {
                    failure = "The local runtime server did not start."
                }
            }

        case .web(let address):
            guard let url = URL(string: address) else {
                failure = "That runtime has no valid address."
                return
            }
            pageURL = url

        case .desktopOnly:
            failure = "\(console.name) runs only as a desktop program."

        case .commercial:
            failure = "\(console.name) is commercial software and cannot be bundled."
        }
    }
}