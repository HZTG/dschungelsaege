# Update 105 zentraler Holzhof (Frage 9 C): umzäunter Hof neben der Sägemühle, in dem alles Holz ankommt.
# Teile: Hof (Boden, Zaun, Tor mit Schild, Stapel-Böcke, Säge-Tisch, Waage, Tafel, Hebel-Sockel),
# bewegliche Teile mit Drehpunkt im Ursprung: HofBlatt (Sägeblatt), HofZeiger (Waagen-Zeiger), HofHebelArm.
# Ursprung = Hof-Mitte am Boden, Vorderseite (Tor) = Blender +Y (Godot -Z).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
M = os.path.join(os.path.dirname(__file__), "..", "models")
WL = mat("WoodLight", (0.74, 0.52, 0.31)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); WM = mat("WoodMid", (0.6, 0.4, 0.23))
ROOF = mat("RoofGreen", (0.32, 0.6, 0.3)); ROOF2 = mat("RoofGreenDark", (0.24, 0.45, 0.22))
IRON = mat("IronDark", (0.3, 0.3, 0.33), 0.6, 0.5); STEEL = mat("Stahl", (0.78, 0.8, 0.84), 0.8, 0.3)
PAPER = mat("Papier", (0.93, 0.86, 0.68)); DUST = mat("Saegemehl", (0.86, 0.72, 0.48)); RED = mat("RotKnauf", (0.8, 0.18, 0.12))
GREEN = mat("GruenSchild", (0.25, 0.55, 0.25)); BLUE = mat("BlauSchild", (0.22, 0.4, 0.7))

X, Y = 4.1, 3.1
r = []
r.append(box((2 * X + 0.2, 2 * Y + 0.2, 0.05), (0, 0, 0.025), DUST))


