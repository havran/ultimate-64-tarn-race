"""python3 ring/stand.py [--ntsc] [TRACK [FRAMES]]: does the race in VICE ever stand still? The robot drives, uses what it gets, and brakes and drifts now and then"""
import random
import sys

import play

if __name__ == "__main__":
    words = [int(a) for a in sys.argv[1:] if a.isdigit()]
    track, frames = (words + [1, 5000][len(words):])[:2]
    rnd = random.Random(track)
    with play.Ring("--ntsc" in sys.argv, 10 ** 10) as v:
        v.start(track, False)
        n, last, same, most, extra = v.n, None, 0, 0, 0
        for k in range(frames):
            v.run_to(n["at_frame"])
            low = v.zp()
            now = low[n["target"]]
            same = same + 1 if now == last else 0
            most, last = max(most, same), now
            if same > 12:
                sys.exit("track %d stands still since frame %d" % (track, k - same))
            if low[n["state"]] == 3:
                break
            if k % 40 == 0:
                extra = rnd.choice((0, 0, 1, 16, 16, 2))
            v.steer(low, more=extra if k % 40 < 30 else 0)
        print("track %d: %d frames, a picture stood for %d at most; lap %d, place %d" % (track, k + 1, most + 1, low[n["lap"]], low[n["place"]]))
