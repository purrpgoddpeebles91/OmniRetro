# OmniRetro

A multi-system retro emulator frontend for iOS, written in Swift and SwiftUI.

Every system in the app maps to a real, working core from
[EmulatorJS](https://github.com/EmulatorJS/EmulatorJS). Nothing in the system
list is decorative: if a core is not shipped by EmulatorJS, it is not in the app.

## Try it in a browser

**[Open the OmniRetro browser app](https://purrpgoddpeebles91.github.io/OmniRetro/)**

The first Pages deployment requires **Settings → Pages → Build and deployment →
Source: GitHub Actions**. Then run the `Deploy browser app to GitHub Pages`
workflow on `main`. On iPhone or iPad, open the link in Safari and choose
**Share → Add to Home Screen** to install the PWA. EmulatorJS cores load from
its CDN, so gameplay needs an internet connection.

The browser app stores imported ROMs, CHIP-8 cartridges, save states and battery
saves locally in that browser's IndexedDB. They are not uploaded or synchronized.
The web player includes keyboard, touch and standard gamepad input, fullscreen,
screen effects, and the same RetroAchievements read-only progress lookup. As in
the iOS app, achievement matching is by title and cannot unlock achievements.
Use **Settings** to save your own RetroAchievements credentials; they remain in
that browser's local storage and are not protected by the iOS Keychain.

The browser version can also run as a Node.js service. To deploy it, connect this
repository to Render and create a Blueprint from `render.yaml`; Render will give
the service its own URL. **[Deploy the Node.js host on Render](https://render.com/deploy?repo=https%3A%2F%2Fgithub.com%2Fpurrpgoddpeebles91%2FOmniRetro)**.
For local development, run `npm start` and open `http://localhost:3000`. That Node
host sends the cross-origin isolation headers needed for threaded WebAssembly
cores and provides `/healthz`. GitHub Pages cannot set those headers, so some
cores may run more slowly or lack threaded execution there. The ROMs and saves
remain in the browser in either deployment.

The fantasy tab opens vendor-hosted runtimes in a new tab; those external services
have their own availability, controls and content. CHIP-8 cartridges use `.ch8`,
`.8o`, or `.c8` files. Commercial and desktop-only catalog entries are shown as
unavailable rather than bundled.

## Install the iOS app through TestFlight

The repository includes a manually triggered `Upload iOS build to TestFlight`
workflow. TestFlight distribution requires an Apple Developer Program account,
an App Store Connect app record, a unique bundle identifier, and these GitHub
Actions secrets: `ASC_PRIVATE_KEY` (the `.p8` contents), `ASC_KEY_ID`,
`ASC_ISSUER_ID`, and `APPLE_TEAM_ID`. Change the placeholder bundle identifier
in the Xcode project to one registered to your team before running it. Then open
**Actions → Upload iOS build to TestFlight → Run workflow**. Apple must process
the upload before testers can install it.

The web app is a separate browser implementation; it does not install or replace
the signed native iOS app.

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