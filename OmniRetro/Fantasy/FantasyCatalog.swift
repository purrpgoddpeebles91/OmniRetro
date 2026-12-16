//
//  FantasyCatalog.swift
//  OmniRetro
//
//  Fantasy consoles are not emulator cores. Each is its own JavaScript runtime
//  with its own API and cartridge format, so each entry records how it can
//  actually be hosted rather than pretending it is a libretro core.
//

import SwiftUI

/// How a fantasy console can be run inside this app.
enum FantasyHost: Equatable, Hashable {
    /// Runtime shipped inside the app. Works offline with no external site.
    case bundled(runtimeID: String)
    /// Official browser player, loaded in the runtime host.
    case web(url: String)
    /// Runs only as a native desktop program.
    case desktopOnly
    /// Commercial; redistribution is not permitted.
    case commercial

    var label: String {
        switch self {
        case .bundled: "Built in"
        case .web: "Web runtime"
        case .desktopOnly: "Desktop only"
        case .commercial: "Commercial"
        }
    }

    var isPlayable: Bool {
        switch self {
        case .bundled, .web: true
        case .desktopOnly, .commercial: false
        }
    }
}

struct FantasyConsole: Identifiable, Hashable {
    let id: String
    let name: String
    let author: String
    let language: String
    let display: String
    let accentHex: String
    let mark: String
    let host: FantasyHost

    var accent: Color { Color(hex: accentHex) }
}

