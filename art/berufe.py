# Update 120 Helfer-Berufe + Erkundung: Berufs-Tafel, Kleidung/Werkzeug je Beruf, Baumschule, Kohlenmeiler,
# Ausguck, Expeditions-Tor mit Steg, Logbuch-Tafel, Rucksack und Fund-Buendel, Fund-Ecke am Rohstoff-Regal.
# Blender: z oben, Vorderseite +Y (= Godot -Z). Ursprung jeweils Boden-Mitte. -> models/berufe.glb (berufe.gd, erkundung.gd)
# Kleidung: Einheit = Koerper-Radius 0.5 (wie art/helferschule.py), Hut-Ursprung = Hut-Unterkante,
# Ruecken-Werkzeug-Ursprung = Befestigungspunkt hinten (Ruecken = Blender -Y).
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
random.seed(120)
D = os.path.dirname(__file__)
WD = mat("WoodDark", (0.36, 0.22, 0.11)); WM = mat("WoodMid", (0.58, 0.38, 0.21)); WL = mat("WoodLight", (0.8, 0.6, 0.36))
BARK = mat("Rinde", (0.32, 0.2, 0.1)); RING = mat("Jahresringe", (0.86, 0.68, 0.42)); STEEL = mat("Steel", (0.8, 0.82, 0.88), 0.9, 0.25)
IRON = mat("Iron", (0.28, 0.28, 0.31), 0.8, 0.4); PAPER = mat("Papier", (0.96, 0.92, 0.78)); INK = mat("Tinte", (0.25, 0.16, 0.08))
RED = mat("Rot", (0.78, 0.22, 0.16)); GREEN = mat("Gruen", (0.26, 0.52, 0.22)); LEAF = mat("Blatt", (0.36, 0.66, 0.26))
EDEL = mat("EdelBlatt", (0.72, 0.24, 0.3)); SOIL = mat("Erde", (0.3, 0.2, 0.12)); EARTH = mat("MeilerErde", (0.4, 0.3, 0.2))
COAL = mat("Kohle", (0.12, 0.12, 0.13)); STRAW = mat("Stroh", (0.9, 0.78, 0.4)); KHAKI = mat("Khaki", (0.76, 0.68, 0.46))
BROWN = mat("Leder", (0.45, 0.28, 0.14)); WOOL = mat("Wolle", (0.82, 0.18, 0.14)); BLUE = mat("Blau", (0.22, 0.4, 0.7))
BLACKC = mat("Russ", (0.16, 0.15, 0.15)); BRASS = mat("Messing", (0.86, 0.66, 0.25), 0.8, 0.3); ROPE = mat("Seil", (0.72, 0.6, 0.4))
ROOF = mat("RoofGreen", (0.32, 0.6, 0.3)); ROOF2 = mat("RoofGreenDark", (0.24, 0.45, 0.22)); MAHA = mat("Edelholz", (0.6, 0.2, 0.14))
GLOW = mat("LaternenLicht", (1.0, 0.75, 0.35), emit=(1.0, 0.65, 0.25)); CLOTH = mat("Tuch", (0.84, 0.78, 0.62))
out = []

def N(parts, name):
    out.append(join(parts, name))

# ================================================================ Kleidung + Werkzeug je Beruf
# Huete (Ursprung = Unterkante, Mitte des Kopfes)
N([cyl(0.34, 0.26, (0, 0, 0.13), WOOL, 8), cyl(0.36, 0.08, (0, 0, 0.04), mat("WolleDunkel", (0.6, 0.12, 0.1)), 8),
   ico(0.1, (0, 0, 0.32), mat("Bommel", (0.95, 0.92, 0.85)), 1)], "Hut_faeller")
