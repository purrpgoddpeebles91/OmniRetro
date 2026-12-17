import { SYSTEMS, FANTASY, RA_CONSOLE_IDS, detectSystem } from "./catalog.js";

const DB_NAME = "omniretro-web";
const DB_VERSION = 1;
const DATA_PATH = "https://cdn.emulatorjs.org/stable/data/";
const $ = selector => document.querySelector(selector);
const escapeHTML = value => String(value).replace(/[&<>"']/g, char => ({
  "&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"
})[char]);
const id = () => crypto.randomUUID();
let db;
let activeGame;
let activeObjectURLs = [];
let gamepadFrame;
let previousGamepadKeys = new Set();
let toastTimer;

function openDatabase() {
  return new Promise((resolve, reject) => {
    const request = indexedDB.open(DB_NAME, DB_VERSION);
    request.onupgradeneeded = () => {
      const database = request.result;
      database.createObjectStore("games", { keyPath: "id" });
      database.createObjectStore("states", { keyPath: "gameId" });
      database.createObjectStore("saves", { keyPath: "gameId" });
      database.createObjectStore("carts", { keyPath: "id" });
    };
    request.onsuccess = () => resolve(request.result);
    request.onerror = () => reject(request.error);
  });
}

function storeRequest(storeName, mode, action) {
  return new Promise((resolve, reject) => {
    const tx = db.transaction(storeName, mode);
    const request = action(tx.objectStore(storeName));
    request.onsuccess = () => resolve(request.result);
    request.onerror = () => reject(request.error);
    tx.onabort = () => reject(tx.error || new Error("Local storage operation failed."));
  });
}
const all = store => storeRequest(store, "readonly", objectStore => objectStore.getAll());
const get = (store, key) => storeRequest(store, "readonly", objectStore => objectStore.get(key));
const put = (store, value) => storeRequest(store, "readwrite", objectStore => objectStore.put(value));
const remove = (store, key) => storeRequest(store, "readwrite", objectStore => objectStore.delete(key));

function toast(message) {
  const element = $("#toast");
  element.textContent = message;
  element.classList.add("show");
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => element.classList.remove("show"), 2800);
}

function titleFromFilename(filename) {
  return filename.replace(/\.[^.]+$/, "").replace(/[_-]+/g, " ")
    .replace(/\s*[\[(][^\])]*[\])]/g, "").trim() || filename;
}

function makeSystemCard(system) {
  const card = document.createElement("button");
  card.className = "system-card";
  card.type = "button";
  card.innerHTML = `<span class="system-mark">${escapeHTML(system.mark)}</span>
    <span><strong>${escapeHTML(system.name)}</strong><small>${escapeHTML(system.core)} core · ${system.extensions.map(x => "." + x).join(", ")}</small></span>
    ${system.bios ? '<span class="badge">BIOS</span>' : ""}`;
  card.addEventListener("click", () => {
    $("#import-system").value = system.id;
    $("#rom-picker").click();
  });
  return card;
}

async function renderLibrary() {
  const games = await all("games");
  const query = $("#game-search").value.trim().toLowerCase();
  const filter = $("#system-filter").value;
  const visible = games.filter(game => {
    const system = SYSTEMS.find(item => item.id === game.systemId);
    return (!filter || game.systemId === filter) &&
      (!query || `${game.title} ${system?.name || ""}`.toLowerCase().includes(query));
  }).sort((a, b) => (b.lastPlayedAt || b.addedAt) - (a.lastPlayedAt || a.addedAt));
  $("#game-count").textContent = String(games.length);
  $("#game-grid").replaceChildren();
  if (!visible.length) {
    $("#game-grid").innerHTML = `<div class="empty">${games.length ? "No games match this search." : "Your library is empty. Add a ROM file you are entitled to use."}</div>`;
  }
  for (const game of visible) {
    const system = SYSTEMS.find(item => item.id === game.systemId);
    const card = document.createElement("article");
    card.className = "game-card";
    card.innerHTML = `<div class="game-art">${escapeHTML(system?.mark || "ROM")}</div>
      <div class="game-copy"><strong title="${escapeHTML(game.title)}">${escapeHTML(game.title)}</strong>
      <small>${escapeHTML(system?.name || "Unknown system")}${game.state ? " · save state" : ""}</small>
      <div class="card-actions"><button data-action="play">Play</button><button data-action="details">Details</button><button data-action="delete">Delete</button></div></div>`;
    card.querySelector('[data-action="play"]').addEventListener("click", () => startGame(game));
    card.querySelector('[data-action="details"]').addEventListener("click", () => showDetails(game));
    card.querySelector('[data-action="delete"]').addEventListener("click", () => deleteGame(game));
    $("#game-grid").append(card);
  }
}

