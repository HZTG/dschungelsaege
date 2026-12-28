"""Erzeugt die Online-Lieder-Bibliothek fuer Fritz: lieder/*.mid + lieder/index.json.

Update 187: nur noch eigene Melodien. Die 25 Lieder der Musikanten (art/musikanten.py) und Fritz' Shanty.
Die grossen Lieder der Band stehen fest im Spiel (art/klang/lieder.py). Aufruf: python3 art/lieder.py (braucht numpy)
"""
import glob
import json
import os
import re
import struct
import sys

HIER = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HIER, "..", "lieder")
sys.path.insert(0, HIER)
import musikanten

SHANTY = ("Holzfaeller-Shanty (Fritz)", "Fritz' eigenes Lied", 140, "D4 D4 A4-2 G4 F4 E4 D4-2 C4 D4 E4 F4 A4-2 G4-2 D4 D4 A4-2 G4 F4 E4 F4 G4 A4 G4 F4 E4 D4-4 A4 A4 C5-2 A4 G4 F4-2 G4 G4 A#4-2 G4 F4 E4-2 D4 D4 A4-2 G4 F4 E4 F4 G4 A4 E4 C4 D4-4")


NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
TPQ = 480


def parse(txt):
    """[(note|None, beats)] aus dem Text-Format."""
    out = []
    for tok in txt.split():
        nm, _, d = tok.partition("-")
        dur = float(d) if d else 1.0
        if nm == "R":
            out.append((None, dur))
            continue
        semi = NAMES[nm[0]]
        rest = nm[1:]
        if rest.startswith("#"):
            semi += 1
            rest = rest[1:]
        out.append((12 * (int(rest) + 1) + semi, dur))
    return out


def vlq(n):
    b = [n & 0x7F]
    n >>= 7
    while n:
        b.append((n & 0x7F) | 0x80)
        n >>= 7
    return bytes(reversed(b))


def takt_spur(num, den, auf):
    """Eigene Spur nur mit Taktangaben. Der Auftakt ist ein kurzer erster Takt."""
    sig = lambda n, d: b"\xff\x58\x04" + bytes([n, {1: 0, 2: 1, 4: 2, 8: 3}[d], 24, 8])
    ev = b""
    if auf:
        ev += b"\x00" + (sig(int(auf), 4) if auf == int(auf) else sig(int(auf * 2), 8))
    ev += vlq(int(auf * TPQ)) + sig(num, den) + b"\x00\xff\x2f\x00"
    return b"MTrk" + struct.pack(">I", len(ev)) + ev


def to_midi(notes, bpm, takt=(4, 4, 0)):
    ev = bytearray()
    ev += b"\x00\xff\x51\x03" + struct.pack(">I", int(60_000_000 / bpm))[1:]
    ev += b"\x00\xc0\x18"  # Nylon-Gitarre (nur Hinweis, Fritz zupft eh selbst)
    wait = 0
    for n, beats in notes:
        ticks = int(beats * TPQ)
        if n is None:
            wait += ticks
            continue
        on = max(1, int(ticks * 0.9))
        ev += vlq(wait) + bytes([0x90, n, 96])
        ev += vlq(on) + bytes([0x80, n, 0])
        wait = ticks - on
    ev += vlq(wait) + b"\xff\x2f\x00"
    return b"MThd" + struct.pack(">IHHH", 6, 1, 2, TPQ) + takt_spur(*takt) + b"MTrk" + struct.pack(">I", len(ev)) + bytes(ev)


def fname(title):
    keep = "".join(c if c.isalnum() else "_" for c in title)
    return "_".join(p for p in keep.split("_") if p) + ".mid"


def zone(nr):
    """Melodie eines Musikanten, zweimal hintereinander: [(note|None, beats)]"""
    inst, bpm, grund, leiter, takt, akk, a1, a2, b = musikanten.LIEDER[nr]
    return bpm, takt, [musikanten.ton(q, grund, leiter) for q in " ".join([a1, a2, b, a2] * 2).split() if q != "|"]


def main():
    os.makedirs(OUT, exist_ok=True)
    for f in glob.glob(os.path.join(OUT, "*.mid")):
        os.remove(f)
    open(os.path.join(OUT, ".gdignore"), "w").close()  # Godot soll die Dateien nicht importieren
    leute = re.findall(r'\t(\d+): \["\w+", "\w+", \d+, "\w*", "([^"]+)", "([^"]+)"', open(os.path.join(HIER, "..", "musikanten.gd"), encoding="utf-8").read())
    assert len(leute) == len(musikanten.LIEDER)
    index = []

    def dazu(title, kind, bpm, notes, takt):
        f = fname(title.replace("ä", "ae").replace("ö", "oe").replace("ü", "ue").replace("ß", "ss").replace("Ü", "Ue"))
        with open(os.path.join(OUT, f), "wb") as fh:
            fh.write(to_midi(notes, bpm, takt))
        index.append({"t": title, "f": f, "k": kind})

    dazu("Holzfäller-Shanty (Fritz)", SHANTY[1], SHANTY[2], parse(SHANTY[3]), (4, 4, 0))
    for nr, name, titel in leute:
        bpm, takt, notes = zone(int(nr))
        dazu(titel, name, bpm, notes, (takt, 4, 0))
    with open(os.path.join(OUT, "index.json"), "w", encoding="utf-8") as fh:
        json.dump(index, fh, ensure_ascii=False, indent=1)
    print(len(index), "Lieder ->", os.path.abspath(OUT))


if __name__ == "__main__":
    main()