N([cyl(0.34, 0.2, (0, 0, 0.1), BROWN, 8), box((0.46, 0.26, 0.04), (0, 0.36, 0.03), BROWN, 0.01)], "Hut_traeger")
N([cyl(0.34, 0.22, (0, 0, 0.11), GREEN, 8), box((0.46, 0.28, 0.04), (0, 0.38, 0.03), GREEN, 0.01),
   box((0.1, 0.02, 0.08), (0, 0.33, 0.14), BRASS)], "Hut_saeger")
N([cyl(0.62, 0.04, (0, 0, 0.03), STRAW, 10), cyl(0.3, 0.24, (0, 0, 0.15), STRAW, 8, r2=0.25), cyl(0.31, 0.06, (0, 0, 0.08), RED, 8)], "Hut_pflanzer")
N([cyl(0.34, 0.5, (0, -0.06, 0.22), BLACKC, 7, r2=0.04, rot=(-0.35, 0, 0)), cyl(0.36, 0.08, (0, 0, 0.04), mat("RussRand", (0.3, 0.28, 0.26)), 8)], "Hut_koehler")
N([cyl(0.5, 0.04, (0, 0, 0.03), KHAKI, 10), cyl(0.33, 0.2, (0, 0, 0.13), KHAKI, 8, r2=0.24), cyl(0.33, 0.05, (0, 0, 0.07), BROWN, 8),
   box((0.03, 0.04, 0.34), (0.3, -0.05, 0.3), mat("Feder", (0.25, 0.7, 0.6)), rot=(0, 0.5, 0))], "Hut_spaeher")

N([cyl(0.35, 0.16, (0, 0, 0.1), BLUE, 10, r2=0.4), cyl(0.41, 0.06, (0, 0, 0.2), BLUE, 10, r2=0.36), cyl(0.36, 0.05, (0, 0, 0.05), BLACKC, 10),
   box((0.44, 0.24, 0.03), (0, 0.38, 0.03), BLACKC, 0.01, rot=(-0.2, 0, 0)), box((0.14, 0.03, 0.1), (0, 0.38, 0.13), BRASS, 0.01)], "Hut_fahrer")

# Ruecken (Ursprung = Befestigung hinten, alles liegt bei y < 0)
N([box((0.07, 0.07, 1.2), (0.05, -0.06, 0.0), WD, 0.01, rot=(0, 0.45, 0)),
   prism([(0.42, 0.3), (0.62, 0.55), (0.62, 0.05)], 0.06, (0, -0.09, 0), STEEL, plane='XZ', sharp={1, 2}),
   box((0.1, 0.03, 0.85), (0, -0.02, 0.0), BROWN, rot=(0, -0.7, 0))], "Ruecken_faeller")
k = [box((0.06, 0.06, 1.0), (x, -0.1, 0.05), WD, 0.01) for x in (-0.25, 0.25)]
k += [box((0.56, 0.06, 0.06), (0, -0.1, z), WD, 0.01) for z in (-0.4, 0.1, 0.5)]
k += [box((0.56, 0.3, 0.05), (0, -0.24, -0.42), WM, 0.01), cyl(0.13, 0.62, (0, -0.24, -0.25), BARK, 8, rot=(0, math.pi / 2, 0)),
      cyl(0.12, 0.62, (0, -0.24, 0.0), BARK, 8, rot=(0, math.pi / 2, 0)), box((0.04, 0.05, 0.7), (-0.12, -0.03, 0.05), BROWN), box((0.04, 0.05, 0.7), (0.12, -0.03, 0.05), BROWN)]
N(k, "Ruecken_traeger")
s = [box((0.02, 0.06, 0.95), (0, -0.06, 0.05), STEEL, rot=(0, -0.3, 0)), box((0.05, 0.08, 0.22), (0.15, -0.06, 0.52), WM, 0.02, rot=(0, -0.3, 0))]
for i in range(8):
    s.append(box((0.03, 0.03, 0.03), (-0.04 + i * 0.022, -0.06, -0.38 + i * 0.1), STEEL, rot=(0, 0.6, 0)))
