/* The ground of the race in rings (docs/rings.md): the tables for the C64 and the model that its code is compared with. rings.py calls it.
   The picture is a cylinder: a column of characters is 2 degrees, the same place on the cylinder has always the same code in the cartridge. A row of characters is a ring on the ground
   around the camera. A cell looks up the entry of the map in which its middle lies: a plain colour, or the straight line of an edge (its direction and how far away it is). From that and
   from where the cell lies comes how far the edge is from the middle of the cell, in "levels"; a table for each ring says which character shows that.
   rings FOLDER COMMAND ... [name=value ...]    FOLDER has field_N.bin and way_N.txt */
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define PI 3.14159265358979323846
typedef unsigned char u8;
enum { ROAD, KERB, ICE, SEA };
enum { TRACKS = 4, RAYS = 180, COLS = 39, ROWS = 14, N = 513, DIRS = 64, REL = 32, LEVELS = 60, MAPS = 2, FIRST = 8 };
#define HF 4608.                    /* height of the eye (24 texels) * 192 points for 45 degrees: distance = HF / line below the horizon */
#define DEGREE (PI / 180)
#define POINTS (8 / (2 * DEGREE))   /* points for an angle of 1 */
static double KW = 6;               /* width of the kerb, texels; it is the outer part of the road */
static const int yb[ROWS + 1] = {8, 16, 24, 32, 40, 48, 56, 64, 72, 80, 88, 96, 104, 112, 120};   /* the first line of each row, below the horizon */
static const int es[MAPS] = {16, 32};             /* texels of an entry: near, far */
static double U[MAPS] = {.5, 2}, band[MAPS] = {12, 30};   /* unit of the distances; up to which distance an entry is one with an edge */
static int SPLIT = 2, STRIP = 2, LIMIT = 230;   /* rows with the far map; rows in which one cell can show both edges of a road; the characters from here on are the marks */
static const int ROAD0 = 84, SHORE0 = 184, BORDER = 134, CB = 48;     /* index of the scale for "on the edge": road, shore; from BORDER on it is a shore; what the part of the camera has too much */

static int mod(int a, int b) { return (a % b + b) % b; }
static int near_(double x) { return (int)floor(x + .5); }
static uint32_t seed = 7;                          /* our own: the same numbers everywhere */
static double lot(void) { seed ^= seed << 13; seed ^= seed >> 17; seed ^= seed << 5; return seed / 4294967296.; }

/* ---- the tracks */
static struct track {
    float field[N * N][2]; double half, way[2000][3]; int points, marks, mark[40][4];
    u8 what[MAPS][64][64], far_[MAPS][64][64];    /* what: a colour, or 128 + direction (64); far: the index of the scale, without what CB adds */
} track[TRACKS], *t;
static double mean_half;
static void load(const char *folder) {
    char name[500]; int i, k;
    for (i = 0; i < TRACKS; i++) {
        t = track + i; sprintf(name, "%s/field_%d.bin", folder, i + 1); FILE *f = fopen(name, "rb");
        if (!f || fread(t->field, 8, N * N, f) != N * N) exit(2);
        fclose(f); sprintf(name, "%s/way_%d.txt", folder, i + 1); f = fopen(name, "r"); if (!f || fscanf(f, "%lf %d %d", &t->half, &t->points, &t->marks) != 3) exit(2);
        for (k = 0; k < t->points; k++) if (fscanf(f, "%lf %lf %lf", t->way[k], t->way[k] + 1, t->way[k] + 2) != 3) exit(2);
        for (k = 0; k < t->marks; k++) if (fscanf(f, "%d %d %d %d", t->mark[k], t->mark[k] + 1, t->mark[k] + 2, t->mark[k] + 3) != 4) exit(2);
        fclose(f); mean_half += t->half / TRACKS;
    }
}
static double get(double x, double y, int k) {    /* how far outside of 0 the road, 1 the ice */
    if (x < 0 || y < 0 || x >= 1023.9 || y >= 1023.9) return k ? 60 : 500;
    x /= 2; y /= 2; int i = x, j = y; double u = x - i, v = y - j; float (*p)[2] = t->field + j * N + i;
    return (p[0][k] * (1 - u) + p[1][k] * u) * (1 - v) + (p[N][k] * (1 - u) + p[N + 1][k] * u) * v;
}
static int ground(double x, double y) { double r = get(x, y, 0); return r < -KW ? ROAD : r < 0 ? KERB : get(x, y, 1) < 0 ? ICE : SEA; }

