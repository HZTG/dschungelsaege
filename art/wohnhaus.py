# Update 149: vier verschiedene Holzfäller-Häuser (haus.gd), jedes Grundstück mit eigener Form und Farbe in allen Baustufen.
# 0 sonnengelb mit Glockendach, 1 himmelblau mit Scheunendach, 2 ziegelrot mit rundem Grasdach, 3 mintgrün mit Zipfeldach.
# HausBauplatz0..3, HausZelt0..3, HausHuette0..3, HausBlock0..3, HausSchild0..3 -> models/wohnhaus.glb. Möbel und Forst: art/haus.py
# Maße (Wände, Tür, Boden) sind wie vorher, haus.gd baut danach Kollision und Möbel. Aufruf: python art/wohnhaus.py [Vorschau-Ordner]
import os, sys
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, D)
from wohn_kit import *
reset()
R = random.Random(21)
sin, cos, pi, tau = math.sin, math.cos, math.pi, math.tau
WL = mat("StielHell", (0.8, 0.58, 0.34)); WM = mat("StielMittel", (0.62, 0.42, 0.24)); WD = mat("StielDunkel", (0.42, 0.27, 0.15)); RINDE = mat("Rinde", (0.52, 0.36, 0.22)); STIRN = mat("Stirnholz", (0.9, 0.72, 0.46))
STEIN = mat("Stein", (0.64, 0.62, 0.57)); STEIN2 = mat("SteinDunkel", (0.49, 0.48, 0.47)); EISEN = mat("Eisen", (0.28, 0.28, 0.31), 0.6, 0.45); WEISS = mat("StielWeiss", (0.96, 0.93, 0.84))
LICHT = mat("Window", (1.0, 0.8, 0.42), 0, 0.5, emit=(1.0, 0.62, 0.2)); GLUT = mat("LampGlow", (1.0, 0.82, 0.42), 0, 0.5, emit=(1.0, 0.65, 0.2)); SEIL = mat("Rope", (0.84, 0.71, 0.48))
SAND = mat("ErdePlatz", (0.85, 0.66, 0.44)); LAUB = mat("Laub", (0.3, 0.6, 0.25)); LAUB2 = mat("LaubHell", (0.52, 0.76, 0.3)); GRAS = mat("Gras", (0.4, 0.68, 0.25)); GRAS2 = mat("GrasHell", (0.55, 0.78, 0.32)); GRAS3 = mat("GrasTief", (0.29, 0.55, 0.22))
ROSA = mat("BlueteRosa", (0.97, 0.48, 0.6)); GELB = mat("BlueteGelb", (1.0, 0.8, 0.22)); BWEISS = mat("BlueteWeiss", (0.98, 0.96, 0.88)); CREME = mat("ZeltCreme", (0.97, 0.9, 0.72)); GOLD = mat("Gold", (1.0, 0.78, 0.25), 0.8, 0.3)
def satz(n, wand, wand2, dach, dach2, dach3, zelt): return dict(w=mat("Stiel" + n, wand), w2=mat("StielHell" + n, wand2), d=[mat("Dach" + n, dach), mat("DachHell" + n, dach2), mat("DachTief" + n, dach3)], z=mat("Zelt" + n, zelt))
S = [satz("Gelb", (0.97, 0.74, 0.27), (1.0, 0.82, 0.42), (0.84, 0.33, 0.2), (0.93, 0.45, 0.26), (0.68, 0.22, 0.15), (0.97, 0.68, 0.18)),
     satz("Blau", (0.32, 0.6, 0.86), (0.45, 0.7, 0.92), (0.2, 0.29, 0.5), (0.28, 0.39, 0.62), (0.15, 0.21, 0.4), (0.26, 0.54, 0.86)),
     satz("Rot", (0.85, 0.42, 0.27), (0.92, 0.53, 0.35), (0.4, 0.68, 0.25), (0.55, 0.78, 0.32), (0.29, 0.55, 0.22), (0.4, 0.66, 0.3)),
     satz("Mint", (0.5, 0.82, 0.66), (0.64, 0.89, 0.75), (0.76, 0.24, 0.42), (0.87, 0.36, 0.52), (0.6, 0.16, 0.33), (0.85, 0.32, 0.5))]
S[2]["d"] = [GRAS, GRAS2, GRAS3]
KANTE = [WEISS, WEISS, WL, WEISS]
out = []


def laterne(x, y, z):
    return [dreh([(0.17, 0), (0.12, 0.07), (0.03, 0.14)], 6, EISEN, (x, y, z)), dreh([(0.08, 0), (0.12, 0.08), (0.11, 0.24)], 6, GLUT, (x, y, z - 0.25)), cyl(0.11, 0.04, (x, y, z - 0.27), EISEN, 6), rohr([(x, y, z + 0.1), (x, y - 0.12, z + 0.24), (x, y - 0.36, z + 0.2)], 0.022, EISEN, 4)]


