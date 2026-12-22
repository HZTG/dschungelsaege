# Überarbeitung Zonen: gemalte Pixel-Kacheln für Rinde und Laub (Mix aus Handgemalt und Pixel, wie mix_texturen.py).
# Eine Kachel = 64 x 64 Pixel = 4 m (16 Pixel je Meter). Alle Rinden liegen nebeneinander in textures/rinden.png, alles Laub
# in textures/laube.png; das Spiel schneidet sie in Ebenen (main._ebenen). Reihenfolge = RINDE / LAUB in main.gd.
# RGB = Helligkeit und leichte Farbe (wird mit der Zonenfarbe malgenommen), A = Maske (Glut, Funkeln, Blüten).
# Alles läuft an den Rändern nahtlos weiter. Aufruf: python3 art/baum_texturen.py
import os, math
import numpy as np
from PIL import Image

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "textures")
S = 64
Y, X = np.mgrid[0:S, 0:S].astype(float)


def rausch(seed, zx, zy):
    """weiches, nahtloses Rauschen 0..1 mit zx * zy Zellen"""
    g = np.random.default_rng(seed).random((zy, zx))
    fx, fy = X * zx / S, Y * zy / S
    x0, y0 = fx.astype(int), fy.astype(int)
    u, v = fx - x0, fy - y0
    u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    a = g[y0 % zy, x0 % zx] * (1 - u) + g[y0 % zy, (x0 + 1) % zx] * u
    b = g[(y0 + 1) % zy, x0 % zx] * (1 - u) + g[(y0 + 1) % zy, (x0 + 1) % zx] * u
    return a * (1 - v) + b * v


def fuge(h, x, y):
    """Licht von links oben auf ein Höhenfeld: helle Kante hier, dunkle dort (gemaltes Relief)"""
    return np.roll(h, 1, 1) * x + np.roll(h, 1, 0) * y - h * (x + y)


def stufen(v, n=9):
    return np.round(v * n) / n


def kachel(v, warm=0.10, maske=None, lo=0.34, hi=1.0):
    v = np.clip(stufen(v), lo, hi)
    w = (v - 0.75) * warm * 2.0          # helle Stellen warm, tiefe Fugen kühl
    rgb = np.stack([v * (1 + w), v, v * (1 - w * 1.2)], -1)
    a = np.zeros((S, S)) if maske is None else np.clip(maske, 0, 1)
    return np.dstack([np.clip(rgb, 0, 1), a])


def zellen(seed, n, sx=1.0, sy=1.0):
    """Voronoi: Abstand zum nächsten Punkt, Kantenabstand, Zellen-Nummer (nahtlos)"""
    r = np.random.default_rng(seed)
    p = r.random((n, 2)) * S
    d = np.full((n, S, S), 1e9)
    for i, (px, py) in enumerate(p):
        dx = np.abs(X - px); dx = np.minimum(dx, S - dx) / sx
        dy = np.abs(Y - py); dy = np.minimum(dy, S - dy) / sy
        d[i] = np.hypot(dx, dy)
    o = np.sort(d, 0)
    return o[0], o[1] - o[0], d.argmin(0)


def zufall(seed, n):
    return np.random.default_rng(seed).random(n)


# ---------------------------------------------------------------- Rinden
def bambus():      # glatt, weiche Längsstreifen, einzelne Wachsflecken
    s = rausch(1, 16, 2) * 0.5 + rausch(2, 32, 1) * 0.5
    return kachel(0.8 + (s - 0.5) * 0.34 + (rausch(3, 5, 5) > 0.7) * 0.07, 0.06)


def platten(seed=11, n=46, sx=0.8, sy=1.9, tief=0.42):     # Kiefer: dicke Schuppenplatten mit dunklen Fugen
    d, k, i = zellen(seed, n, sx, sy)
    t = zufall(seed + 1, n)[i]
    h = np.clip(k / 2.2, 0, 1)
    v = tief + (0.72 + 0.2 * t - tief) * h + np.clip(-fuge(h, 0.5, 0.6), -0.2, 0.2) * 0.7
    return kachel(v + (rausch(seed + 2, 16, 32) - 0.5) * 0.1, 0.22)


