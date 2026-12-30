"""python3 ring/speed.py [RUNS]: the cycles of the parts of a picture in the simulator, the average of all four tracks and RUNS races on each (3): one race alone is too different from the next one"""
import collections
import concurrent.futures
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def one(job):
    track, seed = job
    text = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "profile.py"), "--ring", "1500", "--track", str(track), "--seed", str(seed)], capture_output=True, text=True, env=dict(os.environ, PROF=os.path.join(ROOT, "build", "speed_%d_%d.prof" % job))).stdout
    parts, n = collections.Counter(), 0
    for name, value in re.findall(r"(?m)^(\w+) +(\d+) on average", text):
        parts[name] += int(value)
    over = {int(k): float(v) for k, v in re.findall(r"(\d\d)k: ([\d.]+)%", text)}
    return track, parts, over


if __name__ == "__main__":
    runs = int(sys.argv[1]) if len(sys.argv) > 1 else 3
    subprocess.run([sys.executable, os.path.join(ROOT, "tools", "profile.py"), "--ring", "10"], capture_output=True)       # it builds the simulator
    jobs = [(t, s) for t in range(1, 5) for s in range(1, runs + 1)]
    with concurrent.futures.ThreadPoolExecutor(6) as pool:
        got = list(pool.map(one, jobs))
    names = list(got[0][1])
    print("track " + " ".join("%10s" % n[:10] for n in names) + "   over 30k  32k  34k")
    for t in 1, 2, 3, 4, 0:
        some = [g for g in got if t in (0, g[0])]
        print("%-5s " % (t or "all") + " ".join("%10.0f" % (sum(g[1][n] for g in some) / len(some)) for n in names) + "      " + " ".join("%4.1f" % (sum(g[2][k] for g in some) / len(some)) for k in (30, 32, 34)))
