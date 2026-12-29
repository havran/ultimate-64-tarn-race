"""What the tests in VICE share: registers and the joystick"""
import struct

import emu


def ids_of(v):
    v.send(0x83, b"\0")
    body, p, ids = v.answer(0x83)[1], 2, {}
    for _ in range(struct.unpack("<H", body[:2])[0]):
        size, number, bits, length = struct.unpack("<BBBB", body[p:p + 4])
        ids[body[p + 4:p + 4 + length].decode()] = number
        p += size + 1
    return ids


def registers(v):
    v.send(0x31, b"\0")
    body = v.answer(0x31)[1]
    out, p = {}, 2
    for _ in range(struct.unpack("<H", body[:2])[0]):
        size, number, value = struct.unpack("<BBH", body[p:p + 4])
        out[number] = value
        p += size + 1
    return out


def stick(v, value, program="race"):        # up 1, down 2, left 4, right 8, fire 16: put into the code of read_joy
    v.write(emu.labels(program)["read_joy"], (0xa9, 255 - value, 0xea))
