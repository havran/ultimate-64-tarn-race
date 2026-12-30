"""python3 tools/test_restore.py [--ntsc]: RUN/STOP with a RESTORE that bounces, in VICE: in the 2D race and in the one that turns (build/tarn-race.crt) a second NMI comes each number of cycles after the first one.
The machine must always come back to the first screen. (An emulator has no contacts that bounce: on the real machine the race stood still.) Also while the table and the tracks are loaded"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
from vice import ids_of

ntsc = "--ntsc" in sys.argv
cart = emu.labels("cart")
FAR = 90                        # cycles
bad = 0


def pc(v, ids, address):
    v.send(0x32, b"\0" + (1).to_bytes(2, "little") + bytes((3, ids["PC"])) + address.to_bytes(2, "little"))
    v.answer(0x31)


def race(v, which):
    """From the first screen into a race"""
    n, ids = emu.labels(which), ids_of(v)
    v.run_to(cart["wait_line"])
    v.write(cart["chosen"], [1 if which == "spin" else 0])
    pc(v, ids, cart["start_it"])
    v.run_to(n["title"])
    v.write(n["track"], [0])
    if which == "race":
        v.write(n["cup"], [0])
    pc(v, ids, n["again"])
    for _ in range(3):
        v.run_to(n["main"])
    return n, ids


def twice(v, n, ids, cycles, where):
    """RUN/STOP is held; the first NMI is a jump to its routine, the second one comes from timer A of CIA 2"""
    code = v.read(n["stop_key"], 24)
    at = code.index(b"\xad\x01\xdc") + 3                # lda $dc01, bmi: never
    assert code[at] == 0x30, "stop_key looks different"
    v.write(n["stop_key"] + at, [0xea, 0xea])
    v.write(where, [0x78, 0xa9, 0x35, 0x85, 0x01, 0xa9, cycles, 0x8d, 0x04, 0xdd, 0xa9, 0, 0x8d, 0x05, 0xdd, 0xa9, 0x81, 0x8d, 0x0d, 0xdd, 0xa9, 0x19, 0x8d, 0x0e, 0xdd, 0x4c, n["stop_key"] & 255, n["stop_key"] >> 8])
    pc(v, ids, where)


for which, where in ("race", 0x0700), ("spin", 0x4300):
    lost = []
    for cycles in range(2, FAR, 2):
        with emu.Vice(os.path.join(emu.ROOT, "build", "tarn-race.crt"), ntsc, cycles=10 ** 9, more=["-jamaction", "1"]) as v:
            n, ids = race(v, which)
            twice(v, n, ids, cycles, where)
            v.socket.settimeout(5)
            try:
                v.run_to(cart["wait_line"])
                v.run_to(cart["wait_line"])
                if v.read(cart["launcher"], 3) != b"\xa9\0\x85":
                    lost.append(cycles)
            except (TimeoutError, RuntimeError):
                lost.append(cycles)
    bad += len(lost)
    print("ok   " if not lost else "WRONG", "NTSC" if ntsc else "PAL", which, "a second RESTORE 2 to %d cycles after the first one, the machine stands still with:" % FAR, lost or "none", flush=True)
sys.exit(bad > 0)
