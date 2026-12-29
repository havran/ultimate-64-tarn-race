"""python3 tools/test_results.py [--track 1] [--players 2] [--ntsc] [--place 1] folder: the table after a race, in ue2emu, with pictures. The race is shortened: it writes into the memory
of the game that everybody drives the last lap, so all come over the line soon after the start. Then: does the race go on, the next track, again, the menu."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
import play


def option(name, other):
    if name not in sys.argv:
        return other
    k = sys.argv.index(name)
    value = int(sys.argv[k + 1])
    del sys.argv[k:k + 2]
    return value


label, players, wanted = play.LABEL, option("--players", 1), option("--place", 0)
ntsc = "--ntsc" in sys.argv
folder = os.path.abspath([a for a in sys.argv[1:] if a != "--ntsc"][0])
os.makedirs(folder, exist_ok=True)
bad = 0
with emu.Ultimate(ntsc=ntsc, turbo=True, reu=True) as u:
    write = lambda name, data, more=0: u.ask("PUT", "machine:writemem?address=%04x&data=%s" % (label[name] + more, bytes(data).hex()))
    get = lambda name, n=1, more=0: list(u.read(label[name] + more, n))
    shot = lambda name: u.cmd("png " + os.path.join(folder, name + ".png"))
    other = label["other"] - label["speed"]

    def check(what, good, *more):
        global bad
        bad += not good
        print("ok   " if good else "WRONG", what, *more, flush=True)

    def last_lap():
        """the start is over: now the last lap"""
        while get("state")[0] != 2:
            u.cmd("wait 100")
        u.again("PUT", "machine:pause")
        while get("flip")[0]:           # just now they have changed places
            u.again("PUT", "machine:resume")
            u.again("PUT", "machine:pause")
        write("round", [3] * 8)
        for more in (0, other)[:players]:
            write("lap", [3], more)
        u.again("PUT", "machine:resume")
        if wanted == 1:                 # all others wait
            write("spun", [0] + [255] * 7)

    play.start(u, players)
    last_lap()
    for k in range(400):
        u.cmd("wait 100")
        if get("begin")[0] == 2:
            break
    check("the table is there", get("begin")[0] == 2, k)
    u.cmd("wait 100")
    shot("first")
    table, times = play.table(u)
    u.again("PUT", "machine:pause")
    line = 112 * get("shown")[0]
    top = [u.read((0x40 + c + (0x10 if c >= 0x90 else 0)) * 256 + line, 3) for c in range(0, 160, 5)]
    u.again("PUT", "machine:resume")
    u.cmd("wait 300")                # or the picture is broken
    check("two black lines below the table", all(t[:2] == b"\0\0" for t in top) and any(t[2] for t in top))
    shot("all")
    check("all came", get("home_n")[0] == 8, get("done", 8))
    print("\n".join("|%s|" % r for r in table))
    check("one after the other", times == sorted(times))
    check("the places", [r[2] for r in table[:8]] == list("12345678"), sorted(get("done", 8)) == list(range(1, 9)))
    check("how much later", all(abs(play.seconds(r[29:36]) - (t - times[0])) < .001 and r[28] == "+" for r, t in zip(table[1:8], times[1:])))
    us = [k for k, r in enumerate(table[:8]) if r[7:10] == "YOU" or r[7:13] == "PLAYER"]
    check("we are in it", len(us) == players, us)
    a, b = us if players == 2 else (us[0], us[0] - 1 if us[0] else 1)
    check("how far from the other one", abs(play.seconds(table[8][15:22]) - abs(times[a] - times[b])) < .001 and table[8][32:40] == table[b][7:15])
    before = get("pos_x", 6)
    u.cmd("wait 2000")
    check("it drives on", get("pos_x", 6) != before)
    late = get("slips")[0]
    u.cmd("wait 8000")
    print("late lines %d in 8 s, %d pictures a second" % ((get("slips")[0] - late) % 256, get("rate")[0]))
    shot("later")
    track = get("track")[0]
    u.cmd("joy 2 right 100")
    u.cmd("wait 700")
    check("right: the next track", get("track")[0] == (track + 1) % 4 and get("state")[0] == 1 and get("split")[0] == players - 1 and get("home_n")[0] == 0)
    u.cmd("wait 700")
    shot("next")
    last_lap()
    for _ in range(100):
        if get("begin")[0] == 2:
            break
        u.cmd("wait 200")
    u.cmd("wait 2000")
    shot("second")
    u.cmd("joy 2 fire 100")
    u.cmd("wait 700")
    check("fire: again", get("track")[0] == (track + 1) % 4 and get("state")[0] == 1 and get("split")[0] == players - 1)
    shot("again")
    last_lap()
    for _ in range(100):
        if get("begin")[0] == 2:
            break
        u.cmd("wait 200")
    u.cmd("wait 2000")
    u.cmd("joy 2 down 100")
    u.cmd("wait 700")
    check("down: the menu", get("state")[0] == 0)
    shot("menu")
    check("the characters", play.letters(u) == 0)
sys.exit(bad > 0)
