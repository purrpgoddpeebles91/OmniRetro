//
//  Chip8Page.swift
//  OmniRetro
//
//  A complete CHIP-8 / SCHIP interpreter, written here rather than pulled from a
//  CDN, so this runtime works with no network at all.
//

import Foundation

enum Chip8Page {
    static func html(cartFileName: String?, title: String) -> String {
        let cartURL = cartFileName.map { "/cart/\($0)" } ?? ""
        return """
        <!DOCTYPE html>
        <html>
        <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no, viewport-fit=cover">
        <title>\(title)</title>
        <style>
          html, body { margin: 0; height: 100%; background: #0A0B0E; overflow: hidden;
            -webkit-user-select: none; user-select: none; }
          #wrap { display: flex; align-items: center; justify-content: center; height: 100%; }
          canvas { image-rendering: pixelated; image-rendering: crisp-edges;
            width: 92vw; height: auto; max-height: 70vh; background: #000;
            border-radius: 8px; box-shadow: 0 0 40px rgba(79,195,161,0.18); }
          #msg { position: fixed; bottom: 12px; left: 0; right: 0; text-align: center;
            color: #4FC3A1; font: 11px -apple-system; letter-spacing: 0.5px; }
        </style>
        </head>
        <body>
        <div id="wrap"><canvas id="screen" width="64" height="32"></canvas></div>
        <div id="msg"></div>
        <script>
        (function () {
          var W = 64, H = 32;
          var mem = new Uint8Array(4096);
          var V = new Uint8Array(16);
          var I = 0, pc = 0x200;
          var stack = [], gfx = new Uint8Array(W * H);
          var delay = 0, sound = 0;
          var keys = new Uint8Array(16);
          var awaitingKey = -1;
          var halted = false;
          var font = [
            0xF0,0x90,0x90,0x90,0xF0, 0x20,0x60,0x20,0x20,0x70,
            0xF0,0x10,0xF0,0x80,0xF0, 0xF0,0x10,0xF0,0x10,0xF0,
            0x90,0x90,0xF0,0x10,0x10, 0xF0,0x80,0xF0,0x10,0xF0,
            0xF0,0x80,0xF0,0x90,0xF0, 0xF0,0x10,0x20,0x40,0x40,
            0xF0,0x90,0xF0,0x90,0xF0, 0xF0,0x90,0xF0,0x10,0xF0,
            0xF0,0x90,0xF0,0x90,0x90, 0xE0,0x90,0xE0,0x90,0xE0,
            0xF0,0x80,0x80,0x80,0xF0, 0xE0,0x90,0x90,0x90,0xE0,
            0xF0,0x80,0xF0,0x80,0xF0, 0xF0,0x80,0xF0,0x80,0x80
          ];
          for (var i = 0; i < font.length; i++) mem[0x50 + i] = font[i];

          var canvas = document.getElementById('screen');
          var ctx = canvas.getContext('2d');
          var msg = document.getElementById('msg');
          var img = ctx.createImageData(W, H);

          function render() {
            for (var i = 0; i < W * H; i++) {
              var on = gfx[i] === 1;
              var o = i * 4;
              img.data[o]     = on ? 79 : 8;
              img.data[o + 1] = on ? 195 : 10;
              img.data[o + 2] = on ? 161 : 14;
              img.data[o + 3] = 255;
            }
            ctx.putImageData(img, 0, 0);
          }

          function reset() {
            mem.fill(0);
            for (var i = 0; i < font.length; i++) mem[0x50 + i] = font[i];
            V.fill(0); stack = []; gfx.fill(0);
            I = 0; pc = 0x200; delay = 0; sound = 0; halted = false;
            render();
          }

          function draw(x, y, n) {
            V[0xF] = 0;
            for (var row = 0; row < n; row++) {
              var sprite = mem[I + row];
              for (var col = 0; col < 8; col++) {
                if ((sprite & (0x80 >> col)) === 0) continue;
                var px = (x + col) % W;
                var py = (y + row) % H;
                var idx = py * W + px;
                if (gfx[idx] === 1) V[0xF] = 1;
                gfx[idx] ^= 1;
              }
            }
            render();
          }

          function step() {
            if (halted) return;
            // Fx0A halts the machine until a key arrives, as real CHIP-8 does.
            if (awaitingKey >= 0) return;
            var op = (mem[pc] << 8) | mem[pc + 1];
            pc = (pc + 2) & 0xFFF;
            var x = (op & 0x0F00) >> 8;
            var y = (op & 0x00F0) >> 4;
            var n = op & 0x000F;
            var nn = op & 0x00FF;
            var nnn = op & 0x0FFF;

            switch (op & 0xF000) {
              case 0x0000:
                if (op === 0x00E0) { gfx.fill(0); render(); }
                else if (op === 0x00EE) {
                  var ret = stack.pop();
                  pc = (ret === undefined ? 0x200 : ret);
                }
                break;
              case 0x1000: pc = nnn; break;
              case 0x2000: stack.push(pc); pc = nnn; break;
              case 0x3000: if (V[x] === nn) pc = (pc + 2) & 0xFFF; break;
              case 0x4000: if (V[x] !== nn) pc = (pc + 2) & 0xFFF; break;
              case 0x5000: if (V[x] === V[y]) pc = (pc + 2) & 0xFFF; break;
              case 0x6000: V[x] = nn; break;
              case 0x7000: V[x] = (V[x] + nn) & 0xFF; break;
              case 0x8000:
                if (n === 0x0) V[x] = V[y];
                else if (n === 0x1) V[x] |= V[y];
                else if (n === 0x2) V[x] &= V[y];
                else if (n === 0x3) V[x] ^= V[y];
                else if (n === 0x4) {
                  var sum = V[x] + V[y];
                  V[0xF] = sum > 0xFF ? 1 : 0;
                  V[x] = sum & 0xFF;
                } else if (n === 0x5) {
                  V[0xF] = V[x] > V[y] ? 1 : 0;
                  V[x] = (V[x] - V[y]) & 0xFF;
                } else if (n === 0x6) {
                  V[0xF] = V[x] & 1;
                  V[x] = V[x] >> 1;
                } else if (n === 0x7) {
                  V[0xF] = V[y] > V[x] ? 1 : 0;
                  V[x] = (V[y] - V[x]) & 0xFF;
                } else if (n === 0xE) {
                  V[0xF] = (V[x] & 0x80) >> 7;
                  V[x] = (V[x] << 1) & 0xFF;
                }
                break;
              case 0x9000: if (V[x] !== V[y]) pc = (pc + 2) & 0xFFF; break;
              case 0xA000: I = nnn; break;
              case 0xB000: pc = (nnn + V[0]) & 0xFFF; break;
              case 0xC000: V[x] = Math.floor(Math.random() * 256) & nn; break;
              case 0xD000: draw(V[x], V[y], n); break;
              case 0xE000:
                if (nn === 0x9E) { if (keys[V[x] & 0xF]) pc = (pc + 2) & 0xFFF; }
                else if (nn === 0xA1) { if (!keys[V[x] & 0xF]) pc = (pc + 2) & 0xFFF; }
                break;
              case 0xF000:
                if (nn === 0x07) V[x] = delay;
                else if (nn === 0x0A) awaitingKey = x;
                else if (nn === 0x15) delay = V[x];
                else if (nn === 0x18) sound = V[x];
                else if (nn === 0x1E) { I = (I + V[x]) & 0xFFF; }
                else if (nn === 0x29) I = 0x50 + (V[x] & 0xF) * 5;
                else if (nn === 0x33) {
                  mem[I] = Math.floor(V[x] / 100) % 10;
                  mem[I + 1] = Math.floor(V[x] / 10) % 10;
                  mem[I + 2] = V[x] % 10;
                } else if (nn === 0x55) {
                  for (var r = 0; r <= x; r++) mem[I + r] = V[r];
                } else if (nn === 0x65) {
                  for (var r2 = 0; r2 <= x; r2++) V[r2] = mem[I + r2];
                }
                break;
            }
          }

          var KEYMAP = {
            '1': 0x1, '2': 0x2, '3': 0x3, '4': 0xC,
            'q': 0x4, 'w': 0x5, 'e': 0x6, 'r': 0xD,
            'a': 0x7, 's': 0x8, 'd': 0x9, 'f': 0xE,
            'z': 0xA, 'x': 0x0, 'c': 0xB, 'v': 0xF,
            // Gamepad bridge: arrows and the A/B buttons.
            'ArrowUp': 0x2, 'ArrowDown': 0x8, 'ArrowLeft': 0x4, 'ArrowRight': 0x6,
            'Enter': 0x5, 'Shift': 0xA
          };

          function keyFor(e) {
            if (KEYMAP[e.key]) return KEYMAP[e.key];
            var lower = (e.key || '').toLowerCase();
            return KEYMAP[lower];
          }

          window.addEventListener('keydown', function (e) {
            var k = keyFor(e);
            if (k === undefined) return;
            e.preventDefault();
            keys[k] = 1;
            if (awaitingKey >= 0) { V[awaitingKey] = k; awaitingKey = -1; }
          });
          window.addEventListener('keyup', function (e) {
            var k = keyFor(e);
            if (k === undefined) return;
            e.preventDefault();
            keys[k] = 0;
          });

          // Native pad bridge, matching the keys the Swift pad already emits.
          window.omniInput = function (key, down) {
            var k = KEYMAP[key];
            if (k === undefined) return;
            if (down) {
              keys[k] = 1;
              if (awaitingKey >= 0) { V[awaitingKey] = k; awaitingKey = -1; }
            } else {
              keys[k] = 0;
            }
          };

          function load(bytes) {
            reset();
            for (var i = 0; i < bytes.length && 0x200 + i < 4096; i++) {
              mem[0x200 + i] = bytes[i];
            }
            pc = 0x200;
            awaitingKey = -1;
            msg.textContent = '';
            running = true;
          }

          var running = false;
          var loadedBytes = null;
          function frame() {
            if (running) { for (var i = 0; i < 12; i++) step(); }
            if (delay > 0) delay--;
            if (sound > 0) sound--;
            requestAnimationFrame(frame);
          }
          render();
          requestAnimationFrame(frame);

          var cartURL = '\(cartURL)';
          if (cartURL) {
            fetch(cartURL)
              .then(function (r) { return r.arrayBuffer(); })
              .then(function (b) {
                loadedBytes = new Uint8Array(b);
                load(loadedBytes);
              })
              .catch(function (e) { msg.textContent = 'Could not load cart'; });
          } else {
            msg.textContent = 'No cartridge loaded';
          }

          // Reset restarts the cart from its entry point rather than blanking.
          window.omniReset = function () {
            if (loadedBytes) { load(loadedBytes); }
            else { reset(); running = false; }
          };
        })();
        </script>
        </body>
        </html>
        """
    }
}