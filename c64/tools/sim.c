/* sim race.prg out.prof pictures skill track [name=address ...]: plays the race without a machine: runs the parts of a picture one after the other and counts their cycles.
   A robot holds the joystick (skill: how far in front it looks, bit 7: it drifts too). No interrupts, no bad lines, so the real machine is slower by about a quarter.
   The 6502 part is from MELTWATER (mercenary-remake/tools/sim.c). tools/profile.py calls it. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
typedef unsigned char u8; typedef unsigned short u16;
static u8 m[65536], A, X, Y, SP = 0xff, C, Z, N, V; static u16 pc; static long cyc, spent[65536], times[65536];
static u8 stick;
static int io_on(u16 a) { return a >> 12 == 13 && (m[1] & 4) && (m[1] & 3); }

/* the cartridge of the race in 3D (ring/): bank "bank" is at $8000 while $01 = $37 */
static u8 *rom, under[8192]; static int bank, seen_bank = -1;
static void banks(void) {
    int want = rom && (m[1] & 7) == 7 ? bank : -1;
    if (want == seen_bank) return;
    if (seen_bank < 0) memcpy(under, m + 0x8000, 8192);
    memcpy(m + 0x8000, want < 0 ? under : rom + 8192 * want, 8192); seen_bank = want;
}
static u8 rd(u16 a) { return io_on(a) ? (a == 0xdc00 ? 0x7f & ~stick : a == 0xd012 ? cyc / 63 % 312 : 0) : m[a]; }
static void wr(u16 a, u8 v) { if (!io_on(a)) { m[a] = v; if (a == 1) banks(); } else if (a == 0xde00) { bank = v; banks(); } }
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
static int ended;
static void run(u16 entry) {
    u16 last = entry; long before = cyc;
    push(0xff); push(0xfe); pc = entry;            /* rts goes to $ffff */
    while (pc != 0xffff) {
        spent[last] += cyc - before; times[last]++; before = cyc; last = seen_bank >= 0 && pc >> 13 == 4 ? 0 : pc;        /* 0: the program of the ground in the cartridge */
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
        case 0x9a: ended = 1; return;               /* txs: the table comes, all are at the finish */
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

static int sym(int n, char **v, const char *name) {
    size_t l = strlen(name);
    for (int k = 6; k < n; k++) if (!strncmp(v[k], name, l) && v[k][l] == '=') return strtol(v[k] + l + 1, 0, 16);
    fprintf(stderr, "no symbol %s\n", name); exit(1);
}
#define S(x) sym(n, v, #x)
/* somebody who plays for the first time, as in tools/human.py: sees the place 0.25 s ("late" pictures) ago, aims at the way 0.7 s ahead, presses only when the direction is clearly wrong, for 0.12 s at least */
static int human(int px, int py, int yaw, int speed, int nxt, const u8 *wx, const u8 *wy, int wn, int late) {
    static struct { int x, y, yaw, speed, nxt; } old[12]; static int t, stick, since; int i, k, bi = 0, bk = 0; double best = 1e9, gone = 0, tx, ty;
    if (!t) for (i = 0; i < late; i++) { old[i].x = px; old[i].y = py; old[i].yaw = yaw; old[i].speed = speed; old[i].nxt = nxt; }
    int j = t++ % late, x = old[j].x, y = old[j].y, w = old[j].yaw, s = old[j].speed, q = old[j].nxt;
    old[j].x = px; old[j].y = py; old[j].yaw = yaw; old[j].speed = speed; old[j].nxt = nxt;
#define ON(a, i, k) (a[(i + wn) % wn] * 4 + 2 + (a[(i + 1 + wn) % wn] - a[(i + wn) % wn]) * (k) / 2.)
    for (i = q - 3; i <= q; i++) for (k = 0; k < 8; k++) { double d = hypot(ON(wx, i, k) - x / 64., ON(wy, i, k) - y / 64.); if (d < best) best = d, bi = i, bk = k; }
    for (i = bi, k = bk; gone < fmax(40, s / 64. * 50 * .7);) { tx = ON(wx, i, k); ty = ON(wy, i, k); if (++k == 8) k = 0, i++; gone += hypot(ON(wx, i, k) - tx, ON(wy, i, k) - ty); }
    int off = (signed char)(int)(floor(atan2(ON(wx, i, k) - x / 64., y / 64. - ON(wy, i, k)) * 128 / 3.14159265358979 + 256.5) - w), want = abs(off) > 8 ? off > 0 ? 8 : 4 : stick && abs(off) < 4 ? 0 : stick;
    if (want != stick && t - since >= late / 2) stick = want, since = t;
    return stick;
}
static const char *above[] = {"step", "camera", "sprites_on", "picture", "hud", "hand_over", "noises", 0};
static const char *spin[] = {"step", "step", "moves", "camera", "other_screen", "sprites_on", "dots", "draw", "hud", "noises", 0};     /* the map that turns: spin/ */
static const char *ring[] = {"step", "step", "moves", "camera", "objects", "hud", "noises", "ground_now", 0};                    /* in 3D: ring/ */
#define PARTS 12
static int has(int n, char **v, const char *name) { size_t l = strlen(name); for (int k = 6; k < n; k++) if (!strncmp(v[k], name, l) && v[k][l] == '=') return 1; return 0; }
static void look_at(int n, char **v) {            /* SEEN=file: for each thing in the list: number, how far, points beside the right place, the right distance */
    static FILE *q; int g; if (!q) q = fopen(getenv("SEEN"), "w");
    fprintf(q, "%d %d", m[S(pic_no)], m[S(ran_)]);
    for (g = 0; g < m[S(seen_n)]; g++) {
        int s = m[S(order) + g], id = m[S(seen_id) + s], x, y, cx = m[S(cam_x)] + 256 * m[S(cam_x) + 1], cy = m[S(cam_y)] + 256 * m[S(cam_y) + 1];
        if (id < 10) x = m[S(px_l) + id] + 256 * m[S(px_h) + id], y = m[S(py_l) + id] + 256 * m[S(py_h) + id];
        else if (id < 19) x = 256 * m[S(spot_x) + id - 10], y = 256 * m[S(spot_y) + id - 10];
        else if (id < 23) x = 256 * m[S(mine_x) + id - 19], y = 256 * m[S(mine_y) + id - 19];
        else x = 256 * m[S(t_scene_x) + id - 23], y = 256 * m[S(t_scene_y) + id - 23];
        double a = atan2(y - cy, x - cx) * 720 / 3.14159265358979 - m[S(qa)] - 256 * m[S(qa) + 1], d = hypot(x - cx, y - cy) / 64; while (a < -720) a += 1440; while (a > 720) a -= 1440;
        int rel = (short)(m[S(seen_xl) + s] + 256 * m[S(seen_xh) + s]);
        fprintf(q, " %d:%d:%.1f:%.0f", id, m[S(seen_i) + s], rel - a, d);
    }
    unsigned h = 0; for (g = 0; g < 32; g++) h = h * 31 + m[S(s_x) + g], h = h * 31 + m[S(s_y) + g], h = h * 31 + m[S(s_p) + g], h = h * 31 + m[S(s_c) + g]; for (g = 0; g < 4; g++) h = h * 31 + m[S(s_msb) + g], h = h * 31 + m[S(s_big) + g], h = h * 31 + m[S(s_on) + g];
    fprintf(q, " %08x\n", h);                    /* all four sets of sprites */
}
int main(int n, char **v) {
    FILE *f = fopen(v[1], "rb"); int k, i, load, pictures = atoi(v[3]), skill = atoi(v[4]);
    long each[PARTS], worst[PARTS + 1] = {0}, sum[PARTS + 1] = {0}, most[PARTS + 1] = {0}, over[12] = {0}, ground[3] = {0};
    srand(1); for (k = 0; k < 65536; k++) m[k] = rand();
    load = fgetc(f); load |= fgetc(f) << 8; if (!fread(m + load, 1, 65536 - load, f)) return 2;
    fclose(f);
    m[1] = 0x35;
    int turning = has(n, v, "moves"), parts = 0; const char **part = has(n, v, "ground_now") ? ring : turning ? spin : above;
    int at[PARTS], state = S(state), lap = S(lap), place = S(place), total = S(total), nxt = S(nxt), px = S(px_h), py = S(py_h), yaw = S(yaw), turn = S(turn), wx = S(way_x), wy = S(way_y),
        speed = S(speed), charge = S(charge), drift = S(drift), key = S(key_h), item = S(item), last = -1, tail = 0;
    while (part[parts]) { at[parts] = sym(n, v, part[parts]); parts++; }
    if (turning) {      /* the memory with the track is in the file already */
        const char *sq[4] = {"m1l", "m1h", "m2l", "m2h"};
        m[1] = 0x34;
        for (i = 0; i < 4; i++) m[sym(n, v, sq[i]) + 1] = (S(SQ_L) >> 8) + 2 * i;
        m[S(seed)] = atoi(v[5]) >> 4 | 1; m[S(level)] = m[S(cup)] = 0; m[S(track)] = atoi(v[5]) & 15;
        run(S(begin_race));
        if (part == ring) {
            char name[999]; strcpy(name, v[1]); strcpy(strrchr(name, '/') + 1, "rom.bin"); rom = calloc(64, 8192); f = fopen(name, "rb"); if (!f || !fread(rom, 1, 64 * 8192, f)) return 2; fclose(f);
            m[1] = 0x35; m[S(first_images) + 1] = S(IMAGES_BANK); m[S(turned)] = 0; run(S(begin_show));
        } else { run(S(init_factors)); m[S(draw_to)] = 0x44; m[S(ready_at)] = 6; m[S(turned_by)] = 0xff; m[S(view)] = m[S(view) + 1] = m[S(said)] = m[S(bar)] = m[S(ready)] = 0; }
    } else {
    run(S(boot)); m[S(seed)] = atoi(v[5]) >> 4 | 1; m[S(track)] = atoi(v[5]) & 15;
    cyc = 0; run(S(load_track)); printf("load_track: %ld cycles\n", cyc); run(S(begin_race)); m[S(front)] = 1; m[S(dirty)] = 1; m[S(ready)] = 0;
    }
    if (!pictures) {                                /* no race: pictures at the places in stdin (spin/test_view.py): x and y of the eight, the view -> screen, scrolling, ground, sprites, cycles */
        int q[17];
        for (;;) {
            for (i = 0; i < 17; i++) if (scanf("%d", q + i) != 1) return 0;
            for (i = 0; i < 8; i++) { m[S(px_l) + i] = q[2 * i]; m[S(px_h) + i] = q[2 * i] >> 8; m[S(py_l) + i] = q[2 * i + 1]; m[S(py_h) + i] = q[2 * i + 1] >> 8; }
            m[S(view) + 1] = q[16]; cyc = 0;
            run(S(camera)); run(S(other_screen)); run(S(sprites_on)); run(S(draw)); long c = cyc; run(S(below));
            fwrite(m + (m[S(draw_to)] << 8), 1, 640, stdout); putchar(m[S(make_d016)]); putchar(m[S(make_d011)]); putchar(m[S(tile)]); putchar(m[S(surface)]);
            fwrite(m + S(next_x), 1, 8, stdout); fwrite(m + S(next_y), 1, 8, stdout); putchar(m[S(next_msb)]); fwrite(&c, 4, 1, stdout); m[S(ready)] = 0;
        }
    }
    memset(spent, 0, sizeof spent); memset(times, 0, sizeof times);
    int wn = m[S(way_n)];
    for (k = 0; k < pictures && tail < 100 && !ended; k++) {
        int p = m[nxt], x = m[px], y = m[py], dx = m[wx + p] - x, dy = m[wy + p] - y;
        if (dx * dx + dy * dy < (skill & 127) * (skill & 127)) { p = (p + 1) % wn; dx = m[wx + p] - x; dy = m[wy + p] - y; }
        int want = (int)(__builtin_atan2(dx, -dy) * 128 / 3.14159265358979 + 256.5), off = (signed char)(want - m[yaw + 1] - (short)w(turn) / 64);
        stick = off > 4 ? 8 : off < -4 ? 4 : 0;
        if (skill & 128) {                          /* a drift where the way turns, until there is a boost in it */
            int q = (p + 3) % wn, far = (signed char)((int)(__builtin_atan2(m[wx + q] - x, y - m[wy + q]) * 128 / 3.14159265358979 + 256.5) - m[yaw + 1]);
            if (m[drift] ? m[charge] < 170 && abs(far) > 6 : abs(far) > 24 && stick) stick |= 16;
        }
        if (skill & 1024) stick = human(x * 256 + m[S(px_l)], y * 256 + m[S(py_l)], m[yaw + 1], m[speed + 1], m[nxt], m + wx, m + wy, wn, turning ? 6 : 12);
        if (m[state] == 3 || skill & 512) stick = 0;
        else if (m[item] && skill & 256 && k % 64 == 0) stick |= 1;
        long c, all = 0;
        if (turning) { m[S(ran)] = 2; if (part == spin) m[S(ready)] = 0; } m[S(frames)]++; for (i = 0; i < parts; i++) { cyc = 0; run(at[i]); c = cyc; if (i == 4 && turning && getenv("SEEN")) look_at(n, v); sum[i] += c; each[i] = c; all += c; if (c > most[i]) most[i] = c; }
        {   /* the worst 25 pictures one after the other */
            static long ring[25][PARTS + 1], now[PARTS + 1]; int j = k % 25;
            for (i = 0; i <= parts; i++) { now[i] += (i < parts ? each[i] : all) - ring[j][i]; ring[j][i] = i < parts ? each[i] : all; }
            if (k > 60 && now[parts] > worst[parts]) memcpy(worst, now, sizeof now);
        }
        if (turning && getenv("POSES")) { static FILE *q; if (!q) q = fopen(getenv("POSES"), "w"); fprintf(q, "%d %d %d %d\n", m[S(track)], m[0x20] + 256 * m[0x21], m[0x22] + 256 * m[0x23], m[0x16]); }
        sum[parts] += all; if (all > most[parts]) most[parts] = all;
        for (i = 0; i < 12; i++) over[i] += all > (turning ? 26000 + 2000 * i : 8000 + 1000 * i);
        if (m[lap] != last) { printf("lap %d after %d:%02d.%02d place %d\n", m[lap], m[total + 2], m[total + 1], m[total], m[place]); last = m[lap]; }
        if (m[state] == 3) tail++; else if (m[state] == 2) ground[m[S(surface)] % 3]++;
    }
    printf("end: place %d, %d:%02d.%02d, points", m[place], m[total + 2], m[total + 1], m[total]);
    for (i = 0; i < 8; i++) printf(" %d", m[key + i]);
    printf("\n%d pictures; %.1f %% of the time on snow, %.1f %% on water\n", k, 100. * ground[1] / (ground[0] + ground[1] + ground[2]), 100. * ground[2] / (ground[0] + ground[1] + ground[2]));
    for (i = 0; i <= parts; i++) printf("%-12s %6ld on average %6ld at most %6ld in the worst 25 pictures\n", i < parts ? part[i] : "all", sum[i] / k, most[i], worst[i] / 25);
    printf("pictures over"); for (i = 0; i < 12; i++) printf(" %dk: %.1f%%", turning ? 26 + 2 * i : 8 + i, 100.0 * over[i] / k); printf("\n");
    f = fopen(v[2], "w");
    for (i = 0; i < 65536; i++) if (spent[i]) fprintf(f, "%x %.1f %.2f\n", i, (double)spent[i] / k, (double)times[i] / k);
    fclose(f);
    return 0;
}
