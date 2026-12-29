"""python3 tools/test_cup.py [--players 2] [--ntsc] [--place 1] folder: the cup over all tracks, in ue2emu, with pictures. The races are shortened: it writes
into the memory of the game that everybody drives the last lap. It counts the points itself. --place 1: before the last race we get so many points
that we win."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
import gen
import play
import tracks


def option(name, other):
    if name not in sys.argv:
        return other
    k = sys.argv.index(name)
    value = int(sys.argv[k + 1])
    del sys.argv[k:k + 2]
    return value


L, players, wanted = play.LABEL, option("--players", 1), option("--place", 0)
ntsc = "--ntsc" in sys.argv
folder = os.path.abspath([a for a in sys.argv[1:] if a != "--ntsc"][0])
os.makedirs(folder, exist_ok=True)
GETS = 10, 8, 6, 5, 4, 3, 2, 1
NAMES = ["YOU", "CINDER", "BRINE", "THISTLE", "SULPHUR", "BASALT", "CORAL", "GLACIER"]
if players == 2:
    NAMES[:3] = "PLAYER 1", "PLAYER 2", "CINDER"
other, bad = L["other"] - L["speed"], 0


def check(what, good, *more):
    global bad
    bad += not good
    print("ok   " if good else "WRONG", what, *more, flush=True)


with emu.Ultimate(ntsc=ntsc, turbo=True, reu=True) as u:
    get = lambda name, n=1, more=0: list(u.read(L[name] + more, n))
    write = lambda name, data, more=0: u.ask("PUT", "machine:writemem?address=%04x&data=%s" % (L[name] + more, bytes(data).hex()))

    def shot(name):
        u.cmd("wait 150")               # reading over REST just before can spoil a picture
        u.cmd("png " + os.path.join(folder, name + ".png"))

    def do(*lines):
        for c in lines:
            u.cmd(c)

    def until(name, value, longest=400):
        for _ in range(longest):
            if get(name)[0] == value:
                return True
            u.cmd("wait 50")
        return False

    def last_lap():
        """the start is over: now the last lap"""
        until("state", 2)
        u.again("PUT", "machine:pause")
        while get("flip")[0]:           # just now they have changed places
            u.again("PUT", "machine:resume")
            u.again("PUT", "machine:pause")
        write("round", [3] * 8)
        for more in (0, other)[:players]:
            write("lap", [3], more)
        u.again("PUT", "machine:resume")

    def lap_row():
        return play.text(u, 8, 1)[0]

    # ---- the title
    u.run("race_emu")
    do("wait 5000")
    if players == 2:
        do("joy 2 up 100", "wait 200")
    do("joy 2 left 100", "wait 200")
    check("left of track 1: the cup", get("cup") == [1] and get("track") == [0], lap_row())
    check("its text", lap_row().rstrip() == " CUP  ALL 4 TRACKS 18.2 KM BEST --", lap_row())
    shot("title")
    seen = set()
    for _ in range(60):
        seen.add(get("track")[0])
        u.cmd("wait 400")
    check("the dots visit all tracks", seen == {0, 1, 2, 3}, seen)
    shot("title_2")
    do("joy 2 left 100", "wait 200")
    check("left of the cup: track 4", get("cup") == [0] and get("track") == [3], lap_row())
    do("joy 2 right 100", "wait 200")
    check("right of track 4: the cup", get("cup") == [1] and get("track") == [0])
    do("joy 2 right 100", "wait 200")
    check("right of the cup: track 1", get("cup") == [0] and get("track") == [0], lap_row())
    check("with its name", tracks.TRACKS[0]["name"] in lap_row())
    do("joy 2 left 100", "wait 200", "joy 2 fire 100")
    check("fire: the first race", until("state", 1) and get("cup") == [1] and get("points", 8) == [0] * 8 and get("split") == [players - 1])

    total, speeds, fast = [0] * 8, None, [174, 170, 170, 166, 164, 160, 158]
    now = get("speeds", 8)[1:]
    check("one of them is the favourite", any(now == fast[k:] + fast[:k] for k in range(7)), now)
    for race in range(1, 5):
        check("race %d: its track" % race, get("cup") == [race] and get("track") == [race - 1] and get("loaded") == [race])
        now = get("speeds", 8)
        if speeds:
            more = 3 if best < 3 else -3 if best > 5 else 0
            want = [v + more for v in speeds[:1] + speeds[2:] + speeds[1:2]]
            if race == 4:               # the best of the others is the favourite of the last race
                k, top = rival, max(range(1, 8), key=lambda k: want[k])
                check("the best of the others is the favourite", now[k] == max(now[1:]) and get("slots", 8)[k] == 0, NAMES[k])
                want[k], want[top] = want[top], want[k]
            check("another favourite, all %+d" % more, now == want, now)
        speeds = now
        if race == 4 and wanted == 1:   # nobody can catch us
            total[0] = 60
            write("points", [60])
        last_lap()
        check("the table", until("begin", 2, 800))
        do("wait 1700")
        rows = play.text(u, 8, 3)
        check("what fire does", rows[2] == " FIRE - POINTS OF THE CUP               ", rows[2])
        do("joy 2 right 100", "wait 200")
        do("joy 2 down 100", "wait 200")
        check("right and down do nothing", get("state") == [3] and get("begin") == [2] and get("track") == [race - 1])
        if race == 2:                   # wait for all
            play.table(u)
        done, home = get("done", 8), get("home_n")[0]
        keys = [a + 256 * b for a, b in zip(get("key_l", 8), get("key_h", 8))]
        do("joy 2 fire 100", "wait 200")
        after = get("done", 8)
        check("fire: the points", get("begin") == [3] and get("home_n") == [8], "%d of 8 were at the finish" % home)
        check("everybody has a place", sorted(after) == list(range(1, 9)) and all(a == d for a, d in zip(after, done) if d), after)
        left = [k for k in range(8) if not done[k]]
        if home + len(left) == 8:
            check("those on the way: as they drive", [after[k] for k in sorted(left, key=lambda k: -keys[k])] == sorted(after[k] for k in left), [keys[k] for k in left])
        for k in range(8):
            total[k] += GETS[after[k] - 1]
        check("the points", get("points", 8) == total, get("points", 8))
        order = sorted(range(8), key=lambda k: (-total[k], after[k]))
        want = ["  %d == %-8s   %2d %-6s  %3s" % (i + 1, NAMES[k], total[k], "POINTS"[:5 + (total[k] > 1)], "+%d" % GETS[after[k] - 1]) for i, k in enumerate(order)]
        table = play.text(u, 0, 11)
        check("the table of the cup", [r.rstrip() for r in table[:8]] == [w.rstrip() for w in want])
        print("\n".join("|%s|" % r for r in table), flush=True)
        shot("cup_%d" % race)
        best = min(after[:players])
        rival = next(k for k in order if k >= players)
        do("joy 2 down 100", "wait 200")
        check("down does nothing", get("state") == [3] and get("begin") == [3])
        if race < 4:
            check("the rows below", table[8].startswith(" CUP - AFTER %d OF 4 TRACKS" % race) and table[9].strip() == "NEXT - " + tracks.TRACKS[race]["name"], table[9].strip())
        else:
            us = [order.index(k) + 1 for k in range(players)]
            if players == 2:
                a, b = (1, 2) if us[0] < us[1] else (2, 1)
                check("who has the cup", table[8].strip() == "THE CUP GOES TO " + NAMES[order[0]] and table[9].strip() == "PLAYER %d IS AHEAD OF PLAYER %d" % (a, b))
            elif us[0] == 1:
                check("we have it", table[8].strip() == "YOU WIN THE CUP!")
            else:
                check("who has the cup", table[8].strip() == "THE CUP GOES TO " + NAMES[order[0]] and table[9].strip() == "YOUR PLACE - %d OF 8" % us[0])
            seen = u.read(L["CHARS"] + 0x140, 64) == open(emu.ROOT + "/build/cup.bin", "rb").read()
            check("the cup is seen", seen == (min(us) < 4), us)
            late = get("slips")[0]
            do("wait 4000")
            print("late lines %d in 4 s, %d pictures a second" % ((get("slips")[0] - late) % 256, get("rate")[0]))
        do("wait 800", "joy 2 fire 100")
        if race < 4:
            u.cmd("wait 300")
            check("fire: the next race", until("state", 1))
            row, more = play.text(u, 10, 1)[0].strip(), total[0] - total[rival]
            want = "YOU ARE " + ("%d AHEAD OF " % more if more > 0 else "%d BEHIND " % -more if more else "EVEN WITH ") + NAMES[rival]
            check("who must be beaten", get("timer")[0] > 100 and row == (want if players == 1 else "FIRE JUST BEFORE GO - BOOST"), row)      # second.asm has no other text
            shot("race_%d" % (race + 1))
    check("after the last one: the menu", until("state", 0))
    do("wait 800")
    check("it is silent there", not any(u.sid()), u.sid().hex(" "))
    check("with the cup, from the first track on", get("cup") == [1] and get("track") == [0] and lap_row().rstrip().endswith("BEST %2d" % max(total[:players])), lap_row())
    shot("title_3")

    # ---- once more: no points from before; the menu from the table; then a race alone
    do("joy 2 fire 100")
    check("once more, no points", until("state", 1) and get("points", 8) == [0] * 8 and get("track") == [0])
    row = play.text(u, 10, 1)[0].strip()
    check("the old text", row == ("HOLD FIRE AND STEER - DRIFT" if players == 1 else "FIRE JUST BEFORE GO - BOOST"), row)
    last_lap()
    until("begin", 2, 800)
    do("wait 1700", "joy 2 fire 100", "wait 900", "joy 2 fire 100", "wait 400")
    until("state", 1)
    check("the second race", get("cup") == [2] and get("track") == [1])
    do("hold runstop", "wait 60", "restore 60", "wait 100", "release runstop", "wait 800")
    check("stop + restore: the menu with the cup", get("state") == [0] and get("cup") == [1] and get("track") == [0], lap_row())
    do("joy 2 right 100", "wait 200", "joy 2 fire 100")
    until("state", 1)
    check("a race alone", get("cup") == [0] and get("track") == [0])
    shot("alone")
    last_lap()
    until("begin", 2, 800)
    do("wait 1700")
    row = play.text(u, 10, 1)[0]
    check("its table", row == " FIRE - AGAIN  RIGHT - NEXT  DOWN - MENU", row)
    do("joy 2 fire 100", "wait 400")
    check("fire: again", until("state", 1) and get("track") == [0] and get("cup") == [0])
    check("the characters", play.letters(u) == 0)
sys.exit(bad > 0)
