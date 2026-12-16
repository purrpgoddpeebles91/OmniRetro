//
//  EmulatorPage.swift
//  OmniRetro
//
//  Generates the page that boots EmulatorJS for the current session, and the
//  JavaScript the native layer drives it with.
//

import Foundation

enum EmulatorPage {
    /// EmulatorJS data folder. The cores are WebAssembly, served from the CDN and
    /// cached by the web view's own cache store after the first load.
    static let dataPath = "https://cdn.emulatorjs.org/stable/data/"

    static func html(for session: PlayerSession?) -> String {
        guard let session else {
            return """
            <!DOCTYPE html><html><head><meta name="viewport" content="width=device-width,initial-scale=1">
            <style>body{background:#0A0B0E;color:#999;font:14px -apple-system;display:flex;
            align-items:center;justify-content:center;height:100vh;margin:0}</style></head>
            <body>No session</body></html>
            """
        }

        return """
        <!DOCTYPE html>
        <html>
        <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no, viewport-fit=cover">
        <title>\(session.title)</title>
        <style>
          html, body {
            margin: 0; padding: 0; height: 100%; background: #000;
            overflow: hidden; -webkit-user-select: none; user-select: none;
            -webkit-touch-callout: none;
          }
          #game { width: 100vw; height: 100vh; }
          /* Hide EmulatorJS chrome: the native player draws its own. */
          .ejs_loading_text, .ejs_menu_bar, .ejs_start_button,
          .ejs_virtualGamepad_parent, .ejs_settings_parent { display: none !important; }
          canvas { image-rendering: pixelated; }
        </style>
        </head>
        <body>
        <div id="game"></div>
        <script>
          window.EJS_player = '#game';
          window.EJS_core = '\(session.core)';
          window.EJS_gameUrl = '/rom/\(encode(session.romFileName))';
          window.EJS_pathtodata = '\(dataPath)';
          window.EJS_gameName = \(jsString(session.title));
          window.EJS_gameID = \(abs(session.gameID.uuidString.hashValue % 100_000));
          window.EJS_color = '\(session.accentHex)';
          window.EJS_controlScheme = '\(session.controlScheme)';
          window.EJS_fullscreenOnLoaded = false;
          window.EJS_startOnLoaded = true;
          window.EJS_browserMode = 'mobile';
          window.EJS_volume = 0.8;
          window.EJS_language = 'en-US';
          window.EJS_disableAutoLang = true;
          window.EJS_noAutoFocus = false;
          \(session.hasState ? "window.EJS_loadStateURL = '/state/\(encode(session.stateFileName))';" : "")
          window.EJS_defaultOptions = {
            'save-state-location': 'browser',
            'shader': 'disabled'
          };
          window.EJS_Buttons = {
            playPause: false, restart: false, mute: false, settings: false,
            fullscreen: false,
            // Kept enabled so the DOM controls exist for the native save call;
            // the menu bar itself is hidden with CSS below.
            saveState: true, loadState: true,
            screenRecord: false, gamepad: false, cheat: false, volume: false,
            saveSavFiles: true, loadSavFiles: true, quickSave: false,
            quickLoad: false, screenshot: false, cacheManager: false,
            exitEmulation: false
          };

          window.omniState = { ready: false, started: false, error: null };

          window.EJS_onGameStart = function () {
            window.omniState.started = true;
            window.webkit?.messageHandlers?.omni?.postMessage({ type: 'started' });
          };
          window.EJS_ready = function () {
            window.omniState.ready = true;
            window.webkit?.messageHandlers?.omni?.postMessage({ type: 'ready' });
          };
          window.EJS_onSaveState = function (args) {
            // EmulatorJS hands back [screenshot, stateBuffer].
            try {
              var buffer = args && args[1] ? args[1] : args;
              var bytes = buffer instanceof Uint8Array ? buffer : new Uint8Array(buffer);
              fetch('/state/\(encode(session.stateFileName))', { method: 'POST', body: bytes })
                .then(function () {
                  window.webkit?.messageHandlers?.omni?.postMessage({ type: 'stateSaved' });
                })
                .catch(function (e) {
                  window.webkit?.messageHandlers?.omni?.postMessage({ type: 'error', message: 'state: ' + e });
                });
            } catch (e) {
              window.webkit?.messageHandlers?.omni?.postMessage({ type: 'error', message: 'state: ' + e });
            }
          };
          window.EJS_onSaveUpdate = function (e) {
            try {
              if (!e || !e.save) return;
              var bytes = e.save instanceof Uint8Array ? e.save : new Uint8Array(e.save);
              fetch('/save/\(encode(session.stateFileName.replacingStateWithSave))', { method: 'POST', body: bytes });
            } catch (err) {}
          };
          window.EJS_onExit = function () {
            window.webkit?.messageHandlers?.omni?.postMessage({ type: 'exit' });
          };
          window.addEventListener('error', function (e) {
            window.webkit?.messageHandlers?.omni?.postMessage({ type: 'error', message: String(e.message) });
          });

          // Native input bridge: dispatch keyboard events the core already listens for.
          window.omniInput = function (key, down) {
            try {
              var code = key === ' ' ? 'Space' : 'Key' + key.toUpperCase();
              if (['ArrowUp','ArrowDown','ArrowLeft','ArrowRight','Enter','Tab','Shift'].indexOf(key) >= 0) {
                code = key;
              }
              var event = new KeyboardEvent(down ? 'keydown' : 'keyup', {
                key: key, code: code, bubbles: true, cancelable: true
              });
              document.dispatchEvent(event);
              window.dispatchEvent(event);
            } catch (e) {}
          };

          window.omniSaveState = function () {
            try {
              var selectors = [
                '[data-ejs-tooltip="Save State"]',
                '#save_state_btn',
                '.ejs_save_state',
                '[title="Save State"]'
              ];
              for (var i = 0; i < selectors.length; i++) {
                var btn = document.querySelector(selectors[i]);
                if (btn) { btn.click(); return true; }
              }
              return false;
            } catch (e) { return false; }
          };

          window.omniPause = function () {
            try {
              var btn = document.querySelector('#play_pause_btn');
              if (btn) { btn.click(); return true; }
              return false;
            } catch (e) { return false; }
          };

          window.omniStart = function () {
            try {
              var btn = document.querySelector('.ejs_start_button');
              if (btn) { btn.click(); return true; }
              return false;
            } catch (e) { return false; }
          };
        </script>
        <script src="\(dataPath)loader.js"></script>
        </body>
        </html>
        """
    }

    private static func encode(_ value: String) -> String {
        value.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? value
    }

    private static func jsString(_ value: String) -> String {
        let escaped = value
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "'", with: "\\'")
            .replacingOccurrences(of: "\n", with: " ")
        return "'\(escaped)'"
    }
}

private extension String {
    var replacingStateWithSave: String {
        (self as NSString).deletingPathExtension + ".sav"
    }
}