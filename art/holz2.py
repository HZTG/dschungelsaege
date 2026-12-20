# Update 92 "Holz-Kleinkram": Schubkarre, Schnitzmesser, Wackel-Turm (Podest + Rekord-Tafel), Trage-Gurte.
# Blender: z oben, Front +Y (= Godot -Z). -> models/holz2.glb
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
random.seed(92)
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
IRON = mat("Iron", (0.28, 0.28, 0.31), 0.8, 0.4); BRASS = mat("Messing", (0.9, 0.7, 0.25), 0.9, 0.3)
WD = mat("WoodDark", (0.36, 0.22, 0.11)); WM = mat("WoodMid", (0.58, 0.38, 0.21)); WL = mat("WoodLight", (0.76, 0.54, 0.32))
RED = mat("Rot", (0.78, 0.22, 0.16)); GREEN = mat("Gruen", (0.3, 0.5, 0.25)); RUB = mat("Gummi", (0.13, 0.12, 0.12))
ROPE = mat("Rope", (0.78, 0.66, 0.45)); PAPER = mat("Papier", (0.95, 0.9, 0.75)); STEEL = mat("Stahl", (0.75, 0.77, 0.8), 0.9, 0.25)
out = []

# ---- Schubkarre: rote Wanne aus Holzlatten, Rad vorn (+Y), Griffe hinten. Ursprung am Boden unter der Wanne.
k = []
k.append(box((0.9, 1.1, 0.08), (0, 0.1, 0.5), WM, 0.01))                       # Boden
for s in (-1, 1):
    k.append(box((0.07, 1.15, 0.42), (s * 0.47, 0.1, 0.7), RED, 0.01, rot=(0, s * 0.18, 0)))  # Seitenwaende schraeg
k.append(box((0.95, 0.07, 0.4), (0, 0.68, 0.7), RED, 0.01, rot=(-0.3, 0, 0)))  # Frontwand
k.append(box((0.95, 0.07, 0.32), (0, -0.46, 0.66), RED, 0.01, rot=(0.2, 0, 0)))  # Rueckwand
for s in (-1, 1):
    for z in (0.62, 0.84):
        k.append(box((0.02, 1.16, 0.04), (s * 0.51, 0.1, z), WL))              # Latten-Kanten
    k.append(box((0.07, 2.1, 0.07), (s * 0.3, -0.1, 0.42), WD, 0.01, rot=(-0.12, 0, 0)))  # Holme bis zum Griff
    k.append(cyl(0.045, 0.22, (s * 0.3, -1.2, 0.55), RUB, 8, rot=(math.pi / 2, 0, 0)))    # Gummigriffe
    k.append(box((0.05, 0.05, 0.42), (s * 0.3, -0.55, 0.2), WD, rot=(0.15, 0, 0)))        # Standbeine
k.append(cyl(0.28, 0.1, (0, 0.95, 0.28), RUB, 14, rot=(0, math.pi / 2, 0)))        # Rad
k.append(cyl(0.1, 0.12, (0, 0.95, 0.28), IRON, 8, rot=(0, math.pi / 2, 0)))
k.append(box((0.62, 0.05, 0.05), (0, 0.95, 0.28), IRON))                           # Achse
out.append(join(k, "Schubkarre"))

# ---- Schnitzmesser (in der Hand, Klinge nach +Z)
m = [box((0.035, 0.05, 0.13), (0, 0, 0.065), WM, 0.01), box((0.05, 0.06, 0.015), (0, 0, 0.135), BRASS),
     prism([(-0.02, 0.0), (0.02, 0.0), (0.0, 0.16)], 0.008, (0, 0, 0.14), STEEL, plane='XZ')]
out.append(join(m, "Messer"))

# ---- Wackel-Turm: Holzpodest mit vier Pfosten-Stuempfen und Rekord-Tafel daneben
t = [box((2.6, 2.6, 0.22), (0, 0, 0.11), WD, 0.02)]
for x in (-1.1, 1.1):
    for y in (-1.1, 1.1):
        t.append(cyl(0.16, 0.38, (x, y, 0.19), WM, 8))
for i in range(5):
    t.append(box((2.5, 0.42, 0.04), (0, -1.0 + i * 0.5, 0.235), WL))
out.append(join(t, "TurmPodest"))
s = [box((0.14, 0.14, 2.3), (0, 0, 1.15), WD), box((1.8, 0.1, 1.0), (0, 0.08, 1.9), WL, 0.02),
     box((1.9, 0.12, 0.08), (0, 0.08, 2.43), WD), box((1.9, 0.12, 0.08), (0, 0.08, 1.37), WD),
     cyl(0.05, 0.14, (-0.8, 0.12, 2.3), BRASS, 6, rot=(math.pi / 2, 0, 0)), cyl(0.05, 0.14, (0.8, 0.12, 2.3), BRASS, 6, rot=(math.pi / 2, 0, 0))]
out.append(join(s, "TurmTafel"))

# ---- Trage-Gurt: Lederschlaufe, die beim Zu-zweit-Tragen um den Riesenstamm liegt
g = [cyl(0.66, 0.12, (0, 0, 0), mat("Leder", (0.45, 0.26, 0.12)), 16, rot=(0, math.pi / 2, 0)), box((0.14, 0.1, 0.16), (0, 0, 0.66), BRASS)]
out.append(join(g, "Gurt"))

export(os.path.join(M, "holz2.glb"), out)
print("ok")
