# Update 68 Feste & Spiele: Haendler Mo (wandernd) + Karren, Zielscheibe + Wurfaxt, Schnitzbank + 4 Figuren,
# Boersentafel, Weihnachtsbaum (Xbaum), Kuerbis, Torte (Spiel-Geburtstag).
# Blender: z oben, Front +Y (Godot -Z). Ursprung am Boden.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")
SKIN = mat("Haut", (0.85, 0.62, 0.45)); BLK = mat("Schwarz", (0.05, 0.05, 0.06)); WHITE = mat("Weiss", (0.95, 0.95, 0.92))
VEST = mat("WesteLila", (0.48, 0.22, 0.55)); SHIRT = mat("HemdCreme", (0.92, 0.86, 0.7)); PANTS = mat("HoseGruen", (0.25, 0.4, 0.3))
HAT = mat("HutRot", (0.8, 0.2, 0.18)); FEATHER = mat("Feder", (0.25, 0.75, 0.55)); BOOT = mat("Stiefel", (0.25, 0.16, 0.1))
BAG = mat("Rucksack", (0.55, 0.38, 0.2)); GOLD = mat("Gold", (0.95, 0.75, 0.25), 0.9, 0.3); BEARD = mat("BartSchwarz", (0.16, 0.12, 0.1))
WD = mat("WoodMid", (0.58, 0.37, 0.2)); WDD = mat("WoodDark", (0.36, 0.2, 0.11)); WDL = mat("WoodLight", (0.82, 0.64, 0.42))
C1 = mat("StoffRot", (0.85, 0.25, 0.2)); C2 = mat("StoffGelb", (0.98, 0.82, 0.3)); C3 = mat("StoffBlau", (0.25, 0.5, 0.85))
IRON = mat("Eisen", (0.6, 0.62, 0.66), 0.8, 0.35); RED = mat("ZielRot", (0.85, 0.15, 0.12)); STRAW = mat("Stroh", (0.88, 0.75, 0.4))
BOARD = mat("Tafel", (0.12, 0.16, 0.14)); PINE = mat("Tanne", (0.15, 0.42, 0.25)); STAR = mat("Stern", (1, 0.85, 0.3), emit=(1, 0.8, 0.3))
B1 = mat("KugelRot", (0.9, 0.15, 0.15), 0.6, 0.3); B2 = mat("KugelGold", (1, 0.8, 0.3), 0.8, 0.3); B3 = mat("KugelBlau", (0.3, 0.5, 1), 0.6, 0.3)
PUMP = mat("Kuerbis", (0.95, 0.5, 0.1)); STEM = mat("Stiel", (0.3, 0.45, 0.15)); FIRE = mat("KerzeLicht", (1, 0.8, 0.3), emit=(1, 0.7, 0.2))
CAKE = mat("Teig", (0.95, 0.85, 0.65)); CREAM = mat("Sahne", (1, 0.97, 0.95)); BERRY = mat("Beere", (0.85, 0.1, 0.25)); CHOC = mat("Schoko", (0.4, 0.22, 0.12))

# ---- Haendler Mo: grosser Hut mit Feder, Weste, riesiger Rucksack voller Kram
from figur_kit import *
from mathutils import Vector
# Figuren-Baukasten: schlanker, schlauer Wanderhändler, Weste mit Goldknöpfen, großer Hut mit Feder, Rucksack bis über den Kopf
f = Figur(0.97, schulter=0.3, brust=0.31, taille=0.27, huefte=0.26, arm=0.95)
beine(f, PANTS, BOOT)
rumpf(f, SHIRT, PANTS)
f.add("Torso", schale(f, VEST, 0.66, 1.24, 0.02, bogen=(math.pi / 2 + 0.3, 2.5 * math.pi - 0.3), n=12), *knoepfe(f, GOLD, (0.82, 0.98), x=0.11))
arme(f, SHIRT, SKIN, "lang")
kopf(f, SKIN, haar=BEARD, haarstil="kurz", bart=BEARD, bartstil="zwirbel", blick="schlau", mund="grinsen", nase=1.1)
f.add("Head", *hut(0.42, 0.22, 0.26, HAT, band=GOLD, z0=H + 0.17, oben=0.85),
      huelle([Vector((0.2, -0.0, H + 0.3)), Vector((0.22, 0.04, H + 0.32)), Vector((0.24, -0.35, H + 0.62)), Vector((0.21, -0.3, H + 0.6))], FEATHER))
