export const SYSTEMS = [
  ["gba","Game Boy Advance","gba","gba","handheld","GBA","gba",["gba"]],
  ["gb","Game Boy","gb","gb","handheld","GB","gb",["gb"]],
  ["gbc","Game Boy Color","gb","gb","handheld","GBC","gbc",["gbc"]],
  ["nds","Nintendo DS","nds","nds","handheld","DS","nds",["nds"]],
  ["3ds","Nintendo 3DS","3ds","nds","handheld","3DS","3ds",["3ds","cia"],1],
  ["vb","Virtual Boy","vb","vb","handheld","VB","",["vb"]],
  ["psp","PlayStation Portable","psp","nds","handheld","PSP","psp",["iso","cso","pbp"]],
  ["lynx","Atari Lynx","lynx","lynx","handheld","LYX","lynx",["lnx"],1],
  ["ngp","Neo Geo Pocket","ngp","gb","handheld","NGP","ngp",["ngp","ngc"]],
  ["ws","WonderSwan","ws","gb","handheld","WS","",["ws","wsc"]],
  ["nes","Nintendo Entertainment System","nes","nes","console","NES","nes",["nes","fds"]],
  ["snes","Super Nintendo","snes","snes","console","SNES","snes",["sfc","smc"]],
  ["n64","Nintendo 64","n64","n64","console","N64","n64",["z64","n64","v64"]],
  ["segaMD","Mega Drive / Genesis","segaMD","segaMD","console","MD","segaMD",["md","gen","bin"]],
  ["segaMS","Master System","segaMS","segaMS","console","SMS","segaMS",["sms"]],
  ["segaGG","Game Gear","segaGG","segaGG","handheld","GG","segaGG",["gg"]],
  ["segaCD","Sega CD","segaCD","segaCD","console","CD","segaCD",["cue","chd","iso"],1],
  ["sega32x","32X","sega32x","sega32x","console","32X","sega32X",["32x"]],
  ["segaSaturn","Saturn","segaSaturn","segaSaturn","console","SAT","segaSaturn",["cue","chd"],1],
  ["psx","PlayStation","psx","psx","console","PS","psx",["cue","chd","pbp","iso"],1],
  ["atari2600","Atari 2600","atari2600","atari2600","console","2600","",["a26"]],
  ["atari5200","Atari 5200","a5200","atari5200","console","5200","",["a52"]],
  ["atari7800","Atari 7800","atari7800","atari7800","console","7800","",["a78"]],
  ["jaguar","Atari Jaguar","jaguar","jaguar","console","JAG","jaguar",["j64","jag"]],
  ["pce","PC Engine / TurboGrafx-16","pce","pce","console","PCE","pce",["pce","sgx"]],
  ["pcfx","PC-FX","pcfx","pce","console","PCFX","pcfx",["cue","chd"],1],
  ["3do","3DO","3do","3do","console","3DO","3do",["cue","iso","chd"],1],
  ["coleco","ColecoVision","coleco","coleco","console","CV","coleco",["col"],1],
  ["arcade","Arcade (FBNeo)","arcade","arcade","arcade","ARCADE","arcade",["zip","7z"]],
  ["mame2003","Arcade (MAME 2003+)","mame2003","mame","arcade","MAME","mame2003",["zip"]],
  ["dos","MS-DOS","dos","arcade","computer","DOS","dos",["zip","exe","com"]],
  ["c64","Commodore 64","c64","gb","computer","C64","c64",["d64","crt","prg","tap"]],
  ["amiga","Commodore Amiga","amiga","nes","computer","AMI","amiga",["adf","ipf","hdf"],1]
].map(([id,name,core,control,family,mark,ra,extensions,bios]) => ({
  id,name,core,control,family,mark,ra,extensions,bios:Boolean(bios),
  padStyle: new Set(["gb","gbc","vb","lynx","ngp","ws","nes","segaMS","segaGG","atari2600","atari5200","atari7800","pce","coleco","c64"]).has(id)
    ? "simple"
    : new Set(["segaMD","segaCD","sega32x","segaSaturn","jaguar","arcade","mame2003","3do"]).has(id)
      ? "sixButton"
      : new Set(["n64","psx","dos"]).has(id) ? "fourFace" : "standard"
}));

