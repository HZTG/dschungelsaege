# Update 88 Kettensaegen-Baukasten (Adrian: Kettensaege als grosser Moment): Saege-Werkbank mit Lochwand,
# Schraubstock und vier Teilen, die man einzeln einbaut: Motor, Schwert, Kette, Harz-Sprit (Kanister + Tank).
# Dazu Seilzug-Griff (Ursprung = Austritt am Motor) und ein Seil (1 m lang entlang +Y, wird im Spiel gestreckt).
# Blender: z oben, Front +Y (im Spiel -Z).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
WOOD = mat("Wood", (0.6, 0.38, 0.2)); WDD = mat("WoodDark", (0.36, 0.21, 0.1)); WL = mat("WoodLight", (0.8, 0.6, 0.36))
IRON = mat("Iron", (0.32, 0.32, 0.35), 0.7, 0.45); STEEL = mat("Steel", (0.7, 0.72, 0.75), 0.9, 0.25)
ORANGE = mat("SaegeOrange", (0.95, 0.45, 0.08)); BLK = mat("Schwarz", (0.07, 0.07, 0.08))
HARZ = mat("HarzSprit", (1.0, 0.6, 0.08), 0.0, 0.3, emit=(0.5, 0.25, 0.02)); RED = mat("Karo", (0.78, 0.14, 0.1))
PAINT = mat("Umriss", (0.12, 0.09, 0.07))
TOP = 1.0  # Hoehe der Tischplatte

# ---- Werkbank: dicke Platte, Beine mit Streben, Ablage, Lochwand mit Umrissen, Schraubstock
b = [box((2.6, 1.0, 0.12), (0, 0, TOP - 0.06), WL, 0.015),
     box((2.5, 0.9, 0.05), (0, 0, 0.32), WOOD),
     box((2.7, 0.1, 1.7), (0, -0.55, TOP + 0.85), WOOD, 0.01),          # Lochwand
     box((2.8, 0.14, 0.12), (0, -0.55, TOP + 1.75), WDD, 0.015),
     box((0.12, 0.14, 1.9), (-1.36, -0.55, TOP + 0.85), WDD, 0.01),
     box((0.12, 0.14, 1.9), (1.36, -0.55, TOP + 0.85), WDD, 0.01)]
for sx in (-1, 1):
    for sy in (-1, 1):
        b.append(box((0.12, 0.12, TOP - 0.12), (sx * 1.15, sy * 0.38, (TOP - 0.12) / 2), WDD, 0.01))
    b.append(box((0.08, 0.7, 0.08), (sx * 1.15, 0, 0.5), WDD, rot=(0.9, 0, 0)))
for ix in range(13):  # Loecher der Lochwand
    for iz in range(6):
        b.append(box((0.035, 0.02, 0.035), (-1.2 + ix * 0.2, -0.495, TOP + 0.2 + iz * 0.26), BLK))
# gemalte Umrisse der vier Teile auf der Lochwand (zeigt, was fehlt)
b.append(box((0.5, 0.02, 0.36), (-0.8, -0.49, TOP + 1.15), PAINT))
b.append(box((1.0, 0.02, 0.14), (0.35, -0.49, TOP + 1.3), PAINT))
b.append(box((1.06, 0.02, 0.05), (0.35, -0.49, TOP + 1.06), PAINT))
b.append(box((0.26, 0.02, 0.36), (1.05, -0.49, TOP + 0.6), PAINT))
# Werkzeug an der Wand: Schraubenschluessel, Feile, Handschuhe
b.append(box((0.05, 0.02, 0.42), (-1.15, -0.47, TOP + 0.6), STEEL, rot=(0, 0.3, 0)))
b.append(box((0.03, 0.02, 0.5), (-0.95, -0.47, TOP + 0.55), IRON))
b.append(box((0.18, 0.04, 0.24), (-0.3, -0.46, TOP + 0.55), RED, 0.02))
# Schraubstock vorne rechts
b += [box((0.26, 0.2, 0.14), (1.0, 0.38, TOP + 0.07), IRON, 0.01),
      box((0.26, 0.06, 0.18), (1.0, 0.3, TOP + 0.2), IRON, 0.01),
      box((0.26, 0.06, 0.18), (1.0, 0.48, TOP + 0.2), IRON, 0.01),
      cyl(0.02, 0.4, (1.0, 0.62, TOP + 0.2), STEEL, rot=(1.5708, 0, 0)),
      cyl(0.015, 0.24, (1.0, 0.8, TOP + 0.2), STEEL, rot=(0, 1.5708, 0))]
# Spaene, Oelkanne
for i, (x, y) in enumerate([(-0.2, 0.3), (0.1, 0.35), (0.5, 0.2), (-0.6, 0.38)]):
    b.append(box((0.08, 0.05, 0.015), (x, y, TOP + 0.008), WL, rot=(0, 0, i * 0.9)))
