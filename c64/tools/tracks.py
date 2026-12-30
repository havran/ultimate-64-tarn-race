"""The tracks. All places in tiles, x to the right, y down; the world has 64 x 64 of them, 16 x 16 texels each. python3 tools/tracks.py: pictures of all, build/look_track_*.png

way: the middle of the road goes through these points (a closed curve). At the line one drives north, and the road is straight for 6 tiles before it.
half: of the road's width. border: so far from the edge of the world the water begins. inner: water inside of the track, so far from the middle of the road (none: only the lakes).
line: x and row of the line. clear: x, y, how far around it nothing may stand (scenery.py). pads, ramps: tiles, or how far along the way (0 to 1; two tiles side by side), with how much to the side.
lakes: middle and radii. fill: where two shores would meet: ice (middle, radius, how much). boxes: where on the way: 3 boxes side by side.
points: of the way, for the rivals and the laps. ahead - 1 of them may be left out: enough for the short cuts, too few to change to the road beside this one.
colours: what differs from gen.PALETTE. land: the numbers of the colours of its ice and its water in the title (title.PALETTE)."""

TRACKS = [
    dict(name="LAGOON LOOP", land=(13, 5), half=3.05, border=3, inner=None, line=(10, 39), points=40, ahead=6,
         way=[(10, 40), (10, 20), (17, 10), (29, 9), (36, 16), (33, 26), (24, 31), (24, 40), (34, 43), (43, 36), (45, 22), (50, 11), (56, 19), (56, 38), (50, 51),
              (36, 54), (20, 56), (11, 50)],
         pads=[(9, 27), (10, 27), (27, 8), (27, 9), (24, 35), (55, 27), (56, 27), (40, 53), (40, 54)],
         ramps=[(27, 33), (27, 34), (55, 32), (56, 32)],        # the first two lie on the shore: a short cut over the lagoon
         clear=[(35.5, 36.5, 4.5)],                             # where one comes down after it: nothing stands there
         lakes=[(23, 18, 7, 3.8), (16.6, 34, 2, 8), (33, 35, 3.7, 2.4), (19.3, 47.5, 3.2, 2.6), (49.8, 34, 2, 5.5)],
         fill=[(41.5, 11, 6, 5)], boxes=(.13, .45, .78), colours={}),
    dict(name="NIGHT CROSSING", land=(14, 6), half=2.75, border=2.5, inner=None, line=(8, 41), points=44, ahead=4,
         way=[(8, 42), (8, 20), (13, 9), (24, 8), (30, 16), (27, 27), (31, 36), (41, 41), (48, 49), (56, 46), (56, 34), (49, 27), (46, 19), (51, 14.5), (53, 10), (50, 6.5), (44.5, 6.5), (39.3, 10.5),
              (38, 18), (38, 28), (38, 39), (35, 50), (27, 56), (14, 56)],
         pads=[.06, .27, .6, .9], ramps=[.765], lakes=[(17.3, 31, 4.2, 16), (47, 37, 2.2, 3.2)], fill=[], boxes=(.2, .5, .84),
         colours={11: (52, 48, 84), 12: (74, 70, 116), 13: (126, 148, 206), 14: (98, 118, 180), 15: (30, 34, 84), 6: (20, 22, 72), 5: (16, 60, 120), 3: (64, 168, 206), 4: (70, 40, 130)}),
    dict(name="THE FURNACE", land=(15, 5), half=2.5, border=2, inner=None, line=(8, 41), points=46, ahead=4,
         way=[(8, 42), (8, 17), (13, 8), (30, 7.5), (45, 7), (54, 7.5), (57.5, 13), (54, 19), (46, 20), (38, 16.5), (25, 17), (17.5, 21), (18, 28), (25, 30), (33, 28.5), (43, 30), (53, 28.5), (57, 33),
              (55, 39), (47, 42), (39, 38.5), (30, 38.5), (22, 40.5), (21, 46), (27, 49.5), (38, 49), (47, 50), (50.5, 54), (46, 57.7), (32, 57.5), (14, 57)],
         pads=[.05, .2, .42, .72, .93], ramps=[.55], lakes=[(48.5, 13.3, 3.6, 1.8), (30, 22.9, 6, 1.9), (15.5, 36.5, 2.1, 4.3), (48, 35.2, 3.3, 1.7)], fill=[(33, 23, 14, 6), (33, 44, 13, 6)], boxes=(.13, .5, .8),
         colours={13: (232, 170, 112), 14: (206, 134, 84), 15: (255, 196, 120), 6: (214, 84, 60), 4: (112, 48, 72), 11: (70, 60, 78), 12: (98, 84, 100)}),
    dict(name="THE LONG THAW", land=(10, 4), half=2.4, border=2, inner=None, line=(7, 44), points=48, ahead=4,
         way=[(7, 46), (7, 14), (8.5, 8.5), (12, 6.7), (15, 9.5), (15.5, 16), (15.2, 27), (15.2, 40), (16.3, 45.5), (19.5, 47.3), (22.8, 45), (23.8, 38), (23, 27), (24, 14), (29, 7), (42, 7.5), (53, 7),
              (57, 11), (53.5, 16.5), (42, 15.7), (34.5, 17.5), (34, 23.5), (39, 26), (47, 25), (54.5, 26), (57, 31), (53, 35.5), (45, 35.5), (35, 34.5), (31.5, 40), (36, 45.5), (48, 44.5), (56, 47),
              (56, 54), (50, 56), (42, 55), (26, 56.5), (12, 57)],
         pads=[.04, .15, .3, .5, .75, .92], ramps=[.6], lakes=[(28.3, 25.5, 1.25, 4.5), (28.5, 50.5, 4.5, 1.9), (47.5, 50, 3.6, 1.2)], fill=[(40.5, 40, 8, 6)], boxes=(.1, .4, .7),
         colours={13: (255, 224, 220), 14: (244, 186, 196), 15: (255, 176, 150), 6: (176, 72, 132), 4: (118, 62, 134), 5: (92, 96, 190), 3: (150, 212, 244), 11: (84, 66, 98), 12: (112, 90, 128)}),
]


def curve(t):
    out, w = [], t["way"]
    n = len(w)
    for i in range(n):
        a, b, c, d = (w[(i + k) % n] for k in (-1, 0, 1, 2))
        for s in range(40):
            k = s / 40
            out.append(tuple(.5 * (2 * q + (r - p) * k + (2 * p - 5 * q + 4 * r - s_) * k * k + (3 * q - p - 3 * r + s_) * k ** 3) for p, q, r, s_ in zip(a, b, c, d)))
    return out


if __name__ == "__main__":
    import os
    import sys
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import gen
    for i, t in enumerate(TRACKS):
        if len(sys.argv) < 2 or str(i + 1) in sys.argv[1:]:
            gen.picture(i, gen.track(t))
