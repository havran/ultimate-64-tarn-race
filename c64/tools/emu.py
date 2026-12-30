"""The two emulators of the tests. Every instance is our own: started here, on free ports of
127.0.0.1, and stopped here. A ue2emu or VICE that the user runs is not touched.

The folders are looked for in `_emulators_` beside one of the folders above the project, then where
the Linux machine c64-dev has them (/opt); the environment variables UE2EMU_DIR and VICE_DIR (the
folder with x64sc) override that.
"""
import glob
import os
import re
import shutil
import socket
import struct
import subprocess
import tempfile
import time
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EXE = ".exe" if os.name == "nt" else ""


def find(variable, pattern, program, linux):
    if os.environ.get(variable):
        return os.environ[variable]
    folder = ROOT
    while folder != os.path.dirname(folder):
        folder = os.path.dirname(folder)
        for hit in sorted(glob.glob(os.path.join(glob.escape(folder), "_emulators_", pattern)), reverse=True):
            if os.path.exists(os.path.join(hit, program)):
                return hit
    if os.path.exists(os.path.join(linux, program)):
        return linux
    raise SystemExit("%s not found: set %s" % (program, variable))


def free_port():
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


def labels(name):
    """The symbols of build/<name>.lbl that are numbers."""
    with open(os.path.join(ROOT, "build", name + ".lbl")) as f:
        return {m[1]: int(m[3], 16 if m[2] else 10) for m in re.finditer(r"^(\w+)\s*=\s*(\$?)([0-9a-f]+)\s*$", f.read(), re.M)}


def connect(port, process, seconds=60):
    end = time.time() + seconds
    while time.time() < end and process.poll() is None:
        try:
            return socket.create_connection(("127.0.0.1", port), timeout=120)
        except OSError:
            time.sleep(0.2)
    raise RuntimeError("the emulator does not answer on port %d" % port)


