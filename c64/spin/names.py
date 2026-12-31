"""What spin/test_names.py and disk/test_disk.py share: a 2D race in ue2emu, its title, its table, names and records"""
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import look                                 # (it finds ../tools)
import emu

LETTERS = {10: " ", **{11 + i: chr(65 + i) for i in range(26)}, **{i: str(i) for i in range(10)}, 37: ":", 38: ".", 39: "/", 40: "!", 41: "-", 42: "#", 44: "+"}
ntsc, wrong = "--ntsc" in sys.argv, []
NONE = (255, 255, 255)
text = lambda data: "".join(LETTERS.get(c, "?") for c in data)
show = lambda t: "%d:%02d.%02d" % (t[2], t[1], t[0])


def check(what, good, *more):
    if not good:
        wrong.append(what)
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
