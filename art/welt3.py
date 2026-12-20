# Update 91 "Kleine Welt-Sachen" (Funktions-Check, Adrian: kleine Sachen zuerst): Wetterfahne, Laubhaufen,
# Schlammloch, Baumkiste, Pulverfaesschen fuer Wurzelstoecke. Blender: z oben, Front +Y. -> models/welt3.glb
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
random.seed(91)
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
IRON = mat("Iron", (0.28, 0.28, 0.31), 0.8, 0.4); BRASS = mat("Messing", (0.9, 0.7, 0.25), 0.9, 0.3)
WD = mat("WoodDark", (0.36, 0.22, 0.11)); WM = mat("WoodMid", (0.58, 0.38, 0.21)); WL = mat("WoodLight", (0.76, 0.54, 0.32))
RED = mat("Rot", (0.8, 0.2, 0.15)); MUD = mat("Schlamm", (0.33, 0.22, 0.12), 0.0, 0.25); MUDL = mat("SchlammHell", (0.45, 0.32, 0.18))
L1 = mat("Laub1", (0.85, 0.45, 0.15)); L2 = mat("Laub2", (0.75, 0.3, 0.12)); L3 = mat("Laub3", (0.9, 0.7, 0.2)); L4 = mat("Laub4", (0.45, 0.55, 0.2))
ROPE = mat("Rope", (0.78, 0.66, 0.45)); BLACK = mat("Schwarz", (0.12, 0.11, 0.11))
out = []

# ---- Wetterfahne: Mast + Kreuz (fest) und drehbarer Pfeil mit Axt-Spitze und Eichhoernchen-Schwanz
f = [cyl(0.05, 1.6, (0, 0, 0.8), IRON, 8), ico(0.09, (0, 0, 1.62), BRASS, 1)]
for a, ch in ((0, 'N'), (math.pi / 2, 'O')):
    f.append(box((0.9, 0.03, 0.03), (0, 0, 1.25), IRON, rot=(0, 0, a)))
for x, y in ((0.45, 0), (-0.45, 0), (0, 0.45), (0, -0.45)):
    f.append(ico(0.05, (x, y, 1.25), BRASS, 1))
out.append(join(f, "FahneMast"))
p = [box((1.1, 0.03, 0.03), (0, 0, 0), IRON),
     prism([(0.0, -0.18), (0.3, 0.0), (0.0, 0.18)], 0.04, (0.55, 0, 0), BRASS, plane='XZ'),  # Axt-Blatt vorn
     prism([(0.0, 0.0), (-0.25, 0.28), (-0.45, 0.22), (-0.4, -0.05)], 0.04, (-0.5, 0, 0), RED, plane='XZ')]  # Schwanz hinten
out.append(join(p, "FahnePfeil", origin=(0, 0, 0)))

# ---- Laubhaufen: drei Groessen aus vielen bunten Blaettern
for v, (r, h, n) in enumerate([(0.7, 0.35, 40), (1.0, 0.5, 60), (1.3, 0.6, 85)]):
    l = [ico(r * 0.85, (0, 0, h * 0.2), L1, 1, (1, 1, h / r * 0.9))]
    for i in range(n):
        a = random.uniform(0, math.tau); d = random.uniform(0, r) ** 0.8
        z = h * (1 - (d / r) ** 2) * random.uniform(0.6, 1.1)
        l.append(box((0.16, 0.11, 0.02), (math.cos(a) * d, math.sin(a) * d, z), random.choice([L1, L2, L3, L4]), rot=(random.uniform(-0.6, 0.6), random.uniform(-0.6, 0.6), random.uniform(0, 3))))
    out.append(join(l, "Laub%d" % v))

# ---- Schlammloch: flache Pfuetze mit Rand und Blasen (Ursprung Bodenhoehe)
s = [cyl(1.6, 0.04, (0, 0, 0.02), MUD, 14, r2=1.5)]
for i in range(10):
    a = i / 10 * math.tau + random.uniform(-0.2, 0.2)
    s.append(ico(random.uniform(0.18, 0.3), (math.cos(a) * 1.55, math.sin(a) * 1.45, 0.02), MUDL, 1, (1.4, 1, 0.35)))
for i in range(4):
    s.append(ico(0.06, (random.uniform(-0.8, 0.8), random.uniform(-0.7, 0.7), 0.05), MUDL, 1))
out.append(join(s, "Schlamm"))

# ---- Baumkiste: Holzkiste mit Seil, haengt in der Krone (Ursprung oben am Seil)
k = [box((0.6, 0.5, 0.45), (0, 0, -0.9), WL, 0.02), box((0.62, 0.06, 0.06), (0, 0.25, -0.85), WD), box((0.62, 0.06, 0.06), (0, -0.25, -0.85), WD),
     box((0.08, 0.08, 0.1), (0, 0.27, -0.95), BRASS), cyl(0.02, 0.62, (0, 0, -0.36), ROPE, 6)]
out.append(join(k, "Baumkiste", origin=(0, 0, 0)))

# ---- Pulverfaesschen mit Zuendschnur (Wurzelstock sprengen, nur Staub und Konfetti)
b = [cyl(0.2, 0.36, (0, 0, 0.18), WM, 10), cyl(0.21, 0.04, (0, 0, 0.06), IRON, 10), cyl(0.21, 0.04, (0, 0, 0.3), IRON, 10),
     box((0.16, 0.02, 0.1), (0, 0.2, 0.2), mat("Papier", (0.95, 0.9, 0.75))), cyl(0.012, 0.3, (0.05, 0, 0.48), BLACK, 5, rot=(0.4, 0, 0))]
out.append(join(b, "Pulverfass"))

export(os.path.join(M, "welt3.glb"), out)
print("ok")