static void make_map(int m) {
    int e = es[m], n = 1024 / e, x, y, i, j;
    for (y = 0; y < n; y++) for (x = 0; x < n; x++) {
        double u = (x + .5) * e, v = (y + .5) * e, r = get(u, v, 0), s = get(u, v, 1), a = fabs(r + KW / 2) - KW / 2, b = fabs(s);
        if (m >= 1 && STRIP && r < 0) a = 0;                          /* far away each piece of the road is one with an edge: the cell shows both */
        t->what[m][y][x] = r < -KW ? ROAD : s < 0 || r < 0 ? ICE : SEA; t->far_[m][y][x] = 0;
        int road = a <= band[m] && a <= b + 2, shore = !road && b <= band[m] && r > 0;
        if (road || shore) {
            /* the straight line that fits best around the entry, where the edge is */
            double dx = get(u + 2, v, shore) - get(u - 2, v, shore), dy = get(u, v + 2, shore) - get(u, v - 2, shore), D = shore ? s : r, least = 1e18, R = .8 * e;
            int first = near_(atan2(dy, dx) / 2 / PI * DIRS), best = first, q;
            for (q = first - 4; q <= first + 4; q++) {
                double cs = cos(q * 2 * PI / DIRS), sn = sin(q * 2 * PI / DIRS), sw = 0, sd = 0, sq = 0;
                for (j = -8; j <= 8; j++) for (i = -8; i <= 8; i++) {
                    double px = i * R / 8, py = j * R / 8; if (px * px + py * py > R * R) continue;
                    double f = get(u + px, v + py, shore), z = shore ? f : f + KW / 2; if (fabs(z) > 7) continue;
                    double w = 1 / (1 + (px * px + py * py) / (e * e / 4.)), g = f - cs * px - sn * py; sw += w; sd += w * g; sq += w * g * g;
                }
                if (sw > 0) { double mean = sd / sw, err = sq - sd * mean; if (err < least) least = err, best = q, D = mean; }
            }
            int f = near_(D / U[m]), lo = shore ? -30 : -36; if (f < lo) f = lo; if (f > 28) f = 28;
            t->what[m][y][x] = 128 + mod(best, DIRS); t->far_[m][y][x] = (shore ? SHORE0 : ROAD0) + f - CB;
        }
    }
}

static void tiles(void) {                           /* the program looks at the map too: 4 a pad, 5 a ramp (both look like road), 6 a ramp on the ice */
    int i, j; for (i = 0; i < t->marks; i++) if (t->mark[i][0] < 2) for (j = 0; j < t->mark[i][1]; j++) {
        int *q = t->mark[i], x = q[2] % 16 ? q[2] / 16 : q[2] / 16 - 1 + j, y = q[3] % 16 ? q[3] / 16 : q[3] / 16 - 1 + j; u8 *w = &t->what[0][y][x];
        if (*w == ROAD) *w = 4 + q[0]; else if (*w == ICE && q[0]) *w = 6; else fprintf(stderr, "a mark on an edge: %d %d\n", x, y), exit(1);
    }
}

