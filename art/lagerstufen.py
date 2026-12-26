# Update 203: das Holzlager wächst in 5 Stufen (lagerhaus.gd). Jede Stufe ist ein eigenes Teil und bleibt stehen.
# Blender: -Y ist im Spiel hinten (+z). Das Grundgestell (holzlager.py) steht bei x -1.95..1.95, y -1..1, hoch 2.5. Platz bis zur Rückwand: y -3.2, bis zum Dach: z 3.75
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
WOOD = mat("RackWood", (0.55, 0.36, 0.2)); DARK = mat("RackDark", (0.36, 0.23, 0.12)); ROPE = mat("Rope", (0.78, 0.66, 0.42))
IRON = mat("Iron", (0.4, 0.4, 0.44), 0.6, 0.5); GOLD = mat("Gold", (1.0, 0.74, 0.2), 0.7, 0.35); RED = mat("LagerRot", (0.75, 0.2, 0.14))
GLOW = mat("LagerLicht", (1.0, 0.82, 0.45), emit=(1.0, 0.75, 0.35)); CREAM = mat("LagerSkala", (0.93, 0.86, 0.68))
teile = []
def teil(p, name):
    teile.append(join(p, name))

# 1: höhere Pfosten mit Eisenbändern, oben ein Rahmen
p = []
for x in (-1.75, 1.75):
    for y in (-0.95, 0.95):
        p += [box((0.2, 0.2, 0.75), (x, y, 2.75), WOOD, 0.04), box((0.28, 0.28, 0.16), (x, y, 2.45), IRON, 0.02),
              box((0.28, 0.28, 0.1), (x, y, 1.4), IRON, 0.02), box((0.17, 0.17, 0.16), (x, y, 3.2), DARK, 0.03, taper=(0.4, 0.4))]
    p += [box((0.14, 1.9, 0.16), (x, 0, 3.02), DARK, 0.03), box((0.12, 1.9, 0.14), (x, 0, 2.62), WOOD, 0.03)]
teil(p, "LagerStufe1")

# 2: zweites, hohes Gestell dahinter
p = []
for y in (-3.05, -1.35):
    p.append(box((3.9, 0.22, 0.24), (0, y, 0.12), DARK, 0.04))
for x in (-1.3, -0.45, 0.45, 1.3):
    p.append(box((0.3, 1.8, 0.1), (x, -2.2, 0.29), WOOD, 0.02))
for x in (-1.75, 1.75):
    for y in (-3.05, -1.35):
        p += [box((0.22, 0.22, 3.2), (x, y, 1.85), WOOD, 0.04), box((0.28, 0.28, 0.14), (x, y, 2.9), IRON, 0.02), box((0.28, 0.28, 0.14), (x, y, 1.2), IRON, 0.02)]
    for z in (1.0, 2.2, 3.4):
        p.append(box((0.13, 1.6, 0.14), (x, -2.2, z), DARK, 0.03))
teil(p, "LagerStufe2")

# 3: Laufkran vorne: Balken mit Rolle. Der Haken mit Stamm ist ein eigenes Teil und fährt hin und her
p = [box((4.5, 0.2, 0.24), (0, 1.35, 3.62), DARK, 0.04), box((4.5, 0.26, 0.05), (0, 1.35, 3.48), IRON, 0.01)]
for x in (-2.1, 2.1):
    p += [box((0.2, 0.2, 3.5), (x, 1.35, 1.75), WOOD, 0.04), box((0.36, 0.36, 0.14), (x, 1.35, 0.07), IRON, 0.02), box((0.28, 0.28, 0.14), (x, 1.35, 3.2), IRON, 0.02),
          box((0.12, 0.12, 0.7), (x * 0.86, 1.35, 3.25), DARK, 0.02, rot=(0, -0.75 if x < 0 else 0.75, 0))]
teil(p, "LagerStufe3")
p = [box((0.34, 0.32, 0.16), (0, 0, -0.06), RED, 0.03), cyl(0.12, 0.36, (0, 0, -0.18), IRON, 8, (math.pi / 2, 0, 0)), box((0.05, 0.05, 0.5), (0, 0, -0.45), IRON),
     box((0.05, 0.42, 0.05), (0, 0, -0.7), IRON), box((0.05, 0.05, 0.36), (0, 0.2, -0.86), IRON), box((0.05, 0.05, 0.36), (0, -0.2, -0.86), IRON),
     cyl(0.17, 1.3, (0, 0, -0.92), WOOD, 8, (0, math.pi / 2, 0)), cyl(0.12, 1.32, (0, 0, -0.92), ROPE, 8, (0, math.pi / 2, 0))]
teil(p, "LagerHaken")

# 4: Laternen und eine Skala rechts am Kran, der Zeiger (eigenes Teil) zeigt, wie voll es ist
p = [box((0.1, 0.34, 2.5), (2.24, 1.35, 1.75), CREAM, 0.02), box((0.12, 0.42, 0.1), (2.24, 1.35, 3.03), DARK, 0.02), box((0.12, 0.42, 0.1), (2.24, 1.35, 0.47), DARK, 0.02)]
for i in range(6):
    p.append(box((0.13, 0.36 if i % 5 == 0 else 0.2, 0.04), (2.24, 1.35, 0.6 + i * 0.46), DARK))
for x in (-1.5, 1.5):
    p += [box((0.04, 0.04, 0.2), (x, 1.35, 3.4), IRON), box((0.26, 0.26, 0.05), (x, 1.35, 3.3), IRON, 0.01), box((0.18, 0.18, 0.24), (x, 1.35, 3.15), GLOW, 0.02), box((0.24, 0.24, 0.05), (x, 1.35, 3.01), IRON, 0.01)]
teil(p, "LagerStufe4")
teil([box((0.18, 0.5, 0.1), (0, 0, 0), RED, 0.02), box((0.2, 0.12, 0.2), (0, 0.27, 0), GOLD, 0.02)], "LagerZeiger")

# 5: goldene Kappen und Bänder, vorne ein goldenes Sägeblatt
p = []
for x in (-1.75, 1.75):
    for y in (-0.95, 0.95):
        p += [box((0.3, 0.3, 0.14), (x, y, 2.45), GOLD, 0.02), box((0.24, 0.24, 0.14), (x, y, 3.18), GOLD, 0.03), box((0.3, 0.3, 0.12), (x, y, 0.9), GOLD, 0.02)]
for x in (-2.1, 2.1):
    p += [box((0.3, 0.3, 0.16), (x, 1.35, 2.7), GOLD, 0.02), box((0.4, 0.4, 0.12), (x, 1.35, 0.16), GOLD, 0.02)]
p += [cyl(0.36, 0.08, (0, 1.12, 0.75), GOLD, 16, (math.pi / 2, 0, 0)), cyl(0.12, 0.12, (0, 1.12, 0.75), RED, 8, (math.pi / 2, 0, 0))]
for i in range(12):
    a = i * math.pi / 6
    p.append(box((0.13, 0.07, 0.13), (math.cos(a) * 0.37, 1.12, 0.75 + math.sin(a) * 0.37), GOLD, 0.0, rot=(0, -a + 0.785, 0)))
teil(p, "LagerStufe5")
export(os.path.join(D, "..", "models", "lagerstufen.glb"))
print("OK")
