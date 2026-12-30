"""python3 tools/test_names.py [--ntsc] folder: names and records (book.asm) in ue2emu, with pictures: the first question, the list, races and a cup that are
shortened, and whether all of it is still there after switching off, after RUN/STOP with RESTORE, and what happens without the Command Interface."""
import os
import sys
import tempfile
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
import play

L, ntsc, bad = play.LABEL, "--ntsc" in sys.argv, 0
folder = os.path.abspath([a for a in sys.argv[1:] if a != "--ntsc"][0])
os.makedirs(folder, exist_ok=True)
flash = os.path.join(tempfile.mkdtemp(prefix="race_flash_"), "flash.bin")
LAPS, CUP, LEVEL = L["B_LAPS"], L["B_CUP"], L["B_LEVEL"]
RESET = "hold runstop", "wait 60", "restore 60", "wait 100", "release runstop", "wait 800"


def check(what, good, *more):
    global bad
    bad += not good
    print("ok   " if good else "WRONG", what, *more, flush=True)


class Game(emu.Ultimate):
    def __init__(self, **more):
        super().__init__(ntsc=ntsc, turbo=True, reu=True, **more)
        self.run("race_emu")

    def close(self):
        time.sleep(4)                       # the emulator writes its flash file up to 3 s later
        super().close()

    def do(self, *lines):
        for c in lines:
            self.cmd(c)

    def get(self, name, n=1, more=0):
        return list(self.read(L[name] + more, n))

    def write(self, name, data, more=0):
        self.ask("PUT", "machine:writemem?address=%04x&data=%s" % (L[name] + more, bytes(data).hex()))

    def rows(self):
        return play.text(self, 8, 3)

    def until(self, text, longest=12000):
        """waits until one of the rows below the picture has it"""
        for _ in range(longest // 100):
            if any(text in r for r in self.rows()):
                return True
            self.cmd("wait 100")
        return False

    def state(self, name, value, longest=600):
        for _ in range(longest):
            if self.get(name)[0] == value:
                return True
            self.cmd("wait 50")
        return False

    def type(self, word):
        for c in word:
            self.do("key %s 60" % ("space" if c == " " else c), "wait 80")

    def book(self):
        """the copy of the title -> who drives, names, laps for each track, cup, level"""
        b = b"".join(self.read(L["copy"] + i, 256) for i in (0, 256))
        name = lambda i: "".join(play.SIGNS[c] for c in b[8 + 8 * i:16 + 8 * i]).rstrip()
        lap = lambda t, i: tuple(b[LAPS + 21 * t + 3 * i:][:3])
        assert b[:4] == b"TRN1" == b[508:], b
        return list(b[4:6]), [name(i) for i in range(7)], [[lap(t, i) for i in range(7)] for t in range(4)], list(b[CUP:CUP + 7]), list(b[LEVEL:LEVEL + 7])

    def shot(self, name):
        self.cmd("wait 150")
        self.cmd("png " + os.path.join(folder, name + ".png"))

    def last_lap(self, two=0, wait=(), lap=3):
        """the start is over: now the last lap. Those in "wait" stay where they are"""
        self.state("state", 2)
        self.again("PUT", "machine:pause")
        while self.get("flip")[0]:
            self.again("PUT", "machine:resume")
            self.again("PUT", "machine:pause")
        self.write("round", [lap] * 8)
        for more in (0, L["other"] - L["speed"])[:1 + two]:
            self.write("lap", [lap], more)
            self.write("laptime", [10, 20 + more // 8, 0], more)
        for k in wait:
            self.write("spun", [255], k)
        self.again("PUT", "machine:resume")

    def table(self):
        check("the table comes", self.state("begin", 2, 800))
        late = self.get("slips")[0]
        self.do("wait 1700")
        check("it is saved, late lines %d" % ((self.get("slips")[0] - late) % 256), self.get("saving") == [0], self.get("saving"))
        return play.text(self, 0, 11)


none = (255, 255, 255)
show = lambda t: "%d:%02d.%02d" % (t[2], t[1], t[0])
with Game(flash=flash) as u:
    check("it asks for a name", u.until("LETTER"), u.rows())
    u.do("wait 300")
    u.shot("ask")
    u.do("joy 2 up 60", "wait 80", "joy 2 up 60", "wait 80", "joy 2 right 60", "wait 80", "joy 2 up 1000", "wait 80", "joy 2 right 60", "wait 80", "joy 2 down 60", "wait 80", "joy 2 left 60", "wait 80",
         "joy 2 down 60", "wait 80")
    u.shot("ask_2")
    u.type("ob")
    u.do("key del 60", "wait 80")
    u.type("bx")
    u.do("key del 60", "wait 80", "key return 60")
    check("the title", u.until("N - NAMES"))
    who, names, laps, cup, level = u.book()
    check("BOB drives", who == [1, 0] and names == ["", "BOB"] + [""] * 5, who, names)
    u.shot("title")
    u.do("joy 2 fire 100")
    u.last_lap()
    rows = u.table()
    best = tuple(u.get("best", 3))
    place = u.get("done")[0]
    check("BOB in the table", rows[place - 1][7:15] == "BOB     ", rows[place - 1])
    check("it is the record", rows[9].startswith(" LAP RECORD %s - NEW! BOB " % show(best)), rows[9])
    u.shot("table")
    u.do("joy 2 fire 100", "wait 500")      # again: now a slower lap
    u.last_lap()
    u.write("laptime", [0, 40, 0])
    rows = u.table()
    check("no new record, but whose it is", rows[9].startswith(" LAP RECORD %s BOB     " % show(best)), rows[9])
    u.do("joy 2 down 100", "wait 1000")
    who, names, laps, cup, level = u.book()
    check("in the title too", u.until("BEST " + show(best)) and u.rows()[1][32:].rstrip() == "BOB", u.rows()[:2])
    check("his lap in the book", laps[0][1] == best and sum(x != none for t in laps for x in t) == 1, laps[0][:3])
    before = level

with Game(flash=flash) as u:
    check("switched off and on: no question", u.until("N - NAMES") and not u.until("LETTER", 500))
    check("name and record are there", u.book()[:4] == (who, names, laps, cup), u.rows()[:2])
    check("the level of the rivals", u.get("speeds")[0] == (L["PILOT_SPEED"] + u.book()[4][1]) % 256, u.book()[4])
    u.do("key n 60", "wait 200", "joy 2 down 60", "wait 100", "joy 2 fire 60", "wait 200")
    check("NEW PLAYER", u.until("LETTER", 500))
    u.do("joy 2 fire 60", "wait 200")
    check("no name: the list again", u.until("CHOOSE", 500))
    u.do("joy 2 down 60", "wait 100", "joy 2 fire 60", "wait 200")
    u.type(" annabella")
    u.do("wait 100", "joy 2 fire 60")
    check("the title", u.until("N - NAMES", 2000))
    who, names, laps, cup, level = u.book()
    check("ANNABEA: at the end the last letter counts, the blank before it does not", who == [2, 0] and names == ["", "BOB", "ANNABEA"] + [""] * 4, who, names)
    u.do("joy 2 right 100", "wait 200", "joy 2 fire 100")       # track 2, and out with RESTORE after a lap
    u.state("state", 2)
    u.last_lap(lap=1)
    check("a lap", u.state("lap", 2, 400))
    u.do("wait 100")
    best = tuple(u.get("best", 3))
    check("to be saved later", u.get("saving") == [1])
    u.do(*RESET)
    check("RESTORE: the title", u.until("N - NAMES", 2000) and u.get("saving") == [0])
    laps = u.book()[2]
    check("the lap of ANNABEA", laps[1][2] == best and u.rows()[0][32:39] == show(best) and u.rows()[1][32:].rstrip() == "ANNABEA", u.rows()[:2])

with Game(flash=flash) as u:
    check("off and on", u.until("N - NAMES") and u.book()[0] == [2, 0] and u.book()[2] == laps, u.book()[0])
    # ---- a cup for two
    u.do("joy 2 up 100", "wait 200", "key n 60", "wait 300")
    u.shot("list_1")
    u.do("joy 2 fire 60", "wait 300")
    u.shot("list_2")
    u.do("joy 2 up 60", "wait 100", "joy 2 up 60", "wait 200", "joy 2 fire 60", "wait 200")
    check("the same one twice: no", u.until("CHOOSE", 300))
    u.do("joy 2 up 60", "wait 100", "joy 2 fire 60")
    check("ANNABEA and BOB", u.until("N - NAMES", 2000) and u.book()[0] == [2, 1], u.book()[0])
    u.shot("title_2")
    u.do("joy 2 left 100", "wait 200", "joy 2 fire 100")
    for race in range(1, 5):
        u.state("cup", race)
        u.state("state", 1)
        if race == 4:
            u.write("points", [41, 44])
        u.last_lap(1, [0] if race == 1 else [])
        rows = u.table()
        done = u.get("done", 2)
        check("both names", [rows[d - 1][7:15].rstrip() for d in done] == ["ANNABEA", "BOB"], [r[7:15] for r in rows[:8]])
        words = ["ANNABEA", "BOB"] if done[0] < done[1] else ["BOB", "ANNABEA"]
        check("who wins", rows[8].strip().startswith(words[0] + " WINS "), rows[8])
        if race in (1, 4):
            u.shot("two_%d" % race)
        u.do("joy 2 fire 100", "wait 300")
        if race == 4:
            rows, points, done = play.text(u, 0, 11), u.get("points", 2), u.get("done", 2)
            order = sorted((next(i for i in range(8) if rows[i][7:15].rstrip() == n), n) for n in ("ANNABEA", "BOB"))
            check("who is ahead", rows[9].strip() == "%s IS AHEAD OF %s" % (order[0][1], order[1][1]), rows[9])
            u.shot("cup")
        u.do("wait 2300", "joy 2 fire 100", "wait 300")
    check("the title", u.until("N - NAMES", 3000))
    u.do("wait 300")
    who, names, laps, cup, level = u.book()
    check("the points of both", cup == [0, points[1], points[0], 0, 0, 0, 0], cup, points)
    check("the most points", u.rows()[0].rstrip().endswith("BEST %d" % max(points)) and u.rows()[1][32:].rstrip() == ("BOB" if points[1] > points[0] else "ANNABEA"), u.rows()[:2])
    u.do("key n 60", "wait 300")
    u.shot("list_3")
    # ---- away with BOB
    u.do("joy 2 up 60", "wait 100", "key del 60", "wait 200")
    check("really?", "AGAIN" in u.rows()[0], u.rows())
    u.do("joy 2 down 60", "wait 200")
    check("no", "CHOOSE" in u.rows()[0], u.rows()[0])
    u.do("joy 2 up 60", "wait 100", "key del 60", "wait 200", "key del 60", "wait 300", "joy 2 fire 60", "wait 200", "joy 2 fire 60")
    check("the title", u.until("N - NAMES", 3000))
    who, names, laps, cup, level = u.book()
    check("BOB is away with all records", who == [2, 0] and names == ["", "", "ANNABEA"] + [""] * 4 and cup[1] == 0 and all(t[1] == none for t in laps), who, names)

with Game(flash=flash) as u:
    check("off and on", u.until("N - NAMES") and u.book()[:4] == (who, names, laps, cup), u.book()[:2])
    u.do("key n 60", "wait 200", "joy 2 down 60", "wait 100", "joy 2 down 60", "wait 100", "joy 2 fire 60", "wait 300")
    check("a guest", u.until("N - NAMES", 2000) and u.book()[0] == [0, 0])
    for k, word in enumerate(("cat", "dog", "e", "f-16", "g.h.")):      # they begin at GUEST: above it is NEW PLAYER
        u.do("key n 60", "wait 200", "joy 2 up 60", "wait 100", "joy 2 fire 60", "wait 200")
        u.type(word)
        u.do("key return 60")
        u.until("N - NAMES", 2000)
        check("one more", u.book()[0] == [1 if k == 0 else k + 2, 0], u.book()[:2])
        u.do("key n 60", "wait 200")
        if k == 4:
            u.shot("list_6")
        u.do(*["joy 2 down 60", "wait 100"] * (3, 2, 2, 2, 1)[k], "joy 2 fire 60")
        check("a guest again", u.until("N - NAMES", 1000) and u.book()[0] == [0, 0], u.book()[0])
    check("six names", u.book()[1] == ["", "CAT", "ANNABEA", "DOG", "E", "F-16", "G.H."], u.book()[1])
os.remove(flash)
with Game(commands=False) as u:
    check("without the Command Interface: no question", u.until("N - NAMES"))
    check("nobody drives", u.book()[0] == [0, 0])
    u.do("key n 60", "wait 300", "joy 2 up 60", "wait 100", "joy 2 fire 60", "wait 300")
    u.shot("not_kept")
    u.type("eve")
    u.do("key return 60")
    check("the title", u.until("N - NAMES", 2000) and u.book()[:2] == ([1, 0], ["", "EVE"] + [""] * 5), u.book()[:2])
    u.do("joy 2 fire 100")
    u.last_lap()
    rows = u.table()
    check("the record of EVE", " - NEW! EVE " in rows[9], rows[9])
    u.do("joy 2 down 100")
    check("and in the title", u.until("N - NAMES", 2000) and u.rows()[1][32:].rstrip() == "EVE", u.rows()[:2])
sys.exit(bad > 0)
