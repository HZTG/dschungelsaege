#!/usr/bin/env python3
"""Prüft ein gebautes Steam-Paket: listet alle Dateien und meldet, was dort nicht hinein gehört.
Aufruf: python3 art/steampaket.py build/steam/Dschungelsaege.x86_64 [liste.txt]   (geht auch mit .exe und .pck)"""
import re, struct, sys

VERBOTEN = re.compile(r"^(update|build|art|android|addons)/|(^|/)roll(3d)?\.gd|rausch\.gdshader|"
                      r"^icons/(automat|opa|pc_taverne|st_geheim|st_halle|st_rad|item_(tabak|gras|zigarette|joint|zigarre|tabakpflanze|graspflanze))\.png", re.I)


def dateien(pfad):
    """[(Name, Größe, Anfang)] aus einer .pck oder einer Spieldatei mit eingebettetem Paket (Godot 4, Format 2)"""
    d = open(pfad, "rb")
    start = 0
    if d.read(4) != b"GDPC":
        d.seek(-12, 2)
        n, marke = struct.unpack("<Q4s", d.read(12))
        assert marke == b"GDPC", "kein Godot-Paket"
        start = d.seek(-12 - n, 2)
        d.read(4)
    fmt, *_, flags, basis = struct.unpack("<IIIIIQ", d.read(28))
    assert fmt == 2, "unbekanntes Format %d" % fmt
    d.read(64)
    aus = []
    for _ in range(struct.unpack("<I", d.read(4))[0]):
        name = d.read(struct.unpack("<I", d.read(4))[0]).rstrip(b"\0").decode()
        ort, groesse = struct.unpack("<QQ", d.read(16))
        d.read(20)
        aus.append((name.removeprefix("res://"), groesse, ort + basis + (start if flags & 2 else 0)))
    return aus


if __name__ == "__main__":
    alle = sorted(dateien(sys.argv[1]))
    text = "\n".join("%9d %s" % (g, n) for n, g, _ in alle)
    if len(sys.argv) > 2:
        open(sys.argv[2], "w").write(text + "\n")
    schlecht = [n for n, *_ in alle if VERBOTEN.search(n)]
    for n in schlecht:
        print("GEHÖRT NICHT INS STEAM-PAKET:", n, "(export_presets.cfg, exclude_filter der beiden Steam-Vorlagen)")
    print("%d Dateien, %.1f MB, %s" % (len(alle), sum(g for _, g, _ in alle) / 1e6, "%d falsch" % len(schlecht) if schlecht else "alles in Ordnung"))
    sys.exit(bool(schlecht))
