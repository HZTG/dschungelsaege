#!/usr/bin/env python3
"""Update 173: packt die importierten Modelle (.godot/imported/*.scn) dichter, ohne etwas am Inhalt zu ändern.
Godot packt sie in 4-KB-Häppchen, hier ist es ein einziger Block je Datei. Spart rund 20 MB je Download.
Aufruf im Projektordner NACH "--import" und VOR jedem Export: python3 art/pakete_klein.py
Mehrfach aufrufen schadet nicht. Fasst Godot ein Modell neu an, muss es noch einmal laufen."""
import ctypes, glob, hashlib, os, struct, sys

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


def main():
    vorher = nachher = 0
    for f in sorted(glob.glob(".godot/imported/*.scn")):
        with open(f, "rb") as d:
            alt = d.read()
        inhalt, zahl = lesen(alt)
        neu = alt
        if zahl > 1:
            k = ein(inhalt)
            neu = b"RSCC" + struct.pack("<IIII", ZSTD, len(inhalt) + 1, len(inhalt), len(k)) + k + b"RSCC"
            assert lesen(neu)[0] == inhalt, f
            # Godot vergleicht die Prüfsumme und würde sonst neu importieren
            m = f[:-4] + ".md5"
            with open(m) as d:
                zettel = d.read()
            a, b = hashlib.md5(alt).hexdigest(), hashlib.md5(neu).hexdigest()
            assert a in zettel, m
            for ziel, was in ((f, neu), (m, zettel.replace(a, b).encode())):
                with open(ziel + ".neu", "wb") as d:
                    d.write(was)
                os.replace(ziel + ".neu", ziel)
        vorher += len(alt)
        nachher += len(neu)
    if vorher == 0:
        sys.exit("keine importierten Modelle gefunden, bin ich im Projektordner?")
    for f in sorted(glob.glob("models/*.glb.import")):
        with open(f) as d:
            if "modell_import.gd" not in d.read() and "baeume" not in f:
                print("Hinweis: %s noch ohne modell_import.gd, wird größer und lädt langsamer" % f)
    print("Modelle %.1f MB, vorher %.1f MB" % (nachher / 1e6, vorher / 1e6))


main()