b.append(cyl(0.07, 0.16, (1.15, -0.25, TOP + 0.08), IRON, 8))
b.append(cyl(0.012, 0.2, (1.22, -0.25, TOP + 0.22), IRON, 6, rot=(0, 0.8, 0)))
bank = join(b, "Bank")

# ---- Teil 1: Motor (orange Gehaeuse, Kuehlrippen, Anwerf-Gehaeuse vorne, hinterer Griff)
MX = -0.35
m = [box((0.5, 0.36, 0.34), (MX, 0, TOP + 0.24), ORANGE, 0.03),
     box((0.3, 0.3, 0.06), (MX + 0.05, 0, TOP + 0.44), BLK, 0.01)]
for i in range(5):
    m.append(box((0.03, 0.34, 0.18), (MX - 0.15 + i * 0.07, -0.02, TOP + 0.52), BLK))
m.append(cyl(0.15, 0.08, (MX, 0.2, TOP + 0.26), BLK, 10, rot=(1.5708, 0, 0)))   # Anwerf-Gehaeuse
m.append(box((0.08, 0.09, 0.3), (MX - 0.3, 0, TOP + 0.24), BLK, 0.02))           # hinterer Griff
m.append(box((0.3, 0.09, 0.08), (MX - 0.18, 0, TOP + 0.41), BLK, 0.02))
m.append(box((0.08, 0.06, 0.04), (MX - 0.26, 0.05, TOP + 0.36), RED, 0.01))      # Gashebel
m.append(cyl(0.04, 0.4, (MX + 0.05, 0, TOP + 0.62), BLK, 8, rot=(1.5708, 0, 0))) # Buegelgriff oben
m.append(box((0.04, 0.04, 0.2), (MX + 0.05, 0.2, TOP + 0.52), BLK))
m.append(box((0.04, 0.04, 0.2), (MX + 0.05, -0.2, TOP + 0.52), BLK))
motor = join(m, "Motor")

# ---- Teil 2: Schwert (Fuehrungsschiene)
s = [box((0.95, 0.03, 0.13), (0.37, 0, TOP + 0.2), STEEL, 0.008),
     cyl(0.065, 0.03, (0.84, 0, TOP + 0.2), STEEL, 12, rot=(1.5708, 0, 0)),
     box((0.6, 0.032, 0.02), (0.3, 0, TOP + 0.2), IRON)]
schwert = join(s, "Schwert")

# ---- Teil 3: Kette (Glieder und Zaehne rund um das Schwert)
c = []
for i in range(16):
    x = -0.08 + i * 0.058
    c.append(box((0.04, 0.05, 0.025), (x, 0, TOP + 0.28), IRON))
    c.append(box((0.04, 0.05, 0.025), (x, 0, TOP + 0.12), IRON))
    if i % 2 == 0:
        c.append(prism([(0, 0), (0.035, 0), (0.03, 0.03)], 0.04, loc=(x - 0.02, 0, TOP + 0.29), m=STEEL, plane='XZ'))
for a in range(5):
    ang = -1.2 + a * 0.6
    c.append(box((0.04, 0.05, 0.025), (0.84 + math.cos(ang) * 0.08, 0, TOP + 0.2 + math.sin(ang) * 0.08), IRON, rot=(0, -ang, 0)))
kette = join(c, "Kette")

# ---- Teil 4: Harz-Sprit (Kanister daneben + leuchtender Tankdeckel am Motor)
k = [box((0.26, 0.14, 0.36), (-1.0, 0.15, TOP + 0.18), RED, 0.02),
     box((0.22, 0.03, 0.26), (-1.0, 0.23, TOP + 0.18), HARZ, 0.01),
     box((0.06, 0.06, 0.08), (-0.92, 0.15, TOP + 0.4), BLK),
     box((0.16, 0.04, 0.04), (-1.05, 0.15, TOP + 0.4), BLK),
     cyl(0.045, 0.05, (MX + 0.15, -0.12, TOP + 0.43), HARZ, 8)]
sprit = join(k, "Sprit")

# ---- Seilzug: Griff (Ursprung am Austritt) und Seil (1 m entlang +Y ab Ursprung)
g = [box((0.16, 0.04, 0.04), (MX, 0.27, TOP + 0.26), BLK, 0.01),
     box((0.03, 0.04, 0.04), (MX, 0.25, TOP + 0.26), BLK)]
griff = join(g, "Griff", origin=(MX, 0.25, TOP + 0.26))
seil = join([cyl(0.008, 1.0, (MX, 0.25 + 0.5, TOP + 0.26), WL, 5, rot=(1.5708, 0, 0))], "Seil", origin=(MX, 0.25, TOP + 0.26))

alle = [bank, motor, schwert, kette, sprit, griff, seil]
export(os.path.join(M, "saegebau.glb"), alle)
render_icon(os.path.join(D, "..", "icons", "st_saegebau.png"), alle, 128, cam_dir=(0.6, 2.0, 1.1))
print("ok")
