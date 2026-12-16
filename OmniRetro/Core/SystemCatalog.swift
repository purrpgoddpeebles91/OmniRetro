//
//  SystemCatalog.swift
//  OmniRetro
//
//  Every entry here maps to a core that EmulatorJS actually ships. Nothing is
//  listed that does not exist as a working WebAssembly build.
//

import SwiftUI

enum SystemFamily: String, CaseIterable, Identifiable {
    case handheld
    case console
    case arcade
    case computer

    var id: String { rawValue }

    var title: String {
        switch self {
        case .handheld: "Handheld"
        case .console: "Console"
        case .arcade: "Arcade"
        case .computer: "Computer"
        }
    }

    var symbol: String {
        switch self {
        case .handheld: "gamecontroller.fill"
        case .console: "tv.fill"
        case .arcade: "arcade.stick.console.fill"
        case .computer: "keyboard.fill"
        }
    }
}

enum PadStyle {
    /// D-pad, two face buttons, start and select — NES, Game Boy.
    case simple
    /// D-pad, two face buttons, two shoulders, start and select — GBA, SNES, PSX.
    case standard
    /// D-pad, six face buttons in two rows, start and mode — Genesis, Saturn.
    case sixButton
    /// D-pad, four face buttons, shoulders, start and select — Nintendo 64 and up.
    case fourFace

    var faceLabels: [String] {
        switch self {
        case .simple: ["B", "A"]
        case .standard: ["B", "A", "Y", "X"]
        case .sixButton: ["A", "B", "C", "X", "Y", "Z"]
        case .fourFace: ["B", "A", "Y", "X"]
        }
    }

    var hasShoulders: Bool { self == .standard || self == .fourFace }
}

struct RetroSystem: Identifiable, Hashable {
    /// Stable identifier, also used as the per-system accent and settings key.
    let id: String
    let name: String
    let maker: String
    let year: Int
    /// The EmulatorJS core family passed to `EJS_core`.
    let core: String
    /// The EmulatorJS control scheme passed to `EJS_controlScheme`.
    let controlScheme: String
    let extensions: [String]
    let accentHex: String
    let family: SystemFamily
    let padStyle: PadStyle
    /// Short mark drawn on the system tile.
    let mark: String
    /// Disc images need a BIOS and are much heavier to load.
    let needsBIOS: Bool

    init(
        id: String,
        name: String,
        maker: String,
        year: Int,
        core: String,
        controlScheme: String,
        extensions: [String],
        accentHex: String,
        family: SystemFamily,
        padStyle: PadStyle,
        mark: String,
        needsBIOS: Bool = false
    ) {
        self.id = id
        self.name = name
        self.maker = maker
        self.year = year
        self.core = core
        self.controlScheme = controlScheme
        self.extensions = extensions
        self.accentHex = accentHex
        self.family = family
        self.padStyle = padStyle
        self.mark = mark
        self.needsBIOS = needsBIOS
    }

    var accent: Color { Color(hex: accentHex) }
}

