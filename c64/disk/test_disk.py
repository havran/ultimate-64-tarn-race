"""python3 disk/test_disk.py [--ntsc]: build/tarn-race.d64 in ue2emu, 9 minutes: the first screen, all three races, RUN/STOP with RESTORE, a race with its table, names and records on the disk. First a C64 without turbo, REU and
Command Interface, then with a write protected disk, then with all of them. It also keeps the disk out of the drive for some seconds. Pictures: build/disk/test_*.png"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(os.path.dirname(HERE), "spin"), HERE]
from names import *
from start import Machine

BACK = "hold runstop", "wait 60", "restore 60", "wait 100", "restore 60", "wait 30", "restore 60", "wait 100", "release runstop"
PROGRAMS = {"race_d": 0, "spin_disk": 1}


class Disk(Machine, Game):
    def __init__(self, **more):
        emu.Ultimate.__init__(self, ntsc=ntsc, **more)
        self.insert()

    def close(self):
        emu.Ultimate.close(self)

    def until(self, ready, what=None, seconds=60, step=200):    # Machine wants a text, Game only the time
        if isinstance(what, str):
            return Machine.until(self, ready, what, seconds, step)
        return Game.until(self, ready, what or 60000)

    def choose(self, program):
        """From the first screen"""
        for _ in range(PROGRAMS[program]):
            self.do("joy 2 right 100", "wait 300")
        self.names = emu.labels(program)
        self.do("joy 2 fire 100", "wait 1500")
        self.shot("loading_" + program)

    def race(self, track, shot=None):
        """The last line comes when all is written: only then fire counts"""
        rows = Game.race(self, track, shot)
        check("FIRE in the last line", Game.until(self, lambda: self.read(0xdbce)[0] & 15 == 7, 6000))
        self.do("wait 1200")                # one still steers when the table comes
        return rows

    def back(self, what):
        self.do(*BACK)
        check("RUN/STOP and RESTORE: " + what, Game.until(self, self.first_screen, 12000))
        self.do("wait 500")

    def shot(self, name):
        self.cmd("png " + os.path.join(emu.ROOT, "build", "disk", "test_%s%s.png" % (name, "_ntsc" * ntsc)))


with Disk(turbo=False, commands=False, reu=False) as u:
    print("the first screen after %.1f s" % (u.boot_disk() / 1000))
    u.shot("first")
    u.choose("spin_disk")
    u.do("wait 6500")
    u.shot("loading_title")
    check("2D TURN: it asks for a name", u.until(u.asks))
    check("they are kept", "ON THIS DISK" in u.rows()[11], u.rows()[11])
    u.shot("ask")
    u.type("bob")
    u.do("key return 60", "wait 4000")      # it writes
    line = u.title("no record yet")
    check("BOB plays", line[2] == "BOB" and "-:--.--" in line[0] and line[1] == "", line)
    u.do("joy 2 right 100", "wait 400", "joy 2 fire 100")
    rows, best_t = u.race(2, "table_t")
    check("BOB in the table", ours(rows, "BOB"))
    check("the record", rows[22].startswith(" LAP RECORD %s - NEW! BOB     " % show(best_t)), rows[22])
    u.do("joy 2 fire 100")
    rows, second = u.race(2)
    best_t = min(best_t, second, key=lambda t: t[::-1])
    u.do("joy 2 down 100")
    line = u.title("behind the race, the menu was still there")
    u.shot("title_t")
    check("time and name", line[0].rstrip().endswith("BEST " + show(best_t)) and line[1:] == ("BOB", "BOB"), line)
    u.back("from the title of 2D TURN")
    u.choose("race_d")
    line = u.title("2D, no question")
    check("the name comes from the disk", line[2] == "BOB" and line[1] == "" and "-:--.--" in line[0], line)
    u.do("joy 2 fire 100")
    rows, best = u.race(1, "table")
    check("BOB in the table", ours(rows, "BOB"))
    u.do("wait 3000", "joy 2 down 100")
    line = u.title("behind the race")
    check("time and name", line[0].rstrip().endswith("BEST " + show(best)) and line[1:] == ("BOB", "BOB"), line)
    u.do("joy 2 fire 100", "wait 6000")
    u.shot("race")
    u.back("from the race in 2D")
    # as if one switched it off: only the disk remembers
    u.again("PUT", "machine:reset")
    u.do("wait 4000")
    u.boot_disk()
    u.choose("spin_disk")
    line = u.title("after a reset")
    u.do("joy 2 right 100", "wait 600")
    line = u.title("track 2")
    check("name and record of 2D TURN", line[0].rstrip().endswith("BEST " + show(best_t)) and line[1:] == ("BOB", "BOB"), line)
    u.do("joy 2 fire 100", "wait 1200")
    u.again("PUT", "drives/a:remove")       # no disk while it loads the track
    u.do("wait 6000")
    u.shot("no_disk")
    check("it waits for the disk", u.get("state") != [1])
    u.insert()
    check("the race goes on when it is back", u.until(lambda: u.get("state") in ([1], [2])))
    u.do("wait 5000")
    u.shot("race_t")
    u.back("from the race in 2D TURN")

with Disk(turbo=False, commands=False, reu=False) as u:
    u.insert(mode="readonly")
    u.boot_disk()
    u.choose("race_d")
    check("write protected: it asks", u.until(u.asks))
    u.type("ann")
    u.do("key return 60")
    line = u.title("nothing is written, but it goes on")
    check("ANN plays", line[2] == "ANN", line)

with Disk(turbo=True, commands=True, reu=True) as u:
    u.boot_disk()
    check("turbo and REU found", u.until(lambda: u.read(u.of["turbo_in"])[0] == 3 and u.read(u.of["reu_in"])[0] == 1, 12000))
    u.do("joy 2 left 100", "wait 300", "joy 2 fire 100", "wait 24000")
    u.shot("ask_3d")
    u.type("eve")
    u.do("key return 60", "wait 1500")
    u.shot("title_3d")
    u.do("joy 2 fire 100", "wait 7000")
    u.shot("race_3d")
    u.back("from the race in 3D")
    u.shot("back_3d")
    u.choose("race_d")
    line = u.title("2D, no question")
    check("the name comes from the flash memory of the Ultimate", line[2] == "EVE", line)
print("%d wrong" % len(wrong))
sys.exit(len(wrong) > 0)
