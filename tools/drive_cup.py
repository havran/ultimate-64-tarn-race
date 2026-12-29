"""python3 tools/drive_cup.py [--ntsc] [--drift] [--items] [--pictures folder]: a robot drives a whole cup, all four races (9 minutes): how do the points go, is it exciting?"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
import play

L = play.LABEL
folder = sys.argv[sys.argv.index("--pictures") + 1] if "--pictures" in sys.argv else None
harm = 0
with emu.Ultimate(ntsc="--ntsc" in sys.argv, turbo=True, reu=True) as u:
    get = lambda name: u.read(L[name])[0]

    def until(name, value):
        for _ in range(200):
            if get(name) == value:
                return
            u.cmd("wait 100")
        sys.exit("%s never got %d" % (name, value))

    u.run("race_emu")
    for c in "wait 5000", "joy 2 left 100", "wait 200", "joy 2 fire 100":
        u.cmd(c)
    for race in range(1, 5):
        until("cup", race)
        until("state", 1)
        robot = play.Robot(play.Way(race), "--drift" in sys.argv, "--items" in sys.argv)
        for step in range(8000):
            n = play.Look(u)
            if n("state") == 3:
                break
            robot.steer(u, n)
            u.cmd("wait 40")
        u.cmd("joy-release 2")
        rows, times = play.table(u)
        print("\n".join(r[:36] for r in rows[:8]))
        for c in "joy 2 fire 100", "wait 1000":
            u.cmd(c)
        print("\n".join(play.text(u, 0, 11)), flush=True)
        u.cmd("wait 200")
        if folder:
            u.cmd("png " + os.path.abspath(os.path.join(folder, "cup_%d.png" % race)))
        harm += play.letters(u)
        u.cmd("wait 1500")              # the cup itself stays for 2 s
        u.cmd("joy 2 fire 100")
    until("state", 0)
    print("wrong bytes in the characters: %d" % harm)
sys.exit(harm > 0)
