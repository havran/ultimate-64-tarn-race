"""python3 tools/test_drift.py [--ntsc]: fire alone hops once and soon, never later by itself; a drift ends with fire, and also with the stick in the middle (1 minute, ue2emu)."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
import play

L, bad = play.LABEL, 0
with emu.Ultimate(ntsc="--ntsc" in sys.argv, turbo=True, reu=True) as u:
    get = lambda name, n=1: list(u.read(L[name], n))
    write = lambda name, data: u.ask("PUT", "machine:writemem?address=%04x&data=%s" % (L[name], bytes(data).hex()))

    def check(what, good, *more):
        global bad
        bad += not good
        print("ok   " if good else "WRONG", what, *more, flush=True)

    def stick(what):
        """fire is not let go for a moment when only the direction changes"""
        u.cmd("joy-hold 2 " + what if what else "joy-release 2")
        if not what:
            u.cmd("wait 100")

    def hops(ms):
        """how often it leaves the ground in this time"""
        n, was = 0, False
        for _ in range(ms // 60):
            up = any(get("lift", 2))
            n, was = n + (up and not was), up
            write("late", [0])          # nobody puts us back on the road
            u.cmd("wait 60")
        return n

    def road():
        """on the road at the start again, fast, looking along it, all others far away and no items"""
        u.again("PUT", "machine:pause")
        for name, data in (("pos_x", [0, 0, get("fin_x2")[0] - 24, 0, 0, get("fin_y")[0] - 6]), ("yaw", [0, 0]), ("course", [0, 0]), ("look", [0, 0]), ("turn", [0, 0]), ("speed", [0, 150]),
                           ("boost", [0]), ("item", [0]), ("lift", [0, 0]), ("lift_v", [0, 0]), ("spun", [0]), ("nxt", [0])):
            write(name, data)
        u.again("PUT", "machine:resume")

    play.start(u)
    while get("state")[0] != 2:
        u.cmd("wait 50")
    u.cmd("wait 500")
    for k in range(3):
        road()
        stick("fire")
        n = hops(420)
        stick("")
        check("fire alone: one hop", n == 1, n)
    road()
    stick("down")                       # it stands: no ramp
    n = hops(9000)
    check("fire and sides not pressed for 9 s: no hop", n == 0, n)
    stick("")
    for side, sign in ("right", 1), ("left", 255):
        road()
        stick("fire+" + side)
        u.cmd("wait 1300")
        check("%s and fire: a drift" % side, get("drift")[0] == sign, "charge", get("charge")[0], "joy", get("joy")[0])
        stick("fire")
        u.cmd("wait 40")
        joy, now = get("joy")[0], get("drift")[0]
        stick("fire+" + side)
        u.cmd("wait 100")
        check("the stick in the middle for a moment: it goes on", joy == 16 and now == sign and get("drift")[0] == sign, joy)
        stick("fire")
        u.cmd("wait 240")
        check("the stick in the middle, fire still held: it ends with a boost", get("drift")[0] == 0 and get("boost")[0] > 0, "boost", get("boost")[0])
        check("and no hop", hops(600) == 0)
        stick("")
        road()
        stick("fire+" + side)
        u.cmd("wait 1300")
        stick(side)
        u.cmd("wait 60")
        check("fire let go, the stick still held: it ends", get("drift")[0] == 0 and get("boost")[0] > 0, "boost", get("boost")[0])
        stick("")
sys.exit(bad > 0)