s.append(box((0.1, 0.03, 0.9), (0, -0.01, 0.0), BROWN, rot=(0, 0.7, 0)))
N(s, "Ruecken_saeger")
N([cyl(0.15, 0.3, (0.12, -0.17, -0.05), mat("Zink", (0.55, 0.62, 0.6), 0.6, 0.4), 8), cyl(0.03, 0.4, (0.32, -0.17, 0.05), mat("Zink2", (0.5, 0.56, 0.55), 0.6, 0.4), 6, rot=(0, 1.0, 0)),
   box((0.04, 0.04, 0.2), (0.12, -0.17, 0.17), IRON, rot=(0, 1.57, 0)),
   box((0.05, 0.05, 0.75), (-0.18, -0.08, 0.1), WM, 0.01, rot=(0, -0.25, 0)), box((0.18, 0.04, 0.2), (-0.1, -0.08, -0.3), IRON, 0.01, rot=(0, -0.25, 0)),
   box((0.1, 0.03, 0.8), (0, -0.01, 0.0), BROWN, rot=(0, -0.6, 0))], "Ruecken_pflanzer")
N([box((0.06, 0.06, 1.05), (0, -0.07, 0.1), WD, 0.01, rot=(0, 0.35, 0)), box((0.3, 0.05, 0.34), (-0.19, -0.08, -0.43), IRON, 0.02, rot=(0, 0.35, 0)),
   box((0.14, 0.06, 0.05), (0.2, -0.07, 0.6), WD, rot=(0, 0.35, 0)), box((0.1, 0.03, 0.85), (0, -0.01, 0.0), BROWN, rot=(0, -0.6, 0)),
   box((0.22, 0.14, 0.18), (0.18, -0.12, -0.15), mat("Kohlebeutel", (0.35, 0.3, 0.26)), 0.03)], "Ruecken_koehler")
lk = [cyl(0.05, 0.16, (sin_ * 0.27, -0.1, cos_ * 0.27), BLACKC, 6, rot=(0, math.pi / 2 - i * math.tau / 10, 0)) for i, (sin_, cos_) in enumerate([(math.cos(j * math.tau / 10), math.sin(j * math.tau / 10)) for j in range(10)])]
lk += [cyl(0.1, 0.08, (0, -0.1, 0), BRASS, 8, rot=(math.pi / 2, 0, 0)), box((0.5, 0.05, 0.06), (0, -0.1, 0), IRON), box((0.06, 0.05, 0.26), (0, -0.1, -0.13), IRON), box((0.1, 0.03, 0.8), (0, -0.01, 0.0), BROWN, rot=(0, 0.6, 0))]
N(lk, "Ruecken_fahrer")
N([cyl(0.06, 0.62, (0, -0.1, 0.05), BRASS, 8, rot=(0, 0.5, 0)), cyl(0.075, 0.08, (0.15, -0.1, 0.32), BRASS, 8, rot=(0, 0.5, 0)),
   cyl(0.07, 0.5, (-0.08, -0.22, -0.1), PAPER, 8, rot=(0, -1.2, 0)), cyl(0.075, 0.06, (-0.08, -0.22, -0.1), RED, 8, rot=(0, -1.2, 0)),
   box((0.1, 0.03, 0.85), (0, -0.01, 0.0), BROWN, rot=(0, -0.6, 0))], "Ruecken_spaeher")

# Expedition: Rucksack mit Schlafrolle (hin) und prall gefuelltes Fund-Buendel (zurueck)
N([box((0.52, 0.3, 0.6), (0, -0.18, 0.0), mat("Segeltuch", (0.42, 0.5, 0.3)), 0.06), box((0.44, 0.08, 0.3), (0, -0.36, -0.08), BROWN, 0.03),
   cyl(0.12, 0.62, (0, -0.18, 0.36), BLUE, 8, rot=(0, math.pi / 2, 0)), box((0.08, 0.03, 0.62), (-0.16, -0.02, 0.0), BROWN), box((0.08, 0.03, 0.62), (0.16, -0.02, 0.0), BROWN),
   box((0.05, 0.05, 0.6), (0.3, -0.18, 0.1), WM, rot=(0, 0.2, 0))], "Rucksack")
