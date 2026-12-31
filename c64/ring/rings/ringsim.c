/* sim race.prg out.prof pictures skill track [name=address ...]: plays the race without a machine: runs the parts of a picture one after the other and counts their cycles.
   A robot holds the joystick (skill: how far in front it looks, bit 7: it drifts too). No interrupts, no bad lines, so the real machine is slower by about a quarter.
   The 6502 part is from MELTWATER (mercenary-remake/tools/sim.c). tools/profile.py calls it. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
typedef unsigned char u8; typedef unsigned short u16;
static u8 m[65536], A, X, Y, SP = 0xff, C, Z, N, V; static u16 pc; static long inrom, byop[256]; static u8 rom_op; static long cyc, spent[65536], times[65536];
static u8 stick;
static u8 rom[64][8192]; static int bank;
static u8 rd(u16 a) { return a >> 13 == 4 ? rom[bank][a & 8191] : m[a]; }
static void wr(u16 a, u8 v) { if (a == 0xde00) bank = v & 63; else m[a] = v; }
static u16 w(u16 a) { return rd(a) | rd(a + 1) << 8; }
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
        { long q = cyc - before; if (last >> 13 == 4) { static u8 *seen; spent[last] += q; inrom += q; byop[rom_op] += q; } else spent[last] += q; } times[last]++; before = cyc; last = pc; rom_op = rd(pc);
        if (cyc > 30000000) { fprintf(stderr, "no end: pc %04x a %02x x %02x y %02x\n", pc, A, X, Y); if (cyc > 30000200) exit(1); }
        u8 op = rd(pc++); u16 a = 0, b; int c = 2, cross = 0;
        if ((op & 0x1f) == 0x10) {                  /* branches */
            int f[4] = {N, V, C, Z}; signed char d = rd(pc++);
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
        case 0xcb: b = A & X; a = rd(pc++); C = b >= a; X = b - a; nz(X); cyc += 2; continue;                    /* sbx # */
        case 0xa7: A = X = rd(rd(pc++)); nz(A); cyc += 3; continue;                                              /* lax zp */
        case 0xaf: A = X = rd(w(pc)); pc += 2; nz(A); cyc += 4; continue;                                       /* lax abs */
        case 0xbf: b = w(pc); pc += 2; a = b + Y; A = X = rd(a); nz(A); cyc += 4 + ((a ^ b) >> 8 != 0); continue; /* lax abs,y */
        case 0xb3: b = zw(rd(pc++)); a = b + Y; A = X = rd(a); nz(A); cyc += 5 + ((a ^ b) >> 8 != 0); continue;  /* lax (zp),y */
        case 0x4b: A &= rd(pc++); A = rmw(2, A); cyc += 2; continue;                                             /* alr # */
        case 0x87: wr(rd(pc++), A & X); cyc += 3; continue;                                                      /* sax zp */
        case 0x8f: wr(w(pc), A & X); pc += 2; cyc += 4; continue;                                               /* sax abs */
        }
        int cc = op & 3, bbb = op >> 2 & 7, aaa = op >> 5, store, yidx = (cc == 2 && (aaa == 4 || aaa == 5));
        store = aaa == 4;
        if (cc == 3 || (cc == 1 && op == 0x89)) goto bad;
        if (cc == 1 && bbb == 2) { a = pc++; c = 2; }
        else if (cc != 1 && bbb == 0) { if (!(aaa >= 5) || (cc == 2 && aaa != 5)) goto bad; a = pc++; c = 2; }
        else switch (bbb) {
        case 0: if (cc != 1) goto bad; a = zw(rd(pc++) + X); c = 6; break;
        case 1: a = rd(pc++); c = 3; break;
        case 3: a = w(pc); pc += 2; c = 4; break;
        case 5: a = (u8)(rd(pc++) + (yidx ? Y : X)); c = 4; break;
        case 7: b = w(pc); pc += 2; a = b + (yidx ? Y : X); cross = (a ^ b) >> 8 != 0; c = 4; break;
        case 6: if (cc != 1) goto bad; b = w(pc); pc += 2; a = b + Y; cross = (a ^ b) >> 8 != 0; c = 4; break;
        case 4: if (cc != 1) goto bad; b = zw(rd(pc++)); a = b + Y; cross = (a ^ b) >> 8 != 0; c = 5; break;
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
    { long q = cyc - before; if (last >> 13 == 4) { static u8 *seen; spent[last] += q; inrom += q; byop[rom_op] += q; } else spent[last] += q; } times[last]++;
}


