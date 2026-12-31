"""python3 spin/test_names.py [--ntsc]: names and records (src/people.asm) in ue2emu, 8 minutes: the question, a name, the list, short races and a cup, in the race from above, the one that turns and the one in 3D (../ring). All of it with one flash
memory that stays, as if one switched off in between: does each race know the names of the other ones? At the end the 3D race of the folder above reads the same file. And without the Command Interface. Pictures: build/names_*.png"""
import os
import subprocess
import sys
import tempfile
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import look
import emu

LETTERS = {10: " ", **{11 + i: chr(65 + i) for i in range(26)}, **{i: str(i) for i in range(10)}, 37: ":", 38: ".", 39: "/", 40: "!", 41: "-", 42: "#", 44: "+"}
ntsc, bad = "--ntsc" in sys.argv, 0
flash = os.path.join(tempfile.mkdtemp(prefix="race_flash_"), "flash.bin")
NONE = (255, 255, 255)
text = lambda data: "".join(LETTERS.get(c, "?") for c in data)
show = lambda t: "%d:%02d.%02d" % (t[2], t[1], t[0])


def check(what, good, *more):
    global bad
    bad += not good
    print("ok   " if good else "WRONG", what, *more, flush=True)


def book(data, section):
    """-> who, names, best laps of each track, points, how fast the rivals are"""
    return data[4], [text(data[8 + 8 * i:16 + 8 * i]).rstrip() for i in range(7)], [[tuple(data[section + 21 * t + 3 * i:][:3]) for i in range(7)] for t in range(4)], list(data[section + 84:section + 91]), list(data[section + 91:section + 98])


