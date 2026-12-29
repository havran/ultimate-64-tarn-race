// Renders the views of a track in the colours of the C64: rails/scene.py starts it and has the numbers of the scene.
// 1. views.raw: the way seen by a camera that drives on it, a view for each step. 2. maps.raw: the whole track from a high camera without perspective, for each of ANGLES directions.
// Both as multicolour bitmaps: a point is two of 320, in each cell of 4 x 8 points three free colours and one for the whole region.
use std::fs;
use std::sync::atomic::{AtomicUsize, Ordering};

const PALETTE: [[u8; 3]; 16] = [[0, 0, 0], [0xf7, 0xf7, 0xf7], [0x8d, 0x2f, 0x34], [0x6a, 0xd4, 0xcd], [0x98, 0x35, 0xa4], [0x4c, 0xb4, 0x42], [0x2c, 0x29, 0xb1], [0xef, 0xef, 0x5d],
    [0x98, 0x4e, 0x20], [0x5b, 0x38, 0x00], [0xd1, 0x67, 0x6d], [0x4a, 0x4a, 0x4a], [0x7b, 0x7b, 0x7b], [0x9f, 0xef, 0x93], [0x6d, 0x6a, 0xef], [0xb2, 0xb2, 0xb2]];
const W: usize = 208;
const H: usize = 128;
const HORIZON: usize = 40;
const EYE: f64 = 40.;
const FX: f64 = 160.;
const FY: f64 = 150.;
const SIZES: usize = 16;
const DIRS: usize = 24;
const NEAR: f64 = 72.;
const FAR: f64 = 560.;
const SX: usize = 4;
const SY: usize = 3;        // samples of a point
const ANGLES: usize = 64;
const TILT: f64 = 0.6;
const UP: f64 = 0.8;      // of the map that turns: a texel to the front, a texel up, in lines
const BAND: usize = 16;                         // rows of the map that share 256 characters, when it is text
const G: usize = 2;                             // samples of the ground for a texel
const GROUND: usize = 1024 * G;

struct Tokens<'a> { all: std::str::SplitWhitespace<'a> }
impl<'a> Tokens<'a> {
    fn word(&mut self) -> &'a str { self.all.next().expect("the scene is too short") }
    fn f(&mut self) -> f64 { self.word().parse().unwrap() }
    fn n(&mut self) -> usize { self.word().parse().unwrap() }
    fn name(&mut self, name: &str) { assert_eq!(self.word(), name) }
}
type P3 = [f64; 3];
struct Tri { colour: usize, p: [P3; 3] }
struct Picture { w: usize, h: usize, cells: Vec<u8> }
struct Board { picture: usize, mirror: bool, x: f64, y: f64, size: f64 }

struct Buffer { w: usize, h: usize, rgb: Vec<[u8; 3]>, near: Vec<f32> }
impl Buffer {
    fn new(w: usize, h: usize) -> Self { Buffer { w, h, rgb: vec![[0; 3]; w * h], near: vec![0.; w * h] } }
    /// a triangle on the screen; the third number is larger when it is nearer, and linear on the screen
    fn triangle(&mut self, p: [[f64; 3]; 3], colour: [u8; 3]) {
        let [a, b, c] = p;
        let area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]);
        if area.abs() < 1e-9 { return }
        let low = |i: usize| a[i].min(b[i]).min(c[i]).max(0.).floor() as usize;
        let high = |i: usize, most: usize| (a[i].max(b[i]).max(c[i]).ceil().max(0.) as usize).min(most);
        for y in low(1)..high(1, self.h) {
            for x in low(0)..high(0, self.w) {
                let (px, py) = (x as f64 + 0.5, y as f64 + 0.5);
                let u = ((px - a[0]) * (c[1] - a[1]) - (py - a[1]) * (c[0] - a[0])) / area;
                let v = ((b[0] - a[0]) * (py - a[1]) - (b[1] - a[1]) * (px - a[0])) / area;
                if u < 0. || v < 0. || u + v > 1. { continue }
                let z = (a[2] + u * (b[2] - a[2]) + v * (c[2] - a[2])) as f32;
                let i = y * self.w + x;
                if z > self.near[i] { self.near[i] = z; self.rgb[i] = colour }
            }
        }
    }
    /// a flat picture that stands at x (its middle), y (its foot)
    fn board(&mut self, x: f64, y: f64, z: f64, sx: f64, sy: f64, pic: &Picture, mirror: bool) {
        let (w, h) = (pic.w as f64 * sx, pic.h as f64 * sy);
        for sy_ in (y - h).max(0.) as usize..(y.max(0.) as usize).min(self.h) {
            for sx_ in (x - w / 2.).max(0.) as usize..((x + w / 2.).max(0.) as usize).min(self.w) {
                let mut c = ((sx_ as f64 + 0.5 - x + w / 2.) / sx) as usize;
                let r = ((sy_ as f64 + 0.5 - y + h) / sy) as usize;
                if c >= pic.w || r >= pic.h { continue }
                if mirror { c = pic.w - 1 - c }
                let cell = pic.cells[r * pic.w + c];
                let i = sy_ * self.w + sx_;
                if cell < 16 && z as f32 > self.near[i] { self.near[i] = z as f32; self.rgb[i] = PALETTE[cell as usize] }
            }
        }
    }
}

