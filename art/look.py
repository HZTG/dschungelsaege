# Update 69 Haende & Look: Huete (Ursprung = Kopf-Oberseite, Front +Y), Bart-Verlaengerungen (Material "Beard"),
# Handschuh (Material "Glove", Godot faerbt), Papier-Karte zum Halten. Icons hut_N.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")
BLK = mat("HutSchwarz", (0.12, 0.11, 0.12)); RIB = mat("BandRot", (0.75, 0.15, 0.15)); LEA = mat("LederBraun", (0.55, 0.35, 0.18))
LEA2 = mat("LederDunkel", (0.35, 0.22, 0.12)); WHITE = mat("Weiss", (0.96, 0.96, 0.94)); GOLD = mat("Gold", (0.95, 0.75, 0.25), 0.9, 0.3)
BAN = mat("Banane", (0.98, 0.85, 0.25)); BANT = mat("BananeSpitze", (0.4, 0.3, 0.12)); PRED = mat("PilzRot", (0.85, 0.15, 0.15))
IRON = mat("Eisen", (0.62, 0.64, 0.68), 0.8, 0.35); HORN = mat("Horn", (0.95, 0.9, 0.78)); STRAW = mat("Stroh", (0.9, 0.78, 0.42))
C1 = mat("Rot", (0.9, 0.25, 0.2)); C2 = mat("Gelb", (0.98, 0.82, 0.3)); C3 = mat("Blau", (0.25, 0.5, 0.9)); C4 = mat("Gruen", (0.3, 0.7, 0.35))
PINK = mat("Pink", (1.0, 0.55, 0.75)); LEAF = mat("Blatt", (0.3, 0.6, 0.25)); BEARD = mat("Beard", (0.42, 0.18, 0.06))
GLOVE = mat("Glove", (0.9, 0.9, 0.9)); PAPER = mat("Papier", (0.93, 0.86, 0.68)); INK = mat("Tinte", (0.45, 0.3, 0.18))

huete = []
def hut(objs, name):
    huete.append(join(objs, name))

hut([cyl(0.33, 0.04, (0, 0, 0.0), BLK, 16), cyl(0.21, 0.42, (0, 0, 0.22), BLK, 14), cyl(0.215, 0.07, (0, 0, 0.06), RIB, 14)], "Hut0")  # Zylinder
hut([cyl(0.42, 0.04, (0, 0, 0.0), LEA, 16), cyl(0.22, 0.2, (0, 0, 0.11), LEA, 12, r2=0.18), box((0.1, 0.36, 0.06), (0, 0, 0.21), LEA2),
     cyl(0.225, 0.04, (0, 0, 0.04), LEA2, 12), box((0.2, 0.84, 0.04), (0.36, 0, 0.05), LEA, rot=(0, -0.5, 0)), box((0.2, 0.84, 0.04), (-0.36, 0, 0.05), LEA, rot=(0, 0.5, 0))], "Hut1")  # Cowboy
hut([box((0.7, 0.3, 0.22), (0, 0, 0.1), BLK, 0.03, taper=(0.55, 1)), cyl(0.07, 0.02, (0, 0.16, 0.13), WHITE, 8, rot=(math.pi / 2, 0, 0)),
     box((0.04, 0.02, 0.12), (0, 0.17, 0.13), WHITE, rot=(0, 0.7, 0)), box((0.04, 0.02, 0.12), (0, 0.17, 0.13), WHITE, rot=(0, -0.7, 0))], "Hut2")  # Pirat
hut([cyl(0.22, 0.15, (0, 0, 0.07), WHITE, 12), ico(0.26, (0, 0, 0.3), WHITE, 1, (1, 1, 0.7)), ico(0.15, (0.12, 0.05, 0.36), WHITE, 1)], "Hut3")  # Kochmuetze
b = []
for k in range(5):
    a = k * 0.7 - 1.4
    b += [cyl(0.06, 0.4, (math.sin(a) * 0.12, math.cos(a) * 0.05, 0.16), BAN, 6, rot=(0, a * 0.6, 0), r2=0.04)]
