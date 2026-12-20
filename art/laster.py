# Update 106 Holzlaster zum Selberfahren: Fahrerhaus (oben offen, man sieht den Fahrer), Haube, Ladefläche mit Rungen.
# Teile: Laster (alles Feste, Ursprung = Mitte am Boden), LasterRad (ein Rad, Achse = X, Ursprung = Radmitte).
# Räder (Godot): x ±1.3, y 0.55, z -3.35 / 1.8 / 2.9.
# Vorderseite = Blender +Y (Godot -Z). Fahrerhaus-Boden z = 1.0, Dach-Unterkante z = 3.5.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
M = os.path.join(os.path.dirname(__file__), "..", "models")
LACK = mat("LackOrange", (0.92, 0.45, 0.14)); LACK2 = mat("LackGelb", (0.98, 0.78, 0.22))
IRON = mat("IronDark", (0.24, 0.24, 0.27), 0.6, 0.5); STEEL = mat("Stahl", (0.75, 0.77, 0.8), 0.8, 0.3)
WD = mat("WoodDark", (0.46, 0.29, 0.16)); WL = mat("WoodLight", (0.74, 0.52, 0.31))
GUMMI = mat("Gummi", (0.12, 0.12, 0.13), 0.0, 0.95); LICHT = mat("Scheinwerfer", (1.0, 0.95, 0.7), emit=(1.0, 0.9, 0.6))
ROT = mat("RuecklichtRot", (0.8, 0.12, 0.1), emit=(0.7, 0.05, 0.03)); SITZ = mat("SitzBraun", (0.42, 0.24, 0.14))

r = []
# Rahmen
r.append(box((2.0, 7.4, 0.32), (0, 0.1, 0.78), IRON, 0.03))
# Ladefläche (hinten): Boden aus Brettern, Seitenbalken, Rungen, Stirnwand
for i in range(6):
    r.append(box((0.42, 4.5, 0.14), (-1.05 + i * 0.42, -1.55, 1.01), WL if i % 2 else WD, 0.01))
for s in (-1, 1):
    r.append(box((0.12, 4.6, 0.3), (s * 1.27, -1.55, 1.12), LACK, 0.02))
    for y in (-3.6, -2.3, -1.0, 0.3):
        r.append(box((0.14, 0.14, 1.35), (s * 1.27, y, 1.85), IRON, 0.02, taper=(0.8, 0.8)))
r.append(box((2.68, 0.14, 1.5), (0, 0.78, 1.9), IRON, 0.02))
for z in (1.45, 1.95, 2.45):
    r.append(box((2.5, 0.06, 0.1), (0, 0.86, z), STEEL, 0.01))
# Fahrerhaus: Türen bis Brusthöhe, oben offen mit Säulen und Dach
CY0, CY1 = 1.05, 3.0
r.append(box((2.66, CY1 - CY0, 0.1), (0, (CY0 + CY1) / 2, 0.98), IRON))  # Boden
for s in (-1, 1):
    r.append(box((0.12, CY1 - CY0, 0.9), (s * 1.28, (CY0 + CY1) / 2, 1.62), LACK, 0.03))
    r.append(box((0.05, 0.6, 0.04), (s * 1.35, (CY0 + CY1) / 2 - 0.2, 1.7), STEEL))  # Griff
    for y in (CY0 + 0.06, CY1 - 0.06):
        r.append(box((0.13, 0.13, 1.62), (s * 1.27, y, 2.73), LACK2, 0.02))
r.append(box((2.66, 0.12, 2.5), (0, CY0, 2.21), LACK, 0.03))  # Rückwand
r.append(box((2.66, 0.12, 0.95), (0, CY1, 1.45), LACK, 0.03))  # Armaturenbrett-Wand
r.append(box((2.4, 0.5, 0.2), (0, CY1 - 0.3, 1.98), IRON, 0.02))  # Armaturenbrett
r.append(box((2.9, 2.3, 0.14), (0, (CY0 + CY1) / 2, 3.6), LACK2, 0.04))  # Dach
r.append(box((1.0, 0.25, 0.22), (0, CY1 + 0.08, 3.72), LACK, 0.02))  # Lampen-Balken
for x in (-0.3, 0.3):
    r.append(cyl(0.08, 0.06, (x, CY1 + 0.22, 3.72), LICHT, 8, rot=(math.pi / 2, 0, 0)))
for x in (-0.55, 0.55):  # Sitzbank
    r.append(box((0.8, 0.55, 0.16), (x, CY0 + 0.45, 1.5), SITZ, 0.03))
    r.append(box((0.8, 0.14, 0.75), (x, CY0 + 0.15, 1.9), SITZ, 0.03))
r.append(cyl(0.05, 0.5, (-0.55, CY1 - 0.4, 2.1), IRON, 6, rot=(0.6, 0, 0)))  # Lenksäule
r.append(cyl(0.26, 0.06, (-0.55, CY1 - 0.55, 2.3), IRON, 10, rot=(0.6, 0, 0)))  # Lenkrad
# Motorhaube, Kühler, Lichter, Stoßstange
r.append(box((2.2, 1.0, 0.9), (0, 3.5, 1.57), LACK, 0.06, taper=(0.95, 0.9)))
r.append(box((1.9, 0.08, 0.75), (0, 4.02, 1.42), IRON, 0.01))
for i in range(5):
    r.append(box((1.7, 0.05, 0.05), (0, 4.07, 1.15 + i * 0.13), STEEL))
for x in (-0.95, 0.95):
    r.append(cyl(0.17, 0.12, (x, 4.06, 1.62), LICHT, 10, rot=(math.pi / 2, 0, 0)))
    r.append(box((0.22, 0.06, 0.14), (x * 1.1, -3.82, 1.0), ROT))
r.append(box((2.8, 0.22, 0.26), (0, 4.12, 0.78), STEEL, 0.03))
r.append(box((2.4, 0.18, 0.2), (0, -3.88, 0.8), IRON, 0.02))
# Kotflügel
for s in (-1, 1):
    for y, l in ((3.35, 1.3), (-2.35, 2.6)):
        r.append(box((0.5, l, 0.1), (s * 1.18, y, 1.2), IRON, 0.02))
# Auspuff hinter dem Fahrerhaus
r.append(cyl(0.09, 2.2, (1.15, 0.85, 2.6), STEEL, 8))
r.append(cyl(0.11, 0.25, (1.15, 0.85, 3.75), IRON, 8))
# Tank
r.append(cyl(0.3, 1.0, (-1.15, 0.5, 0.75), STEEL, 10, rot=(math.pi / 2, 0, 0)))
laster = join(r, "Laster")

rad = join([cyl(0.55, 0.42, (0, 0, 0), GUMMI, 12, rot=(0, math.pi / 2, 0)),
            cyl(0.27, 0.44, (0, 0, 0), STEEL, 8, rot=(0, math.pi / 2, 0)),
            box((0.46, 0.08, 0.5), (0, 0, 0), IRON)], "LasterRad")
export(os.path.join(M, "laster.glb"), [laster, rad])
print("OK laster")
