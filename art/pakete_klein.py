#!/usr/bin/env python3
"""Update 173: packt die importierten Dateien (.godot/imported) dichter.
Godot packt sie in 4-KB-Häppchen, hier ist es ein einziger Block je Datei. Spart rund 20 MB je Download.
Update 214: rechnet vorher die Ecken um (netz_klein.py) und packt auch Bilder (bild_klein.py), Klänge und die Baumliste.
Aufruf im Projektordner NACH "--import" und VOR jedem Export: python3 art/pakete_klein.py
Mehrfach aufrufen schadet nicht. Fasst Godot eine Datei neu an oder wird die Baumliste neu geschrieben, muss es noch einmal laufen.
Braucht numpy und Pillow."""
import ctypes, glob, hashlib, os, struct, sys
from concurrent.futures import ThreadPoolExecutor
import bild_klein, netz_klein

Z = ctypes.CDLL("libzstd.so.1")
for name in ("ZSTD_compressBound", "ZSTD_compress", "ZSTD_decompress"):
    getattr(Z, name).restype = ctypes.c_size_t
ZSTD = 2      # Compression::MODE_ZSTD
STUFE = 19


def _pruef(n):
    if Z.ZSTD_isError(ctypes.c_size_t(n)):
        raise RuntimeError("zstd")
    return n


def aus(b, n):
    ziel = ctypes.create_string_buffer(max(n, 1))
    lang = _pruef(Z.ZSTD_decompress(ziel, ctypes.c_size_t(n), b, ctypes.c_size_t(len(b))))
    return ziel.raw[:lang]


def ein(b):
    n = Z.ZSTD_compressBound(ctypes.c_size_t(len(b)))
    ziel = ctypes.create_string_buffer(n)
    lang = _pruef(Z.ZSTD_compress(ziel, ctypes.c_size_t(n), b, ctypes.c_size_t(len(b)), STUFE))
    return ziel.raw[:lang]


def lesen(b):
    art, block, ganz = struct.unpack("<III", b[4:16])
    if b[:4] != b"RSCC" or art != ZSTD:
        return None, 0
    zahl = ganz // block + 1
    p, teile = 16 + 4 * zahl, []
    for i, s in enumerate(struct.unpack("<%dI" % zahl, b[16:p])):
        teile.append(aus(b[p:p + s], ganz % block if i == zahl - 1 else block))
        p += s
    return b"".join(teile), zahl


def packen(inhalt):
    k = ein(inhalt)
    return b"RSCC" + struct.pack("<IIII", ZSTD, len(inhalt) + 1, len(inhalt), len(k)) + k + b"RSCC"


def modell(alt):
    inhalt, zahl = lesen(alt)
    if not zahl:
        return alt
    neu = netz_klein.umrechnen(inhalt)
    return packen(neu) if zahl > 1 or neu != inhalt else alt


def klang(alt):
    """Update 214: Godot legt Klänge ungepackt ab"""
    if alt[:4] != b"RSRC":
        return alt
    neu = packen(netz_klein.ohne_magie(alt))
    return neu if len(neu) < len(alt) else alt


def baumliste(alt):
    """baeume.bin ist wie ein Modell gepackt, nur mit anderem Anfang"""
    inhalt, zahl = lesen(b"RSCC" + alt[4:])
    return alt[:4] + packen(inhalt)[4:-4] + alt[-4:] if zahl > 1 else alt


def schreiben(f, neu):
    with open(f + ".neu", "wb") as d:
        d.write(neu)
    os.replace(f + ".neu", f)


def klein(f, wie):
    """packt eine Datei neu und sagt, wie groß sie vorher und nachher ist"""
    with open(f, "rb") as d:
        alt = d.read()
    neu = wie(alt)
    if neu != alt:
        if f.startswith(".godot/"):   # Godot vergleicht die Prüfsumme und würde sonst neu importieren
            m = os.path.splitext(f)[0] + ".md5"
            with open(m) as d:
                zettel = d.read()
            a, b = hashlib.md5(alt).hexdigest(), hashlib.md5(neu).hexdigest()
            assert a in zettel, m
            schreiben(m, zettel.replace(a, b).encode())
        schreiben(f, neu)
    return len(alt), len(neu)


def main():
    for name, dateien, wie in (
            ("Modelle", sorted(glob.glob(".godot/imported/*.scn")), modell),
            ("Bilder", list(bild_klein.dateien()), bild_klein.umpacken),
            ("Klänge", sorted(glob.glob(".godot/imported/*.oggvorbisstr")), klang),
            ("Baumliste", ["baeume.bin"], baumliste)):
        if not dateien:
            sys.exit("%s: nichts gefunden, bin ich im Projektordner und ist importiert?" % name)
        with ThreadPoolExecutor() as p:
            r = list(p.map(lambda f: klein(f, wie), dateien))
        print("%s %.1f MB, vorher %.1f MB" % (name, sum(x[1] for x in r) / 1e6, sum(x[0] for x in r) / 1e6))
    for f in sorted(glob.glob("models/*.glb.import")):
        with open(f) as d:
            if "modell_import.gd" not in d.read() and "baeume" not in f:
                print("Hinweis: %s noch ohne modell_import.gd, wird größer und lädt langsamer" % f)


main()
