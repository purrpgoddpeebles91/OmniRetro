//
//  OmniRetroApp.swift
//  OmniRetro
//

import SwiftUI
import SwiftData

@main
struct OmniRetroApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
        .modelContainer(for: [RetroGame.self, FantasyCart.self])
    }
}