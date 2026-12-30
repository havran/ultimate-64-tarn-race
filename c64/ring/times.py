"""python3 ring/times.py [--ntsc] [TRACK [PICTURES]]: the cycles that each part of a picture takes in VICE (with the interrupts and what the VIC takes), and the frames for each picture"""
import collections
import sys

import play
import vice

PARTS = "main", "stepped", "seen", "moved", "shown", "made", "drawing", "drawn"

if __name__ == "__main__":
    words = [int(a) for a in sys.argv[1:] if a.isdigit()]
    track, count = (words + [1, 60][len(words):])[:2]
    works = []
    ntsc = "--ntsc" in sys.argv
    lines, wide, top = (263, 65, 251) if ntsc else (312, 63, 251)
    with play.Ring(ntsc) as v:
        v.start(track)
        n, sums, most, seen, last, steps = v.n, collections.Counter(), collections.Counter(), collections.Counter(), None, 0

        def now():
            r = vice.registers(v)
            line, frame = r[v.ids["LIN"]], v.read(n["grounds"])[0]
            return frame * lines + (line - top) % lines, r[v.ids["CYC"]]
        for k in range(count):
            t = []
            for p in PARTS:
                v.run_to(n[p])
                if p == "main":
                    v.steer(v.zp())
                t.append(now())
            v.run_to(n["main"])
            t.append(now())
            v.pc(n["main"])
            work = 0
            for a, b, p in zip(t, t[1:], PARTS):
                d = ((b[0] - a[0]) % (256 * lines)) * wide + b[1] - a[1]
                sums[p] += d
                most[p] = max(most[p], d)
                work += d if p != "made" else 0
            works.append(work)
            frames = v.read(n["grounds"])[0]
            if last is not None:
                seen[(frames - last) % 256] += 1
            last = frames
        for p in PARTS:
            print("%-8s %6d %6d" % (p, sums[p] / count, most[p]))
        w = sorted(works)
        print("work without waiting: %.0f on average, half below %d, 90 %% below %d, at most %d; room for two frames %d" % (sum(w) / count, w[count // 2], w[count * 9 // 10], w[-1], 2 * lines * wide))
        print("all      %6d" % (sum(sums.values()) / count), dict(sorted(seen.items())), "%.1f a second" % ((60 if ntsc else 50) * sum(seen.values()) / sum(a * b for a, b in seen.items())))
