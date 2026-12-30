// The demo of rails/page.html: what a C64 with an REU could show. All pictures come from rails/render.rs, here they are only copied, as the C64 would do it.
"use strict";
const $ = id => document.getElementById(id);
const TURN = 2 * Math.PI, WIDE = 320, HIGH = 200, VIEW = 128, OWN_AT = 95, OWN_LINE = 100, MOST_SHIFT = 20;
const TOP = 130, ON_SNOW = 72, BOOST = 180, RIVALS = [[5, "GREEN"], [7, "YELLOW"], [4, "PURPLE"], [8, "ORANGE"], [14, "BLUE"]];
const LETTERS = {
  A: "01110 10001 10001 11111 10001 10001 10001", B: "11110 10001 10001 11110 10001 10001 11110", C: "01111 10000 10000 10000 10000 10000 01111", D: "11110 10001 10001 10001 10001 10001 11110",
  E: "11111 10000 10000 11110 10000 10000 11111", F: "11111 10000 10000 11110 10000 10000 10000", G: "01111 10000 10000 10011 10001 10001 01111", H: "10001 10001 10001 11111 10001 10001 10001",
  I: "01110 00100 00100 00100 00100 00100 01110", J: "00111 00001 00001 00001 00001 10001 01110", K: "10001 10010 10100 11000 10100 10010 10001", L: "10000 10000 10000 10000 10000 10000 11111",
  M: "10001 11011 10101 10101 10001 10001 10001", N: "10001 11001 10101 10101 10011 10001 10001", O: "01110 10001 10001 10001 10001 10001 01110", P: "11110 10001 10001 11110 10000 10000 10000",
  Q: "01110 10001 10001 10001 10101 10010 01101", R: "11110 10001 10001 11110 10100 10010 10001", S: "01111 10000 10000 01110 00001 00001 11110", T: "11111 00100 00100 00100 00100 00100 00100",
  U: "10001 10001 10001 10001 10001 10001 01110", V: "10001 10001 10001 10001 01010 01010 00100", W: "10001 10001 10001 10101 10101 11011 10001", X: "10001 01010 00100 00100 00100 01010 10001",
  Y: "10001 10001 01010 00100 00100 00100 00100", Z: "11111 00001 00010 00100 01000 10000 11111",
  0: "01110 10001 10011 10101 11001 10001 01110", 1: "00100 01100 00100 00100 00100 00100 01110", 2: "11110 00001 00001 01110 10000 10000 11111", 3: "11110 00001 00001 01110 00001 00001 11110",
  4: "10010 10010 10010 11111 00010 00010 00010", 5: "11111 10000 10000 11110 00001 00001 11110", 6: "01110 10000 10000 11110 10001 10001 01110", 7: "11111 00001 00010 00100 00100 00100 00100",
  8: "01110 10001 10001 01110 10001 10001 01110", 9: "01110 10001 10001 01111 00001 00001 01110", ":": "00000 00100 00100 00000 00100 00100 00000", ".": "00000 00000 00000 00000 00000 01100 01100" };

const clamp = (v, a, b) => v < a ? a : v > b ? b : v;
const angle = a => a - TURN * Math.round(a / TURN);         // the short way round, -pi to pi
const buf = new Uint8Array(WIDE * HIGH);                    // a number of a colour for each point of the screen
const small = Object.assign(document.createElement("canvas"), { width: WIDE, height: HIGH });
const small_ctx = small.getContext("2d"), image = small_ctx.createImageData(WIDE, HIGH), points = new Uint32Array(image.data.buffer);
const big = $("screen"), big_ctx = big.getContext("2d");

let track, colours, craft, craft_flat, ground, small_map, sheets = [];
// The map that turns: the plain island with one set of characters for all angles; text with a set for each 16 rows; bitmaps
const kinds = { plain: { of: "plain", parts: 128, at: [] }, tiled: { of: "maps", parts: 64, at: [] }, maps: { of: "maps", parts: 64, at: [] } };
let kind = kinds.plain;
let way_a = true, by_robot = true, paused = matchMedia("(prefers-reduced-motion: reduce)").matches, saving = false;
let me, others, clock = 0;