class Ultimate:
    """A headless ue2emu with a copy of the flash file, so no setting reaches the user's own."""

    def __init__(self, ntsc=False, turbo=False, commands=True, reu=True, flash=None):
        folder = find("UE2EMU_DIR", "ue2emu-*", "ue2emu" + EXE, "/opt/ue2emu/current")
        firmware = os.path.join(folder, "firmware")
        if not os.path.exists(firmware):                    # c64-dev: beside the program's folder
            firmware = "/opt/ue2emu/firmware"
        self.tmp = tempfile.mkdtemp(prefix="race_ue2emu_")
        self.process = None
        try:
            new = next(f for f in (os.path.join(d, "flash.bin") for d in (folder, firmware)) if os.path.exists(f))
            if not flash:
                flash = shutil.copy(new, self.tmp)
            elif not os.path.exists(flash):                 # flash: a file that stays for the next one, as after switching off
                shutil.copy(new, flash)
            rest, control = free_port(), free_port()
            self.url = "http://127.0.0.1:%d/v1/" % rest
            self.process = subprocess.Popen(
                [os.path.join(folder, "ue2emu" + EXE), "run", "--firmware", os.path.join(firmware, "update.ue2"),
                 "--flash", flash, "--roms", os.path.join(firmware, "roms"), "--net", "user",
                 "--hostfwd", "tcp:127.0.0.1:%d:80" % rest, "--control", "127.0.0.1:%d" % control, "--headless"],
                cwd=self.tmp, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            self.stream = connect(control, self.process).makefile("rw", newline="\n")
            self.boot()
            self.config("System Mode", "NTSC" if ntsc else "PAL")
            self.config("Turbo Control", "U64 Turbo Registers" if turbo else "Off")
            self.config("RAM Expansion Unit", "Enabled" if reu else "Disabled", "C64 and Cartridge Settings")
            self.config("Command Interface", "Enabled" if commands else "Disabled", "C64 and Cartridge Settings")
        except BaseException:
            self.close()
            raise

    def boot(self):
        end = time.time() + 90
        while True:
            try:
                return self.ask("GET", "info", timeout=3)
            except OSError:
                if time.time() > end or self.process.poll() is not None:
                    raise
                time.sleep(0.5)

    def __enter__(self):
        return self

    def __exit__(self, *_):
        self.close()

    def close(self):
        if self.process and self.process.poll() is None:
            self.process.terminate()
            self.process.wait(20)
        shutil.rmtree(self.tmp, ignore_errors=True)

    def ask(self, method, what, data=None, timeout=20):
        request = urllib.request.Request(self.url + what, data=data, method=method,
                                         headers={"Content-Type": "application/octet-stream"})
        with urllib.request.urlopen(request, timeout=timeout) as answer:
            return answer.read()

    def config(self, item, value, group="U64 Specific Settings"):
        self.ask("PUT", "configs/%s/%s?value=%s"
                 % (group.replace(" ", "%20"), item.replace(" ", "%20"), value.replace(" ", "%20")))

    def run(self, name):
        with open(os.path.join(ROOT, "build", name + ".prg"), "rb") as f:
            self.ask("POST", "runners:run_prg", f.read())

    def run_crt(self, name):
        with open(os.path.join(ROOT, "build", name + ".crt"), "rb") as f:
            self.ask("POST", "runners:run_crt", f.read())

    def read(self, address, count=1):
        return self.again("GET", "machine:readmem?address=%04x&length=%d" % (address, count))

    late = False

    def again(self, method, what):
        for left in (3, 2, 1, 0):       # now and then a request is never answered: ask again
            try:
                answer = self.ask(method, what, timeout=5)
                if self.late and what == "machine:resume":     # the first "pause" may still come, behind this: then the machine would stand for ever
                    self.late = False
                    self.cmd("wait 1000")
                    self.ask(method, what)
                return answer
            except TimeoutError:
                print("no answer:", what, flush=True)
                self.late |= what == "machine:pause"
                if not left:
                    raise

    def cmd(self, line):
        self.stream.write(line + "\n")
        self.stream.flush()
        while True:
            answer = self.stream.readline().strip()
            if answer == "ok":
                return
            if not answer or answer.startswith("error"):
                raise RuntimeError("%s: %s" % (line, answer or "connection closed"))

    def sid(self):
        """What was written to the registers of the SID, $d400 to $d418: the monitor knows it, the C64 cannot read them"""
        self.stream.write("monitor m io d400 d418\n")
        self.stream.flush()
        values = []
        while True:
            answer = self.stream.readline().strip()
            if answer == "ok":
                return bytes(values[:25])
            if not answer or answer.startswith("error"):
                raise RuntimeError("sid: %s" % (answer or "connection closed"))
            values += [int(v, 16) for v in answer.split(None, 1)[1].split("   ")[0].split()]


class Vice:
    """x64sc in warp mode, driven through its binary monitor."""

    def __init__(self, prg, ntsc=False, cycles=150000000, more=()):
        folder = find("VICE_DIR", os.path.join("*VICE*", "bin"), "x64sc" + EXE, "/opt/vice-mcp/current/bin")
        port = free_port()
        self.process = subprocess.Popen(
            [os.path.join(folder, "x64sc" + EXE), "-default", "-ntsc" if ntsc else "-pal", "-warp",
             *(["-minimized"] if os.name == "nt" else []), "-sounddev", "dummy", "-binarymonitor", "-binarymonitoraddress", "ip4://127.0.0.1:%d" % port,
             "-limitcycles", str(cycles), *more, *(["-cartcrt", prg] if prg.endswith(".crt") else ["-autostartprgmode", "1", prg])],
            stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        try:
            self.socket = connect(port, self.process)
        except BaseException:
            self.close()
            raise

    def __enter__(self):
        return self

    def __exit__(self, *_):
        self.close()

    def close(self):
        if self.process.poll() is None:
            self.process.terminate()
            self.process.wait(20)

    def take(self, count):
        data = b""
        while len(data) < count:
            part = self.socket.recv(count - len(data))
            if not part:
                raise RuntimeError("VICE ended (cycle limit?)")
            data += part
        return data

    def answer(self, kind):
        """The next message of this kind; others (registers, stopped, resumed) are skipped."""
        while True:
            _, _, size, what, error, number = struct.unpack("<BBIBBI", self.take(12))
            body = self.take(size)
            if error:
                raise RuntimeError("VICE monitor: command $%02x, error $%02x" % (what, error))
            if what == kind:
                return number, body

    def send(self, command, body=b""):
        self.socket.sendall(struct.pack("<BBIIB", 2, 2, len(body), 1, command) + body)

    def run_to(self, address):
        self.send(0x12, struct.pack("<HHBBBB", address, address, 1, 1, 4, 1))   # stop on execution, once: VICE goes on by itself after it
        self.answer(0x11)
        while self.answer(0x11)[0] != 0xffffffff:                               # the hit is an event
            pass
        self.answer(0x62)                                                       # only now it has stopped

    def read(self, address, count=1):
        self.send(0x01, struct.pack("<BHHBH", 0, address, address + count - 1, 0, 0))
        return self.answer(0x01)[1][2:]

    def write(self, address, data):
        self.send(0x02, struct.pack("<BHHBH", 0, address, address + len(data) - 1, 0, 0) + bytes(data))
        self.answer(0x02)
