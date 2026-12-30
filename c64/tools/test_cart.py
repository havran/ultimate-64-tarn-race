"""python3 tools/test_cart.py [--ntsc]: build/tarn-race.crt (cart.py) in ue2emu with and without turbo and REU, and by hand: does the right race start? Pictures: build/cart_*.png"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu

ntsc = "--ntsc" in sys.argv
names = emu.labels("cart")
with open(os.path.join(emu.ROOT, "build", "race.prg"), "rb") as f:
    flat = f.read()
turning = emu.labels("spin")["start"]
with open(os.path.join(emu.ROOT, "build", "spin", "memory_1.bin"), "rb") as f:
    spin = f.read()[2:][turning:turning + 64]
#        name      turbo  REU    joystick     what must run
CASES = (("plain", False, False, "fire",             "2D"),
         ("both",  True,  True,  "fire",             "2D"),         # always 2D first
         ("turn",  False, False, "right fire",       "turning"),
         ("tturn", True,  True,  "down fire",        "turning"),
         ("ring",  False, False, "right right fire", "plain 3D"),
         ("tring", True,  True,  "left left fire",   "plain 3D"),
         ("hand",  True,  True,  "right right right fire", "3D"),
         ("left",  True,  True,  "left fire",        "3D"),         # round and round
         ("round", False, True,  "up down fire",     "2D"),
         ("wish",  False, True,  "left fire",        "none"),
         ("reu",   True,  False, "left fire",        "none"),
         ("still", True,  True,  "",                 "none"))       # nothing starts by itself
with open(os.path.join(emu.ROOT, "build", "ring", "memory_1.bin"), "rb") as f:
    f.seek(2 + emu.labels("ring")["restart"])
    RING_START = f.read(32)
MENU = b"\xa9\0\x85" + bytes([names["turbo_in"]])
wrong = 0
for name, turbo, reu, sticks, want in CASES:
    with emu.Ultimate(ntsc=ntsc, turbo=turbo, reu=reu) as u:
        shot = lambda what: u.cmd("png " + os.path.join(emu.ROOT, "build", "cart_%s_%s.png" % (name, what)))
        u.run_crt("tarn-race")
        u.cmd("wait 1500")
        while u.read(names["launcher"], 4) != MENU or not 0 < u.read(names["seconds"])[0] < 9:
            u.cmd("wait 200")
        u.cmd("wait 3000")          # the turbo comes after a while
        shot("menu")
        for stick in sticks.split():
            u.cmd("joy 2 %s 100" % stick)
            u.cmd("wait 400")
        u.cmd("wait 1000")
        shot("then")
        u.cmd("wait 9000")
        shot("game")
        here = u.read(0x080d, 0x300)
        if u.read(names["launcher"], 4) != MENU and u.read(emu.labels("ring")["restart"], 32) == RING_START:       # its title: a race, so that we see it runs
            for _ in range(2):
                u.cmd("joy 2 fire 100")
                u.cmd("wait 5000")
            shot("race")
        lie = "plain 3D" if u.read(emu.labels("ring")["restart"], 32) == RING_START else "2D" if sum(a == b for a, b in zip(here, flat[2 + 0xc:])) > 700 else "turning" if u.read(turning, 64) == spin else "none" if u.read(names["launcher"], 4) == MENU else "3D"
        wrong += lie != want
        print("%-4s %-6s turbo %d REU %d stick %-16s -> %s%s" % ("NTSC" if ntsc else "PAL", name, turbo, reu, sticks or "-", lie, "" if lie == want else "  WRONG, not " + want), flush=True)
sys.exit(wrong)
