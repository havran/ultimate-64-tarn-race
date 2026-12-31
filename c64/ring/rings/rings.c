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
enum { TRACKS = 4, RAYS = 180, COLS = 39, ROWS = 14, N = 513, DIRS = 64, LEVELS = 256, MAPS = 2, FIRST = 8 };
#define HF 4608.                    /* height of the eye (24 texels) * 192 points for 45 degrees: distance = HF / line below the horizon */
#define DEGREE (PI / 180)
#define POINTS (8 / (2 * DEGREE))   /* points for an angle of 1 */
static double KW = 6;               /* width of the kerb, texels; it is the outer part of the road */
static const int yb[ROWS + 1] = {8, 16, 24, 32, 40, 48, 56, 64, 72, 80, 88, 96, 104, 112, 120};   /* the first line of each row, below the horizon */
static const int es[MAPS] = {16, 32};             /* texels of an entry: near, far */
static double U[MAPS] = {.5, 2};                  /* unit of the distances */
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

/* the colour of a place beside the middle of an entry that has an edge, as the program sees it (scale, art) */
static int coloured(int m, int shore, double s) {
    if (!shore && s >= (BORDER - ROAD0) * U[m]) shore = 1, s -= (SHORE0 - ROAD0) * U[m]; else if (shore && s < (BORDER - SHORE0) * U[m]) shore = 0, s += (SHORE0 - ROAD0) * U[m];
    return shore ? s < 0 ? ICE : SEA : s >= 0 || m && STRIP && s < -2 * mean_half ? ICE : s < -KW && !(m && STRIP && s < -2 * mean_half + KW) ? ROAD : KERB;
}
static double worse[4][4] = {{0, 1, 1, 1}, {1.5, 0, 1.5, 1.5}, {1, 1, 0, .7}, {1, 1, .7, 0}};      /* how much a wrong colour disturbs: what is there, what we see. The kerb is narrow */
static double worth[MAPS] = {.1, .05};               /* so much of what we see of an entry must become right by an edge: it takes time */
static int no_edge(int x, int y) {                  /* a pad or a ramp is there */
    int i, j; for (i = 0; i < t->marks; i++) if (t->mark[i][0] < 2) for (j = 0; j < t->mark[i][1]; j++) { int *q = t->mark[i]; if (x == (q[2] % 16 ? q[2] / 16 : q[2] / 16 - 1 + j) && y == (q[3] % 16 ? q[3] / 16 : q[3] / 16 - 1 + j)) return 1; }
    return 0;
}
enum { P = 2000, FEW = 400, LOOKS = 60000 };
static struct seen { float x, y; u8 c; } (*seen_at)[P]; static int seen_n[64 * 64];     /* of each entry: points that are shown with its help when one drives, from its middle, and what is there */
static void look_around(int m);
static void make_map(int m) {
    int e = es[m], n = 1024 / e, x, y, i, j, k; static double gx[P], gy[P], px[P], py[P]; look_around(m);
    /* what do we see of an entry in general, for those that one seldom sees? The camera is somewhere in its own one; any row, any ray and any point of the cell: how far is it from the middle of the entry that is asked for this ray? */
    for (seed = 7, k = 0; k < P; k++) {
        int r = m ? k % SPLIT : SPLIT + k % (ROWS - SPLIT); double b = (int)(lot() * RAYS) * 2 * DEGREE, rho = HF / ((yb[r] + yb[r + 1]) / 2.), dx = rho * cos(b + DEGREE), dy = rho * sin(b + DEGREE), d = HF / (yb[r] + lot() * 8); b += lot() * 2 * DEGREE;
        gx[k] = d * cos(b) - near_(dx / e) * e + (lot() - .5) * e; gy[k] = d * sin(b) - near_(dy / e) * e + (lot() - .5) * e;
    }
    for (y = 0; y < n; y++) for (x = 0; x < n; x++) {
        double u = (x + .5) * e, v = (y + .5) * e, plain[4] = {0}, edge = 1e9; static u8 want[P]; int c, best = ROAD, shore, what = 0, far_ = 0, tried = 0, was[100][3], own = seen_n[y * n + x], all; if (own > P) own = P;
        for (all = own < FEW ? FEW : own, k = 0; k < all; k++) {         /* in another order, because the first quarter is used alone */
            if (k < own) { struct seen *q = seen_at[y * n + x] + k * 7919L % own; px[k] = q->x; py[k] = q->y; want[k] = q->c; } else px[k] = gx[k], py[k] = gy[k], want[k] = ground(u + px[k], v + py[k]);
            for (c = want[k], i = 0; i < 4; i++) plain[i] += worse[c][i] / all;
        }
        if (plain[ICE] < plain[best]) best = ICE; if (plain[SEA] < plain[best]) best = SEA;
        t->what[m][y][x] = best; t->far_[m][y][x] = 0; if (plain[best] <= worth[m] || m == 0 && no_edge(x, y)) continue;
        for (shore = 0; shore < 2; shore++) for (j = 0; j < 9; j++) {
            /* a straight line that fits around a place here, then the one beside it with which most is right */
            double a = u + (j % 3 - 1) * e * .6, b = v + (j / 3 - 1) * e * .6, dx = get(a + 2, b, shore) - get(a - 2, b, shore), dy = get(a, b + 2, shore) - get(a, b - 2, shore); if (dx * dx + dy * dy < 1) continue;
            double w = atan2(dy, dx), D = get(a, b, shore) - (a - u) * cos(w) - (b - v) * sin(w); int q = near_(w / 2 / PI * DIRS), f = near_(D / U[m]), step, lo = shore ? -34 : -36, hi = shore ? 26 : 44; double least = 1e9;
            if (f < lo - 8 || f > hi + 8) continue; f = f < lo ? lo : f > hi ? hi : f;
            for (step = 4; step; step /= 2) for (least = 1e9;;) {             /* the big steps with a quarter of the points */
                int bq = q, bf = f, dq, df, points = step > 1 ? all / 4 : all;
                for (dq = -1; dq < 2; dq++) for (df = -1; df < 2; df++) {
                    int f2 = f + df * step, q2 = q + dq * (step + 1) / 2; if (f2 < lo || f2 > hi) continue; double cs = cos(q2 * 2 * PI / DIRS), sn = sin(q2 * 2 * PI / DIRS), sum = 0;
                    for (k = 0; k < points && sum < least; k++) sum += worse[want[k]][coloured(m, shore, f2 * U[m] + cs * px[k] + sn * py[k])] / points;
                    if (sum < least - 1e-9) least = sum, bq = q2, bf = f2;
                }
                if (bq == q && bf == f) break; q = bq; f = bf;
                if (step == 1) { for (i = 0; i < tried; i++) if (was[i][0] == shore && was[i][1] == mod(q, DIRS) && was[i][2] == f) break; if (i < tried) break; was[tried][0] = shore; was[tried][1] = mod(q, DIRS); was[tried][2] = f; if (tried < 99) tried++; }      /* been there */
            }
            if (least < edge) edge = least, what = 128 + mod(q, DIRS), far_ = (shore ? SHORE0 : ROAD0) + f - CB;
        }
        if (plain[best] - edge > worth[m]) t->what[m][y][x] = what, t->far_[m][y][x] = far_;
    }
}

