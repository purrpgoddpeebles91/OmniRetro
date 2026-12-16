//
//  ContentView.swift
//  OmniRetro
//

import SwiftUI
import SwiftData

struct ContentView: View {
    var body: some View {
        LibraryView()
    }
}

#Preview {
    ContentView()
        .modelContainer(for: RetroGame.self, inMemory: true)
}