# ---------------------------------------------------------------- Bauplatz: Lattenzaun, Sandboden, Fundament, Baum-Material
def bauplatz(i):
    F, c = 2.5, S[i]; b = []
    ss = lambda t: abs(cos(t)) ** 6 + abs(sin(t)) ** 6
    b.append(prism([(cos(t) * 2.2 * ss(t) ** (-1 / 6) * (0.96 + 0.04 * sin(k * 2.3)), sin(t) * 2.2 * ss(t) ** (-1 / 6) * (0.96 + 0.04 * cos(k * 1.7))) for k, t in enumerate(j / 22 * tau for j in range(22))], 0.03, (0, 0, 0.015), SAND, plane="XY"))
    def zaun(x0, y0, x1, y1):
        L = math.hypot(x1 - x0, y1 - y0); n = round(L / 0.34); w = math.atan2(y1 - y0, x1 - x0)
        for k in range(n + 1):
            t = k / n; ms = c["w"] if k % 2 else c["w2"]
            b.append(latte(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, 0.72 + 0.1 * abs(sin(k * 1.9)), ms, w, 0.2, 0.05, 0, R.uniform(-0.06, 0.06)))
        for z in (0.24, 0.52): b.append(rohr([(x0, y0, z), ((x0 + x1) / 2, (y0 + y1) / 2, z + 0.03), (x1, y1, z)], 0.045, WM, 5))
    zaun(-F, -F, F, -F); zaun(-F, -F, -F, F); zaun(F, -F, F, F); zaun(-F, F, -0.82, F); zaun(0.82, F, F, F)
    for x in (-0.82, 0.82): b += [rohr([(x, F, -0.1), (x, F, 1.25)], [0.13, 0.1], RINDE, 7, 0.06, R), dreh([(0.16, 0), (0.1, 0.1), (0.01, 0.16)], 7, c["d"][0], (x, F, 1.25))]
    for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):  # Fundament zeigt schon die Größe der Hütte
        b += [stein((sx * (1.75 - dx), sy * (1.05 - dy), 0.1), 0.17, STEIN if k % 2 else STEIN2, R, 0.75) for k, (dx, dy) in enumerate(((0, 0), (0.26, 0), (0.5, 0), (0, 0.28)))]
    for y, z in ((0.05, 0.14), (0.32, 0.14), (-0.22, 0.14), (0.18, 0.37), (-0.09, 0.37)):  # Stammstapel
        b += [cyl(0.13, 1.5, (-0.85, y, z), RINDE, 7, (0, pi / 2, 0)), cyl(0.105, 1.52, (-0.85, y, z), STIRN, 7, (0, pi / 2, 0))]
    b += [cyl(0.3, 0.42, (0.95, -0.35, 0.21), RINDE, 9, r2=0.26), cyl(0.23, 0.44, (0.95, -0.35, 0.215), STIRN, 9), rohr([(0.95, -0.35, 0.42), (1.12, -0.35, 0.72), (1.32, -0.35, 0.98)], 0.03, WL, 5), prism([(-0.02, 0.0), (0.12, 0.05), (0.16, 0.22), (-0.06, 0.16)], 0.06, (0.86, -0.35, 0.36), EISEN, plane="XZ")]
    for k in range(9):  # Wimpelkette am hinteren Zaun
        z = 0.98 - 0.16 * sin(k / 8 * pi); x = -2.0 + k * 0.5
        b.append(flaeche([(x - 0.16, -F + 0.06, z), (x + 0.16, -F + 0.06, z), (x, -F + 0.08, z - 0.32)], [(0, 1, 2)], (c["d"][0], CREME, c["z"])[k % 3], True))
    b += [seil((-2.3, -F + 0.05, 1.0), (2.3, -F + 0.05, 1.0), 0.16, SEIL, 0.015, 9)] + [rohr([(x, -F, 0), (x, -F, 1.05)], 0.06, RINDE, 6) for x in (-2.3, 2.3)]
    return join(b, "HausBauplatz%d" % i)


# ---------------------------------------------------------------- Zelt: Spitzzelt, Rundzelt, Tonnenzelt, Tipi
def bogenzelt(prof, c, y0=-1.5, y1=1.5, bahnen=5):
    """Zelt aus Bahnen entlang Y, prof = (x, z) rechte Hälfte von unten nach oben"""
    z = []; pts = [(x, h) for x, h in prof] + [(-x, h) for x, h in prof[::-1][1 if prof[-1][0] == 0 else 0:]]
    for k in range(bahnen):
        a, b_ = y0 + (y1 - y0) * k / bahnen, y0 + (y1 - y0) * (k + 1) / bahnen
        v = [(x, y, h) for y in (a, b_) for x, h in pts]; n = len(pts)
        z.append(flaeche(v, [(j, j + 1, n + j + 1, n + j) for j in range(n - 1)], c["z"] if k % 2 == 0 else CREME, True))
    z.append(flaeche([(x, y0 + 0.02, h) for x, h in pts], [tuple(range(len(pts)))], c["z"], True))
    for y in (y0, y1): z.append(rohr([(x, y, h) for x, h in pts], 0.045, WL, 5))
    return z
