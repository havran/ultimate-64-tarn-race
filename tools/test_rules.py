"""python3 tools/test_rules.py [--track 1] [--ntsc]: small rules of the race that a normal race does not show, in ue2emu. It writes into the memory of the game.
Most of them were wrong once: a lap without the whole way, the table that went away because one still steered, boost against the second player."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
import play

L, ntsc, bad = play.LABEL, "--ntsc" in sys.argv, 0
other = L["other"] - L["speed"]


def check(what, good, *more):
    global bad
    bad += not good
    print("ok   " if good else "WRONG", what, *more, flush=True)


with emu.Ultimate(ntsc=ntsc, turbo=True, reu=True) as u:
    get = lambda name, n=1, more=0: list(u.read(L[name] + more, n))
    write = lambda name, data, more=0: u.ask("PUT", "machine:writemem?address=%04x&data=%s" % (L[name] + more, bytes(data).hex()))

    class Still:
        """The machine stands still, and 0 is the first player"""
        def __enter__(self):
            u.again("PUT", "machine:pause")
            while get("flip")[0]:
                u.again("PUT", "machine:resume")
                u.again("PUT", "machine:pause")

        def __exit__(self, *_):
            u.again("PUT", "machine:resume")

    def until(name, value, longest=200):
        for _ in range(longest):
            if get(name)[0] == value:
                return True
            u.cmd("wait 50")
        return False

    def finish(players=1):
        """the last lap ends at once"""
        until("state", 2)
        with Still():
            write("round", [3] * 8)
            for k, more in enumerate((0, other)[:players]):
                write("lap", [3], more)
                write("pos_x", [0, 0, get("fin_x2")[0] - 34 + 6 * k, 0, 0, get("fin_y")[0] + 6], 6 * k)
                for name in "yaw", "course", "look":
                    write(name, [0, 0], more)
        until("begin", 2)

    # ---- the start: fire just before GO, all the time, not at all
    play.start(u)
    for what, at, good in ("fire all the time", 170, False), ("fire just before GO", 12, True), ("no fire", None, False):
        until("state", 1)
        if at:
            while get("timer")[0] > at:
                pass
            u.cmd("joy-hold 2 fire")
        until("state", 2)
        boost = get("boost")[0]
        u.cmd("joy-release 2")
        check("start, %s: boost %d" % (what, boost), (boost > 0) == good)
        if what != "no fire":
            finish()
            u.cmd("wait 2000")
            u.cmd("joy 2 fire 100")
            u.cmd("wait 100")

    # ---- over the line without the way
    until("state", 2)
    u.cmd("wait 3000")
    lap = get("lap")[0]
    with Still():
        write("nxt", [play.POINTS // 2 + 3])
        x, y = get("fin_x2")[0] - 24, get("fin_y")[0] - 6
        write("pos_x", [0, 0, x, 0, 0, y])
    u.cmd("wait 700")
    check("half of the way is no lap", lap == 1 and get("lap")[0] == 1, get("lap"))

    u.cmd("wait 5500")
    x, y = get("pos_x", 3)[2], get("pos_y", 3)[2]
    near = min(max(abs(x - a), abs(y - b)) for a, b in zip(get("way_x", play.POINTS)[play.POINTS // 2:], get("way_y", play.POINTS)[play.POINTS // 2:]))
    check("lost: put back to where the way goes on", near < 24 and get("nxt")[0] > play.POINTS // 2, "nxt", get("nxt"), "distance", near)

    # ---- close behind somebody
    with Still():
        write("draft", [0])
    until("boost", 0)
    seen = 0
    for _ in range(60):
        with Still():
            place = get("pos_x", 6, 6)                              # rival 1, and we 36 texels behind it, looking at it
            yaw = get("r_yaw_l", 1, 1) + get("r_yaw_h", 1, 1)
            w = (yaw[0] + 256 * yaw[1]) / 32768 * math.pi
            px, py = (int.from_bytes(bytes(place[k:k + 3]), "little") for k in (0, 3))
            px, py = px - int(36 * 16384 * math.sin(w)), py + int(36 * 16384 * math.cos(w))
            write("pos_x", list(px.to_bytes(3, "little")) + list(py.to_bytes(3, "little")))
            write("yaw", yaw)
            write("course", yaw)
            draft, boost = get("draft")[0], get("boost")[0]
        seen = max(seen, draft)
        if boost > 20:
            break
        u.cmd("wait 40")
    check("slipstream", boost > 20, "draft up to", seen)

    # ---- the table stays while one still steers
    with Still():
        write("speeds", [150, 174, 170, 170, 166, 164, 160, 158])
        write("slots", [0, 0, 0, 255, 255, 254, 253, 252])
    track = get("track")[0]
    u.cmd("joy-hold 2 right")
    finish()
    u.cmd("wait 2500")
    check("right held over the line: the table stays", get("begin")[0] == 2 and get("track")[0] == track)
    u.cmd("joy-release 2")
    u.cmd("wait 100")
    place = get("done")[0]
    u.cmd("joy 2 fire 100")
    u.cmd("wait 100")
    more = -3 if place > 5 else 0      # never faster than at the start
    check("the speeds go round, all %+d after place %d" % (more, place), get("speeds", 8) == [v + more for v in (150, 170, 170, 166, 164, 160, 158, 174)]
          and get("slots", 8) == [0, 0, 255, 255, 254, 253, 252, 0], get("speeds", 8), get("slots", 8))
    until("state", 2)
    with Still():
        write("round", [2] * 8)
        write("lap", [2])
    u.cmd("wait 1900")
    row = play.text(u, 10, 1)[0]
    check("the last lap", "LAST LAP!" in row, row.strip())
    finish()
    u.cmd("wait 2000")
    u.cmd("joy 2 down 100")
    check("the menu", until("state", 0))

    # ---- two players
    u.cmd("wait 1000")
    u.cmd("joy 2 up 100")
    u.cmd("wait 200")
    u.cmd("joy 2 fire 100")
    until("split", 1)
    finish(2)
    u.cmd("wait 2000")
    u.cmd("joy 2 fire 100")
    check("two players again", until("split", 1))
    until("state", 2)
    page = lambda c: 0x40 + c if c < 144 else 0xe0 + c - 144
    dark = [b for c in range(0, 160, 9) for line in (54, 166) for b in u.read(page(c) * 256 + line, 2)]
    check("the gap between the views is black", not any(dark))
    for k in 0, 1:                      # one with a boost rams the other one
        u.cmd("wait 1000")
        with Still():
            place = get("pos_x", 6)
            place[2] = (place[2] + 1) & 255
            write("pos_x", place, 6)
            for i in 0, 1:
                write("boost", [60 * (i == k)], other * i)
                write("rush", [60 * (i == k)], i)
                write("r_speed_h", [150], i)
                write("spun", [0], i)
                write("above", [0], i)
        u.cmd("wait 60")
        with Still():
            speeds = get("r_speed_h", 2)
        check("player %d has the boost, %d rams %d" % (k + 1, k + 1, 2 - k), speeds[k] > 130 and 40 < speeds[1 - k] < 100, speeds)
    check("the characters", play.letters(u) == 0)
sys.exit(bad > 0)