b = [ico(0.42, (0, -0.4, 0.05), CLOTH, 1, (1.15, 0.85, 1.0)), box((0.1, 0.03, 0.8), (-0.18, -0.02, 0.0), ROPE), box((0.1, 0.03, 0.8), (0.18, -0.02, 0.0), ROPE),
     box((0.12, 0.12, 0.85), (-0.2, -0.42, 0.42), MAHA, 0.02, rot=(0, 0.3, 0)), box((0.1, 0.1, 0.7), (0.05, -0.5, 0.46), MAHA, 0.02, rot=(0, -0.2, 0)),
     cyl(0.06, 0.42, (0.3, -0.36, 0.42), PAPER, 8, rot=(0, -0.4, 0)), ico(0.1, (0.25, -0.75, 0.15), mat("Samenbeutel", (0.6, 0.5, 0.3)), 1),
     box((0.12, 0.1, 0.12), (-0.3, -0.72, 0.0), mat("Kuriositaet", (0.95, 0.7, 0.2)), 0.02, rot=(0.4, 0.3, 0)), cyl(0.44, 0.06, (0, -0.4, 0.05), ROPE, 8, rot=(math.pi / 2, 0, 0))]
N(b, "Buendel")

# ================================================================ Berufs-Tafel (7 Plaketten, Vorderseite +Y)
t = [box((0.18, 0.18, 3.0), (x, 0, 1.5), WD, 0.02) for x in (-2.45, 2.45)]
t += [box((4.8, 0.1, 1.9), (0, 0, 1.75), WM, 0.02), box((5.0, 0.16, 0.12), (0, 0.02, 2.72), WD, 0.02), box((5.0, 0.16, 0.12), (0, 0.02, 0.78), WD, 0.02)]
for i in range(4):
    t.append(box((5.3, 0.36, 0.06), (0, -0.4 + i * 0.27, 3.1 - i * 0.07), ROOF if i % 2 else ROOF2, 0.01, rot=(-0.25, 0, 0)))
t.append(box((1.8, 0.06, 0.32), (0, 0.08, 2.48), WL, 0.02))  # Kopf-Schild "BERUFE"
for i in range(7):
    x = -2.04 + i * 0.68
    t.append(box((0.58, 0.06, 0.92), (x, 0.08, 1.62), WL if i < 6 else mat("PlaketteFrei", (0.7, 0.62, 0.5)), 0.02))
    t.append(box((0.5, 0.04, 0.18), (x, 0.12, 1.0), PAPER, 0.01))  # Namensstreifen
    t.append(cyl(0.035, 0.03, (x, 0.12, 2.0), IRON, 6, rot=(math.pi / 2, 0, 0)))
N(t, "Tafel")

# ================================================================ Baumschule: Hochbeet mit 6 Pflanzloechern, Regentonne, Schild
bs = [box((3.4, 0.12, 0.42), (0, y, 0.21), WM, 0.02) for y in (-0.72, 0.72)]
bs += [box((0.12, 1.56, 0.42), (x, 0, 0.21), WM, 0.02) for x in (-1.7, 1.7)]
bs += [box((3.28, 1.32, 0.3), (0, 0, 0.2), SOIL, 0.02)]
for x in (-1.1, 0, 1.1):
    for y in (-0.36, 0.36):
        bs.append(cyl(0.2, 0.04, (x, y, 0.36), mat("ErdeFrisch", (0.22, 0.14, 0.08)), 8))
