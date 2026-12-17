import test from "node:test";
import assert from "node:assert/strict";
import { SYSTEMS, FANTASY, RA_CONSOLE_IDS, detectSystem } from "../web/catalog.js";

test("catalog supports the native app's core systems", () => {
  assert.equal(SYSTEMS.length, 33);
  assert.equal(detectSystem("zelda.gba")?.id, "gba");
  assert.equal(detectSystem("game.nes")?.id, "nes");
  assert.equal(detectSystem("disc.chd")?.id, "segaCD");
  assert.equal(detectSystem("unknown.rom"), null);
});

test("fantasy catalog marks only supported browser hosts runnable", () => {
  assert.equal(FANTASY.find(item => item.id === "chip8")?.playable, true);
  assert.equal(FANTASY.find(item => item.id === "pico8")?.playable, false);
  assert.equal(FANTASY.filter(item => item.playable).length, 35);
});

test("RetroAchievements mappings exist for supported native systems", () => {
  assert.equal(RA_CONSOLE_IDS.gba, 5);
  assert.equal(RA_CONSOLE_IDS.psx, 12);
  assert.equal(RA_CONSOLE_IDS.c64, 16);
  assert.equal(RA_CONSOLE_IDS.amiga, 35);
});

test("catalog keeps the native control layouts", () => {
  assert.equal(SYSTEMS.find(system => system.id === "gb")?.padStyle, "simple");
  assert.equal(SYSTEMS.find(system => system.id === "gba")?.padStyle, "standard");
  assert.equal(SYSTEMS.find(system => system.id === "psx")?.padStyle, "fourFace");
  assert.equal(SYSTEMS.find(system => system.id === "segaMD")?.padStyle, "sixButton");
});