fn lab(c: [f64; 3]) -> [f64; 3] {               // Oklab: distances as we see them
    let l = c.map(|v| { let v = v / 255.; if v <= 0.04045 { v / 12.92 } else { ((v + 0.055) / 1.055).powf(2.4) } });
    let m = [0.4122214708 * l[0] + 0.5363325363 * l[1] + 0.0514459929 * l[2], 0.2119034982 * l[0] + 0.6806995451 * l[1] + 0.1073969566 * l[2],
             0.0883024619 * l[0] + 0.2817188376 * l[1] + 0.6299787005 * l[2]].map(f64::cbrt);
    [0.2104542553 * m[0] + 0.7936177850 * m[1] - 0.0040720468 * m[2], 1.9779984951 * m[0] - 2.4285922050 * m[1] + 0.4505937099 * m[2], 0.0259040371 * m[0] + 0.7827717662 * m[1] - 0.8086757660 * m[2]]
}

/// The buffer as a bitmap of the C64. common: the colour that all cells have, for each row of cells; hidden: rows of which only the middle is needed
fn bitmap(b: &Buffer, common: &dyn Fn(usize) -> usize, labs: &[[f64; 3]; 16]) -> Vec<u8> {
    let (w, h) = (b.w / SX, b.h / SY);
    let mut out = vec![0u8; w * h];
    const BAYER: [[f64; 4]; 4] = [[0., 8., 2., 10.], [12., 4., 14., 6.], [3., 11., 1., 9.], [15., 7., 13., 5.]];
    for row in 0..h / 8 {
        for column in 0..w / 4 {
            let mut far = [[0f64; 16]; 32];
            for i in 0..32 {
                let (x, y) = (column * 4 + i % 4, row * 8 + i / 4);
                let mut sum = [0f64; 3];
                for sy in 0..SY { for sx in 0..SX { let c = b.rgb[(y * SY + sy) * b.w + x * SX + sx]; for k in 0..3 { sum[k] += c[k] as f64 } } }
                let mut c = lab(sum.map(|v| v / (SX * SY) as f64));
                c[0] += (BAYER[y % 4][x % 4] / 15. - 0.5) * 0.07;
                for k in 0..16 { far[i][k] = (0..3).map(|j| { let d = c[j] - labs[k][j]; if j == 0 { d * d } else { d * d * 1.6 } }).sum() }
            }
            let ground = common(row);
            let base: [f64; 32] = std::array::from_fn(|i| far[i][ground]);
            let mut best = (1e9, [0usize; 3]);
            for p in 0..16 {
                let one: [f64; 32] = std::array::from_fn(|i| base[i].min(far[i][p]));
                for q in p + 1..16 {
                    let two: [f64; 32] = std::array::from_fn(|i| one[i].min(far[i][q]));
                    for r in q + 1..16 {
                        let mut sum = 0.;
                        for i in 0..32 { sum += two[i].min(far[i][r]) }
                        if sum < best.0 { best = (sum, [p, q, r]) }
                    }
                }
            }
            for i in 0..32 {
                let mut c = ground;
                for k in best.1 { if far[i][k] < far[i][c] { c = k } }
                out[(row * 8 + i / 4) * w + column * 4 + i % 4] = c as u8;
            }
        }
    }
    out
}

struct Text { points: Vec<u8>, set: Vec<u8>, cells: Vec<u8>, colours: Vec<u8>, wrong: f64 }