def kegelzelt(prof, c, n=16, offen=3):
    z = []
    for k in range(n):
        if k < offen: continue
        a0 = pi / 2 + (k - offen / 2) / n * tau; a1 = a0 + tau / n
        v = [(cos(a) * r, sin(a) * r, h) for r, h in prof for a in (a0, a1)]
        z.append(flaeche(v, [(2 * j, 2 * j + 1, 2 * j + 3, 2 * j + 2) for j in range(len(prof) - 1)], c["z"] if k % 2 else CREME, True))
    for s in (-1, 1):  # Klappen, zur Seite gerafft
        a = pi / 2 + s * offen / 2 / n * tau
        z.append(rohr([(cos(a) * r * 1.02, sin(a) * r * 1.02, h) for r, h in prof], [0.12, 0.09, 0.07, 0.04][:len(prof)] + [0.03] * max(0, len(prof) - 4), c["z"], 6))
    return z
def zelt(i):
    c = S[i]; z = [prism([(math.copysign(abs(cos(t)) ** 0.5, cos(t)) * 1.45, math.copysign(abs(sin(t)) ** 0.5, sin(t)) * 1.5) for t in (k / 20 * tau for k in range(20))], 0.04, (0, 0, 0.02), WM if i % 2 else mat("StoffBoden", (0.72, 0.56, 0.36)), plane="XY")]
    if i == 0:
        z += bogenzelt([(1.5, 0.02), (1.12, 0.62), (0.62, 1.5), (0.0, 2.35)], c)
        z += [rohr([(0, -1.75, 2.33), (0, 0, 2.3), (0, 1.8, 2.42)], 0.05, WD, 6)] + [rohr([(0, y, 0), (0, y, 2.5)], 0.05, WD, 6) for y in (-1.72, 1.72)]
        z += [rohr([(s * 1.38, 1.52, 0.1), (s * 0.95, 1.6, 0.95), (s * 0.35, 1.55, 1.85)], [0.1, 0.12, 0.05], c["z"], 6) for s in (-1, 1)]; top = (0, 1.72, 2.5)
    elif i == 1:
        z += kegelzelt([(1.52, 0.02), (1.5, 0.95), (1.62, 1.0), (0.85, 1.75), (0.08, 2.7)], c, 16, 3); z += [rohr([(0, 0, 0), (0, 0, 2.95)], 0.05, WD, 6), dreh([(0.18, 0), (0.12, 0.14), (0.02, 0.2)], 8, c["d"][0], (0, 0, 2.62))]; top = (0, 0, 2.9)
        for k in range(16):  # Zackenborte
            if k < 3: continue
            a = pi / 2 + (k + 0.5 - 1.5) / 16 * tau
            z.append(flaeche([(cos(a + s) * 1.63, sin(a + s) * 1.63, 1.02) for s in (-0.17, 0.17)] + [(cos(a) * 1.63, sin(a) * 1.63, 0.8)], [(0, 1, 2)], c["d"][1], True))
    elif i == 2:
        z += bogenzelt([(1.5, 0.02), (1.5, 0.75), (1.3, 1.35), (0.92, 1.8), (0.45, 2.05), (0.0, 2.12)], c, bahnen=6)
        for y in (-0.9, 0.3): z.append(rohr([(1.53, y, 0.02), (1.53, y, 0.77), (1.33, y, 1.38), (0.94, y, 1.84), (0.45, y, 2.09), (-0.45, y, 2.09), (-0.94, y, 1.84), (-1.33, y, 1.38), (-1.53, y, 0.77), (-1.53, y, 0.02)], 0.03, WL, 4))
        z += [rohr([(s * 1.42, 1.52, 0.1), (s * 1.3, 1.58, 1.1), (s * 0.8, 1.56, 1.75)], [0.1, 0.12, 0.05], c["z"], 6) for s in (-1, 1)]; top = (0, 1.5, 2.1)
    else:
        z += kegelzelt([(1.62, 0.02), (1.42, 0.9), (0.95, 1.75), (0.16, 2.85)], c, 14, 3)
        z += [rohr([(cos(a) * 1.0, sin(a) * 1.0, 1.72), (cos(a) * -0.32, sin(a) * -0.32, 3.4)], 0.035, WL, 5) for a in (0.3, 1.35, 2.4, 3.45, 4.5, 5.55)]; top = (-0.1, 0.05, 3.3)
        for k in range(14):
            a = pi / 2 + (k + 0.5 - 1.5) / 14 * tau
            if 2 < k: z.append(flaeche([(cos(a) * 1.4 + q * sin(a), sin(a) * 1.4 - q * cos(a), h) for q, h in ((-0.12, 0.62), (0, 0.44), (0.12, 0.62), (0, 0.8))], [(0, 1, 2, 3)], GOLD if k % 2 else c["d"][0], True))
    for s in (-1, 1):  # Leinen und Heringe
        for y in (-1.15, 1.0): z += [seil((s * 1.45, y, 1.0), (s * 2.1, y * 1.25, 0.05), 0.02, SEIL, 0.016, 3), rohr([(s * 2.08, y * 1.25, -0.05), (s * 2.14, y * 1.27, 0.18)], 0.035, WD, 5)]
    x, y, h = top  # Wimpel
    z += [rohr([(x, y, h - 0.1), (x, y, h + 0.55)], 0.022, WD, 5), flaeche([(x, y, h + 0.53), (x, y, h + 0.25), (x + 0.5, y + 0.05, h + 0.36)], [(0, 1, 2)], c["d"][0], True)]
    z += [stein((1.55, 1.75, 0.1), 0.13, STEIN, R), cyl(0.22, 0.4, (-1.75, 1.7, 0.2), RINDE, 9), cyl(0.18, 0.42, (-1.75, 1.7, 0.2), STIRN, 9)] + laterne(1.35, 1.95, 0.5)[:3]
    return join(z, "HausZelt%d" % i)


