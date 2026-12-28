"""python3 tools/test_items.py [--ntsc] folder: each item and each rescue, in ue2emu, with a picture of it. Writes into the memory of the game."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
import play

label = emu.labels("race_emu")
folder = os.path.abspath([a for a in sys.argv[1:] if a != "--ntsc"][0])
bad = 0
with emu.Ultimate(ntsc="--ntsc" in sys.argv, turbo=True, reu=True) as u:
    write = lambda name, data, more=0: u.ask("PUT", "machine:writemem?address=%04x&data=%s" % (label[name] + more, bytes(data).hex()))
    get = lambda name, more=0, n=1: list(u.read(label[name] + more, n))
    shot = lambda name: u.cmd("png " + os.path.join(folder, name + ".png"))

    def check(what, ok, *more):
        global bad
        bad += not ok
        print("ok   " if ok else "WRONG", what, *more, flush=True)

    def way(k):
        return u.read(label["way_x"] + k % play.POINTS)[0], u.read(label["way_y"] + k % play.POINTS)[0]

    def place(who, x, y):
        write("pos_x", [0, 0, x, 0, 0, y], 6 * who)

    def start():
        u.cmd("joy 2 fire 100")
        u.cmd("wait 200")

    u.run("race_emu")
    u.cmd("wait 8000")
    start()
    u.cmd("wait 4200")
    x, y = get("pos_x", 2)[0], get("pos_y", 2)[0]
    for i, dx in enumerate((-9, 0, 9)):                 # three boxes in front of us
        write("obj_x", [(x + dx) & 255], i)
        write("obj_y", [y - 26], i)
    u.cmd("wait 150")
    shot("boxes")
    u.cmd("wait 900")
    check("a box gives something", 1 <= get("item")[0] <= 4 and sorted(get("obj_t", 0, 3))[2] > 0, get("item"), get("obj_t", 0, 3))
    shot("item")
    for item, name in (3, "shield"), (4, "boost"), (2, "mine"), (1, "shot"):
        write("item", [item])
        u.cmd("joy-hold 2 up")
        u.cmd("wait 60")
        u.cmd("joy-release 2")
        now = {"shield": get("shield")[0] > 200, "boost": get("boost")[0] > 40, "mine": 0 in get("obj_t", 9, 4), "shot": max(get("life", 0, 2)) > 100}[name]
        check(name + " with the stick", now and get("item") == [0], get("item"))
        u.cmd("wait 150")
        shot(name)
        u.cmd("wait 400")
    write("shield", [0])
    write("item", [3])
    u.cmd("monitor pot 2 00 ff")
    u.cmd("wait 100")
    check("shield with the second button", get("shield")[0] > 200, get("shield"))
    u.cmd("monitor pot 2 off")
    # a shot of ours at the next one
    write("life", [0, 0])
    k = get("nxt")[0]
    write("shield", [0] * play.CRAFTS)
    write("spun", [0] * play.CRAFTS)
    write("item", [1] + [0] * (play.CRAFTS - 1))
    u.cmd("joy-hold 2 up")
    u.cmd("wait 60")
    u.cmd("joy-release 2")
    hit = [0] * play.CRAFTS
    for _ in range(60):
        hit = [max(a, b) for a, b in zip(hit, get("spun", 0, play.CRAFTS))]
        u.cmd("wait 60")
    check("the shot hits a rival", max(hit[1:]) > 0, hit)
    # a mine under us, with and without shield
    for shield in 0, 200:
        write("spun", [0])
        write("shield", [shield])
        x, y = get("pos_x", 2)[0], get("pos_y", 2)[0]
        write("obj_x", [x], 12)
        write("obj_y", [y], 12)
        write("obj_t", [0], 12)
        u.cmd("wait 60")
        if not shield:
            shot("spin")
        check("a mine under us, shield %d" % shield, (get("spun")[0] > 0) == (shield == 0), get("spun"), get("shield"))
        u.cmd("wait 1200")
    # into the sea, far away
    write("wet", [0])
    write("nxt", [k])
    place(0, 40, 8)
    u.cmd("wait 500")
    shot("sea")
    u.cmd("wait 2400")
    px, py = get("pos_x", 2)[0], get("pos_y", 2)[0]
    near = min(max(abs(px - a), abs(py - b)) for a, b in (way(i) for i in range(play.POINTS)))
    check("out of the water by itself", near < 24, px, py, "near", near)
    # turned round
    yaw = (get("yaw", 1)[0] + 128) & 255
    for name in "yaw", "course", "look":
        write(name, [0, yaw])
    u.cmd("wait 1500")
    seen = get("wrong")[0]
    shot("wrong")
    u.cmd("wait 160")
    shot("wrong2")
    check("wrong way is seen", seen >= 45, seen)
sys.exit(bad > 0)
