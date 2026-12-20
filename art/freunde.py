# Update 63 Mit Freunden 2: Geschenke-Baum (geschmueckter Baum mit Lichterkette und Paketen) und ein Paket zum Auspacken.
# Blender: z oben, Front +Y (Godot -Z). Objekte: GBaum, Paket (Ursprung Boden), PaketDeckel (sitzt auf dem Paket).
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
random.seed(63)
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")
BARK = mat("Rinde", (0.45, 0.28, 0.15)); LEAF = mat("Tanne", (0.18, 0.5, 0.25)); LEAF2 = mat("TanneHell", (0.3, 0.62, 0.3))
GOLD = mat("Gold", (1.0, 0.78, 0.25), 0.9, 0.3); RED = mat("Rot", (0.88, 0.2, 0.2)); BLUE = mat("Blau", (0.25, 0.5, 0.95))
PINK = mat("Rosa", (0.95, 0.5, 0.75)); WHITE = mat("Weiss", (0.96, 0.94, 0.9)); STONE = mat("Stein", (0.55, 0.54, 0.5))
LAMP = mat("Lichterkette", (1.0, 0.85, 0.5), emit=(1.0, 0.7, 0.3)); STAR = mat("Stern", (1.0, 0.85, 0.3), emit=(1.0, 0.75, 0.2))

# ---- Baum: Stamm, 4 Kegel-Etagen, Kugeln, Lichterkette in Spirale, Stern, Steinring
b = [cyl(1.8, 0.2, (0, 0, 0.1), STONE, 12), cyl(0.28, 1.4, (0, 0, 0.8), BARK, 8)]
for k, (r, z) in enumerate([(2.0, 1.6), (1.6, 2.6), (1.2, 3.5), (0.75, 4.3)]):
    b.append(cyl(r, 1.4, (0, 0, z), LEAF if k % 2 == 0 else LEAF2, 10, r2=0.15))
    for j in range(7 - k):
        a = j * math.tau / (7 - k) + k * 0.5
        rr = r * 0.62
        b.append(ico(0.13, (math.cos(a) * rr, math.sin(a) * rr, z - 0.35), [RED, GOLD, BLUE, PINK][(j + k) % 4], 1))
for i in range(46):
    t = i / 45.0
    z = 1.2 + t * 3.6
    r = 1.95 - t * 1.55
    a = t * math.tau * 3.2
    b.append(ico(0.055, (math.cos(a) * r, math.sin(a) * r, z), LAMP, 1))
b.append(prism([(0, 0.32), (0.09, 0.1), (0.3, 0.1), (0.13, -0.04), (0.2, -0.28), (0, -0.13), (-0.2, -0.28), (-0.13, -0.04), (-0.3, 0.1), (-0.09, 0.1)], 0.1, (0, 0, 5.25), STAR, plane='XZ'))
baum = join(b, "GBaum")

# ---- Paket (0.6 m) mit Schleife; Deckel separat zum Aufklappen
def paket(name, w, h, m, band):
    p = [box((w, w, h), (0, 0, h / 2), m, 0.01), box((0.1, w + 0.01, h + 0.01), (0, 0, h / 2), band), box((w + 0.01, 0.1, h + 0.01), (0, 0, h / 2), band)]
    return join(p, name)
pk = paket("Paket", 0.6, 0.42, RED, GOLD)
d = [box((0.66, 0.66, 0.12), (0, 0, 0.06), RED, 0.01), box((0.1, 0.67, 0.13), (0, 0, 0.06), GOLD), box((0.67, 0.1, 0.13), (0, 0, 0.06), GOLD)]
for sx in (-1, 1):
    d.append(ico(0.11, (sx * 0.1, 0, 0.17), GOLD, 1, (1.2, 0.5, 0.7)))
deckel = join(d, "PaketDeckel")

export(os.path.join(M, "freunde.glb"), [baum, pk, deckel])
pk.hide_set(True); pk.hide_render = True; deckel.hide_set(True); deckel.hide_render = True
render_icon(os.path.join(I, "st_gbaum.png"), [baum], 128, cam_dir=(1.0, 1.7, 0.6))
