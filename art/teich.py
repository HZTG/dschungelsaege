# Angelteich mit Steg, Steinen, Schilf, Seerosen. Blender: z oben, Steg zeigt nach -Y (Godot +Z = Richtung Camp-Mitte).
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
random.seed(7)
D = os.path.dirname(__file__)
WATER = mat("Water", (0.2, 0.55, 0.75), 0.0, 0.15); DEEP = mat("WaterDeep", (0.12, 0.38, 0.6), 0.0, 0.15)
ST = mat("Stone", (0.55, 0.55, 0.52)); STD = mat("StoneDark", (0.42, 0.42, 0.4)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); WL = mat("WoodLight", (0.74, 0.52, 0.31))
REED = mat("Reed", (0.35, 0.6, 0.25)); CAT = mat("Cattail", (0.45, 0.28, 0.15)); LILY = mat("Lily", (0.3, 0.7, 0.3)); PINK = mat("Blossom", (1.0, 0.55, 0.75))
ROD = mat("Rod", (0.3, 0.2, 0.1)); RED = mat("Bobber", (0.95, 0.2, 0.15)); WHITE = mat("White2", (0.95, 0.95, 0.95))
t = [cyl(4.2, 0.12, (0, 0, 0.06), WATER, 14), cyl(2.4, 0.13, (0.3, 0.4, 0.07), DEEP, 10)]
for k in range(18):  # Steinrand
    a = k * math.tau / 18 + random.uniform(-0.08, 0.08)
    if -2.0 < a - math.tau * 0.75 < 0.0 and False:
        continue
    s = random.uniform(0.45, 0.75)
    t.append(box((s, s * 0.8, s * 0.55), (math.cos(a) * 4.4, math.sin(a) * 4.4, 0.15), ST if k % 3 else STD, 0.08, rot=(0, 0, a)))
# Steg nach -Y
for i in range(6):
    t.append(box((1.4, 0.4, 0.1), (0, -2.0 - i * 0.45, 0.45), WL if i % 2 else WD, 0.02))
for x in (-0.6, 0.6):
    for y in (-2.2, -4.2):
        t.append(box((0.14, 0.14, 0.8), (x, y, 0.2), WD, 0.02))
# Angel am Steg
t += [box((0.06, 0.06, 2.6), (0.5, -2.4, 1.4), ROD, 0.0, rot=(-0.6, 0, 0)), box((0.015, 0.015, 1.6), (0.5, -0.9, 1.1), WHITE),
      ico(0.12, (0.5, -0.85, 0.2), RED, 1), box((0.3, 0.3, 0.25), (-0.4, -3.6, 0.62), mat("Bucket", (0.5, 0.52, 0.56), 0.6, 0.4), 0.03)]
# Schilf
for k in range(14):
    a = random.uniform(0.3, 2.6)
    r = random.uniform(3.6, 4.3)
    h = random.uniform(0.9, 1.6)
    x, y = math.cos(a) * r, math.sin(a) * r
    t.append(box((0.06, 0.06, h), (x, y, h / 2), REED, rot=(random.uniform(-0.15, 0.15), random.uniform(-0.15, 0.15), 0)))
    if k % 3 == 0:
        t.append(box((0.12, 0.12, 0.3), (x, y, h + 0.1), CAT, 0.03))
# Seerosen
for (x, y) in ((-1.8, 1.2), (1.6, -0.6), (-0.6, 2.4), (2.2, 1.8)):
    t.append(cyl(0.45, 0.04, (x, y, 0.14), LILY, 7))
    if x < 0:
        t.append(ico(0.14, (x + 0.1, y, 0.22), PINK, 1))
teich = join(t, "Teich")
export(os.path.join(D, "..", "models", "teich.glb"))
render_icon(os.path.join(D, "..", "icons", "st_teich.png"), [teich], 128, cam_dir=(1.0, -1.4, 1.2))
# Fisch-Icons (nur PNG)
FISH = {"fisch": ((0.35, 0.6, 0.4), (0.9, 0.85, 0.4)), "kugelfisch": ((0.95, 0.7, 0.25), (1.0, 0.95, 0.7)), "goldfisch": ((1.0, 0.75, 0.15), (1.0, 0.9, 0.4))}
for k, (c1, c2) in FISH.items():
    m1 = mat(k + "1", c1, 0.6 if k == "goldfisch" else 0.0, 0.4); m2 = mat(k + "2", c2)
    if k == "kugelfisch":
        f = [ico(0.5, (0, 0, 0.5), m1, 1)] + [box((0.05, 0.05, 0.25), (math.cos(a) * 0.5, 0, 0.5 + math.sin(a) * 0.5), m2, rot=(0, -a + math.pi / 2, 0)) for a in [i * math.tau / 10 for i in range(10)]]
    else:
        f = [ico(0.45, (0, 0, 0.5), m1, 1, (1.5, 0.5, 0.85)), box((0.5, 0.06, 0.25), (0.25, 0, 0.3), m2)]
    f += [prism([(-0.6, 0.5), (-1.05, 0.85), (-1.05, 0.15)], 0.06, (0, 0, 0), m1, plane='XZ'), box((0.1, 0.05, 0.1), (0.4, -0.22 if k != "kugelfisch" else -0.45, 0.6), mat("Eye", (0.05, 0.05, 0.05)))]
    render_icon(os.path.join(D, "..", "icons", "item_" + k + ".png"), f, 128, cam_dir=(0.2, -1.6, 0.4))
B1 = mat("Boot", (0.4, 0.26, 0.15)); B2 = mat("Sole", (0.2, 0.15, 0.1))
boot = [box((0.4, 0.5, 1.0), (0, 0, 0.6), B1, 0.06), box((0.45, 1.0, 0.3), (0, 0.25, 0.15), B1, 0.06), box((0.47, 1.02, 0.08), (0, 0.25, 0.0), B2), ico(0.15, (0.25, 0.6, 0.35), REED, 1)]
render_icon(os.path.join(D, "..", "icons", "item_stiefel.png"), boot, 128, cam_dir=(1.4, -1.0, 0.5))