bs += [cyl(0.32, 0.8, (2.2, 0.3, 0.4), WD, 8), cyl(0.33, 0.06, (2.2, 0.3, 0.2), IRON, 8), cyl(0.33, 0.06, (2.2, 0.3, 0.62), IRON, 8),
       cyl(0.29, 0.02, (2.2, 0.3, 0.79), mat("Water", (0.3, 0.5, 0.6)), 8),
       box((0.1, 0.1, 1.3), (-2.15, -0.3, 0.65), WD, 0.01), box((0.8, 0.06, 0.4), (-2.15, -0.25, 1.15), WL, 0.02)]
N(bs, "Baumschule")
N([cyl(0.035, 0.5, (0, 0, 0.25), BARK, 6), ico(0.2, (0, 0, 0.55), LEAF, 0, (1, 1, 0.8)), ico(0.15, (0.12, 0.05, 0.42), LEAF, 0), ico(0.13, (-0.1, -0.06, 0.66), LEAF, 0)], "Setzling")
N([cyl(0.04, 0.5, (0, 0, 0.25), MAHA, 6), ico(0.2, (0, 0, 0.56), EDEL, 0, (1, 1, 0.8)), ico(0.15, (0.12, 0.05, 0.42), EDEL, 0), ico(0.14, (-0.1, -0.06, 0.68), mat("EdelBlatt2", (0.9, 0.45, 0.3)), 0)], "EdelSetzling")

# ================================================================ Kohlenmeiler: Erdkuppel mit Holz-Enden, Abzug, Korb, Holzstoss
m = [cyl(1.4, 1.0, (0, 0, 0.5), EARTH, 9, r2=0.75), cyl(0.75, 0.45, (0, 0, 1.2), EARTH, 9, r2=0.2), cyl(0.2, 0.08, (0, 0, 1.44), COAL, 7)]
for i in range(14):
    a = i * math.tau / 14
    m.append(cyl(0.1, 0.18, (math.cos(a) * 1.38, math.sin(a) * 1.38, 0.2 + (i % 2) * 0.16), RING, 6, rot=(math.pi / 2, 0, a + math.pi / 2)))
m += [cyl(0.08, 0.06, (math.cos(a) * 1.1, math.sin(a) * 1.1, 0.7), COAL, 6) for a in (0.4, 2.0, 3.6, 5.2)]
N(m, "Meiler")
kk = [cyl(0.36, 0.42, (0, 0, 0.21), WM, 8, r2=0.42), cyl(0.38, 0.06, (0, 0, 0.42), WD, 8)]
for i in range(7):
    kk.append(box((0.14, 0.12, 0.1), (random.uniform(-0.2, 0.2), random.uniform(-0.2, 0.2), 0.44 + random.uniform(0, 0.08)), COAL, 0.01, rot=(random.random(), random.random(), random.random())))
N(kk, "KohleKorb")
hs = []
for r, z in ((0, 0.14), (1, 0.4)):
    for i in range(4 - r):
        hs.append(cyl(0.13, 1.2, (-0.42 + r * 0.14 + i * 0.28, 0, z), BARK, 7, rot=(math.pi / 2, 0, 0)))
N(hs, "Holzstoss")
N([ico(0.35, (0, 0, 0), mat("Rauch", (0.75, 0.74, 0.72)), 0)], "Rauch")

# ================================================================ Ausguck (Hochsitz, Leiter vorne +Y), Plattform-Boden auf 3.0 m
A_H = 3.0
au = [box((0.16, 0.16, 4.6), (x, y, 2.3), WD, 0.02) for x in (-0.8, 0.8) for y in (-0.8, 0.8)]
au += [box((1.9, 1.9, 0.1), (0, 0, A_H - 0.05), WM, 0.02)]
for y in (-0.88, 0.88):
    au.append(box((1.9, 0.07, 0.07), (0, y, A_H + 0.75), WL, 0.01))
