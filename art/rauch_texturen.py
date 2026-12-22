# Überarbeitung Zonen: gemalter Rauch und Flammen im Pixel-Mix -> textures/puff.png (2x2 Bilder), textures/flamme.png (4x1 Bilder)
# Aufruf: python3 art/rauch_texturen.py
import os
import numpy as np
from PIL import Image

ZIEL = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "textures")
rng = np.random.default_rng(7)


def puff(n=32):
    y, x = (np.mgrid[0:n, 0:n] + 0.5) / n
    h = np.zeros((n, n))      # ein Haufen weicher Ballen, jeder oben hell und unten schattig
    v = np.full((n, n), 0.7)
    dreh = rng.random() * 6
    for i in range(10):
        w = dreh + i * 0.698
        d, r = (0.0, 0.24) if i == 9 else (0.2 + 0.05 * rng.random(), 0.13 + 0.07 * rng.random())
        dx, dy = (x - 0.5 - np.cos(w) * d) / r, (y - 0.5 - np.sin(w) * d) / r
        k = np.sqrt(np.clip(1 - dx * dx - dy * dy, 0, 1)) * r
        v = np.where(k > h, 0.86 - 0.16 * dy - 0.05 * dx, v)
        h = np.maximum(h, k)
    v = np.floor(np.clip(v, 0, 1) * 14) / 14
    a = np.floor(np.clip(h / 0.17, 0, 1) ** 1.3 * 5 + 0.4) / 5
    return np.dstack([v, v, v, np.clip(a, 0, 1)])


def flamme(i, b=16, n=32):
    y, x = np.mgrid[0:n, 0:b]
    t = 1 - (y + 0.5) / n     # 0 unten .. 1 Spitze
    mitte = b / 2 + np.sin(t * 5 + i * 1.6) * 2.4 * t
    breit = 6.4 * np.sin(np.clip(t * 1.1 + 0.16, 0, 1) * np.pi) ** 0.8 * (1 - t * 0.45)
    q = 1 - np.abs(x + 0.5 - mitte) / np.maximum(breit, 0.01)
    kern = q - t * 0.45
    out = np.zeros((n, b, 4))
    for grenze, c in [(0.0, (0.86, 0.2, 0.05)), (0.24, (1.0, 0.45, 0.08)), (0.42, (1.0, 0.72, 0.2)), (0.62, (1.0, 0.92, 0.55))]:
        m = (kern if grenze else q) > grenze
        out[m] = (*c, 1.0)
    return out


def bild(a, name):
    Image.fromarray((np.clip(a, 0, 1) * 255).round().astype(np.uint8), "RGBA").save(os.path.join(ZIEL, name))


bild(np.vstack([np.hstack([puff(), puff()]), np.hstack([puff(), puff()])]), "puff.png")
bild(np.hstack([flamme(i) for i in range(4)]), "flamme.png")
