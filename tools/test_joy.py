"""python3 tools/test_joy.py: with two players each joystick must steer its own hovercraft and nothing else (in ue2emu)."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu

label = emu.labels("race_emu")
bad = 0
with emu.Ultimate(turbo=True, reu=True) as u:
    def yaws():                 # of both; one reading, so nothing changes in between
        z = u.read(2, 250)
        at = lambda name, k: z[label[name] - 2 + k]
        y = [at("r_yaw_l", k) | at("r_yaw_h", k) << 8 for k in (0, 1)]
        return y[::-1] if at("flip", 0) else y

    for port, who in (2, 0), (1, 1):
        for side, sign in ("left", -1), ("right", 1):
            u.run("race_emu")
            u.cmd("wait 7000")
            u.cmd("joy 2 up 100")
            u.cmd("wait 200")
            u.cmd("joy 2 fire 100")
            u.cmd("wait 4300")
            before = yaws()
            u.cmd("joy-hold %d %s" % (port, side))
            u.cmd("wait 400")
            after = yaws()
            u.cmd("joy-release %d" % port)
            d = [(a - b + 32768) % 65536 - 32768 for a, b in zip(after, before)]
            ok = d[who] * sign > 1000 and abs(d[1 - who]) < 300
            bad += not ok
            print("ok   " if ok else "WRONG", "port %d %s: turned" % (port, side), d, flush=True)
sys.exit(bad > 0)