# ---------------------------------------------------------------- Dächer: Profil (halbe Breite, Höhe) von der Traufe zum First
def profil(i, r, h):
    return [[(r + 0.5, h - 0.2), (r * 0.86, h + 0.22), (r * 0.52, h + 0.95), (r * 0.24, h + 1.7), (0, h + 2.35)],
            [(r + 0.45, h - 0.2), (r * 0.98, h + 0.28), (r * 0.72, h + 1.2), (r * 0.36, h + 1.5), (0, h + 1.72)],
            [(r + 0.32, h - 0.3), (r + 0.2, h + 0.32), (r * 0.92, h + 0.85), (r * 0.66, h + 1.27), (r * 0.34, h + 1.5), (0, h + 1.58)],
            [(r + 0.52, h - 0.2), (r * 0.84, h + 0.35), (r * 0.5, h + 1.2), (r * 0.24, h + 2.15), (0.03, h + 3.0)]][i]
def hoehe(p, x):
    x = abs(x)
    for (a, za), (b, zb) in zip(p, p[1:]):
        if b <= x <= a: return za + (zb - za) * (a - x) / max(a - b, 1e-6)
    return p[-1][1]
def platte(q, m, d):  # vier Ecken (unten links, unten rechts, oben rechts, oben links), Dicke d nach außen
    q = [Vector(x) for x in q]; n = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
    if n.z < 0: n = -n
    v = q + [q[0] + n * d, q[1] + n * d, q[2] + n * d * 0.5, q[3] + n * d * 0.5]
    return flaeche(v, [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (0, 3, 7, 4), (2, 3, 7, 6)], m)
def satteldach(p, y0, y1, ms, kante, breit=0.56):
    o = []; n = round((y1 - y0) / breit)
    # geschlossene Bretterdecke unter den Schindeln (kein Licht durch die Fugen)
    for (xa, za), (xb, zb) in zip(p, p[1:]): o += [platte([(s * xa, y0 + 0.06, za - 0.05), (s * xa, y1 - 0.06, za - 0.05), (s * xb, y1 - 0.06, zb - 0.05), (s * xb, y0 + 0.06, zb - 0.05)], WL, 0.02) for s in (-1, 1)]
    for s in (-1, 1):
        for j, ((xa, za), (xb, zb)) in enumerate(zip(p, p[1:])):
            for t0, t1 in (((0, 0.52), (0.48, 1)) if math.hypot(xa - xb, za - zb) > 0.75 else ((0, 1),)):
                x0, z0, x1, z1 = xa + (xb - xa) * t0, za + (zb - za) * t0, xa + (xb - xa) * t1, za + (zb - za) * t1
                ver = 0.5 * ((j + (t0 > 0)) % 2)
                for k in range(n + (1 if ver else 0)):
                    a, b = max(0, k - ver) / n, min(n, k + 1 - ver) / n; u = R.uniform(0, 0.04)
                    o.append(platte([(s * (x0 + u), y0 + (y1 - y0) * a + 0.01, z0 - u + 0.03), (s * (x0 + u), y0 + (y1 - y0) * b - 0.01, z0 - u + 0.03), (s * x1, y0 + (y1 - y0) * b, z1 - 0.02), (s * x1, y0 + (y1 - y0) * a, z1 - 0.02)], R.choice(ms), 0.1))
        for y in (y0 - 0.02, y1 + 0.02): o.append(rohr([(s * x, y, z + 0.02) for x, z in p], 0.085, kante, 6))  # Ortgang
    o.append(rohr([(0, y0 - 0.12, p[-1][1] + 0.12), (0, (y0 + y1) / 2, p[-1][1] + 0.06), (0, y1 + 0.16, p[-1][1] + 0.16)], [0.11, 0.1, 0.12], ms[2], 6))
    return o
def zipfeldach(p, ms, kante):
    """Vier Seiten, die Spitze ist krumm"""
    o = []; v = lambda z: (max(0.0, z - p[0][1]) / 3.2) ** 2.2 * 0.42
    for j, ((ra, za), (rb, zb)) in enumerate(zip(p, p[1:])):
        for t0, t1 in ((0, 0.52), (0.48, 1)):
            r0, z0, r1, z1 = ra + (rb - ra) * t0, za + (zb - za) * t0, ra + (rb - ra) * t1, za + (zb - za) * t1
            for s in range(4):
                n = max(1, round(r0 * 2 / 0.56)); w = s * pi / 2
                pt = lambda t, r, z: (cos(w) * r - sin(w) * r * t + v(z), sin(w) * r + cos(w) * r * t, z)
                for k in range(n):
                    a, b = -1 + 2 * k / n, -1 + 2 * (k + 1) / n; u = R.uniform(0, 0.04)
                    o.append(platte([pt(a, r0 + u, z0 - u + 0.03), pt(b, r0 + u, z0 - u + 0.03), pt(b, r1, z1 - 0.02), pt(a, r1, z1 - 0.02)], R.choice(ms), 0.1))
    for sx in (-1, 1):
        for sy in (-1, 1): o.append(rohr([(sx * r + v(z), sy * r, z + 0.06) for r, z in p], [0.1, 0.09, 0.08, 0.07, 0.05], ms[2], 6))
    z = p[-1][1]; o += [ico(0.13, (v(z), 0, z + 0.08), GOLD, 1)]
    return o