enum SystemCatalog {
    static let all: [RetroSystem] = [
        // Nintendo handhelds
        RetroSystem(id: "gba", name: "Game Boy Advance", maker: "Nintendo", year: 2001,
                    core: "gba", controlScheme: "gba", extensions: ["gba"],
                    accentHex: "#7B5CD6", family: .handheld, padStyle: .standard, mark: "GBA"),
        RetroSystem(id: "gb", name: "Game Boy", maker: "Nintendo", year: 1989,
                    core: "gb", controlScheme: "gb", extensions: ["gb"],
                    accentHex: "#8FA31E", family: .handheld, padStyle: .simple, mark: "GB"),
        RetroSystem(id: "gbc", name: "Game Boy Color", maker: "Nintendo", year: 1998,
                    core: "gb", controlScheme: "gb", extensions: ["gbc"],
                    accentHex: "#C79A2B", family: .handheld, padStyle: .simple, mark: "C"),
        RetroSystem(id: "nds", name: "Nintendo DS", maker: "Nintendo", year: 2004,
                    core: "nds", controlScheme: "nds", extensions: ["nds"],
                    accentHex: "#3E86C4", family: .handheld, padStyle: .standard, mark: "DS"),
        RetroSystem(id: "3ds", name: "Nintendo 3DS", maker: "Nintendo", year: 2011,
                    core: "3ds", controlScheme: "nds", extensions: ["3ds", "cia"],
                    accentHex: "#C4453E", family: .handheld, padStyle: .standard, mark: "3DS", needsBIOS: true),
        RetroSystem(id: "vb", name: "Virtual Boy", maker: "Nintendo", year: 1995,
                    core: "vb", controlScheme: "vb", extensions: ["vb"],
                    accentHex: "#B0242B", family: .handheld, padStyle: .simple, mark: "VB"),
        RetroSystem(id: "psp", name: "PlayStation Portable", maker: "Sony", year: 2004,
                    core: "psp", controlScheme: "nds", extensions: ["iso", "cso", "pbp"],
                    accentHex: "#2E4A8C", family: .handheld, padStyle: .standard, mark: "PSP"),
        RetroSystem(id: "lynx", name: "Atari Lynx", maker: "Atari", year: 1989,
                    core: "lynx", controlScheme: "lynx", extensions: ["lnx"],
                    accentHex: "#D2731F", family: .handheld, padStyle: .simple, mark: "LYX", needsBIOS: true),
        RetroSystem(id: "ngp", name: "Neo Geo Pocket", maker: "SNK", year: 1998,
                    core: "ngp", controlScheme: "gb", extensions: ["ngp", "ngc"],
                    accentHex: "#2A9D8F", family: .handheld, padStyle: .simple, mark: "NGP"),
        RetroSystem(id: "ws", name: "WonderSwan", maker: "Bandai", year: 1999,
                    core: "ws", controlScheme: "gb", extensions: ["ws", "wsc"],
                    accentHex: "#8E4A9E", family: .handheld, padStyle: .simple, mark: "WS"),

        // Nintendo home consoles
        RetroSystem(id: "nes", name: "Nintendo Entertainment System", maker: "Nintendo", year: 1983,
                    core: "nes", controlScheme: "nes", extensions: ["nes", "fds"],
                    accentHex: "#C0453C", family: .console, padStyle: .simple, mark: "NES"),
        RetroSystem(id: "snes", name: "Super Nintendo", maker: "Nintendo", year: 1990,
                    core: "snes", controlScheme: "snes", extensions: ["sfc", "smc"],
                    accentHex: "#A08BD6", family: .console, padStyle: .standard, mark: "SFC"),
        RetroSystem(id: "n64", name: "Nintendo 64", maker: "Nintendo", year: 1996,
                    core: "n64", controlScheme: "n64", extensions: ["z64", "n64", "v64"],
                    accentHex: "#2E8B57", family: .console, padStyle: .fourFace, mark: "N64"),

        // Sega
        RetroSystem(id: "segaMD", name: "Mega Drive / Genesis", maker: "Sega", year: 1988,
                    core: "segaMD", controlScheme: "segaMD", extensions: ["md", "gen", "bin"],
                    accentHex: "#2C6FB8", family: .console, padStyle: .sixButton, mark: "MD"),
        RetroSystem(id: "segaMS", name: "Master System", maker: "Sega", year: 1985,
                    core: "segaMS", controlScheme: "segaMS", extensions: ["sms"],
                    accentHex: "#3F8FC4", family: .console, padStyle: .simple, mark: "SMS"),
        RetroSystem(id: "segaGG", name: "Game Gear", maker: "Sega", year: 1990,
                    core: "segaGG", controlScheme: "segaGG", extensions: ["gg"],
                    accentHex: "#4C7A9E", family: .handheld, padStyle: .simple, mark: "GG"),
        RetroSystem(id: "segaCD", name: "Sega CD", maker: "Sega", year: 1991,
                    core: "segaCD", controlScheme: "segaCD", extensions: ["cue", "chd", "iso"],
                    accentHex: "#7A5FA8", family: .console, padStyle: .sixButton, mark: "CD", needsBIOS: true),
        RetroSystem(id: "sega32x", name: "32X", maker: "Sega", year: 1994,
                    core: "sega32x", controlScheme: "sega32x", extensions: ["32x"],
                    accentHex: "#8A6BC4", family: .console, padStyle: .sixButton, mark: "32X"),
        RetroSystem(id: "segaSaturn", name: "Saturn", maker: "Sega", year: 1994,
                    core: "segaSaturn", controlScheme: "segaSaturn", extensions: ["cue", "chd"],
                    accentHex: "#5B6E8C", family: .console, padStyle: .sixButton, mark: "SAT", needsBIOS: true),

        // Sony
        RetroSystem(id: "psx", name: "PlayStation", maker: "Sony", year: 1994,
                    core: "psx", controlScheme: "psx", extensions: ["cue", "chd", "pbp", "iso"],
                    accentHex: "#B85C3E", family: .console, padStyle: .fourFace, mark: "PS", needsBIOS: true),

        // Atari
        RetroSystem(id: "atari2600", name: "Atari 2600", maker: "Atari", year: 1977,
                    core: "atari2600", controlScheme: "atari2600", extensions: ["a26"],
                    accentHex: "#B8873A", family: .console, padStyle: .simple, mark: "2600"),
        RetroSystem(id: "atari5200", name: "Atari 5200", maker: "Atari", year: 1982,
                    core: "a5200", controlScheme: "atari5200", extensions: ["a52"],
                    accentHex: "#9E7A32", family: .console, padStyle: .simple, mark: "5200"),
        RetroSystem(id: "atari7800", name: "Atari 7800", maker: "Atari", year: 1986,
                    core: "atari7800", controlScheme: "atari7800", extensions: ["a78"],
                    accentHex: "#8C6A2A", family: .console, padStyle: .simple, mark: "7800"),
        RetroSystem(id: "jaguar", name: "Atari Jaguar", maker: "Atari", year: 1993,
                    core: "jaguar", controlScheme: "jaguar", extensions: ["j64", "jag"],
                    accentHex: "#A04A2C", family: .console, padStyle: .sixButton, mark: "JAG"),

        // Other
        RetroSystem(id: "pce", name: "PC Engine / TurboGrafx-16", maker: "NEC", year: 1987,
                    core: "pce", controlScheme: "pce", extensions: ["pce", "sgx"],
                    accentHex: "#C4573C", family: .console, padStyle: .simple, mark: "PCE"),
        RetroSystem(id: "pcfx", name: "PC-FX", maker: "NEC", year: 1994,
                    core: "pcfx", controlScheme: "pce", extensions: ["cue", "chd"],
                    accentHex: "#8C3E6A", family: .console, padStyle: .standard, mark: "FX", needsBIOS: true),
        RetroSystem(id: "3do", name: "3DO", maker: "Panasonic", year: 1993,
                    core: "3do", controlScheme: "3do", extensions: ["cue", "iso", "chd"],
                    accentHex: "#6E7B8C", family: .console, padStyle: .sixButton, mark: "3DO", needsBIOS: true),
        RetroSystem(id: "coleco", name: "ColecoVision", maker: "Coleco", year: 1982,
                    core: "coleco", controlScheme: "coleco", extensions: ["col"],
                    accentHex: "#4A7A5E", family: .console, padStyle: .simple, mark: "CV", needsBIOS: true),

        // Arcade
        RetroSystem(id: "arcade", name: "Arcade (FBNeo)", maker: "Various", year: 1971,
                    core: "arcade", controlScheme: "arcade", extensions: ["zip", "7z"],
                    accentHex: "#D4A017", family: .arcade, padStyle: .sixButton, mark: "ARC"),
        RetroSystem(id: "mame2003", name: "Arcade (MAME 2003+)", maker: "Various", year: 1971,
                    core: "mame2003", controlScheme: "mame", extensions: ["zip"],
                    accentHex: "#B08A2E", family: .arcade, padStyle: .sixButton, mark: "MAME"),

        // Computers
        RetroSystem(id: "dos", name: "MS-DOS", maker: "Microsoft", year: 1981,
                    core: "dos", controlScheme: "arcade", extensions: ["zip", "exe", "com"],
                    accentHex: "#5E7B96", family: .computer, padStyle: .fourFace, mark: "DOS"),
        RetroSystem(id: "c64", name: "Commodore 64", maker: "Commodore", year: 1982,
                    core: "c64", controlScheme: "gb", extensions: ["d64", "crt", "prg", "tap"],
                    accentHex: "#6B7FA8", family: .computer, padStyle: .simple, mark: "C64"),
        RetroSystem(id: "amiga", name: "Commodore Amiga", maker: "Commodore", year: 1985,
                    core: "amiga", controlScheme: "nes", extensions: ["adf", "ipf", "hdf"],
                    accentHex: "#4E6E9E", family: .computer, padStyle: .standard, mark: "AMI", needsBIOS: true)
    ]

    static func system(id: String) -> RetroSystem? {
        all.first { $0.id == id }
    }

    /// Detects the system from a file extension, preferring an exact system id match.
    static func system(forExtension ext: String) -> RetroSystem? {
        let lowered = ext.lowercased()
        // Ambiguous extensions (cue, iso, chd) resolve to the first console that lists them.
        return all.first { $0.extensions.contains(lowered) }
    }

    static func systems(in family: SystemFamily) -> [RetroSystem] {
        all.filter { $0.family == family }
    }

    /// Makers in display order, each with its systems, for the grouped library.
    static var groupedByMaker: [(maker: String, systems: [RetroSystem])] {
        let order = ["Nintendo", "Sony", "Sega", "Atari", "SNK", "NEC", "Bandai", "Coleco", "Panasonic", "Microsoft", "Commodore", "Various"]
        let grouped = Dictionary(grouping: all, by: \.maker)
        return order.compactMap { maker in
            guard let systems = grouped[maker], !systems.isEmpty else { return nil }
            return (maker, systems.sorted { $0.year < $1.year })
        }
    }
}