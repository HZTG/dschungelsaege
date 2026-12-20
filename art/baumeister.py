# Update 99 "Baumeister-Huette" (Adrian 20:02: "erfinder werkstatt irgendwie ueberarbeiten, vielleicht ne huette mit den
# stationen zum upgraden"). Offene Werkstatt-Huette am alten Erfinder-Platz: drinnen 7 Modelltische, auf jedem eine
# kleine Nachbildung einer Station. Blender: z oben, Front +Y (= Godot -Z, Eingang). -> models/baumeister.glb
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
random.seed(99)
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
WD = mat("WoodDark", (0.36, 0.22, 0.11)); WM = mat("WoodMid", (0.58, 0.38, 0.21)); WL = mat("WoodLight", (0.76, 0.54, 0.32))
ROOF = mat("Schindel", (0.42, 0.26, 0.16)); ROOF2 = mat("SchindelHell", (0.52, 0.33, 0.2))
IRON = mat("Iron", (0.28, 0.28, 0.31), 0.8, 0.4); GOLD = mat("Gold", (1.0, 0.78, 0.25), 1.0, 0.25)
FELT = mat("Filz", (0.32, 0.45, 0.28)); PAPER = mat("Papier", (0.95, 0.9, 0.75)); BLUE = mat("Bauplan", (0.36, 0.48, 0.66))
GLOW = mat("Glow", (1.0, 0.75, 0.35), emit=(1.0, 0.7, 0.3))
out = []
W, T, H = 3.6, 3.0, 3.0   # halbe Breite, halbe Tiefe, Wandhoehe

h = []
# Boden aus Dielen
for i in range(15):
    y = -T + 0.2 + i * 0.4
    h.append(box((2 * W, 0.38, 0.12), (random.uniform(-0.02, 0.02), y, 0.06), WM if i % 2 else WL, 0.01))
# Rueckwand und Seitenwaende aus liegenden Brettern, oben ein offenes Lichtband
for i in range(7):
    z = 0.32 + i * 0.3
    h.append(box((2 * W, 0.14, 0.28), (0, -T, z), WM if i % 2 else WD, 0.01))
    for s in (-1, 1):
        h.append(box((0.14, 2 * T - 0.6, 0.28), (s * W, -0.3, z), WD if i % 2 else WM, 0.01))
h.append(box((2 * W, 0.16, 0.3), (0, -T, H - 0.15), WD, 0.01))
for s in (-1, 1):
    h.append(box((0.16, 2 * T, 0.3), (s * W, 0, H - 0.15), WD, 0.01))
# Pfosten an den Ecken und vorne, dicker Balken ueber dem Eingang
for x in (-W, -W / 3, W / 3, W):
    for y in (-T, T):
        h.append(box((0.26, 0.26, H), (x, y, H / 2), WD, 0.02))
h.append(box((2 * W + 0.3, 0.3, 0.34), (0, T, H - 0.05), WD, 0.02))
# Satteldach, First von vorn nach hinten, Schindel-Reihen
for s in (-1, 1):
    run, rise = W + 0.5, 1.7
    ang = math.atan2(rise, run)
    ln = math.hypot(run, rise)
    for k in range(5):
        t = (k + 0.5) / 5
        x = s * (run * (1 - t))
        z = H + rise * t
        h.append(box((ln / 5 + 0.12, 2 * T + 0.8, 0.12), (x, 0, z + 0.06), ROOF if k % 2 else ROOF2, 0.01, rot=(0, s * ang, 0)))
h.append(box((0.3, 2 * T + 0.9, 0.22), (0, 0, H + 1.78), WD, 0.02))
# Giebel vorn mit Schildbrett, hinten geschlossen
for y in (-T, T):
    h.append(prism([(-W, H), (W, H), (0, H + 1.6)], 0.14, (0, y, 0), WM, plane='XZ'))
h.append(box((3.0, 0.1, 0.62), (0, T + 0.1, H + 0.55), PAPER, 0.01))
h.append(box((3.2, 0.12, 0.08), (0, T + 0.12, H + 0.88), WD))
h.append(box((3.2, 0.12, 0.08), (0, T + 0.12, H + 0.22), WD))
# Baupläne an der Rückwand, Hängelampe
for i, x in enumerate((-2.2, 0.0, 2.2)):
    h.append(box((1.2, 0.05, 0.75), (x, -T + 0.1, 2.25), BLUE, 0.01, rot=(0, random.uniform(-0.06, 0.06), 0)))
    h.append(box((0.08, 0.06, 0.08), (x, -T + 0.12, 2.6), IRON))
h += [cyl(0.015, 0.8, (0, 0, H + 0.6), IRON, 6), box((0.36, 0.36, 0.28), (0, 0, H + 0.08), IRON, 0.01), box((0.26, 0.26, 0.2), (0, 0, H + 0.06), GLOW)]
out.append(join(h, "BaumHuette"))

# ---- Modelltisch: Platte 1.5 x 0.8, Hoehe 0.9, gruener Filz fuer das Modell, vorne Leiste mit 5 Haken fuer Plaketten.
t = [box((1.56, 0.86, 0.08), (0, 0, 0.88), WM, 0.02), box((1.3, 0.62, 0.02), (0, -0.04, 0.93), FELT)]
for x in (-0.7, 0.7):
    for y in (-0.34, 0.34):
        t.append(box((0.09, 0.09, 0.86), (x, y, 0.43), WD, 0.01))
t.append(box((1.4, 0.06, 0.08), (0, 0.34, 0.2), WD))
t.append(box((1.6, 0.08, 0.12), (0, 0.44, 0.78), WD, 0.01))
for i in range(5):
    t.append(cyl(0.015, 0.08, (-0.56 + i * 0.28, 0.49, 0.72), IRON, 6, rot=(math.pi / 2, 0, 0)))
t.append(box((0.62, 0.05, 0.2), (0, 0.46, 0.98), PAPER, 0.01))
out.append(join(t, "Modelltisch"))

# ---- Kronen-Pfosten (Stufe 5 an der echten Station): Pfosten mit Querholz, die goldene Krone haengt dran
k = [box((0.18, 0.18, 2.6), (0, 0, 1.3), WD, 0.02), box((0.36, 0.36, 0.12), (0, 0, 0.06), WD, 0.02), box((1.0, 0.14, 0.12), (0.3, 0, 2.5), WD, 0.01),
     cyl(0.012, 0.3, (0.6, 0, 2.3), IRON, 6), ico(0.08, (0, 0, 2.66), GOLD)]
out.append(join(k, "StKronenPfosten"))

export(os.path.join(M, "baumeister.glb"), out)
print("OK baumeister", [o.name for o in out])