def fenster(x, z, r, form, kante, laden, tief=0.42, y=0.0, blumen=True):
    """Fenster in der Seitenwand (x-Seite), geht durch die Wand; form 0 rund, 1 Rechteck mit Läden, 2 oval, 3 Spitzbogen"""
    s = 1 if x > 0 else -1; o = []
    if form == 0: o += [oval(r, r, tief - 0.16, (0, 0, 0), LICHT, 14), rahmen(r, r, 0.075, (0, tief / 2 - 0.08, 0), kante, 14)]
    elif form == 1: o += [box((r * 1.7, tief - 0.16, r * 1.9), (0, 0, 0), LICHT)] + [rohr([(sx * r * 0.88, tief / 2 - 0.08, -r), (sx * r * 0.88, tief / 2 - 0.08, r)], 0.07, kante, 5) for sx in (-1, 1)] + [rohr([(-r, tief / 2 - 0.08, sz * r), (r, tief / 2 - 0.08, sz * r)], 0.08, kante, 5) for sz in (-1, 1)] + [latte(sx * r * 1.45, tief / 2 - 0.04, r * 2.05, laden, 0, r * 0.95, 0.06, -r * 1.02) for sx in (-1, 1)]
    elif form == 2: o += [oval(r * 1.35, r * 0.9, tief - 0.16, (0, 0, 0), LICHT, 16), rahmen(r * 1.35, r * 0.9, 0.08, (0, tief / 2 - 0.08, 0), kante, 16)]
    else:
        sp = [(-r * 0.75, -r), (r * 0.75, -r), (r * 0.75, r * 0.35), (r * 0.42, r * 0.95), (0, r * 1.35), (-r * 0.42, r * 0.95), (-r * 0.75, r * 0.35)]
        o += [prism(sp, tief - 0.16, (0, 0, 0), LICHT, plane="XZ"), rohr([(a, tief / 2 - 0.08, b) for a, b in sp + sp[:1]], 0.07, kante, 5)]
    k = r * (1.3 if form == 3 else 0.95 if form != 2 else 0.85)
    o += [box((0.05, tief - 0.1, k * 1.95), (0, 0, 0), kante), box((r * 1.9 if form != 3 else r * 1.4, tief - 0.1, 0.05), (0, 0, 0), kante)]
    if blumen:
        o.append(prism([(-r * 1.1, -0.1), (r * 1.1, -0.1), (r * 1.25, 0.1), (-r * 1.25, 0.1)], 0.24, (0, tief / 2 + 0.06, -r - 0.2), laden, plane="XZ"))
        for t in (-0.8, -0.25, 0.3, 0.85): o += [busch((t * r, tief / 2 + 0.07, -r - 0.04), 0.13, (LAUB, LAUB2), (1, 0.9, 0.9), 1, 0.1, R)] + bluete((t * r + 0.05, tief / 2 + 0.2, -r + 0.03), 0.09, (ROSA, GELB, BWEISS)[int(t * 4) % 3], GELB, 5)
    m = Matrix.Translation((x, y, z)) @ Matrix.Rotation(-s * pi / 2, 4, "Z")
    for q in o: q.matrix_world = m @ q.matrix_basis
    return o


def zeichen(i, x, y, z, r):  # Wappen im Giebel, je Haus ein anderes
    o = [oval(r, r, 0.1, (x, y, z), KANTE[i] if i != 2 else CREME, 16), rahmen(r, r, 0.05, (x, y + 0.03, z), S[i]["d"][0] if i != 2 else WD, 16)]; y += 0.07
    if i == 0: o += [oval(r * 0.42, r * 0.42, 0.08, (x, y, z), GOLD, 12)] + [flaeche([(x + cos(a - 0.16) * r * 0.5, y, z + sin(a - 0.16) * r * 0.5), (x + cos(a + 0.16) * r * 0.5, y, z + sin(a + 0.16) * r * 0.5), (x + cos(a) * r * 0.85, y, z + sin(a) * r * 0.85)], [(0, 1, 2)], GOLD, True) for a in (k / 10 * tau for k in range(10))]
    elif i == 1:  # Sterne
        for dx, dz, g in ((0, 0.05, 0.62), (0.5, 0.42, 0.24), (-0.5, -0.4, 0.24)):
            p = [(x + dx * r + sin(k / 10 * tau) * r * g * (1 if k % 2 == 0 else 0.42), y, z + dz * r + cos(k / 10 * tau) * r * g * (1 if k % 2 == 0 else 0.42)) for k in range(10)]
            o.append(flaeche(p + [(x + dx * r, y + 0.05, z + dz * r)], [(k, (k + 1) % 10, 10) for k in range(10)], S[1]["d"][0]))
    elif i == 2: o += bluete((x, y, z), r * 0.8, ROSA, GELB, 7)
    else:  # Pilz
        g = r * 0.95
        o += [prism([(-0.17 * g, -0.7 * g), (0.17 * g, -0.7 * g), (0.13 * g, 0.05 * g), (-0.13 * g, 0.05 * g)], 0.05, (x, y, z), WL, plane="XZ"), prism([(cos(a) * 0.72 * g, sin(a) * 0.72 * g) for a in (k / 8 * pi for k in range(9))], 0.07, (x, y, z), S[3]["d"][0], plane="XZ")]
        o += [oval(q * g, q * g, 0.03, (x + a * g, y + 0.04, z + b * g), BWEISS, 8) for a, b, q in ((-0.3, 0.3, 0.12), (0.12, 0.45, 0.1), (0.4, 0.2, 0.09))]
    return o