// ---- loading: a PNG becomes an array with the numbers of the colours
const number = new Uint8Array(4096);
async function picture(name) {
  const answer = await fetch(name);
  if (!answer.ok) throw new Error(name + ": " + answer.status);
  const bitmap = await createImageBitmap(await answer.blob(), { colorSpaceConversion: "none" });
  const c = Object.assign(document.createElement("canvas"), { width: bitmap.width, height: bitmap.height }), ctx = c.getContext("2d", { willReadFrequently: true });
  ctx.drawImage(bitmap, 0, 0);
  const rgb = ctx.getImageData(0, 0, c.width, c.height).data, out = new Uint8Array(c.width * c.height);
  for (let i = 0; i < out.length; i++) out[i] = number[(rgb[i * 4] >> 4) << 8 | (rgb[i * 4 + 1] >> 4) << 4 | rgb[i * 4 + 2] >> 4];
  return { w: c.width, h: c.height, at: out };
}

async function load() {
  track = await (await fetch("track.json")).json();
  colours = track.palette.map((p, i) => {
    const v = parseInt(p.slice(1), 16);
    number[(v >> 20) << 8 | (v >> 12 & 15) << 4 | (v >> 4 & 15)] = i;
    return 0xff000000 | (v & 255) << 16 | (v & 0xff00) | v >> 16;
  });
  $("views").textContent = track.n;
  loading(0);
  [craft, craft_flat, ground] = await Promise.all(["craft.png", "craft_flat.png", "ground.png"].map(picture));
  small_map = new Uint8Array(64 * 64);
  for (let i = 0; i < 4096; i++) {
    let road = 0;
    for (let k = 0; k < 16; k++) road += ground.at[((i >> 6) * 4 + (k >> 2)) * 256 + (i & 63) * 4 + (k & 3)] === 0;
    small_map[i] = road > 7 ? 1 : 6;
  }
  let done = 0;
  await Promise.all(Array.from({ length: track.sheets }, (_, i) => picture("views_" + i + ".png").then(p => { sheets[i] = p; loading(++done / track.sheets); })));
  start();
  requestAnimationFrame(frame);
  await turns("plain");
}
async function turns(name) {
  const to = kinds[name], per = to.parts / 8;
  if (to.asked) return;
  to.asked = true;
  for (const k of [0, 4, 2, 6, 1, 3, 5, 7]) {                // each file has every eighth angle
    const p = await picture(name + "_" + k + ".png"), size = track.map_h * p.w;
    for (let i = 0; i < per; i++) to.at[k + i * 8] = { w: p.w, at: p.at.subarray(i * size, (i + 1) * size) };
  }
}

// ---- the track
const wrap = i => (i % track.n + track.n) % track.n;
function at(s, lat) {
  const u = s / track.step, i = Math.floor(u), k = u - i, a = wrap(i), b = wrap(i + 1), p = wrap(i - 2), q = wrap(i + 3);
  const w = Math.atan2(track.y[q] - track.y[p], track.x[q] - track.x[p]);
  return { x: track.x[a] + (track.x[b] - track.x[a]) * k - Math.sin(w) * lat, y: track.y[a] + (track.y[b] - track.y[a]) * k + Math.cos(w) * lat, w };
}
const bend = s => angle(at(s + 26, 0).w - at(s - 26, 0).w) / 52;
const under = (x, y) => x < 0 || y < 0 || x > 1023 || y > 1023 ? 6 : ground.at[(y >> 2) * 256 + (x >> 2)];
const pad = (x, y) => (track.pads.find(p => p[0] === x >> 4 && p[1] === y >> 4) || [0, 0, 0])[2];
function nearest(x, y, from) {
  let best = 1e9, found = from;
  for (let k = -30; k <= 30; k++) { const i = wrap(from + k), d = (track.x[i] - x) ** 2 + (track.y[i] - y) ** 2; if (d < best) { best = d; found = from + k; } }
  return found;
}

