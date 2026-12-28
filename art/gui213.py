"""Alle Fenster im Spiel (Update 213): ein Bild ui/gui_holz.png für Knöpfe, Reiter, Karten und die Baumscheibe zum Schließen. holzsb.gd färbt es ein.
Aufruf: python art/gui213.py     (Blender-Python wie menue212.py).  3 Bildpunkte = 1 Einheit im Fenster, ringsum RAND Punkte für den Schatten"""
import math, os, sys, tempfile
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
sys.argv = [sys.argv[0], "nichts"]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import menue212 as m

RAND, P = 24, 90            # Punkte Schattenrand, Punkte je Blender-Einheit
m.AUS = tempfile.mkdtemp()
HELL, KANTE = (0.80, 0.79, 0.77), (0.16, 0.13, 0.11)   # hell: die Farbe kommt erst im Spiel dazu
import random


def form(w, h, r, ab=0.17):
    """Brett mit abgeschlagenen Ecken, die Enden etwas unregelmäßig"""
    x, z = w / 2, h / 2
    k = lambda: r.uniform(0, 0.035)
    return [(-x + ab, -z), (x - ab, -z), (x - k(), -z + ab), (x - k(), 0), (x - k(), z - ab), (x - ab, z), (-x + ab, z), (-x + k(), z - ab), (-x + k(), 0), (-x + k(), -z + ab)]


def brett(name, w, h, sockel, saat):
    """h ohne Sockel. sockel 0 = eingedrückt"""
    m.neu()
    r = random.Random(saat)
    ganz = h + 0.17
    oben = 0.085 if sockel else -0.085
    m.platte(form(w, ganz if sockel else h + 0.0, r, 0.2), 0.3, (0, 0 if sockel else oben), m.farbe(KANTE), 0.0, 0, 0.6)
    if sockel:
        m.platte(form(w - 0.12, h - 0.06, r), 0.3, (0, oben - 0.14), m.maserung("s", (0.5, 0.47, 0.44), w + 0.3, h + 0.2, saat + 1, 0, 9.0, 11, 0.5), 0.03, 0, 0.3)
    m.platte(form(w - 0.12, h - 0.12, r), 0.5, (0, oben), m.maserung("h", HELL, w + 0.4, h + 0.2, saat, 2, 9.5, 11, 0.6), 0.075)
    m.bild(name, -w / 2, w / 2, -ganz / 2, ganz / 2, round(w * P))
    return Image.open(os.path.join(m.AUS, name + ".png")).convert("RGBA")


def scheibe():
    m.neu()
    m.ringe(0.8, (0, 0), 0.0, 0.4, 0.2)
    m.bild("scheibe", -0.84, 0.84, -0.84, 0.84, 156)
    return Image.open(os.path.join(m.AUS, "scheibe.png")).convert("RGBA")


def papier(w, h):
    """Blatt mit abgeschrägten Ecken, Tintenrand, unten ein kleiner Stapel, feine Fasern"""
    k = 4
    b = Image.new("RGBA", (w * k, h * k))
    d = ImageDraw.Draw(b)
    def acht(x0, y0, x1, y1, e, f):
        x0, y0, x1, y1, e = (v * k for v in (x0, y0, x1, y1, e))
        d.polygon([(x0 + e, y0), (x1 - e, y0), (x1, y0 + e), (x1, y1 - e), (x1 - e, y1), (x0 + e, y1), (x0, y1 - e), (x0, y0 + e)], fill=f)
    acht(0, 0, w, h, 30, (92, 58, 28, 255))
    acht(8, 8, w - 8, h - 8, 26, (188, 168, 130, 255))      # zweites Blatt darunter
    acht(8, 8, w - 8, h - 17, 26, (120, 86, 48, 255))
    acht(8, 8, w - 8, h - 20, 26, (255, 255, 255, 255))
    acht(11, 11, w - 11, h - 23, 25, (246, 246, 246, 255))  # helle Kante
    b = b.resize((w, h), Image.LANCZOS)
    r = np.random.default_rng(5)
    a = np.asarray(b).astype(float)
    f = Image.fromarray((r.random((h // 3, w // 14)) * 255).astype(np.uint8)).resize((w, h), Image.BILINEAR)
    g = Image.fromarray((r.random((h // 9, w // 9)) * 255).astype(np.uint8)).resize((w, h), Image.NEAREST)
    a[..., :3] *= (1 + (np.asarray(f) / 255.0 - 0.5) * 0.035 + (np.asarray(g) / 255.0 - 0.5) * 0.018)[..., None]
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def mit_schatten(i, dunkel, ab=9, weich=6):
    o = Image.new("RGBA", (i.width + 2 * RAND, i.height + 2 * RAND))
    s = Image.new("L", o.size)
    s.paste(i.getchannel("A").point(lambda v: int(v * dunkel)), (RAND + 3, RAND + ab))
    s = s.filter(ImageFilter.GaussianBlur(weich))
    o.putalpha(s)
    v = Image.new("RGBA", o.size)
    v.paste(i, (RAND, RAND))
    return Image.alpha_composite(o, v)


teile = [("knopf", mit_schatten(brett("knopf", 4.4, 1.45, True, 31), 0.45)), ("tief", mit_schatten(brett("tief", 4.4, 1.45, False, 31), 0.0)),
         ("papier", mit_schatten(papier(420, 300), 0.4)), ("scheibe", mit_schatten(scheibe(), 0.45))]
W = 512
a, y = Image.new("RGBA", (W, 1024)), 0
for n, i in teile:
    a.paste(i, (0, y))
    print('"%s": Rect2(0, %d, %d, %d)' % (n, y, i.width, i.height))
    y += i.height + 8
a = a.crop((0, 0, W, y))
# durchsichtige Punkte bekommen die Farbe ihrer Nachbarn nicht: sie sind schwarz, das ergibt am Rand den Schatten
a.save(os.path.join(m.HIER, "ui", "gui_holz.png"), optimize=True)
