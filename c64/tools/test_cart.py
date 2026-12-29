"""python3 tools/test_cart.py [--ntsc]: build/tarn-race.crt (cart.py) in ue2emu with and without turbo and REU, and by hand: does the right race start? Pictures: build/cart_*.png"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu

ntsc = "--ntsc" in sys.argv
names = emu.labels("cart")
with open(os.path.join(emu.ROOT, "build", "race.prg"), "rb") as f:
    flat = f.read()
#        name      turbo  REU    joystick     what must run
CASES = (("plain", False, False, "fire",       "2D"),
         ("reu",   False, True,  "fire",       "2D"),
         ("turbo", True,  False, "fire",       "2D"),
         ("both",  True,  True,  "fire",       "2D"),         # always 2D first
         ("hand",  True,  True,  "left fire",  "3D"),
         ("wish",  False, True,  "left fire",  "none"),
         ("still", True,  True,  "",           "none"),       # nothing starts by itself
         ("alone", False, False, "",           "none"))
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
        lie = "2D" if sum(a == b for a, b in zip(here, flat[2 + 0xc:])) > 700 else "none" if u.read(names["launcher"], 4) == MENU else "3D"
        wrong += lie != want
        print("%-4s %-6s turbo %d REU %d stick %-10s -> %s%s" % ("NTSC" if ntsc else "PAL", name, turbo, reu, sticks or "-", lie, "" if lie == want else "  WRONG, not " + want), flush=True)
sys.exit(wrong)