def ringe():       # Baumfarn, Banane: umlaufende Blattnarben, Rauten
    r = Y % 8
    versatz = np.floor(Y / 8) % 2 * 4
    raute = np.abs((X + versatz) % 8 - 4) / 4
    v = 0.62 + 0.34 * (1 - r / 8) - 0.26 * (r > 6.5) - 0.2 * ((raute > 0.8) & (r > 2)) + 0.08 * (r < 1)
    return kachel(v + (rausch(21, 16, 8) - 0.5) * 0.16, 0.14)


def flecken():     # Gummibaum: glatte Haut, die in Inseln abblättert
    n = rausch(31, 5, 4) * 0.65 + rausch(32, 11, 7) * 0.35
    st = (n > 0.42) * 0.12 + (n > 0.56) * 0.13
    rand = (np.abs(n - 0.42) < 0.022) | (np.abs(n - 0.56) < 0.02)
    v = 0.66 + st - rand * 0.14
    strich = (rausch(33, 10, 32) > 0.78) & (rausch(34, 7, 9) > 0.5)
    return kachel(v - strich * 0.12, 0.1)


def furchen(seed=41, n=9, tief=0.4, welle=2.4):     # lange, wellige Längsrippen
    v = np.zeros((S, S))
    schieb = welle * np.sin(Y / S * math.tau + 0.6) + welle * 0.5 * np.sin(2 * Y / S * math.tau + 2.0) + (rausch(seed, 6, 6) - 0.5) * 5
    q = (X + schieb) / S * n
    f = q - np.floor(q)
    t = zufall(seed + 1, n)[(np.floor(q) % n).astype(int)]
    v = tief + (0.9 - tief + 0.12 * (t - 0.5)) * np.clip(np.sin(f * math.pi) * 1.5, 0, 1) ** 0.8
    v += 0.09 * (f < 0.42) - 0.08 * (f > 0.68)                                                # Licht links, Schatten rechts
    riss = (rausch(seed + 2, 12, 20) > 0.76) & (f > 0.15) & (f < 0.85)
    return kachel(v - riss * 0.18 + (rausch(seed + 3, 32, 16) - 0.5) * 0.08, 0.16)


def knorrig():     # verdrehte Stränge mit Astaugen
    q = (X + Y * 0.5 * (S / S) * 0 + 6 * np.sin(Y / S * math.tau) + 3 * np.sin(3 * Y / S * math.tau) + (rausch(51, 4, 5) - 0.5) * 12) / S * 7
    f = q - np.floor(q)
    v = 0.36 + 0.52 * np.clip(np.sin(f * math.pi) * 1.35, 0, 1) + 0.1 * (f < 0.4)
    for (cx, cy, r) in [(15, 18, 7), (46, 44, 8), (30, 58, 5)]:
        dx = np.abs(X - cx); dx = np.minimum(dx, S - dx)
        dy = np.abs(Y - cy); dy = np.minimum(dy, S - dy)
        d = np.hypot(dx, dy * 0.8)
        auge = 0.44 + 0.4 * (np.sin(d * 1.5) * 0.5 + 0.5)
        v = np.where(d < r, auge, v)
        v = np.where(d < r * 0.28, 0.34, v)
    return kachel(v + (rausch(52, 24, 24) - 0.5) * 0.1, 0.16)


def glut():        # verkohlte Platten, in den Fugen glüht es (A)
    d, k, i = zellen(61, 30, 0.9, 1.8)
    t = zufall(62, 30)[i]
    h = np.clip(k / 3.0, 0, 1)
    v = 0.5 + 0.34 * h * (0.7 + 0.5 * t) + np.clip(-fuge(h, 0.5, 0.6), -0.2, 0.2) * 0.8
    heiss = rausch(63, 4, 3)
    return kachel(v, 0.1, np.where(k < 0.9, 1.0, np.where(k < 1.9, 0.45, 0.0)) * np.clip((heiss - 0.4) * 5, 0, 1))