/* ---- what is the same for all tracks, for each ring */
static struct ring {
    int m; double rho, V, ext, cr;                 /* map; distance; texels of a level; how far a cell is from the middle of its group, and its corners from its own middle */
    signed char du[RAYS], dv[RAYS];                /* the entry of a ray, from that of the camera */
    int group[RAYS], sg[RAYS]; u8 gc[RAYS], ga[RAYS], kc[RAYS], ka[RAYS];     /* its group: rays beside each other with the same entry; what turns the direction; where the middle of the group and of the cell are */
    u8 scale[256], pattern[REL][LEVELS]; int lo[2], cut;                      /* index -> 128 + level or colour; the characters; the level 0 of road and shore; from cut on it is a shore */
} ring[ROWS];
static void bake(void) {
    int r, k, i, a;
    for (r = 0; r < ROWS; r++) {
        struct ring *q = ring + r; int m = q->m = r < SPLIT, e = es[m], start = 0; double rho = q->rho = HF / ((yb[r] + yb[r + 1]) / 2.), px[RAYS], py[RAYS];
        for (k = 0; k < RAYS; k++) { double b = (k + .5) * 2 * DEGREE; px[k] = rho * cos(b); py[k] = rho * sin(b); q->du[k] = near_(px[k] / e); q->dv[k] = near_(py[k] / e); q->sg[k] = mod(2 * near_(-b / 2 / PI * REL), DIRS); }
        while (q->du[start] == q->du[RAYS - 1] && q->dv[start] == q->dv[RAYS - 1]) start++;
        for (i = start; i < start + RAYS;) {
            int f = i % RAYS, n = 0, l; double sx = 0, sy = 0;
            while (n < RAYS && q->du[(i + n) % RAYS] == q->du[f] && q->dv[(i + n) % RAYS] == q->dv[f]) n++;
            for (a = 0; a < n; a++) l = (i + a) % RAYS, sx += px[l] / n, sy += py[l] / n;
            double gx = sx - q->du[f] * e, gy = sy - q->dv[f] * e;
            for (a = 0; a < n; a++) {
                l = (i + a) % RAYS; double dx = px[l] - sx, dy = py[l] - sy, h = hypot(dx, dy); if (h > q->ext) q->ext = h;
                q->group[l] = f; q->gc[l] = near_(hypot(gx, gy) / U[m]); q->ga[l] = mod(near_(atan2(gy, gx) / 2 / PI * DIRS), DIRS); q->ka[l] = mod(near_(atan2(dy, dx) / 2 / PI * DIRS), DIRS);
                if (n <= 20) q->sg[l] = mod(2 * near_(-(f + n / 2.) / RAYS * REL), DIRS);
            }
            i += n;
        }
        double lat = 4 * rho / POINTS, dep = HF / yb[r] - rho, wide = r < STRIP ? 2 * mean_half : KW; q->cr = hypot(lat, dep); double g = q->cr + q->ext;
        q->V = (4 * g + KW + wide) / (LEVELS - 17); if (q->V < rho * 2 / POINTS * .7) q->V = rho * 2 / POINTS * .7;
        for (k = 0; k < RAYS; k++) {
            double sx = 0, sy = 0; int n = 0; for (a = 0; a < RAYS; a++) if (q->group[a] == q->group[k]) sx += px[a], sy += py[a], n++;
            int c = near_(hypot(px[k] - sx / n, py[k] - sy / n) / q->V); q->kc[k] = c > 12 ? 12 : c;
        }
        q->lo[0] = floor((-wide - g) / q->V) - 7; q->cut = ceil(g / q->V) + 1 - q->lo[0] + 1; q->lo[1] = floor(-g / q->V) - 1;
        for (i = 0; i < 256; i++) {
            int shore = i >= BORDER; double s = (i - (shore ? SHORE0 : ROAD0)) * U[m];
            q->scale[i] = s < (shore ? -g : -wide - g) ? shore || r < STRIP ? ICE : ROAD : s > g ? shore ? SEA : ICE : 128 + (shore ? q->cut : 0) + near_(s / q->V) - q->lo[shore];
        }
    }
}
/* the exact picture of a level: 4 x 8 points */
static void art(int r, int rel, int level, u8 *out) {
    struct ring *q = ring + r; int shore = level >= q->cut, i, j; double s = (level - (shore ? q->cut : 0) + q->lo[shore]) * q->V, w = rel * 2 * PI / REL, cs = cos(w), sn = sin(w);
    for (j = 0; j < 8; j++) for (i = 0; i < 4; i++) {
        double v = s + sn * q->rho * (i * 2 - 3) / POINTS + cs * (HF / (yb[r] + j + .5) - q->rho);
        out[j * 4 + i] = shore ? v < 0 ? ICE : SEA : v >= 0 || r < STRIP && v < -2 * mean_half ? ICE : v < -KW && !(r < STRIP && v < -2 * mean_half + KW) ? ROAD : KERB;
    }
}

