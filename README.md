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
libretro cores and cannot be dropped into the registry above. Each is its own
JavaScript runtime with its own API, cartridge format and boot sequence, so they
live in `FantasyCatalog` behind a separate host contract.

There are roughly **46 fantasy consoles/computers in existence**, not 40+
runnable ones. The catalogue records all of them honestly, split by how they can
actually run:

| Host | Meaning | Count |
| --- | --- | --- |
| `bundled` | Runtime written into the app, works offline | CHIP-8 |
| `web` | Official browser player loaded in the runtime host | ~33 |
| `commercial` | Paid, redistribution forbidden (PICO-8, Picotron, BASIC8…) | 6 |
| `desktopOnly` | No web runtime exists | 7 |

Only CHIP-8 ships as a genuine built-in interpreter, because it is the one
fantasy console whose specification is small enough to implement correctly here
with no dependency on someone else's CDN. Everything in the `web` tier runs the
vendor's own runtime inside the same player shell, which is what the vendor
supports and what stays correct as their runtime updates.

Any console listed as `commercial` or `desktopOnly` says so in the UI instead of
presenting a dead button.

## RetroAchievements

`RetroAchievements.swift` talks to the Web API with the user's own username and
web API key, held in the keychain. It maps each system to its RA console id,
lists games that have achievement sets, and reads per-game progress through
`API_GetGameInfoAndUserProgress.php`.

Two limits worth stating plainly:

1. **Unlocks are read, not written.** EmulatorJS has no rcheevos integration,
   so the core never evaluates achievement memory. The app shows what the user
   has already earned and their completion, but it cannot award a new
   achievement from gameplay. Real unlocking needs rcheevos compiled into the
   core, which EmulatorJS does not ship.
2. **Matching is by title.** RA identifies games by ROM hash. The app fuzzy-
   matches title against the console's game list, which is good but not exact;
   a mismatched dump can pick the wrong set.

## Legal

No ROMs, BIOS files or copyrighted game data are included. You supply your own
dumps. EmulatorJS is GPLv3; respect that licence if you redistribute this app.