"""The mountains of the 3D race (panorama in ../../tools/gen.py: 160 characters around, 8 lines), here 180 characters around, 2 degrees each, and lines 3 to 6 of it; the big number stands above them"""
import struct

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
    """-> a bank of the cartridge: from $8000 on the program that puts the mountains into a screen (x: 0 $c000, 1 $cc00; a = the first column), at $9000 four pages: the numbers of the characters of each line,
    the first ones again behind the last; and the characters from 72 on"""
    _, chars, cells = big.panorama()
    sky = 72 + chars.index(bytes(8))
    rows = grow([[72 + c for c in cells[r * 160:r * 160 + 160]] for r in ROWS], COLUMNS - 160, sky)
    assert all(len(r) == COLUMNS for r in rows) and max(map(max, rows)) < 256
    code = bytearray([0xa8, 0xe0, 0, 0xd0, 3, 0x4c, 0, 0])      # tay, cpx #0, bne, jmp the one for x = 0
    for screen in 0xcc00, 0xc000:
        if screen == 0xc000:
            code[6:8] = struct.pack("<H", 0x8000 + len(code))
        code += b"\x98\xaa"                                     # tya, tax
        for i, row in enumerate(ROWS):
            for c in range(39):                                 # lda PANORAMA + ...,x, sta screen
                code += struct.pack("<BHBH", 0xbd, 0x9000 + 256 * i + c, 0x8d, screen + 40 * row + c)
        code += b"\x60"
    assert len(code) <= 0x1000
    return (bytes(code).ljust(0x1000, b"\0") + b"".join(bytes(r + r[:SEEN]).ljust(256, b"\0") for r in rows)).ljust(0x2000, b"\0"), b"".join(chars[:256 - 72])
