"""The mountains of the 3D race (panorama in ../../tools/gen.py: 160 characters around, 8 lines), here 180 characters around, 2 degrees each, and lines 3 to 6 of it; the big number stands above them"""
from images import TOP, big  # noqa: F401

ROWS, COLUMNS, SEEN = range(3, 7), 180, 40


def grow(rows, want, sky):
    """Wider by "want" columns: a part between two empty columns comes twice, the longest ones first"""
    clear = [c for c in range(len(rows[0])) if all(r[c] == sky for r in rows)]
    for long, p in sorted(((q - p, p) for p in clear for q in clear if 6 <= q - p <= want or q - p == want), reverse=True):
        new = [r[:p + long] + r[p:] for r in rows]
        new = new if long == want else grow(new, want - long, sky)
        if new:
            return new


def main():
    """-> four pages: the numbers of the characters of each line, the first ones again behind the last; and the characters from 72 on"""
    _, chars, cells = big.panorama()
    sky = 72 + chars.index(bytes(8))
    rows = grow([[72 + c for c in cells[r * 160:r * 160 + 160]] for r in ROWS], COLUMNS - 160, sky)
    assert all(len(r) == COLUMNS for r in rows) and max(map(max, rows)) < 256
    return b"".join(bytes(r + r[:SEEN]).ljust(256, b"\0") for r in rows), b"".join(chars[:256 - 72])