/// Some rows of the buffer (from, down) in text mode: each cell is one of "most" characters (8 bytes) and one of the colours 0, 2, 3, 7 (text mode allows only 0 to 7), three colours are the same everywhere.
/// The characters are found by k-means: first those cells that are drawn worst, then each character becomes what its cells need.
fn characters(b: &Buffer, most: usize, labs: &[[f64; 3]; 16], from: usize, down: usize) -> Text {
    const SHARED: [usize; 3] = [11, 1, 6];
    let (w, h) = (b.w / SX, down * 8);
    let across = w / 4;
    let mut need: Vec<[[f32; 4]; 32]> = Vec::with_capacity(across * down);      // for each cell and point: how wrong each of the four colours is
    let mut own = vec![];
    for row in 0..down { for column in 0..across {
        let far: [[f32; 16]; 32] = std::array::from_fn(|i| {
            let (x, y) = (column * 4 + i % 4, (from + row) * 8 + i / 4);
            let mut sum = [0f64; 3];
            for sy in 0..SY { for sx in 0..SX { let c = b.rgb[(y * SY + sy) * b.w + x * SX + sx]; for k in 0..3 { sum[k] += c[k] as f64 } } }
            let c = lab(sum.map(|v| v / (SX * SY) as f64));
            std::array::from_fn(|k| (0..3).map(|j| { let d = c[j] - labs[k][j]; if j == 0 { d * d } else { d * d * 1.6 } }).sum::<f64>() as f32)
        });
        let wrong = |p: usize| (0..32).map(|i| SHARED.iter().map(|&k| far[i][k]).fold(far[i][p], f32::min)).sum::<f32>();
        let p = [0usize, 2, 3, 7].iter().copied().min_by(|&p, &q| wrong(p).total_cmp(&wrong(q))).unwrap();
        own.push(p);
        need.push(std::array::from_fn(|i| [far[i][SHARED[0]], far[i][SHARED[1]], far[i][SHARED[2]], far[i][p]]));
    } }
    let best = |n: &[[f32; 4]; 32]| -> [u8; 32] { std::array::from_fn(|i| (0..4).min_by(|&p, &q| n[i][p].total_cmp(&n[i][q])).unwrap() as u8) };
    let wrong = |n: &[[f32; 4]; 32], c: &[u8; 32]| (0..32).map(|i| n[i][c[i] as usize]).sum::<f32>();
    let least: Vec<f32> = need.iter().map(|n| wrong(n, &best(n))).collect();
    let mut set: Vec<[u8; 32]> = vec![[0; 32], [1; 32], [2; 32]];
    let mut now: Vec<(f32, usize)> = need.iter().map(|n| (0..3).map(|k| (wrong(n, &set[k]), k)).min_by(|a, b| a.0.total_cmp(&b.0)).unwrap()).collect();
    while set.len() < most {
        let worst = (0..need.len()).max_by(|&a, &b| (now[a].0 - least[a]).total_cmp(&(now[b].0 - least[b]))).unwrap();
        if now[worst].0 - least[worst] < 1e-6 { break }
        set.push(best(&need[worst]));
        for i in 0..need.len() { let d = wrong(&need[i], &set[set.len() - 1]); if d < now[i].0 { now[i] = (d, set.len() - 1) } }
    }
    for _ in 0..12 {
        let mut sums = vec![[[0f32; 4]; 32]; set.len()];
        let mut used = vec![false; set.len()];
        for (n, &(_, k)) in need.iter().zip(&now) { used[k] = true; for i in 0..32 { for j in 0..4 { sums[k][i][j] += n[i][j] } } }
        for k in 3..set.len() { if used[k] { set[k] = best(&sums[k]) } }
        for (i, n) in need.iter().enumerate() { now[i] = (0..set.len()).map(|k| (wrong(n, &set[k]), k)).min_by(|a, b| a.0.total_cmp(&b.0)).unwrap() }
    }
    let mut out = vec![0u8; w * h];
    for i in 0..need.len() { for j in 0..32 {
        let c = set[now[i].1][j] as usize;
        out[(i / across * 8 + j / 4) * w + i % across * 4 + j % 4] = if c == 3 { own[i] } else { SHARED[c] } as u8;
    } }
    // as the C64 has it: 8 bytes for each character, the characters of the cells, their colours
    let set = (0..most * 8).map(|i| set.get(i / 8).map_or(0, |c| (0..4).fold(0, |v, j| v << 2 | [1, 2, 0, 3][c[i % 8 * 4 + j] as usize]))).collect();
    Text { points: out, set, cells: now.iter().map(|n| n.1 as u8).collect(), colours: own.iter().map(|&c| c as u8 | 8).collect(), wrong: now.iter().map(|n| n.0 as f64).sum() }
}

