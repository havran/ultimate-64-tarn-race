"""python3 turn/lap.py [--ram] [--ntsc] [TRACK] [LAPS]: a robot drives over a track in ue2emu: lap times, pictures a second, how much of the way was beside the road"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import look

if __name__ == "__main__":
    track, laps = ([int(a) for a in sys.argv[1:] if a.isdigit()] + [1, 1])[:2]
    with open(os.path.join(look.emu.ROOT, "build", "turn", "track_%d.json" % track)) as f:
        t = json.load(f)
    n, rate = t["n"], 60 if "--ntsc" in sys.argv else 50
    with look.Turn(ram="--ram" in sys.argv, ntsc="--ntsc" in sys.argv, turbo=True) as u:
        u.go(track)
        u.cmd("wait 100")
        first, tiles, seen, held, shots = u.state(), {}, 0, None, 0
        while True:
            s = u.state()
            tiles[s["tile"]] = tiles.get(s["tile"], 0) + 1
            if s["lap"] < 128 and s["lap"] > seen:
                seen = s["lap"]
                print(t["name"] + ": lap %d begins after %.1f s, best %s, %.1f pictures a second" % (seen, (s["frames"] - first["frames"]) / rate, s["best"], (s["pictures"] - first["pictures"]) * rate / max(1, s["frames"] - first["frames"])), flush=True)
                if seen > laps:
                    break
            if s["frames"] - first["frames"] > rate * 60 * laps:
                print("it takes too long", s)
                break
            i = min(range(n), key=lambda k: (t["x"][k] - s["x"]) ** 2 + (t["y"][k] - s["y"]) ** 2)
            j = (i + 14) % n
            off = (math.degrees(math.atan2(t["y"][j] - s["y"], t["x"][j] - s["x"])) - s["yaw"] + 180) % 360 - 180
            want = "right" if off > 6 else "left" if off < -6 else None
            if want != held:
                look.play(u, "hold " + want if want else "free")
                held = want
            if s["frames"] // (rate * 4) > shots:
                shots += 1
                look.play(u, "shot t%d_%d" % (track, shots))
            u.cmd("wait 40")
        print(t["name"] + ": ground (0 road, 1 snow, 2 pad, 3 ramp, 6 sea): %s" % tiles)
