//
//  GameInputRelay.swift
//  OmniRetro
//
//  Carries pad presses from the SwiftUI pad to the web view's coordinator.
//

import SwiftUI

@Observable
final class GameInputRelay {
    @ObservationIgnored private var send: ((String, Bool) -> Void)?
    @ObservationIgnored private var run: ((String) -> Void)?

    func attach(
        send: @escaping (String, Bool) -> Void,
        run: @escaping (String) -> Void
    ) {
        self.send = send
        self.run = run
    }

    func detach() {
        send = nil
        run = nil
    }

    func press(_ control: PadControl, down: Bool) {
        send?(control.key, down)
    }

    func evaluate(_ js: String) {
        run?(js)
    }

    /// Saves a state by clicking the core's own save control.
    func saveState() {
        evaluate("window.omniSaveState && window.omniSaveState();")
    }

    func togglePause() {
        evaluate("window.omniPause && window.omniPause();")
    }

    func startGame() {
        evaluate("window.omniStart && window.omniStart();")
    }
}