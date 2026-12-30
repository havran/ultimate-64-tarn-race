"""python3 tools/look.py [--ntsc] out_folder "commands of ue2emu; ..."
Runs build/race_emu.prg in ue2emu; it begins with the title. Each command is one of the control port, or: shot NAME (a picture), read NAME (a variable), say (speed of the program)"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
import play

args = [a for a in sys.argv[1:] if a != "--ntsc"]
label = emu.labels("race_emu")
with emu.Ultimate(ntsc="--ntsc" in sys.argv, turbo=True, reu=True) as u:
    play.run(u)
    for c in args[1].split(";"):
        c = c.strip()
        if c.startswith("shot "):
            u.cmd("png " + os.path.abspath(os.path.join(args[0], c[5:] + ".png")))
        elif c.startswith("read "):
            print(c[5:], u.read(label[c[5:]], 3).hex(" "))
        elif c == "say":
            t = u.read(label["took"], 3)
            print("took %d us, pictures a second %d, late lines %d, ntsc %d" % (t[0] | t[1] << 8 | t[2] << 16, u.read(label["rate"])[0], u.read(label["slips"])[0],
                                                                                u.read(label["ntsc"])[0]))
        elif c:
            u.cmd(c)
