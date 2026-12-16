//
//  SystemBrowserView.swift
//  OmniRetro
//
//  The full system list: every core, what files it takes, and how to add a game.
//

import SwiftUI

struct SystemBrowserView: View {
    let onPick: (RetroSystem) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var family: SystemFamily?

    private var systems: [RetroSystem] {
        guard let family else { return SystemCatalog.all }
        return SystemCatalog.systems(in: family)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    filterRow

                    LazyVStack(spacing: 8) {
                        ForEach(systems) { system in
                            Button {
                                onPick(system)
                                dismiss()
                            } label: {
                                SystemRow(system: system)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Text("Cores come from EmulatorJS and run as WebAssembly inside the app. No ROMs or BIOS files are included; supply your own.")
                        .font(.system(size: 10))
                        .foregroundStyle(RetroTheme.textTertiary)
                        .padding(.top, 8)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 30)
            }
            .background(RetroTheme.background.ignoresSafeArea())
            .navigationTitle("Systems")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var filterRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterPill(title: "All", isOn: family == nil) { family = nil }
                ForEach(SystemFamily.allCases) { item in
                    FilterPill(title: item.title, isOn: family == item) { family = item }
                }
            }
        }
        .scrollClipDisabled()
    }
}

struct FilterPill: View {
    let title: String
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(isOn ? .black : RetroTheme.textSecondary)
                .padding(.horizontal, 13)
                .padding(.vertical, 7)
                .background {
                    Capsule()
                        .fill(isOn ? RetroTheme.textPrimary : RetroTheme.surfaceRaised)
                }
        }
        .buttonStyle(.plain)
    }
}

struct SystemRow: View {
    let system: RetroSystem

    var body: some View {
        HStack(spacing: 12) {
            SystemBadge(system: system, size: 40)

            VStack(alignment: .leading, spacing: 2) {
                Text(system.name)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(RetroTheme.textPrimary)
                    .lineLimit(1)
                Text("\(system.maker) \u{00B7} \(String(system.year)) \u{00B7} core \(system.core)")
                    .font(.system(size: 10))
                    .foregroundStyle(RetroTheme.textTertiary)
                    .lineLimit(1)
            }

            Spacer()

            if system.needsBIOS {
                Text("BIOS")
                    .font(.system(size: 8, weight: .bold, design: .rounded))
                    .foregroundStyle(.orange)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(Color.orange.opacity(0.14), in: Capsule())
            }

            Image(systemName: "plus.circle")
                .font(.system(size: 15))
                .foregroundStyle(RetroTheme.textTertiary)
        }
        .padding(11)
        .background(RetroTheme.surface, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .strokeBorder(RetroTheme.hairline, lineWidth: 1)
        )
    }
}