"""python3 spin/lap.py [--ntsc] [--turbo] [--shots] [TRACK] [SECONDS]: a robot (tools/robot.py) drives a race on the map that turns in ue2emu: laps, places, pictures a second, ground."""
import collections
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import look
import robot

if __name__ == "__main__":
    track, seconds = ([int(a) for a in sys.argv[1:] if a.isdigit()] + [1, 300][len([a for a in sys.argv[1:] if a.isdigit()]):])[:2]
    rate = 60 if "--ntsc" in sys.argv else 50
    with look.Spin(ntsc="--ntsc" in sys.argv, turbo="--turbo" in sys.argv) as u:
        u.go(track)
        n = u.names
        begin, laps, last, rates, tiles = u.state(), [], [0, 0, 0], [], collections.Counter()

        def each(seen, low, racers):
            f, p = (u.of(k, 2, b"\0\0" + low) for k in ("frames", "pictures"))
            if seen[-1][1] != (seen[-2][1] if len(seen) > 1 else -1):
                laps.append((seen[-1][0], seen[-1][1], seen[-1][2]))
                print("lap %d at %.2f, place %d" % (seen[-1][1], seen[-1][0], seen[-1][2]), flush=True)
            if f - last[0] >= rate:
                rates.append((p - last[1]) * rate / (f - last[0]))
                last[:2] = f, p
                if "--shots" in sys.argv and len(rates) % 6 == 0:
                    u.shot("t%d_%d" % (track, len(rates) // 6))
        seen = robot.drive(u, "spin", seconds, talk=False, each=each)
        end = u.state()
        rates = rates[1:]
        print("track %d: %.2f s, place %d; pictures a second: %.1f on average, %.1f at least in a second; ground %s" % (
            track, seen[-1][0], seen[-1][2], sum(rates) / len(rates), min(rates), dict(collections.Counter(s[4] for s in seen))))
