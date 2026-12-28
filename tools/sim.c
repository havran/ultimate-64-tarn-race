/* sim memory.bin profile.out entry[,entry...] [name=value ...]: runs routines of the game on a copy of its memory, without a machine, and counts cycles.
   The 6502 part is from MELTWATER (mercenary-remake/tools/sim.c). No interrupts; I/O reads 0. Prints the cycles of each entry; "profile" gets the
   cycles spent at each address, memory.bin.out the memory after it. address=value (hex) writes bytes before the start. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef unsigned char u8; typedef unsigned short u16;
static u8 m[65536], A, X, Y, SP = 0xff, C, Z, N, V; static u16 pc; static long cyc, spent[65536], times[65536];
static int io_on(u16 a) { return a >> 12 == 13 && (m[1] & 4) && (m[1] & 3); }
static u8 rd(u16 a) { return io_on(a) ? 0 : m[a]; }
static void wr(u16 a, u8 v) { if (!io_on(a)) m[a] = v; }
static u16 w(u16 a) { return m[a] | m[(u16)(a + 1)] << 8; }
static u16 zw(u8 a) { return m[a] | m[(u8)(a + 1)] << 8; }
static void nz(u8 v) { Z = v == 0; N = v >> 7; }
static void adc(u8 v) { int r = A + v + C; V = (~(A ^ v) & (A ^ r)) >> 7 & 1; C = r > 255; A = r; nz(A); }
static void cmp(u8 r, u8 v) { C = r >= v; nz(r - v); }
static void push(u8 v) { m[0x100 + SP--] = v; }
static u8 pull(void) { return m[0x100 + ++SP]; }
static u8 rmw(int k, u8 v) {
    int c = C;
    switch (k) {
    case 0: C = v >> 7; v <<= 1; break;            case 1: C = v >> 7; v = v << 1 | c; break;
    case 2: C = v & 1; v >>= 1; break;             case 3: C = v & 1; v = v >> 1 | c << 7; break;
    case 6: v--; break;                            case 7: v++; break;
    }
    nz(v); return v;
}
static void run(u16 entry) {
    u16 last = entry; long before = cyc;
    push(0xff); push(0xfe); pc = entry;            /* rts goes to $ffff */
    while (pc != 0xffff) {
        spent[last] += cyc - before; times[last]++; before = cyc; last = pc;
        if (cyc > 30000000) { fprintf(stderr, "no end: pc %04x a %02x x %02x y %02x\n", pc, A, X, Y); if (cyc > 30000200) exit(1); }
        u8 op = m[pc++]; u16 a = 0, b; int c = 2, cross = 0;
        if ((op & 0x1f) == 0x10) {                  /* branches */
            int f[4] = {N, V, C, Z}; signed char d = m[pc++];
            if (f[op >> 6] == (op >> 5 & 1)) { c++; if ((pc ^ (u16)(pc + d)) & 0xff00) c++; pc += d; }
            cyc += c; continue;
        }
        switch (op) {
        case 0x20: a = w(pc); pc++; push(pc >> 8); push(pc); pc = a; cyc += 6; continue;
        case 0x60: pc = pull(); pc |= pull() << 8; pc++; cyc += 6; continue;
        case 0x4c: pc = w(pc); cyc += 3; continue;
        case 0x6c: pc = w(w(pc)); cyc += 5; continue;
        case 0x58: case 0x78: cyc += 2; continue;
        case 0x48: push(A); cyc += 3; continue;      case 0x68: A = pull(); nz(A); cyc += 4; continue;
        case 0x08: push(C | Z << 1 | V << 6 | N << 7); cyc += 3; continue;
        case 0x28: a = pull(); C = a & 1; Z = a >> 1 & 1; V = a >> 6 & 1; N = a >> 7 & 1; cyc += 4; continue;
        case 0x18: C = 0; goto two;  case 0x38: C = 1; goto two;  case 0xea: goto two;
        case 0xaa: X = A; nz(X); goto two;  case 0xa8: Y = A; nz(Y); goto two;
        case 0x8a: A = X; nz(A); goto two;  case 0x98: A = Y; nz(A); goto two;
        case 0xe8: nz(++X); goto two;  case 0xca: nz(--X); goto two;
        case 0xc8: nz(++Y); goto two;  case 0x88: nz(--Y); goto two;
        case 0x0a: A = rmw(0, A); goto two;  case 0x2a: A = rmw(1, A); goto two;
        case 0x4a: A = rmw(2, A); goto two;  case 0x6a: A = rmw(3, A);
        two: cyc += 2; continue;
        /* undocumented ones that the game uses */
        case 0xcb: b = A & X; a = m[pc++]; C = b >= a; X = b - a; nz(X); cyc += 2; continue;                    /* sbx # */
        case 0xa7: A = X = rd(m[pc++]); nz(A); cyc += 3; continue;                                              /* lax zp */
        case 0xaf: A = X = rd(w(pc)); pc += 2; nz(A); cyc += 4; continue;                                       /* lax abs */
        case 0xbf: b = w(pc); pc += 2; a = b + Y; A = X = rd(a); nz(A); cyc += 4 + ((a ^ b) >> 8 != 0); continue; /* lax abs,y */
        case 0xb3: b = zw(m[pc++]); a = b + Y; A = X = rd(a); nz(A); cyc += 5 + ((a ^ b) >> 8 != 0); continue;  /* lax (zp),y */
        case 0x4b: A &= m[pc++]; A = rmw(2, A); cyc += 2; continue;                                             /* alr # */
        case 0x87: wr(m[pc++], A & X); cyc += 3; continue;                                                      /* sax zp */
        case 0x8f: wr(w(pc), A & X); pc += 2; cyc += 4; continue;                                               /* sax abs */
        }
        int cc = op & 3, bbb = op >> 2 & 7, aaa = op >> 5, store, yidx = (cc == 2 && (aaa == 4 || aaa == 5));
        store = aaa == 4;
        if (cc == 3 || (cc == 1 && op == 0x89)) goto bad;
        if (cc == 1 && bbb == 2) { a = pc++; c = 2; }
        else if (cc != 1 && bbb == 0) { if (!(aaa >= 5) || (cc == 2 && aaa != 5)) goto bad; a = pc++; c = 2; }
        else switch (bbb) {
        case 0: if (cc != 1) goto bad; a = zw(m[pc++] + X); c = 6; break;
        case 1: a = m[pc++]; c = 3; break;
        case 3: a = w(pc); pc += 2; c = 4; break;
        case 5: a = (u8)(m[pc++] + (yidx ? Y : X)); c = 4; break;
        case 7: b = w(pc); pc += 2; a = b + (yidx ? Y : X); cross = (a ^ b) >> 8 != 0; c = 4; break;
        case 6: if (cc != 1) goto bad; b = w(pc); pc += 2; a = b + Y; cross = (a ^ b) >> 8 != 0; c = 4; break;
        case 4: if (cc != 1) goto bad; b = zw(m[pc++]); a = b + Y; cross = (a ^ b) >> 8 != 0; c = 5; break;
        default: goto bad;
        }
        if (bbb == 4 || bbb == 6 || bbb == 7) c += store || (cc == 2 && aaa != 5) ? 1 : cross;
        if (cc == 1) switch (aaa) {
            case 0: A |= rd(a); nz(A); break;  case 1: A &= rd(a); nz(A); break;
            case 2: A ^= rd(a); nz(A); break;  case 3: adc(rd(a)); break;
            case 4: wr(a, A); break;           case 5: A = rd(a); nz(A); break;
            case 6: cmp(A, rd(a)); break;      case 7: adc(~rd(a)); break;
        } else if (cc == 2) switch (aaa) {
            case 4: wr(a, X); break;           case 5: X = rd(a); nz(X); break;
            default: wr(a, rmw(aaa, rd(a))); c += 2;
        } else switch (aaa) {
            case 1: b = rd(a); Z = !(A & b); N = b >> 7; V = b >> 6 & 1; break;
            case 4: wr(a, Y); break;           case 5: Y = rd(a); nz(Y); break;
            case 6: cmp(Y, rd(a)); break;      case 7: cmp(X, rd(a)); break;
            default: goto bad;
        }
        cyc += c; continue;
    bad: fprintf(stderr, "opcode %02x at %04x\n", op, pc - 1); exit(1);
    }
    spent[last] += cyc - before; times[last]++;
}
int main(int n, char **v) {
    FILE *f = fopen(v[1], "rb"); char *p, name[1000]; int k; unsigned a, b;
    if (n < 4 || !f || fread(m, 1, 65536, f) != 65536) return 2;
    fclose(f);
    m[1] = 0x34;
    for (k = 4; k < n; k++) if (sscanf(v[k], "%x=%x", &a, &b) == 2) m[a] = b;
    for (p = strtok(v[3], ","); p; p = strtok(0, ",")) { cyc = 0; run(strtol(p, 0, 16)); printf("%ld\n", cyc); }
    f = fopen(v[2], "w");
    for (k = 0; k < 65536; k++) if (times[k]) fprintf(f, "%x %ld %ld\n", k, spent[k], times[k]);
    fclose(f);
    sprintf(name, "%s.out", v[1]); f = fopen(name, "wb"); fwrite(m, 1, 65536, f); fclose(f);
    return 0;
}
