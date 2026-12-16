# Design notes

## Why not one branch per console

A branch per console looks tidy and rots immediately. The cores are not edited
here — they are vendored EmulatorJS builds. Thirty-plus long-lived branches
holding one descriptor each means every real change (a new player option, a
save-state fix, an input remap) has to be applied N times and never is.

Instead, a system is one entry in `SystemCatalog.all`: a struct literal with its
core, control scheme, file extensions, accent colour, pad shape and BIOS
requirement. Adding a console is a nine-line diff in one file, reviewed in one
place, and every console benefits from every player improvement at once.

If per-core branches are genuinely wanted later, they should be generated from
the catalog (a script that emits a branch per system id), never hand-maintained.

## JIT

The request was JITStream-style JIT enabled automatically on launch. It cannot
be done. iOS has no JIT entitlement for third-party apps; `MAP_JIT` requires
either a paid developer entitlement Apple grants case by case, or a debugger
attached on every launch (what JIT-enabler tools such as AltStore's do, with a
paired computer). An installed app cannot attach a debugger to itself.

What actually delivers the speed is WebAssembly inside `WKWebView`, because
WebKit has the JIT and the core runs in WebKit's process. This is the approach
the app uses, and it is why GBA, SNES and PlayStation run near full speed.

## OTA installation

There is no static `.ipa` link that installs on "any iPhone". Every install path
requires a signature Apple accepts:

- **App Store / TestFlight** — review or invite, public distribution
- **Ad-hoc** — the device UDID must be in the provisioning profile, up to 100 devices
- **Development** — same restriction, for registered devices
- **Enterprise** — requires an org enrolled in the Enterprise program; using it
  for general public distribution violates the terms and Apple revokes the cert
- **EU alternative distribution** — notarised, requires an approved marketplace

The app therefore ships a development install link: it builds, signs and
uploads over the air, and installs on a registered iPhone from Safari. That is
the maximum iOS permits. Note also that iOS 20 does not exist as a shipping
version.

## Save states

EmulatorJS exposes `EJS_onSaveState`, which hands the page `[screenshot, state]`.
The page POSTs the bytes to the local server, which writes them under
`Documents/States`. On boot, `EJS_loadStateURL` points at the same file so the
core resumes where it stopped. Battery saves arrive through `EJS_onSaveUpdate`
and are written to `Documents/Saves`.