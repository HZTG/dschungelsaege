# Update 51 (Adrian: "alle Texturen checken ... paar mehr Pixel, Flow, verschiedene Farbtoene"):
# alle Detail-Texturen neu: 64x64 statt 32x32 (doppelt so feine Pixel), farbig statt grau
# (Schatten leicht kuehl, Lichter leicht warm), fliessende Muster (Maserung, Furchen, Halme).
# Ersetzt die Ausgabe von texturen.py und material_texturen.py. Die Texturen werden im Spiel weiter
# mit der Material-/Zonenfarbe multipliziert, deshalb bleiben sie hell.
import math
import os
import random

import numpy as np
from PIL import Image

D = os.path.join(os.path.dirname(__file__), "..", "textures")
S = 64
rng = random.Random(51)
np_rng = np.random.default_rng(51)


def noise(scale: float, octaves: int = 3) -> np.ndarray:
    """Kachelbares Wert-Rauschen 0..1 (S x S)."""
    out = np.zeros((S, S))
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        n = max(2, int(S / scale * (2 ** o)))
        g = np_rng.random((n, n))
        ys = np.linspace(0, n, S, endpoint=False)
        y0 = np.floor(ys).astype(int) % n
        y1 = (y0 + 1) % n
        t = ys - np.floor(ys)
        t = t * t * (3 - 2 * t)
        a = g[y0][:, y0] * (1 - t)[None, :] + g[y0][:, y1] * t[None, :]
        b = g[y1][:, y0] * (1 - t)[None, :] + g[y1][:, y1] * t[None, :]
        out += amp * (a * (1 - t)[:, None] + b * t[:, None])
        tot += amp
        amp *= 0.5
    return out / tot


def colorize(lum: np.ndarray, cool=(0.9, 0.94, 1.07), warm=(1.05, 1.01, 0.92), tint=None, steps: int = 7) -> np.ndarray:
    """Helligkeit -> RGB: erst harte Helligkeitsstufen (Pixel-Art), dann dunkle Stellen leicht kuehl, helle leicht warm."""
    dither = (np_rng.random(lum.shape) - 0.5) * (0.3 / steps)
    lum = np.floor(np.clip(lum + dither, 0, 1) * steps + 0.5) / steps
    t = np.clip((lum - 0.45) / 0.5, 0, 1)[..., None]
    c = np.array(cool)[None, None, :] * (1 - t) + np.array(warm)[None, None, :] * t
    rgb = lum[..., None] * c
    if tint is not None:
        rgb = rgb * (1.0 + (tint - 1.0) * 0.6)  # Farbtoene nur angedeutet
    return rgb


def save(rgb: np.ndarray, name: str) -> None:
    q = np.round(np.clip(rgb, 0, 1) * 255) / 255
    Image.fromarray((np.clip(q, 0, 1) * 255).astype(np.uint8), "RGB").save(os.path.join(D, name + ".png"))


yy, xx = np.mgrid[0:S, 0:S]
TAU = 2 * math.pi

