// pack IN.prg OUT.prg ENTRY(hex) STUB: packs a whole program. OUT starts with SYS, src/unpacker.asm (assembled: build/unpacker.bin) and the packed bytes.
// pack data IN OUT: only the packed bytes, for src/unpack.asm
// The stream, bits from the highest on, bytes in between:
//   literals: gamma n, n bytes.  Then a match: bit 0: same offset as before, gamma length;  bit 1: a new one
//   after a match: bit 0: literals;  bit 1: a match with a new offset: gamma high + 1, byte low (offset - 1), gamma length - 1.  high = 255: the end
//   gamma: 1; as long as the next bit is 0: twice, plus the bit behind it
use std::{env, fs};

fn g(n: usize) -> u32 { 2 * (usize::BITS - 1 - n.leading_zeros()) + 1 }

struct Out { bytes: Vec<u8>, at: usize, mask: u8 }
impl Out {
    fn bit(&mut self, b: bool) {
        if self.mask == 0 { self.at = self.bytes.len(); self.bytes.push(0); self.mask = 0x80; }
        if b { self.bytes[self.at] |= self.mask; }
        self.mask >>= 1;
    }
    fn gamma(&mut self, n: usize) {
        let top = usize::BITS - 1 - n.leading_zeros();
        for k in (0..top).rev() { self.bit(false); self.bit(n >> k & 1 == 1); }
        self.bit(true);
    }
}

#[derive(Clone, Copy)]
struct Node { cost: u32, from: usize, after_match: bool, off: usize, new: bool }
const NONE: Node = Node { cost: u32::MAX, from: 0, after_match: false, off: 0, new: false };

fn pack(d: &[u8]) -> Vec<u8> {
    let n = d.len();
    let (mut lit, mut mat) = (vec![NONE; n + 1], vec![NONE; n + 1]);     // the best way to a place whose last part is literals, or a match
    mat[0] = Node { cost: 0, off: 1, ..NONE };
    let mut chain = vec![usize::MAX; n];
    let mut head = vec![usize::MAX; 65536];
    let length = |a: usize, b: usize| { let mut k = 0; while b + k < n && d[a + k] == d[b + k] { k += 1; } k };
    for i in 0..n {
        let m = mat[i];
        if m.cost < u32::MAX {
            for k in 1..=(n - i).min(3000) {
                let c = m.cost + 1 + g(k) + 8 * k as u32;
                if c < lit[i + k].cost { lit[i + k] = Node { cost: c, from: i, after_match: true, off: m.off, new: false }; }
            }
        }
        let l = lit[i];
        if l.cost < u32::MAX && i >= l.off {
            for k in 1..=length(i - l.off, i) {
                let c = l.cost + 1 + g(k);
                if c < mat[i + k].cost { mat[i + k] = Node { cost: c, from: i, after_match: false, off: l.off, new: false }; }
            }
        }
        if i + 1 < n {
            let h = d[i] as usize | (d[i + 1] as usize) << 8;
            let (cost, after_match) = if m.cost <= l.cost { (m.cost, true) } else { (l.cost, false) };
            let (mut j, mut best, mut tries) = (head[h], 1, 0);
            while j != usize::MAX && tries < 4000 && cost < u32::MAX && i - j <= 255 * 256 {
                let k = length(j, i);
                for q in best + 1..=k {
                    let c = cost + 1 + g((i - j - 1 >> 8) + 1) + 8 + g(q - 1);
                    if c < mat[i + q].cost { mat[i + q] = Node { cost: c, from: i, after_match, off: i - j, new: true }; }
                }
                best = best.max(k);
                j = chain[j];
                tries += 1;
            }
            chain[i] = head[h];
            head[h] = i;
        }
    }
    let (mut at, mut is_match, mut steps) = (n, mat[n].cost <= lit[n].cost, vec![]);
    while at > 0 {
        let node = if is_match { mat[at] } else { lit[at] };
        steps.push((node.from, at, is_match, node));
        at = node.from;
        is_match = node.after_match;
    }
    let mut o = Out { bytes: vec![], at: 0, mask: 0 };
    for (from, to, is_match, node) in steps.into_iter().rev() {
        if !is_match {
            if from > 0 { o.bit(false); }
            o.gamma(to - from);
            o.bytes.extend(&d[from..to]);
        } else if node.new {
            o.bit(true);
            o.gamma((node.off - 1 >> 8) + 1);
            o.bytes.push((node.off - 1) as u8);
            o.gamma(to - from - 1);
        } else {
            o.bit(false);
            o.gamma(to - from);
        }
    }
    o.bit(true);
    o.gamma(256);
    o.bytes
}

fn unpack(p: &[u8], end: usize) -> Vec<u8> {        // and does it catch up with the packed bytes, which end at "end"?
    struct In<'a> { p: &'a [u8], at: usize, bits: u8 }
    impl In<'_> {
        fn byte(&mut self) -> usize { self.at += 1; self.p[self.at - 1] as usize }
        fn bit(&mut self) -> usize {
            let mut b = self.bits >> 7;
            self.bits <<= 1;
            if self.bits == 0 { let c = self.byte() as u8; b = c >> 7; self.bits = c << 1 | 1; }
            b as usize
        }
        fn gamma(&mut self) -> usize { let mut n = 1; while self.bit() == 0 { n = n * 2 + self.bit(); } n }
    }
    let mut i = In { p, at: 0, bits: 0x80 };
    let (mut out, mut off) = (vec![], 1);
    loop {
        let n = i.gamma();
        for _ in 0..n { let b = i.byte(); out.push(b as u8); }
        let mut new = i.bit() == 1;
        loop {
            let len;
            if new {
                let h = i.gamma();
                if h == 256 { return out; }
                off = (h - 1) * 256 + i.byte() + 1;
                len = i.gamma() + 1;
            } else { len = i.gamma(); }
            for _ in 0..len { out.push(out[out.len() - off]); }
            assert!(0x801 + out.len() < end - p.len() + i.at, "the program is too long to be unpacked in its place");
            new = i.bit() == 1;
            if !new { break; }
        }
    }
}

fn main() {
    let a: Vec<String> = env::args().collect();
    if a[1] == "data" {
        let d = fs::read(&a[2]).unwrap();
        let p = pack(&d);
        assert!(unpack(&p, 1 << 20) == d, "it does not come out as it went in");
        return fs::write(&a[3], p).unwrap();
    }
    let prg = fs::read(&a[1]).unwrap();
    assert_eq!(&prg[..2], &[1, 8]);
    let entry = usize::from_str_radix(&a[3], 16).unwrap();
    let d = &prg[2..];
    let p = pack(d);
    let end = 0xfffa;                       // of the packed bytes while they are unpacked
    assert!(unpack(&p, end) == d, "it does not come out as it went in");
    let mut stub = fs::read(&a[4]).unwrap();
    let from = 0x801 + stub.len();
    let n = stub.len();
    for (k, v) in [from + p.len(), end - p.len(), p.len(), entry].iter().enumerate() {      // the last 8 bytes of the stub
        stub[n - 8 + 2 * k] = *v as u8;
        stub[n - 7 + 2 * k] = (v >> 8) as u8;
    }
    let mut out = vec![1, 8];
    out.extend(stub);
    out.extend(&p);
    println!("{} bytes, packed {}, ends at ${:04x} when unpacked", d.len(), p.len(), 0x801 + d.len());
    fs::write(&a[2], out).unwrap();
}