enum FantasyCatalog {
    static let all: [FantasyConsole] = [
        FantasyConsole(id: "chip8", name: "CHIP-8", author: "Joseph Weisbecker", language: "Bytecode",
                       display: "64x32 mono", accentHex: "#4FC3A1", mark: "C8",
                       host: .bundled(runtimeID: "chip8")),

        FantasyConsole(id: "tic80", name: "TIC-80", author: "Nesbox", language: "Lua, JS, MoonScript",
                       display: "240x136", accentHex: "#F2A03D", mark: "TIC",
                       host: .web(url: "https://tic80.com/play")),
        FantasyConsole(id: "lowresnx", name: "LowRes NX", author: "Timo Kloss", language: "BASIC",
                       display: "160x128", accentHex: "#E0533F", mark: "NX",
                       host: .web(url: "https://lowresnx.inutilis.com/play.php")),
        FantasyConsole(id: "liko12", name: "LIKO-12", author: "RamiLego4Game", language: "Lua",
                       display: "192x128", accentHex: "#6C8EBF", mark: "L12",
                       host: .web(url: "https://ramilego4game.itch.io/liko12")),
        FantasyConsole(id: "quadplay", name: "Quad", author: "Casual Effects", language: "PyxlScript",
                       display: "384x224", accentHex: "#5B9BD5", mark: "Q",
                       host: .web(url: "https://morgan3d.github.io/quadplay/console/quadplay.html")),
        FantasyConsole(id: "wasm4", name: "WASM-4", author: "Bruno Garcia", language: "Any WebAssembly",
                       display: "160x160", accentHex: "#8E6BD6", mark: "W4",
                       host: .web(url: "https://wasm4.org/play")),
        FantasyConsole(id: "px8", name: "Pixel Vision 8", author: "hallucino", language: "Lua, C#",
                       display: "Configurable", accentHex: "#E0607E", mark: "PX8",
                       host: .web(url: "https://hallucino.itch.io/px8")),
        FantasyConsole(id: "pyxel", name: "Pyxel", author: "Takashi Kitao", language: "Python",
                       display: "Configurable", accentHex: "#7FC26B", mark: "PYX",
                       host: .web(url: "https://kitao.github.io/pyxel/wasm/")),
        FantasyConsole(id: "microstudio", name: "microStudio", author: "Gilles", language: "Lua, JS, Python",
                       display: "Configurable", accentHex: "#C97B4A", mark: "µS",
                       host: .web(url: "https://microstudio.dev/")),
        FantasyConsole(id: "makecode", name: "MakeCode Arcade", author: "Microsoft", language: "Blocks, TS",
                       display: "160x120", accentHex: "#4C97FF", mark: "MCA",
                       host: .web(url: "https://arcade.makecode.com/")),
        FantasyConsole(id: "bitsy", name: "Bitsy", author: "Adam Le Doux", language: "Instructions",
                       display: "128x128", accentHex: "#B07CC6", mark: "B8",
                       host: .web(url: "https://ledoux.io/bitsy/editor.html")),
        FantasyConsole(id: "puzzlescript", name: "PuzzleScript", author: "Stephen Lavelle", language: "Instructions",
                       display: "Configurable", accentHex: "#6BAF92", mark: "PS",
                       host: .web(url: "https://www.puzzlescript.net/")),
        FantasyConsole(id: "fazic", name: "FAZIC", author: "Michał Kalbarczyk", language: "BASIC",
                       display: "320x240", accentHex: "#D9A441", mark: "FZ",
                       host: .web(url: "https://fazic.fazibear.me/")),
        FantasyConsole(id: "gbbasic", name: "GameBuilder BASIC", author: "Tony Wang", language: "BASIC",
                       display: "160x144", accentHex: "#9BBF5A", mark: "GBB",
                       host: .web(url: "https://tonywang.itch.io/gbbasic")),
        FantasyConsole(id: "script8", name: "SCRIPT-8", author: "Gabriel Florit", language: "JavaScript",
                       display: "128x128", accentHex: "#E06C9F", mark: "S8",
                       host: .web(url: "https://script-8.github.io/")),
        FantasyConsole(id: "raccoon", name: "Raccoon", author: "Lutopia", language: "JavaScript",
                       display: "128x128", accentHex: "#8A9BA8", mark: "RC",
                       host: .web(url: "https://raccoon.lucien.cat/")),
        FantasyConsole(id: "nano", name: "nano Jammer", author: "Casual Effects", language: "nano",
                       display: "64x64", accentHex: "#6FA8DC", mark: "nJ",
                       host: .web(url: "https://morgan3d.github.io/nano/")),
        FantasyConsole(id: "microw8", name: "MicroW8", author: "exoticorn", language: "WebAssembly",
                       display: "320x240", accentHex: "#B5838D", mark: "µW8",
                       host: .web(url: "https://exoticorn.github.io/microw8/")),
        FantasyConsole(id: "octo", name: "Octo (CHIP-8)", author: "John Earnest", language: "Assembly",
                       display: "128x64", accentHex: "#88C0A8", mark: "OCT",
                       host: .web(url: "https://johnearnest.github.io/Octo/")),
        FantasyConsole(id: "varvara", name: "Varvara / Uxn", author: "Hundred Rabbits", language: "Uxntal",
                       display: "Configurable", accentHex: "#C9A227", mark: "UXN",
                       host: .web(url: "https://wiki.xxiivv.com/site/uxn.html")),
        FantasyConsole(id: "vircon32", name: "Vircon32", author: "Carra", language: "C, Assembly",
                       display: "640x360", accentHex: "#7BB7A8", mark: "V32",
                       host: .web(url: "https://www.vircon32.com/emulatorjs/demo.html")),
        FantasyConsole(id: "meg4", name: "MEG-4", author: "bzt", language: "C, BASIC, Lua",
                       display: "320x200", accentHex: "#D08C4A", mark: "M4",
                       host: .web(url: "https://bztsrc.gitlab.io/meg4/")),
        FantasyConsole(id: "peekpoke", name: "PEEKPOKE", author: "ABA Games", language: "JavaScript",
                       display: "32x30", accentHex: "#9FA8DA", mark: "PP",
                       host: .web(url: "https://abagames.github.io/peekpoke/")),
        FantasyConsole(id: "phos", name: "Phosphor", author: "Marc Lepage", language: "Lua",
                       display: "192x128", accentHex: "#6FBF73", mark: "PH",
                       host: .web(url: "https://mlepage.github.io/phosphor/")),
        FantasyConsole(id: "preq", name: "PrequelPlay", author: "Hugo Simoes", language: "Prequel",
                       display: "Vector", accentHex: "#B39DDB", mark: "PQ",
                       host: .web(url: "https://prequel-lang.org/prequelplay/")),
        FantasyConsole(id: "py16", name: "py16", author: "ProfPlanloz", language: "Python",
                       display: "256x224", accentHex: "#7CA6C9", mark: "16",
                       host: .web(url: "https://profplanloz.github.io/py16-web-player/")),
        FantasyConsole(id: "yuki", name: "yuki-js", author: "Nik Coughlin", language: "JavaScript",
                       display: "Configurable", accentHex: "#E0A0B0", mark: "YK",
                       host: .web(url: "https://nrkn.github.io/yuki-js/")),
        FantasyConsole(id: "esp", name: "ESP LGE", author: "Igor Corax89", language: "C-like",
                       display: "128x128", accentHex: "#C97F5A", mark: "ESP",
                       host: .web(url: "https://corax89.github.io/esp8266Game/index.html")),
        FantasyConsole(id: "marm", name: "Marmmodore-1K", author: "Felipe Alfonso", language: "Assembly",
                       display: "16x16", accentHex: "#A0A0A0", mark: "1K",
                       host: .web(url: "https://js1k.com/2016-elemental/demo/2415")),
        FantasyConsole(id: "salad", name: "Saladcore", author: "VsGab", language: "Forth-like",
                       display: "128x128", accentHex: "#7FB069", mark: "SL",
                       host: .web(url: "https://vsgab.github.io/demo/salad/")),
        FantasyConsole(id: "bf74", name: "BrainFuckConsole74", author: "AndOr", language: "Brainfuck",
                       display: "16x16", accentHex: "#C77951", mark: "BF",
                       host: .web(url: "https://brainfuckconsole74.ch/")),
        FantasyConsole(id: "adv", name: "ADV", author: "atomicdude", language: "Lua, blocks",
                       display: "128x128", accentHex: "#8E7CC3", mark: "ADV",
                       host: .web(url: "https://ilikehomeassistant.github.io/adv-web/")),
        FantasyConsole(id: "lumina", name: "Lumina", author: "Artium", language: "JavaScript",
                       display: "128x128", accentHex: "#7EA8D6", mark: "LM",
                       host: .web(url: "https://github.com/artium-team/lumina")),
        FantasyConsole(id: "atto", name: "atto", author: "James Livesey", language: "BASIC",
                       display: "640x480", accentHex: "#95BFA8", mark: "AT",
                       host: .web(url: "https://jamesl.me/atto")),
        FantasyConsole(id: "zeta", name: "ZZT", author: "Potomac Computer Systems", language: "ZZT-OOP",
                       display: "80x25", accentHex: "#D4B84A", mark: "ZZT",
                       host: .web(url: "https://zeta.asie.pl/")),

        // Not runnable here, listed so the catalogue is honest rather than padded.
        FantasyConsole(id: "pico8", name: "PICO-8", author: "Lexaloffle", language: "Lua",
                       display: "128x128", accentHex: "#FF004D", mark: "P8",
                       host: .commercial),
        FantasyConsole(id: "picotron", name: "Picotron", author: "Lexaloffle", language: "Lua",
                       display: "480x270", accentHex: "#E0607E", mark: "PT",
                       host: .commercial),
        FantasyConsole(id: "voxatron", name: "Voxatron", author: "Lexaloffle", language: "Micro-scripting",
                       display: "Voxel", accentHex: "#C0524A", mark: "VX",
                       host: .commercial),
        FantasyConsole(id: "basic8", name: "BASIC8", author: "Tony Wang", language: "BASIC",
                       display: "160x128", accentHex: "#6BAF92", mark: "B8",
                       host: .commercial),
        FantasyConsole(id: "smilebasic", name: "SmileBASIC", author: "SmileBoom", language: "BASIC",
                       display: "320x240", accentHex: "#E8A33D", mark: "SMB",
                       host: .commercial),
        FantasyConsole(id: "minimicro", name: "Mini Micro", author: "Joe Strout", language: "MiniScript",
                       display: "960x640", accentHex: "#9AB87A", mark: "MM",
                       host: .commercial),
        FantasyConsole(id: "cel7", name: "cel7", author: "rxi", language: "fe (lisp)",
                       display: "Configurable", accentHex: "#A8A8A8", mark: "C7",
                       host: .desktopOnly),
        FantasyConsole(id: "ctoy", name: "CToy", author: "Anaël Seghezzi", language: "C",
                       display: "128x128", accentHex: "#8C9EAF", mark: "CT",
                       host: .desktopOnly),
        FantasyConsole(id: "drak0", name: "DRAK-0", author: "Drew Wibbenmeyer", language: "ChaiScript",
                       display: "320x240", accentHex: "#B08080", mark: "D0",
                       host: .desktopOnly),
        FantasyConsole(id: "ibniz", name: "IBNIZ", author: "viznut", language: "Instructions",
                       display: "256x256", accentHex: "#7F9E7F", mark: "IB",
                       host: .desktopOnly),
        FantasyConsole(id: "minicube", name: "Minicube64", author: "AERIFRM", language: "Assembly",
                       display: "64x64", accentHex: "#9090B0", mark: "MC",
                       host: .desktopOnly),
        FantasyConsole(id: "nibble", name: "Nibble", author: "Nibble Team", language: "Lua",
                       display: "400x240", accentHex: "#B09AC4", mark: "NB",
                       host: .desktopOnly),
        FantasyConsole(id: "svc16", name: "SVC16", author: "Jan Neuendorf", language: "Assembly",
                       display: "256x256", accentHex: "#8899AA", mark: "SVC",
                       host: .desktopOnly)
    ]

    static var playable: [FantasyConsole] { all.filter { $0.host.isPlayable } }
    static var unavailable: [FantasyConsole] { all.filter { !$0.host.isPlayable } }

    static func console(id: String) -> FantasyConsole? {
        all.first { $0.id == id }
    }
}