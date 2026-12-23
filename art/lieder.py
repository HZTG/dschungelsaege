"""Erzeugt die Online-Lieder-Bibliothek fuer Fritz: lieder/*.mid + lieder/index.json.

Nur gemeinfreie Melodien (Volkslieder, Klassik). Format wie jukebox.gd SONGS:
"NoteOktave-Dauer", Dauer in Vierteln, R = Pause.
Aufruf: python3 art/lieder.py
"""
import json
import os
import struct

OUT = os.path.join(os.path.dirname(__file__), "..", "lieder")

SONGS = [
    ("Haenschen klein", "Volkslied", 140, "G4 E4 E4-2 F4 D4 D4-2 C4 D4 E4 F4 G4 G4 G4-2 G4 E4 E4-2 F4 D4 D4-2 C4 E4 G4 G4 C4-4"),
    ("Kuckuck, Kuckuck", "Volkslied", 120, "G4-2 E4-2 G4-2 E4-2 D4 C4 D4 C4 E4-2 C4-2 G4-2 E4-2 G4-2 E4-2 D4 E4 F4 D4 C4-4"),
    ("Twinkle Twinkle", "Volkslied", 120, "C4 C4 G4 G4 A4 A4 G4-2 F4 F4 E4 E4 D4 D4 C4-2 G4 G4 F4 F4 E4 E4 D4-2 G4 G4 F4 F4 E4 E4 D4-2 C4 C4 G4 G4 A4 A4 G4-2 F4 F4 E4 E4 D4 D4 C4-2"),
    ("Oh Susanna", "Volkslied", 160, "C4-0.5 D4-0.5 E4 G4 G4-1.5 A4-0.5 G4 E4 C4-1.5 D4-0.5 E4 E4 D4 C4 D4-3 C4-0.5 D4-0.5 E4 G4 G4-1.5 A4-0.5 G4 E4 C4-1.5 D4-0.5 E4 E4 D4 D4 C4-3"),
    ("Yankee Doodle", "Volkslied", 170, "C4 C4 D4 E4 C4 E4 D4 G3 C4 C4 D4 E4 C4-2 B3-2 C4 C4 D4 E4 F4 E4 D4 C4 B3 G3 A3 B3 C4-2 C4-2"),
    ("Row Your Boat", "Volkslied", 120, "C4-1.5 C4-1.5 C4 D4-0.5 E4-1.5 E4 D4-0.5 E4 F4-0.5 G4-3 C5-0.5 C5-0.5 C5-0.5 G4-0.5 G4-0.5 G4-0.5 E4-0.5 E4-0.5 E4-0.5 C4-0.5 C4-0.5 C4-0.5 G4 F4-0.5 E4 D4-0.5 C4-3"),
    ("Greensleeves", "Volkslied (England)", 110, "A4 C5-2 D5 E5-1.5 F5-0.5 E5 D5-2 B4 G4-1.5 A4-0.5 B4 C5-2 A4 A4-1.5 G#4-0.5 A4 B4-2 G#4 E4-2 A4 C5-2 D5 E5-1.5 F5-0.5 E5 D5-2 B4 G4-1.5 A4-0.5 B4 C5-1.5 B4-0.5 A4 G#4-1.5 F#4-0.5 G#4 A4-3"),
    ("Scarborough Fair", "Volkslied (England)", 100, "D4-2 D4 A4-2 A4 E4-1.5 F4-0.5 E4 D4-3 R-2 A4 C5-2 D5 C5-2 A4 B4 G4 A4-3 R-3 D5-2 D5 D5-2 C5 A4-2 A4 G4 E4-2 G4-2 A4 G4 E4 F4 D4 C4 D4-3"),
    ("La Cucaracha", "Volkslied (Mexiko)", 180, "C4-0.5 C4-0.5 C4-0.5 F4-1.5 A4 C4-0.5 C4-0.5 C4-0.5 F4-1.5 A4-2 R F4 F4 E4 E4 D4 D4 C4-3 C4-0.5 C4-0.5 C4-0.5 E4-1.5 G4 C4-0.5 C4-0.5 C4-0.5 E4-1.5 G4-2 R C5 D5 C5 A#4 A4 G4 F4-3"),
    ("Amazing Grace", "Volkslied", 90, "D4 G4-2 B4-0.5 G4-0.5 B4-2 A4 G4-2 E4 D4-2 D4 G4-2 B4-0.5 G4-0.5 B4-2 A4 D5-4 B4 D5-1.5 B4-0.5 D5-0.5 B4-0.5 G4-2 D4 E4-1.5 G4-0.5 G4-0.5 E4-0.5 D4-2 D4 G4-2 B4-0.5 G4-0.5 B4-2 A4 G4-4"),
    ("Jingle Bells", "Volkslied", 180, "E4 E4 E4-2 E4 E4 E4-2 E4 G4 C4-1.5 D4-0.5 E4-4 F4 F4 F4-1.5 F4-0.5 F4 E4 E4 E4-0.5 E4-0.5 E4 D4 D4 E4 D4-2 G4-2 E4 E4 E4-2 E4 E4 E4-2 E4 G4 C4-1.5 D4-0.5 E4-4 F4 F4 F4 F4 F4 E4 E4 E4-0.5 E4-0.5 G4 G4 F4 D4 C4-4"),
    ("Fuer Elise (Anfang)", "Beethoven", 130, "E5-0.5 D#5-0.5 E5-0.5 D#5-0.5 E5-0.5 B4-0.5 D5-0.5 C5-0.5 A4-1.5 C4-0.5 E4-0.5 A4-0.5 B4-1.5 E4-0.5 G#4-0.5 B4-0.5 C5-1.5 E4-0.5 E5-0.5 D#5-0.5 E5-0.5 D#5-0.5 E5-0.5 B4-0.5 D5-0.5 C5-0.5 A4-1.5 C4-0.5 E4-0.5 A4-0.5 B4-1.5 E4-0.5 C5-0.5 B4-0.5 A4-3"),
    ("In der Halle des Bergkoenigs", "Grieg", 150, "A3-0.5 B3-0.5 C4-0.5 D4-0.5 E4-0.5 C4-0.5 E4 D#4-0.5 B3-0.5 D#4 D4-0.5 A#3-0.5 D4 A3-0.5 B3-0.5 C4-0.5 D4-0.5 E4-0.5 C4-0.5 E4-0.5 A4-0.5 G4-0.5 E4-0.5 C4-0.5 E4-0.5 G4-2 A3-0.5 B3-0.5 C4-0.5 D4-0.5 E4-0.5 C4-0.5 E4 D#4-0.5 B3-0.5 D#4 D4-0.5 A#3-0.5 D4 A3-0.5 B3-0.5 C4-0.5 D4-0.5 E4-0.5 C4-0.5 E4-0.5 A4-0.5 G4-0.5 E4-0.5 C4-0.5 E4-0.5 G4-2"),
    ("Morgenstimmung", "Grieg", 100, "G4 E4 D4 C4 D4 E4 G4 E4 D4 C4 D4-0.5 E4-0.5 D4-0.5 E4-0.5 G4 E4 G4 A4 E4 A4 G4 E4 D4 C4-3"),
    ("Can-Can", "Offenbach", 180, "C4-2 D4-0.5 F4-0.5 E4-0.5 D4-0.5 G4 G4 G4-0.5 A4-0.5 E4-0.5 F4-0.5 D4 D4 D4-0.5 F4-0.5 E4-0.5 D4-0.5 C4-0.5 C5-0.5 B4-0.5 A4-0.5 G4-0.5 F4-0.5 E4-0.5 D4-0.5 C4-2 D4-0.5 F4-0.5 E4-0.5 D4-0.5 G4 G4 G4-0.5 A4-0.5 E4-0.5 F4-0.5 D4 D4 D4-0.5 F4-0.5 E4-0.5 D4-0.5 C4-0.5 G4-0.5 D4-0.5 E4-0.5 C4-2"),
    ("Schwanensee", "Tschaikowsky", 90, "E4-4 A3 B3 C4 D4 E4-1.5 C4-0.5 E4-1.5 C4-0.5 E4-1.5 A3-0.5 C4 A3 F3 C4 A3-4 R E4-4 A3 B3 C4 D4 E4-1.5 C4-0.5 E4-1.5 C4-0.5 E4-1.5 A3-0.5 C4 A3 F3 C4 A3-4"),
    ("Wiegenlied", "Brahms", 90, "E4-0.5 E4-0.5 G4-2 E4-0.5 E4-0.5 G4-2 E4-0.5 G4-0.5 C5 B4-1.5 A4-0.5 A4 G4 D4-0.5 E4-0.5 F4 D4 D4-0.5 E4-0.5 F4-2 D4-0.5 F4-0.5 B4-0.5 A4-0.5 G4 B4 C5-3"),
    ("Kleine Nachtmusik", "Mozart", 140, "G4 R-0.5 D4-0.5 G4 R-0.5 D4-0.5 G4-0.5 D4-0.5 G4-0.5 B4-0.5 D5-2 C5 R-0.5 A4-0.5 C5 R-0.5 A4-0.5 C5-0.5 A4-0.5 F#4-0.5 A4-0.5 D4-2 G4-2 G4-1.5 B4-0.5 A4-0.5 G4-0.5 G4-0.5 F#4-0.5 F#4-2 A4-1.5 C5-0.5 F#4-0.5 A4-0.5 G4-2"),
    ("Morgen kommt der Weihnachtsmann", "Volkslied", 120, "C4 C4 G4 G4 A4 A4 G4-2 F4 F4 E4 E4 D4 D4 C4-2 G4 G4 F4 F4 E4 E4 D4-2 G4 G4 F4 F4 E4 E4 D4-2"),
    ("Holzfaeller-Shanty (Fritz)", "Fritz' eigenes Lied", 140, "D4 D4 A4-2 G4 F4 E4 D4-2 C4 D4 E4 F4 A4-2 G4-2 D4 D4 A4-2 G4 F4 E4 F4 G4 A4 G4 F4 E4 D4-4 A4 A4 C5-2 A4 G4 F4-2 G4 G4 A#4-2 G4 F4 E4-2 D4 D4 A4-2 G4 F4 E4 F4 G4 A4 E4 C4 D4-4"),
]