function start() {
  const place = (s, lat) => ({ s, lat, v: 0, side: 0, boost: 0, high: 0, up: 0 });
  clock = 0;
  me = Object.assign(place(-70, 14), { lap: 0, best: 0, since: 0 });
  others = RIVALS.map(([colour], i) => Object.assign(place(-20 - 26 * (i >> 1) - 10 * (i & 1), i & 1 ? 24 : -22), { colour, top: [121, 124, 118, 126, 115][i], wish: 0, phase: i * 1.7 }));
  free();
}
function free() { const p = at(me.s, me.lat); Object.assign(me, { x: p.x, y: p.y, h: p.w, m: p.w, view: p.w }); }      // from the rails to the map

// ---- moving, 50 steps a second
const keys = { left: false, right: false, down: false };
function speed(c, top, kind, x, y) {
  const what = c.high > 0 ? 0 : pad(x, y);
  if (what === 1) c.boost = 45;
  if (what === 2 && c.v > 60) { c.up = 62; c.high = .1; }
  if (c.boost) c.boost--;
  const want = c.boost ? BOOST : kind === 1 && c.high <= 0 ? Math.min(top, ON_SNOW) : top;
  c.v += c.v < want ? Math.min(want - c.v, c.boost ? 6 : 1.5) : (want - c.v) * .05;
  if (c.high > 0) { c.high += c.up * .02; c.up -= 3; if (c.high <= 0) c.high = 0; }
}

function robot() {
  let goal = clamp(bend(me.s + 60) * 2600, -26, 26);
  for (const o of others) {
    const far = o.s - me.s;
    if (far > 0 && far < 80 && Math.abs(o.lat - me.lat) < 24) goal = o.lat > 0 ? o.lat - 34 : o.lat + 34;
  }
  if (way_a) return clamp(bend(me.s) * me.v * me.v * .22 / 95 + (goal - me.lat) * .05, -1, 1);
  const p = at(me.s + 60, goal);
  return clamp(angle(Math.atan2(p.y - me.y, p.x - me.x) - me.h) * 3.5, -1, 1);
}

function step() {
  clock++;
  const steer = by_robot ? robot() : keys.right - keys.left, before = me.s;
  me.side += (steer - me.side) * .22;
  const top = !by_robot && keys.down ? 25 : TOP;
  if (way_a) {
    me.s += me.v * .02;
    const lat = clamp(me.lat + (me.side * 95 * Math.sqrt(me.v / TOP) - bend(me.s) * me.v * me.v * .22) * .02, -74, 74), p = at(me.s, lat);
    if (under(p.x, p.y) === 6) { me.v *= .985; const q = at(me.s, me.lat); if (under(q.x, q.y) === 6) me.lat *= .97; } else me.lat = lat;
    const q = at(me.s, me.lat);
    speed(me, top, under(q.x, q.y), q.x, q.y);
  } else {
    me.h += me.side * .042 * (.35 + .65 * Math.min(1, me.v / 80));
    me.m += angle(me.h - me.m) * .13;
    const x = me.x + Math.cos(me.m) * me.v * .02, y = me.y + Math.sin(me.m) * me.v * .02;
    if (under(x, y) !== 6) { me.x = x; me.y = y; }
    else { me.v *= .95; if (under(x, me.y) !== 6) me.x = x; else if (under(me.x, y) !== 6) me.y = y; }
    me.view += angle(me.h - me.view) * .09;
    const i = nearest(me.x, me.y, Math.round(me.s / track.step)), w = at(i * track.step, 0).w, dx = me.x - track.x[wrap(i)], dy = me.y - track.y[wrap(i)];
    me.s = i * track.step + dx * Math.cos(w) + dy * Math.sin(w);
    me.lat = -dx * Math.sin(w) + dy * Math.cos(w);
    speed(me, top, under(me.x, me.y), me.x, me.y);
  }
  const lap = Math.floor(me.s / track.whole) + 1;
  if (lap > me.lap) { if (me.lap > 0) { const t = (clock - me.since) / 50; if (!me.best || t < me.best) me.best = t; } me.lap = lap; me.since = clock; }
  for (const o of others) {
    o.wish = 24 * Math.sin(clock / 170 + o.phase) + clamp(bend(o.s + 40) * 1500, -18, 18);
    for (const c of [me, ...others]) if (c !== o) {
      const far = c.s - o.s, beside = c.lat - o.lat;
      if (far > -14 && far < 50 && Math.abs(beside) < 26) o.wish = o.lat - Math.sign(beside || o.phase - 3) * 20;
    }
    o.lat = clamp(o.lat + clamp((o.wish - o.lat) * .06, -.8, .8), -42, 42);
    o.s += o.v * .02;
    const p = at(o.s, o.lat);
    speed(o, o.top + clamp((me.s - o.s) * .03, -14, 14), 0, p.x, p.y);
    const far = o.s - me.s, beside = o.lat - me.lat;
    if (Math.abs(far) < 17 && Math.abs(beside) < 20) {
      const push = (beside < 0 ? -1 : 1) * .7;
      o.lat += push;
      if (way_a) me.lat -= push; else { me.x += Math.sin(p.w) * push; me.y -= Math.cos(p.w) * push; }
      if (far > 0) me.v *= .985; else o.v *= .985;
    }
  }
}

