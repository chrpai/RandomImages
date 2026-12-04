#!/usr/bin/env python3
"""build.py - make build/RANDIMG/, the folder that goes to LOCAL/MODULES/PFILES/RANDIMG on the board.

  python3 tools/build.py [--version N] [--strict]

Needs 64tass (https://sourceforge.net/projects/tass64/). Assembles src/RANDIMG.ASM into RANDIMG.PF, writes
PFILE.INF (title, ABI, size, CRC-32), and runs tools/mkindex.py over pictures/ansi/ (the .ANS files into IMAGES/, PICS.LST next to the PFile)."""
import argparse, os, subprocess, sys, zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "build", "RANDIMG")
MAX_PF = 4080                         # a part is 4 KB: $E010-$EFFF


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--version", default="1")
    ap.add_argument("--strict", action="store_true")
    a = ap.parse_args()
    os.makedirs(OUT, exist_ok=True)
    pf = os.path.join(OUT, "RANDIMG.PF")
    r = subprocess.run(["64tass", "-b", "-C", "-B", "-I", os.path.join(ROOT, "src"), "-o", pf,
                        os.path.join(ROOT, "src", "RANDIMG.ASM")], capture_output=True, text=True)
    sys.stdout.write(r.stdout)
    sys.stderr.write(r.stderr)
    if r.returncode:
        sys.exit("64tass failed")
    data = open(pf, "rb").read()
    if data[:2] != b"PF" or len(data) > MAX_PF:
        sys.exit("RANDIMG.PF is not a PFile or is over %d bytes (%d)" % (MAX_PF, len(data)))
    crc = zlib.crc32(data) & 0xFFFFFFFF
    with open(os.path.join(OUT, "PFILE.INF"), "w", newline="\r\n") as f:
        f.write("TITLE Random picture\nABI %d\nVERSION %s\nAUTHOR \nSIZE %d\nCRC %08X\n"
                % (data[2] | data[3] << 8, a.version, len(data), crc))
    img = os.path.join(OUT, "IMAGES")           # the pictures go to RANDIMG/IMAGES, the index next to the PFile
    args = [sys.executable, os.path.join(ROOT, "tools", "mkindex.py"), os.path.join(ROOT, "pictures", "ansi"), img]
    if a.strict:
        args.append("--strict")
    if subprocess.run(args).returncode:
        sys.exit(1)
    os.replace(os.path.join(img, "PICS.LST"), os.path.join(OUT, "PICS.LST"))
    pet = os.path.join(OUT, "PETSCII")          # the PETSCII pictures (.P40) go to RANDIMG/PETSCII, PETS.LST next to the PFile
    args = [sys.executable, os.path.join(ROOT, "tools", "mkindex.py"), os.path.join(ROOT, "pictures", "petscii"), pet,
            "--ext", "P40", "--list", "PETS.LST"]
    if a.strict:
        args.append("--strict")
    if subprocess.run(args).returncode:
        sys.exit(1)
    os.replace(os.path.join(pet, "PETS.LST"), os.path.join(OUT, "PETS.LST"))
    args = [sys.executable, os.path.join(ROOT, "tools", "mkindex.py"), os.path.join(ROOT, "pictures", "petscii"), pet,
            "--ext", "P80", "--list", "P80.LST"]        # the centered 80 column versions (tools/p40to80.py makes them)
    if a.strict:
        args.append("--strict")
    if subprocess.run(args).returncode:
        sys.exit(1)
    os.remove(os.path.join(pet, "P80.LST"))             # (the board picks .P80 or .P40 by the caller's width: one list)
    print("RANDIMG.PF: %d bytes, CRC %08X -> %s" % (len(data), crc, OUT))


main()
