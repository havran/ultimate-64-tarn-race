"""FFMPEG=/path/to/ffmpeg python3 ring/film.py TRACK SECONDS OUT.mp4 [--ntsc] [--sound]: a film of a race in VICE, exactly one picture for each frame of the machine. The robot of play.py drives, from the countdown
until all are in the rows behind the finish. Sound needs the machine at its real speed: VICE writes none in warp mode"""
import collections
import os
import struct
import subprocess
import sys

import play

words = [a for a in sys.argv[1:] if a[:2] != "--"]
track, seconds, out, ntsc = int(words[0]), float(words[1]), words[2], "--ntsc" in sys.argv
rate = "1022727/17095" if ntsc else "985248/19656"
TABLES = [bytes(play.PAL[i & 15][k] for i in range(256)) for k in range(3)]
sound, silent = out + ".wav", out + ".silent.mp4"
if "--sound" not in sys.argv:
    silent = out
with play.Ring(ntsc, 10 ** 10, ("-soundrecdev", "wav", "-soundrecarg", sound, "+warp") if silent != out else ()) as v:
    v.start(track, False)
    n, film, seen, before, same, behind = v.n, None, collections.Counter(), None, 0, 0
    for k in range(round(seconds * eval(rate))):
        v.run_to(n["at_frame"])             # at_text waits in a loop, there it would stop some times in a frame
        v.send(0x84, b"\1\0")
        b = v.answer(0x84)[1]
        w, h, x, y = struct.unpack("<HHHH", b[4:12])
        d = b[-w * h:]
        if not film:
            film = subprocess.Popen([os.environ.get("FFMPEG", "ffmpeg"), "-y", "-hide_banner", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % (w, h), "-framerate", rate, "-i", "-",
                                     "-vf", "crop=336:212:%d:%d,scale=1120:760:flags=neighbor,format=yuv420p" % (x - 8, y - 6), "-c:v", "libx264", "-preset", "medium", "-crf", "20", "-profile:v", "high", "-movflags", "+faststart", silent], stdin=subprocess.PIPE)
        points = bytearray(3 * w * h)
        for c in range(3):
            points[c::3] = d.translate(TABLES[c])
        film.stdin.write(points)
        low = v.zp()
        if low[n["state"]] == 2:
            now = low[n["target"]]                      # it changes with each picture
            if now != before:
                if before is not None:
                    seen[same] += 1
                before, same = now, 0
            same += 1
        else:                                           # the finish: soon the table comes, and at_frame is never called again
            behind += low[n["state"]] == 3
            if behind and low[n["rows_seen"]] > 110:
                break
        if low[n["state"]] < 3:
            v.steer(low, more=v.read(n["item"])[0] != 0 and k // 25 & 1)
    film.stdin.close()
    film.wait()
    if silent != out:                                   # both end now: the sound began when VICE was started
        v.send(0xbb)
        v.process.wait(20)
        subprocess.run([os.environ.get("FFMPEG", "ffmpeg"), "-y", "-hide_banner", "-loglevel", "error", "-i", silent, "-sseof", "%.3f" % (-(k + 1) / eval(rate)), "-i", sound, "-map", "0:v", "-map", "1:a", "-c:v", "copy",
                        "-af", "volume=10dB,alimiter=limit=0.9", "-c:a", "aac", "-b:a", "128k", "-shortest", "-movflags", "+faststart", out], check=True)
        os.remove(silent)
        os.remove(sound)
    print("frames for each picture", dict(sorted(seen.items())), "so %.1f a second" % (eval(rate) * sum(seen.values()) / sum(a * b for a, b in seen.items())))