// ---- drawing
function sprite(sheet, column, row, x, y, own, second) {
  x = Math.round(x) - 32; y = Math.round(y) - 26;
  for (let j = Math.max(0, -y); j < 32 && y + j < VIEW; j++) for (let i = 0; i < 32; i++) {
    const v = sheet.at[(row * 32 + j) * sheet.w + column * 32 + i], a = x + i * 2;
    if (v) for (const b of [a, a + 1]) if (b >= 0 && b < WIDE) buf[(y + j) * WIDE + b] = v === 1 ? 0 : v === 2 ? 1 : v === 3 ? own : second;
  }
}
const way_round = a => (Math.round(a / TURN * 24) % 24 + 24) % 24;

function rails() {
  let i = wrap(Math.round((me.s - OWN_AT) / track.step));
  if (saving) i &= ~1;
  const d = clamp(me.lat * .6, -MOST_SHIFT, MOST_SHIFT), sheet = sheets[i >> 6], ox = (i & 7) * track.w + 24, oy = (i >> 3 & 7) * track.h;
  // the step to the side: each line moves by its distance below the horizon; in a row of cells the REU gives whole cells, $d016 the last 0 to 7 points
  const slide = y => y < track.horizon ? 0 : d * (y - track.horizon + .5) * track.fx / (track.eye * track.fy);
  for (let row = 0; row < 16; row++) {
    const a = slide(row * 8), b = slide(row * 8 + 7), low = Math.round(Math.min(a, b)), high = Math.round(Math.max(a, b));
    let cells = Math.floor(low / 8) * 8;
    if (high - cells - 7 > cells + 8 - low) cells += 8;
    for (let y = row * 8; y < row * 8 + 8; y++) {
      const by = clamp(Math.round(slide(y)), cells, cells + 7), from = (oy + y) * sheet.w + ox;
      for (let x = 0; x < WIDE; x++) buf[y * WIDE + x] = sheet.at[from + (x + by >> 1)];
    }
  }
  const cx = track.x[i], cy = track.y[i], fx = Math.cos(track.look[i]), fy = Math.sin(track.look[i]), list = [];
  for (const o of [me, ...others]) {
    const p = at(o.s, o.lat), rx = p.x - cx, ry = p.y - cy, z = rx * fx + ry * fy;
    if (z < 62 || z > track.far * 1.05 || Math.abs(o.s - me.s) % track.whole > 700) continue;
    const size = clamp(Math.round(15 * Math.log(z / track.near) / Math.log(track.far / track.near)), 0, 15);
    if (o !== me && !(track.seen[i] >> size & 1)) continue;
    list.push({ o, z, size, x: 160 + (-fy * rx + fx * ry - d) * track.fx / z, y: track.horizon + (track.eye - o.high) * track.fy / z, turn: way_round(p.w - track.look[i] + (o === me ? me.side * .35 : 0)) });
  }
  for (const c of list.sort((a, b) => b.z - a.z)) sprite(craft, c.turn, c.size, c.x, c.y, c.o === me ? 2 : c.o.colour, c.o === me ? 3 : c.o.colour);
}

