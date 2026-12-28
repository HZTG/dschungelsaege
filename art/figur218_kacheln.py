# Runde 218: Kachel-Streifen für shaders/figur.gdshader, 32x32 je Feld.
# Feld 0-7: Stoff-Körnung (aus textures/mix_*.png), ab Feld 8: Muster (Rot = zweite Farbe, Grün = heller, Blau = dunkler)
import os
import numpy as np
from PIL import Image
T = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "textures")
N = 32
felder = [np.full((N, N, 3), 235, np.uint8)]
for n in ("haut", "haar", "stoff", "fell", "leder", "metall", "holz_glatt"):
    felder.append(np.array(Image.open(os.path.join(T, "mix_%s.png" % n)).convert("RGB")))


def muster(fn):
    a = np.zeros((N, N, 3), np.uint8)
    for y in range(N):
        for x in range(N):
            for k, v in enumerate(fn(x, y) or (0, 0, 0)):
                a[y, x, k] = 255 if v else 0
    felder.append(a)


def bild(zeilen, abstand, versatz=True):
    h, w = len(zeilen), len(zeilen[0])
    def fn(x, y):
        r = y // abstand
        px, py = (x + (abstand // 2 if versatz and r % 2 else 0)) % abstand, y % abstand
        z = zeilen[py][px] if py < h and px < w else "."
        return (z == "X", z == "o", z == "d")
    return fn


KARO = lambda x, y: ((x % 8 < 2) != (y % 8 < 2), x % 8 < 2 and y % 8 < 2, 0)
muster(KARO)
muster(lambda x, y: (y % 8 < 4, 0, 0))                          # Ringel
muster(lambda x, y: (x % 8 < 2, 0, 0))                          # Streifen
muster(bild(["XX", "XX"], 8))                                    # Punkte
muster(lambda x, y: ((y + abs(x % 8 - 4)) % 8 < 3, 0, 0))        # Zickzack
rng = np.random.RandomState(7)
r = rng.rand(8, 8)
g = np.array([[(r[y % 8][x % 8] + r[(y + 1) % 8][x % 8] + r[y % 8][(x + 1) % 8]) / 3 for x in range(8)] for y in range(8)])
muster(lambda x, y: (g[y // 4][x // 4] > 0.56, 0, g[y // 4][x // 4] < 0.4))  # Tarnflecken
muster(lambda x, y: (abs(x % 16 - 8) + abs(y % 16 - 8) < 6, (x % 16 + y % 16) % 16 == 0 or (x % 16 - y % 16) == 0, 0))  # Rauten
muster(bild([".XX.XX.", "XXXXXXX", "XXoooXX", ".XoooX.", "XXoooXX", "XXXXXXX", ".XX.XX."], 16))  # Blumen
muster(bild(["...X...", "...X...", "XXXXXXX", ".XXXXX.", "..XXX..", ".XX.XX.", ".X...X."], 16))  # Sterne
muster(bild([".XX.XX.", "XoXXXXX", "XXXXXXX", ".XXXXX.", "..XXX..", "...X..."], 16))  # Herzen
muster(bild(["....XX.", "..XXXXX", ".XXXdXX", "XXXdXX.", "XXdXXX.", "XdXXX..", "dXX...."], 16))  # Blätter
Image.fromarray(np.concatenate(felder, 1)).save(os.path.join(T, "figur_kacheln.png"))
print(len(felder), "Felder")
