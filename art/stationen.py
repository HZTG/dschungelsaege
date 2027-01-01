# Update 94 "Stationen-Umbau": Upgrade-Brett an jeder Station, Plaketten, Ausbau-Teile pro Stufe, Baugeruest.
# Blender: z oben, Front +Y (= Godot -Z). -> models/stationen.glb (geladen von stationen.gd)
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
random.seed(94)
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
IRON = mat("Iron", (0.28, 0.28, 0.31), 0.8, 0.4); BRASS = mat("Messing", (0.9, 0.7, 0.25), 0.9, 0.3)
GOLD = mat("Gold", (1.0, 0.78, 0.25), 1.0, 0.25)
WD = mat("WoodDark", (0.36, 0.22, 0.11)); WM = mat("WoodMid", (0.58, 0.38, 0.21)); WL = mat("WoodLight", (0.76, 0.54, 0.32))
RED = mat("Rot", (0.78, 0.22, 0.16)); GREEN = mat("Gruen", (0.3, 0.5, 0.25))
PAPER = mat("Papier", (0.95, 0.9, 0.75))
GLOW = mat("Glow", (1.0, 0.75, 0.35), emit=(1.0, 0.7, 0.3))
out = []

# ---- Upgrade-Brett: zwei Pfosten, Bretterwand mit 5 Haken, kleines Dach, oben das Stufen-Schild. Ursprung am Boden.
b = []
for x in (-1.75, 1.75):
    b.append(box((0.2, 0.2, 2.6), (x, 0, 1.3), WD, 0.02))
    b.append(box((0.34, 0.34, 0.12), (x, 0, 0.06), WD, 0.02))
for i in range(5):
    b.append(box((3.3, 0.08, 0.27), (random.uniform(-0.03, 0.03), 0.02, 0.62 + i * 0.29), WM if i % 2 else WL, 0.01))
b.append(box((3.6, 0.12, 0.1), (0, 0.06, 0.48), WD))
b.append(box((3.6, 0.12, 0.1), (0, 0.06, 2.06), WD))
for x in (-1.3, -0.65, 0, 0.65, 1.3):
    b.append(cyl(0.025, 0.12, (x, 0.1, 1.62), IRON, 6, rot=(math.pi / 2, 0, 0)))
b.append(box((4.0, 1.0, 0.08), (0, 0.25, 2.72), RED, 0.01, rot=(0.35, 0, 0)))
b.append(box((1.5, 0.1, 0.5), (0, 0.12, 2.3), PAPER, 0.01))
b.append(box((1.6, 0.12, 0.06), (0, 0.13, 2.57), WD))
b.append(box((1.6, 0.12, 0.06), (0, 0.13, 2.03), WD))
out.append(join(b, "UpgBrett"))

# ---- Plakette: Holzschild mit Rahmen und Messing-Oese. Ursprung an der Oese, Schild haengt nach unten.
p = [box((0.5, 0.06, 0.5), (0, 0, -0.3), WL, 0.02), box((0.54, 0.05, 0.05), (0, 0.02, -0.06), WD), box((0.54, 0.05, 0.05), (0, 0.02, -0.54), WD),
     box((0.05, 0.05, 0.5), (-0.25, 0.02, -0.3), WD), box((0.05, 0.05, 0.5), (0.25, 0.02, -0.3), WD),
     cyl(0.04, 0.02, (0, 0.04, 0), BRASS, 8, rot=(math.pi / 2, 0, 0))]
out.append(join(p, "Plakette"))

# ---- Ausbau-Teile pro Stufe
l = [box((0.14, 0.14, 2.2), (0, 0, 1.1), WD), box((0.5, 0.08, 0.08), (0, 0.2, 2.1), WD), cyl(0.02, 0.25, (0, 0.42, 1.98), IRON, 6),
     box((0.24, 0.24, 0.3), (0, 0.42, 1.7), IRON, 0.01), box((0.18, 0.18, 0.22), (0, 0.42, 1.7), GLOW), box((0.3, 0.3, 0.05), (0, 0.42, 1.88), IRON)]
out.append(join(l, "StLaterne"))
w = [cyl(0.06, 3.6, (0, 0, 1.8), WD, 8), ico(0.1, (0, 0, 3.65), BRASS),
     prism([(0, 0), (0, -0.5), (0.9, -0.25)], 0.02, (0, 0, 3.4), RED, plane='XZ')]
out.append(join(w, "StWimpel"))
a = [box((2.0, 1.6, 0.1), (0, 0, 0.05), WD)]
for x in (-0.9, 0.9):
    for y in (-0.7, 0.7):
        a.append(box((0.14, 0.14, 1.9), (x, y, 0.95), WD))
a.append(box((2.3, 1.9, 0.08), (0, 0, 2.0), GREEN, 0.01, rot=(0.15, 0, 0)))
for i in range(3):
    for j in range(3 - i):
        a.append(cyl(0.16, 1.4, (-0.35 + j * 0.34 + i * 0.17, 0, 0.26 + i * 0.29), WM, 8, rot=(math.pi / 2, 0, 0)))
out.append(join(a, "StAnbau"))
g = [box((1.2, 0.1, 0.5), (0, 0, 0), GOLD, 0.02), box((1.3, 0.08, 0.06), (0, 0.02, 0.28), WD), box((1.3, 0.08, 0.06), (0, 0.02, -0.28), WD),
     prism([(-0.3, 0), (0.3, 0), (0.3, 0.2), (0.15, 0.1), (0, 0.24), (-0.15, 0.1), (-0.3, 0.2)], 0.05, (0, 0, 0.32), GOLD, plane='XZ')]
out.append(join(g, "StGold"))

# ---- Baugeruest: kurz sichtbar beim Ausbauen
s = []
for x in (-1.2, 1.2):
    for y in (-0.5, 0.5):
        s.append(box((0.1, 0.1, 3.4), (x, y, 1.7), WL))
for z in (1.1, 2.3):
    s.append(box((2.6, 1.2, 0.06), (0, 0, z), WM))
s.append(box((2.7, 0.06, 0.06), (0, 0.5, 1.6), WD, rot=(0, 0.5, 0)))
out.append(join(s, "Geruest"))

export(os.path.join(M, "stationen.glb"), out)
print("ok")
