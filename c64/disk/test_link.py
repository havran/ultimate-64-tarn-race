"""python3 disk/test_link.py [--ntsc] [N]: the first screen, 2D, the names from the disk, back by the way of RUN/STOP and RESTORE, N times (40) in one VICE with a 1541: does the drive answer each time?"""
import shutil
import struct
import sys
import tempfile

from start import IMAGE, labels
import emu
from vice import ids_of

times = next((int(a) for a in sys.argv[1:] if a.isdigit()), 40)
first, race, people = labels("disk", "first.lbl"), labels("race_d.lbl"), labels("people_race_disk.lbl")


def go_to(v, address):
    v.send(0x32, struct.pack("<BHBBH", 0, 1, 3, pc, address))
    v.answer(0x31)


with tempfile.TemporaryDirectory() as folder, emu.Vice(shutil.copy(IMAGE, folder), "--ntsc" in sys.argv, cycles=2 * 10 ** 9) as v:
    pc = ids_of(v)["PC"]
    v.socket.settimeout(60)
    for i in range(times):
        try:
            v.run_to(first["wait_line"])
            go_to(v, first["start_it"])
            v.write(first["chosen"], [0])
            v.run_to(race["start"])
            v.run_to(people["sector_done"])
            v.run_to(people["ask"])
        except TimeoutError:
            sys.exit("WRONG: it stands still, loading number %d" % (i + 1))
        go_to(v, race["to_first"])
print("ok, %d times" % times)