class Game(emu.Ultimate):
    def __init__(self, which, **more):
        super().__init__(ntsc=ntsc, turbo=False, reu=False, **more)
        self.which, self.names = which, emu.labels(which)
        if which == "race":
            self.run("race")
        else:
            self.run_crt(which)

    def close(self):
        time.sleep(4)                       # the emulator writes its flash file up to 3 s later
        super().close()

    def do(self, *lines):
        for c in lines:
            self.cmd(c)

    def get(self, name, n=1, more=0):
        return list(self.read(self.names[name] + more, n))

    def until(self, ready, longest=30000):
        for _ in range(longest // 200):
            if ready():
                return True
            self.cmd("wait 200")
        return False

    def rows(self):
        screen = self.read(0x4000, 1000)
        return [text(screen[y * 40:y * 40 + 40]) for y in range(25)]

    def in_title(self):
        return self.read(0xd018)[0] & 0xfe == 8 and self.read(0xd015)[0] == 255 and self.read(0xd011)[0] & 0x7f == 0x3b

    def title(self, what):
        check("the title: " + what, self.until(self.in_title))
        self.do("wait 400")
        keys = text(self.read(self.names["keys_words"], 80))
        return text(self.read(self.names["T_LINE"], 40)), keys[32:40].rstrip(), keys[72:80].rstrip()       # the line about the track, who has the record, who plays

    def asks(self):
        return "YOUR NAME" in self.rows()[4] and self.read(0xd015)[0] == 0

    def list(self):
        self.do("key n 60")
        check("N: the list", self.until(lambda: "WHO IS DRIVING" in self.rows()[1], 3000))
        return self.rows()

    def type(self, word):
        for c in word:
            self.do("key %s 60" % ("space" if c == " " else c), "wait 100")

    def book(self):
        return book(self.read(self.names["BOOK"], 162), 64)

    def race(self, track, shot=None):
        """From the title or a table: fire was pressed. In the countdown: the last lap for all. -> the rows of the table, our best lap"""
        check("a race on track %d" % track, self.until(lambda: self.get("state") == [1] and self.get("track") == [track - 1]))
        for name, data in ("lap", [3]), ("round", [3] * 8):
            self.ask("PUT", "machine:writemem?address=%04x&data=%s" % (self.names[name], bytes(data).hex()))
        check("the table", self.until(lambda: self.get("state") == [3]) and self.until(lambda: "LAP RECORD" in self.rows()[22] and "FIRE" in self.rows()[24]))
        self.do("wait 1800")
        if shot:
            self.shot(shot)
        return self.rows(), tuple(self.get("best", 3))

    def shot(self, name):
        self.cmd("png " + os.path.join(emu.ROOT, "build", "names_%s.png" % name))


def ours(rows, name):
    return sum(r[7:15].rstrip() == name for r in rows[3:18:2]) == 1 and not any(r[7:15].rstrip() == "YOU" for r in rows[3:18:2])


with Game("race", flash=flash) as u:
    check("from above: it asks for a name", u.until(u.asks))
    check("they are kept", "KEPT" in u.rows()[11], u.rows()[11])
    u.do("joy 2 up 60", "wait 80", "joy 2 up 60", "wait 80", "joy 2 right 60", "wait 80", "joy 2 up 1000", "wait 80", "joy 2 right 60", "wait 80", "joy 2 down 60", "wait 80", "joy 2 left 60", "wait 80", "joy 2 down 60", "wait 80")
    u.shot("ask")
    u.type("ob")
    u.do("key del 60", "wait 80")
    u.type("bx")
    u.do("key del 60", "wait 80", "key return 60")
    line = u.title("no record yet")
    check("BOB plays", line[2] == "BOB" and "-:--.--" in line[0] and line[1] == "" and u.book()[:2] == (1, ["", "BOB"] + [""] * 5), line, u.book()[:2])
    u.do("joy 2 fire 100")
    rows, best = u.race(1, "table")
    check("BOB in the table", ours(rows, "BOB"))
    check("the record", rows[22].startswith(" LAP RECORD %s - NEW! BOB     " % show(best)), rows[22])
    u.do("joy 2 down 100")
    line = u.title("with the record")
    u.shot("title")
    check("time and name", line[0].rstrip().endswith("BEST " + show(best)) and line[1:] == ("BOB", "BOB"), line)
    u.do("joy 2 left 100")                  # the cup
    u.do("wait 400", "joy 2 fire 100")
    for k in range(1, 5):
        if k == 4:
            u.again("PUT", "machine:writemem?address=%04x&data=%02x" % (u.names["points"], 30))
        rows, best_4 = u.race(k)
        if k == 1:
            best = min(best, best_4, key=lambda t: t[::-1])
        u.do("joy 2 fire 100", "wait 2500")
        points = u.get("points")[0]
        u.do("joy 2 fire 100")
    line = u.title("behind the cup")
    u.shot("title_cup")
    check("the most points", line[0].rstrip().endswith("BEST %2d" % points) and line[1] == "BOB" and points > 30, line, points)
    of_bob = u.book()
    check("his laps, his points", of_bob[2][0][1] == best and all(t[1] != NONE and sum(x != NONE for x in t) == 1 for t in of_bob[2]) and of_bob[3] == [0, points, 0, 0, 0, 0, 0], of_bob)

with Game("spin", flash=flash) as u:
    line = u.title("the map that turns, no question")
    check("BOB again, but no record here", line[2] == "BOB" and line[1] == "" and "-:--.--" in line[0], line)
    u.do("joy 2 right 100", "wait 400", "joy 2 fire 100")
    rows, best_t = u.race(2, "table_t")
    check("BOB in the table", ours(rows, "BOB"))
    check("the record", rows[22].startswith(" LAP RECORD %s - NEW! BOB     " % show(best_t)), rows[22])
    u.do("joy 2 fire 100")
    rows, second = u.race(2)
    better = min(best_t, second, key=lambda t: t[::-1])
    check("again: the record is still known", rows[22].startswith(" LAP RECORD %s%s BOB     " % (show(better), "" if better == best_t else " - NEW!")), rows[22])
    u.do("joy 2 down 100")
    line = u.title("the record is there")
    check("time and name", line[0].rstrip().endswith("BEST " + show(better)) and line[1:] == ("BOB", "BOB"), line)
    rows = u.list()
    u.shot("list_t")
    check("BOB with his lap here, a new one, a guest", [r[:10].rstrip() for r in rows[5:10:2]] == ["BOB", "NEW PLAYER", "GUEST"] and rows[5][17:24] == show(better), rows[5:10:2])
    u.do("joy 2 down 60", "wait 100", "joy 2 fire 60")
    check("a new player", u.until(u.asks, 3000))
    u.type(" annabella")
    u.do("wait 100", "joy 2 fire 60")
    line = u.title("ANNABEA: at the end the last letter counts, the blank before it does not")
    check("she plays", line[2] == "ANNABEA" and u.book()[:2] == (2, ["", "BOB", "ANNABEA"] + [""] * 4), line)
    u.do("joy 2 right 100", "wait 400", "joy 2 fire 100")
    rows, best_a = u.race(3 if u.get("track") == [2] else 2)
    track_a = u.get("track")[0]
    check("ANNABEA in the table", ours(rows, "ANNABEA"))
    u.do("joy 2 down 100")
    u.title("again")
    of_t = u.book()
    check("her lap", of_t[2][track_a][2] == best_a, of_t[2])

with Game("ring", flash=flash) as u:
    line = u.title("in 3D: ANNABEA is known here too")
    check("she plays, no record here", line[2] == "ANNABEA" and line[1] == "" and "-:--.--" in line[0], line)
    rows = u.list()
    u.shot("list_r")
    check("both, no laps", [r[:10].rstrip() for r in rows[5:10:2]] == ["BOB", "ANNABEA", "NEW PLAYER"] and rows[5].rstrip() == "BOB", rows[5:10:2])
    u.do("joy 2 up 60", "wait 100", "joy 2 fire 60")
    check("BOB plays", u.title("BOB")[2] == "BOB")
    u.do("joy 2 fire 100")
    rows, best_r = u.race(1, "table_r")
    check("BOB in the table", ours(rows, "BOB"))
    check("the record", rows[22].startswith(" LAP RECORD %s - NEW! BOB     " % show(best_r)), rows[22])
    u.do("joy 2 down 100")
    line = u.title("the record is there")
    u.shot("title_r")
    check("time and name", line[0].rstrip().endswith("BEST " + show(best_r)) and line[1:] == ("BOB", "BOB"), line)
    u.list()
    u.do("joy 2 down 60", "wait 100", "joy 2 fire 60")
    check("ANNABEA again", u.title("ANNABEA")[2] == "ANNABEA" and u.book()[2][0][1] == best_r, u.book())

with Game("race", flash=flash) as u:
    line = u.title("from above: ANNABEA is known here too")
    check("she plays, BOB has the record", line[2] == "ANNABEA" and line[1] == "BOB" and line[0].rstrip().endswith(show(best)), line)
    check("all of BOB is there", u.book()[1:] == (of_t[1], *of_bob[2:]), u.book())
    rows = u.list()
    u.shot("list")
    check("both, with laps and points", rows[5][:8].rstrip() == "BOB" and rows[5][9:16] == show(best) and rows[6].strip() == "%02d POINTS IN THE CUP" % points and rows[7].rstrip() == "ANNABEA", rows[5:8])
    u.do("joy 2 up 60", "wait 100", "key del 60", "wait 200")
    check("really?", "AGAIN" in u.rows()[23], u.rows()[23])
    u.do("joy 2 down 60", "wait 200")
    check("no", "AGAIN" not in u.rows()[23], u.rows()[23])
    u.do("joy 2 up 60", "wait 100", "key del 60", "wait 200", "key del 60", "wait 600")
    check("BOB is away", [r[:10].rstrip() for r in u.rows()[5:10:2]] == ["ANNABEA", "NEW PLAYER", "GUEST"], u.rows()[5:10:2])
    u.do("joy 2 fire 60")
    line = u.title("without BOB")
    check("and so is his record", line[2] == "ANNABEA" and line[1] == "" and "-:--.--" in line[0] and u.book()[1:4] == (["", "", "ANNABEA"] + [""] * 4, [[NONE] * 7] * 4, [0] * 7), line, u.book())

code = """
import sys
sys.path.insert(0, sys.argv[1])
import emu, play
with emu.Ultimate(ntsc=%r, turbo=True, reu=True, flash=sys.argv[2]) as u:
    u.run("race_emu")
    for _ in range(100):
        u.cmd("wait 200")
        if any("N - NAMES" in r for r in play.text(u, 8, 3)):
            break
    print("%%s|%%s" %% (play.text(u, 8, 3)[2], b"".join(u.read(play.LABEL["copy"] + i, 256) for i in (0, 256)).hex()))
""" % ntsc
row, data = subprocess.run([sys.executable, "-c", code, os.path.join(emu.ROOT, "..", "tools"), flash], check=True, stdout=subprocess.PIPE, text=True).stdout.strip().splitlines()[-1].split("|")
data = bytes.fromhex(data)
check("the 3D race: no question", "N - NAMES" in row, row)
check("the file", data[:4] == b"TRN1" == data[508:] and len(data) == 512)
check("3D: ANNABEA, no records", book(data, 0x40)[:4] == (2, ["", "", "ANNABEA"] + [""] * 4, [[NONE] * 7] * 4, [0] * 7), book(data, 0x40)[:2])
check("from above: nothing of BOB any more", book(data, 0xb0)[2:4] == ([[NONE] * 7] * 4, [0] * 7), book(data, 0xb0)[2:])
turning = book(data, 0x120)
check("the map that turns: only the lap of ANNABEA", [(t, i) for t in range(4) for i in range(7) if turning[2][t][i] != NONE] == [(track_a, 2)] and turning[2][track_a][2] == best_a, turning[2:])
check("3D for any C64: nothing of BOB any more", book(data, 0x190)[2:4] == ([[NONE] * 7] * 4, [0] * 7), book(data, 0x190)[2:])
os.remove(flash)

for which in "race", "spin", "ring":
    with Game(which, commands=False) as u:
        line = u.title(which + " without the Command Interface: no question")
        check("nobody plays", line[1:] == ("", "") and u.book()[0] == 0, line)
        u.list()
        u.do("joy 2 up 60", "wait 100", "joy 2 fire 60")
        check("a new player", u.until(u.asks, 3000))
        check("they are lost", "LOST" in u.rows()[11], u.rows()[11])
        u.shot("lost")
        u.type("eve")
        u.do("key return 60")
        check("EVE", u.title("again")[2] == "EVE")
        u.do("joy 2 fire 100")
        rows, best = u.race(1)
        check("her record", rows[22].startswith(" LAP RECORD %s - NEW! EVE     " % show(best)) and ours(rows, "EVE"), rows[22])
        u.do("joy 2 down 100")
        line = u.title("after the race")
        check("time and name", line[0].rstrip().endswith(show(best)) and line[1:] == ("EVE", "EVE"), line)
sys.exit(bad > 0)
