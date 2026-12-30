// node rails/try_page.js [FOLDER]: runs rails/demo.js without a browser on the files in build/rails, drives both ways with the robot and saves pictures of the screen.
"use strict";
const fs = require("fs"), path = require("path"), vm = require("vm"), zlib = require("zlib");
const ROOT = path.join(__dirname, "..", "build", "rails"), OUT = process.argv[2] || ROOT;

function decode(b) {                                        // the PNGs of scene.py: 4 bits, no filters
  const w = b.readUInt32BE(16), h = b.readUInt32BE(20); let at = 8, pal, parts = [];
  while (at < b.length) { const n = b.readUInt32BE(at), k = b.toString("latin1", at + 4, at + 8), d = b.subarray(at + 8, at + 8 + n); if (k === "PLTE") pal = d; if (k === "IDAT") parts.push(d); at += 12 + n; }
  const raw = zlib.inflateSync(Buffer.concat(parts)), line = 1 + w / 2, data = new Uint8ClampedArray(w * h * 4);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const v = raw[y * line + 1 + (x >> 1)] >> (x & 1 ? 0 : 4) & 15; data.set([pal[v * 3], pal[v * 3 + 1], pal[v * 3 + 2], 255], (y * w + x) * 4); }
  return { width: w, height: h, data };
}
const crc = b => { let c = ~0; for (const v of b) { c ^= v; for (let k = 0; k < 8; k++) c = c >>> 1 ^ (c & 1 ? 0xedb88320 : 0); } return ~c >>> 0; };
function save(name, image, times) {
  const W = image.width * times, H = image.height * times, raw = Buffer.alloc((W * 3 + 1) * H);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) for (let k = 0; k < 3; k++) raw[y * (W * 3 + 1) + 1 + x * 3 + k] = image.data[((y / times | 0) * image.width + (x / times | 0)) * 4 + k];
  const chunk = (k, d) => { const b = Buffer.concat([Buffer.from(k, "latin1"), d]), n = Buffer.alloc(4), c = Buffer.alloc(4); n.writeUInt32BE(d.length); c.writeUInt32BE(crc(b)); return Buffer.concat([n, b, c]); };
  const head = Buffer.alloc(13); head.writeUInt32BE(W, 0); head.writeUInt32BE(H, 4); head[8] = 8; head[9] = 2;
  fs.writeFileSync(path.join(OUT, name), Buffer.concat([Buffer.from("89504e470d0a1a0a", "hex"), chunk("IHDR", head), chunk("IDAT", zlib.deflateSync(raw)), chunk("IEND", Buffer.alloc(0))]));
}

let shown;
const canvas = () => { let bitmap; const c = { width: 0, height: 0, getContext: () => ({ drawImage: b => { bitmap = b; }, getImageData: () => bitmap, putImageData: i => { shown = i; }, createImageData: (w, h) => ({ width: w, height: h, data: new Uint8ClampedArray(w * h * 4) }) }) }; return c; };
const html = fs.readFileSync(path.join(__dirname, "page.html"), "utf8"), things = {};
const element = id => { if (!html.includes(`id="${id}"`)) throw new Error("no element " + id); return things[id] ||= { ...canvas(), attributes: {}, listeners: {}, setAttribute(k, v) { this.attributes[k] = v; }, addEventListener(k, f) { this.listeners[k] = f; } }; };
const keys = {};
const world = vm.createContext({ console, Math, performance, setTimeout, matchMedia: () => ({ matches: false }), requestAnimationFrame: () => 0, addEventListener: (k, f) => { keys[k] = f; },
  document: { getElementById: element, createElement: canvas }, createImageBitmap: async b => decode(b),
  fetch: async name => { const b = fs.readFileSync(path.join(ROOT, name)); return { ok: true, json: async () => JSON.parse(b), blob: async () => b }; } });
vm.runInContext(fs.readFileSync(path.join(__dirname, "demo.js"), "utf8"), world);
const run = code => vm.runInContext(code, world);

(async () => {
  while (!run("kind.at.filter(Boolean).length === 128")) await new Promise(r => setTimeout(r, 50));
  console.log("loaded; hint:", things.hint && things.hint.textContent);
  for (const a of [true, false]) {
    run(`start(); way_a = ${a}; by_robot = true; free();`);
    console.log(a ? "rails:" : "map:", JSON.stringify(run(`(() => { let snow = 0, l = 0; const laps = [], place = []; for (let i = 0; i < 6000; i++) { step(); const q = way_a ? at(me.s, me.lat) : me; if (under(q.x, q.y)) snow++;
      if (me.lap !== l) { l = me.lap; laps.push(i / 50); place.push(others.filter(o => o.s > me.s).length + 1); } }
      const t = performance.now(); for (let i = 0; i < 50; i++) draw(); return { off_the_road: snow / 6000, laps, place, ms_to_draw: (performance.now() - t) / 50 }; })()`)));
    for (const [k, n] of [[60, 0], [330, 1], [620, 2], [900, 3], [1180, 4], [1420, 5]]) { run(`start(); free(); for (let i = 0; i < ${k}; i++) step(); draw();`); save(`${a ? "rails" : "turn"}_${n}.png`, shown, 2); }
  }
  for (const name of ["tiled", "maps", "plain"]) {
    things.kind.value = name;
    run('$("kind").onchange()');
    while (!run("kind.at.filter(Boolean).length === kind.parts")) await new Promise(r => setTimeout(r, 50));
    run("way_a = false; start(); free(); for (let i = 0; i < 900; i++) step(); draw();"); save(`kind_${name}.png`, shown, 2);
    console.log(name, things.mem_b.textContent, things.copy_b.textContent, things.angles.textContent);
  }
  // by hand: the keys, the wall of water, the way back
  keys.keydown({ code: "ArrowLeft", preventDefault() {} });
  console.log("by hand:", run("start(); free(); for (let i = 0; i < 400; i++) step(); JSON.stringify([by_robot, me.v, under(me.x, me.y), me.lap, Math.round(me.s)])"), things.pilot.attributes);
  run("choose(true); for (let i = 0; i < 400; i++) step(); draw()");
  save("rails_left.png", shown, 2);
  console.log("on rails, always left:", run("JSON.stringify([me.v, me.lat, me.lap])"));
  keys.keyup({ code: "ArrowLeft" });
})();