/* ---- the marks on the ground: boost pads, ramps, the line. They are painted over a row when it is ready; one is a rectangle that we see from the front */
#define SCALED (254 / 256.)          /* a number of the turned place for a texel */
enum { FIRST_MARK_ROW = 3, SLOTS = 4, SHAPES = 7, MARK0 = 230, KINDS = 3, SIZES = 4, ACROSS = 32 };
static struct mark { int x, y, kind, lies, wide; } marks[TRACKS][16]; static int n_marks[TRACKS];     /* the last three are the line, its middle is the last one. lies: its two tiles are side by side in x (0), in y (1), it is only one (2), a piece of the line of this track (3). wide: half of it, only for the line */
static signed char sin_k[RAYS], cos_k[RAYS];
static u8 log_1[256], log_2[256], hyp[256], top_of[SIZES][256], end_of[SIZES][256], col_of[ROWS][256], size_k[RAYS];
static const int wide_of[SIZES] = {8 * 254, 13 * 254, 16 * 254, 8 * 254};       /* half of it, 256ths of what SCALED says: seen along the two tiles, slanting, across, only one */
static const double deep_of[SIZES] = {16, 11, 8, 8};
static int in(int v, int a, int b) { return v < a ? a : v > b ? b : v; }
static void mark_tables(void) {
    int i, r, k; double d;
    for (i = 0; i < RAYS; i++) { double a = (2 * i + COLS) * DEGREE; sin_k[i] = near_(127 * sin(a)); cos_k[i] = near_(127 * cos(a)); size_k[i] = fabs(sin(a)) > .92 ? 2 : fabs(sin(a)) > .39 ? 1 : 0; }
    for (i = 0; i < 256; i++) {
        log_1[i] = i ? near_(32 * log2(i)) : 0; log_2[i] = i < 16 ? 0 : near_(64 * log2(i / 16.)) > 255 ? 255 : near_(64 * log2(i / 16.));      /* 1/32 and 1/64 of an octave */
        hyp[i] = near_(64 * log2(sqrt(1 + pow(2, -i / 16.)))); d = 16 * pow(2, i / 64.) / SCALED;
        for (k = 0; k < SIZES; k++) top_of[k][i] = in(near_((HF / (d + deep_of[k]) - yb[0]) / 2), FIRST_MARK_ROW * 4, ROWS * 4), end_of[k][i] = in(near_((HF / fmax(1, d - deep_of[k]) - yb[0]) / 2), 0, ROWS * 4);      /* in pairs of lines */
        for (r = 0; r < ROWS; r++) { double q = (i + .5 - 128) / SCALED / (HF / ((yb[r] + yb[r + 1]) / 2.)); col_of[r][i] = in(floor(COLS / 2. + asin(q < -1 ? -1 : q > 1 ? 1 : q) / DEGREE / 2 + .5), 0, COLS); }
    }
    for (k = 0; k < TRACKS; k++) for (i = 0; i < track[k].marks; i++) {      /* the line is three pieces beside each other, together the road without its kerbs */
        int *q = track[k].mark[i], j; double w = (track[k].half - KW - 1) / 3;
        if (q[0] < 2) marks[k][n_marks[k]++] = (struct mark){q[2], q[3], q[0], q[1] < 2 ? 2 : q[2] % 16 == 0 ? 0 : 1, 0};
        else for (j = -1; j < 2; j++) marks[k][n_marks[k]++] = (struct mark){q[2] + near_(2 * w * (int[]){-1, 1, 0}[j + 1]), q[3], 2, 3, near_(w * 254 + 100)};
    }
}
static const char *shape[KINDS] = {"3333" ".33." ".33." "3..3" "3..3" "3333" "3333" "3333", "2222" "2222" "2222" "3333" "3333" "3333" "3333" "3333", "33.." "33.." "33.." "33.." "..33" "..33" "..33" "..33"};     /* 3: the colour of the mark, 2: that of the ice */
static void mark_shape(int kind, int k, u8 *out) {                /* k: 0 whole; 1 to 3: without the first k pairs of lines; 4 to 6: only the first k - 3 */
    int j, i; for (j = 0; j < 8; j++) for (i = 0; i < 4; i++) { int c = shape[kind][j * 4 + i]; out[j * 4 + i] = c == '.' || (k > 3 ? j / 2 >= k - 3 : j / 2 < k) ? 0 : c - '0'; }
}
static struct item { u8 from, to, c; } items[ROWS][SLOTS]; static int n_items[ROWS];

