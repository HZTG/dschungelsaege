# Runde 222: nackter Oberkörper (Brust, Rücken) und hochgekrempelte Ärmel, passend auf die Teile aus art/figur218.py.
# Dazu textures/tattoos.png: fünf Tattoos nebeneinander. Rot = Farbe, Grün = dunkle Linie, Blau = heller Glanz (shaders/figur.gdshader).
import os
import sys
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
from figur_kit import *
from PIL import Image, ImageDraw, ImageFilter
import numpy as np
reset()
pi = math.pi
D = os.path.dirname(__file__)
HAUT = mat("Haut", (0.95, 0.68, 0.5)); F1 = mat("F1Stoff", (0.8, 0.12, 0.1)); TUPF = mat("Sommersprosse", (0.72, 0.42, 0.27))
f = Figur(1.0, schulter=0.33, brust=0.35, taille=0.26, huefte=0.26, tief=1.12, arm=1.12, bein=1.05)
A_, SX = f.f["arm"], f.schulter(1)[0]
A = lambda s, dx, y, z: Vector((s * (SX + dx), y, z))
ziel = loft_z(rumpf_bei(f, 0.46, 1.32), HAUT, 10)
bpy.context.view_layer.update()
aus = [join([loft_z(rumpf_bei(f, 0.46, 1.32, 0.002), HAUT, 20), loft_z([(1.27, 0.15, 0.13, 0.12, 0), (1.34, 0.125, 0.115, 0.1, 0)], HAUT, 10),
             *[knolle((s * 0.12, 0.2, 1.05), 0.13, 0.062, 0.085, HAUT, 10, 5) for s in (-1, 1)],
             *[scheibe(ziel, s * 0.14, 1.03, 0.036, 0.034, TUPF, 0.02, -0.018) for s in (-1, 1)], scheibe(ziel, 0, 0.76, 0.03, 0.04, TUPF, 0.02, -0.001)], "Brust_Torso", f.pivot("Torso"))]


def krempel(s):
    d = A_
    pf = [(A(s, -0.095, 0, 1.15), 0.05 * d, 0.07 * d), (A(s, -0.03, 0, 1.1), 0.099 * d, 0.107 * d), (A(s, 0.0, 0, 1.04), 0.097 * d, 0.1 * d), (A(s, 0.01, 0, 0.955), 0.089 * d, 0.093 * d), (A(s, 0.011, 0.004, 0.94), 0.086 * d, 0.088 * d)]
    w = lambda z, h, r: loft_pfad([(A(s, 0.011, 0.005, z + q * h), (r + p) * d, (r + p) * d) for q, p in ((1, -0.012), (0.75, 0.004), (0.2, 0.004), (0, -0.012))], F1, 8)
    return [loft_pfad(pf, F1, 8), w(0.94, 0.045, 0.1), w(0.905, 0.045, 0.098)]


aus += [join(krempel(s), "Krempel_Arm" + k, f.pivot("Arm" + k)) for s, k in ((-1, "L"), (1, "R"))]
export(os.path.join(D, "..", "models", "figur222.glb"), aus)

# ---------------------------------------------------------------- Tattoos
N, S = 128, 6
W = N * S
P = lambda x, y: ((x * 0.44 + 0.5) * W, (0.5 - y * 0.44) * W)     # -1..1, y nach oben


def motiv(flaechen, linien, glanz, hell=()):
    """flaechen: Umrisse in der Farbe, hell: Umrisse in Creme (beide mit dunklem Rand), linien/glanz: [Punkte, Breite]"""
    k = [Image.new("L", (W, W), 0) for _ in range(3)]
    d = [ImageDraw.Draw(i) for i in k]
    def strich(q, pts, b, wert=255):
        b *= W
        ps = [P(*p) for p in pts]
        q.line(ps, fill=wert, width=int(b), joint="curve")
        for x, y in ps:
            q.ellipse((x - b / 2, y - b / 2, x + b / 2, y + b / 2), fill=wert)
    for ebene, umrisse in ((0, flaechen), (2, hell)):
        for u in umrisse:
            for e in range(3):
                d[e].polygon([P(*p) for p in u], fill=255 if e == ebene else 0)
            strich(d[1], u + u[:1], 0.034)
    for q, li in ((d[1], linien), (d[2], glanz)):
        for pts, b in li:
            strich(q, pts, b)
    k = [np.asarray(i.resize((N, N), Image.LANCZOS)) for i in k]
    return np.dstack(k)