export const FANTASY = [
  ["chip8","CHIP-8","Built-in",true],["tic80","TIC-80","https://tic80.com/play",true],
  ["lowresnx","LowRes NX","https://lowresnx.inutilis.com/play.php",true],
  ["liko12","LIKO-12","https://ramilego4game.itch.io/liko12",true],
  ["quadplay","Quadplay","https://morgan3d.github.io/quadplay/console/quadplay.html",true],
  ["wasm4","WASM-4","https://wasm4.org/play",true],["px8","Pixel Vision 8","https://hallucino.itch.io/px8",true],
  ["pyxel","Pyxel","https://kitao.github.io/pyxel/wasm/",true],["microstudio","microStudio","https://microstudio.dev/",true],
  ["makecode","MakeCode Arcade","https://arcade.makecode.com/",true],["bitsy","Bitsy","https://ledoux.io/bitsy/editor.html",true],
  ["puzzlescript","PuzzleScript","https://www.puzzlescript.net/",true],["fazic","FAZIC","https://fazic.fazibear.me/",true],
  ["gbbasic","GameBuilder BASIC","https://tonywang.itch.io/gbbasic",true],["script8","SCRIPT-8","https://script-8.github.io/",true],
  ["raccoon","Raccoon","https://raccoon.lucien.cat/",true],["nano","nano Jammer","https://morgan3d.github.io/nano/",true],
  ["microw8","MicroW8","https://exoticorn.github.io/microw8/",true],["octo","Octo (CHIP-8)","https://johnearnest.github.io/Octo/",true],
  ["varvara","Varvara / Uxn","https://wiki.xxiivv.com/site/uxn.html",true],
  ["vircon32","Vircon32","https://www.vircon32.com/emulatorjs/demo.html",true],
  ["meg4","MEG-4","https://bztsrc.gitlab.io/meg4/",true],["peekpoke","PEEKPOKE","https://abagames.github.io/peekpoke/",true],
  ["phos","Phosphor","https://mlepage.github.io/phosphor/",true],["preq","PrequelPlay","https://prequel-lang.org/prequelplay/",true],
  ["py16","py16","https://profplanloz.github.io/py16-web-player/",true],["yuki","yuki-js","https://nrkn.github.io/yuki-js/",true],
  ["esp","ESP LGE","https://corax89.github.io/esp8266Game/index.html",true],
  ["marm","Marmmodore-1K","https://js1k.com/2016-elemental/demo/2415",true],
  ["salad","Saladcore","https://vsgab.github.io/demo/salad/",true],
  ["bf74","BrainFuckConsole74","https://brainfuckconsole74.ch/",true],
  ["adv","ADV","https://ilikehomeassistant.github.io/adv-web/",true],
  ["lumina","Lumina","https://github.com/artium-team/lumina",true],["atto","atto","https://jamesl.me/atto",true],
  ["zeta","ZZT","https://zeta.asie.pl/",true],
  ["pico8","PICO-8","Commercial",false],["picotron","Picotron","Commercial",false],
  ["voxatron","Voxatron","Commercial",false],["basic8","BASIC8","Commercial",false],
  ["smilebasic","SmileBASIC","Commercial",false],["minimicro","Mini Micro","Commercial",false],
  ["cel7","cel7","Desktop only",false],["ctoy","CToy","Desktop only",false],
  ["drak0","DRAK-0","Desktop only",false],["ibniz","IBNIZ","Desktop only",false],
  ["minicube","Minicube64","Desktop only",false],["nibble","Nibble","Desktop only",false],
  ["svc16","SVC16","Desktop only",false]
].map(([id,name,host,playable]) => ({id,name,host,playable}));

export function detectSystem(filename) {
  const ext = filename.split(".").pop()?.toLowerCase() || "";
  return SYSTEMS.find(system => system.extensions.includes(ext)) || null;
}

export const RA_CONSOLE_IDS = Object.fromEntries(
  SYSTEMS.filter(system => system.ra).map(system => [system.id, ({
    gb:4,gba:5,gbc:6,nes:7,snes:3,n64:2,nds:18,segaMD:1,segaMS:11,segaGG:15,
    segaCD:9,sega32x:10,segaSaturn:39,psx:12,psp:41,atari2600:25,atari7800:51,
    atari5200:40,jaguar:17,lynx:13,vb:28,pce:8,pcfx:49,"3do":43,coleco:44,
    ngp:14,ws:53,arcade:27,c64:16,amiga:35
  })[system.id]])
);
