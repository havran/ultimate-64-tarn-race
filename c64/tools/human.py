"""python3 tools/human.py [NAME | spin] [--ntsc] [--track N] [--delay S] [--preview S] [--races N]: a robot that drives like somebody who plays for the first time, to see how hard it is to stay on the road (ue2emu).
It sees only what is on the screen, reacts --delay seconds later (0.25), aims at the road --preview seconds ahead (0.7; with more it cuts the corners), presses the stick only when the direction is clearly wrong, never drifts and uses no items.
Prints how much of the time it was on the snow and in the water, how often it left the road, its time and its place. NAME: another build/NAME.prg to compare with; spin: the race on the map that turns. --idle: nobody holds the joystick at all."""
import math
import os
import sys

import emu
import robot

SCALE = 4                       # texels in one unit of px_h, way_x
WRONG, RIGHT = 8, 4             # 256 = a full turn: presses from WRONG on, lets go below RIGHT
HOLD = .12                      # a press takes at least so long


def drive(u, name, delay=.25, preview=.7, seconds=300):
    names, turns = emu.labels(name), name == "spin"
    cam = lambda at, axis: 0 if turns else at("cam_" + axis, 2)
    n = u.read(names["way_n"])[0]
    way = [(x * SCALE + 2, y * SCALE + 2) for x, y in zip(u.read(names["way_x"], n), u.read(names["way_y"], n))]
    old, stick, since = [], None, 0
    count, leaves, last, laps = [0, 0, 0], 0, 0, []
    place = 0
    while True:
        low, racers = u.read(2, 0xfe), u.read(names["px_f"], names["racers_end"] - names["px_f"])
        at = lambda n, c=1: int.from_bytes(low[names[n] - 2:names[n] - 2 + c], "little")
        of = lambda n, i=0: racers[names[n] - names["px_f"] + i]
        total = at("total") / 100 + low[names["total"] - 1] + 60 * low[names["total"]]
        state, surface = at("state"), at("surface")
        if state == 3 or total > seconds:
            if stick:
                u.cmd("joy-release 2")
            return dict(time=round(total, 2), place=at("place"), snow=round(100 * count[1] / sum(count), 1), water=round(100 * count[2] / sum(count), 1), leaves=leaves, laps=laps)
        if state == 2 and total:
            count[min(surface, 2)] += 1
            leaves += surface > 0 and last == 0
            last = surface
            if at("lap") > len(laps):
                laps.append(round(total, 1))
        old.append((total, of("px_h") * SCALE + of("px_l") / 64, of("py_h") * SCALE + of("py_l") / 64, at("yaw", 2) / 256, at("speed", 2) / 256 / 64 * 50,
                    of("nxt"), cam(at, "x"), cam(at, "y")))
        while len(old) > 1 and old[1][0] <= total - delay:
            old.pop(0)
        _, x, y, yaw, speed, nxt, cx, cy = old[0]
        # the way from here on: the farthest place that is seen, at most "preview" seconds away
        best = min((math.hypot(ax + (bx - ax) * k / 8 - x, ay + (by - ay) * k / 8 - y), i, k) for i in range(nxt - 3, nxt + 1)
                   for (ax, ay), (bx, by) in [(way[i % n], way[(i + 1) % n])] for k in range(8))
        i, k, gone, aim = best[1], best[2], 0, None
        while gone < max(40, speed * preview):
            (ax, ay), (bx, by) = way[i % n], way[(i + 1) % n]
            px, py = ax + (bx - ax) * k / 8, ay + (by - ay) * k / 8
            if turns:                   # we stand at 160, 82 of 304 x 121 points, a point is .6 of a texel high
                w = yaw * math.pi / 128
                right, up = (px - x) * math.cos(w) + (py - y) * math.sin(w), (px - x) * math.sin(w) - (py - y) * math.cos(w)
                if abs(right) > 144 or not -60 < up < 130:
                    break
            elif not (cx + 8 < px < cx + 296 and cy + 8 < py < cy + 163):
                break
            aim = px, py
            gone += math.hypot(bx - ax, by - ay) / 8
            k += 1
            if k == 8:
                i, k = i + 1, 0
        if aim is None:
            aim = way[nxt]
        off = (math.atan2(aim[0] - x, y - aim[1]) * 128 / math.pi - yaw + 128) % 256 - 128
        new = stick
        if abs(off) > WRONG:
            new = "right" if off > 0 else "left"
        elif stick and abs(off) < RIGHT:
            new = None
        if "--idle" in sys.argv:
            new = None
        if new != stick and total - since >= HOLD:
            if stick:
                u.cmd("joy-release 2")
            if new:
                u.cmd("joy-hold 2 " + new)
            stick, since = new, total
        u.cmd("wait 20")


if __name__ == "__main__":
    def of(name, kind, no):
        return kind(sys.argv[sys.argv.index(name) + 1]) if name in sys.argv else no
    name = sys.argv[1] if len(sys.argv) > 1 and not sys.argv[1].startswith("--") else "race"
    ntsc, track, delay = "--ntsc" in sys.argv, of("--track", int, 1), of("--delay", float, .25)
    preview = of("--preview", float, .7)
    if name == "spin":
        sys.path.insert(0, os.path.join(emu.ROOT, "spin"))
        import look
        machine = look.Spin(ntsc=ntsc)
    else:
        machine = emu.Ultimate(ntsc=ntsc, turbo=False, commands=False, reu=False)
    with machine as u:
        if name == "spin":
            u.go(track)
        else:
            u.run(name)
            robot.start(u, name, track)
        for race in range(of("--races", int, 1)):
            print(name, "NTSC" if ntsc else "PAL", "track", track, "delay", delay, drive(u, name, delay, preview), flush=True)
            if race + 1 < of("--races", int, 1):
                u.cmd("wait 2500"); u.cmd("joy 2 fire 100"); u.cmd("wait 1500"); u.cmd("joy 2 fire 100"); u.cmd("wait 1500")