kreis = lambda x, y, r, a0=0.0, a1=2 * pi, n=40, ry=None: [(x + r * math.cos(a0 + (a1 - a0) * i / n), y + (ry or r) * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]
herz = [(0.92 * math.sin(t) ** 3, 0.1 + 0.058 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))) for t in [2 * pi * i / 80 for i in range(80)]]
band = lambda dy: [(x, dy - 0.18 * x * x + 0.05 * math.sin(x * 4)) for x in [i / 12 - 1 for i in range(25)]]
schleife = band(0.14) + band(-0.17)[::-1]
HERZ = motiv([herz], [([(-0.55, 0.0), (0.55, 0.0)], 0.02), ([(-0.35, -0.09), (0.38, -0.09)], 0.014)], [(kreis(-0.42, 0.5, 0.2, 1.7, 3.3, 12), 0.05)], [schleife])
rund = kreis(0, 0, 0.72, pi + 0.35, 2 * pi - 0.35, 30, 0.72)
fluke = lambda s: [(s * 0.93, 0.02), (s * 0.5, -0.1), (s * 0.66, -0.2), (s * 0.44, -0.5), (0.0, -0.66), (0.0, -0.95), (s * 0.55, -0.72), (s * 0.82, -0.3), (s * 0.98, -0.36)]
ANKER = motiv([fluke(1), fluke(-1), [(-0.1, 0.5), (0.1, 0.5), (0.13, -0.8), (0.0, -0.98), (-0.13, -0.8)], [(-0.5, 0.42), (0.5, 0.42), (0.56, 0.3), (0.5, 0.18), (-0.5, 0.18), (-0.56, 0.3)], kreis(0, 0.72, 0.23)[:-1]],
              [], [(kreis(0, 0.72, 0.09), 0.045), ([(-0.04, 0.1), (-0.05, -0.62)], 0.022), ([(-0.4, 0.33), (0.4, 0.33)], 0.02)])
sp = [(r * math.cos(pi / 2 + i * pi / 5), r * math.sin(pi / 2 + i * pi / 5) - 0.06) for i, r in enumerate((1.0, 0.42) * 5)]
STERN = motiv([[(0, -0.06), sp[i], sp[(i + 1) % 10]] for i in range(0, 10, 2)], [], [], [[(0, -0.06), sp[i], sp[(i + 1) % 10]] for i in range(1, 10, 2)])
dreh = lambda pts, a: [(x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)) for x, y in pts]
stiel = dreh([(-0.075, 0.86), (0.075, 0.86), (0.085, 0.2), (0.065, -0.45), (0.13, -0.95), (-0.09, -0.98), (-0.075, -0.45), (-0.06, 0.2)], -0.62)
klinge = dreh([(-0.13, 0.76), (0.1, 0.78), (0.26, 0.74), (0.6, 0.98), (0.72, 0.6), (0.66, 0.2), (0.5, 0.0), (0.26, 0.36), (0.1, 0.36), (-0.13, 0.38), (-0.2, 0.57)], -0.62 + 0.0)
stiel = [(x * 1.25 - 0.06, y * 1.02) for x, y in stiel]; klinge = [(x * 1.12 - 0.12, y * 1.12 - 0.06) for x, y in klinge]
AXT = motiv([klinge], [], [([(x * 1.12 - 0.12, y * 1.12 - 0.06) for x, y in dreh([(0.57, 0.86), (0.64, 0.58), (0.55, 0.16)], -0.62)], 0.05)], [stiel])
halb = [(0.0, 1.0), (0.16, 0.62), (0.34, 0.74), (0.3, 0.3), (0.52, 0.5), (0.6, 0.34), (0.95, 0.38), (0.82, 0.12), (0.92, 0.0), (0.5, -0.3), (0.56, -0.46), (0.08, -0.4), (0.06, -0.46)]
ahorn = halb + [(-x, y) for x, y in halb[::-1]]
BLATT = motiv([ahorn], [([(0, -0.42), (0.03, -0.7), (0.1, -0.98)], 0.06)], [([(0, -0.38), (0, 0.72)], 0.024), ([(0, -0.3), (0.62, 0.2)], 0.022), ([(0, -0.3), (-0.62, 0.2)], 0.022), ([(0, 0.05), (0.2, 0.42)], 0.018), ([(0, 0.05), (-0.2, 0.42)], 0.018)])
Image.fromarray(np.hstack([HERZ, ANKER, STERN, AXT, BLATT]).astype("uint8"), "RGB").save(os.path.join(D, "..", "textures", "tattoos.png"))
