"""Windows programs and libraries, by their signatures. A driver is never among them: Windows loads it under Microsoft's signature alone.

  windows-programs.py unsigned <file or folder>...     lists those that nobody has signed yet, a line each
  windows-programs.py take <folder> <another folder>   gives the first folder's unsigned ones the signature that the same program has in the
                                                       other, and lists them
"""
import hashlib
import shutil
import struct
import sys
from pathlib import Path

SUFFIXES = {".exe", ".dll"}


def read_header(data):
    """Where the checksum stands, where the signature's entry stands, and where the signature begins: 0 for none. None for what is no program."""
    if data[:2] != b"MZ":
        return None
    start = struct.unpack_from("<I", data, 0x3C)[0]
    if data[start:start + 4] != b"PE\0\0":
        return None
    # the fifth of the header's directories is the signature's: where it begins, and its length
    is_64_bit = struct.unpack_from("<H", data, start + 24)[0] == 0x20B
    entry = start + 24 + (112 if is_64_bit else 96) + 4 * 8
    begin, length = struct.unpack_from("<II", data, entry)
    return start + 24 + 64, entry, begin if length else 0


def is_signed(path):
    with open(path, "rb") as file:
        header = read_header(file.read(4096))
    return header and header[2] > 0


def is_unsigned(path):
    with open(path, "rb") as file:
        header = read_header(file.read(4096))
    return header and header[2] == 0


def get_digest(path):
    """What a signature is made of, which leaves out the checksum and the signature: files of one digest are one program, signed or not."""
    data = path.read_bytes()
    checksum, entry, signature = read_header(data)
    program = data[:signature] if signature else data
    program += bytes(-len(program) % 8)  # as signing fills it up
    return hashlib.sha256(program[:checksum] + program[checksum + 4:entry] + program[entry + 8:]).digest()


def find(argument):
    if not argument.exists():
        sys.exit(f"{argument} is not there.")
    if argument.is_dir():
        return [x for x in sorted(argument.rglob("*")) if x.is_file() and x.suffix.lower() in SUFFIXES]
    return [argument]


def take(folder, other):
    signed = {}
    for path in filter(is_signed, find(other)):
        signed.setdefault(path.name.lower(), []).append(path)

    for path in filter(is_unsigned, find(folder)):
        for copy in signed.get(path.name.lower(), []):
            if get_digest(copy) == get_digest(path):
                shutil.copyfile(copy, path)
                yield path
                break


command, *arguments = sys.argv[1:]
paths = [Path(x) for x in arguments]
if command == "unsigned":
    print(*(x for argument in paths for x in find(argument) if is_unsigned(x)), sep="\n")
elif command == "take":
    print(*take(*paths), sep="\n")
else:
    sys.exit(__doc__)
