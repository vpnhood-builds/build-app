"""Lists the Windows programs and libraries that nobody has signed yet, a line each: unsigned-programs.py <file or folder>...
A driver is never among them: Windows loads it under Microsoft's signature alone."""
import struct
import sys
from pathlib import Path

PROGRAMS = {".exe", ".dll"}


def is_unsigned(path):
    with open(path, "rb") as file:
        head = file.read(4096)
    if head[:2] != b"MZ":
        return False
    start = struct.unpack_from("<I", head, 0x3C)[0]
    if head[start:start + 4] != b"PE\0\0":
        return False
    # the fifth of the header's directories is the signature's: where it begins, and its length
    is_64_bit = struct.unpack_from("<H", head, start + 24)[0] == 0x20B
    length = struct.unpack_from("<I", head, start + 24 + (112 if is_64_bit else 96) + 4 * 8 + 4)[0]
    return length == 0


for argument in map(Path, sys.argv[1:]):
    if not argument.exists():
        sys.exit(f"{argument} is not there.")
    for path in sorted(argument.rglob("*")) if argument.is_dir() else [argument]:
        if path.is_file() and (path.suffix.lower() in PROGRAMS or not argument.is_dir()) and is_unsigned(path):
            print(path)
