"""python3 tools/test_craft.py: the pictures of the hovercraft lie behind the lines of the ground: does the drawing ever write over them? (ue2emu)"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
import play

with open(os.path.join(emu.ROOT, "build", "craft.bin"), "rb") as f:
    want = f.read()
pages = [0x40 + c if c < 144 else 0xe0 + c - 144 for c in range(160)]
label = emu.labels("race_emu")
bad = 0
with emu.Ultimate(turbo=True, reu=True) as u:
    def compare(what):
        global bad
        wrong = {}
        for c, p in enumerate(pages):
            have = u.read(p * 256 + 224, 32)
            for y in range(32):
                if have[y] != want[c * 32 + y]:
                    wrong.setdefault(c, []).append((y, want[c * 32 + y], have[y]))
        bad += len(wrong) > 0
        print("ok   " if not wrong else "WRONG", what, sum(map(len, wrong.values())), "bytes in", len(wrong), "columns", list(wrong.items())[:4], flush=True)

    play.run(u)
    u.cmd("wait 1000")
    compare("menu")
    for two in 0, 1:
        if two:
            u.cmd("joy 2 up 100")
            u.cmd("wait 200")
        u.cmd("joy 2 fire 100")
        u.cmd("wait 4300")
        for k, (a, b) in enumerate((("up", "fire"), ("fire+left", "up"), ("right", "fire+right"), ("up", "left"))):
            u.cmd("joy-hold 2 " + a)
            u.cmd("joy-hold 1 " + b)
            for _ in range(5):          # flames as often as possible
                u.ask("PUT", "machine:writemem?address=%04x&data=5050" % label["rush"])
                u.cmd("wait 1200")
            compare("%d players, %d s" % (two + 1, 6 * k + 6))
        u.cmd("joy-release 1")
        u.cmd("joy-release 2")
        for c in "hold runstop", "wait 60", "restore 60", "wait 100", "release runstop", "wait 300":
            u.cmd(c)
sys.exit(bad > 0)