# Takt [Zähler, Nenner, Auftakt in Vierteln], sonst 4/4 ohne Auftakt: die Band in Fritz' Lager richtet sich danach
TAKT = {"Oh Susanna": (4, 4, 1), "Row Your Boat": (6, 8, 0), "Greensleeves": (3, 4, 1), "Scarborough Fair": (3, 4, 0), "La Cucaracha": (4, 4, 1.5),
        "Amazing Grace": (3, 4, 1), "Fuer Elise (Anfang)": (3, 4, 1), "Morgenstimmung": (3, 4, 0), "Wiegenlied": (3, 4, 1)}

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


def main():
    os.makedirs(OUT, exist_ok=True)
    open(os.path.join(OUT, ".gdignore"), "w").close()  # Godot soll die Dateien nicht importieren
    index = []
    for title, kind, bpm, txt in SONGS:
        notes = parse(txt)
        assert len(notes) >= 3, title
        f = fname(title)
        with open(os.path.join(OUT, f), "wb") as fh:
            fh.write(to_midi(notes, bpm, TAKT.get(title, (4, 4, 0))))
        index.append({"t": title, "f": f, "k": kind})
    with open(os.path.join(OUT, "index.json"), "w", encoding="utf-8") as fh:
        json.dump(index, fh, ensure_ascii=False, indent=1)
    print(len(index), "Lieder ->", os.path.abspath(OUT))


if __name__ == "__main__":
    main()
