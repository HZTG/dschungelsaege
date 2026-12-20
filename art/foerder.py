# Update 93 "Fließbänder & Lager": Bandstück (2 m, Laufrichtung +Y), Einwurf-Trichter, Lagerhalle, Helfer-Schubkarre.
# Blender: z oben, Front +Y (= Godot -Z). -> models/foerder.glb
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
random.seed(93)
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
IRON = mat("Iron", (0.28, 0.28, 0.31), 0.8, 0.4); STEEL = mat("Stahl", (0.62, 0.64, 0.68), 0.9, 0.3)
WD = mat("WoodDark", (0.36, 0.22, 0.11)); WM = mat("WoodMid", (0.58, 0.38, 0.21)); WL = mat("WoodLight", (0.76, 0.54, 0.32))
RED = mat("Rot", (0.78, 0.22, 0.16)); YEL = mat("Gelb", (0.95, 0.75, 0.2)); ROOF = mat("Dach", (0.55, 0.2, 0.14))
RUB = mat("Gummi", (0.13, 0.12, 0.12)); GREEN = mat("Gruen", (0.32, 0.5, 0.26))
out = []

# ---- Bandstueck: Holzgestell mit Seitenleisten und Rollen. Oberkante Band bei z 0.72 (Band selbst kommt aus Godot)
b = []
for y in (-0.8, 0.8):
    for s in (-1, 1):
        b.append(box((0.1, 0.1, 0.68), (s * 0.48, y, 0.34), WD, 0.01))                 # Beine
    b.append(box((1.0, 0.08, 0.08), (0, y, 0.22), WM))                                 # Querstrebe unten
for s in (-1, 1):
    b.append(box((0.07, 2.0, 0.16), (s * 0.48, 0, 0.72), WM, 0.01))                     # Seitenleisten
    b.append(box((0.03, 2.0, 0.03), (s * 0.48, 0, 0.81), YEL))                          # gelbe Kante
for i in range(5):
    b.append(cyl(0.06, 0.9, (0, -0.8 + i * 0.4, 0.62), STEEL, 8, rot=(0, math.pi / 2, 0)))  # Rollen
out.append(join(b, "BandStueck"))

# ---- Einwurf-Trichter: grosser Holztrichter auf Stelzen, Rutsche nach vorne (+Y) zum Bandanfang
t = []
for x in (-0.7, 0.7):
    for y in (-0.7, 0.7):
        t.append(box((0.14, 0.14, 1.5), (x, y, 0.75), WD, 0.01))
for i, (w, z) in enumerate(((1.0, 1.55), (1.3, 1.85), (1.6, 2.15))):
    for s in (-1, 1):
        t.append(box((w * 2, 0.08, 0.32), (0, s * w, z), WM if i % 2 else WL, 0.01))
        t.append(box((0.08, w * 2, 0.32), (s * w, 0, z), WM if i % 2 else WL, 0.01))
t.append(box((0.9, 1.2, 0.08), (0, 0.9, 1.05), WM, 0.01, rot=(0.45, 0, 0)))           # Rutsche
for s in (-1, 1):
    t.append(box((0.06, 1.2, 0.2), (s * 0.45, 0.9, 1.12), WD, rot=(0.45, 0, 0)))
t.append(box((1.2, 0.06, 0.5), (0, -1.05, 2.6), RED, 0.01))                             # Schild hinten
out.append(join(t, "Trichter"))

# ---- Lagerhalle: offenes Dach auf acht Pfosten, Boden mit Bohlen, drei Boxen fuer Staemme
h = [box((6.0, 4.0, 0.2), (0, 0, 0.1), WD, 0.02)]
for x in (-2.8, 0, 2.8):
    for y in (-1.8, 1.8):
        h.append(box((0.22, 0.22, 3.4), (x, y, 1.8), WM, 0.02))
for x in (-1.4, 1.4):
    h.append(box((0.1, 3.6, 1.2), (x, 0, 0.8), WL, 0.01))                                # Trennwaende
h.append(box((6.0, 0.15, 1.0), (0, 1.85, 0.7), WL, 0.01))                                 # Rueckwand
for s in (-1, 1):
    h.append(box((6.6, 2.5, 0.14), (0, s * 1.15, 3.75), ROOF, 0.02, rot=(s * -0.38, 0, 0)))  # Satteldach
h.append(box((6.7, 0.2, 0.2), (0, 0, 4.2), WD))                                            # First
h.append(box((2.6, 0.08, 0.6), (0, -2.05, 3.1), YEL, 0.01))                                # Schild
out.append(join(h, "Lagerhalle"))

# ---- Helfer-Schubkarre (kleiner, gruen) mit festen Staemmen drin
k = [box((0.75, 0.95, 0.07), (0, 0.1, 0.45), WM, 0.01)]
for s in (-1, 1):
    k.append(box((0.06, 1.0, 0.34), (s * 0.4, 0.1, 0.62), GREEN, 0.01, rot=(0, s * 0.16, 0)))
    k.append(box((0.06, 1.8, 0.06), (s * 0.26, -0.1, 0.38), WD, rot=(-0.12, 0, 0)))
k.append(box((0.8, 0.06, 0.32), (0, 0.6, 0.62), GREEN, 0.01, rot=(-0.3, 0, 0)))
k.append(box((0.8, 0.06, 0.28), (0, -0.4, 0.6), GREEN, 0.01, rot=(0.2, 0, 0)))
k.append(cyl(0.24, 0.09, (0, 0.82, 0.25), RUB, 12, rot=(0, math.pi / 2, 0)))
for i, (x, z) in enumerate(((-0.17, 0.62), (0.17, 0.62), (0, 0.85))):
    k.append(cyl(0.17, 0.85, (x, 0.1, z), WL if i != 2 else WM, 8, rot=(math.pi / 2, 0, 0)))
out.append(join(k, "HelferKarre"))

export(os.path.join(M, "foerder.glb"), out)
print("ok")
