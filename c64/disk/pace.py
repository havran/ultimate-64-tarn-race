"""How long the C64 needs for each sector of a stream: the loops of loader.asm counted in cycles, not run. image.py puts the sectors where the head comes along just in time"""
MS = 1.05 / 985.0           # of a cycle, with the bad lines of a text screen, PAL


def unpacking(stream):
    """-> ms for each sector: from the moment when all of it is in the buffer until the next one is wanted"""
    at, cycles, out, bits, count = 0, 0, [], 0, 0

    def byte():
        nonlocal at, cycles
        if at and at % 254 == 0:
            out.append(cycles * MS)
            cycles = 0
        cycles += 30
        at += 1
        return stream[at - 1]

    def bit():
        nonlocal bits, count, cycles
        cycles += 8
        if not count:
            bits, count = byte(), 8
            cycles += 18
        count -= 1
        return bits >> count & 1

    def gamma():
        nonlocal cycles
        n = 1
        cycles += 14
        while True:
            cycles += 5
            if bit():
                return n
            n = n << 1 | bit()
            cycles += 13

    while True:
        head = [byte() for _ in range(4)]
        cycles += 100
        if head[1] == 0xff:
            break
        count, size, done = 0, head[2] | head[3] << 8, 0
        literal = True
        while True:
            if literal:
                n = gamma()
                done += n
                cycles += 20
                for _ in range(n):
                    byte()
                    cycles += 19
                new = bit()
            if new:
                high = gamma()
                if high >= 256:
                    break
                byte()
                n = gamma() + 1
                cycles += 30
            else:
                n = gamma()
            done += n
            cycles += 52 + 20.5 * n
            new = bit()
            literal = not new
        assert done == size, (done, size)
    out.append(cycles * MS)
    assert at == len(stream), (at, len(stream))
    return out
