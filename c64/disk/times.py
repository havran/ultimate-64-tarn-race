"""python3 disk/times.py [--ntsc]: how long everything on the disk takes to load, in VICE with a 1541, seconds. Measured with the clock (TOD) of CIA 1; VICE runs it at 5/6 with the default options, so the numbers are multiplied"""
import shutil
import struct
import sys
import tempfile

from start import IMAGE, labels
import emu
from vice import ids_of

ntsc = "--ntsc" in sys.argv
first, boot, race, turn = labels("disk", "first.lbl"), labels("disk", "boot.lbl"), labels("race_d.lbl"), labels("spin_disk.lbl")


def go_to(v, address):
    v.send(0x32, struct.pack("<BHBBH", 0, 1, 3, ids_of(v)["PC"], address))
    v.answer(0x31)


def write(v, address, value):           # with side effects, as the CPU does
    v.send(0x02, struct.pack("<BHHBHB", 1, address, address, 0, 0, value))
    v.answer(0x02)


def zero(v):
    for register in 15, 11, 10, 9, 8:
        write(v, 0xdc00 + register, 0)


def until(v, address, what):
    v.run_to(address)
    digits = []
    for register in 11, 10, 9, 8:       # reading the hour stops it, the tenth lets it go on
        v.send(0x01, struct.pack("<BHHBH", 1, 0xdc00 + register, 0xdc00 + register, 0, 0))
        d = v.answer(0x01)[1][2]
        digits.append((d >> 4) * 10 + (d & 15))
    print("%-24s %5.1f s" % (what, (digits[1] * 60 + digits[2] + digits[3] / 10) * 6 / 5), flush=True)


def choose(v, box):
    v.run_to(first["wait_line"])
    go_to(v, first["start_it"])
    v.write(first["chosen"], [box])
    zero(v)


with tempfile.TemporaryDirectory() as folder:
    image = shutil.copy(IMAGE, folder)
    with emu.Vice(image, ntsc, cycles=10 ** 9) as v:
        v.run_to(boot["start"])
        zero(v)
        until(v, first["launcher"], "RUN to the first screen")
        choose(v, 0)
        until(v, race["start"], "2D")
    with emu.Vice(image, ntsc, cycles=10 ** 9) as v:
        choose(v, 1)
        until(v, turn["PEOPLE_AT"], "2D TURN until its title")
        for track in 3, 1:
            v.write(turn["track"], [track])
            go_to(v, turn["again"])
            zero(v)
            until(v, turn["begin_race"], "track %d of 2D TURN" % (track + 1))
        go_to(v, turn["stop_key"] + 18)     # behind the question for RUN/STOP
        zero(v)
        until(v, first["launcher"], "back to the first screen")
