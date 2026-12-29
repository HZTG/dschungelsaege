"""Update 214: packt die importierten Bilder für Fenster und Knöpfe dichter (von pakete_klein.py benutzt).
Godot legt jedes Bild ohne Verlust ab. Hier wird daraus WebP mit Güte 95, die Durchsichtigkeit bleibt genau gleich.
WebP mit Verlust verwischt feine bunte Linien. Ist ein Bild danach nicht nah genug am Original (unter NAH Dezibel),
bleibt es ohne Verlust und nur die Farben werden auf Schritte von STUFE gerundet, das sieht man auch vergrößert nicht.
Die Pixel-Kacheln der Welt (textures/) werden nicht angefasst, nur die Fotos dort."""
import glob, io, re, struct
import numpy as np
from PIL import Image

ORTE = ["icons/*", "ui/*", "musikanten/*", "textures/opafoto_*", "textures/camp_vorher*"]
NAH = 40.0
STUFE = 6
RGB8, RGBA8, WEBP = 4, 5, 2
KOPF = 52


def dateien():
    for ort in ORTE:
        for f in sorted(glob.glob(ort + ".import")):
            with open(f) as d:
                ziel = re.search(r'^path="res://(\S+\.ctex)"', d.read(), re.M)
            if ziel:
                yield ziel.group(1)


def _naehe(a, b):
    """wie nah zwei Bilder sind, gemessen auf hellem und dunklem Grund: durchsichtige Ecken zählen nicht"""
    a, b = a.astype(float), b.astype(float)
    d = a[..., 3:] / 255.0
    return 10 * np.log10(65025 / max(1e-9, (((a[..., :3] - b[..., :3]) * d) ** 2).sum() / max(1.0, d.sum() * 3)))


def _webp(a, format_, **wie):
    d = io.BytesIO()
    b = Image.fromarray(a)
    (b if format_ == RGBA8 else b.convert("RGB")).save(d, "WEBP", **wie)
    return d.getvalue()


def _bild(b):
    return np.asarray(Image.open(io.BytesIO(b)).convert("RGBA"))


def _klein(roh, format_):
    """ein Bild (oder eine kleinere Stufe davon) neu packen; None = lassen, wie es ist"""
    if b"VP8L" not in roh[:40]:   # schon mit Verlust gepackt, nicht noch einmal
        return None
    a = _bild(roh)
    if format_ == RGBA8 and a[..., 3].min() == 255:   # WebP ließe die Deckung weg, dann passt der Kopf nicht mehr
        return None
    if (a[..., :3] % STUFE == 0).all():   # war schon dran
        return None
    neu = _webp(a, format_, quality=95, method=4, alpha_quality=100)
    c = _bild(neu)
    if (a[..., 3] != c[..., 3]).any() or _naehe(a, c) < NAH:
        c = a.copy()
        c[..., :3] = np.round(a[..., :3] / STUFE) * STUFE   # höchstens 252
        neu = _webp(c, format_, lossless=True, quality=75, method=4, exact=True)
        assert (_bild(neu) == c).all()
    return neu if len(neu) < len(roh) else None


def umpacken(b):
    """gibt den neuen Inhalt der .ctex zurück oder den alten, wenn nichts zu holen ist"""
    art, breit, hoch, stufen, format_ = struct.unpack("<IHHII", b[36:KOPF])
    if b[:4] != b"GST2" or art != WEBP or format_ not in (RGB8, RGBA8):
        return b
    p, neu = KOPF, b[:KOPF]
    for _ in range(stufen + 1):
        n = struct.unpack("<I", b[p:p + 4])[0]
        roh = b[p + 4:p + 4 + n]
        p += 4 + n
        klein = _klein(roh, format_) or roh
        neu += struct.pack("<I", len(klein)) + klein
    return neu + b[p:]
