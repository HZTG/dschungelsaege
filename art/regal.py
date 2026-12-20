# Update 104 Rohstoff-Regal (Frage 4 E): offenes Holzregal neben dem Holzlager, 3 Böden mit je 4 Fächern.
# Ursprung = Boden-Mitte, Vorderseite = Blender +Y (Godot -Z). Godot (x,y,z) = Blender (x,-z,y)... hier: Godot y = Blender z.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
M = os.path.join(os.path.dirname(__file__), "..", "models")
WL = mat("WoodLight", (0.74, 0.52, 0.31)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); WM = mat("WoodMid", (0.6, 0.4, 0.23))
ROOF = mat("RoofGreen", (0.32, 0.6, 0.3)); ROOF2 = mat("RoofGreenDark", (0.24, 0.45, 0.22)); IRON = mat("IronDark", (0.3, 0.3, 0.33), 0.6, 0.5)
PAPER = mat("Papier", (0.93, 0.86, 0.68))
r = []
for x in (-1.55, 1.55):
    for y in (-0.35, 0.35):
        r.append(box((0.16, 0.16, 2.6), (x, y, 1.3), WD, 0.02))
for i, z in enumerate((0.25, 0.95, 1.65)):
    r.append(box((3.3, 0.8, 0.08), (0, 0, z), WL if i % 2 else WM, 0.02))
    for x in (-0.78, 0, 0.78):
        r.append(box((0.05, 0.7, 0.55), (x, 0, z + 0.3), WD, 0.01))
r.append(box((3.3, 0.06, 2.3), (0, -0.4, 1.25), WM, 0.01))
for i in range(4):
    r.append(box((3.5, 0.32, 0.06), (0, -0.55 + i * 0.3, 2.68 - i * 0.06), ROOF if i % 2 else ROOF2, 0.01, rot=(-0.2, 0, 0)))
r += [box((0.06, 0.06, 0.5), (x, 0.45, 2.42), IRON) for x in (-0.5, 0.5)]
r.append(box((1.5, 0.08, 0.42), (0, 0.46, 2.1), WD, 0.02))
r.append(box((1.36, 0.04, 0.3), (0, 0.5, 2.1), PAPER, 0.01))
out = [join(r, "Regal")]
export(os.path.join(M, "regal.glb"), out)
print("OK regal")