async function importROMs(files) {
  const selectedSystem = SYSTEMS.find(system => system.id === $("#import-system").value);
  for (const file of files) {
    const system = selectedSystem || detectSystem(file.name);
    if (!system) {
      toast(`No system recognizes .${file.name.split(".").pop() || "unknown"} files.`);
      continue;
    }
    if (file.size === 0) {
      toast(`${file.name} is empty.`);
      continue;
    }
    const game = {
      id: id(), title: titleFromFilename(file.name), systemId: system.id,
      filename: file.name, size: file.size, blob: file, addedAt: Date.now(),
      lastPlayedAt: 0, playSeconds: 0
    };
    try { await put("games", game); }
    catch (error) { toast(`Could not save ${file.name}: ${error.message}`); }
  }
  $("#import-system").value = "";
  $("#rom-picker").value = "";
  await renderLibrary();
}

async function deleteGame(game) {
  if (!confirm(`Delete ${game.title} and its local saves from this browser?`)) return;
  await Promise.all([remove("games", game.id), remove("states", game.id), remove("saves", game.id)]);
  await renderLibrary();
}

function dispatchKey(key, down) {
  const code = key.startsWith("Arrow") || ["Enter","Shift","Space"].includes(key)
    ? key : `Key${key.toUpperCase()}`;
  const event = new KeyboardEvent(down ? "keydown" : "keyup", {
    key, code, bubbles: true, cancelable: true
  });
  document.dispatchEvent(event);
  window.dispatchEvent(event);
}

function createTouchControls(system) {
  const root = $("#touch-controls");
  root.replaceChildren();
  const dpad = document.createElement("div");
  dpad.className = "control-cluster";
  const menu = document.createElement("div");
  menu.className = "control-menu";
  const buttons = document.createElement("div");
  buttons.className = "control-cluster";
  const addControl = (parent, label, key) => {
    const button = document.createElement("button");
    button.type = "button";
    button.textContent = label;
    button.setAttribute("aria-label", label);
    button.addEventListener("pointerdown", event => {
      event.preventDefault();
      button.setPointerCapture(event.pointerId);
      dispatchKey(key, true);
    });
    const release = () => dispatchKey(key, false);
    button.addEventListener("pointerup", release);
    button.addEventListener("pointercancel", release);
    button.addEventListener("lostpointercapture", release);
    parent.append(button);
  };
  for (const [label,key] of [["↑","ArrowUp"],["←","ArrowLeft"],["↓","ArrowDown"],["→","ArrowRight"]]) addControl(dpad,label,key);
  const face = system?.padStyle === "sixButton"
    ? [["A","x"],["B","z"],["C","c"],["X","a"],["Y","s"],["Z","d"]]
    : system?.padStyle === "simple" ? [["B","z"],["A","x"]] : [["B","z"],["A","x"],["Y","s"],["X","a"]];
  for (const [label,key] of face) addControl(buttons,label,key);
  if (system?.padStyle === "standard" || system?.padStyle === "fourFace") {
    addControl(menu,"L","q");
    addControl(menu,"R","e");
  }
  addControl(menu,"SELECT","Shift");
  addControl(menu,"START","Enter");
  root.append(dpad,menu,buttons);
}

