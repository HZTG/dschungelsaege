# Talent-Icons fuer den Talentbaum am Ur-Altar (nur Icons, kein glb). Blender: z = oben.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
GOLD = mat("Gold", (1.0, 0.78, 0.25), 0.8, 0.3); GOLDD = mat("GoldDark", (0.8, 0.55, 0.15), 0.8, 0.35)
RED = mat("MagnetRed", (0.9, 0.2, 0.18)); MET = mat("Metal", (0.75, 0.77, 0.8), 0.8, 0.3)
WHITE = mat("EyeWhite", (0.97, 0.97, 0.95)); BLUE = mat("Iris", (0.2, 0.55, 0.95)); BLK = mat("Pupil", (0.05, 0.05, 0.06))
WD = mat("WoodDark", (0.46, 0.29, 0.16)); WL = mat("WoodLight", (0.74, 0.52, 0.31)); LEAF = mat("Leaf", (0.3, 0.7, 0.25))
MOON = mat("Moon", (0.95, 0.92, 0.7), emit=(0.6, 0.55, 0.3)); STAR = mat("Star", (1.0, 0.9, 0.4), emit=(1.0, 0.8, 0.2))
SACK = mat("Sack", (0.62, 0.45, 0.28)); ROPE = mat("Rope", (0.85, 0.75, 0.5))
icons = {}
# start: Geldsack mit Muenzen
icons["start"] = [ico(0.9, (0, 0, 0.8), SACK, 1, (1, 1, 0.95)), cyl(0.45, 0.35, (0, 0, 1.65), SACK, 8, r2=0.3), cyl(0.38, 0.12, (0, 0, 1.5), ROPE, 8),
                  cyl(0.35, 0.1, (0.9, -0.5, 0.05), GOLD, 10), cyl(0.35, 0.1, (0.95, -0.45, 0.17), GOLDD, 10), cyl(0.35, 0.1, (-0.9, -0.6, 0.05), GOLD, 10),
                  box((0.08, 0.05, 0.5), (0, -0.88, 0.85), GOLD)]
# krit: Adlerauge
icons["krit"] = [ico(1.0, (0, 0, 1), WHITE, 2, (1, 0.6, 0.7)), cyl(0.5, 0.1, (0, -0.58, 1), BLUE, 12, rot=(math.pi / 2, 0, 0)),
                 cyl(0.25, 0.1, (0, -0.64, 1), BLK, 10, rot=(math.pi / 2, 0, 0)), box((2.2, 0.3, 0.2), (0, -0.2, 1.75), WD, 0.05, rot=(0, 0.15, 0))]
# gold: goldener Baum
icons["gold"] = [cyl(0.25, 1.0, (0, 0, 0.5), GOLDD, 7), ico(0.9, (0, 0, 1.5), GOLD, 1), ico(0.55, (0.6, 0.2, 1.1), GOLD, 1), ico(0.5, (-0.6, -0.1, 1.2), GOLD, 1),
                 ico(0.18, (0.5, -0.8, 1.9), STAR, 1), ico(0.14, (-0.7, -0.6, 0.6), STAR, 1)]
# magnet: Hufeisen-Magnet
mag = []
for k in range(7):
    a = math.pi * k / 6
    mag.append(box((0.42, 0.42, 0.42), (math.cos(a) * 0.8, 0, 1.4 - math.sin(a) * 0.8 + 0.8), RED, 0.04))
mag += [box((0.42, 0.42, 0.7), (0.8, 0, 1.75), RED, 0.04), box((0.42, 0.42, 0.7), (-0.8, 0, 1.75), RED, 0.04),
        box((0.44, 0.44, 0.3), (0.8, 0, 2.2), MET, 0.04), box((0.44, 0.44, 0.3), (-0.8, 0, 2.2), MET, 0.04)]
icons["magnet"] = mag
# zone: Wegweiser
icons["zone"] = [box((0.18, 0.18, 2.2), (0, 0, 1.1), WD, 0.03), prism([(-0.9, 1.6), (0.7, 1.6), (1.0, 1.85), (0.7, 2.1), (-0.9, 2.1)], 0.12, (0, 0, 0), WL, plane='XZ'),
                 prism([(0.9, 0.9), (-0.7, 0.9), (-1.0, 1.15), (-0.7, 1.4), (0.9, 1.4)], 0.12, (0, 0.05, 0), WL, plane='XZ'), ico(0.35, (0.4, 0.2, 0.15), LEAF, 1)]
# offline: Mond mit Sternen
moon = [ico(0.15, (-1.1, -0.3, 1.9), STAR, 1), ico(0.12, (0.9, -0.2, 0.2), STAR, 1), ico(0.1, (0.8, -0.2, 1.8), STAR, 1)]
for k in range(9):  # Sichel aus Kugeln entlang eines Bogens
    a = math.radians(-110 + k * 27.5)
    moon.append(ico(0.42 - abs(k - 4) * 0.075, (math.cos(a) * -0.75, 0, 1 + math.sin(a) * 0.75), MOON, 2))
icons["offline"] = moon
for k, objs in icons.items():
    objs = [o for o in objs if not o.hide_render]
    render_icon(os.path.join(D, "..", "icons", "t_" + k + ".png"), objs, 128)