static void load(const char *folder, const char *name, u8 *to, int most) { char p[999]; sprintf(p, "%s/%s", folder, name); FILE *f = fopen(p, "rb"); if (!f || !fread(to, 1, most, f)) { fprintf(stderr, "%s?\n", p); exit(1); } fclose(f); }
enum { TRACKS = 4, ROWS = 14, COLS = 39, FIRST_BANK = 7 };
static int by_size(const void *a, const void *b) { return *(int *)a - *(int *)b; }
static int drive(const char *name, int draw, int spread, int reset, const char *out, u8 *used) {     /* views of a race, one after the other (rings drive): rows 2 and 3 may be the old ones, moved, but not twice, rows 0 and 1 three times (when "hurry" is set the picture has none of them); all others are right */
    static u8 was[ROWS][COLS]; int k, r, c, old[ROWS] = {0}, track = -1, k0 = 0, wrong = 0, colours = 0, turned = 0; long moved = 0, count = 0, sum = 0, most = 0; FILE *f = fopen(name, "rb"); unsigned s = 1;
    track = name[strlen(name) - 1] - '1'; char maps[20]; sprintf(maps, "maps_%d.bin", track + 1); load(out, maps, m + 0xa000, 1 << 15); m[0x40] = 0; m[0x41] = 0xa0; run(spread); for (k = 0; k < 1000; k++) m[0xd800 + k] = 11; run(reset);
    for (k = 0;; k++) {
        u8 h[6], want[2][ROWS][COLS]; if (fread(h, 1, 6, f) != 6 || !fread(want, 1, sizeof want, f)) break;
        for (r = 2; r < 0x82; r++) if (r < 0x1b || r > 0x2f) m[r] = s = s * 1103515245 + 12345 >> 3; memcpy(m + 0x20, h + 1, 4); m[0xf0] = h[5]; m[0xd011] = 128; m[0x3049] = "\0\1\200\1"[s >> 9 & 3]; cyc = 0; bank = 63; A = 7; X = 99; Y = 200; C = 1; run(draw); sum += cyc; if (cyc > most) most = cyc; count++;
        int e = (h[5] - k0 + 270) % 180 - 90; k0 = h[5];
        for (r = 0; r < ROWS; r++) {
            u8 now[COLS], shift[COLS]; int right = 0, same = 0;
            for (c = 0; c < COLS; c++) { int g = m[0xc140 + 40 * r + c]; if (g >= 128 && g < 132) g -= 128; now[c] = g; int w = want[0][r][c]; right += g == (w < 128 ? w : w + 4); int from = c + e; shift[c] = was[r][from < 0 ? 0 : from >= COLS ? COLS - 1 : from]; same += g == shift[c];
                int is = g >= 234 && g < 255 ? (int[]){15, 12, 9}[(g - 234) / 7] : used[g] ? 11 : m[0xd940 + 40 * r + c]; if (m[0xd940 + 40 * r + c] != is) { if (colours++ < 9) printf("picture %d row %d column %d (%d): colour %d instead of %d\n", k, r, c, g, m[0xd940 + 40 * r + c], is); } }
            if (right == COLS) old[r] = 0; else if (k && same == COLS && old[r] < (r < 2 ? 3 : r < 4)) old[r]++, moved++; else { if (wrong++ < 9) printf("picture %d row %d: %d cells right, %d as moved by %d, %s\n", k, r, right, same, e, old[r] ? "again" : ""); old[r] = 0; }
            memcpy(was[r], now, COLS);
        }
    }
    printf("%s: %ld pictures, %.0f cycles on average, %ld at most; %ld rows are the old ones, moved; %d rows wrong, %d colours wrong\n", name, count, (double)sum / count, most, moved, wrong, colours); return wrong || colours;
}
int main(int n, char **v) {   /* ringsim OUT TEST.bin POSES.bin COUNT draw ring_banks spread marks_reset : the code of the C64 against the model */
    char *out = v[1]; int count = atoi(v[4]), draw = strtol(v[5], 0, 16), banks = strtol(v[6], 0, 16), spread = strtol(v[7], 0, 16), reset = strtol(v[8], 0, 16), i, k, r, c; long wrong = 0, cells = 0, colours = 0;
    unsigned s = 1; for (i = 0; i < 65536; i++) s = s * 1103515245 + 12345, m[i] = s >> 16;
    load(out, "rings.bin", rom[FIRST_BANK], 8192 * 40); static u8 test[0x7000]; load(out, "ram.bin", m + 0x1000, 0x6c00); load("", v[2], test, 0x7000); memcpy(m + 0x800, test, 0x800); memcpy(m + 0x6c00, test + 0x6400, 0xc00);
    static u8 chars[2048]; load(out, "chars.bin", chars, 2048);
    FILE *f = fopen(v[3], "rb"); for (i = 0; i < 2 * ROWS; i++) m[banks + i] += FIRST_BANK - 1;
    static u8 used[256]; for (i = 0; i < 256; i++) for (k = 0; k < 8; k++) for (c = 0; c < 8; c += 2) if ((chars[i * 8 + k] >> c & 3) == 3) used[i] = 1;      /* with the colour of the colour RAM */
    if (n > 9) return drive(v[9], draw, spread, reset, out, used);
    static int cycles[1000000]; static double all[65536], all_n[65536]; long drives = 0;
    for (i = 0; i < TRACKS; i++) {
        char name[20]; sprintf(name, "maps_%d.bin", i + 1); load(out, name, m + 0xa000, 1 << 15); m[0x40] = 0; m[0x41] = 0xa0; run(spread); for (k = 0; k < 40 * 25; k++) m[0xd800 + k] = 11; run(reset); int done = 0; double sum = 0;
        for (k = 0; k < count; k++) {
            u8 h[6], want[2][ROWS * COLS]; if (fread(h, 1, 6, f) != 6 || !fread(want, 1, sizeof want, f)) exit(1);
            for (r = 2; r < 0x82; r++) if (r < 0x1b || r > 0x2f) m[r] = s = s * 1103515245 + 12345 >> 3; memcpy(m + 0x20, h + 1, 4); m[0xf0] = h[5]; for (r = 0xc140; r < 0xc370; r++) m[r] = 4; u8 above[320], below[136]; memcpy(above, m + 0xc000, 320); memcpy(below, m + 0xc370, 136);
            memset(spent, 0, sizeof spent); memset(times, 0, sizeof times); m[0x3045] = 255; m[0xd011] = 128; cyc = 0; bank = 63; A = 7; X = 99; Y = 200; C = 1; run(draw);
            if (!h[0]) { cycles[done++] = cyc; sum += cyc; drives++; for (r = 0; r < 65536; r++) all[r] += spent[r], all_n[r] += times[r]; }
            static long by_row[ROWS]; if (k == count - 1 && i == 3) { for (r = 0; r < ROWS; r++) printf("%ld ", by_row[r]); printf("wrong in each row\n"); } int bad = 0, bad_c = 0; for (r = 0; r < ROWS; r++) for (c = 0; c < COLS; c++) {
                int got = m[0xc140 + 40 * r + c], w = want[0][r * COLS + c], x = w < 128 ? w : w + 4, colour = m[0xd940 + 40 * r + c]; if (got >= 128 && got < 132) got -= 128; cells++;
                if (got != x) { by_row[r]++; if (wrong + bad < 5) printf("track %d pose %d row %d column %d: %d instead of %d\n", i + 1, k, r, c, got, x); bad++; }
                int is = x >= 234 && x < 255 ? (int[]){15, 12, 9}[(x - 234) / 7] : used[x] ? 11 : colour; if (colour != is) { if (colours + bad_c < 100) printf("track %d pose %d row %d column %d (%d): colour %d instead of %d\n", i + 1, k, r, c, x, colour, is); bad_c++; }
            }
            wrong += bad; colours += bad_c; if (bad > 100) printf("pose %d %d: %d %d k0 %d kind %d: %d\n", i + 1, k, h[1] | h[2] << 8, h[3] | h[4] << 8, h[5], h[0], bad); if (memcmp(above, m + 0xc000, 320) || memcmp(below, m + 0xc370, 136)) { static int said; if (!said++) printf("track %d pose %d writes above or below the ground\n", i + 1, k); }
        }
        qsort(cycles, done, sizeof(int), by_size); printf("track %d: %d views as one drives: %.0f cycles on average, %d in 99 %%, %d at most\n", i + 1, done, sum / done, cycles[done * 99 / 100], cycles[done - 1]);
    }
    printf("%d views, %ld cells, %ld wrong characters, %ld wrong colours\n", count * TRACKS, cells, wrong, colours);
    f = fopen("build/prof.txt", "w"); for (i = 0; i < 65536; i++) if (all_n[i]) fprintf(f, "%x %.3f %.3f\n", i, all[i] / drives, all_n[i] / drives); fclose(f); return wrong || colours;
}