static void tiles(void) {                           /* the program looks at the map too: 4 a pad, 5 a ramp (both look like road), 6 a ramp on the ice */
    int i, j; for (i = 0; i < t->marks; i++) if (t->mark[i][0] < 2) for (j = 0; j < t->mark[i][1]; j++) {
        int *q = t->mark[i], x = q[2] % 16 ? q[2] / 16 : q[2] / 16 - 1 + j, y = q[3] % 16 ? q[3] / 16 : q[3] / 16 - 1 + j; u8 *w = &t->what[0][y][x];
        if (*w == ROAD) *w = 4 + q[0]; else if (*w == ICE && q[0]) *w = 6; else fprintf(stderr, "a mark on an edge: %d %d\n", x, y), exit(1);
    }
}

/* ---- what is the same for all tracks, for each ring */
static int room[ROWS] = {1942, 2638, 1942, 2564, 3088, 3170, 3432, 1867, 1877, 2229, 2244, 2255, 2238, 2113};    /* so many bytes has the bank of a ring for its patterns */
static double step[ROWS] = {8, 4, 2, 1, .75, .625, .5, .5, .5, .5, .5, .5, .5, .5};      /* texels of a level: the unit of the map, or twice as much ..., so that nothing is rounded there */
static struct ring {
    int m; double rho, V, ext, cr;                 /* map; distance; texels of a level; how far a cell is from the middle of its group, and its corners from its own middle */
    signed char du[RAYS], dv[RAYS];                /* the entry of a ray, from that of the camera */
    int group[RAYS], sg[RAYS]; u8 gc[RAYS], ga[RAYS], kc[RAYS], ka[RAYS];     /* its group: rays beside each other with the same entry; what turns the direction; where the middle of the group and of the cell are */
    int most, levels, lo, shore, cut, kinds; u8 kind_of[DIRS], angle[DIRS];   /* a cell is at most so many levels from its group; so many levels; the level 0 of the road and of the shore; from cut on it is a shore. The directions of an edge, seen from the cell, for which there are characters */
    u8 scale[256], pattern[DIRS][LEVELS];                     /* index -> 128 + level or colour; the characters */
} ring[ROWS];
static void bake(void) {
    int r, k, i, a, c, b, d, z;
    for (r = 0; r < ROWS; r++) {
        struct ring *q = ring + r; int m = q->m = r < SPLIT, e = es[m], start = 0; double rho = q->rho = HF / ((yb[r] + yb[r + 1]) / 2.), px[RAYS], py[RAYS];
        for (k = 0; k < RAYS; k++) { double b = (k + .5) * 2 * DEGREE; px[k] = rho * cos(b); py[k] = rho * sin(b); q->du[k] = near_(px[k] / e); q->dv[k] = near_(py[k] / e); q->sg[k] = mod(near_(-b / 2 / PI * DIRS), DIRS); }
        while (q->du[start] == q->du[RAYS - 1] && q->dv[start] == q->dv[RAYS - 1]) start++;
        for (i = start; i < start + RAYS;) {
            int f = i % RAYS, n = 0, l; double sx, sy, best = 1e9;
            while (n < RAYS && q->du[(i + n) % RAYS] == q->du[f] && q->dv[(i + n) % RAYS] == q->dv[f]) n++;
            l = (i + n - 1) % RAYS; sx = (px[f] + px[l]) / 2; sy = (py[f] + py[l]) / 2;       /* its middle is that between the first one and the last one */
            double gx = sx - q->du[f] * e, gy = sy - q->dv[f] * e;
            for (c = 0; c < 24; c++) for (b = 0; b < DIRS; b++) { double h = hypot(c * U[m] * cos(b * 2 * PI / DIRS) - gx, c * U[m] * sin(b * 2 * PI / DIRS) - gy); if (h < best) best = h, q->gc[f] = c, q->ga[f] = b; }
            sx = q->du[f] * e + q->gc[f] * U[m] * cos(q->ga[f] * 2 * PI / DIRS); sy = q->dv[f] * e + q->gc[f] * U[m] * sin(q->ga[f] * 2 * PI / DIRS);
            for (a = 0; a < n; a++) {
                l = (i + a) % RAYS; double h = hypot(px[l] - sx, py[l] - sy); if (h > q->ext) q->ext = h;
                q->group[l] = f; q->gc[l] = q->gc[f]; q->ga[l] = q->ga[f]; if (n <= 20) q->sg[l] = mod(near_(-(f + n / 2.) / RAYS * DIRS), DIRS);
            }
            i += n;
        }
        double lat = 4 * rho / POINTS, dep = HF / yb[r] - rho, wide = r < STRIP ? 2 * mean_half : KW; q->cr = hypot(lat, dep); double g = q->cr + q->ext, V = q->V = step[r];
        /* the numbers of a cell: those that make the sum of both parts right, on average over all directions of an edge */
        for (k = 0; k < RAYS; k++) {
            double x = px[k] - q->du[k] * e, y = py[k] - q->dv[k] * e, best = 1e9, rest[DIRS]; int turned[DIRS];
            for (d = 0; d < DIRS; d++) rest[d] = x * cos(d * 2 * PI / DIRS) + y * sin(d * 2 * PI / DIRS) - U[m] * near_(q->gc[k] * cos((d - q->ga[k]) * 2 * PI / DIRS));
            for (c = 0; c < 24; c++) { for (d = 0; d < DIRS; d++) turned[d] = near_(c * cos(d * 2 * PI / DIRS));
                for (b = 0; b < DIRS; b++) { double sum = 0; for (d = 0; d < DIRS; d++) { double f = rest[d] - V * turned[d - b & DIRS - 1]; sum += f * f; } if (sum < best) best = sum, q->kc[k] = c, q->ka[k] = b; } }
            if (q->kc[k] > q->most) q->most = q->kc[k];
        }
        if (q->most > 22) fprintf(stderr, "row %d: a cell is too far from its group\n", r), exit(1);
        q->lo = near_((-wide - g) / V) - q->most; z = near_(g / V) + q->most; q->cut = z - q->lo; q->shore = -(q->cut + (int)ceil(q->cr / V) + 1); q->levels = z - q->shore + 1;
        if (q->levels - 2 * q->most > 128 || q->levels + 24 - q->most > 256) fprintf(stderr, "row %d: too many levels, %d\n", r, q->levels), exit(1);
        for (i = 0; i < 256; i++) {
            int shore = i >= BORDER; double s = (i - (shore ? SHORE0 : ROAD0)) * U[m];
            q->scale[i] = s < (shore ? -g : -wide - g) ? shore || r < STRIP ? ICE : ROAD : s > g ? shore ? SEA : ICE : 128 + near_(s / V) - (shore ? q->shore : q->lo) - q->most;
        }
        for (i = 0; i < DIRS; i++) q->kind_of[i] = q->angle[i] = i; q->kinds = DIRS;
    }
}
/* the exact picture of a level: 4 x 8 points; the edge has this direction, seen from the cell */
static void art(int r, double angle, int level, u8 *out) {
    struct ring *q = ring + r; int shore = level > q->cut, i, j; double s = (level + (shore ? q->shore : q->lo)) * q->V, w = angle * 2 * PI / DIRS, cs = cos(w), sn = sin(w);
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
static void look_around(int m) {
    int e = es[m], n = 1024 / e, r, c, k; if (!seen_at) seen_at = malloc(sizeof *seen_at * 64 * 64); memset(seen_n, 0, sizeof seen_n); seed = 77;
    for (k = 0; k < LOOKS; k++) {
        int p = lot() * t->points; double side = (lot() - .5) * 2.2 * t->half; pose(p, side, (lot() - .5) * 1.4); int cu = floor(camx / e), cv = floor(camy / e);
        for (r = 0; r < ROWS; r++) if (ring[r].m == m) for (c = 0; c < COLS; c++) {
            int q = (k0 + c) % RAYS, u = cu + ring[r].du[q], v = cv + ring[r].dv[q], i, j; if (u < 0 || v < 0 || u >= n || v >= n) continue;
            double b = (k0 + c + lot()) * 2 * DEGREE, d = HF / (yb[r] + lot() * 8), x = camx + d * cos(b), y = camy + d * sin(b); i = v * n + u; j = seen_n[i]++; if (j >= P) j = lot() * seen_n[i];
            if (j < P) seen_at[i][j] = (struct seen){x - (u + .5) * e, y - (v + .5) * e, ground(x, y)};
        }
    }
}
static u8 screen[ROWS][COLS]; static int code[ROWS][COLS];      /* code: -1 - colour, or direction * LEVELS + level */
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
                int d = w - 128, lv = D - 128 + q->most + near_(q->kc[k] * cos((d - q->ka[k]) * 2 * PI / DIRS)), to = mod(d + q->sg[k], DIRS);
                if (lv < 0 || lv >= q->levels) out_of_range++, lv = lv < 0 ? 0 : q->levels - 1;
                screen[r][c] = q->pattern[q->kind_of[to]][lv]; code[r][c] = to * LEVELS + lv; c_edge++; w_row[r] += 22;
            }
        }
        for (i = 0; i < n_items[r]; i++) for (c = items[r][i].from; c < items[r][i].to; c++) screen[r][c] = items[r][i].c;
    }
}