async function startGame(game) {
  activeGame = game;
  const system = SYSTEMS.find(item => item.id === game.systemId);
  if (!system) return toast("This game has no supported system.");
  $("#player-title").textContent = game.title;
  $("#player-system").textContent = system.name;
  $("#player-status").textContent = "Loading EmulatorJS core…";
  $("#save-state").disabled = false;
  $("#pause-game").onclick = () => clickEmulatorControl(["#play_pause_btn"]) || toast("Pause control is not ready yet.");
  $("#save-state").onclick = () => clickEmulatorControl(['[data-ejs-tooltip="Save State"]','#save_state_btn','.ejs_save_state','[title="Save State"]']) || toast("Save control is not ready yet.");
  $("#fullscreen-game").onclick = () => $("#player-stage").requestFullscreen?.();
  const effect = localStorage.getItem("omni-screen-effect") || "none";
  $("#player-stage").className = effect === "none" ? "" : `effect-${effect}`;
  $("#game").replaceChildren();
  $("#crt-overlay").hidden = false;
  $("#player-dialog").showModal();
  createTouchControls(system);
  const startedAt = Date.now();
  game.lastPlayedAt = startedAt;
  try { await put("games", game); } catch {}

  const romURL = URL.createObjectURL(game.blob);
  activeObjectURLs.push(romURL);
  const savedState = await get("states", game.id);
  let stateURL;
  if (savedState?.blob) {
    stateURL = URL.createObjectURL(savedState.blob);
    activeObjectURLs.push(stateURL);
  }

  window.EJS_player = "#game";
  window.EJS_core = system.core;
  window.EJS_gameUrl = romURL;
  window.EJS_pathtodata = DATA_PATH;
  window.EJS_gameName = game.title;
  window.EJS_gameID = game.id;
  window.EJS_color = "#a894f1";
  window.EJS_controlScheme = system.control;
  window.EJS_fullscreenOnLoaded = false;
  window.EJS_startOnLoaded = true;
  window.EJS_browserMode = "mobile";
  window.EJS_volume = 0.8;
  window.EJS_disableAutoLang = true;
  window.EJS_defaultOptions = { "save-state-location":"browser", shader:"disabled" };
  window.EJS_Buttons = {
    playPause:true, restart:true, mute:true, settings:true, fullscreen:true,
    saveState:true, loadState:true, screenRecord:false, gamepad:true, cheat:false,
    volume:true, saveSavFiles:true, loadSavFiles:true, quickSave:true, quickLoad:true,
    screenshot:true, cacheManager:false, exitEmulation:true
  };
  if (stateURL) window.EJS_loadStateURL = stateURL;
  else delete window.EJS_loadStateURL;
  window.EJS_onGameStart = () => { $("#player-status").textContent = "Running · connect a gamepad or use the on-screen controls."; };
  window.EJS_ready = () => { $("#player-status").textContent = "Core ready. If the screen stays blank, check the ROM format and BIOS requirements."; };
  window.EJS_onSaveState = async args => {
    try {
      const data = args?.[1] || args;
      const blob = new Blob([data instanceof Uint8Array ? data : new Uint8Array(data)]);
      await put("states", { gameId:game.id, blob, savedAt:Date.now() });
      game.state = true;
      await put("games", game);
      $("#player-status").textContent = "Save state stored in this browser.";
      renderLibrary();
    } catch (error) { $("#player-status").textContent = `Save failed: ${error.message}`; }
  };
  window.EJS_onSaveUpdate = async event => {
    if (!event?.save) return;
    try {
      const data = event.save instanceof Uint8Array ? event.save : new Uint8Array(event.save);
      await put("saves", { gameId:game.id, blob:new Blob([data]), savedAt:Date.now() });
    } catch (error) { console.error("Battery save failed", error); }
  };
  window.addEventListener("error", event => {
    if ($("#player-dialog").open) $("#player-status").textContent = `Emulator error: ${event.message}`;
  }, { once:true });
  const loader = document.createElement("script");
  loader.src = `${DATA_PATH}loader.js`;
  loader.onerror = () => { $("#player-status").textContent = "Could not load EmulatorJS. Check your internet connection."; };
  $("#game").append(loader);
  startGamepad();

  $("#close-player").onclick = async () => {
    game.playSeconds = (game.playSeconds || 0) + (Date.now() - startedAt) / 1000;
    await put("games", game);
    stopGamepad();
    $("#player-dialog").close();
    for (const url of activeObjectURLs) URL.revokeObjectURL(url);
    activeObjectURLs = [];
    delete window.EJS_gameUrl;
    $("#game").replaceChildren();
    await renderLibrary();
  };
}

