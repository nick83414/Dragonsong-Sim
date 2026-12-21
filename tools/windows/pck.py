"""Write the unencrypted Godot 4.2 PCK v2 format from staged resource files."""
import hashlib
import struct


def write_pck(source, target):
    # Header: magic, format, engine, flags, data offset, reserved, file count.
    entries = []
    offset = 0
    for name in source.namelist():
        path = ("res://" + name).encode("utf-8")
        path += bytes(-len(path) % 4)
        data = source.read(name)
        digest = hashlib.md5(data, usedforsecurity=False).digest()
        entries.append(struct.pack("<I", len(path)) + path +
                       struct.pack("<QQ16sI", offset, len(data), digest, 0))
        offset += len(data) + (-len(data) % 16)
    index = b"".join(entries)
    base = (100 + len(index) + 15) & ~15
    with target.open("wb") as output:
        output.write(struct.pack("<4s5IQ64xI", b"GDPC", 2, 4, 2, 0, 0, base, len(entries)))
        output.write(index)
        output.write(bytes(base - output.tell()))
        for name in source.namelist():
            data = source.read(name)
            output.write(data)
            output.write(bytes(-len(data) % 16))