def zaun(a, b):
    """Zaun von Punkt a nach b (x, y): Pfosten + zwei Latten."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    l = math.hypot(dx, dy)
    n = max(1, round(l / 1.4))
    for i in range(n + 1):
        t = i / n
        r.append(box((0.18, 0.18, 1.25), (a[0] + dx * t, a[1] + dy * t, 0.62), WD, 0.02, taper=(0.8, 0.8)))
    ang = math.atan2(dy, dx)
    for z in (0.45, 0.9):
        r.append(box((l, 0.08, 0.14), ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, z), WL if z < 0.6 else WM, 0.01, rot=(0, 0, ang)))


zaun((-X, -Y), (X, -Y))
zaun((-X, -Y), (-X, Y))
zaun((X, -Y), (X, Y))
zaun((-X, Y), (-1.75, Y))
zaun((1.75, Y), (X, Y))
# Tor mit Schild und kleinem Dach
for x in (-1.75, 1.75):
    r.append(box((0.32, 0.32, 3.4), (x, Y, 1.7), WD, 0.03))
r.append(box((4.1, 0.34, 0.3), (0, Y, 3.32), WM, 0.03))
r.append(box((2.9, 0.12, 0.72), (0, Y + 0.12, 2.82), WD, 0.02))
r.append(box((2.72, 0.04, 0.56), (0, Y + 0.19, 2.82), WL, 0.01))
for s in (-1, 1):
    r.append(box((4.5, 0.5, 0.07), (0, Y + s * 0.2, 3.56), ROOF if s > 0 else ROOF2, 0.01, rot=(s * 0.38, 0, 0)))
for x in (-1.45, 1.45):  # Streben
    r.append(box((0.1, 0.1, 0.8), (x, Y, 2.95), WD, 0.01, rot=(0, (0.6 if x < 0 else -0.6), 0)))

# Stapel-Böcke hinten links (Stämme liegen quer, entlang X)
for x in (-3.35, -1.35):
    r.append(box((0.26, 2.2, 0.2), (x, -1.75, 0.15), WD, 0.02))
    for y in (-2.8, -0.7):
        r.append(box((0.14, 0.14, 1.3), (x, y, 0.65), WM, 0.02))

# Säge-Tisch hinten rechts (Sägeblatt kommt als eigenes Teil)
SX, SY = 2.5, -1.9
r.append(box((2.6, 1.0, 0.12), (SX, SY, 0.9), WL, 0.02))
for x in (-1.15, 1.15):
    for y in (-0.4, 0.4):
        r.append(box((0.14, 0.14, 0.86), (SX + x, SY + y, 0.43), WD, 0.01))
r.append(box((0.7, 0.3, 0.32), (SX, SY - 0.42, 1.2), IRON, 0.03))  # Haube hinten
r.append(box((0.4, 0.26, 0.3), (SX + 0.9, SY + 0.2, 0.4), IRON, 0.03))  # Motor
r.append(cyl(0.55, 0.45, (SX - 0.2, SY - 0.75, 0.22), DUST, 10, r2=0.12))  # Sägemehl-Haufen

# Waage vorne rechts: Plattform + Pfosten mit Ziffernblatt
WX, WY = 2.4, 1.0
r.append(box((1.8, 1.8, 0.12), (WX, WY, 0.08), IRON, 0.02))
for i in range(5):
    r.append(box((0.32, 1.7, 0.06), (WX - 0.68 + i * 0.34, WY, 0.17), WL if i % 2 else WM, 0.01))
r.append(box((0.2, 0.2, 2.1), (WX + 1.1, WY, 1.05), WD, 0.02))
r.append(cyl(0.48, 0.1, (WX + 1.1, WY + 0.1, 1.85), IRON, 20, rot=(math.pi / 2, 0, 0)))
r.append(cyl(0.42, 0.04, (WX + 1.1, WY + 0.16, 1.85), PAPER, 20, rot=(math.pi / 2, 0, 0)))
for i in range(7):  # Striche auf dem Ziffernblatt (-120° .. +120°)
    a = math.radians(-120 + i * 40)
    r.append(box((0.03, 0.02, 0.09), (WX + 1.1 + math.sin(a) * 0.33, WY + 0.19, 1.85 + math.cos(a) * 0.33), RED if i == 6 else IRON, rot=(0, a, 0)))

# Tafel vorne links
TX, TY = -2.7, 1.3
for x in (-0.95, 0.95):
    r.append(box((0.16, 0.16, 2.6), (TX + x, TY, 1.3), WD, 0.02))
r.append(box((2.0, 0.1, 1.45), (TX, TY, 1.75), WD, 0.02))
r.append(box((1.86, 0.04, 1.31), (TX, TY + 0.06, 1.75), PAPER, 0.01))
for s in (-1, 1):
    r.append(box((2.4, 0.3, 0.06), (TX, TY + s * 0.12, 2.62), ROOF if s > 0 else ROOF2, 0.01, rot=(s * 0.4, 0, 0)))

# Hebel-Sockel neben dem Tor (Arm ist ein eigenes Teil)
HX, HY = -1.0, 2.2
r.append(box((0.5, 0.42, 0.75), (HX, HY, 0.375), WD, 0.03))
r.append(box((0.6, 0.5, 0.08), (HX, HY, 0.78), IRON, 0.02))
r.append(box((0.08, 0.36, 0.3), (HX - 0.32, HY, 0.95), GREEN, 0.01))  # grün = Verkaufen
r.append(box((0.08, 0.36, 0.3), (HX + 0.32, HY, 0.95), BLUE, 0.01))   # blau = Einlagern
hof = join(r, "Hof")

blatt = join([cyl(0.45, 0.03, (0, 0, 0), STEEL, 24, rot=(math.pi / 2, 0, 0))] +
             [box((0.08, 0.04, 0.06), (math.sin(i * math.pi / 6) * 0.47, 0, math.cos(i * math.pi / 6) * 0.47), STEEL, rot=(0, i * math.pi / 6, 0)) for i in range(12)] +
             [cyl(0.08, 0.06, (0, 0, 0), IRON, 10, rot=(math.pi / 2, 0, 0))], "HofBlatt")
zeiger = join([box((0.035, 0.02, 0.36), (0, 0, 0.15), RED), cyl(0.05, 0.03, (0, 0, 0), IRON, 10, rot=(math.pi / 2, 0, 0))], "HofZeiger")
arm = join([box((0.08, 0.08, 0.85), (0, 0, 0.42), IRON, 0.01), ico(0.11, (0, 0, 0.88), RED, 2), cyl(0.08, 0.5, (0, 0, 0), IRON, 10, rot=(math.pi / 2, 0, 0))], "HofHebelArm")
export(os.path.join(M, "holzhof.glb"), [hof, blatt, zeiger, arm])
print("OK holzhof")
