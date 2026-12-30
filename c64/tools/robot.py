"""A robot that drives with the joystick, for the tests: it looks at the way in the memory"""
import math

import emu


def start(u, name="race", track=1):
    """From the title to the countdown. track 5: the cup"""
    names = emu.labels(name)
    u.cmd("wait 3500")
    for _ in range(track - 1):
        u.cmd("joy 2 right 100")
        u.cmd("wait 900")
    u.cmd("joy 2 fire 100")
    while u.read(names["state"])[0] != 1:
        u.cmd("wait 300")


def drive(u, name, seconds, talk=True, each=None, items=True):
    """For so many seconds of the race, or until its end. Returns what was seen: a list of (time, lap, place, speed, surface)"""
    names = emu.labels(name)
    n = u.read(names["way_n"])[0]
    xs, ys = u.read(names["way_x"], n), u.read(names["way_y"], n)
    seen, stick = [], None
    while True:
        low, racers = u.read(2, 0xfe), u.read(names["px_f"], names["racers_end"] - names["px_f"])
        at = lambda n, c=1: int.from_bytes(low[names[n] - 2:names[n] - 2 + c], "little")
        of = lambda n, i=0: racers[names[n] - names["px_f"] + i]
        state, total = at("state"), at("total") / 100 + at("total", 3) // 256 % 256 + 60 * low[names["total"]]
        x, y, n = of("px_h"), of("py_h"), of("nxt")
        dx, dy = xs[n] - x, ys[n] - y
        if math.hypot(dx, dy) < 14:
            n = (n + 1) % len(xs)
            dx, dy = xs[n] - x, ys[n] - y
        want = math.atan2(dx, -dy) * 128 / math.pi
        off = (want - (at("yaw", 2) >> 8) - at("turn", 2) / 64 + (1024 if at("turn", 2) > 32767 else 0) + 128) % 256 - 128
        new = "right" if off > 5 else "left" if off < -5 else "up" if items and of("item") and len(seen) % 8 == 0 else None
        if new != stick:
            if stick:
                u.cmd("joy-release 2")
            if new:
                u.cmd("joy-hold 2 " + new)
            stick = new
        seen.append((round(total, 2), at("lap"), at("place"), at("speed", 2) >> 8, at("surface")))
        if each:
            each(seen, low, racers)
        if talk and len(seen) % 40 == 0:
            print(seen[-1], flush=True)
        if state == 3 or total > seconds:
            if stick:
                u.cmd("joy-release 2")
            return seen
        u.cmd("wait 40")
