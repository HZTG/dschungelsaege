# Update 149: die Huette selbst steht in werkviertel.py, hier sind Modelltisch und Kronen-Pfosten.
# Update 99 "Baumeister-Huette" (Adrian 20:02: "erfinder werkstatt irgendwie ueberarbeiten, vielleicht ne huette mit den
# stationen zum upgraden"). Offene Werkstatt-Huette am alten Erfinder-Platz: drinnen 7 Modelltische, auf jedem eine
# kleine Nachbildung einer Station. Blender: z oben, Front +Y (= Godot -Z, Eingang). -> models/baumeister.glb
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
random.seed(99)
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
WD = mat("WoodDark", (0.36, 0.22, 0.11)); WM = mat("WoodMid", (0.58, 0.38, 0.21)); WL = mat("WoodLight", (0.76, 0.54, 0.32))
ROOF = mat("Schindel", (0.42, 0.26, 0.16)); ROOF2 = mat("SchindelHell", (0.52, 0.33, 0.2))
IRON = mat("Iron", (0.28, 0.28, 0.31), 0.8, 0.4); GOLD = mat("Gold", (1.0, 0.78, 0.25), 1.0, 0.25)
FELT = mat("Filz", (0.32, 0.45, 0.28)); PAPER = mat("Papier", (0.95, 0.9, 0.75)); BLUE = mat("Bauplan", (0.36, 0.48, 0.66))
GLOW = mat("Glow", (1.0, 0.75, 0.35), emit=(1.0, 0.7, 0.3))
out = []
# ---- Modelltisch: Platte 1.5 x 0.8, Hoehe 0.9, gruener Filz fuer das Modell, vorne Leiste mit 5 Haken fuer Plaketten.
t = [box((1.56, 0.86, 0.08), (0, 0, 0.88), WM, 0.02), box((1.3, 0.62, 0.02), (0, -0.04, 0.93), FELT)]
for x in (-0.7, 0.7):
    for y in (-0.34, 0.34):
        t.append(box((0.09, 0.09, 0.86), (x, y, 0.43), WD, 0.01))
t.append(box((1.4, 0.06, 0.08), (0, 0.34, 0.2), WD))
t.append(box((1.6, 0.08, 0.12), (0, 0.44, 0.78), WD, 0.01))
for i in range(5):
    t.append(cyl(0.015, 0.08, (-0.56 + i * 0.28, 0.49, 0.72), IRON, 6, rot=(math.pi / 2, 0, 0)))
t.append(box((0.62, 0.05, 0.2), (0, 0.46, 0.98), PAPER, 0.01))
out.append(join(t, "Modelltisch"))

# ---- Kronen-Pfosten (Stufe 5 an der echten Station): Pfosten mit Querholz, die goldene Krone haengt dran
k = [box((0.18, 0.18, 2.6), (0, 0, 1.3), WD, 0.02), box((0.36, 0.36, 0.12), (0, 0, 0.06), WD, 0.02), box((1.0, 0.14, 0.12), (0.3, 0, 2.5), WD, 0.01),
     cyl(0.012, 0.3, (0.6, 0, 2.3), IRON, 6), ico(0.08, (0, 0, 2.66), GOLD)]
out.append(join(k, "StKronenPfosten"))

export(os.path.join(M, "baumeister.glb"), out)
print("OK baumeister", [o.name for o in out])