def kristall():    # lange Facetten, helle Kanten, Funkeln (A)
    n = 6
    q = X / S * n
    f = q - np.floor(q)
    i = np.floor(q).astype(int) % n
    hoehe = zufall(71, n)[i] * S
    b = ((Y + hoehe + (f - 0.5) * 9) % S) / S
    v = 0.62 + 0.26 * zufall(72, n * 3)[(i * 3 + np.floor(b * 3).astype(int)) % (n * 3)]
    kante = (f * S / n < 1) | (np.abs((b * 3) % 1) < 0.05)
    v = np.where(kante, 1.0, v + 0.1 * (f < 0.35))
    return kachel(v, -0.12, kante * 0.5 + (rausch(73, 32, 32) > 0.93) * 0.9)


def birke():       # helle Haut mit dunklen Querstrichen und ein paar Augen
    v = 0.9 + (rausch(81, 6, 10) - 0.5) * 0.14
    r = np.random.default_rng(82)
    for _ in range(26):
        x, y, l = r.integers(S), r.integers(S), r.integers(3, 11)
        for k in range(l):
            v[y, (x + k) % S] = 0.45
            if 1 < k < l - 2 and l > 7: v[(y + 1) % S, (x + k) % S] = 0.55
    for (cx, cy) in [(12, 40), (44, 14)]:
        d = np.hypot((X - cx) * 0.8, Y - cy)
        v = np.where(np.abs(d - 4) < 0.8, 0.5, np.where(d < 2, 0.4, v))
    return kachel(v, 0.08)


def asche():       # verkohlt, senkrecht gerissen, helle Asche liegt auf den Kanten
    q = (X + (rausch(91, 5, 8) - 0.5) * 9) / S * 8
    f = q - np.floor(q)
    quer = np.abs(((Y + zufall(92, 8)[(np.floor(q) % 8).astype(int)] * 16) % 16) / 16 - 0.5) > 0.45
    v = 0.44 + 0.34 * np.clip(np.sin(f * math.pi) * 1.4, 0, 1)
    v = np.where(quer, 0.4, v)
    v = np.where((rausch(93, 9, 14) > 0.62) & (f < 0.55), 0.96, v)
    return kachel(v, 0.0)


def gold():        # glatte, geschwungene Maserung mit Glanzadern (A)
    q = (X + 5 * np.sin(Y / S * math.tau) + (rausch(101, 4, 4) - 0.5) * 16) / S * 10
    f = q - np.floor(q)
    v = 0.68 + 0.26 * np.abs(f - 0.5) * 2
    ader = (f > 0.9) & (rausch(102, 5, 7) > 0.45)
    return kachel(np.where(ader, 1.0, v), 0.24, ader * 0.8)


def stern():       # Nachtholz: ruhige Rippen, kleine Sternpunkte leuchten (A)
    a = furchen(111, 7, 0.52, 2.0)
    r = np.random.default_rng(112)
    m = np.zeros((S, S))
    for _ in range(26):
        x, y = r.integers(S, size=2)
        m[y, x] = 1.0
        if r.random() < 0.3:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)): m[(y + dy) % S, (x + dx) % S] = 0.55
    a[..., 3] = m
    return a


def pilzstiel():   # feine Längsfasern, unten Punkte
    v = 0.86 + (rausch(121, 32, 3) - 0.5) * 0.2 + (rausch(122, 16, 2) - 0.5) * 0.14
    d, k, i = zellen(123, 40)
    return kachel(v - (d < 1.3) * 0.16, 0.08)