f.add("Torso", loft_z([(0.75, 0.32, 0.12, 0.2, -0.42), (1.2, 0.37, 0.15, 0.24, -0.44), (1.75, 0.34, 0.14, 0.22, -0.44), (1.9, 0.24, 0.1, 0.15, -0.43)], BAG, 8),
      loft_pfad([((-0.36, -0.46, 1.98), 0.17, 0.17), ((0.36, -0.46, 1.98), 0.17, 0.17)], C3, 8),
      cyl(0.06, 0.9, (0.3, -0.7, 1.5), WDD, 6), kugel((-0.3, -0.72, 0.9), 0.12, mat("Topf", (0.5, 0.5, 0.55), 0.7, 0.4)),
      box((0.3, 0.05, 0.3), (-0.38, -0.5, 1.5), C1, rot=(0, 0, 0.3)), *traeger(f, BAG, 0.15, 0.85, 1.24, 0.06))
h = [f.fertig(einzeln="Haendler_")]
haendler = join(h, "Haendler")

# ---- Karren mit bunter Markise
k = [box((2.4, 1.4, 0.15), (0, 0, 0.8), WD, 0.02), box((2.4, 0.08, 0.5), (0, 0.66, 1.1), WDD), box((2.4, 0.08, 0.5), (0, -0.66, 1.1), WDD),
     box((0.08, 1.4, 0.5), (1.16, 0, 1.1), WDD), cyl(0.45, 0.1, (0.6, 0.75, 0.45), WDD, 12, rot=(math.pi / 2, 0, 0)),
     cyl(0.45, 0.1, (0.6, -0.75, 0.45), WDD, 12, rot=(math.pi / 2, 0, 0)), box((1.2, 0.08, 0.08), (-1.7, 0.4, 0.75), WDD), box((1.2, 0.08, 0.08), (-1.7, -0.4, 0.75), WDD)]
for sx in (-1, 1):
    for sy in (-1, 1):
        k.append(box((0.08, 0.08, 1.5), (sx * 1.1, sy * 0.62, 1.6), WDD))
for i in range(6):
    k.append(box((0.42, 1.6, 0.06), (-1.05 + i * 0.42, 0, 2.38), C1 if i % 2 == 0 else C2, rot=(0, 0, 0)))
for i, m_ in enumerate((C3, GOLD, B1, PUMP, STRAW)):
    k.append(ico(0.17, (-0.8 + i * 0.4, 0.1 * (i % 2), 1.05), m_, 1))
karren = join(k, "Karren")

# ---- Zielscheibe auf Holzbock (Mitte bei z 1.6), Front +Y
z = [box((0.12, 0.5, 2.0), (-0.5, -0.4, 1.0), WDD, rot=(0.25, 0, 0)), box((0.12, 0.5, 2.0), (0.5, -0.4, 1.0), WDD, rot=(0.25, 0, 0)),
     cyl(0.75, 0.24, (0, 0, 1.6), STRAW, 24, rot=(math.pi / 2, 0, 0))]
for i, (r, m_) in enumerate(((0.62, WHITE), (0.48, RED), (0.34, WHITE), (0.2, RED), (0.08, GOLD))):
    z.append(cyl(r, 0.02, (0, 0.125 + i * 0.006, 1.6), m_, 24, rot=(math.pi / 2, 0, 0)))
ziel = join(z, "Zielscheibe")
w = [cyl(0.03, 0.55, (0, 0, 0.27), WDL, 6), box((0.04, 0.22, 0.14), (0, 0.08, 0.5), IRON)]
wurfaxt = join(w, "Wurfaxt")

# ---- Schnitzbank mit Spaenen und Messer
s = [box((1.8, 0.8, 0.12), (0, 0, 0.9), WD, 0.02)]
for sx in (-1, 1):
    for sy in (-1, 1):
        s.append(box((0.12, 0.12, 0.85), (sx * 0.8, sy * 0.32, 0.42), WDD))
s += [box((0.5, 0.35, 0.3), (0.5, 0, 1.1), WDL, 0.04), box((0.04, 0.2, 0.02), (-0.2, 0.1, 0.97), IRON), cyl(0.025, 0.14, (-0.2, -0.05, 0.97), WDD, 6, rot=(math.pi / 2, 0, 0))]
for i in range(8):
    s.append(box((0.12, 0.04, 0.015), (-0.6 + i * 0.13, 0.25 - 0.06 * (i % 3), 0.97), WDL, rot=(0, 0, i)))
bank = join(s, "Schnitzbank")
figs = []
f = [ico(0.13, (0, 0, 0.12), WDL, 1, (1.2, 1, 0.8)), ico(0.08, (0, 0.06, 0.27), WDL, 1), box((0.06, 0.06, 0.03), (0, 0.14, 0.26), WD)]
figs.append(join(f, "Figur0"))  # Ente
f = [ico(0.11, (0, 0, 0.13), WDL, 1, (1, 0.9, 1.2)), ico(0.1, (0, 0, 0.32), WDL, 1), ico(0.04, (-0.1, 0, 0.35), WD, 1), ico(0.04, (0.1, 0, 0.35), WD, 1),
     cyl(0.02, 0.25, (0, -0.12, 0.12), WD, 5, rot=(0.6, 0, 0))]