function turning() {
  const parts = kind.parts, by = saving ? 2 : 1;
  let a = ((Math.round(me.view / TURN * parts / by) * by) % parts + parts) % parts;
  for (let k = 1; !kind.at[a] && k <= parts; k++) a = (a + (k & 1 ? k : -k) + parts) % parts;           // not loaded yet: the nearest one
  if (!kind.at[a]) { buf.fill(0, 0, VIEW * WIDE); text(120, 60, "LOADING", 1); return; }
  const w = a * TURN / parts, dx = Math.cos(w), dy = Math.sin(w), [wide, high, mx, my] = track[kind.of][a], line = kind.at[a].w, map = kind.at[a].at;
  const to = (x, y) => [-dy * (x - 512) + dx * (y - 512) + mx, -(dx * (x - 512) + dy * (y - 512)) * .6 + my];
  const [px, py] = to(me.x, me.y), left = clamp(Math.round(px) - 160, 0, wide * 2 - WIDE), top = clamp(Math.round(py) - OWN_LINE, 0, high - VIEW);
  for (let y = 0; y < VIEW; y++) for (let x = 0, from = (y + top) * line; x < WIDE; x++) buf[y * WIDE + x] = map[from + (x + left >> 1)];
  const list = [];
  for (const o of [me, ...others]) {
    const p = o === me ? { x: me.x, y: me.y, w: me.h } : at(o.s, o.lat), [x, y] = to(p.x, p.y);
    if (x - left > -30 && x - left < WIDE + 30 && y - top > -10 && y - top < VIEW + 26) list.push({ o, x: x - left, base: y - top, y: y - top - o.high * .8, turn: way_round(p.w - w) });
  }
  for (const c of list.sort((p, q) => p.base - q.base)) sprite(craft_flat, c.turn, 0, c.x, c.y, c.o === me ? 2 : c.o.colour, c.o === me ? 3 : c.o.colour);
}

function text(x, y, words, colour, times = 1) {
  for (const letter of String(words)) {
    if (LETTERS[letter]) LETTERS[letter].split(" ").forEach((line, j) => { for (let i = 0; i < 5; i++) if (line[i] === "1")
      for (let v = 0; v < times; v++) for (let u = 0; u < times; u++) buf[(y + j * times + v) * WIDE + x + i * times + u] = colour; });
    x += 6 * times;
  }
}
const time = t => Math.floor(t / 60) + ":" + String((t % 60).toFixed(1)).padStart(4, "0");

function panel() {
  buf.fill(0, VIEW * WIDE);
  for (let y = 0; y < VIEW; y++) { buf.fill(0, y * WIDE, y * WIDE + 7); buf.fill(0, y * WIDE + 311, y * WIDE + WIDE); }          // 38 columns, or the edge would jump
  if (!way_a) { buf.fill(0, 0, 4 * WIDE); buf.fill(0, (VIEW - 4) * WIDE, VIEW * WIDE); }
  text(16, 138, others.filter(o => o.s > me.s).length + 1, 7, 6);
  text(52, 144, "OF 6", 1);
  text(52, 160, "PLACE", 12);
  text(100, 138, "LAP", 12); text(142, 138, Math.max(1, me.lap), 1);
  text(100, 150, "TIME", 12); text(142, 150, time(me.lap ? (clock - me.since) / 50 : 0), 1);
  text(100, 162, "BEST", 12); text(142, 162, me.best ? time(me.best) : "0:00.0", me.best ? 13 : 11);
  text(100, 180, "SPEED", 12);
  for (let k = 0; k < 14; k++) for (let y = 180; y < 187; y++) buf.fill(k * 13 < me.v ? k < 10 ? 13 : 7 : 11, y * WIDE + 142 + k * 6, y * WIDE + 146 + k * 6);
  if (by_robot) text(16, 188, "DEMO", clock % 50 < 34 ? 3 : 11);
  for (let y = 0; y < 64; y++) for (let x = 0; x < 64; x++) buf[(y + 133) * WIDE + 242 + x] = small_map[y * 64 + x];
  for (const o of [...others, me]) {
    const p = o === me && !way_a ? me : at(o.s, o.lat), x = 241 + (p.x >> 4), y = 132 + (p.y >> 4), r = o === me ? 4 : 3;
    for (let j = 0; j < r; j++) for (let i = 0; i < r; i++) buf[clamp(y + j, 133, 196) * WIDE + clamp(x + i, 242, 305)] = o === me ? 2 : o.colour;
  }
}