b += [cyl(0.05, 0.06, (0, 0, 0.38), BANT, 6)]
hut(b, "Hut4")  # Bananen
hut([cyl(0.04, 0.1, (0, 0, 0.03), WHITE, 6), ico(0.34, (0, 0, 0.1), PRED, 2, (1, 1, 0.5))] + [ico(0.05, (math.cos(a) * 0.2, math.sin(a) * 0.2, 0.22), WHITE, 1) for a in (0.3, 1.7, 3.0, 4.4, 5.6)], "Hut5")  # Pilz
hut([ico(0.26, (0, 0, 0.0), IRON, 2, (1, 1, 0.75)), cyl(0.27, 0.06, (0, 0, -0.02), GOLD, 14), box((0.05, 0.08, 0.22), (0, 0.25, -0.08), IRON),
     cyl(0.05, 0.28, (0.28, 0, 0.13), HORN, 6, rot=(0, 0.9, 0), r2=0.015), cyl(0.05, 0.28, (-0.28, 0, 0.13), HORN, 6, rot=(0, -0.9, 0), r2=0.015)], "Hut6")  # Wikinger
hut([cyl(0.45, 0.03, (0, 0, 0.0), STRAW, 16), cyl(0.21, 0.14, (0, 0, 0.08), STRAW, 12, r2=0.18), cyl(0.215, 0.05, (0, 0, 0.04), C4, 12)], "Hut7")  # Stroh
hut([ico(0.25, (0, 0, -0.02), C3, 2, (1, 1, 0.6)), box((0.25, 0.04, 0.01), (0, 0.13, 0.0), C2, rot=(0.5, 0, 0)), cyl(0.02, 0.12, (0, 0, 0.17), IRON, 6),
     box((0.5, 0.06, 0.015), (0, 0, 0.24), C1), box((0.06, 0.5, 0.015), (0, 0, 0.24), C2)], "Hut8")  # Propeller
hut([cyl(0.18, 0.4, (0, 0, 0.2), PINK, 10, r2=0.0), ico(0.05, (0, 0, 0.42), C2, 1)] + [ico(0.03, (math.cos(a) * 0.12, math.sin(a) * 0.12, 0.12), (C1, C3, C4)[i % 3], 1) for i, a in enumerate((0.3, 1.5, 2.6, 3.8, 5.0))], "Hut9")  # Party
hut([cyl(0.26, 0.05, (0, 0, -0.05), LEAF, 14)] + [ico(0.06, (math.cos(a) * 0.25, math.sin(a) * 0.25, -0.02), (PINK, C2, WHITE, C1)[i % 4], 1) for i, a in enumerate([k * 0.7 for k in range(9)])], "Hut10")  # Blumenkranz

# Bart-Verlaengerungen: haengen unter dem Kinn (Kopf-Ursprung = Hals; Kinn ca. z -0.63, y 0.24)
bart = []
for n in (1, 2, 3):
    o = []
    for k in range(n * 2):
        w = 0.24 - k * 0.025
        o.append(box((w, 0.13, 0.13), (0, 0.24 - k * 0.015, -0.7 - k * 0.11), BEARD, 0.03))
    o.append(box((0.08, 0.1, 0.1), (0, 0.2 - n * 0.03, -0.7 - n * 0.22 - 0.02), GOLD, 0.02))  # Bart-Perle
    bart.append(join(o, "Bart%d" % n))

hs = join([box((0.21, 0.23, 0.19), (0, 0, 0), GLOVE, 0.04), box((0.24, 0.26, 0.07), (0, 0, 0.12), GLOVE, 0.02),
           box((0.08, 0.09, 0.08), (0.07, 0.08, 0.03), GLOVE, 0.02)], "Handschuh")
karte = join([box((0.5, 0.02, 0.36), (0, 0, 0), PAPER), box((0.36, 0.025, 0.02), (0.02, 0, 0.05), INK), box((0.02, 0.025, 0.22), (-0.1, 0, -0.02), INK),
              box((0.04, 0.03, 0.04), (0.12, 0, -0.08), RIB)], "Karte")

allo = huete + bart + [hs, karte]
export(os.path.join(M, "look.glb"), allo)
for o in allo:
    o.hide_set(True); o.hide_render = True
for i, h in enumerate(huete):
    h.hide_set(False); h.hide_render = False
    render_icon(os.path.join(I, "hut_%d.png" % i), [h], 96, cam_dir=(0.6, 1.8, 0.7))
    h.hide_set(True); h.hide_render = True
