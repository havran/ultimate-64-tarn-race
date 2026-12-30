"""python3 tools/test_menu.py [--ntsc] folder: the menu, its silence, and RUN/STOP with RESTORE from everywhere (ue2emu), with pictures."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
import gen
import play
import title
import tracks

label = emu.labels("race_emu")
folder = os.path.abspath([a for a in sys.argv[1:] if a != "--ntsc"][0])
bad = 0
with emu.Ultimate(ntsc="--ntsc" in sys.argv, turbo=True, reu=True) as u:
    get = lambda name: u.read(label[name])[0]

    def check(what, state, split, menu):
        global bad
        now = get("state"), get("split"), int(get("menu") > 0)
        sid = u.sid()
        sound = "the engine" if sid[4] == 0x21 and sid[24] == 15 else "silent" if not any(sid) else sid.hex(" ")       # it hummed on in the menu once
        good = now == (state, split, menu) and sound in {0: ("silent",), 1: ("silent", "the engine"), 2: ("the engine",)}[state]
        bad += not good
        print("ok   " if good else "WRONG", what, now, sound, flush=True)

    def do(*lines):
        for c in lines:
            u.cmd(c)

    shot = lambda name: u.cmd("png " + os.path.join(folder, name + ".png"))
    reset = "hold runstop", "wait 60", "restore 60", "wait 100", "release runstop", "wait 300"
    play.run(u)
    do("wait 1000")
    check("menu", 0, 0, 0)
    shot("one")
    do("joy 2 up 300", "wait 200")
    check("up only chooses", 0, 0, 1)
    shot("two")
    do("joy 2 up 100", "wait 100")
    check("up again", 0, 0, 0)
    do("joy 2 down 100", "wait 100")
    check("down too", 0, 0, 1)
    do("monitor pot 2 00 ff", "wait 100", "monitor pot 2 off", "wait 100")
    check("the second button does nothing", 0, 0, 1)
    do("joy 2 fire 100", "wait 500")
    check("fire: two players", 1, 1, 1)
    do(*reset)
    check("stop + restore in the countdown", 0, 0, 1)
    shot("back")
    do("joy 2 fire 100", "wait 6000")
    check("race of two", 2, 1, 1)
    do("restore 60", "wait 200")
    check("restore alone", 2, 1, 1)
    do("hold runstop", "wait 200", "release runstop", "wait 200")
    check("stop alone", 2, 1, 1)
    do(*reset)
    check("stop + restore in the race", 0, 0, 1)
    do("joy 2 up 100", "wait 100", "joy 2 fire 100", "wait 6000")
    check("race of one", 2, 0, 0)
    shot("race")
    do(*reset)
    check("stop + restore", 0, 0, 0)
    do("joy 2 fire 100", "wait 6000")
    check("and again", 2, 0, 0)
    do(*reset)
    def say(good, what):
        global bad
        bad += not good
        print("ok   " if good else "WRONG", what, flush=True)

    def built(name):
        with open(os.path.join(emu.ROOT, "build", name), "rb") as f:
            return f.read()

    page = lambda c: 0x40 + c if c < 144 else 0xe0 + c - 144
    for i, t in enumerate(tracks.TRACKS):           # the small maps, in picture B: there are no dots
        want = title.small(gen.track(t), t["land"])
        wrong = 0
        for c in range(36):
            have = u.read(page(2 + 40 * i + c) * 256 + 112 + 3, 72)
            wrong += sum(have[y] != want[y][2 * c] + 16 * want[y][2 * c + 1] for y in range(72))
        say(wrong == 0, "small map %d: %d points wrong" % (i + 1, wrong))
    row = lambda: u.read(label["ROW_1"], 40)
    for key, want in ("right", 1), ("right", 2), ("right", 3), ("right", 4), ("right", 0), ("left", 4), ("left", 3), ("left", 2):
        do("joy 2 %s 100" % key, "wait 200")
        if want == 4:                               # behind the last track: the cup
            name = gen.code(" CUP  ALL 4 TRACKS")
            say(get("track") == 0 and get("cup") == 1 and list(row()[:len(name)]) == name, "%s: the cup and its name" % key)
        else:
            name = gen.code(tracks.TRACKS[want]["name"])
            say(get("track") == want and get("cup") == 0 and list(row()[5:5 + len(name)]) == name, "%s: track %d and its name" % (key, get("track") + 1))
        check("still the menu", 0, 0, 0)
        shot("track_%d" % (want + 1))
    do("joy 2 fire 100", "wait 6000")
    check("race on it", 2, 0, 0)
    shot("race_3")
    track = built("track_3.bin")
    say(u.read(label["way_x"], 48) == track[6144 + 112:6144 + 160] and u.read(label["type_add"], 200) == track[5120:5320], "way and types are those of track 3")
    say(b"".join(u.read(gen.TILE_PAGE * 256 + k, 256) for k in range(0, 256 * len(gen.TILES), 256)) == built("tiles.bin"), "the tiles are back")
    program, start = built("raw_emu.prg"), label["page_5_from"] - 0x801 + 2
    size = label["page_5_end"] - label["v_end"]
    have = u.read(0x7f0, 13)
    say(all(have[k] == program[start + 0x7f0 - label["v_end"] + k] for k in range(13) if 0x7f0 + k < label["page_5_end"]), "the program at the sprite pointers is back")
    do(*reset, "wait 500", "joy 2 fire 100")
    while get("state") != 2:                        # just before the line
        do("wait 50")
    for name, value in ("laptime", "201e01"), ("round", "01"), ("lap", "01"):        # 1:30.32: as soon as he is over the line it is the record of this track
        u.ask("PUT", "machine:writemem?address=%04x&data=%s" % (label[name], value))
    while get("lap") != 2:
        do("wait 50")
    best = list(u.read(label["best"], 3))
    do(*reset, "wait 500")
    shot("record")
    none, record = [53, 50, 53, 53, 49, 53, 53], [best[2], 50, best[1] // 10, best[1] % 10, 49, best[0] // 10, best[0] % 10]
    say(list(row()[32:39]) == record, "the record of track 3")
    for key, want in ("right", none), ("left", record), ("left", none), ("right", record):
        do("joy 2 %s 100" % key, "wait 200")
        say(list(row()[32:39]) == want, "%s: record of track %d" % (key, get("track") + 1))
    do("joy 2 fire 100", "wait 1000")
    say(list(u.read(label["best"], 3)) == best, "the race knows it too")
    do(*reset)
    do("joy 2 right 100", "wait 200", "joy 2 fire 100", "wait 1000")
    say(u.read(label["best"], 3)[2] == 255 and get("track") == 3, "and track 4 has none")
    print("late lines", get("slips"), "pictures a second", get("rate"))
sys.exit(bad > 0)
