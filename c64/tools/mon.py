import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
with emu.Ultimate(turbo=False, commands=False, reu=False) as u:
    u.run("race"); u.cmd("wait 4000")
    for line in sys.argv[1:]:
        u.stream.write(line + "\n"); u.stream.flush()
        while True:
            a = u.stream.readline().strip(); print(a)
            if a == "ok" or a.startswith("error") or not a: break