# ---------------------------------------------------------------- Laub
def blaetter(seed, n, lang, breit, winkel, streu, blueten=0, lo=0.46):
    """übereinander gemalte Blätter: dunkler Rand, helle Seite, Mittelrippe. winkel = Hauptrichtung"""
    r = np.random.default_rng(seed)
    v = np.full((S, S), lo) + (rausch(seed + 1, 8, 8) - 0.5) * 0.08
    m = np.zeros((S, S))
    for k in range(n):
        cx, cy = r.random(2) * S
        a = winkel + r.uniform(-streu, streu)
        l, b = lang * r.uniform(0.75, 1.25), breit * r.uniform(0.8, 1.2)
        dx = (X - cx + S / 2) % S - S / 2
        dy = (Y - cy + S / 2) % S - S / 2
        u = (dx * math.cos(a) + dy * math.sin(a)) / l
        w = (-dx * math.sin(a) + dy * math.cos(a)) / b
        form = np.abs(w) - (1 - u * u) * (1 - 0.35 * u)
        innen = (form < 0) & (np.abs(u) < 1)
        hell = lo + 0.16 + 0.34 * (k / n) + r.uniform(-0.05, 0.05)
        c = np.where(w < 0, hell + 0.07, hell - 0.06)
        c = np.where(np.abs(w) * b < 0.5, hell - 0.12, c)
        c = np.where(form > -0.3, hell - 0.17, c)
        v = np.where(innen, c, v)
        m = np.where(innen, 0, m)
    for k in range(blueten):      # Blüten: fünf Tupfen um eine Mitte
        cx, cy = r.integers(S, size=2)
        for (dx, dy) in ((0, -1), (1, 0), (0, 1), (-1, 0), (1, -1), (-1, 1), (1, 1), (-1, -1)):
            m[(cy + dy) % S, (cx + dx) % S] = 1.0 if dx * dy == 0 else 0.75
            v[(cy + dy) % S, (cx + dx) % S] = 1.0 if dx * dy == 0 else 0.86
        m[cy, cx] = 0.3; v[cy, cx] = 1.0
    return kachel(v, 0.2, m)


def laub(): return blaetter(201, 130, 5.0, 2.7, 1.2, 1.2, 9)
def nadeln(): return blaetter(211, 260, 6.0, 0.9, math.pi / 2, 0.5, 0, 0.42)
def wedel(): return blaetter(221, 120, 10.0, 1.7, math.pi / 2, 0.25, 0, 0.5)
def blueten(): return blaetter(231, 90, 4.0, 2.4, 1.0, 1.4, 62, 0.5)
def moos():        # hängendes Moos: Strähnen
    v = 0.6 + (rausch(241, 32, 4) - 0.5) * 0.5 + (rausch(242, 16, 6) - 0.5) * 0.24
    return kachel(v + (rausch(243, 6, 6) - 0.5) * 0.12, 0.16)
def wolke():       # weiche, große Tupfen
    d, k, i = zellen(251, 34)
    return kachel(0.94 - d * 0.035 + (rausch(252, 16, 16) - 0.5) * 0.06, 0.05)
def sterne():
    a = nadeln(); s = stern(); a[..., 3] = s[..., 3]; return a


RINDEN = [furchen, bambus, platten, ringe, flecken, knorrig, glut, kristall, birke, asche, gold, stern, pilzstiel]
LAUBE = [laub, nadeln, wedel, blueten, moos, wolke, kristall, sterne]


def bild(a): return Image.fromarray((np.clip(a, 0, 1) * 255).round().astype(np.uint8), "RGBA" if a.shape[2] == 4 else "RGB")


if __name__ == "__main__":
    for name, liste in (("rinden", RINDEN), ("laube", LAUBE)):
        streifen = np.concatenate([f() for f in liste], 1)
        bild(streifen).save(os.path.join(D, name + ".png"))
    # besondere Bäume, Hecke usw. (main._tree_mat) nutzen dieselbe Handschrift
    for name, f in (("laub", laub), ("rinde", furchen), ("rinde_boss", knorrig), ("rinde_gold", gold), ("kristall", kristall)):
        bild(f()[..., :3]).save(os.path.join(D, name + ".png"))
