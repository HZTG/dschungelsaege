# Update 106 Ranglisten-Tafel + Pokal-Regal im Camp.
# Teile: Tafel (Holztafel 5.0 x 2.6 m auf zwei Pfosten mit Dach, Vorderseite der Tafel bei y = +0.07),
#        Regal (Pokal-Regal 3.0 m breit, Böden bei z = 0.13 / 0.83 / 1.53, Rückwand bei y = -0.22),
#        Pokal<Art>_<Metall> (Ursprung = Mitte unten, höchstens 0.5 m hoch, 0.3 m breit).
# Vorderseite = Blender +Y (Godot -Z).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
M = os.path.join(os.path.dirname(__file__), "..", "models")
WD = mat("WoodDark", (0.46, 0.29, 0.16)); WL = mat("WoodLight", (0.74, 0.52, 0.31)); WM = mat("WoodMid", (0.6, 0.4, 0.23))
ROOF = mat("RoofGreen", (0.32, 0.6, 0.3)); ROOF2 = mat("RoofGreenDark", (0.24, 0.45, 0.22))
GOLD = mat("Gold", (1.0, 0.78, 0.25), 0.9, 0.35); SILBER = mat("Silber", (0.82, 0.84, 0.88), 0.9, 0.3)
BRONZE = mat("Bronze", (0.78, 0.48, 0.24), 0.85, 0.4); IRON = mat("IronDark", (0.3, 0.3, 0.33), 0.6, 0.5)
METALLE = {"Gold": GOLD, "Silber": SILBER, "Bronze": BRONZE}
out = []

# ---- Tafel
t = []
t.append(box((5.0, 0.14, 2.6), (0, 0, 2.0), WL, 0.02))
t.append(box((5.2, 0.18, 0.16), (0, 0, 3.32), WD, 0.02))
t.append(box((5.2, 0.18, 0.16), (0, 0, 0.68), WD, 0.02))
for s in (-1, 1):
    t.append(box((0.24, 0.24, 3.9), (s * 2.68, 0, 1.95), WD, 0.03, taper=(0.85, 0.85)))
    t.append(box((0.4, 0.4, 0.16), (s * 2.68, 0, 0.08), WM, 0.02))
    t.append(box((5.9, 0.9, 0.08), (0, s * 0.3, 4.0), ROOF if s > 0 else ROOF2, 0.01, rot=(s * 0.5, 0, 0)))
t.append(box((0.16, 0.16, 0.6), (0, 0, 3.7), WD, 0.02))
t.append(box((4.96, 0.08, 0.42), (0, 0.06, 3.06), ROOF2, 0.02))  # Kopfbrett für die Überschrift (Papier-Zeilen kommen aus rangtafel.gd)
# matt statt metallisch: unter dem Dach spiegelt nichts, Metall wäre schwarz
MED = (mat("MedailleGold", (1.0, 0.72, 0.12)), mat("MedailleSilber", (0.78, 0.81, 0.86)), mat("MedailleBronze", (0.78, 0.43, 0.2)))
for i, m in enumerate(MED):  # Nägel-Medaillen für Platz 1-3 (von vorne gesehen links = +x)
    t.append(cyl(0.115, 0.06, (2.22, 0.1, 2.43 - i * 0.28), m, 8, rot=(math.pi / 2, 0, 0)))
out.append(join(t, "Tafel"))

# ---- Regal
g = []
for s in (-1, 1):
    g.append(box((0.12, 0.5, 2.5), (s * 1.5, 0, 1.25), WD, 0.02))
for z in (0.08, 0.78, 1.48, 2.18):
    g.append(box((3.12, 0.52, 0.1), (0, 0, z), WM, 0.015))
g.append(box((2.9, 0.05, 2.3), (0, -0.22, 1.2), WL))
g.append(box((3.3, 0.6, 0.12), (0, 0, 2.5), WD, 0.02))
g.append(box((2.0, 0.08, 0.3), (0, 0.31, 2.34), WD, 0.02))  # Schild-Brett vorne oben
out.append(join(g, "Regal"))


def sockel(m):
    return [box((0.28, 0.28, 0.07), (0, 0, 0.035), WD, 0.01), box((0.2, 0.2, 0.05), (0, 0, 0.095), m, 0.01)]


def pokal(art, m):
    p = sockel(m)
    if art == "Cup":
        p += [cyl(0.03, 0.12, (0, 0, 0.18), m, 6), cyl(0.06, 0.2, (0, 0, 0.33), m, 8, r2=0.15),
              box((0.04, 0.04, 0.12), (-0.17, 0, 0.36), m, rot=(0, 0.3, 0)), box((0.04, 0.04, 0.12), (0.17, 0, 0.36), m, rot=(0, -0.3, 0))]
    elif art == "Axt":
        p += [box((0.04, 0.04, 0.38), (0, 0, 0.3), WM, rot=(0, 0.35, 0)),
              prism([(-0.02, 0.36), (0.12, 0.42), (0.13, 0.28), (-0.02, 0.32)], 0.04, (0.06, 0, 0.06), m, plane='XZ')]
    elif art == "Baum":
        p += [cyl(0.03, 0.08, (0, 0, 0.16), m, 6), cyl(0.13, 0.18, (0, 0, 0.27), m, 7, r2=0.07),
              cyl(0.1, 0.16, (0, 0, 0.39), m, 7, r2=0.0)]
    elif art == "Blatt":
        p += [cyl(0.15, 0.03, (0, 0, 0.29), m, 16, rot=(math.pi / 2, 0, 0)), cyl(0.04, 0.05, (0, 0, 0.29), WD, 8, rot=(math.pi / 2, 0, 0)),
              box((0.04, 0.03, 0.06), (0, 0, 0.13), m)]
        p += [box((0.05, 0.03, 0.04), (math.sin(i * math.pi / 4) * 0.16, 0, 0.29 + math.cos(i * math.pi / 4) * 0.16), m, rot=(0, i * math.pi / 4, 0)) for i in range(8)]
    elif art == "Stern":
        pts = []
        for i in range(10):
            a = i * math.pi / 5
            rr = 0.15 if i % 2 == 0 else 0.065
            pts.append((math.sin(a) * rr, 0.3 + math.cos(a) * rr))
        p += [box((0.04, 0.04, 0.06), (0, 0, 0.14), m), prism(pts, 0.05, (0, 0, 0), m, plane='XZ')]
    elif art == "Krone":
        p += [cyl(0.12, 0.1, (0, 0, 0.17), m, 8)]
        p += [cyl(0.04, 0.12, (math.sin(i * math.pi / 3) * 0.1, math.cos(i * math.pi / 3) * 0.1, 0.27), m, 4, r2=0.0) for i in range(6)]
    return join(p, "Pokal%s_%s" % (art, [k for k in METALLE if METALLE[k] == m][0]))


for art in ("Cup", "Axt", "Baum", "Blatt", "Stern", "Krone"):
    for m in METALLE.values():
        out.append(pokal(art, m))
export(os.path.join(M, "rangtafel.glb"), out)
print("OK rangtafel")
