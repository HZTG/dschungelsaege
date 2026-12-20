# Update 97 "Helfer-Schule": Uebungsplatz am Helfer-Markt + Rang-Ausruestung fuer Helfer.
# Blender: z oben, Front +Y (= Godot -Z). -> models/helferschule.glb (geladen von helferschule.gd)
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
random.seed(97)
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
IRON = mat("Iron", (0.28, 0.28, 0.31), 0.8, 0.4); STEEL = mat("Steel", (0.8, 0.82, 0.88), 0.9, 0.25)
GOLD = mat("Gold", (1.0, 0.78, 0.25), 1.0, 0.25)
WD = mat("WoodDark", (0.36, 0.22, 0.11)); WM = mat("WoodMid", (0.58, 0.38, 0.21)); WL = mat("WoodLight", (0.76, 0.54, 0.32))
BARK = mat("Rinde", (0.32, 0.2, 0.1)); RING = mat("Jahresringe", (0.86, 0.68, 0.42))
ROPE = mat("Seil", (0.78, 0.66, 0.42)); RED = mat("Rot", (0.78, 0.22, 0.16)); LEATHER = mat("Leder", (0.42, 0.24, 0.12))
PAPER = mat("Papier", (0.95, 0.9, 0.75)); CLOTH = mat("Tuch", (1.0, 1.0, 1.0))  # Tuch wird in Godot pro Rang eingefaerbt
out = []

# ---- Uebungsklotz: dicker Stumpf, liegender Stamm drauf mit Kerben, Axt steckt drin. Ursprung am Boden.
k = [cyl(0.62, 0.7, (0, 0, 0.35), BARK, 10), cyl(0.58, 0.04, (0, 0, 0.71), RING, 10)]
for i in range(6):
    a = i * math.tau / 6 + 0.3
    k.append(box((0.2, 0.3, 0.16), (math.cos(a) * 0.62, math.sin(a) * 0.62, 0.06), BARK, 0.02, rot=(0, 0, a)))
k.append(cyl(0.26, 1.5, (0, 0, 0.98), BARK, 8, rot=(0, math.pi / 2, 0)))
for s in (-1, 1):
    k.append(cyl(0.24, 0.03, (0.76 * s, 0, 0.98), RING, 8, rot=(0, math.pi / 2, 0)))
for x in (-0.35, 0.05, 0.4):
    k.append(box((0.08, 0.12, 0.1), (x, -0.2, 1.17), RING, rot=(0.6, 0, 0)))
k += [box((0.06, 0.06, 0.6), (0.2, 0.08, 1.55), WM, 0.01),
      prism([(0.05, 1.22), (0.05, 1.36), (0.28, 1.3), (0.26, 1.18)], 0.05, (0.2, 0, 0), STEEL)]
out.append(join(k, "Uebungsklotz"))

# ---- Uebungsring: 8 Pfosten im Kreis (r 2.8) mit durchhaengendem Seil, vorne eine Luecke als Eingang.
r = []
R = 2.8
n = 9
pts = []
for i in range(n):
    a = math.pi / 2 + 0.45 + i * (math.tau - 0.9) / (n - 1)
    p = (math.cos(a) * R, math.sin(a) * R)
    pts.append(p)
    r.append(box((0.16, 0.16, 1.0), (p[0], p[1], 0.5), WD, 0.02))
    r.append(box((0.22, 0.22, 0.06), (p[0], p[1], 1.02), WM, 0.01))
for i in range(n - 1):
    (x1, y1), (x2, y2) = pts[i], pts[i + 1]
    for t in range(4):  # Seil haengt in der Mitte etwas durch
        u = (t + 0.5) / 4
        sag = 0.12 * math.sin(u * math.pi)
        dx, dy = x2 - x1, y2 - y1
        L = math.hypot(dx, dy) / 4
        r.append(box((L + 0.02, 0.05, 0.05), (x1 + dx * u, y1 + dy * u, 0.88 - sag), ROPE, rot=(0, 0, math.atan2(dy, dx))))
