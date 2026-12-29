"""python3 tools/variant.py NAME "file: old -> new" ...: build/race_NAME.prg from a copy of the sources with other numbers, to compare with tools/human.py. Build first: python3 build.py"""
import os
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
name, build = sys.argv[1], os.path.join(ROOT, "build")
copy = os.path.join(build, "v_" + name)
os.makedirs(copy, exist_ok=True)
shutil.copytree(os.path.join(ROOT, "src"), os.path.join(copy, "src"), dirs_exist_ok=True)
if not os.path.exists(os.path.join(copy, "build")):
    os.symlink(build, os.path.join(copy, "build"))
for change in sys.argv[2:]:
    f, rest = change.split(": ", 1)
    old, new = rest.split(" -> ")
    f = os.path.join(copy, "src", f + ".asm")
    with open(f) as g:
        text = g.read()
    if text.count(old) != 1:
        sys.exit("%d times: %s" % (text.count(old), old))
    with open(f, "w") as g:
        g.write(text.replace(old, new))
out = os.path.join(build, "race_%s." % name)
subprocess.run(["64tass", "-a", "-q", "-B", os.path.join(copy, "src", "main.asm"), "-o", out + "prg", "-l", out + "lbl"], check=True)
print(out + "prg")
