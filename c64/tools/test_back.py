"""python3 tools/test_back.py [--ntsc]: RUN/STOP with RESTORE from the titles and the races of build/tarn-race.crt (ue2emu): back to its first screen each time, with 2D chosen? Pictures: build/back_*.png"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu

names = emu.labels("cart")
MENU = b"\xa9\0\x85" + bytes([names["turbo_in"]])
bad = 0
with emu.Ultimate(ntsc="--ntsc" in sys.argv, turbo=True, reu=True) as u:
    def do(*lines):
        for c in lines:
            u.cmd(c)

    def menu(what):
        global bad
        low = u.read(2, 16)
        of = lambda n: low[names[n] - 2]
        good = u.read(names["launcher"], 4) == MENU and u.read(0xd011)[0] & 0x7f == 0x3b and of("chosen") == 0 and of("turbo_in") == 3 and of("reu_in") == 1
        bad += not good
        print("ok   " if good else "WRONG", what, "d011 %02x" % u.read(0xd011)[0], low.hex(" "), flush=True)
        u.cmd("png " + os.path.join(emu.ROOT, "build", "back_%s.png" % what.replace(" ", "_")))

    u.run_crt("tarn-race")
    do("wait 6000")
    menu("start")
    back = "hold runstop", "wait 60", "restore 60", "wait 100", "restore 60", "wait 30", "restore 60", "wait 100", "release runstop", "wait 3500"
    for what, sticks, go in (("2D the question for a name", "", ()), ("2D title", "", ("joy 2 fire 100", "wait 3000")), ("2D race", "", ("joy 2 fire 100", "wait 7000")), ("turning title", "right", ("wait 4000", )), ("turning race", "right", ("wait 4000", "joy 2 fire 100", "wait 9000")),
                             ("plain 3D title", "right right", ("wait 4000", )), ("plain 3D race", "right right", ("wait 4000", "joy 2 fire 100", "wait 9000")),
                             ("3D title", "left", ()), ("3D race", "left", ("joy 2 fire 100", "wait 6000")), ("2D again", "", ())):
        for stick in sticks.split():
            do("joy 2 %s 100" % stick, "wait 300")
        do("joy 2 fire 100", "wait 6500", *go)
        u.cmd("png " + os.path.join(emu.ROOT, "build", "back_from_%s.png" % what.replace(" ", "_")))
        do(*back)
        menu("after " + what)
sys.exit(bad > 0)