figs.append(join(f, "Figur1"))  # Affe
f = [ico(0.13, (0, 0, 0.14), WD, 1, (1, 0.9, 1.1)), ico(0.1, (0, 0.02, 0.34), WD, 1), ico(0.035, (-0.07, 0, 0.43), WD, 1), ico(0.035, (0.07, 0, 0.43), WD, 1),
     ico(0.035, (0, 0.11, 0.33), WDD, 1)]
figs.append(join(f, "Figur2"))  # Baer
f = [cyl(0.05, 0.2, (0, 0, 0.1), WDL, 8), ico(0.15, (0, 0, 0.24), WD, 1, (1, 1, 0.55))]
figs.append(join(f, "Figur3"))  # Pilz

# ---- Boersentafel: grosse dunkle Tafel mit Holzrahmen und Glocke (Text kommt aus Godot)
b = [box((4.2, 0.2, 2.4), (0, 0, 2.4), BOARD), box((4.5, 0.3, 0.18), (0, 0, 3.66), WD), box((4.5, 0.3, 0.18), (0, 0, 1.14), WD),
     box((0.25, 0.3, 3.7), (-2.2, 0, 1.85), WDD), box((0.25, 0.3, 3.7), (2.2, 0, 1.85), WDD), cyl(0.18, 0.3, (0, 0, 3.95), GOLD, 10, r2=0.06),
     box((1.6, 0.06, 0.32), (0, 0.13, 3.35), C2)]
boerse = join(b, "Boersentafel")

# ---- Weihnachtsbaum (5 m) mit Kugeln und Stern
x = [cyl(0.25, 1.0, (0, 0, 0.5), WDD, 8)]
for i, (r, zz) in enumerate(((1.9, 1.6), (1.5, 2.6), (1.1, 3.5), (0.7, 4.3))):
    x.append(cyl(r, 1.5, (0, 0, zz), PINE, 10, r2=0.1))
    for j in range(6 + i):
        a = j * math.tau / (6 + i) + i
        x.append(ico(0.13, (math.cos(a) * r * 0.62, math.sin(a) * r * 0.62, zz - 0.25), (B1, B2, B3)[(i + j) % 3], 1))
x += [ico(0.3, (0, 0, 5.1), STAR, 1, (1, 0.4, 1))]
xbaum = join(x, "Xbaum")

# ---- Kuerbis mit Gesicht (Licht kommt aus Godot)
p = [ico(0.45, (0, 0, 0.36), PUMP, 2, (1.2, 1.1, 0.85)), cyl(0.06, 0.2, (0, 0, 0.78), STEM, 6),
     prism([(-0.08, 0), (0.08, 0), (0, 0.12)], 0.06, (-0.18, 0.47, 0.45), FIRE), prism([(-0.08, 0), (0.08, 0), (0, 0.12)], 0.06, (0.18, 0.47, 0.45), FIRE),
     box((0.4, 0.06, 0.08), (0, 0.48, 0.25), FIRE)]
kuerbis = join(p, "Kuerbis")

# ---- Torte: 3 Stockwerke, Beeren, Kerzen
t = [cyl(1.0, 0.5, (0, 0, 0.25), CAKE, 20), cyl(1.02, 0.1, (0, 0, 0.5), CREAM, 20), cyl(0.7, 0.45, (0, 0, 0.75), CHOC, 18), cyl(0.72, 0.08, (0, 0, 0.98), CREAM, 18),
     cyl(0.42, 0.4, (0, 0, 1.18), CAKE, 16), cyl(0.44, 0.07, (0, 0, 1.4), CREAM, 16)]
for i in range(10):
    a = i * math.tau / 10
    t.append(ico(0.08, (math.cos(a) * 0.9, math.sin(a) * 0.9, 0.58), BERRY, 1))
for i in range(5):
    a = i * math.tau / 5
    t += [cyl(0.03, 0.3, (math.cos(a) * 0.25, math.sin(a) * 0.25, 1.58), C3 if i % 2 else C1, 6), ico(0.04, (math.cos(a) * 0.25, math.sin(a) * 0.25, 1.78), FIRE, 1, (1, 1, 1.6))]
torte = join(t, "Torte")

allo = [haendler, karren, ziel, wurfaxt, bank] + figs + [boerse, xbaum, kuerbis, torte]
export(os.path.join(M, "feste.glb"), allo)
for o in allo:
    o.hide_set(True); o.hide_render = True
haendler.hide_set(False); haendler.hide_render = False
render_icon(os.path.join(I, "haendler.png"), [haendler], 128, cam_dir=(0.6, 1.8, 0.5))
haendler.hide_set(True); haendler.hide_render = True
torte.hide_set(False); torte.hide_render = False
render_icon(os.path.join(I, "torte.png"), [torte], 128, cam_dir=(0.6, 1.8, 1.0))