function startGamepad() {
  stopGamepad();
  const buttonKeys = ["z","x","a","s","q","e","","","Shift","Enter","c","d","ArrowUp","ArrowDown","ArrowLeft","ArrowRight"];
  const poll = () => {
    const pad = navigator.getGamepads?.().find(Boolean);
    const next = new Set();
    if (pad) {
      pad.buttons.forEach((button,index) => { if (button.pressed && buttonKeys[index]) next.add(buttonKeys[index]); });
      if (pad.axes[0] < -0.5) next.add("ArrowLeft");
      if (pad.axes[0] > 0.5) next.add("ArrowRight");
      if (pad.axes[1] < -0.5) next.add("ArrowUp");
      if (pad.axes[1] > 0.5) next.add("ArrowDown");
    }
    for (const key of previousGamepadKeys) if (!next.has(key)) dispatchKey(key,false);
    for (const key of next) if (!previousGamepadKeys.has(key)) dispatchKey(key,true);
    previousGamepadKeys = next;
    gamepadFrame = requestAnimationFrame(poll);
  };
  gamepadFrame = requestAnimationFrame(poll);
}

function stopGamepad() {
  if (gamepadFrame) cancelAnimationFrame(gamepadFrame);
  for (const key of previousGamepadKeys) dispatchKey(key,false);
  previousGamepadKeys.clear();
}

function clickEmulatorControl(selectors) {
  for (const selector of selectors) {
    const button = document.querySelector(`#game ${selector}`);
    if (button) { button.click(); return true; }
  }
  return false;
}

async function showDetails(game) {
  const system = SYSTEMS.find(item => item.id === game.systemId);
  $("#detail-content").innerHTML = `<p class="eyebrow">${escapeHTML(system?.name || "GAME")}</p>
    <h2>${escapeHTML(game.title)}</h2><p class="muted">${escapeHTML(game.filename)} · ${(game.size/1048576).toFixed(2)} MB</p>
    <p class="muted">Core: ${escapeHTML(system?.core || "unknown")}${system?.bios ? " · may require a BIOS" : ""}</p>
    <p class="muted">Play time: ${Math.floor((game.playSeconds||0)/60)} min${game.state ? " · Save state available" : ""}</p>
    <button id="detail-play" class="primary-button">Play / Continue</button>
    <div id="achievement-progress"></div>`;
  $("#detail-dialog").showModal();
  $("#detail-play").onclick = () => { $("#detail-dialog").close(); startGame(game); };
  await loadAchievements(game, system);
}

function normalizeTitle(value) {
  return value.toLowerCase()
    .replace(/[^a-z0-9 ]/g," ")
    .split(/\s+/)
    .filter(word => word && !["the","a","and","of","usa","eur","jpn"].includes(word))
    .join(" ");
}

function titleSimilarity(left, right) {
  const a = new Set(left.split(" ").filter(Boolean));
  const b = new Set(right.split(" ").filter(Boolean));
  if (!a.size || !b.size) return 0;
  return [...a].filter(word => b.has(word)).length / Math.max(a.size,b.size);
}