struct World { mips: Vec<Vec<[u8; 3]>>, kinds: Vec<u8> }
impl World {
    /// the ground at a place, middled over about "size" texels
    fn at(&self, x: f64, y: f64, size: f64) -> [u8; 3] {
        let level = ((size * G as f64).max(1.).log2().round() as usize).min(self.mips.len() - 1);
        let n = GROUND >> level;
        let scale = n as f64 / 1024.;
        let (u, v) = (x * scale, y * scale);
        if u < 0. || v < 0. || u >= n as f64 || v >= n as f64 { return if ((x / 6.).floor() + (y / 9.).floor() * 5.).rem_euclid(23.) < 1. && size < 4. { PALETTE[14] } else { PALETTE[6] } }
        self.mips[level][v as usize * n + u as usize]
    }
}

fn hash(x: i64, y: i64) -> f64 {
    let mut h = (x.wrapping_mul(374761393) ^ y.wrapping_mul(668265263)) as u64;
    h = (h ^ (h >> 13)).wrapping_mul(1274126177);
    ((h ^ (h >> 16)) & 0xffff) as f64 / 65536.
}

fn threads<F: Fn(usize) + Sync>(count: usize, f: F) {
    let next = AtomicUsize::new(0);
    std::thread::scope(|s| for _ in 0..8 { s.spawn(|| loop { let i = next.fetch_add(1, Ordering::Relaxed); if i >= count { break } f(i) }); });
}

