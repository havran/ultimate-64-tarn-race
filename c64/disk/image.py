"""A D64: 35 tracks, 174,848 bytes. Files are chains of sectors with 254 bytes each; where they lie decides how fast they load"""
import os

SECTORS = [21] * 17 + [19] * 7 + [18] * 6 + [17] * 5
DIR = 18
# ms, for a drive with drive.asm and a C64 with loader.asm
TURN = 200.0
DECODE = 24                  # the GCR of a sector -> 256 bytes, and the check
SEND = 78                   # 254 bytes
STEP = 80                    # to the next track
MARGIN = 5


class Disk:
    def __init__(self, name, number="64"):
        self.data = bytearray(sum(SECTORS) * 256)
        self.free = {(t + 1, s) for t, n in enumerate(SECTORS) for s in range(n)}
        self.name, self.number, self.files = name, number, []
        self.free.remove((DIR, 0))

    def at(self, track, sector):
        return 256 * (sum(SECTORS[:track - 1]) + sector)

    def put(self, name, data, kind, tracks, work, limit):
        """-> the place of the first sector, and how long it takes to load, ms. "tracks": where it may lie, in this order; "work": how many ms the C64 needs for each sector (pace.py)"""
        chain, now, mine = [], 0.0, 0.0         # now: when the drive looks for the next sector; mine: when the C64 wants it
        pieces = [data[i:i + 254] for i in range(0, len(data), 254)] or [b""]
        work = list(work) + [0] * len(pieces)
        for t in tracks:
            if t == DIR or len(chain) == len(pieces):
                continue
            n = SECTORS[t - 1]
            long = TURN / n
            if chain:
                now += STEP
            while len(chain) < len(pieces) and any(f[0] == t for f in self.free):
                s = int(now % TURN / long) + 1  # the next one whose beginning is still to come
                while (t, s % n) not in self.free:
                    s += 1
                begin = now - now % TURN + s * long
                if chain and chain[-1][0] == t and begin - now > limit:
                    break                       # better on the next track
                self.free.remove((t, s % n))
                chain.append((t, s % n))
                now = max(begin + long + DECODE, mine) + SEND
                mine = now + work[len(chain) - 1]
                now += MARGIN
        if len(chain) < len(pieces):
            return None
        for i, (place, piece) in enumerate(zip(chain, pieces)):
            a = self.at(*place)
            self.data[a:a + 2] = bytes(chain[i + 1]) if i + 1 < len(chain) else bytes((0, len(piece) + 1))
            self.data[a + 2:a + 2 + len(piece)] = piece
        self.files.append((name, kind, chain))
        return chain[0], mine

    def add(self, name, data, kind="PRG", tracks=range(1, 36), work=()):
        """The best way of "put": when a sector is too far away on this track, it goes on on the next one"""
        best = None
        for limit in 1000, 200, 150, 100, 80, 60, 50, 40, 30, 25, 20:
            old = self.free.copy(), self.data[:], self.files[:]
            this = self.put(name, data, kind, tracks, work, limit)
            if this and (not best or this[1] < best[1] - 20):
                best = this[0], this[1], self.free, self.data, self.files
            self.free, self.data, self.files = old
        if not best:
            raise SystemExit("the disk is full: " + name)
        _, time, self.free, self.data, self.files = best
        print("%-16s %3d blocks, tracks %s, %.1f s" % (name, len(self.files[-1][2]), sorted({t for t, _ in self.files[-1][2]}), time / 1000))
        return best[0]

    def image(self):
        text = lambda s, n: s.encode("ascii").ljust(n, b"\xa0")
        places = [(DIR, (1 + 3 * i) % 18 + (3 * i // 18) if i else 1) for i in range((len(self.files) + 7) // 8)]
        for i, place in enumerate(places):
            self.free.discard(place)
            a = self.at(*place)
            sector = bytearray(256)
            sector[:2] = bytes(places[i + 1]) if i + 1 < len(places) else b"\0\xff"
            for k, (name, kind, chain) in enumerate(self.files[8 * i:8 * i + 8]):
                entry = bytes(({"SEQ": 0x81, "PRG": 0x82, "USR": 0x83}[kind], *chain[0])) + text(name, 16) + bytes(9) + len(chain).to_bytes(2, "little")
                sector[2 + 32 * k:2 + 32 * k + len(entry)] = entry
            self.data[a:a + 256] = sector
        bam = bytearray(256)
        bam[:4] = bytes((DIR, 1, 0x41, 0))
        for t, n in enumerate(SECTORS):
            bits = sum(1 << s for s in range(n) if (t + 1, s) in self.free)
            bam[4 + 4 * t:8 + 4 * t] = bytes((bits.bit_count(),)) + bits.to_bytes(3, "little")
        bam[144:171] = text(self.name, 16) + b"\xa0\xa0" + text(self.number, 2) + b"\xa02A" + b"\xa0" * 4
        self.data[self.at(DIR, 0):self.at(DIR, 0) + 256] = bam
        return bytes(self.data)