def haus(i, st):
    c, ka = S[i], KANTE[i]; r, T, h = (2.0, 0.15, 2.4) if st == 2 else (2.3, 0.28, 2.6)
    p = profil(i, r, h); o = [box((2 * r, 2 * r, 0.12 if st == 2 else 0.15), (0, 0, 0.06 if st == 2 else 0.075), WL, 0.01)]
    bo = 0.12 if st == 2 else 0.15
    for k in range(7 if st == 2 else 8): o.append(box((0.03, 2 * r - 0.35, 0.012), (-r + 0.5 + k * 0.5, 0, bo + 0.003), WD))
    spitz = i == 3
    oben = lambda x: h if spitz else hoehe(p, x) - 0.03
    n = round(2 * r / 0.33)
    if st == 2:  # senkrechte Bretter, vorn und hinten bis unters Dach
        for y in (-r + T / 2, r - T / 2):
            for k in range(n):
                a, b = -r + 2 * r * k / n + 0.008, -r + 2 * r * (k + 1) / n - 0.008; u = 2.15 if y > 0 and max(abs(a), abs(b)) < 0.7 else bo
                o.append(prism([(a, u), (b, u), (b, oben(b)), (a, oben(a))], T + 0.02 * (k % 2), (0, y, 0), c["w"] if k % 3 else c["w2"], plane="XZ"))
        for x in (-r + T / 2, r - T / 2):
            for k in range(n - 1): o.append(box((T + 0.02 * (k % 2), (2 * r - 2 * T) / (n - 1) - 0.016, h - bo), (x, -r + T + (2 * r - 2 * T) / (n - 1) * (k + 0.5), (h + bo) / 2), c["w"] if k % 3 else c["w2"]))
    else:  # liegende Rundstämme mit gekreuzten hellen Köpfen, Giebel aus Brettern
        lr = 0.17; z = bo + lr; k = 0
        while z < h - 0.05:
            m = c["w"] if k % 3 else c["w2"]
            for y in (-r + lr, r - lr):
                if y > 0 and z < 2.15:
                    for s in (-1, 1): o.append(cyl(lr, r + 0.2 - 0.62, (s * (r + 0.2 + 0.62) / 2, y, z), m, 6, rot=(0, pi / 2, 0)))
                else: o.append(cyl(lr, 2 * r + 0.4, (0, y, z), m, 6, rot=(0, pi / 2, 0)))
                if k % 2 == 0: o.append(cyl(lr * 0.8, 2 * r + 0.42, (0, y, z), STIRN, 6, rot=(0, pi / 2, 0))) if not (y > 0 and z < 2.15) else o.extend([cyl(lr * 0.8, 0.1, (s * (r + 0.17), y, z), STIRN, 6, rot=(0, pi / 2, 0)) for s in (-1, 1)])
            for x in (-r + lr, r - lr):
                if z + lr < h - 0.05: o.append(cyl(lr, 2 * r + 0.36, (x, 0, z + lr), m, 6, rot=(pi / 2, 0, 0)))
            z += lr * 1.9; k += 1
        # dünne Füllung zwischen den Stämmen, sonst scheint drinnen der Himmel durch die Ritzen
        w = r - lr; H = h + 0.04
        o += [box((2 * w, 0.08, H), (0, -w, H / 2), c["w"])] + [box((0.08, 2 * w, H), (s * w, 0, H / 2), c["w"]) for s in (-1, 1)]
        o += [box((w - 0.62, 0.08, H), (s * (w + 0.62) / 2, w, H / 2), c["w"]) for s in (-1, 1)] + [box((1.26, 0.08, H - 2.16), (0, w, (H + 2.16) / 2), c["w"])]
        if not spitz:
            for y in (-r + lr, r - lr):
                for k in range(n):
                    a, b = -r + 2 * r * k / n + 0.008, -r + 2 * r * (k + 1) / n - 0.008
                    o.append(prism([(a, h - 0.1), (b, h - 0.1), (b, max(h - 0.05, oben(b))), (a, max(h - 0.05, oben(a)))], 0.2 + 0.03 * (k % 2), (0, y, 0), c["w2"] if k % 2 else c["w"], plane="XZ"))
        else: o += [box((2 * r, 0.24, 0.24), (0, y, h - 0.05), WM, 0.02) for y in (-r + lr, r - lr)] + [box((0.24, 2 * r, 0.24), (x, 0, h - 0.05), WM, 0.02) for x in (-r + lr, r - lr)]
        for a in range(4):  # Feldstein-Sockel
            for k in range(8):
                t = -r + 0.3 + k * (2 * r - 0.6) / 7
                if a == 1 and abs(t) < 0.95: continue
                w = a * pi / 2; o.append(stein((cos(w) * (r + 0.02) - sin(w) * t, sin(w) * (r + 0.02) + cos(w) * t, 0.08), 0.21, STEIN if k % 2 else STEIN2, R, 0.75))
    if st == 2:
        for x in (-r + 0.06, r - 0.06):
            for y in (-r + 0.06, r - 0.06): o.append(rohr([(x, y, 0), (x + 0.02, y, h * 0.5), (x, y, h)], [0.15, 0.12, 0.14], ka, 6))
    o += zipfeldach(p, c["d"], ka) if spitz else satteldach(p, -r - 0.42, r + 0.42, c["d"], ka)
    # Türrahmen: rund, eckig mit Balken, runder Hobbit-Rahmen, Spitzbogen; die Öffnung bleibt 1.2 x 2.15
    ty = r - T / 2; q = 0.09
    for x in (-0.68, 0.68): o.append(rohr([(x, ty, 0), (x * 1.02, ty, 1.1), (x, ty, 2.2)], [0.15, 0.12, 0.13] if st == 2 else [0.2, 0.17, 0.18], ka, 7))
    if i in (0, 2): o.append(rohr([(cos(a) * 0.86, ty + 0.03, 2.2 + sin(a) * 0.3) for a in (k / 8 * pi for k in range(9))], 0.13 if st == 2 else 0.16, ka, 6))
    elif i == 1: o += [rohr([(-0.95, ty + 0.03, 2.26), (0, ty + 0.03, 2.3), (0.95, ty + 0.03, 2.26)], 0.16, ka, 6)]
    else: o += [rohr([(-0.85, ty + 0.03, 2.2), (-0.45, ty + 0.03, 2.32), (0, ty + 0.03, 2.5), (0.45, ty + 0.03, 2.32), (0.85, ty + 0.03, 2.2)], 0.12, ka, 6)]
    for s in (-1, 1): o += fenster(s * (r - T / 2), 1.5, 0.42 if st == 2 else 0.48, i, ka, c["d"][0] if i != 2 else WM, T + 0.24)
    zh = [h + 0.95, h + 0.72, h + 0.78][i] if not spitz else 0
    if not spitz: o += zeichen(i, 0, r + 0.06, zh, 0.4 if st == 2 else 0.5); o += [oval(0.3, 0.3, 0.1, (0, -r - 0.02, zh), LICHT, 12), rahmen(0.3, 0.3, 0.06, (0, -r - 0.05, zh), ka, 12)]
    else:  # Gaube mit eigenem Zipfel und Pilz-Wappen
        gy, gz = r * 0.76, h + 0.72
        o += [box((0.95, 0.8, 0.95), (0.0, gy - 0.3, gz), c["w"])] + zeichen(3, 0, gy + 0.13, gz, 0.4) + [platte([(s * 0.72, gy + 0.32, gz + 0.32), (s * 0.72, gy - 0.9, gz + 0.32), (0, gy - 0.9, gz + 1.05), (0, gy + 0.36, gz + 1.05)], c["d"][1], 0.1) for s in (-1, 1)] + [rohr([(s * 0.72, gy + 0.33, gz + 0.34), (0, gy + 0.37, gz + 1.08)], 0.06, ka, 5) for s in (-1, 1)]
    if st == 2:
        o += [oval(0.85, 0.36, 0.13, (0, 0, 0), STEIN, 12, 3)]; o[-1].rotation_euler = (pi / 2, 0, 0); o[-1].location = (0, r + 0.3, 0.06)
        o += laterne(1.1, r + 0.4, 1.95)
    else:
        # Kamin aus Feldstein, Veranda mit Vordach
        kx, ky = 1.15, -1.2; zt = p[-1][1] + (0.35 if i != 3 else -0.75); z0 = hoehe(p, kx if not spitz else 1.2) - 0.4
        o.append(dreh([(0.44, z0), (0.36, (z0 + zt) / 2), (0.33, zt - 0.1), (0.42, zt - 0.06), (0.42, zt + 0.08), (0.28, zt + 0.1)], 8, STEIN, (kx, ky, 0)))
        for k in range(10): a = k * 2.4; o.append(stein((kx + cos(a) * 0.35, ky + sin(a) * 0.35, z0 + 0.25 + k * (zt - z0 - 0.5) / 10), 0.14, STEIN2, R))
        o += [cyl(0.2, 0.3, (kx, ky, zt + 0.2), mat("Ton", (0.82, 0.42, 0.25)), 8, r2=0.15)]
        for k in range(9): o.append(box((0.35, 0.98, 0.13), (-1.44 + k * 0.36, r + 0.53, 0.085), WL if k % 2 else WM, 0.015))
        for x in (-1.45, 1.45):
            o += [rohr([(x, r + 0.92, 0), (x * 1.03, r + 0.92, 0.9), (x * 0.98, r + 0.92, 2.25)], [0.14, 0.1, 0.12], ka if i != 2 else RINDE, 7), rohr([(x, r + 0.9, 0.95), (x, r + 0.1, 0.95)], 0.06, WM, 5)]
            o += [latte(x, r + y_, 0.82, c["d"][1] if i != 2 else WL, pi / 2, 0.16, 0.05, 0.13) for y_ in (0.3, 0.52, 0.74)]
        for k in range(9):  # Vordach, leicht gewölbt
            x0, x1 = -1.75 + k * 3.5 / 9 + 0.01, -1.75 + (k + 1) * 3.5 / 9 - 0.01; g = lambda x: 0.22 * (1 - (x / 1.75) ** 2)
            o.append(platte([(x0, r + 1.05, 2.22 + g(x0)), (x1, r + 1.05, 2.22 + g(x1)), (x1, r - 0.05, 2.62 + g(x1)), (x0, r - 0.05, 2.62 + g(x0))], (c["d"][1], c["d"][0])[k % 2], 0.09))
        o += laterne(1.2, r + 0.5, 1.9)[:3] + [rohr([(1.2, r + 0.5, 2.02), (1.2, r + 0.5, 2.45)], 0.015, EISEN, 4)]
        o += [dreh([(0.18, 0), (0.26, 0.3), (0.29, 0.36)], 8, mat("Ton", (0.82, 0.42, 0.25)), (-1.1, r + 0.6, 0.14)), busch((-1.1, r + 0.6, 0.66), 0.3, (LAUB, LAUB2), (1, 1, 1), 1, 0.12, R)]
        for a in (0.6, 1.6, 2.6): o += bluete((-1.1 + cos(a) * 0.26, r + 0.6 + sin(a) * 0.26, 0.76), 0.12, (GELB, BWEISS, ROSA, GELB)[i], GELB, 6, (cos(a), sin(a), 0.4))
        if i == 1: o += [rohr([(0, -0.4, p[-1][1]), (0, -0.4, p[-1][1] + 0.75)], 0.025, EISEN, 5), prism([(-0.4, 0), (0.05, -0.12), (0.05, 0.12)], 0.04, (0, -0.4, p[-1][1] + 0.55), GOLD, plane="YZ"), box((0.04, 0.5, 0.05), (0, -0.25, p[-1][1] + 0.55), GOLD)]
    if i == 2:  # Blumen und Pilze auf dem Grasdach
        for k in range(16):
            y = R.uniform(-r, r); x = R.uniform(-0.75, 0.75) * r; z = hoehe(p, x) + 0.1
            o += bluete((x, y, z + 0.06), 0.12, (ROSA, GELB, BWEISS)[k % 3], GELB, 5, (x * 0.4, 0, 1)) if k % 4 else [busch((x, y, z), 0.2, (GRAS3, GRAS2), (1, 1, 0.8), 1, 0.15, R)]
    return join(o, "Haus%s%d" % ("Huette" if st == 2 else "Block", i))


