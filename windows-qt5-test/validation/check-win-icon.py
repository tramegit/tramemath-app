#!/usr/bin/env python3
"""Verify the actual PE MAINICON group and reconstruct an ICO for testing."""
import struct
import sys
from pathlib import Path

data = Path(sys.argv[1]).read_bytes()
pe, = struct.unpack_from('<I', data, 60)
assert data[pe:pe + 4] == b'PE\0\0'
machine, count = struct.unpack_from('<HH', data, pe + 4)
assert machine == 0x8664
optional, = struct.unpack_from('<H', data, pe + 20)
sections = [struct.unpack_from('<8sIIII', data, pe + 24 + optional + 40 * i)
            for i in range(count)]
def at(rva):
    for _, virtual_size, virtual, raw_size, raw in sections:
        if virtual <= rva < virtual + max(virtual_size, raw_size):
            return raw + rva - virtual
    raise ValueError(rva)
assert struct.unpack_from('<H', data, pe + 24)[0] == 0x20b
rva, = struct.unpack_from('<I', data, pe + 24 + 112 + 16)
base = at(rva)
resources = {}
def walk(path, offset):
    named, ids = struct.unpack_from('<HH', data, base + offset + 12)
    for i in range(named + ids):
        key, target = struct.unpack_from('<II', data, base + offset + 16 + 8 * i)
        if key >> 31:
            k = base + (key & 0x7fffffff)
            length, = struct.unpack_from('<H', data, k)
            key = data[k + 2:k + 2 + length * 2].decode('utf-16le')
        if target >> 31:
            walk(path + (key,), target & 0x7fffffff)
        else:
            address, size = struct.unpack_from('<II', data, base + target)
            resources[path + (key,)] = data[at(address):at(address) + size]
walk((), 0)
groups = [(key, val) for key, val in resources.items() if key[:2] == (14, 'MAINICON')]
assert len(groups) == 1
key, group = groups[0]
reserved, kind, count = struct.unpack_from('<HHH', group)
assert (reserved, kind, count) == (0, 1, 7)
head = bytearray(group[:6])
frames = []
offset = 6 + count * 16
for i in range(count):
    w, h, colors, reserved, planes, bpp, size, id = struct.unpack_from('<BBBBHHIH', group, 6 + 14*i)
    frame = resources[(3, id, key[2])]
    assert len(frame) == size
    hs, width, height, p, bits, compression = struct.unpack_from('<IiiHHI', frame)
    assert (hs, width, height, p, bits, compression) == (40, w or 256, (h or 256)*2, 1, 32, 0)
    head.extend(struct.pack('<BBBBHHII', w, h, colors, reserved, planes, bpp, size, offset))
    frames.append(frame)
    offset += size
    print(f'PASS embedded MAINICON {w or 256}x{h or 256}, BI_RGB, 32 bits')
if len(sys.argv) > 2:
    Path(sys.argv[2]).write_bytes(head + b''.join(frames))