async function loadAchievements(game, system) {
  const target = $("#achievement-progress");
  const username = localStorage.getItem("omni-ra-user");
  const key = localStorage.getItem("omni-ra-key");
  const consoleID = RA_CONSOLE_IDS[system?.id];
  if (!username || !key || !consoleID) {
    target.innerHTML = '<p class="muted">Connect RetroAchievements in Settings to view existing progress.</p>';
    return;
  }
  target.innerHTML = '<p class="muted">Checking RetroAchievements…</p>';
  try {
    const api = new URL("https://retroachievements.org/API/API_GetGameList.php");
    api.search = new URLSearchParams({z:username,y:key,i:"1",f:"1",c:String(consoleID)});
    const response = await fetch(api);
    if (!response.ok) throw new Error(`RetroAchievements returned ${response.status}`);
    const list = await response.json();
    const title = normalizeTitle(game.title);
    const match = list.map(item => ({item,score:titleSimilarity(normalizeTitle(item.Title||""),title)}))
      .filter(entry => entry.item.Title)
      .sort((a,b) => b.score-a.score)[0];
    if (!match || match.score <= 0.55) { target.innerHTML = '<p class="muted">No achievement set matched this game title.</p>'; return; }
    const progressURL = new URL("https://retroachievements.org/API/API_GetGameInfoAndUserProgress.php");
    progressURL.search = new URLSearchParams({z:username,y:key,g:String(match.item.ID),u:username});
    const progressResponse = await fetch(progressURL);
    if (!progressResponse.ok) throw new Error(`Progress lookup returned ${progressResponse.status}`);
    const progress = await progressResponse.json();
    const achievements = Object.values(progress.Achievements || {}).sort((a,b) =>
      (a.DisplayOrder || 0)-(b.DisplayOrder || 0) || (a.ID || 0)-(b.ID || 0));
    const earned = achievements.filter(item => item.DateEarned || item.DateEarnedHardcore).length;
    const completionText = String(progress.UserCompletionHardcore || progress.UserCompletion || "0").replace("%","");
    const completion = Math.max(0,Math.min(100,Number(completionText)||0));
    target.innerHTML = `<div class="achievement-summary"><div class="progress-ring" style="--progress:${completion}%"><span>${Math.round(completion)}%</span></div>
      <div><h3>${escapeHTML(progress.Title || match.item.Title)}</h3><p class="muted">${earned} of ${progress.NumAchievements || achievements.length} unlocked · matched by title</p></div></div>
      <div class="achievement-list">${achievements.slice(0,20).map(item=>{
        const isEarned=Boolean(item.DateEarned||item.DateEarnedHardcore);
        const badge=item.BadgeName?`https://media.retroachievements.org/Badge/${encodeURIComponent(item.BadgeName)}${isEarned?"":"_lock"}.png`:"";
        return `<div class="achievement-row ${isEarned?"":"locked"}">${badge?`<img src="${badge}" alt="" loading="lazy">`:'<span class="achievement-placeholder">★</span>'}
          <div><strong>${escapeHTML(item.Title||"Achievement")}</strong><small>${escapeHTML(item.Description||"")}</small></div><b>${Number(item.Points)||0}</b></div>`;
      }).join("")}</div>${achievements.length>20?`<p class="muted">+ ${achievements.length-20} more achievements</p>`:""}`;
  } catch (error) {
    target.innerHTML = `<p class="muted">Achievement lookup failed: ${escapeHTML(error.message)}. The API may block browser requests from this host.</p>`;
  }
}

async function importChip8(file) {
  if (!file) return;
  const cart = { id:id(), title:titleFromFilename(file.name), filename:file.name, blob:file, addedAt:Date.now() };
  await put("carts", cart);
  $("#chip8-picker").value = "";
  renderCarts();
  launchChip8(cart);
}

async function renderCarts() {
  const carts = await all("carts");
  $("#cart-grid").replaceChildren();
  if (!carts.length) $("#cart-grid").innerHTML = '<div class="empty">Import a .ch8 cartridge to play CHIP-8 here.</div>';
  for (const cart of carts) {
    const card = document.createElement("article");
    card.className = "cart-card game-copy";
    card.innerHTML = `<strong>${escapeHTML(cart.title)}</strong><small>CHIP-8 · ${escapeHTML(cart.filename)}</small>
      <div class="card-actions"><button data-play>Play</button><button data-delete>Delete</button></div>`;
    card.querySelector("[data-play]").onclick = () => launchChip8(cart);
    card.querySelector("[data-delete]").onclick = async () => { await remove("carts",cart.id); renderCarts(); };
    $("#cart-grid").append(card);
  }
}

function renderFantasy() {
  const runnable = $("#fantasy-grid");
  const unavailable = $("#unavailable-list");
  runnable.replaceChildren();
  unavailable.replaceChildren();
  for (const item of FANTASY) {
    if (item.playable) {
      const card = document.createElement("button");
      card.className = "system-card";
      card.innerHTML = `<span class="system-mark">${escapeHTML(item.name.slice(0,3).toUpperCase())}</span><span><strong>${escapeHTML(item.name)}</strong><small>${item.id==="chip8"?"Built in":"Web runtime"}</small></span>`;
      card.onclick = () => item.id === "chip8" ? $("#chip8-picker").click() : window.open(item.host,"_blank","noopener,noreferrer");
      runnable.append(card);
    } else {
      const card = document.createElement("div");
      card.className = "unavailable-card";
      card.textContent = `${item.name} · ${item.host}`;
      unavailable.append(card);
    }
  }
}

function launchChip8(cart) {
  const canvas = document.createElement("canvas");
  canvas.width = 64; canvas.height = 32;
  canvas.setAttribute("aria-label","CHIP-8 screen");
  $("#player-title").textContent = cart?.title || "CHIP-8";
  $("#player-system").textContent = "Built-in CHIP-8 interpreter";
  $("#player-status").textContent = cart ? "Loading cartridge…" : "Import a .ch8 cartridge to start.";
  $("#save-state").disabled = true;
  $("#game").replaceChildren(canvas);
  const effect = localStorage.getItem("omni-screen-effect") || "none";
  $("#player-stage").className = effect === "none" ? "" : `effect-${effect}`;
  $("#player-dialog").showModal();
  const ctx = canvas.getContext("2d");
  const memory = new Uint8Array(4096), V = new Uint8Array(16), pixels = new Uint8Array(64*32);
  const keys = new Uint8Array(16), stack = [];
  const font = [0xF0,0x90,0x90,0x90,0xF0,0x20,0x60,0x20,0x20,0x70,0xF0,0x10,0xF0,0x80,0xF0,0xF0,0x10,0xF0,0x10,0xF0,0x90,0x90,0xF0,0x10,0x10,0xF0,0x80,0xF0,0x10,0xF0,0xF0,0x80,0xF0,0x90,0xF0,0xF0,0x10,0x20,0x40,0x40,0xF0,0x90,0xF0,0x90,0xF0,0xF0,0x90,0xF0,0x10,0xF0,0xF0,0x90,0xF0,0x90,0x90,0xE0,0x90,0xE0,0x90,0xE0,0xF0,0x80,0x80,0x80,0xF0,0xE0,0x90,0x90,0x90,0xE0,0xF0,0x80,0xF0,0x80,0xF0,0xF0,0x80,0xF0,0x80,0x80];
  memory.set(font,0x50);
  let pc=0x200, I=0, waiting=-1, running=Boolean(cart), stopped=false, delay=0, sound=0;
  const image=ctx.createImageData(64,32);
  function draw() {
    for(let i=0;i<pixels.length;i++){ const p=i*4,on=pixels[i]; image.data[p]=on?79:8;image.data[p+1]=on?195:10;image.data[p+2]=on?161:14;image.data[p+3]=255; }
    ctx.putImageData(image,0,0);
  }
  function keyIndex(key){ return ({ArrowUp:2,ArrowRight:6,ArrowDown:8,ArrowLeft:4,Enter:5,Shift:10,x:0,z:10,c:11,a:7,s:8,d:9})[key] ?? ({1:1,2:2,3:3,4:12,q:4,w:5,e:6,r:13,f:14,v:15})[key.toLowerCase()]; }
  const onDown=e=>{const k=keyIndex(e.key);if(k===undefined)return;keys[k]=1;if(waiting>=0){V[waiting]=k;waiting=-1;}};
  const onUp=e=>{const k=keyIndex(e.key);if(k!==undefined)keys[k]=0;};
  window.addEventListener("keydown",onDown); window.addEventListener("keyup",onUp);
  createTouchControls({id:"chip8"});
  const previousTitle=cart?.title||"CHIP-8";
  const exit=$("#close-player");
  const oldClose=exit.onclick;
  exit.onclick=()=>{window.removeEventListener("keydown",onDown);window.removeEventListener("keyup",onUp);stopped=true;exit.onclick=oldClose;stopGamepad();$("#player-dialog").close();};
  $("#save-state").disabled=true;
  $("#pause-game").onclick=()=>{running=!running;$("#player-status").textContent=running?"Running":"Paused";};
  $("#fullscreen-game").onclick=()=>$("#player-stage").requestFullscreen?.();
  async function loadCart() {
    if(!cart)return;
    const bytes=new Uint8Array(await cart.blob.arrayBuffer());
    memory.fill(0);memory.set(font,0x50);memory.set(bytes.slice(0,0xE00),0x200);
    pc=0x200;I=0;V.fill(0);pixels.fill(0);stack.length=0;waiting=-1;draw();
    $("#player-status").textContent=`Playing ${previousTitle} · keyboard 1–4/QWER/ASDF/ZXCV`;
  }
  function step() {
    if(!running||waiting>=0||pc>=4094)return;
    const op=(memory[pc]<<8)|memory[pc+1];pc=(pc+2)&4095;
    const x=(op>>8)&15,y=(op>>4)&15,n=op&15,nn=op&255,nnn=op&4095;
    switch(op&0xF000){
      case 0x0000: if(op===0x00E0){pixels.fill(0);draw();}else if(op===0x00EE)pc=stack.pop()??0x200;break;
      case 0x1000:pc=nnn;break;case 0x2000:stack.push(pc);pc=nnn;break;
      case 0x3000:if(V[x]===nn)pc+=2;break;case 0x4000:if(V[x]!==nn)pc+=2;break;
      case 0x5000:if(n===0&&V[x]===V[y])pc+=2;break;case 0x6000:V[x]=nn;break;
      case 0x7000:V[x]=(V[x]+nn)&255;break;
      case 0x8000:switch(n){case 0:V[x]=V[y];break;case 1:V[x]|=V[y];break;case 2:V[x]&=V[y];break;case 3:V[x]^=V[y];break;case 4:{const sum=V[x]+V[y];V[15]=sum>255?1:0;V[x]=sum&255;break;}case 5:V[15]=V[x]>V[y]?1:0;V[x]=(V[x]-V[y])&255;break;case 6:V[15]=V[x]&1;V[x]>>=1;break;case 7:V[15]=V[y]>V[x]?1:0;V[x]=(V[y]-V[x])&255;break;case 14:V[15]=V[x]>>7;V[x]=(V[x]<<1)&255;}break;
      case 0x9000:if(n===0&&V[x]!==V[y])pc+=2;break;case 0xA000:I=nnn;break;case 0xB000:pc=(nnn+V[0])&4095;break;
      case 0xC000:V[x]=(Math.random()*256|0)&nn;break;
      case 0xD000:V[15]=0;for(let row=0;row<n;row++)for(let col=0;col<8;col++)if(memory[I+row]&(0x80>>col)){const at=((V[y]+row)%32)*64+(V[x]+col)%64;if(pixels[at])V[15]=1;pixels[at]^=1;}draw();break;
      case 0xE000:if(nn===0x9E&&keys[V[x]&15])pc+=2;if(nn===0xA1&&!keys[V[x]&15])pc+=2;break;
      case 0xF000:switch(nn){case 7:V[x]=delay;break;case 0x0A:waiting=x;break;case 0x15:delay=V[x];break;case 0x18:sound=V[x];break;case 0x1E:I=(I+V[x])&4095;break;case 0x29:I=0x50+(V[x]&15)*5;break;case 0x33:memory[I]=V[x]/100|0;memory[I+1]=(V[x]/10|0)%10;memory[I+2]=V[x]%10;break;case 0x55:for(let r=0;r<=x;r++)memory[I+r]=V[r];break;case 0x65:for(let r=0;r<=x;r++)V[r]=memory[I+r];break;}break;
    }
  }
  let last=0;
  function frame(now){if(stopped)return;if(now-last>16){if(running)for(let i=0;i<12;i++)step();if(delay>0)delay--;if(sound>0)sound--;last=now;}requestAnimationFrame(frame);}
  requestAnimationFrame(frame);draw();loadCart();startGamepad();
}

function registerEvents() {
  document.querySelectorAll(".nav-button").forEach(button => button.addEventListener("click", () => {
    document.querySelectorAll(".nav-button").forEach(item => item.classList.toggle("active",item===button));
    document.querySelectorAll(".view").forEach(view => view.classList.toggle("active",view.id===`${button.dataset.view}-view`));
  }));
  $("#rom-picker").addEventListener("change",event => importROMs([...event.target.files]));
  $("#game-search").addEventListener("input",renderLibrary);
  $("#system-filter").addEventListener("change",renderLibrary);
  $("#chip8-picker").addEventListener("change",event => importChip8(event.target.files[0]));
  $("#close-detail").onclick=()=>$("#detail-dialog").close();
  $("#player-dialog").addEventListener("cancel",event=>{
    event.preventDefault();
    $("#close-player").click();
  });
  $("#save-state").onclick=()=>clickEmulatorControl(['[data-ejs-tooltip="Save State"]','#save_state_btn','.ejs_save_state','[title="Save State"]'])||toast("Save control is not ready yet.");
  $("#pause-game").onclick=()=>clickEmulatorControl(["#play_pause_btn"])||toast("Pause control is not ready yet.");
  $("#fullscreen-game").onclick=()=>$("#player-stage").requestFullscreen?.();
  $("#screen-effect").addEventListener("change",event=>{
    localStorage.setItem("omni-screen-effect",event.target.value);
    $("#player-stage").className=event.target.value==="none"?"":`effect-${event.target.value}`;
  });
  $("#clear-library").onclick=async()=>{if(!confirm("Permanently delete all imported games, cartridges, states and saves from this browser?"))return;await Promise.all(["games","states","saves","carts"].map(store=>new Promise((resolve,reject)=>{const tx=db.transaction(store,"readwrite");tx.objectStore(store).clear();tx.oncomplete=resolve;tx.onerror=()=>reject(tx.error);})));await renderLibrary();renderCarts();toast("Local library cleared.");};
  $("#ra-form").addEventListener("submit",event=>{event.preventDefault();localStorage.setItem("omni-ra-user",$("#ra-username").value.trim());localStorage.setItem("omni-ra-key",$("#ra-key").value.trim());$("#ra-key").value="";$("#ra-status").textContent="Saved in this browser.";});
  $("#ra-disconnect").onclick=()=>{localStorage.removeItem("omni-ra-user");localStorage.removeItem("omni-ra-key");$("#ra-username").value="";$("#ra-key").value="";$("#ra-status").textContent="Disconnected.";};
  window.addEventListener("beforeinstallprompt",event=>{event.preventDefault();const button=$("#install-button");button.hidden=false;button.onclick=async()=>{await event.prompt();button.hidden=true;};});
}

async function init() {
  db = await openDatabase();
  $("#system-count").textContent=String(SYSTEMS.length);
  for(const system of SYSTEMS){
    $("#system-filter").append(new Option(system.name,system.id));
    $("#import-system").append(new Option(system.name,system.id));
    $("#system-grid").append(makeSystemCard(system));
  }
  $("#ra-username").value=localStorage.getItem("omni-ra-user")||"";
  $("#ra-status").textContent=localStorage.getItem("omni-ra-user")?"Credentials are saved in this browser.":"";
  $("#screen-effect").value=localStorage.getItem("omni-screen-effect")||"none";
  registerEvents();
  renderFantasy();
  await Promise.all([renderLibrary(),renderCarts()]);
  if (!window.crossOriginIsolated) {
    $("#library-message").textContent = "This host does not enable cross-origin isolation; some cores may be slower. The Node.js host enables threaded WebAssembly.";
  }
  if("serviceWorker" in navigator) navigator.serviceWorker.register("./sw.js").catch(error=>console.warn("PWA offline shell unavailable",error));
}

init().catch(error=>{console.error(error);$("#library-message").textContent=`Could not initialize local storage: ${error.message}`;});
