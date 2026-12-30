"""python3 tools/test_packed.py [--ntsc]: the program unpacks itself and copies its parts to their places: is all of it there when the title is seen (ue2emu)?"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
import play

L = play.LABEL
with open(os.path.join(emu.ROOT, "build", "raw_emu.prg"), "rb") as f:
    raw = bytes(2049) + f.read()[2:]
parts = (L["CHARS"] + L["CHAR_BYTES"], L["first_end"], L["CHARS"] + L["CHAR_BYTES"]), (0x1000, L["low_end"], 0x1000), (0x200, L["page_2_end"], L["page_2_from"]), \
    (L["v_end"], 0x7f8, L["page_5_from"]), (0xf000, L["high_end"], L["high_from"]), (L["SCENE"], L["title_end"], L["title_from"])
wrong = 0
with emu.Ultimate(ntsc="--ntsc" in sys.argv, turbo=True, reu=True) as u:
    play.run(u)
    for at, end, source in parts:
        have = b"".join(u.read(a, min(256, end - a)) for a in range(at, end, 256))
        bad = [at + k for k in range(end - at) if have[k] != raw[source + k]]
        print("$%04x to $%04x: %d bytes differ" % (at, end - 1, len(bad)), " ".join("%04x" % a for a in bad[:20]))
        wrong += len(bad)
print(wrong, "of", sum(e - a for a, e, _ in parts))
sys.exit(wrong > 500)           # variables, and code that changes itself