/* ---- the camera and a picture */
static double camx, camy, camz; static int k0;     /* camz: its direction */
static void view(double x, double y, double l) { camx = floor(x * 32) / 32; camy = floor(y * 32) / 32; camz = l; k0 = mod(floor(l / DEGREE / 2 - COLS / 2.), RAYS); }
static void pose(int i, double side, double turn) { double *p = t->way[i], l = p[2], x = p[0] - sin(l) * side, y = p[1] + cos(l) * side; l += turn; view(x - 40 * cos(l), y - 40 * sin(l), l); }
static void any_pose(int k) {                      /* seven of eight as one drives, the others anywhere and in any direction */
    t = track + (k & 3); int i = lot() * t->points;
    if (k >> 2 & 7) { double side = (lot() - .5) * 2.2 * t->half; pose(i, side, (lot() - .5) * 1.4); }
    else { double x = lot() * 1023, y = lot() * 1023; view(x, y, lot() * 2 * PI); }
}
static u8 screen[ROWS][COLS]; static int code[ROWS][COLS];      /* code: -1 - colour, or rel * 128 + level */
static long c_plain, c_bail, c_edge, g_plain, g_bail, g_edge, out_of_range; static double w_row[ROWS];
static void find_marks(void) {
    int i, r, cx = floor(camx), cy = floor(camy), me = t - track; memset(n_items, 0, sizeof n_items);
    for (i = n_marks[me] - 1; i >= 0; i--) {
        struct mark *q = marks[me] + i; int size = q->lies > 1 ? 3 : q->lies ? 2 - size_k[k0] : size_k[k0], wide = q->wide ? q->wide : wide_of[size], me_ = i, dx = q->x - cx, dy = q->y - cy; if (abs(dx) > 127 || abs(dy) > 127) continue;
        int z = dx * cos_k[k0] + dy * sin_k[k0], o = dy * cos_k[k0] - dx * sin_k[k0]; if (z < 0 || o < -55 * 256 || o >= 55 * 256) continue;
        int z8 = z * 2 >> 8, o8 = abs(o * 2 >> 8); if (z8 < 16 || o8 >= z8) continue;
        int d = log_2[z8] + hyp[log_1[z8] - log_1[o8]], a = top_of[size][d], b = end_of[size][d]; if (a >= b) continue; if (q->wide && me_ == n_marks[me] - 1 && abs(cos_k[k0]) <= ACROSS && o8 < 80) wide *= 3, i -= 2;      /* we look straight at the line: all three pieces as one */
        int el = o * 2 + 32768 - wide >> 8, er = o * 2 + 32768 + wide >> 8;
        for (r = a >> 2; a < b; r++) {
            int e = r * 4 + 4 < b ? 4 : b - r * 4, u = a & 3, n = e - u, k = u ? e == 4 ? u : u + e > 4 ? 4 - n : 3 + n : e == 4 ? 0 : 3 + e; a = r * 4 + 4;
            u8 from = col_of[r][el], to = col_of[r][er]; if (from < to && n_items[r] < SLOTS) items[r][n_items[r]++] = (struct item){from, to, MARK0 + q->kind * SHAPES + k};
        }
    }
}
static void draw(void) {
    int cu[MAPS], cv[MAPS], fc[MAPS], fa[MAPS], r, c, m;
    for (m = 0; m < MAPS; m++) {                   /* where in its entry the camera is, in 16 x 16 steps */
        int e = es[m]; cu[m] = floor(camx / e); cv[m] = floor(camy / e);
        double fx = (floor((camx - cu[m] * e) / e * 16) + .5) * e / 16 - e / 2., fy = (floor((camy - cv[m] * e) / e * 16) + .5) * e / 16 - e / 2.;
        fc[m] = near_(hypot(fx, fy) / U[m]); fa[m] = mod(near_(atan2(fy, fx) / 2 / PI * DIRS), DIRS);
    }
    find_marks();
    for (r = 0; r < ROWS; r++) {
        struct ring *q = ring + r; int n = 1024 / es[m = q->m], old = -1, D = 0, w = 0, i;
        for (c = 0; c < COLS; c++) {
            int k = (k0 + c) % RAYS, u = cu[m] + q->du[k], v = cv[m] + q->dv[k];
            if (q->group[k] != old) {
                old = q->group[k]; w = u < 0 || v < 0 || u >= n || v >= n ? SEA : t->what[m][v][u];
                if (w > 127) {
                    int i = t->far_[m][v][u] + CB + near_(fc[m] * cos((w - 128 - fa[m]) * 2 * PI / DIRS)) + near_(q->gc[k] * cos((w - 128 - q->ga[k]) * 2 * PI / DIRS));
                    if (i < 0 || i > 255) out_of_range++;
                    D = q->scale[i & 255]; if (D < 128) g_bail++, w_row[r] += 47; else g_edge++, w_row[r] += 63;
                } else g_plain++, w_row[r] += 13;
            }
            if (w < 128) screen[r][c] = w, code[r][c] = -1 - w, c_plain++, w_row[r] += 5;
            else if (D < 128) screen[r][c] = D, code[r][c] = -1 - D, c_bail++, w_row[r] += 5;
            else {
                int d = w - 128, lv = D - 128 + near_(q->kc[k] * cos((d - q->ka[k]) * 2 * PI / DIRS)), rel = near_(mod(d + q->sg[k], DIRS) / 2.) % REL;
                if (lv < 0 || lv >= LEVELS) out_of_range++, lv = lv < 0 ? 0 : LEVELS - 1;
                screen[r][c] = q->pattern[rel][lv]; code[r][c] = rel * 128 + lv; c_edge++; w_row[r] += 22;
            }
        }
        for (i = 0; i < n_items[r]; i++) for (c = items[r][i].from; c < items[r][i].to; c++) screen[r][c] = items[r][i].c;
    }
}

