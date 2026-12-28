"""Our hovercraft as one sees it on foot, after the model "Vznášadlo pre C64" of the user (3D Builds): its hull, cabin, instrument consoles and nozzles,
1 mm there is SCALE here. Added: what glows in the nozzles. It looks to +z."""
from tree import normal_of, sub, dot

SCALE, FOOT = 1.6, 32                                     # the skirt at -25 mm rests on the ice
BEAM, BOW, SKIRT, TIP, SHOULDER, STERN, BELT = 48, 100, 19, 11, 22, 60, -6       # the parameters of the model
CONSOLE = 4 + 11                                        # the top of the consoles
SLOPE = (BEAM - TIP) / (BOW - SHOULDER)
SLANT = (1 + SLOPE ** 2) ** .5
TOP = round(FOOT + 52 * SCALE)                          # the roof of the cabin
at = lambda x, y, z: (round(x * SCALE), round(FOOT + (z + 25) * SCALE), round(-y * SCALE))


def outline(h, a, b, c, d):
    """Half of the hull at a height h from its widest line: bow, shoulder, stern"""
    return [(TIP + a * h * SLOPE - b * h * SLANT, a * h - BOW), (BEAM - c * h, -BOW + (BEAM - c * h - TIP + b * h * SLANT) / SLOPE), (BEAM - c * h, STERN - d * h)]


def around(half, height):
    return [at(x, y, height(x, y)) for x, y in half + [(-x, y) for x, y in half[::-1]]]


def solid(faces):
    """All faces of a convex piece, turned to the outside"""
    points = [p for f in faces for p in f]
    middle = [sum(c) / len(points) for c in zip(*points)]
    return [f if dot(normal_of(f), sub(f[0], middle)) > 0 else f[::-1] for f in faces]


def on(face, *where):
    """Points on a face with four corners: (0, 0) the first one, (1, 0) the second, (0, 1) the last"""
    a, b, c, d = face
    return [tuple(round((p * (1 - u) + q * u) * (1 - v) + (s * (1 - u) + r * u) * v) for p, q, r, s in zip(a, b, c, d)) for u, v in where]


def console(s):
    """The instrument console on the panel at one side (s = 1 or -1), a wedge: its front leans back along the edge of the hull, its top runs down to the
    stern. -> what one sees of it: outside, front, top, inside; it lies on the hull"""
    lean = (SLANT - .9) / SLOPE
    shoulder = -BOW + (BEAM - TIP) / SLOPE
    front = lambda z: shoulder + lean * (z - BELT)
    inner = BEAM - .9 * 9.24 / (1 - .08 * lean)         # there the panel meets the deck
    root = BELT + (BEAM - inner) / .9
    crest = front(CONSOLE)
    fall = (CONSOLE + 7) / (50 - crest)                 # it comes down to the line at -7 mm 50 mm behind the middle
    end = lambda z: crest + (CONSOLE - z) / fall
    a, b, c = [at(s * BEAM, y, z) for y, z in ((front(BELT), BELT), (crest, CONSOLE), (end(BELT), BELT))]
    d, e, f = [at(s * inner, y, z) for y, z in ((front(root), root), (crest, CONSOLE), (end(root), root))]
    middle = [sum(v) / 6 for v in zip(a, b, c, d, e, f)]
    return [q if dot(normal_of(q), sub(q[0], middle)) > 0 else q[::-1] for q in ([a, b, c], [a, b, e, d], [b, c, f, e], [d, e, f])]


def crest(s):
    """The upper edge of the front of a console: there the lines to the cross begin"""
    top = [p for p in console(s)[1] if p[1] == max(q[1] for q in console(s)[1])]
    assert len(top) == 2
    return top


def belt():
    """For the collisions: the widest outline"""
    return around(outline(0, 0, 0, 0, 0), lambda x, y: BELT)


def polygons(tones):
    dark, middle, light, shadow = tones
    out = []
    lit = lambda f: dot(normal_of(f), (-.55, .58, -.6)) >= .12
    paint = lambda f, tone: out.append((f, tone if isinstance(tone, int) else tone[not lit(f)]))
    low, wide = outline(SKIRT, .9, .45, .4, .3), outline(0, 0, 0, 0, 0)
    top = []                                            # the panels go up to the deck, which drops to the bow
    for (x, y), (u, v) in zip(wide, outline(20, 2.2, 1, .9, .35)):
        t = (11 + .08 * y) / (20 - .08 * (v - y))
        top.append((x + (u - x) * t, y + (v - y) * t))
    rings = around(low, lambda x, y: BELT - SKIRT), around(wide, lambda x, y: BELT), around(top, lambda x, y: 5 + .08 * y)
    for a, b, tone in (rings[0], rings[1], (middle, dark)), (rings[1], rings[2], (light, shadow)):
        for f in solid([[a[i], a[(i + 1) % 6], b[(i + 1) % 6], b[i]] for i in range(6)]):
            paint(f, tone)
    paint(solid([rings[2], rings[0]])[0], light)
    # the cabin: from the side, and half of its width there
    side = [(9, -58, .36), (21, 34, 7.72), (13, 22, 27), (8.34, -14, 24)]
    r, l = [at(*p) for p in side], [at(-x, y, z) for x, y, z in side]
    screen, back, roof, right, left = solid([[l[0], r[0], r[3], l[3]], [r[1], l[1], l[2], r[2]], [r[3], r[2], l[2], l[3]], r, l])
    for f, tone in (screen, middle), (back, dark), (roof, middle), (right, (middle, dark)), (left, (middle, dark)):
        paint(f, tone)
    for s in 1, -1:                                     # the other way round than the cabin and the skirt, or one would not see them before those
        for f, tone in zip(console(s), ((dark, middle), (middle, dark), middle, (dark, middle))):
            paint(f, tone)
    # two nozzles; their roots lie on the panel at the stern
    for s in 1, -1:
        inner = [(19 + s_ * w, STERN - .35 * (z - BELT), z) for s_, w, z in ((-1, 9.48, -5), (1, 9.48, -5), (1, 7.58, 6.945), (-1, 7.58, 6.945))]
        mouth = [(19 + s_ * 11, 63, z) for s_, z in ((-1, -5), (1, -5), (1, 11), (-1, 11))]
        a, b = [[at(s * x, y, z) for x, y, z in q] for q in (inner, mouth)]
        faces = solid([[a[i], a[(i + 1) % 4], b[(i + 1) % 4], b[i]] for i in range(4)] + [b, a])
        for f in faces[:4]:
            paint(f, (middle, dark))
        paint(faces[4], dark)
        paint(on(faces[4], (.2, .2), (.8, .2), (.8, .8), (.2, .8)), light)
    return out


if __name__ == "__main__":
    import rocket
    rocket.tell(polygons((0, 1, 2, 3)))
