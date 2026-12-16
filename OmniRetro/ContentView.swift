//
//  ContentView.swift
//  OmniRetro
//

import SwiftUI
import SwiftData

struct ContentView: View {
    var body: some View {
        TabView {
            LibraryView()
                .tabItem { Label("Library", systemImage: "square.grid.2x2") }

            NavigationStack {
                FantasyLibraryView()
            }
            .tabItem { Label("Fantasy", systemImage: "gamecontroller") }

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .tint(RetroTheme.textPrimary)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [RetroGame.self, FantasyCart.self], inMemory: true)
}