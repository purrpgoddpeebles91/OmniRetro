# OmniRetro

A multi-system retro emulator frontend for iOS, written in Swift and SwiftUI.

Every system in the app maps to a real, working core from
[EmulatorJS](https://github.com/EmulatorJS/EmulatorJS). Nothing in the system
list is decorative: if a core is not shipped by EmulatorJS, it is not in the app.

## How it runs

EmulatorJS cores are Emscripten builds of libretro cores, compiled to
WebAssembly. They execute inside a `WKWebView`, where WebKit's own JIT does the
compilation. This is the only way to run emulator cores at usable speed on a
non-jailbroken iOS device: iOS does not grant third-party apps a JIT
entitlement, and no build flag or runtime hook changes that. Running the cores
as WebAssembly is fully supported behaviour, not a workaround.

The app runs a small HTTP server on the loopback interface (`LocalWebServer`).
It serves the generated player page, the ROM, and the save-state endpoints at
one origin. `127.0.0.1` is treated as a secure context by WebKit, so the page
gets `SharedArrayBuffer` and threaded cores work without CORS problems. The
response also sets `Cross-Origin-Opener-Policy` and
`Cross-Origin-Embedder-Policy`, which is what cross-origin isolation requires.

## Layout

| Path | Purpose |
| --- | --- |
| `OmniRetro/Core/SystemCatalog.swift` | Every supported system, its core, control scheme, file types and accent |
| `OmniRetro/Models/RetroGame.swift` | SwiftData model for an imported game |
| `OmniRetro/Services/RomStore.swift` | ROM / state / battery-save storage and import |
| `OmniRetro/Services/LocalWebServer.swift` | Loopback HTTP server and request routing |
| `OmniRetro/Services/EmulatorPage.swift` | The generated page that boots EmulatorJS |
| `OmniRetro/Player/` | Web view host, bridge, touch gamepad, player chrome |
| `OmniRetro/Views/` | Library, system browser, game detail |

## Supported cores

Handhelds: `gba` `gb` `nds` `3ds` `vb` `psp` `lynx` `ngp` `ws`
Nintendo: `nes` `snes` `n64`
Sega: `segaMD` `segaMS` `segaGG` `segaCD` `sega32x` `segaSaturn`
Sony: `psx`
Atari: `atari2600` `a5200` `atari7800` `jaguar`
Other: `pce` `pcfx` `3do` `coleco`
Arcade: `arcade` `mame2003`
Computers: `dos` `c64` `amiga`

## Fantasy consoles are not cores

TIC-80, LIKO-12, LowRes NX, Pixel Vision 8 and similar systems are not
libretro cores and cannot be dropped into this registry. Each is its own
JavaScript runtime with its own API, cartridge format and boot sequence. They
belong behind a separate runtime contract (boot, load cart, reset, capture,
input mapping) served from the same local server, and the app will treat them
as a distinct family rather than pretending they are emulators.
See [_docs/ROADMAP-NOTES.md](_docs/ROADMAP-NOTES.md).

## Legal

No ROMs, BIOS files or copyrighted game data are included. You supply your own
dumps. EmulatorJS is GPLv3; respect that licence if you redistribute this app.