/* ---- the characters: the ones that are needed most, moved until each shows what its places need on average */
static u8 set[256][32]; static double weight[ROWS][REL * 128];
static int differ(const u8 *a, const u8 *b) { uint64_t x[4], y[4]; int i, n = 0; memcpy(x, a, 32); memcpy(y, b, 32); for (i = 0; i < 4; i++) { uint64_t d = x[i] ^ y[i]; n += __builtin_popcountll((d | d >> 1) & 0x0101010101010101ull); } return n; }
static double make_sets(int poses, int only) {     /* only: this track alone, -1: all. -> wrong points in cells with an edge, % */
    int k, r, c, i, j; double all = 0, bad = 0; memset(weight, 0, sizeof weight); seed = 7;
    for (k = 0; k < poses; k++) { any_pose(only < 0 ? k : k * 4 + only); draw(); for (r = 0; r < ROWS; r++) for (c = 0; c < COLS; c++) if (code[r][c] >= 0) weight[r][code[r][c]]++; }
    static u8 p[ROWS * REL * LEVELS][32]; static double w[ROWS * REL * LEVELS], err[ROWS * REL * LEVELS]; int n = 0, K = FIRST, it;
    for (r = 0; r < ROWS; r++) for (i = 0; i < REL; i++) for (j = 0; j < LEVELS; j++) { art(r, i, j, p[n]); w[n++] = weight[r][i * 128 + j] + .01; }
    for (k = 0; k < FIRST; k++) memset(set[k], k == 5 ? ROAD : k & 3, 32);
    for (i = 0; i < n; i++) { int b = 99; for (k = 0; k < 4; k++) { int d = differ(p[i], set[k]); if (d < b) b = d; } err[i] = b * w[i]; }
    for (; K < LIMIT; K++) { int best = 0; for (i = 1; i < n; i++) if (err[i] > err[best]) best = i; memcpy(set[K], p[best], 32); for (i = 0; i < n; i++) { double d = differ(p[i], set[K]) * w[i]; if (d < err[i]) err[i] = d; } }
    for (it = 0; it < 13; it++) {
        static double vote[256][32][4]; memset(vote, 0, sizeof vote); n = 0;
        for (r = 0; r < ROWS; r++) for (i = 0; i < REL; i++) for (j = 0; j < LEVELS; j++, n++) {
            int b = 99, bk = 0; for (k = 0; k < K; k++) if (k < 4 || k >= FIRST) { int d = differ(p[n], set[k]); if (d < b) b = d, bk = k; }
            ring[r].pattern[i][j] = bk; if (it == 12) all += w[n] * 32, bad += w[n] * b; else for (c = 0; c < 32; c++) vote[bk][c][p[n][c]] += w[n];
        }
        if (it < 12) for (k = FIRST; k < K; k++) for (i = 0; i < 32; i++) { int b = 0; double s = 0; for (j = 0; j < 4; j++) { s += vote[k][i][j]; if (vote[k][i][j] > vote[k][i][b]) b = j; } if (s > 0) set[k][i] = b; }
    }
    for (i = 0; i < KINDS; i++) for (j = 0; j < SHAPES; j++) mark_shape(i, j, set[MARK0 + i * SHAPES + j]);
    return 100 * bad / all;
}