fn main() {
    let folder = std::env::args().nth(1).unwrap();
    let text = fs::read_to_string(format!("{folder}/scene.txt")).unwrap();
    let mut t = Tokens { all: text.split_whitespace() };
    t.name("path");
    let (n, whole) = (t.n(), t.f());
    let path: Vec<[f64; 2]> = (0..n).map(|_| [t.f(), t.f()]).collect();
    t.name("views");
    let (views, first) = (t.n(), t.f());
    let way: Vec<P3> = (0..views).map(|_| [t.f(), t.f(), t.f()]).collect();
    t.name("waves");
    let count = t.n();
    let waves: Vec<P3> = (0..count).map(|_| [t.f(), t.f(), t.f()]).collect();
    t.name("ground");
    let (half, border) = (t.f(), t.f());
    let fours = |t: &mut Tokens, name: &str| { t.name(name); let n = t.n(); (0..n).map(|_| [t.f(), t.f(), t.f(), t.f()]).collect::<Vec<_>>() };
    let lakes = fours(&mut t, "lakes");
    let fill = fours(&mut t, "fill");
    t.name("pads");
    let count = t.n();
    let pads: Vec<(usize, usize, bool)> = (0..count).map(|_| (t.n(), t.n(), t.word() == "P")).collect();
    let tris: Vec<Vec<Tri>> = (0..2).map(|_| { t.name("tris"); let n = t.n(); (0..n).map(|_| Tri { colour: t.n(), p: std::array::from_fn(|_| std::array::from_fn(|_| t.f())) }).collect() }).collect();
    t.name("pictures");
    let count = t.n();
    let pictures: Vec<Picture> = (0..count).map(|_| { let (w, h) = (t.n(), t.n()); Picture { w, h, cells: (0..w * h).map(|_| t.n() as u8).collect() } }).collect();
    let boards: Vec<Vec<Board>> = (0..2).map(|_| { t.name("boards"); let n = t.n(); (0..n).map(|_| Board { picture: t.n(), mirror: t.n() == 1, x: t.f(), y: t.f(), size: t.f() }).collect() }).collect();
    t.name("craft");
    let count = t.n();
    let craft: Vec<(usize, Vec<P3>)> = (0..count).map(|_| { let (c, n) = (t.n(), t.n()); (c, (0..n).map(|_| [t.f(), t.f(), t.f()]).collect()) }).collect();

    // ---- the ground. The rules are those of fields() in ../tarn-race/tools/gen.py: the distance to the way tells road, kerb and snow; shore and lakes
    let mut along = vec![0f64];
    for i in 0..n { let (a, b) = (path[i], path[(i + 1) % n]); along.push(along[i] + (a[0] - b[0]).hypot(a[1] - b[1])) }
    let mut rows: Vec<(Vec<[u8; 3]>, Vec<u8>)> = (0..GROUND).map(|_| (vec![], vec![])).collect();
    {
        let cells: Vec<std::sync::Mutex<&mut (Vec<[u8; 3]>, Vec<u8>)>> = rows.iter_mut().map(std::sync::Mutex::new).collect();
        threads(GROUND, |j| {
            let (mut line, mut kinds) = (Vec::with_capacity(GROUND), Vec::with_capacity(GROUND));
            for i in 0..GROUND {
                let (x, y) = ((i as f64 + 0.5) / G as f64, (j as f64 + 0.5) / G as f64);
                let near = (0..n).step_by(8).min_by(|&a, &b| { let d = |k: usize| (path[k][0] - x).powi(2) + (path[k][1] - y).powi(2); d(a).total_cmp(&d(b)) }).unwrap();
                let (mut best, mut s) = (1e9f64, 0.);
                for q in near + n - 12..near + n + 12 {
                    let (a, b) = (path[q % n], path[(q + 1) % n]);
                    let (dx, dy) = (b[0] - a[0], b[1] - a[1]);
                    let k = (((x - a[0]) * dx + (y - a[1]) * dy) / (dx * dx + dy * dy)).clamp(0., 1.);
                    let d = (a[0] + dx * k - x).hypot(a[1] + dy * k - y);
                    if d < best { best = d; s = along[q % n] + k * (along[q % n + 1] - along[q % n]) }
                }
                let mut within = false;
                for q in (0..n).step_by(8) {
                    let (a, b) = (path[q], path[(q + 8) % n]);
                    if (a[1] > y) != (b[1] > y) && x < a[0] + (y - a[1]) / (b[1] - a[1]) * (b[0] - a[0]) { within = !within }
                }
                let (tx, ty, tiles) = (x / 16., y / 16., best / 16.);
                let mut water = -9f64;
                if !within {
                    let shore = (half + 1.7).max(5.5 + 0.4 * waves.iter().map(|w| (tx * w[0] + ty * w[1] + w[2]).sin()).sum::<f64>());
                    water = (tiles - shore).max(border - tx.min(ty).min(64. - tx).min(64. - ty)) - fill.iter().map(|f| f[3] * (1. - ((tx - f[0]) / f[2]).hypot((ty - f[1]) / f[2])).max(0.)).sum::<f64>();
                }
                for l in &lakes {
                    let (dx, dy) = (tx - l[0], ty - l[1]);
                    let q = (dx / l[2]).hypot(dy / l[3]);
                    water = water.max((tiles - half - 1.65).min((1. - q) * q / (dx / l[2] / l[2]).hypot(dy / l[3] / l[3]).max(1e-6)));
                }
                let (road, water) = (best - half * 16., water * 16.);
                let (cx, cy) = (x as i64, y as i64);
                let (tile_x, tile_y) = ((x / 16.) as usize, (y / 16.) as usize);
                let from_line = (s - first).rem_euclid(whole);
                let mut c = if road < 0. {
                    let grain = hash(cx / 5, cy / 5);
                    if from_line < 10. { if ((from_line / 5.) as i64 + (best * if (tx - path[0][0]).is_nan() { 0. } else { 0.2 }) as i64) % 2 == 0 { 1 } else { 0 } }
                    else if grain < 0.05 && (cx % 5 < 3) && (cy % 5 < 3) { 12 } else { 11 }
                } else if road < 5. { if (s / 10.4) as i64 % 2 == 0 { 2 } else { 1 } }
                else if water < -3. {
                    let (a, b) = (cx.rem_euclid(9), cy.rem_euclid(9));
                    let grain = hash(cx.div_euclid(9) + 77, cy.div_euclid(9));
                    if grain < 0.13 && ((a - 4).abs() + (b - 4).abs() < 3) { 14 } else if grain > 0.93 && a < 6 && b < 4 { 3 } else { 1 }
                } else if water < 1. { 15 } else if water < 4. { 3 } else {
                    let grain = hash(cx.div_euclid(12) - 9, cy.div_euclid(6));
                    if grain < 0.14 && cy.rem_euclid(6) < 2 { 3 } else if grain > 0.75 && cy.rem_euclid(6) < 3 { 14 } else { 6 }
                };
                for &(px, py, pad) in &pads { if tile_x == px && tile_y == py && road < 0. {
                    let (u, v) = (cx % 16, cy % 16);
                    c = if pad { if (v + (2 * u - 15).abs() / 2) % 8 < 4 { 7 } else { 8 } } else if v % 8 < 3 { 1 } else if v % 8 < 6 { 10 } else { 4 };
                } }
                line.push(PALETTE[c]);
                kinds.push(if road < 5. { 0 } else if water < 1. { 1 } else { 6 });
            }
            **cells[j].lock().unwrap() = (line, kinds);
        });
    }
    let mut mips = vec![rows.iter().flat_map(|r| r.0.iter().copied()).collect::<Vec<_>>()];
    let mut size = GROUND;
    while size > 32 {
        let old = mips.last().unwrap();
        let half = size / 2;
        mips.push((0..half * half).map(|i| { let (x, y) = (i % half * 2, i / half * 2);
            std::array::from_fn(|k| ([(0, 0), (1, 0), (0, 1), (1, 1)].iter().map(|(a, b)| old[(y + b) * size + x + a][k] as u32).sum::<u32>() / 4) as u8) }).collect());
        size = half;
    }
    let small: Vec<u8> = (0..256 * 256).map(|i| rows[(i / 256) * 4 * G + 2 * G].1[(i % 256) * 4 * G + 2 * G]).collect();
    fs::write(format!("{folder}/ground.raw"), small).unwrap();
    let world = World { mips, kinds: vec![] };
    let _ = &world.kinds;
    let labs: [[f64; 3]; 16] = std::array::from_fn(|i| lab(PALETTE[i].map(|v| v as f64)));

    // ---- the sky: a panorama, 1005 points of 320 for a full turn
    let round = 2. * std::f64::consts::PI * FX;
    let peaks: Vec<[f64; 3]> = (0..34).map(|i| { let far = i < 18; [hash(i, 3) * round, if far { 9. + hash(i, 5) * 6. } else { 13. + hash(i, 5) * 14. }, if far { 1. } else { 0. }] }).collect();
    let sky = |a: f64, y: f64| -> usize {
        // y: lines above the horizon
        let turn = |c: f64| (a - c + round * 1.5).rem_euclid(round) - round / 2.;
        for &[c, h, far] in peaks.iter().rev() {
            let d = turn(c);
            if y < h - d.abs() * 0.62 { return if h - y < h * 0.3 + (d * 0.8).sin() * 1.5 { 1 } else if d < 0. { if far > 0. { 14 } else { 4 } } else { if far > 0. { 12 } else { 6 } } }
        }
        for &(c, h, r) in &[(230., 27., 9.), (640., 31., 5.)] {
            let (d, e) = (turn(c), y - h);
            if d * d + e * e < r * r { return if (d + r * 0.3).hypot(e - r * 0.3) < r * 0.5 { 1 } else if d - e < r * 0.5 { 7 } else { 8 } }
        }
        for i in 0..7 {
            let (d, e) = (turn(hash(i, 40) * round), y - 20. - hash(i, 41) * 16.);
            if e.abs() < 2.5 && d.abs() < 16. + hash(i, 42) * 22. - e.abs() * 7. { return 1 }
        }
        if y > 28. { 6 } else if y > 14. { 14 } else { 3 }
    };

    // ---- the views from the way
    let done: Vec<std::sync::Mutex<(Vec<u8>, u16)>> = (0..views).map(|_| Default::default()).collect();
    threads(views, |v| {
        let [cx, cy, look] = way[v];
        let (dx, dy) = (look.cos(), look.sin());
        let mut b = Buffer::new(W * SX, H * SY);
        let across = |sx: usize| (sx as f64 + 0.5) * 2. / SX as f64 - W as f64;      // points of 320 from the middle
        for sy in 0..b.h {
            let y = (sy as f64 + 0.5) / SY as f64 - HORIZON as f64;
            for sx in 0..b.w {
                let u = across(sx);
                b.rgb[sy * W * SX + sx] = if y < 0. { PALETTE[sky((look * FX + u).rem_euclid(round), -y)] } else {
                    let z = FY * EYE / y;
                    let deep = z * z / (FY * EYE) / SY as f64;
                    if z > 2600. { PALETTE[6] } else { world.at(cx + dx * z - dy * u * z / FX, cy + dy * z + dx * u * z / FX, (deep * 0.8).min(z / FX * 3.).max(z / FX * 0.5)) }
                };
            }
        }
        let see = |p: P3| { let (rx, ry) = (p[0] - cx, p[1] - cy); [-dy * rx + dx * ry, p[2] - EYE, dx * rx + dy * ry] };
        let show = |q: P3| [(W as f64 + q[0] * FX / q[2]) * SX as f64 / 2., (HORIZON as f64 - q[1] * FY / q[2]) * SY as f64, 1. / q[2]];
        const CLOSE: f64 = 9.;
        for t in &tris[0] {
            let p = t.p.map(see);
            if p.iter().all(|q| q[2] < CLOSE || q[2] > 1500.) { continue }
            let mut cut: Vec<P3> = vec![];
            for i in 0..3 {
                let (a, b) = (p[i], p[(i + 1) % 3]);
                if a[2] >= CLOSE { cut.push(a) }
                if (a[2] >= CLOSE) != (b[2] >= CLOSE) { let k = (CLOSE - a[2]) / (b[2] - a[2]); cut.push([a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k, CLOSE]) }
            }
            for i in 1..cut.len().saturating_sub(1) { b.triangle([show(cut[0]), show(cut[i]), show(cut[i + 1])], PALETTE[t.colour]) }
        }
        for o in &boards[0] {
            let q = see([o.x, o.y, 0.]);
            if q[2] < 30. || q[2] > 900. { continue }
            let s = show(q);
            b.board(s[0], s[1], s[2], o.size * FX / q[2] * SX as f64 / 2., o.size * FY / q[2] * SY as f64, &pictures[o.picture], o.mirror);
        }
        // which of the distances of the rivals can be seen: nothing in front of the middle of the road
        let mut seen = 0u16;
        for k in 0..SIZES {
            let z = NEAR * (FAR / NEAR).powf(k as f64 / (SIZES - 1) as f64);
            let i = (v as f64 + (z / (whole / views as f64))) as usize % views;
            let s = show(see([way[i][0], way[i][1], 8.]));
            let (x, y) = (s[0] as isize, s[1] as isize);
            if s[2] > 0. && (x < 0 || y < 0 || x >= b.w as isize || y >= b.h as isize || b.near[y as usize * b.w + x as usize] as f64 <= s[2] * 1.02) { seen |= 1 << k }
        }
        *done[v].lock().unwrap() = (bitmap(&b, &|row| if row < HORIZON / 8 { 14 } else { 11 }, &labs), seen);
    });
    fs::write(format!("{folder}/views.raw"), done.iter().flat_map(|d| d.lock().unwrap().0.clone()).collect::<Vec<u8>>()).unwrap();
    fs::write(format!("{folder}/seen.raw"), done.iter().flat_map(|d| d.lock().unwrap().1.to_le_bytes()).collect::<Vec<u8>>()).unwrap();

    // ---- the map that turns
    let band = std::env::args().nth(2).map_or(BAND, |v| v.parse().unwrap());
    let flat: Vec<std::sync::Mutex<(Vec<u8>, String)>> = (0..ANGLES).map(|_| Default::default()).collect();
    let tiled: Vec<std::sync::Mutex<(Vec<u8>, Vec<u8>, f64)>> = (0..ANGLES).map(|_| Default::default()).collect();
    threads(ANGLES, |a| {
        let look = a as f64 * 2. * std::f64::consts::PI / ANGLES as f64;
        let (dx, dy) = (look.cos(), look.sin());
        let to = |x: f64, y: f64, h: f64| { let (rx, ry) = (x - 512., y - 512.); [-dy * rx + dx * ry, -(dx * rx + dy * ry) * TILT - h * UP] };
        let (mut x0, mut x1, mut y0, mut y1) = (1e9f64, -1e9f64, 1e9f64, -1e9f64);
        for p in &path { let q = to(p[0], p[1], 0.); x0 = x0.min(q[0]); x1 = x1.max(q[0]); y0 = y0.min(q[1]); y1 = y1.max(q[1]) }
        let (x0, y0) = (((x0 - 176.) / 8.).floor() * 8., ((y0 - 112.) / 8.).floor() * 8.);
        let (w, h) = (((x1 + 176. - x0) / 8.).ceil() as usize * 4, ((y1 + 56. - y0) / 8.).ceil() as usize * 8);
        let mut b = Buffer::new(w * SX, h * SY);
        for sy in 0..b.h { for sx in 0..b.w {
            let (u, v) = ((sx as f64 + 0.5) * 2. / SX as f64 + x0, -((sy as f64 + 0.5) / SY as f64 + y0) / TILT);
            b.rgb[sy * w * SX + sx] = world.at(512. + dx * v - dy * u, 512. + dy * v + dx * u, 0.5);
        } }
        // nearer: farther down on the ground, or higher
        let show = |p: &P3| { let q = to(p[0], p[1], p[2]); let deep = dx * (p[0] - 512.) + dy * (p[1] - 512.); [(q[0] - x0) * SX as f64 / 2., (q[1] - y0) * SY as f64, 5000. - deep * UP + p[2] * TILT] };
        for t in &tris[1] { b.triangle([show(&t.p[0]), show(&t.p[1]), show(&t.p[2])], PALETTE[t.colour]) }
        for o in &boards[1] { let s = show(&[o.x, o.y, 0.]); b.board(s[0], s[1], s[2] + 4., o.size * SX as f64 / 2., o.size * 0.9 * SY as f64, &pictures[o.picture], o.mirror) }
        *flat[a].lock().unwrap() = (bitmap(&b, &|_| 11, &labs), format!("{} {} {} {}\n", w, h, -x0, -y0));
        // bands of rows, each with a set of 256 characters of its own: when a band is as high as the window, two sets are seen at most, one line interrupt changes them
        let bands: Vec<Text> = (0..h / 8).step_by(band).map(|from| characters(&b, 256, &labs, from, band.min(h / 8 - from))).collect();
        let mut data = vec![];
        for part in [(|t| &t.set) as fn(&Text) -> &Vec<u8>, |t| &t.cells, |t| &t.colours] { for t in &bands { data.extend(part(t)) } }
        *tiled[a].lock().unwrap() = (bands.iter().flat_map(|t| t.points.clone()).collect(), data, bands.iter().map(|t| t.wrong).sum());
    });
    fs::write(format!("{folder}/maps.raw"), flat.iter().flat_map(|d| d.lock().unwrap().0.clone()).collect::<Vec<u8>>()).unwrap();
    fs::write(format!("{folder}/tiled.raw"), tiled.iter().flat_map(|d| d.lock().unwrap().0.clone()).collect::<Vec<u8>>()).unwrap();
    println!("text with bands of {band}: {:.0} wrong", tiled.iter().map(|d| d.lock().unwrap().2).sum::<f64>());
    fs::write(format!("{folder}/tiled.bin"), tiled.iter().flat_map(|d| d.lock().unwrap().1.clone()).collect::<Vec<u8>>()).unwrap();
    fs::write(format!("{folder}/maps.txt"), flat.iter().map(|d| d.lock().unwrap().1.clone()).collect::<String>()).unwrap();

    // ---- the hovercraft as sprites: for each distance and direction, 32 x 32 points, its place on the ground is the point 16, 26. 0 nothing, 1 black, 2 white, 3 its colour, 4 the second one
    let mut all = vec![];
    for flat in [false, true] {
        for k in 0..if flat { 1 } else { SIZES } {
            let z = NEAR * (FAR / NEAR).powf(k as f64 / (SIZES - 1) as f64);
            for d in 0..DIRS {
                let w = d as f64 * 2. * std::f64::consts::PI / DIRS as f64;     // to the right
                let mut b = Buffer::new(32 * SX, 32 * SY);
                for (tone, f) in &craft {
                    let q: Vec<P3> = f.iter().map(|p| {
                        let (x, deep) = (p[0] * w.cos() + p[1] * w.sin(), p[1] * w.cos() - p[0] * w.sin());
                        if flat { [(16. + x / 2.) * SX as f64, (26. - deep * TILT - p[2] * UP) * SY as f64, 5000. - deep * UP + p[2] * TILT] }
                        else { let far = z + deep; [(16. + x * FX / far / 2.) * SX as f64, (26. + (EYE - p[2]) * FY / far - EYE * FY / z) * SY as f64, 1. / far] }
                    }).collect();
                    for i in 1..q.len() - 1 { b.triangle([q[0], q[i], q[i + 1]], [*tone as u8 + 1, 0, 0]) }
                }
                for y in 0..32 { for x in 0..32 {
                    let mut count = [0; 5];
                    for sy in 0..SY { for sx in 0..SX { count[b.rgb[(y * SY + sy) * 32 * SX + x * SX + sx][0] as usize] += 1 } }
                    all.push(if count[0] * 2 >= SX * SY { 0 } else { (1..5).max_by_key(|&i| count[i]).unwrap() as u8 });
                } }
            }
        }
    }
    // a dark line around each
    let old = all.clone();
    for i in 0..all.len() { if old[i] == 0 {
        let (x, y, p) = (i % 32, i / 32 % 32, i / 1024 * 1024);
        let full = |a: usize, b: usize| a < 32 && b < 32 && old[p + b * 32 + a] != 0;
        if full(x.wrapping_sub(1), y) || full(x + 1, y) || full(x, y.wrapping_sub(1)) || full(x, y + 1) { all[i] = 1 }
    } }
    fs::write(format!("{folder}/craft.raw"), all).unwrap();
}