for x in (-0.88, 0.88):
    au.append(box((0.07, 1.9, 0.07), (x, 0, A_H + 0.75), WL, 0.01))
for i in range(4):
    au.append(box((2.3, 0.5, 0.06), (0, -0.85 + i * 0.47, 4.75 - abs(i - 1.5) * 0.14), ROOF if i % 2 else ROOF2, 0.01))
for d in (-1, 1):
    au.append(box((0.07, 0.07, 2.6), (0, 0.8 * d, 1.3), WL, 0.01, rot=(0, 0.55, 0)))
for x in (-0.3, 0.3):
    au.append(box((0.07, 0.07, 3.3), (x, 1.25, 1.55), WL, 0.01, rot=(0.15, 0, 0)))
for i in range(9):
    au.append(box((0.62, 0.06, 0.05), (0, 1.25 - (0.25 + i * 0.35 - 1.55) * 0.151, 0.25 + i * 0.35), WM, 0.01))
au.append(box((0.8, 0.05, 0.5), (0, 0.92, A_H + 0.4), WL, 0.02))
N(au, "Ausguck")

# ================================================================ Expeditions-Tor (Vorderseite = Camp, +Y), Steg fuehrt nach hinten (-Y) in den Dschungel
tr = []
for x in (-1.7, 1.7):
    tr += [box((0.34, 0.34, 3.8), (x, 0, 1.9), WD, 0.03), box((0.48, 0.48, 0.3), (x, 0, 0.15), WM, 0.03), prism([(-0.2, 3.8), (0.2, 3.8), (0, 4.15)], 0.36, (x, 0, 0), WM)]
    for z in (1.0, 2.0, 3.0):
        tr.append(box((0.38, 0.38, 0.06), (x, 0, z), ROPE))
tr += [box((4.4, 0.3, 0.32), (0, 0, 3.55), WM, 0.03), box((4.0, 0.22, 0.22), (0, 0, 3.2), WD, 0.02)]
tr += [box((0.04, 0.04, 0.4), (x, 0.0, 2.95), ROPE) for x in (-0.8, 0.8)]
tr.append(box((2.2, 0.08, 0.5), (0, 0.06, 2.55), WL, 0.02))  # Schild "ERKUNDUNG"
for x in (-1.7, 1.7):
    tr += [box((0.05, 0.05, 0.35), (x, 0.3, 2.9), IRON), box((0.2, 0.2, 0.05), (x, 0.3, 2.7), IRON), box((0.15, 0.15, 0.24), (x, 0.3, 2.56), GLOW), box((0.2, 0.2, 0.05), (x, 0.3, 2.42), IRON)]
N(tr, "Tor")
sg = [box((0.14, 11.0, 0.06), (x, -3.5, 0.03), WD, 0.01) for x in (-0.8, 0.8)]
for i in range(26):
    sg.append(box((2.0, 0.36, 0.05), (random.uniform(-0.03, 0.03), 1.8 - i * 0.42, 0.085), WL if i % 3 else WM, 0.01, rot=(0, 0, random.uniform(-0.03, 0.03))))
for y in (1.0, -3.0, -7.0):
    for x in (-1.05, 1.05):
        sg.append(box((0.12, 0.12, 0.9), (x, y, 0.45), WD, 0.01))
N(sg, "Steg")

# ================================================================ Logbuch: Pinnwand mit Karte + Notizen, davor ein Pult mit dem Buch
lb = [box((0.14, 0.14, 2.3), (x, 0, 1.15), WD, 0.02) for x in (-0.95, 0.95)]
lb += [box((1.8, 0.08, 1.1), (0, 0, 1.55), mat("Kork", (0.68, 0.5, 0.32)), 0.02), box((2.0, 0.3, 0.08), (0, -0.05, 2.33), WD, 0.02),
       box((0.8, 0.03, 0.6), (-0.4, 0.06, 1.6), PAPER, 0.01), box((0.3, 0.03, 0.08), (-0.55, 0.08, 1.7), RED), box((0.04, 0.03, 0.4), (-0.3, 0.08, 1.55), GREEN, rot=(0, 0.6, 0))]
