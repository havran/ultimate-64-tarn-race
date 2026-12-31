"""The numbers of the parts of the disk (disk.py), for the programs"""
import os

FIRST, P2D, P3D, SPIN, NAMES = 0, 1, 2, 3, 10       # the first screen; the programs; the parts of the race that turns: 3 to 9; names and records
LINK_ZP = 164                                       # the zero page of the loader: LOADER_ZP of ../spin
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "build", "disk")


def write():
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, "names.inc"), "w") as f:
        f.write("PART_FIRST = %d\nPART_2D = %d\nPART_3D = %d\nPART_SPIN = %d\nPART_NAMES = %d\nLINK_PART = %d\n" % (FIRST, P2D, P3D, SPIN, NAMES, LINK_ZP + 1))
