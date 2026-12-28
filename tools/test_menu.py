"""python3 tools/test_menu.py [--ntsc] folder: the menu, and RUN/STOP with RESTORE from everywhere (ue2emu), with pictures."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu

label = emu.labels("race_emu")
folder = os.path.abspath([a for a in sys.argv[1:] if a != "--ntsc"][0])
bad = 0
with emu.Ultimate(ntsc="--ntsc" in sys.argv, turbo=True, reu=True) as u:
    get = lambda name: u.read(label[name])[0]

    def check(what, state, split, menu):
        global bad
        now = get("state"), get("split"), int(get("menu") > 0)
        bad += now != (state, split, menu)
        print("ok   " if now == (state, split, menu) else "WRONG", what, now, flush=True)

    def do(*lines):
        for c in lines:
            u.cmd(c)

    shot = lambda name: u.cmd("png " + os.path.join(folder, name + ".png"))
    reset = "hold runstop", "wait 60", "restore 60", "wait 100", "release runstop", "wait 300"
    u.run("race_emu")
    do("wait 7000")
    check("menu", 0, 0, 0)
    shot("one")
    do("joy 2 up 300", "wait 200")
    check("up only chooses", 0, 0, 1)
    shot("two")
    do("joy 2 up 100", "wait 100")
    check("up again", 0, 0, 0)
    do("joy 2 down 100", "wait 100")
    check("down too", 0, 0, 1)
    do("monitor pot 2 00 ff", "wait 100", "monitor pot 2 off", "wait 100")
    check("the second button does nothing", 0, 0, 1)
    do("joy 2 fire 100", "wait 500")
    check("fire: two players", 1, 1, 1)
    do(*reset)
    check("stop + restore in the countdown", 0, 0, 1)
    shot("back")
    do("joy 2 fire 100", "wait 6000")
    check("race of two", 2, 1, 1)
    do("restore 60", "wait 200")
    check("restore alone", 2, 1, 1)
    do("hold runstop", "wait 200", "release runstop", "wait 200")
    check("stop alone", 2, 1, 1)
    do(*reset)
    check("stop + restore in the race", 0, 0, 1)
    do("joy 2 up 100", "wait 100", "joy 2 fire 100", "wait 6000")
    check("race of one", 2, 0, 0)
    shot("race")
    do(*reset)
    check("stop + restore", 0, 0, 0)
    do("joy 2 fire 100", "wait 6000")
    check("and again", 2, 0, 0)
    print("late lines", get("slips"), "pictures a second", get("rate"))
sys.exit(bad > 0)
