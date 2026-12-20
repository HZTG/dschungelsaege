# Update 106 "Helfer aufraeumen": Helfer-Werkplatz im Camp (Saegebock, Bogensaege, Bretter-Stapel, Laterne fuer die Nachtschicht)
# und der Morgenpost-Zettel. Blender: z oben, Front +Y (= Godot -Z). -> models/helfer2.glb (geladen von helfer2.gd)
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
random.seed(106)
D = os.path.dirname(__file__)
WD = mat("WoodDark", (0.36, 0.22, 0.11)); WM = mat("WoodMid", (0.58, 0.38, 0.21)); WL = mat("WoodLight", (0.8, 0.6, 0.36))
BARK = mat("Rinde", (0.32, 0.2, 0.1)); RING = mat("Jahresringe", (0.86, 0.68, 0.42)); STEEL = mat("Steel", (0.8, 0.82, 0.88), 0.9, 0.25)
IRON = mat("Iron", (0.28, 0.28, 0.31), 0.8, 0.4); PAPER = mat("Papier", (0.96, 0.92, 0.78)); INK = mat("Tinte", (0.25, 0.16, 0.08))
RED = mat("Rot", (0.78, 0.22, 0.16)); GLOW = mat("LaternenLicht", (1.0, 0.75, 0.35), emit=(1.0, 0.65, 0.25))
out = []

# ---- Saegebock: zwei X-Boecke, ein Stamm liegt drauf (quer, entlang x). Ursprung Boden-Mitte. Saege-Plaetze vorne/hinten (y +-0.9).
s = []
for x in (-0.55, 0.55):
    for r in (0.45, -0.45):
        s.append(box((0.09, 0.09, 1.05), (x, 0, 0.45), WD, 0.01, rot=(r, 0, 0)))
    s.append(box((0.08, 0.6, 0.08), (x, 0, 0.25), WM, 0.01))
s.append(cyl(0.2, 1.6, (0.1, 0, 0.92), BARK, 8, rot=(0, math.pi / 2, 0)))
for x in (-0.7, 0.9):
    s.append(cyl(0.19, 0.03, (x, 0, 0.92), RING, 8, rot=(0, math.pi / 2, 0)))
s.append(box((0.03, 0.42, 0.18), (0.25, 0, 1.0), RING))  # Saegeschnitt
out.append(join(s, "Saegebock"))

# ---- Bogensaege (liegt im Schnitt, Ursprung = Schnitt-Mitte, schwingt in Godot entlang lokal z)
b = [box((0.012, 1.0, 0.07), (0, 0, 0), STEEL), box((0.04, 0.05, 0.5), (0, -0.48, 0.24), WM, 0.01), box((0.04, 0.05, 0.5), (0, 0.48, 0.24), WM, 0.01),
     box((0.04, 1.0, 0.05), (0, 0, 0.47), WM, 0.01), box((0.05, 0.08, 0.16), (0, -0.55, 0.08), RED, 0.01), box((0.05, 0.08, 0.16), (0, 0.55, 0.08), RED, 0.01)]
for i in range(10):
    b.append(prism([(-0.45 + i * 0.1, -0.035), (-0.4 + i * 0.1, -0.075), (-0.35 + i * 0.1, -0.035)], 0.012, (0, 0, 0), STEEL))
out.append(join(b, "Bogensaege"))

# ---- Brett (Ursprung Mitte), wird getragen und gestapelt
out.append(join([box((1.2, 0.26, 0.07), (0, 0, 0), WL, 0.01), box((0.04, 0.27, 0.075), (-0.4, 0, 0), WM), box((0.04, 0.27, 0.075), (0.35, 0, 0), WM)], "Brett"))

# ---- Stapelbett: zwei Kanthoelzer am Boden, ein Pfahl mit Laterne daneben
p = [box((0.14, 0.9, 0.12), (-0.4, 0, 0.06), WD, 0.01), box((0.14, 0.9, 0.12), (0.4, 0, 0.06), WD, 0.01)]
out.append(join(p, "Stapelbett"))
l = [box((0.12, 0.12, 2.0), (0, 0, 1.0), WD, 0.01), box((0.5, 0.08, 0.08), (0.2, 0, 1.95), WD, 0.01), box((0.02, 0.02, 0.16), (0.4, 0, 1.84), IRON),
     box((0.2, 0.2, 0.04), (0.4, 0, 1.75), IRON), box((0.2, 0.2, 0.04), (0.4, 0, 1.47), IRON), box((0.15, 0.15, 0.24), (0.4, 0, 1.61), GLOW)]
for sx in (-1, 1):
    for sy in (-1, 1):
        l.append(box((0.025, 0.025, 0.28), (0.4 + 0.09 * sx, 0.09 * sy, 1.61), IRON))
out.append(join(l, "Laterne"))

# ---- Morgenpost-Zettel: Papier mit Nagel und Kritzel-Zeilen, Vorderseite +Y. Ursprung Mitte.
z = [box((0.36, 0.012, 0.46), (0, 0, 0), PAPER), box((0.12, 0.014, 0.1), (0.14, 0.001, -0.2), PAPER, rot=(0, 0.3, 0)),
     cyl(0.025, 0.03, (0, 0.012, 0.19), IRON, 6, rot=(math.pi / 2, 0, 0))]
for i in range(6):
    w = random.uniform(0.14, 0.26)
    z.append(box((w, 0.004, 0.018), (-0.13 + w / 2, 0.008, 0.11 - i * 0.055), INK))
z.append(box((0.08, 0.004, 0.05), (0.1, 0.008, -0.18), RED))  # Stempel
out.append(join(z, "Zettel"))

export(os.path.join(D, "..", "models", "helfer2.glb"))
print("OK")