# ---------------------------------------------------------------- Rinde: fliessende senkrechte Furchen, Platten, Flechten
n1 = noise(16)
flow = xx + 1.6 * np.sin(yy * TAU / S * 2 + n1 * 5.0) + 0.9 * np.sin(yy * TAU / S * 5 + xx * 0.3)
band = (flow % 9) / 9.0
lum = 0.78 + 0.2 * n1
lum = np.where(band < 0.2, 0.42 + 0.1 * n1, lum)                       # tiefe Furche
lum = np.where((band >= 0.2) & (band < 0.32), lum * 1.12, lum)          # Lichtkante links an der Platte
lum = np.where(((yy + (flow // 9).astype(int) * 7) % 23) == 0, lum * 0.78, lum)  # Querrisse
tint = np.ones((S, S, 3))
tint[noise(10) > 0.72] = (0.9, 1.06, 0.86)                                 # gruenliche Flechten
save(colorize(lum, tint=tint), "rinde")

# ---------------------------------------------------------------- Laub: Blatt-Buendel mit Licht von oben links
lum = np.full((S, S), 0.64)
tint = np.ones((S, S, 3))
for _ in range(260):
    cx, cy = rng.randrange(S), rng.randrange(S)
    a = rng.uniform(0, math.pi)
    L, W = rng.uniform(2.5, 4.8), rng.uniform(1.3, 2.3)
    v0 = rng.uniform(0.78, 1.0)
    hue = rng.choice([(1.0, 1.0, 1.0), (1.06, 1.04, 0.86), (0.9, 1.0, 1.08), (1.1, 1.0, 0.8)])
    for dy in range(-5, 6):
        for dx in range(-5, 6):
            u = dx * math.cos(a) + dy * math.sin(a)
            v = -dx * math.sin(a) + dy * math.cos(a)
            if (u / L) ** 2 + (v / W) ** 2 <= 1.0:
                shade = v0 * (1.08 - 0.09 * (dx + dy) / 5.0)             # Licht von oben links
                if abs(v) < 0.5 and abs(u) < L - 1:
                    shade *= 0.88                                         # Mittelrippe
                px, py = (cx + dx) % S, (cy + dy) % S
                lum[py, px] = shade
                tint[py, px] = hue
save(colorize(lum, tint=tint, steps=8), "laub")

# ---------------------------------------------------------------- Goldrinde: versetzte Schuppen mit Glanzkante
lum = np.zeros((S, S))
for y in range(S):
    row = y // 10
    for x in range(S):
        px = (x + (row % 2) * 6) % 12
        fy = (y % 10) / 10.0
        v = 0.78 + 0.22 * (1 - fy) * (1 - abs(px - 6) / 7)
        if px == 0 or y % 10 == 9:
            v = 0.5
        elif y % 10 == 0:
            v = 1.0
        lum[y, x] = v
save(colorize(lum, cool=(0.85, 0.85, 1.0), warm=(1.12, 1.02, 0.78)), "rinde_gold")

# ---------------------------------------------------------------- Uralt-Rinde: tiefe wellige Furchen, Moos-Polster
n2 = noise(12)
w = (xx + 3.0 * np.sin(yy * 0.196 + n2 * 4) + 1.2 * np.sin(yy * 0.49 + xx * 0.2)) % 14
lum = np.where(w < 3.5, 0.38 + 0.1 * n2, 0.72 + 0.26 * noise(6))
tint = np.ones((S, S, 3))
moss = (noise(9) > 0.66) & (w >= 3.5)
tint[moss] = (0.86, 1.1, 0.8)
lum[moss] = np.maximum(lum[moss], 0.82)
save(colorize(lum, tint=tint), "rinde_boss")

# ---------------------------------------------------------------- Kristall: Facetten mit Regenbogen-Schimmer
lum = np.zeros((S, S))
tint = np.ones((S, S, 3))
for y in range(S):
    for x in range(S):
        f = ((x // 16) + (y // 16) * 3 + ((x + y) // 22)) % 5
        v = 0.68 + f * 0.07
        if x % 16 == 0 or y % 16 == 0 or (x + y) % 32 == 0:
            v = 1.0
        lum[y, x] = v
        h = ((x + y * 2) % 48) / 48.0
        tint[y, x] = (1 + 0.1 * math.sin(h * TAU), 1 + 0.1 * math.sin(h * TAU + 2.1), 1 + 0.1 * math.sin(h * TAU + 4.2))
save(colorize(lum, cool=(0.9, 0.95, 1.1), warm=(1.05, 1.05, 1.0), tint=tint, steps=9), "kristall")

# ---------------------------------------------------------------- Bretter: Maserung, die um Aeste herumfliesst
lum = np.zeros((S, S))
tint = np.ones((S, S, 3))
for b in range(4):
    base = rng.uniform(0.8, 0.98)
    cut = rng.randrange(S)
    knot = (rng.randrange(S), b * 16 + rng.randint(4, 11))
    hue = rng.choice([(1.0, 1.0, 1.0), (1.05, 0.98, 0.9), (0.96, 0.98, 1.04)])
    for y in range(b * 16, b * 16 + 16):
        for x in range(S):
            dxk, dyk = (x - knot[0] + S // 2) % S - S // 2, y - knot[1]
            dk = math.hypot(dxk * 0.6, dyk)
            grain = math.sin((y + 2.5 * math.exp(-dk * 0.25) * (1 if dyk >= 0 else -1)) * 1.6 + x * 0.05)
            v = base * (0.92 + 0.06 * grain)
            if dk < 2.2:
                v = base * (0.62 + 0.12 * math.sin(dk * 3))             # Ast mit Ringen
            if y == b * 16 + 15:
                v = 0.45                                                  # Fuge
            elif y == b * 16:
                v *= 1.08
            if x == cut and y != b * 16 + 15:
                v = 0.52
            if (x - cut) % S in (3, S - 3) and y in (b * 16 + 3, b * 16 + 11):
                v = 0.32                                                  # Naegel
            lum[y, x] = v
            tint[y, x] = hue
save(colorize(lum, tint=tint), "planken")

# ---------------------------------------------------------------- Schindeln: runde Holzschindeln, Schatten darunter
lum = np.zeros((S, S))
for row in range(4):
    off = 8 if row % 2 else 0
    for y in range(row * 16, row * 16 + 16):
        for x in range(S):
            tx = (x + off) % 16
            fy = (y - row * 16) / 15.0
            tile = ((x + off) // 16 * 7 + row * 3) % 5
            v = (0.8 + 0.18 * tile / 4) * (1.0 - 0.4 * fy ** 2)
            edge = abs(tx - 7.5) / 7.5
            if fy > 0.75 and edge ** 2 + ((fy - 0.75) / 0.25) ** 2 > 1:
                v = 0.4                                                   # runde Unterkante
            if tx == 0:
                v *= 0.6
            lum[y, x] = v * (0.95 + 0.05 * math.sin(x * 1.3 + y))
save(colorize(lum), "schindeln")

# ---------------------------------------------------------------- Stroh: gebogene Halme in Buendeln
lum = np.zeros((S, S))
tint = np.ones((S, S, 3))
halm = [rng.uniform(0.76, 1.0) for _ in range(S)]
for x in range(S):
    for y in range(S):
        xs = int(x + 1.5 * math.sin(y * 0.18 + x * 0.3)) % S
        v = halm[xs]
        if (y + xs * 5) % 21 == 0:
            v *= 0.72
        if y % 32 == 31:
            v *= 0.6                                                      # Bindung
        lum[y, x] = v
        tint[y, x] = (1.04, 1.0, 0.88) if halm[xs] > 0.9 else (1.0, 1.0, 1.0)
save(colorize(lum, tint=tint), "stroh")

# ---------------------------------------------------------------- Stein: Bruchsteine mit Moos in den Fugen
lum = np.full((S, S), 0.48)
tint = np.ones((S, S, 3))
for row in range(6):
    y0 = row * 11
    x = (row * 7) % 13 - 10
    while x < S:
        w_ = rng.randint(11, 19)
        v0 = rng.uniform(0.76, 1.0)
        hue = rng.choice([(1, 1, 1), (1.04, 1.0, 0.94), (0.95, 0.98, 1.05)])
        for yy_ in range(y0 + 1, min(y0 + 11, S)):
            for xx_ in range(x + 1, x + w_):
                v = v0 * (0.92 + 0.08 * math.sin(xx_ * 0.9 + yy_ * 1.7))
                if yy_ == y0 + 1 or xx_ == x + 1:
                    v *= 1.1
                if yy_ == y0 + 10 or xx_ == x + w_ - 1:
                    v *= 0.8
                lum[yy_ % S, xx_ % S] = v
                tint[yy_ % S, xx_ % S] = hue
        x += w_
gaps = lum < 0.5
tint[gaps & (noise(8) > 0.5)] = (0.85, 1.15, 0.75)                        # Moos in den Fugen
save(colorize(lum, tint=tint), "stein")

# ---------------------------------------------------------------- Blatt (Bueschel, Farn): kleine Blaetter mit Rippe
lum = np.full((S, S), 0.66)
tint = np.ones((S, S, 3))
for _ in range(120):
    cx, cy = rng.randrange(S), rng.randrange(S)
    l = rng.randint(4, 8)
    v0 = rng.uniform(0.84, 1.0)
    hue = rng.choice([(1, 1, 1), (1.06, 1.03, 0.86), (0.92, 1.0, 1.06)])
    bend = rng.uniform(-0.15, 0.15)
    for t in range(-l, l + 1):
        wdt = int((l - abs(t)) * 0.55) + 1
        sx = int(bend * t * t)
        for s_ in range(-wdt, wdt + 1):
            v = v0 * (0.76 if s_ == 0 else 1.0) * (0.84 if abs(s_) == wdt else 1.0) * (1.05 if s_ < 0 else 0.97)
            px, py = (cx + s_ + sx) % S, (cy + t) % S
            lum[py, px] = v
            tint[py, px] = hue
save(colorize(lum, tint=tint), "blatt")

# ---------------------------------------------------------------- Fell: weiche Straehnen, die in eine Richtung fliessen
lum = np.full((S, S), 0.86)
for _ in range(420):
    x, y = rng.randrange(S), rng.randrange(S)
    v = rng.uniform(0.68, 1.0)
    for k in range(7):
        lum[(y + k) % S, int(x + k * 0.45 + math.sin(y * 0.2) * 1.5) % S] = v * (1.0 - 0.05 * k)
save(colorize(lum, cool=(0.9, 0.9, 1.05), warm=(1.06, 1.0, 0.92)), "fell")

# ---------------------------------------------------------------- Halme (Grasbueschel): unten dunkel, oben hell, wiegend
lum = np.zeros((S, S))
tint = np.ones((S, S, 3))
for x in range(S):
    h = rng.uniform(0.74, 1.0)
    hue = rng.choice([(1, 1, 1), (1.08, 1.04, 0.84), (0.92, 1.0, 1.06)])
    for y in range(S):
        xs = int(x + 1.2 * math.sin(y * 0.15)) % S
        lum[y, xs] = h * (0.62 + 0.38 * y / S)
        tint[y, xs] = hue
lum[lum == 0] = 0.6
save(colorize(lum, tint=tint), "halme")
print("ok")
