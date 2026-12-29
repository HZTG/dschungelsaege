"""Runde 214: reiche Fenster. Geschnitzte Rahmen mit Maserung (ui/fenster_0..4.png, fensterblatt.gd), Zierstücke für oben (ui/fenster_zier.png)
und Nieten mit Rille auf den Knöpfen (ui/gui_holz.png). Alles ist ein Höhenbild, das von links oben beleuchtet wird. 2 Punkte = 1 Einheit.
Aufruf: python art/fenster214.py            Knöpfe nur nach einem neuen art/gui213.py: python art/fenster214.py knoepfe"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw

UI = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "ui")
M, K, B = 64, 256, 40           # Ecke, Kachel in der Mitte, Rahmenbreite
N = M + K + M
rng = np.random.default_rng(214)


def weich(h, r):
    n = int(r * 3) + 1
    k = np.exp(-(np.arange(-n, n + 1) / r) ** 2 / 2)
    h = np.pad(h.astype(float), n, "edge")
    for a in (0, 1):
        h = np.apply_along_axis(np.convolve, a, h, k / k.sum(), "valid")
    return h


def licht(h, kraft=1.0):
    gy, gx = np.gradient(h)
    nx, ny, nz = -gx * kraft, -gy * kraft, 1.0
    l = np.sqrt(nx ** 2 + ny ** 2 + 1)
    d = (nx * -0.45 + ny * -0.62 + nz * 0.64) / l
    glanz = np.clip((nx * -0.3 + ny * -0.45 + nz * 0.84) / l, 0, 1) ** 24
    return 0.42 + 0.92 * np.clip(d, 0, 1), glanz


def grob(a, k=4):
    return np.repeat(np.repeat(a[::k, ::k], k, 0), k, 1)


def maser(w, h, dicht, saat, knoten=1):
    """Fließende Holzlinien, waagerecht nahtlos, in groben Punkten"""
    r = np.random.default_rng(saat)
    y, x = np.mgrid[0:h, 0:w].astype(float)
    f = y * dicht + 1.1 * np.sin(x * 2 * np.pi / w + r.uniform(0, 6)) + 0.5 * np.sin(x * 6 * np.pi / w + y * 0.08 + r.uniform(0, 6))
    for _ in range(knoten):
        kx, ky = r.uniform(0.25, 0.75) * w, r.uniform(0.35, 0.65) * h
        d2 = ((x - kx) / 34) ** 2 + ((y - ky) / 13) ** 2
        f += np.sign(y - ky + 0.01) * 4.0 * np.exp(-d2)
        f = np.where(d2 < 0.09, 1.2, f)
    s = np.sin(f)
    return grob(np.where(s > 0.86, 0.74, np.where(s > 0.5, 0.88, np.where(s < -0.8, 1.1, 1.0))))


def ab(c, q=1.0):
    return np.array(c, float)[None, None] * q


# ---------------------------------------------------------------- Mitte: (Höhe, Farbe), muss kacheln. Bleibt dunkel und ruhig, darauf steht helle Schrift

def mitte(i):
    y, x = np.mgrid[0:K, 0:K].astype(float)
    h = np.zeros((K, K))
    if i == 0:      # vier Bretter mit Maserung, Fugen und Nägeln
        c = np.zeros((K, K, 3))
        for b in range(4):
            c[b * 64:b * 64 + 64] = ab([(0.335, 0.205, 0.108), (0.3, 0.18, 0.092), (0.35, 0.215, 0.115), (0.315, 0.19, 0.1)][b]) * maser(K, 64, 0.33, 30 + b, 1 + b % 2)[..., None]
        h = -7.0 * np.exp(-((y % 64) - 0) ** 2 / 5.0) - 7.0 * np.exp(-((y % 64) - 63.9) ** 2 / 5.0)
        for b, nx in enumerate((40, 168, 96, 224)):
            for dy in (14, 50):
                d = np.hypot(x - nx, y - b * 64 - dy)
                h += np.where(d < 4.5, np.sqrt(np.clip(20 - d * d, 0, 99)) * 0.6, 0)
                c[d < 4.5] = (0.2, 0.17, 0.15)
        return h, c
    if i == 1:      # Bambus-Rohre
        r = x % 32
        h = np.sqrt(np.clip(16.0 ** 2 - (r - 16) ** 2, 0, 999)) * 0.8
        n = (y - (x // 32) * 52) % 128
        h += 3.0 * np.exp(-(n - 6) ** 2 / 8) - 3.0 * np.exp(-(n - 12) ** 2 / 5)
        c = ab((0.2, 0.275, 0.11)) * (1 + 0.07 * np.sin((x // 32) * 2.4))[..., None] * grob(1 + 0.08 * (rng.random((K, K)) - 0.5))[..., None]
        return h, c
    if i == 2:      # Steinquader mit Moos in den Fugen
        z = y // 64
        qx = (x + z * 64) % 128
        rand = np.minimum(np.minimum(qx, 128 - qx), np.minimum(y % 64, 64 - y % 64))
        h = np.minimum(rand, 7.0) * 1.1 + weich(np.tile(grob(rng.random((K, K)), 8) * 2.2, 1), 2)
        ton = 1 + 0.1 * np.sin(z * 2.1 + ((x + z * 64) // 128) * 1.7)
        c = ab((0.235, 0.262, 0.3)) * ton[..., None] * grob(1 + 0.12 * (rng.random((K, K)) - 0.5))[..., None]
        moos = (rand < 5) & (grob(rng.random((K, K))) < 0.5)
        c[moos] = (0.17, 0.27, 0.14)
        return h, c
    if i == 3:      # Tempelplatten mit Mäander
        px, py = x % 64, y % 64
        r = np.maximum(abs(px - 32), abs(py - 32))
        rille = ((abs(r - 21) < 2.2) & ~((py > 32) & (px > 40))) | ((abs(r - 11) < 2.2) & ~((py < 32) & (px < 26)))
        h = np.minimum(np.minimum(np.minimum(px, 64 - px), np.minimum(py, 64 - py)), 4.0) * 1.3 - 2.6 * weich(rille * 1.0, 0.8)
        c = ab((0.075, 0.2, 0.19)) * (1 + 0.05 * (((x // 64 + y // 64) % 2) * 2 - 1))[..., None] * grob(1 + 0.12 * (rng.random((K, K)) - 0.5))[..., None]
        return h, c
    a, b = (x + y) % 64, (x - y) % 64     # Samt mit Steppnaht und Goldknöpfen
    h = 9.0 * np.sqrt(np.sin(a / 64 * np.pi) * np.sin(b / 64 * np.pi) + 0.001)
    c = ab((0.36, 0.06, 0.1)) * np.ones((K, K, 1))
    d = np.hypot(np.minimum(a, 64 - a), np.minimum(b, 64 - b))
    knopf = d < 7
    h = np.where(knopf, 6 + np.sqrt(np.clip(49 - d * d, 0, 99)) * 0.5, h)
    c[knopf] = (0.95, 0.72, 0.26)
    return h, c


# ---------------------------------------------------------------- Rahmen: t = Punkte vom Außenrand (0-40), l = Punkte am Rand entlang (Muster alle 64)

def profil(t):
    """Leiste mit runder Außenkante, vertieftem Band und kleinem Wulst innen"""
    return np.interp(t, [0, 3, 8, 11, 13, 15, 29, 31, 33, 36, 39, 40], [0, 3, 9, 9.5, 9, 5.5, 5.5, 9, 9.8, 9, 3, 0])


def band(i, t, l):
    """Schnitzerei im Band (t 15 bis 29): (Höhe, Maske für die zweite Farbe)"""
    q, s = t - 22.0, l % 64
    w = 2 * np.pi * s / 64
    if i == 0:      # Ranke mit Blättern
        stiel = np.exp(-((q - 3.2 * np.sin(w)) / 1.5) ** 2)
        h = 3.4 * stiel
        blatt = np.zeros_like(h)
        for m, o in ((16, -3.0), (48, 3.0)):
            for dx in (-9, 9):
                u, v = (s - m - dx), (q - o - (0.18 * dx * (1 if o < 0 else -1)))
                r = (u / 8.0) ** 2 + (v / 3.6) ** 2
                e = np.clip(1 - r, 0, 1)
                h = np.maximum(h, 4.6 * np.sqrt(e) - 1.4 * np.exp(-(v / 0.8) ** 2) * (e > 0))
                blatt = np.maximum(blatt, e > 0.02)
        return h, blatt
    if i == 2:      # eingemeißelte Rauten und Striche
        r = abs((s % 32) - 16) / 11 + abs(q) / 6.5
        return 4.0 * np.clip(1 - r, 0, 0.45) * 2, r < 1
    if i == 3:      # Stufenfries mit Jade
        st = abs((s % 32) - 16)
        m = (q < 6) & (q > -6) & (st < np.floor((q + 7) / 4) * 4 + 3)
        return 3.6 * weich(m * 1.0, 0.8), m
    if i == 4:      # Perlen und Voluten
        d = np.hypot((s % 32) - 16, q)
        h = 5.0 * np.sqrt(np.clip(1 - (d / 6.2) ** 2, 0, 1))
        e = np.hypot(((s + 16) % 32) - 16, q * 1.4)
        return np.maximum(h, 2.6 * (abs(e - 5) < 1.6)), d < 6.2
    return np.zeros_like(q), np.zeros_like(q)


FARBE = [((0.4, 0.235, 0.115), (0.52, 0.33, 0.14)), ((0.66, 0.68, 0.33), (0.6, 0.45, 0.24)), ((0.47, 0.51, 0.55), (0.36, 0.49, 0.3)),
         ((0.62, 0.51, 0.33), (0.2, 0.66, 0.54)), ((0.92, 0.68, 0.24), (1.0, 0.86, 0.5))]
NIETE = [(0.93, 0.7, 0.28), (0.8, 0.62, 0.34), (0.66, 0.71, 0.75), (0.26, 0.82, 0.68), (0.82, 0.12, 0.2)]


def fenster(i):
    y, x = np.mgrid[0:N, 0:N].astype(float) + 0.5
    dx, dy = np.minimum(x, N - x), np.minimum(y, N - y)
    waag = dy <= dx
    schraeg = (dx + dy - 14.0) / 1.414          # abgeschlagene Ecke
    t = np.minimum(np.minimum(dx, dy), schraeg)
    l = np.where(waag, x, y) - M
    mh, mc = mitte(i)
    idx = lambda v: ((v - M).astype(int)) % K
    h, c = mh[idx(y), idx(x)] * 0.75, mc[idx(y), idx(x)].copy()
    rand = t < B
    if i == 1:      # ein dickes Rohr mit Knoten, an den Ecken mit Seil verschnürt
        ph = np.sqrt(np.clip(20.0 ** 2 - (t - 20) ** 2, 0, 999)) * 0.85
        n = (l + 32) % 128
        ph = ph + 2.6 * np.exp(-(n - 58) ** 2 / 10) - 2.6 * np.exp(-(n - 65) ** 2 / 6)
        bm = np.zeros_like(t)
    else:
        bh, bm = band(i, t, l)
        im = (t > 15) & (t < 29)
        ph, bm = profil(t) + np.where(im, bh, 0), bm * im
    g = maser(N, N, 0.42, 70 + i, 0)
    korn = np.where(waag, g, g.T) if i == 0 else grob(1 + 0.14 * (rng.random((N, N)) - 0.5)) if i != 4 else np.ones((N, N))
    fc = ab(FARBE[i][0]) * korn[..., None]
    fc = np.where(bm[..., None] > 0, ab(FARBE[i][1]) * (0.5 + 0.5 * korn[..., None]), fc)
    # Gehrung in den Ecken
    ph = ph - 2.0 * np.exp(-((dx - dy) / 1.6) ** 2) * (np.maximum(dx, dy) < B)
    h, c = np.where(rand, ph + 6, h), np.where(rand[..., None], fc, c)
    # Eckstück: Baumscheibe, Kordel, Steinrose, Jade, Siegel
    d = np.hypot(dx - 30, dy - 30)
    wi = np.arctan2(dy - 30, dx - 30)
    rad = 25 + (1.3 * np.cos(wi * 8) if i != 1 else 0)
    e = d < rad
    eh = 13 + 5.0 * np.sqrt(np.clip(1 - (d / rad) ** 2, 0, 1))
    if i == 0:
        eh = eh + 1.3 * np.cos(d * 1.45) * (d > 9)
        ec = np.where((np.cos(d * 1.45) > 0)[..., None], ab((0.72, 0.49, 0.24)), ab((0.56, 0.35, 0.16)))
        ec = np.where((d > 21)[..., None], ab((0.27, 0.155, 0.075)), ec)
    elif i == 1:
        eh = eh + 2.4 * abs(np.sin((dx - dy) * 0.33))
        ec = ab((0.74, 0.58, 0.33)) * np.ones((N, N, 1))
    else:
        eh = eh + 1.8 * np.cos(wi * 8) * ((d > 9) & (d < 21))
        ec = np.where(((d > 9) & (d < 21))[..., None], ab(FARBE[i][1]) * 0.95, ab(FARBE[i][0]))
    nk = d < 8
    eh = np.where(nk, 19 + np.sqrt(np.clip(64 - d * d, 0, 99)) * 0.75, eh)
    ec = np.where(nk[..., None], ab(NIETE[i]), ec)
    aussen = t > 0
    h, c = np.where(e & aussen, eh, h), np.where((e & aussen)[..., None], ec, c)
    li, gl = licht(weich(h, 0.7), 0.55 if i != 4 else 0.7)
    metall = (e & nk) | (rand & (i == 4))
    ruhig = np.where(rand | e, 1.0, 0.0)
    li = np.where(ruhig > 0, li, 1 + (li - 1) * 0.75)
    aus = c * li[..., None] + (gl * np.where(metall, 0.4, 0.09 * ruhig))[..., None] * np.array([1, 0.93, 0.75])
    # Schatten vom Rahmen nach innen, Fassung um das Eckstück, dunkler Umriss
    innen = np.clip((t - B) / 20.0, 0, 1)
    aus *= np.where(rand | e, 1.0, 0.55 + 0.45 * np.sqrt(innen))[..., None]
    aus *= np.where(e, 1.0, np.clip((d - rad) / 5.0, 0.45, 1))[..., None]
    aus *= np.clip(t / 3.5, 0.18, 1)[..., None]
    a = np.clip(t + 0.5, 0, 1)
    return Image.fromarray((np.clip(np.dstack([aus, a]), 0, 1) * 255).astype(np.uint8), "RGBA")


# ---------------------------------------------------------------- Zierstücke: Brettchen mit Blättern und einem Zeichen, sitzt oben auf dem Rahmen

ZW, ZH, S = 224, 88, 4
ZEICHEN = ["blatt", "axt", "note", "muenze", "buch", "pfote", "stern", "rad"]


def zeichen(name):
    """Maske, Mitte bei (0, 0), Radius etwa 1"""
    im = Image.new("L", (ZW * S, ZH * S))
    d = ImageDraw.Draw(im)
    r = 25 * S
    P = lambda pts: [(ZW * S / 2 + px * r, ZH * S * 0.5 + py * r) for px, py in pts]
    kr = lambda x, y, q, f=255: d.ellipse([*P([(x - q, y - q)])[0], *P([(x + q, y + q)])[0]], fill=f)
    if name == "blatt":
        d.polygon(P([(v * 0.62 * np.sin(k / 12 * np.pi) ** 0.8, 0.62 - 1.55 * k / 12) for v in (1, -1) for k in (range(13) if v > 0 else range(12, -1, -1))]), fill=255)
        d.line(P([(0, -0.7), (0, 0.95)]), fill=110, width=int(0.09 * r))
        for z in (-0.35, 0.0, 0.35):
            for v in (1, -1):
                d.line(P([(0, z + 0.12), (0.4 * v, z - 0.18)]), fill=110, width=int(0.07 * r))
    elif name == "axt":
        for v in (1, -1):
            d.line(P([(-0.62 * v, 0.8), (0.5 * v, -0.62)]), fill=255, width=int(0.17 * r))
            d.polygon(P([(0.22 * v, -0.62), (0.62 * v, -0.98), (0.98 * v, -0.5), (0.86 * v, -0.02), (0.52 * v, -0.28)]), fill=255)
    elif name == "note":
        kr(-0.5, 0.55, 0.27); kr(0.45, 0.4, 0.27)
        d.line(P([(-0.28, 0.55), (-0.28, -0.7)]), fill=255, width=int(0.13 * r))
        d.line(P([(0.66, 0.4), (0.66, -0.88)]), fill=255, width=int(0.13 * r))
        d.polygon(P([(-0.34, -0.78), (0.72, -0.98), (0.72, -0.6), (-0.34, -0.4)]), fill=255)
    elif name == "muenze":
        kr(0, 0, 0.88); kr(0, 0, 0.7, 90); kr(0, 0, 0.6, 200)
        d.polygon(P([(0, -0.45), (0.3, 0), (0, 0.45), (-0.3, 0)]), fill=60)
    elif name == "buch":
        for v in (1, -1):
            d.polygon(P([(0.05 * v, -0.55), (0.5 * v, -0.72), (0.95 * v, -0.6), (0.95 * v, 0.5), (0.5 * v, 0.42), (0.05 * v, 0.66)]), fill=255)
            for z in (-0.3, 0.0, 0.3):
                d.line(P([(0.22 * v, z), (0.76 * v, z - 0.1)]), fill=90, width=int(0.09 * r))
    elif name == "pfote":
        d.ellipse([*P([(-0.52, -0.02)])[0], *P([(0.52, 0.82)])[0]], fill=255)
        for x, y in ((-0.68, -0.2), (-0.26, -0.6), (0.26, -0.6), (0.68, -0.2)):
            kr(x, y, 0.24)
    elif name == "stern":
        d.polygon(P([((0.98 if k % 2 == 0 else 0.42) * np.sin(k * np.pi / 5), -(0.98 if k % 2 == 0 else 0.42) * np.cos(k * np.pi / 5) + 0.06) for k in range(10)]), fill=255)
    else:
        d.polygon(P([(q * np.cos(a), q * np.sin(a)) for k in range(8) for q, a in ((0.7, k * np.pi / 4 - 0.28), (0.96, k * np.pi / 4 - 0.17), (0.96, k * np.pi / 4 + 0.17), (0.7, k * np.pi / 4 + 0.28))]), fill=255)
        kr(0, 0, 0.32, 0)
    return np.asarray(im.resize((ZW, ZH), Image.LANCZOS)) / 255.0


def zier(name):
    """Fast weiß wie gui_holz.png, die Farbe kommt im Spiel dazu (looks.gd)"""
    y, x = np.mgrid[0:ZH, 0:ZW] + 0.5
    u, v = abs(x - ZW / 2), y - ZH / 2
    d = np.hypot(u, v)
    h = np.full((ZH, ZW), 0.0)
    a = np.zeros((ZH, ZW))
    for m, o, w, gr in ((52, 0, 0.0, 30), (74, -7, -0.35, 24), (74, 9, 0.35, 24), (94, 1, 0.0, 17)):   # Blätter links und rechts
        c, s = np.cos(w), np.sin(w)
        p, q = (u - m) * c + (v - o) * s, -(u - m) * s + (v - o) * c
        e = np.clip(1 - (p / gr) ** 2 - (q / (gr * 0.42)) ** 2, 0, 1)
        nh = 7 * np.sqrt(e) - 2.2 * np.exp(-(q / 1.3) ** 2) + (24 - m * 0.12)
        h = np.where((e > 0) & (nh > h), nh, h)
        a = np.maximum(a, np.clip(e * 12, 0, 1))
    r = d / 40.0
    sch = np.clip(1 - r ** 2, 0, 1)
    sh = 30 + np.interp(d, [0, 30, 32, 36, 40], [0, 0, 5, 5, 0])
    h = np.where(r < 1, sh, h)
    a = np.maximum(a, np.clip((40 - d), 0, 1))
    z = zeichen(name)
    h = h + 6.5 * weich(z, 1.0) * (d < 31)
    li, gl = licht(weich(h, 0.8), 0.6)
    ton = np.where(d < 31, 0.62 + 0.38 * z, 1.0) * grob(1 + 0.07 * (rng.random((ZH, ZW)) - 0.5), 4)
    aus = ton * li * 0.95 + gl * 0.12
    aus *= np.where(a < 0.99, 0.35, 1)
    schatten = weich(np.roll(a, 4, 0), 3) * 0.45
    ga = a + schatten * (1 - a)
    aus = aus * a / np.maximum(ga, 1e-3)
    return Image.fromarray((np.clip(np.dstack([aus, aus * 0.985, aus * 0.95, ga]), 0, 1) * 255).astype(np.uint8), "RGBA")


# ---------------------------------------------------------------- Knöpfe: Rille ringsum und eine Niete in jeder Ecke

def knoepfe(bild):
    a = np.asarray(bild.convert("RGBA")).astype(float)
    y, x = np.mgrid[0:a.shape[0], 0:a.shape[1]] + 0.5
    for oben, y0, y1 in ((0, 29, 144), (202, 247, 360)):         # Holzfläche von "knopf" und "tief" (holzsb.TEILE)
        y0, y1 = y0 if oben == 0 else 246, y1
        x0, x1 = 32, 412
        dx, dy = np.minimum(x - x0, x1 - x), np.minimum(y - y0, y1 - y)
        t = np.minimum(np.minimum(dx, dy), (dx + dy - 22) / 1.414)
        drin = (dx > 0) & (dy > 0)
        rille = np.exp(-((t - 9.5) / 1.5) ** 2) * drin
        hell = np.exp(-((t - 12.8) / 1.3) ** 2) * drin
        a[..., :3] = a[..., :3] * (1 - 0.42 * rille[..., None]) + hell[..., None] * 16
        d = np.hypot(dx - 24, dy - 24)
        ni = (d < 6.5) & drin
        li, gl = licht(np.where(d < 6.5, np.sqrt(np.clip(43 - d * d, 0, 99)) * 1.0, 0), 0.8)
        a[..., :3] *= np.where((d < 9) & drin, np.clip((d - 5) / 4, 0.4, 1), 1)[..., None]
        a[..., :3] = np.where(ni[..., None], (np.array([205, 196, 180]) * li[..., None] + gl[..., None] * 60), a[..., :3])
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")


if __name__ == "__main__":
    if "knoepfe" in sys.argv:
        p = os.path.join(UI, "gui_holz.png")
        knoepfe(Image.open(p)).save(p, optimize=True)
        sys.exit()
    for i in range(5):
        fenster(i).save(os.path.join(UI, "fenster_%d.png" % i), optimize=True)
    z = Image.new("RGBA", (ZW * 2, ZH * 4))
    for k, n in enumerate(ZEICHEN):
        z.paste(zier(n), (k % 2 * ZW, k // 2 * ZH))
    z.save(os.path.join(UI, "fenster_zier.png"), optimize=True)