out.append(join(r, "Uebungsring"))

# ---- Rangtafel: Bretterwand auf zwei Pfosten, 5 Rang-Kerben mit Messingnaegeln, Schild "Helfer-Schule". Ursprung Boden.
t = []
for x in (-1.0, 1.0):
    t.append(box((0.16, 0.16, 2.2), (x, 0, 1.1), WD, 0.02))
for i in range(4):
    t.append(box((2.1, 0.07, 0.3), (random.uniform(-0.02, 0.02), 0.03, 0.75 + i * 0.31), WM if i % 2 else WL, 0.01))
t.append(box((2.3, 0.1, 0.08), (0, 0.06, 0.58), WD))
t.append(box((2.3, 0.1, 0.08), (0, 0.06, 1.96), WD))
for i in range(5):
    x = -0.8 + i * 0.4
    t.append(box((0.07, 0.04, 0.16 + 0.1 * i), (x, 0.08, 0.84 + 0.05 * i), WD))  # Kerben werden hoeher
    t.append(cyl(0.035, 0.04, (x, 0.09, 1.35), GOLD if i == 4 else IRON, 6, rot=(math.pi / 2, 0, 0)))
t.append(box((1.6, 0.08, 0.36), (0, 0.06, 2.22), PAPER, 0.01))
t.append(box((2.5, 0.7, 0.06), (0, 0.18, 2.5), RED, 0.01, rot=(0.35, 0, 0)))
out.append(join(t, "Rangtafel"))

# ---- Ausruestung (Einheitsgroesse: Ring-Radius 0.5, Godot skaliert auf die Helfer-Breite). Ursprung = Ringmitte.
def band(rad, h, m, segs=10):
    o = []
    for i in range(segs):
        a = i * math.tau / segs
        o.append(box((2 * math.pi * rad / segs + 0.02, 0.06, h), (math.cos(a) * rad, math.sin(a) * rad, 0), m, rot=(0, 0, a + math.pi / 2)))
    return o

# Halstuch: Tuchring + Dreieck vorne + Knoten
h = band(0.5, 0.14, CLOTH) + [prism([(-0.2, 0.05), (0.2, 0.05), (0, -0.3)], 0.04, (0, 0.53, 0), CLOTH, plane='XZ')]
h.append(ico(0.07, (0, 0.55, 0.0), CLOTH, 1))
out.append(join(h, "Halstuch"))

# Werkzeuggurt: Lederband, Schnalle, zwei Taschen, Hammer
g = band(0.5, 0.12, LEATHER) + [box((0.16, 0.05, 0.14), (0, 0.53, 0), GOLD, 0.01)]
for s in (-1, 1):
    g.append(box((0.18, 0.12, 0.2), (0.42 * s, 0.25, -0.08), LEATHER, 0.02, rot=(0, 0, -0.5 * s)))
g += [box((0.05, 0.05, 0.32), (-0.5, -0.1, -0.12), WM), box((0.16, 0.08, 0.08), (-0.5, -0.1, 0.06), IRON, 0.01)]
out.append(join(g, "Gurt"))

# Rueckenaxt (Meister): goldene Axt quer auf dem Ruecken mit Riemen
a = [box((0.06, 0.06, 1.0), (0, -0.55, 0), WD, 0.01, rot=(0, 0.6, 0)),
     prism([(0.2, 0.35), (0.3, 0.45), (0.5, 0.25), (0.36, 0.15)], 0.06, (0, -0.57, 0), GOLD, plane='XZ', sharp={2})]
a.append(box((0.08, 0.04, 0.9), (0, -0.52, 0), LEATHER, rot=(0, -0.7, 0)))
out.append(join(a, "Rueckenaxt"))

export(os.path.join(M, "helferschule.glb"), out)
print("OK helferschule", [o.name for o in out])