def schild(i):
    c = S[i]
    o = [rohr([(x, 0, -0.1), (x * 1.02, 0, 0.8), (x, 0, 1.55)], [0.11, 0.085, 0.09], RINDE, 6, 0.06, R) for x in (-0.76, 0.76)]
    o += [oval(0.92, 0.33, 0.08, (0, 0.04, 1.3), WL, 16, 6), oval(0.98, 0.39, 0.05, (0, 0.01, 1.3), KANTE[i] if i != 2 else c["w"], 16, 6)]
    for s in (-1, 1): o += [platte([(s * 1.08, -0.2, 1.62), (s * 1.08, 0.28, 1.62), (0, 0.28, 1.9), (0, -0.2, 1.9)], c["d"][0], 0.07)]
    return join(o, "HausSchild%d" % i)


out = [f(i) for i in range(4) for f in (bauplatz, zelt, lambda i: haus(i, 2), lambda i: haus(i, 3), schild)]
export(os.path.join(D, "..", "models", "wohnhaus.glb"), out)
for o in out: print("%-14s %5d Dreiecke %s" % (o.name, tri([o]), [round(x, 2) for x in [v for b in (o.bound_box[0], o.bound_box[6]) for v in b]]))
if len(sys.argv) > 1:
    for k, nm in ((0, "platz"), (1, "zelt"), (2, "huette"), (3, "block")):
        l = [out[i * 5 + k] for i in range(4)]
        for i, o in enumerate(l): o.location = ((i % 2) * 6.8, (i // 2) * -7.5, 0)
        for i, o in enumerate(l): render_icon(os.path.join(sys.argv[1], "h_%s%d.png" % (nm, i)), [o], 420, cam_dir=((-0.7, 0.8, -0.6, 0.7)[i], 1.6, 0.55))