static int on_mark(double x, double y) {            /* -> 4 pad, 5 ramp, 6 line */
    int i; int g = ground(x, y); if (g != ROAD && g != ICE) return 0;
    for (i = 0; i < t->marks; i++) { int *q = t->mark[i], kind = q[0]; double dx = fabs(x - q[2]), dy = fabs(y - q[3]); if (kind == 2 ? dy < 8 && dx < 60 && g == ROAD : dx < (q[2] % 16 ? 8 : 16) && dy < (q[3] % 16 ? 8 : 16)) return 4 + kind; }
    return 0;
}
static int exact(int x, double y) { double b = (k0 + (x + .5) / 4) * 2 * DEGREE, d = HF / y; return ground(camx + d * cos(b), camy + d * sin(b)); }
static int exact_marks(int x, double y) { double b = (k0 + (x + .5) / 4) * 2 * DEGREE, d = HF / y; int m = on_mark(camx + d * cos(b), camy + d * sin(b)); return m ? m : exact(x, y); }
static int seen(int r, int c, int j) { int s = screen[r][c / 4], v = set[s][j * 4 + c % 4]; return v == 3 && s >= MARK0 ? 4 + (s - MARK0) / SHAPES : v; }
static void stats(void) {                          /* of each track: how much is wrong, what it costs */
    int i, k, r, c, x, j;
    for (i = 0; i < TRACKS; i++) {
        long sum = 0, bad = 0; c_plain = c_bail = c_edge = g_plain = g_bail = g_edge = out_of_range = 0; memset(w_row, 0, sizeof w_row); seed = 99; enum { P = 3000 };
        for (k = 0; k < P; k++) { t = track + i; int p = lot() * t->points; double side = (lot() - .5) * 2 * t->half; pose(p, side, (lot() - .5) * 1.2); draw();
            if (k % 6 == 0) for (r = 0; r < ROWS; r++) for (c = 0; c < COLS; c++) for (j = 0; j < 8; j++) for (x = 0; x < 4; x++) if (screen[r][c] < MARK0) sum++, bad += set[screen[r][c]][j * 4 + x] != exact(c * 4 + x, yb[r] + j + .5); }
        double all = 0; for (r = 0; r < ROWS; r++) all += w_row[r] / P;
        printf("track %d: %.2f %% of the points wrong; cells/groups: plain %.0f/%.0f, edge out of view %.0f/%.0f, edge %.0f/%.0f; out of range %ld; ring code %.0f cycles (estimate), rows", i + 1, 100. * bad / sum, 1. * c_plain / P, 1. * g_plain / P,
               1. * c_bail / P, 1. * g_bail / P, 1. * c_edge / P, 1. * g_edge / P, out_of_range, all);
        for (r = 0; r < ROWS; r++) printf(" %.0f", w_row[r] / P);
        printf("\n");
    }
}
static void pictures(const char *name, int n, char **v) {      /* track:point:side:degrees ... -> what the C64 shows and the exact one, as digits, for look.py */
    FILE *f = fopen(name, "w"); int i, k, r, j, c, a, b; double s, d;
    for (i = 0; i < n; i++) if (sscanf(v[i], "%d:%d:%lf:%lf", &a, &b, &s, &d) == 4) {
        t = track + a - 1; pose(b % t->points, s, d * DEGREE); draw(); fprintf(f, "POSE %d %f %f %f\n", a, camx, camy, camz);
        for (k = 0; k < 2; k++) { fprintf(f, "GROUND\n"); for (r = 0; r < ROWS; r++) for (j = 0; j < 8; j++) { for (c = 0; c < 4 * COLS; c++) fputc('0' + (k ? exact_marks(c, yb[r] + j + .5) : seen(r, c, j)), f); fputc('\n', f); } }
    }
    fclose(f);
}
/* ---- for rings.py */
static void write_boxes(FILE *f) {                 /* for each k0: where a mark can be (steps of 8 texels, from the step in which the camera is) so that we see something of it: first and last one in x and in y */
    int i, r, dx, dy, lies, wide = 0; for (i = 0; i < TRACKS; i++) for (r = 0; r < n_marks[i]; r++) if (marks[i][r].wide > wide) wide = marks[i][r].wide;
    t = track; n_marks[0] = 1; camx = camy = 512;
    for (k0 = 0; k0 < RAYS; k0++) {
        int b[4] = {99, -99, 99, -99}, d[2];
        for (dy = -127; dy < 128; dy += 2) for (dx = -127; dx < 128; dx += 2) for (lies = 0; lies < 4; lies++) {
            marks[0][0] = (struct mark){512 + dx, 512 + dy, 0, lies, lies == 3 ? wide : 0}; find_marks(); int any = 0; for (r = 0; r < ROWS; r++) any |= n_items[r]; if (!any) continue;
            d[0] = dx, d[1] = dy; for (i = 0; i < 2; i++) { int from = floor((d[i] - 1) / 8.), to = ceil((d[i] + 1) / 8.); if (from < b[2 * i]) b[2 * i] = from; if (to > b[2 * i + 1]) b[2 * i + 1] = to; }
        }
        for (i = 0; i < 4; i++) fputc(b[i], f);
    }
}
static void write_tables(const char *name) {
    FILE *f = fopen(name, "wb"); int r, k, i, j, x, m;
    for (r = 0; r < ROWS; r++) {
        struct ring *q = ring + r; fputc(q->m, f); fwrite(q->du, 1, RAYS, f); fwrite(q->dv, 1, RAYS, f); fwrite(q->kc, 1, RAYS, f); fwrite(q->ka, 1, RAYS, f); fwrite(q->gc, 1, RAYS, f); fwrite(q->ga, 1, RAYS, f);
        for (k = 0; k < RAYS; k++) fputc(q->group[k], f);
        for (k = 0; k < RAYS; k++) fputc(q->sg[k], f);
        fwrite(q->scale, 1, 256, f); fwrite(q->pattern, 1, REL * LEVELS, f);
    }
    for (k = 0; k < 256; k++) for (j = 0; j < 8; j++) { int b = 0; for (x = 0; x < 4; x++) b = b * 4 + (set[k][j * 4 + x]); fputc(b, f); }
    for (i = 0; i < TRACKS; i++) for (t = track + i, m = 0; m < MAPS; m++) { int n = 1024 / es[m]; for (j = 0; j < n; j++) fwrite(t->what[m][j], 1, n, f); for (j = 0; j < n; j++) fwrite(t->far_[m][j], 1, n, f); }
    fwrite(sin_k, 1, RAYS, f); fwrite(cos_k, 1, RAYS, f); fwrite(log_1, 1, 256, f); fwrite(log_2, 1, 256, f); fwrite(hyp, 1, 256, f); fwrite(size_k, 1, RAYS, f); fwrite(top_of, 1, SIZES * 256, f); fwrite(end_of, 1, SIZES * 256, f); for (r = 0; r < ROWS; r++) fwrite(col_of[r], 1, 256, f);
    for (i = 0; i < TRACKS; i++) { fputc(n_marks[i], f); for (k = 0; k < 16; k++) { struct mark *q = marks[i] + k; u8 h[8] = {q->x, q->x >> 8, q->y, q->y >> 8, q->kind, q->lies, q->wide, q->wide >> 8}; fwrite(h, 1, 8, f); } }
    write_boxes(f); fclose(f);
}
static void write_drive(const char *log, const char *name) { /* the same for a race of the simulator (tools/sim.c, POSES=): one picture after the other; the first number is the track */
    FILE *f = fopen(name, "wb"), *g = fopen(log, "r"); int i, x, y, k, r, c;
    while (fscanf(g, "%d %d %d %d", &i, &x, &y, &k) == 4) {
        t = track + i; camx = x / 32.; camy = y / 32.; k0 = k; draw(); u8 h[6] = {0, x, x >> 8, y, y >> 8, k0}; fwrite(h, 1, 6, f); fwrite(screen, 1, ROWS * COLS, f);
        for (r = 0; r < ROWS; r++) for (c = 0; c < COLS; c++) { int j, w = 0; for (j = 0; j < n_items[r]; j++) if (c >= items[r][j].from && c < items[r][j].to) w = 1 + (items[r][j].c - MARK0) / SHAPES; fputc(w, f); }
    }
    fclose(f); fclose(g);
}
static void write_poses(const char *name, int count) {      /* each: kind (0 as one drives, 1 anywhere, 2 near a mark), camx, camy (1/32 texel), k0, the screen of the model, which mark has painted each cell; first those of track 1 */
    FILE *f = fopen(name, "wb"); int k, i, r, c;
    for (i = 0; i < TRACKS; i++) {
        seed = 4711 + i;
        for (k = 0; k < count; k++) {
            int kind = k % 8 == 6 ? 1 : k % 8 == 7 ? 2 : 0; t = track + i;
            if (kind == 1) { double x = lot() * 1023.9, y = lot() * 1023.9; view(x, y, lot() * 2 * PI); }
            else if (kind == 2) { struct mark *q = marks[i] + (int)(lot() * n_marks[i]); double a = lot() * 2 * PI, d = 20 + lot() * 130, x = q->x - d * cos(a), y = q->y - d * sin(a); view(fmax(0, x), fmax(0, y), a + (lot() - .5) * 1.2); }
            else { int p = lot() * t->points; double side = (lot() - .5) * 2 * t->half; pose(p, side, (lot() - .5) * 1.2); }
            draw(); int x = camx * 32, y = camy * 32; u8 h[6] = {kind, x, x >> 8, y, y >> 8, k0}; fwrite(h, 1, 6, f); fwrite(screen, 1, ROWS * COLS, f);
            for (r = 0; r < ROWS; r++) for (c = 0; c < COLS; c++) { int j, w = 0; for (j = 0; j < n_items[r]; j++) if (c >= items[r][j].from && c < items[r][j].to) w = 1 + (items[r][j].c - MARK0) / SHAPES; fputc(w, f); }
        }
    }
    fclose(f);
}
int main(int n, char **v) {
    int i, m; char *e;
    for (i = 3; i < n; i++) if ((e = strchr(v[i], '='))) { double q = atof(e + 1);
        if (!strncmp(v[i], "split", 5)) SPLIT = q; if (!strncmp(v[i], "strip", 5)) STRIP = q; if (!strncmp(v[i], "limit", 5)) LIMIT = q; if (!strncmp(v[i], "kerb", 4)) KW = q; if (!strncmp(v[i], "b0", 2)) band[0] = q; if (!strncmp(v[i], "b1", 2)) band[1] = q; if (!strncmp(v[i], "u1", 2)) U[1] = q; }
    load(v[1]); for (i = 0; i < TRACKS; i++) for (t = track + i, m = 0; m < MAPS; m++) make_map(m);
    for (i = 0; i < TRACKS; i++) t = track + i, tiles();
    bake(); mark_tables(); int only = -1; for (i = 3; i < n; i++) if (!strncmp(v[i], "only=", 5)) only = atoi(v[i] + 5) - 1;
    printf("wrong points in cells with an edge because of the characters: %.2f %%\n", make_sets(only < 0 ? 24000 : 8000, only));
    if (!strcmp(v[2], "tables")) write_tables(v[3]);
    else if (!strcmp(v[2], "poses")) write_poses(v[3], atoi(v[4]));
    else if (!strcmp(v[2], "drive")) write_drive(v[3], v[4]);
    else if (!strcmp(v[2], "stats")) stats();
    else pictures(v[2], n - 3, v + 3);
    return 0;
}
