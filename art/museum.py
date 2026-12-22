# Museum (Bereich D): Steinhaus mit Kuppel, Säulengang und Giebelfeld. Ersetzt die Kisten aus museum.gd.
# Innenraum, Öffnungen und Maße wie in museum.gd (12 x 9,7 m, Eingang vorn in der Mitte). Front +Y = Godot -Z.
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
from bau_kit import *
D = os.path.dirname(__file__)
ST = mat("StoneSand", (1.0, 0.94, 0.78)); STD = mat("StoneSandDark", (0.86, 0.74, 0.56)); KU = mat("RoofKupfer", (0.42, 0.82, 0.72)); KUD = mat("RoofKupferDark", (0.3, 0.64, 0.56))
GOLD = mat("Gold", (1.0, 0.76, 0.22), 0.9, 0.3); ROT = mat("ClothRed", (0.72, 0.18, 0.2)); FEN = mat("Window", (1.0, 0.85, 0.5), emit=(0.6, 0.4, 0.1))
BODEN = mat("StoneFloor", (0.74, 0.58, 0.46)); KNOCH = mat("Knochen", (0.95, 0.91, 0.8)); MET = mat("Metal", (0.3, 0.3, 0.32), 0.8, 0.4); GLOW = mat("LampGlow", (1.0, 0.8, 0.4), emit=(1.0, 0.7, 0.3))
o = [box((11.4, 9.7, 0.06), (0, 0.15, 0.03), BODEN)]
for i in range(-2, 3):  # Bodenplatten
    o.append(box((1.0, 9.4, 0.02), (i * 2.1, 0.15, 0.065), STD))
# Wände mit Sockel, Eckquadern und Gesims
o += [box((12.0, 0.3, 4.2), (0, -4.85, 2.1), ST), box((12.2, 0.5, 0.6), (0, -4.88, 0.3), STD, 0.05)]
for s in (-1, 1):
    o += [box((0.3, 9.7, 4.2), (s * 5.85, 0.15, 2.1), ST), box((0.44, 9.82, 0.6), (s * 5.9, 0.15, 0.3), STD, 0.05)]
    for (y) in (-4.8, 4.85):
        for k in range(6):
            b = 0.62 if k % 2 else 0.42
            o.append(box((0.46, b, 0.6), (s * 5.88, y - (1 if y > 0 else -1) * b * 0.3, 0.9 + k * 0.6), STD, 0.04))
    for y in (-2.6, 0.2, 3.0):  # hohe Rundbogenfenster außen
        o += stell([box((0.95, 0.06, 1.6), (0, 0, 0), FEN), bogen(0.0, 0.47, 0.06, (0, 0, 0.8), FEN, 7), bogen(0.46, 0.68, 0.16, (0, 0.03, 0.8), STD, 7),
                    box((0.2, 0.16, 1.6), (-0.57, 0.03, 0), STD, 0.02), box((0.2, 0.16, 1.6), (0.57, 0.03, 0), STD, 0.02), box((1.5, 0.26, 0.16), (0, 0.06, -0.86), STD, 0.03),
                    box((0.07, 0.1, 2.0), (0, 0.02, 0.1), STD), box((0.95, 0.1, 0.07), (0, 0.02, 0.45), STD)], (s * 6.02, y, 2.15), -s * pi / 2)
# Säulen: Sockel, schlanker Schaft mit Rippen, Kapitell
for x in (-4.5, -2.2, 2.2, 4.5):
    o += [box((0.84, 0.84, 0.28), (x, 4.6, 0.2), STD, 0.05), cyl(0.34, 3.0, (x, 4.6, 1.8), ST, 10, r2=0.28), cyl(0.42, 0.14, (x, 4.6, 0.4), ST, 10),
          cyl(0.28, 0.22, (x, 4.6, 3.35), ST, 10, r2=0.44), box((0.9, 0.9, 0.16), (x, 4.6, 3.5), STD, 0.03)]