/* ---- the characters: the ones that are needed most, moved until each shows what its places need on average */
static u8 set[256][32]; static double weight[ROWS][DIRS][LEVELS];
static int differ(const u8 *a, const u8 *b) { uint64_t x[4], y[4]; int i, n = 0; memcpy(x, a, 32); memcpy(y, b, 32); for (i = 0; i < 4; i++) { uint64_t d = x[i] ^ y[i]; n += __builtin_popcountll((d | d >> 1) & 0x0101010101010101ull); } return n; }
/* the directions for which a ring has characters: as many as its bank has room for, those with which the others are least wrong */
static void choose_directions(void) {
    static u8 p[DIRS][LEVELS][32]; static double wrong[DIRS][DIRS]; int r, i, j, l, n;
    for (r = 0; r < ROWS; r++) {
        struct ring *q = ring + r; int in_use[DIRS] = {0}; n = room[r] / q->levels; if (n > DIRS) n = DIRS;
        for (i = 0; i < DIRS; i++) for (l = 0; l < q->levels; l++) art(r, i, l, p[i][l]);
        for (i = 0; i < DIRS; i++) for (j = 0; j < DIRS; j++) { wrong[i][j] = 0; for (l = 0; l < q->levels; l++) wrong[i][j] += (weight[r][i][l] + .01) * differ(p[i][l], p[j][l]); }
        for (q->kinds = 0; q->kinds < n; q->kinds++) for (int again = 0; again < (q->kinds + 1 == n ? 4 * n : 1); again++) {       /* one more, the best; at the end each once more */
            double least = 1e30; int best = 0, out = again ? again % n : -1; if (out >= 0) in_use[q->angle[out]] = 0;
            for (j = 0; j < DIRS; j++) if (!in_use[j]) {
                double sum = 0; for (i = 0; i < DIRS; i++) { double w = wrong[i][j]; for (l = 0; l < q->kinds + (out >= 0); l++) if (l != out && wrong[i][q->angle[l]] < w) w = wrong[i][q->angle[l]]; sum += w; }
                if (sum < least) least = sum, best = j;
            }
            q->angle[out >= 0 ? out : q->kinds] = best; in_use[best] = 1;
        }
        for (i = 0; i < DIRS; i++) for (l = q->kind_of[i] = 0; l < n; l++) if (wrong[i][q->angle[l]] < wrong[i][q->angle[q->kind_of[i]]]) q->kind_of[i] = l;
    }
}
/* What is really there where a far row says "this direction, this level": counted on the views of a race. A cell far away shows more than the edge: behind the ice is often the sea, the road bends */
enum { FAR_ROWS = 4, FAR_LEVELS = 160, VIEWS = 40000 }; static uint16_t truth[FAR_ROWS][DIRS][FAR_LEVELS][32][4];
static void find_truth(int only) {
    int k, r, c, i; seed = 1234567;
    for (k = 0; k < VIEWS; k++) {
        any_pose(only < 0 ? k : k * 4 + only); draw();
        for (r = 0; r < FAR_ROWS; r++) for (c = 0; c < COLS; c++) if (code[r][c] >= 0) {
            uint16_t (*q)[4] = truth[r][code[r][c] / LEVELS][code[r][c] % LEVELS]; if (ring[r].levels > FAR_LEVELS) exit(4);
            for (i = 0; i < 32; i++) { double b = (k0 + c + (i % 4 + lot()) / 4) * 2 * DEGREE, d = HF / (yb[r] + i / 4 + lot()); q[i][ground(camx + d * cos(b), camy + d * sin(b))]++; }
        }
    }
}
/* the states (a direction and a level of a row): how much it disturbs when a point of it has the colour 0 to 3 */
static struct state { float cost[32][4]; double w; int r, i, j; } states[40000]; static int n_states;
static void add_states(int r) {
    int i, j, k, d, c; static float share[32][4]; u8 p[32];
    for (i = 0; i < ring[r].kinds; i++) for (j = 0; j < ring[r].levels; j++) {
        struct state *q = states + n_states++; if (n_states > 40000) exit(3); q->r = r; q->i = i; q->j = j; q->w = .01; art(r, ring[r].angle[i], j, p); memset(share, 0, sizeof share);
        for (d = 0; d < 32; d++) share[d][p[d]] = 3;            /* the edge as it should be, for what is seldom seen */
        for (k = 0; k < DIRS; k++) if (ring[r].kind_of[k] == i) { q->w += weight[r][k][j]; if (r < FAR_ROWS) for (d = 0; d < 32; d++) for (c = 0; c < 4; c++) share[d][c] += truth[r][k][j][d][c]; }
        for (d = 0; d < 32; d++) { float sum = 0, most = 0; for (c = 0; c < 4; c++) { sum += share[d][c]; if (share[d][c] > most) most = share[d][c]; } for (c = 0; c < 4; c++) q->cost[d][c] = (most - share[d][c]) / sum; }     /* what no character can help is not counted */
    }
}
static double costs(const struct state *q, const u8 *a) { double s = 0; int i; for (i = 0; i < 32; i += 4) s += q->cost[i][a[i]] + q->cost[i + 1][a[i + 1]] + q->cost[i + 2][a[i + 2]] + q->cost[i + 3][a[i + 3]]; return s; }
static double cluster(u8 (*to)[32], const u8 *fixed, int most) {      /* the characters that show these states best -> what is still wrong. fixed: 1: it stays as it is, 2: it is not for them */
    static double err[40000]; int i, k, c, it, d; double all = 0;
    for (i = 0; i < n_states; i++) { err[i] = 1e9; for (k = 0; k < most; k++) if (fixed[k] == 1) { double q = costs(states + i, to[k]) * states[i].w; if (q < err[i]) err[i] = q; } }
    for (k = 0; k < most; k++) if (!fixed[k]) {
        int best = 0; for (i = 1; i < n_states; i++) if (err[i] > err[best]) best = i;
        for (d = 0; d < 32; d++) for (to[k][d] = 0, c = 1; c < 4; c++) if (states[best].cost[d][c] < states[best].cost[d][to[k][d]]) to[k][d] = c;
        for (i = 0; i < n_states; i++) { double q = costs(states + i, to[k]) * states[i].w; if (q < err[i]) err[i] = q; }
    }
    for (it = 0; it < 17; it++) {
        static double vote[256][32][4]; memset(vote, 0, sizeof vote); all = 0;
        for (i = 0; i < n_states; i++) {
            struct state *q = states + i; int bk = 0; double b = 1e9; for (k = 0; k < most; k++) if (fixed[k] < 2) { double x = costs(q, to[k]); if (x < b - 1e-6) b = x, bk = k; }
            ring[q->r].pattern[q->i][q->j] = bk; all += b * q->w; for (d = 0; d < 32; d++) for (c = 0; c < 4; c++) vote[bk][d][c] += q->cost[d][c] * q->w;
        }
        if (it < 16) for (k = 0; k < most; k++) if (!fixed[k]) for (d = 0; d < 32; d++) for (c = 0; c < 4; c++) if (vote[k][d][c] < vote[k][d][to[k][d]] - 1e-9) to[k][d] = c;
    }
    return all;
}
static double make_sets(int poses, int only) {     /* only: this track alone, -1: all. -> wrong points in cells with an edge, % */
    int k, r, c, i, j; double all = 0, bad; static u8 fixed[256]; memset(weight, 0, sizeof weight); seed = 7;
    for (k = 0; k < poses; k++) { any_pose(only < 0 ? k : k * 4 + only); draw(); for (r = 0; r < ROWS; r++) for (c = 0; c < COLS; c++) if (code[r][c] >= 0) weight[r][code[r][c] / LEVELS][code[r][c] % LEVELS]++; }
    choose_directions(); find_truth(only);
    for (r = 0; r < ROWS; r++) add_states(r);
    for (i = 0; i < n_states; i++) all += states[i].w * 32;
    for (k = 0; k < 256; k++) if (k < FIRST) memset(set[k], k == 5 ? ROAD : k & 3, 32), fixed[k] = k < 4 ? 1 : 2; else fixed[k] = k >= LIMIT ? 2 : 0;
    bad = cluster(set, fixed, 256);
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
        fwrite(q->scale, 1, 256, f); fputc(q->most, f); fputc(q->levels, f); fputc(q->kinds, f); fwrite(q->kind_of, 1, DIRS, f); for (k = 0; k < q->kinds; k++) fwrite(q->pattern[k], 1, q->levels, f);
        for (k = 0; k < q->kinds; k++) for (i = 0; i < q->levels; i++) { int n = 0; for (j = 0; j < DIRS; j++) if (q->kind_of[j] == k) n += weight[r][j][i]; fwrite(&n, 4, 1, f); }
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
        if (!strncmp(v[i], "split", 5)) SPLIT = q; if (!strncmp(v[i], "strip", 5)) STRIP = q; if (!strncmp(v[i], "limit", 5)) LIMIT = q; if (!strncmp(v[i], "kerb", 4)) KW = q; if (!strncmp(v[i], "w0", 2)) worth[0] = q; if (!strncmp(v[i], "w1", 2)) worth[1] = q; if (!strncmp(v[i], "u1", 2)) U[1] = q; }
    load(v[1]); bake(); for (i = 0; i < TRACKS; i++) for (t = track + i, m = 0; m < MAPS; m++) make_map(m);
    for (i = 0; i < TRACKS; i++) t = track + i, tiles();
    mark_tables(); int only = -1; for (i = 3; i < n; i++) if (!strncmp(v[i], "only=", 5)) only = atoi(v[i] + 5) - 1;
    printf("wrong points in cells with an edge because of the characters: %.2f %%\n", make_sets(only < 0 ? 24000 : 8000, only));
    if (!strcmp(v[2], "tables")) write_tables(v[3]);
    else if (!strcmp(v[2], "poses")) write_poses(v[3], atoi(v[4]));
    else if (!strcmp(v[2], "drive")) write_drive(v[3], v[4]);
    else if (!strcmp(v[2], "stats")) stats();
    else pictures(v[2], n - 3, v + 3);
    return 0;
}
