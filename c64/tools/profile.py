"""python3 tools/profile.py [pictures] [--drift] [--items] [--idle | --human] [--look N] [--track N] [--seed N] [--spin]: a race in the simulator (tools/sim.c): cycles of the parts of a picture and of each routine, laps and places. --idle: nobody steers, --human: like somebody who plays for the first time. --spin: the race on the map that turns, --ring: in 3D"""
import bisect
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BUILD = os.path.join(ROOT, "build")


def symbols(name="race"):
    with open(os.path.join(BUILD, name + ".lbl")) as f:
        return {m[1]: int(m[3], 16 if m[2] else 10) for m in re.finditer(r"^(\w+)\s*=\s*(\$?)([0-9a-f]+)\s*$", f.read(), re.M)}


def simulator():
    source, sim = os.path.join(ROOT, "tools", "sim.c"), os.path.join(BUILD, "sim")
    if not os.path.exists(sim) or os.path.getmtime(sim) < os.path.getmtime(source):
        subprocess.run(["gcc", "-O2", "-w", "-o", sim, source, "-lm"], check=True)
    return sim


def arguments(name):
    return ["%s=%x" % (k, v) for k, v in symbols(name).items() if len(k) > 2 or k == "qa"]


def race(pictures=6000, look=14, drift=False, items=False, idle=False, human=False, track=1, seed=1, prg="race.prg"):
    """What the simulator prints, and the cycles a picture of each routine"""
    if prg == "spin":                           # the map that turns: a file with all of the memory for each track (spin/build.py)
        prg = os.path.join("spin", "memory_%d.bin" % track)
    if prg == "ring":                           # in 3D (ring/build.py)
        prg = os.path.join("ring", "memory_%d.bin" % track)
    program, prof = prg.split(os.sep)[0].split(".")[0], os.environ.get("PROF") or os.path.join(BUILD, ("ring" if prg.startswith("ring") else "race") + ".prof")
    names = symbols(program)
    out = subprocess.run([simulator(), os.path.join(BUILD, prg), prof, str(pictures), str(look + 128 * drift + 256 * items + 512 * idle + 1024 * human), str(track - 1 + 16 * seed)] + arguments(program), check=True, text=True, stdout=subprocess.PIPE).stdout
    places = sorted((v, k) for k, v in names.items() if k[0].islower() and v >= 0x801)
    sums = {}
    with open(prof) as f:
        for line in f:
            a, c = line.split()[:2]
            name = places[bisect.bisect(places, (int(a, 16), "~")) - 1][1]
            sums[name] = sums.get(name, 0) + float(c)
    return out, sums


if __name__ == "__main__":
    words = [int(a) for a in sys.argv[1:] if a.isdigit()]
    number = lambda name, usual: int(sys.argv[sys.argv.index(name) + 1]) if name in sys.argv else usual
    out, sums = race(prg="ring" if "--ring" in sys.argv else "spin" if "--spin" in sys.argv else "race.prg", pictures=words[0] if words and words[0] > 200 else 9000, look=number("--look", 14), drift="--drift" in sys.argv, items="--items" in sys.argv, idle="--idle" in sys.argv, human="--human" in sys.argv, track=number("--track", 1), seed=number("--seed", 1))
    print(out, end="")
    print(", ".join("%s %d" % (k, v) for k, v in sorted(sums.items(), key=lambda x: -x[1]) if v > 8))