function show() {
  for (let i = 0; i < buf.length; i++) points[i] = colours[buf[i]];
  small_ctx.putImageData(image, 0, 0);
  big_ctx.imageSmoothingEnabled = false;
  big_ctx.drawImage(small, 0, 0, big.width, big.height);
}
function loading(part) {
  buf.fill(0);
  text(139, 90, "LOADING", 1);
  for (let y = 104; y < 109; y++) buf.fill(3, y * WIDE + 100, y * WIDE + 100 + Math.round(120 * part));
  show();
}
function draw() { if (way_a) rails(); else turning(); panel(); show(); }

let last = 0, rest = 0, drawn = false;
function frame(now) {
  requestAnimationFrame(frame);
  if (!drawn) { draw(); drawn = true; }
  rest = paused ? 0 : Math.min(rest + now - last, 200);
  last = now;
  const fast = !way_a && kind === kinds.plain, time = fast ? 20 : 40;         // the plain map: 50 pictures a second, the others 25
  if (rest < time) return;
  while (rest >= time) { step(); if (!fast) step(); rest -= time; }
  draw();
}

// ---- the buttons
const pressed = (id, on) => $(id).setAttribute("aria-pressed", on);
function choose(a) {
  if (a === way_a || !me) return;
  way_a = a;
  if (a) me.lat = clamp(me.lat, -70, 70); else free();
  pressed("rails", a); pressed("turn", !a);
  draw();
}
function drive() { if (by_robot) { by_robot = false; pressed("pilot", false); } }
$("rails").onclick = () => choose(true);
$("turn").onclick = () => choose(false);
$("pilot").onclick = () => { by_robot = !by_robot; pressed("pilot", by_robot); if (me) draw(); };
$("pause").onclick = () => { paused = !paused; pressed("pause", paused); };
const failed = e => { $("hint").textContent = "Obrázky trate sa nenačítali (" + e.message + "). Skús stránku otvoriť znova."; };
const ABOUT = { plain: ["1,6 MB", "0,8 MB", "640 taktov", "50"], tiled: ["2,4 MB", "1,2 MB", "najviac 5 376 taktov", "25"], maps: ["8,0 MB", "4,0 MB", "6 400 taktov", "25"] };
$("half").onchange = $("kind").onchange = () => {
  saving = $("half").checked;
  const name = $("kind").value, [all, half, copy, rate] = ABOUT[name];
  kind = kinds[name];
  turns(name).catch(failed);
  $("views").textContent = saving ? Math.ceil(track.n / 2) : track.n;
  $("angles").textContent = saving ? kind.parts / 2 : kind.parts;
  $("mem_a").textContent = saving ? "3,0 MB" : "5,9 MB";
  $("mem_b").textContent = saving ? half : all;
  $("copy_b").textContent = copy;
  $("rate_b").textContent = rate;
  if (me) draw();
};
const NAMES = { ArrowLeft: "left", KeyA: "left", ArrowRight: "right", KeyD: "right", ArrowDown: "down", KeyS: "down" };
addEventListener("keydown", e => {
  const k = NAMES[e.code];
  if (!k || e.ctrlKey || e.metaKey || e.altKey) return;
  e.preventDefault();
  keys[k] = true;
  drive();
});
addEventListener("keyup", e => { if (NAMES[e.code]) keys[NAMES[e.code]] = false; });
addEventListener("blur", () => { keys.left = keys.right = keys.down = false; });
const touch = e => { const box = big.getBoundingClientRect(), right = e.clientX > box.left + box.width / 2; keys.right = right; keys.left = !right; };
big.addEventListener("pointerdown", e => { big.setPointerCapture(e.pointerId); drive(); touch(e); });
big.addEventListener("pointermove", e => { if (keys.left || keys.right) if (big.hasPointerCapture(e.pointerId)) touch(e); });
for (const end of ["pointerup", "pointercancel"]) big.addEventListener(end, () => { keys.left = keys.right = false; });
big.addEventListener("contextmenu", e => e.preventDefault());
pressed("pause", paused);
load().catch(failed);