for i in range(3):
    lb.append(box((0.28, 0.03, 0.22), (0.35 + (i % 2) * 0.32, 0.06, 1.85 - i * 0.3), PAPER, 0.005, rot=(0, random.uniform(-0.15, 0.15), 0)))
lb += [box((0.12, 0.12, 0.95), (0, 0.75, 0.47), WD, 0.02), box((0.5, 0.35, 0.05), (0, 0.75, 1.0), WM, 0.02, rot=(0.35, 0, 0)),
       box((0.22, 0.28, 0.04), (-0.11, 0.75, 1.04), PAPER, rot=(0.35, -0.08, 0)), box((0.22, 0.28, 0.04), (0.11, 0.75, 1.04), PAPER, rot=(0.35, 0.08, 0)),
       box((0.48, 0.3, 0.02), (0, 0.75, 1.02), mat("Einband", (0.45, 0.16, 0.1)), rot=(0.35, 0, 0))]
N(lb, "Logbuch")

# ================================================================ Fund-Ecke: schmales Seitenregal am Rohstoff-Regal (4 Faecher uebereinander)
fe = [box((0.12, 0.12, 2.5), (x, y, 1.25), WD, 0.02) for x in (-0.38, 0.38) for y in (-0.35, 0.35)]
for i, z in enumerate((0.15, 0.72, 1.29, 1.86)):
    fe.append(box((0.88, 0.8, 0.06), (0, 0, z), WL if i % 2 else WM, 0.02))
fe.append(box((0.88, 0.06, 2.2), (0, -0.4, 1.15), WM, 0.01))
fe.append(box((1.0, 0.9, 0.06), (0, 0, 2.52), ROOF2, 0.01))
N(fe, "FundEcke")

# ================================================================ Ladeplatz im Wald (Runde 204, fahrer.gd): Holzbett mit Rungen, Schild, Bank aus einem halben Stamm
lp = [cyl(0.17, 2.7, (x, 0, 0.12), BARK, 8, rot=(math.pi / 2, 0, 0)) for x in (-1.3, 0, 1.3)]
for x in (-1.3, 1.3):
    for y in (-1.38, 1.38):
        lp += [cyl(0.1, 2.1, (x, y, 1.05), WD, 7), cyl(0.11, 0.06, (x, y, 2.12), RING, 7), cyl(0.125, 0.12, (x, y, 1.78), RED, 7)]
lp += [box((0.14, 0.14, 2.5), (x, 2.5, 1.25), WD, 0.02) for x in (-0.95, 0.95)]
lp += [box((2.3, 0.1, 0.72), (0, 2.52, 2.05), WL, 0.03), box((2.5, 0.34, 0.08), (0, 2.5, 2.5), ROOF, 0.02, rot=(0.12, 0, 0))]
lp += [box((1.7, 0.5, 0.16), (3.2, 0.2, 0.46), RING, 0.05), cyl(0.2, 0.4, (2.6, 0.2, 0.2), BARK, 8), cyl(0.2, 0.4, (3.8, 0.2, 0.2), BARK, 8)]
lp += [cyl(0.3, 0.42, (-2.9, 0.5, 0.21), BARK, 10), cyl(0.27, 0.03, (-2.9, 0.5, 0.43), RING, 10), box((0.06, 0.06, 0.8), (-2.75, 0.5, 0.75), WD, 0.01, rot=(0, 0.35, 0)), box((0.3, 0.05, 0.2), (-2.82, 0.5, 0.5), STEEL, 0.01, rot=(0, 0.35, 0))]
N(lp, "Ladeplatz")

export(os.path.join(D, "..", "models", "berufe.glb"))
print("OK berufe", [o.name for o in out])
