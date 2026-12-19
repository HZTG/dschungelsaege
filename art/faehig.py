# v25 Faehigkeiten: Icons fuer Wirbelwind, Abprall-Axt, Holz-Sog (nur PNGs). Blender: z oben.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
I = os.path.join(os.path.dirname(__file__), "..", "icons")
WIND = mat("Wind", (0.75, 0.95, 1.0), emit=(0.4, 0.8, 1.0)); WOOD = mat("Handle", (0.55, 0.35, 0.18)); STEEL = mat("Steel", (0.75, 0.78, 0.82), 0.9, 0.3)
GLOW = mat("Glow", (1.0, 0.8, 0.3), emit=(1.0, 0.7, 0.2)); LOG = mat("Log", (0.6, 0.38, 0.2)); RING = mat("Ring", (0.3, 1.0, 0.7), emit=(0.2, 0.9, 0.6))

def axe(loc, rz):
    return [cyl(0.05, 0.9, (loc[0], loc[1], loc[2]), WOOD, 6, rot=(0, 0, rz)),
            box((0.36, 0.08, 0.26), (loc[0] + 0.15 * math.cos(rz), loc[1] + 0.15 * math.sin(rz), loc[2] + 0.38), STEEL, 0.02, rot=(0, 0, rz))]

# Wirbelwind: Spirale aus Windbaendern um eine Axt
w = axe((0, 0, 0.3), 0.6)
for i in range(22):
    t = i / 21
    a = t * math.tau * 2.2
    r = 0.25 + 0.55 * t
    w.append(box((0.22, 0.05, 0.05), (math.cos(a) * r, math.sin(a) * r, t * 1.1), WIND, rot=(0, 0, a + math.pi / 2)))
wirbel = join(w, "Wirbel")

# Abprall-Axt: fliegende Axt mit Leuchtbogen zwischen drei Stammscheiben
p = axe((0, 0, 0.5), 0.0)
for k, (x, y) in enumerate(((-0.7, -0.5), (0.0, 0.7), (0.75, -0.4))):
    p.append(cyl(0.18, 0.5, (x, y, 0.25), LOG, 8))
for i in range(14):
    t = i / 13
    p.append(ico(0.04, (-0.7 + 1.45 * t, -0.5 + 1.2 * math.sin(t * math.pi) - 0.1 * t, 0.6 + 0.3 * math.sin(t * math.pi)), GLOW, 0))
abprall = join(p, "Abprall")

# Holz-Sog: Stamme fliegen in einen leuchtenden Ring
s = [cyl(0.55, 0.06, (0, 0, 0.05), RING, 16), cyl(0.4, 0.07, (0, 0, 0.05), mat("Hole", (0.05, 0.1, 0.08)), 16)]
for k in range(5):
    a = k * math.tau / 5
    r = 0.7 + 0.1 * k
    s.append(cyl(0.09, 0.45, (math.cos(a) * r, math.sin(a) * r, 0.25 + 0.12 * k), LOG, 8, rot=(math.pi / 2, 0, a)))
    s.append(box((0.3, 0.03, 0.03), (math.cos(a) * (r + 0.3), math.sin(a) * (r + 0.3), 0.25 + 0.12 * k), WIND, rot=(0, 0, a)))
sog = join(s, "Sog")

for o in (wirbel, abprall, sog):
    o.hide_render = True
for o, n in ((wirbel, "ab_wirbel"), (abprall, "ab_abprall"), (sog, "ab_sog")):
    o.hide_render = False
    render_icon(os.path.join(I, n + ".png"), [o], 128, cam_dir=(1.0, -1.4, 1.1))
    o.hide_render = True
