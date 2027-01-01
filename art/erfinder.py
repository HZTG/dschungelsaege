# Erfinder-Werkstatt (Upgrade-Station): Holzhuette mit Zahnraedern, Schornstein und Gluehbirne. Blender: z oben, Front +Y.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
WD = mat("WoodDark", (0.46, 0.29, 0.16)); WL = mat("WoodLight", (0.74, 0.52, 0.31)); ROOF = mat("RoofTeal", (0.2, 0.55, 0.55))
MET = mat("Metal", (0.55, 0.57, 0.6), 0.8, 0.35); BRASS = mat("Brass", (0.9, 0.7, 0.3), 0.8, 0.3); ST = mat("Stone", (0.55, 0.55, 0.52))
BULB = mat("Bulb", (1.0, 0.95, 0.6), emit=(1.0, 0.85, 0.3)); GLASS = mat("Screen", (0.3, 0.9, 0.6), emit=(0.2, 0.8, 0.4)); RED = mat("Red", (0.85, 0.2, 0.15))
o = [box((5.2, 4.2, 0.4), (0, 0, 0.2), ST, 0.05),
     box((4.6, 3.6, 3.0), (0, 0, 1.9), WL, 0.05)]
for x in (-2.1, -0.7, 0.7, 2.1):
    o.append(box((0.12, 0.08, 2.9), (x, 1.82, 1.9), WD))
o += [box((5.2, 4.2, 0.3), (0, 0, 3.55), WD, 0.04), box((4.4, 3.6, 1.4), (0, 0, 4.4), ROOF, 0.05, taper=(0.55, 0.55)),
      box((1.4, 0.15, 2.0), (0, 1.86, 1.4), WD, 0.03), box((1.2, 0.08, 1.8), (0, 1.92, 1.4), mat("Door", (0.6, 0.38, 0.2)), 0.02),
      box((1.0, 0.1, 0.8), (-1.6, 1.86, 2.3), GLASS, 0.02), box((1.2, 0.12, 1.0), (-1.6, 1.84, 2.3), WD, 0.02),
      cyl(0.35, 2.4, (1.6, -1.0, 5.0), MET, 8), cyl(0.45, 0.3, (1.6, -1.0, 6.2), MET, 8)]
# Zahnraeder an der Seite
for (cx, cz, r) in ((2.4, 2.6, 0.9), (2.45, 1.3, 0.55)):
    o.append(cyl(r, 0.25, (cx, 0.3, cz), BRASS, 12, rot=(0, math.pi / 2, 0)))
    for k in range(10):
        a = k * math.tau / 10
        o.append(box((0.25, 0.22, 0.22), (cx, 0.3 + math.cos(a) * (r + 0.1), cz + math.sin(a) * (r + 0.1)), BRASS))
    o.append(cyl(0.15, 0.35, (cx, 0.3, cz), MET, 8, rot=(0, math.pi / 2, 0)))
# Gluehbirne auf dem Dach
o += [cyl(0.08, 1.0, (0, 0, 5.5), MET, 6), ico(0.45, (0, 0, 6.3), BULB, 2), cyl(0.25, 0.3, (0, 0, 5.9), BRASS, 8)]
# Werkbank-Kiste vorne mit Bauplan
o += [box((1.4, 0.8, 0.8), (1.5, 2.6, 0.6), WD, 0.03), box((1.0, 0.6, 0.04), (1.5, 2.6, 1.02), mat("Plan", (0.3, 0.5, 0.9))), box((0.3, 0.3, 0.3), (1.0, 2.5, 1.2), RED, 0.03)]
e = join(o, "Erfinder")
export(os.path.join(D, "..", "models", "erfinder.glb"))
render_icon(os.path.join(D, "..", "icons", "st_erfinder.png"), [e], 128, cam_dir=(1.3, 1.6, 0.9))
