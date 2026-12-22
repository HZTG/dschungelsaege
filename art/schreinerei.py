# v19 Moebel aus der Schreinerei als Icons (die Schreinerei selbst steht seit Update 149 in werkviertel.py). Blender: z oben, Front +Y.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")
WD = mat("WoodDark", (0.42, 0.26, 0.14)); WL = mat("WoodLight", (0.78, 0.56, 0.33)); WM = mat("WoodMid", (0.6, 0.4, 0.22))
ROOF = mat("RoofRed", (0.7, 0.22, 0.16)); MET = mat("Metal", (0.55, 0.57, 0.6), 0.8, 0.35); ST = mat("Stone", (0.55, 0.55, 0.52))
PAPER = mat("Paper", (0.93, 0.86, 0.68)); RED = mat("Red", (0.85, 0.2, 0.15)); GOLD = mat("Gold", (1.0, 0.75, 0.2), 0.9, 0.3)
BLUE = mat("Blue", (0.25, 0.45, 0.85)); COAL = mat("Coal", (0.1, 0.1, 0.11), 0.0, 0.9); SACK = mat("Sack", (0.7, 0.58, 0.38))
GLOW = mat("Glow", (1.0, 0.45, 0.1), emit=(1.0, 0.35, 0.05))


# --- Moebel (je ein Objekt, fuer Icons und spaeter als Deko)
def legs(cx, cy, w, d, h, m, r=0.06):
    return [box((r, r, h), (cx + sx * w / 2, cy + sy * d / 2, h / 2), m) for sx in (-1, 1) for sy in (-1, 1)]

items = {}
items["stuhl"] = join([box((0.9, 0.9, 0.1), (0, 0, 0.9), WL, 0.02), box((0.9, 0.1, 0.9), (0, -0.42, 1.4), WL, 0.02),
                       box((0.7, 0.06, 0.12), (0, -0.4, 1.6), WM)] + legs(0, 0, 0.75, 0.75, 0.9, WD), "Stuhl")
items["tisch"] = join([box((1.8, 1.1, 0.12), (0, 0, 1.0), WL, 0.03), box((1.6, 0.9, 0.12), (0, 0, 0.85), WM)] + legs(0, 0, 1.55, 0.85, 1.0, WD, 0.1), "Tisch")
items["schrank"] = join([box((1.2, 0.7, 2.0), (0, 0, 1.05), WM, 0.04), box((0.56, 0.06, 1.7), (-0.29, 0.36, 1.1), WL, 0.02),
                         box((0.56, 0.06, 1.7), (0.29, 0.36, 1.1), WL, 0.02), ico(0.05, (-0.06, 0.41, 1.1), GOLD), ico(0.05, (0.06, 0.41, 1.1), GOLD),
                         box((1.3, 0.8, 0.1), (0, 0, 2.1), WD, 0.02)], "Schrank")
pf = [box((1.2, 0.45, 0.5), (0, 0, 1.0), WL, 0.08), box((0.35, 0.35, 0.7), (0.65, 0, 1.4), WL, 0.05, rot=(0, -0.4, 0)),
      box((0.55, 0.32, 0.3), (0.9, 0, 1.75), WL, 0.05), box((0.1, 0.36, 0.25), (0.45, 0, 1.5), RED), ico(0.05, (1.0, 0.17, 1.82), COAL),
      box((0.5, 0.48, 0.08), (-0.05, 0, 1.28), RED, 0.02)]
for x in (-0.45, 0.45):
    pf += [box((0.1, 0.1, 0.6), (x, -0.15, 0.55), WM), box((0.1, 0.1, 0.6), (x, 0.15, 0.55), WM)]
pf += [prism([(-1.2, 0.15), (0, 0), (1.2, 0.15), (1.2, 0.25), (0, 0.1), (-1.2, 0.25)], 0.1, (0, 0.2, 0.0), WD, plane='XZ'),
       prism([(-1.2, 0.15), (0, 0), (1.2, 0.15), (1.2, 0.25), (0, 0.1), (-1.2, 0.25)], 0.1, (0, -0.2, 0.0), WD, plane='XZ')]
items["pferd"] = join(pf, "Pferd")
items["boot"] = join([prism([(-1.6, 0.6), (-1.2, 0.0), (1.2, 0.0), (1.7, 0.7), (1.4, 0.7), (1.0, 0.15), (-1.0, 0.15), (-1.3, 0.6)], 1.0, (0, 0, 0), WM, plane='XZ'),
                      box((2.6, 1.0, 0.1), (0, 0, 0.12), WL), box((0.3, 0.9, 0.08), (0, 0, 0.45), WD),
                      box((0.06, 0.06, 1.8), (0.3, 0, 1.2), WD), prism([(0, 0), (0, 1.3), (0.9, 0.1)], 0.03, (0.35, 0, 0.5), PAPER, plane='XZ')], "Boot")
items["thron"] = join([box((1.2, 1.0, 0.3), (0, 0, 0.6), RED, 0.05), box((1.4, 1.1, 0.5), (0, 0, 0.25), GOLD, 0.04),
                       box((1.3, 0.25, 2.0), (0, -0.5, 1.5), GOLD, 0.05), box((1.0, 0.1, 1.5), (0, -0.37, 1.5), RED, 0.03),
                       box((0.2, 1.0, 0.5), (-0.65, 0, 1.0), GOLD, 0.04), box((0.2, 1.0, 0.5), (0.65, 0, 1.0), GOLD, 0.04),
                       ico(0.14, (-0.55, -0.5, 2.6), BLUE), ico(0.14, (0.55, -0.5, 2.6), BLUE), ico(0.18, (0, -0.5, 2.65), RED)], "Thron")
items["kohle"] = join([cyl(0.5, 0.9, (0, 0, 0.45), SACK, 8, r2=0.38), cyl(0.38, 0.12, (0, 0, 0.92), SACK, 8)] +
                      [ico(0.17, (math.cos(a) * 0.2, math.sin(a) * 0.2, 1.05 + (k % 2) * 0.08), COAL, 0) for k, a in enumerate([0, 1.3, 2.6, 3.9, 5.2])] +
                      [ico(0.08, (0.05, 0.1, 1.22), GLOW, 0)], "Kohle")
items["karte"] = join([box((1.4, 1.0, 0.03), (0, 0, 0.02), PAPER), cyl(0.07, 1.0, (-0.7, 0, 0.07), PAPER, 8, rot=(math.pi / 2, 0, 0)),
                       cyl(0.07, 1.0, (0.7, 0, 0.07), PAPER, 8, rot=(math.pi / 2, 0, 0)),
                       box((0.25, 0.05, 0.02), (0.25, 0.15, 0.045), RED, rot=(0, 0, 0.8)), box((0.25, 0.05, 0.02), (0.25, 0.15, 0.045), RED, rot=(0, 0, -0.8))] +
                      [box((0.08, 0.05, 0.02), (-0.45 + k * 0.14, -0.2 + math.sin(k) * 0.12, 0.045), mat("Ink", (0.3, 0.2, 0.12))) for k in range(5)], "Karte")
export(os.path.join(M, "moebel.glb"), list(items.values()))
for k, ob in items.items():
    render_icon(os.path.join(I, "item_%s.png" % k), [ob], 128, cam_dir=(1.2, 1.5, 0.9))