o += [box((11.4, 0.8, 0.64), (0, 4.6, 3.88), ST, 0.03), box((12.6, 10.6, 0.3), (0, 0.2, 4.35), STD, 0.05), box((12.9, 10.9, 0.12), (0, 0.2, 4.55), ST, 0.03)]
# Flaches Walmdach und Kuppel auf Trommel
o += [box((12.3, 9.9, 0.95), (0, 0.0, 5.05), KU, 0.05, taper=(0.62, 0.58))]
for w in range(4):
    o.append(box((0.24, 0.24, 0.24), ((-1) ** w * 3.8, (-1) ** (w // 2) * 2.85, 5.55), KUD, 0.04))
o += [cyl(2.75, 1.5, (0, -0.6, 6.0), ST, 12), cyl(2.95, 0.2, (0, -0.6, 5.55), STD, 12), cyl(3.05, 0.22, (0, -0.6, 6.75), STD, 12)]
for k in range(12):
    w = (k + 0.5) * pi / 6
    o.append(box((0.08, 0.62, 0.8), (cos(w) * 2.68, -0.6 + sin(w) * 2.68, 6.15), FEN, rot=(0, 0, w)))
kr = [(2.85, 6.85), (2.65, 7.7), (2.1, 8.45), (1.25, 9.0), (0.6, 9.2)]
for (a, b) in zip(kr, kr[1:]):
    o.append(cyl(a[0], b[1] - a[1], (0, -0.6, (a[1] + b[1]) / 2), KU, 12, r2=b[0]))
for k in range(12):  # Rippen
    w = k * pi / 6
    for (a, b) in zip(kr, kr[1:]):
        o += stell([box((hypot(a[0] - b[0], b[1] - a[1]) + 0.08, 0.16, 0.14), ((a[0] + b[0]) / 2, 0, (a[1] + b[1]) / 2), KUD, rot=(0, atan2(b[1] - a[1], a[0] - b[0]), 0))], (0, -0.6, 0), w)
o += [cyl(0.62, 0.6, (0, -0.6, 9.45), FEN, 8), cyl(0.78, 0.12, (0, -0.6, 9.15), STD, 8), cyl(0.8, 0.5, (0, -0.6, 10.0), KUD, 8, r2=0.1), ico(0.17, (0, -0.6, 10.35), GOLD)]
# Giebelfeld über dem Eingang mit Ammonit
G = [(3.6, 4.55), (0.0, 6.5)]
o += stell([giebel(G, 0, ST, 1.0, 4.55)], (0, 4.75, 0), pi / 2)
o += stell(dach(1.7, [(3.95, 4.62), (0.0, 6.72)], KU, KUD, STD, 0.14, 0.7, 4), (0, 4.75, 0), pi / 2)
o += [cyl(0.72, 0.12, (0, 5.28, 5.4), GOLD, 14, rot=(pi / 2, 0, 0)), cyl(0.6, 0.14, (0, 5.3, 5.4), ROT, 14, rot=(pi / 2, 0, 0))]
for k in range(20):  # Ammonit-Spirale
    w, r = k * 0.5, 0.05 + k * 0.02
    o.append(ico(0.07 + k * 0.006, (cos(w) * r, 5.38, 5.4 + sin(w) * r), KNOCH, 1, scale=(1, 0.6, 1)))
# Tuchbanner an den äußeren Säulenfeldern und Laternen
for s in (-1, 1):
    x = s * 3.35
    o += [box((1.25, 0.08, 0.1), (x, 5.06, 3.45), GOLD), box((1.05, 0.05, 1.5), (x, 5.06, 2.68), ROT, 0.01), prism([(-0.52, 0), (0.52, 0), (0.52, -0.1), (0, -0.45), (-0.52, -0.1)], 0.05, (x, 5.06, 1.94), ROT, plane='XZ'),
          cyl(0.3, 0.07, (x, 5.1, 2.8), GOLD, 10, rot=(pi / 2, 0, 0)), ico(0.13, (x, 5.12, 2.8), KNOCH)]
    o += laterne(s * 1.55, 5.0, 3.0, MET, GLOW, 0.35)
export(os.path.join(D, "..", "models", "museum.glb"), [join(o, "Museum")])
print("OK")
