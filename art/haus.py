# Update 121 Holzfäller-Haus und eigener Forst (C-Liste): jeder Spieler hat am Camp-Rand ein Grundstück.
# Die Häuser selbst (vier Formen, vier Farben) stehen in art/wohnhaus.py. Möbel: MoebelBett, MoebelOfen
# (+ OfenGlut leuchtet), MoebelAxtwand, MoebelTrophaeen, MoebelUmriss (Kreide-Rahmen für einen freien Platz).
# Hof: HausStapel (Holz-Gestell, Stämme legt der Code rein).
# Forst: ForstBeet / ForstBeetNass, Bäume in Stufen ForstSetzling, ForstJung, ForstBaum, ForstAlt, ForstPracht, ForstStumpf,
# ForstZaun (ganzes Gatter mit Tor), ForstFass (Wasserfass), ForstKanne (Gießkanne), ForstPflock (Pflanz-Schildchen).
# Ursprung jedes Teils = Mitte am Boden, Vorderseite = Blender +Y (Godot -Z).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from wohn_kit import *
reset()
M = os.path.join(os.path.dirname(__file__), "..", "models")
WL = mat("WoodLight", (0.74, 0.52, 0.31)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); WM = mat("WoodMid", (0.6, 0.4, 0.23))
LOG = mat("LogEnd", (0.85, 0.68, 0.42)); BARK = mat("Rinde", (0.4, 0.26, 0.14)); BARK2 = mat("RindeDunkel", (0.3, 0.19, 0.1))
ROOF = mat("RoofGreen", (0.32, 0.6, 0.3)); ROOF2 = mat("RoofGreenDark", (0.24, 0.45, 0.22)); SHING = mat("Schindel", (0.55, 0.33, 0.2))
CANV = mat("Zeltplane", (0.78, 0.66, 0.42)); CANV2 = mat("ZeltplaneDunkel", (0.6, 0.48, 0.3)); ROPE = mat("Rope", (0.8, 0.68, 0.45))
IRON = mat("IronDark", (0.3, 0.3, 0.33), 0.6, 0.5); STONE = mat("Stein", (0.55, 0.55, 0.52)); RED = mat("DeckeRot", (0.72, 0.22, 0.18))
WOOL = mat("Wolle", (0.9, 0.86, 0.74)); GLASS = mat("Fenster", (0.55, 0.75, 0.85), 0.2, 0.2); CHALK = mat("Kreide", (0.95, 0.95, 0.9))
GOLD = mat("Gold", (1.0, 0.78, 0.25), 0.8, 0.3); SILVER = mat("Silber", (0.78, 0.8, 0.84), 0.8, 0.3)
GLUT = mat("Glut", (1.0, 0.38, 0.06), emit=(0.42, 0.11, 0.01))
SOIL = mat("Erde", (0.55, 0.37, 0.23)); SOILW = mat("ErdeNass", (0.33, 0.21, 0.13)); LEAF = mat("Leaf", (0.3, 0.6, 0.25))
LEAF2 = mat("LeafDark", (0.2, 0.45, 0.18)); LEAFG = mat("LeafGold", (0.75, 0.72, 0.22)); WATER = mat("Wasser", (0.3, 0.55, 0.75), 0.1, 0.2)
out = []

# ---------------------------------------------------------------- Möbel (Mitte am Boden, Rückseite an der Wand = -Y)
be = [box((0.9, 1.9, 0.12), (0, 0, 0.3), WM, 0.02)]
for x in (-0.4, 0.4):
    for y in (-0.88, 0.88):
        be.append(box((0.1, 0.1, 0.36), (x, y, 0.18), WD))
be.append(box((0.96, 0.1, 0.8), (0, -0.95, 0.4), WD, 0.02))   # Kopfteil
be.append(box((0.8, 1.75, 0.14), (0, 0.04, 0.43), WOOL, 0.03))
be.append(box((0.84, 1.1, 0.1), (0, 0.35, 0.52), RED, 0.03))   # Decke
be.append(box((0.55, 0.35, 0.12), (0, -0.65, 0.55), WOOL, 0.04))  # Kissen
out.append(join(be, "MoebelBett"))

of = [box((0.75, 0.65, 0.12), (0, 0, 0.06), STONE, 0.02), box((0.6, 0.55, 0.7), (0, 0, 0.47), IRON, 0.03),
      box((0.66, 0.6, 0.06), (0, 0, 0.85), IRON, 0.01), box((0.36, 0.04, 0.28), (0, 0.28, 0.4), WD),
      cyl(0.08, 1.35, (0, -0.12, 1.55), IRON, 8), box((0.05, 0.05, 0.12), (0.12, 0.3, 0.46), SILVER)]
for x in (-0.25, 0.25):
    for y in (-0.2, 0.2):
        of.append(box((0.08, 0.08, 0.14), (x, y, 0.15), IRON))
out.append(join(of, "MoebelOfen"))
out.append(join([box((0.3, 0.02, 0.18), (0, 0.3, 0.4), GLUT)], "OfenGlut"))

aw = [box((1.6, 0.06, 0.95), (0, 0, 1.5), WD, 0.02)]
for i in range(3):
    aw.append(box((1.5, 0.02, 0.04), (0, 0.04, 1.2 + i * 0.3), WM))
for i in range(4):
    aw.append(box((0.04, 0.12, 0.04), (-0.6 + i * 0.4, 0.08, 1.85), IRON))
out.append(join(aw, "MoebelAxtwand"))

tr = [box((1.4, 0.06, 0.7), (0, 0, 1.6), WM, 0.02), box((1.5, 0.25, 0.06), (0, 0.12, 1.22), WD, 0.01)]
for i in range(3):  # Plaketten oben
    tr.append(box((0.3, 0.04, 0.36), (-0.45 + i * 0.45, 0.05, 1.65), WD, 0.02))
    tr.append(cyl(0.09, 0.04, (-0.45 + i * 0.45, 0.08, 1.68), GOLD if i == 1 else SILVER, 8, rot=(math.pi / 2, 0, 0)))
out.append(join(tr, "MoebelTrophaeen"))
out.append(join([cyl(0.12, 0.2, (0, 0, 0.1), GOLD, 8), box((0.2, 0.2, 0.06), (0, 0, 0.03), WD)], "TrophaePokal"))

um = []
for (sx, sy, x, y) in ((1.0, 0.04, 0, -0.5), (1.0, 0.04, 0, 0.5), (0.04, 1.0, -0.5, 0), (0.04, 1.0, 0.5, 0)):
    for k in range(3):
        um.append(box((sx * 0.25 if sx > 0.5 else sx, sy * 0.25 if sy > 0.5 else sy, 0.01),
                      (x + (-0.33 + k * 0.33 if sx > 0.5 else 0), y + (-0.33 + k * 0.33 if sy > 0.5 else 0), 0.005), CHALK))
out.append(join(um, "MoebelUmriss"))

# ---------------------------------------------------------------- Hof: Holz-Gestell, Namensschild
st = [cyl(0.07, 1.96, (0, y, 0.12), WD, 7, rot=(0, math.pi / 2, 0)) for y in (-0.42, -0.14, 0.14, 0.42)]
for x in (-0.9, 0.9):
    for y in (-0.5, 0.5):
        st += [rohr([(x, y * 0.94, -0.05), (x, y, 0.6), (x * 1.03, y * 1.02, 1.25)], [0.1, 0.075, 0.085], BARK, 6), dreh([(0.1, 0), (0.05, 0.07), (0.01, 0.09)], 6, LOG, (x * 1.03, y * 1.02, 1.25))]
    st.append(rohr([(x, -0.55, 1.12), (x, 0, 1.08), (x, 0.55, 1.12)], 0.05, WM, 6))
out.append(join(st, "HausStapel"))

# ---------------------------------------------------------------- Forst
def beet(name, m):  # Rahmen aus Rundhölzern mit gekreuzten Enden, vier Furchen
    p = [box((1.62, 1.62, 0.1), (0, 0, 0.05), m)]
    for s in (-1, 1):
        p += [rohr([(-0.92, s * 0.82, 0.09), (0, s * 0.84, 0.1), (0.92, s * 0.82, 0.09)], [0.085, 0.075, 0.085], BARK, 6), rohr([(s * 0.82, -0.92, 0.11), (s * 0.84, 0, 0.1), (s * 0.82, 0.92, 0.11)], [0.08, 0.075, 0.08], WM, 6)]
        p += [cyl(0.06, 1.86, (0, s * 0.82, 0.09), LOG, 6, rot=(0, math.pi / 2, 0)), cyl(0.055, 1.86, (s * 0.82, 0, 0.11), LOG, 6, rot=(math.pi / 2, 0, 0))]
    for i in range(4):
        x = -0.54 + i * 0.36
        p.append(rohr([(x, -0.72, 0.08), (x + 0.03, 0, 0.1), (x, 0.72, 0.08)], [0.08, 0.11, 0.08], m, 5))
    return join(p, name)
out.append(beet("ForstBeet", SOIL))
out.append(beet("ForstBeetNass", SOILW))

def krone(cx, cy, cz, r, m, n=1):
    global RK
    RK = random.Random(int(cx * 97 + cz * 13 + r * 31))
    return [busch((cx, cy, cz), r, (LEAF2, m, m), (1, 1, 0.8), 2, 0.05, RK), laubblaetter((cx, cy, cz), r * 0.94, m, 7, r * 0.4, (0.92, 0.92, 0.75), RK)]

se = [cyl(0.03, 0.45, (0, 0, 0.22), BARK, 6), ico(0.12, (0.06, 0, 0.42), LEAF, 1), ico(0.1, (-0.06, 0.03, 0.36), LEAF2, 1),
      box((0.03, 0.03, 0.5), (0.18, 0.1, 0.25), WL)]  # Stützstab
out.append(join(se, "ForstSetzling"))
ju = [cyl(0.08, 1.6, (0, 0, 0.8), BARK, 7, r2=0.05)] + krone(0, 0, 1.75, 0.55, LEAF) + krone(0.2, 0.1, 1.4, 0.35, LEAF2)
out.append(join(ju, "ForstJung"))
ba = [cyl(0.2, 3.0, (0, 0, 1.5), BARK, 8, r2=0.12)] + krone(0, 0, 3.4, 1.0, LEAF) + krone(0.5, 0.2, 2.8, 0.6, LEAF2) + krone(-0.45, -0.2, 2.9, 0.55, LEAF2)
for a in range(5):
    ang = a * 2 * math.pi / 5 + 0.3
    ba.append(box((0.35, 0.12, 0.1), (math.cos(ang) * 0.22, math.sin(ang) * 0.22, 0.05), BARK2, rot=(0, 0, ang)))
out.append(join(ba, "ForstBaum"))
def alt(name, lm, lm2, h, r):
    a = [cyl(r, h, (0, 0, h / 2), BARK2, 9, r2=r * 0.6)]
    for k in range(6):
        ang = k * 2 * math.pi / 6 + 0.3
        a.append(box((0.6, 0.18, 0.22), (math.cos(ang) * r, math.sin(ang) * r, 0.1), BARK2, 0.02, rot=(0, -0.3, ang)))
    for k in range(3):  # Äste
        ang = k * 2.1
        a.append(cyl(0.07, 0.9, (math.cos(ang) * 0.35, math.sin(ang) * 0.35, h * 0.75), BARK, 6, rot=(0.9 * math.sin(ang), -0.9 * math.cos(ang), 0)))
    a += krone(0, 0, h + 0.5, 1.1, lm) + krone(0.6, 0.2, h - 0.1, 0.65, lm2) + krone(-0.55, -0.25, h, 0.6, lm2) + krone(0.1, -0.6, h + 0.1, 0.6, lm)
    return join(a, name)
out.append(alt("ForstAlt", LEAF, LEAF2, 4.4, 0.32))
out.append(alt("ForstPracht", LEAF, LEAFG, 5.0, 0.4))
sm = [cyl(0.3, 0.4, (0, 0, 0.2), BARK2, 9), cyl(0.26, 0.02, (0, 0, 0.405), LOG, 9)]
out.append(join(sm, "ForstStumpf"))

# Zaun um die Beete: x -2.7..2.7, y -4.0..4.0 (Tor vorne in der Mitte, 1.4 breit)
X, Y = 2.7, 4.0
za = []
def zaun(a, c):  # Rundholz-Pfosten mit krummen Latten
    dx, dy = c[0] - a[0], c[1] - a[1]
    l = math.hypot(dx, dy); n = max(1, round(l / 1.3)); ang = math.atan2(dy, dx); rz = random.Random(int(a[0] * 7 + c[1] * 3))
    for i in range(n + 1):
        t = i / n
        za.append(rohr([(a[0] + dx * t, a[1] + dy * t, -0.05), (a[0] + dx * t, a[1] + dy * t, 0.98)], [0.1, 0.08], BARK, 6))
        if i < n:
            for k in range(1, 4): za.append(latte(a[0] + dx * (t + k / 4 / n), a[1] + dy * (t + k / 4 / n), rz.uniform(0.74, 0.92), WL if k % 2 else WM, ang, 0.17, 0.045, 0, rz.uniform(-0.08, 0.08)))
    for zz in (0.3, 0.62):
        za.append(rohr([(a[0], a[1], zz), ((a[0] + c[0]) / 2, (a[1] + c[1]) / 2, zz + 0.04), (c[0], c[1], zz)], 0.04, WD, 5))
zaun((-X, -Y), (X, -Y)); zaun((-X, -Y), (-X, Y)); zaun((X, -Y), (X, Y))
zaun((-X, Y), (-0.7, Y)); zaun((0.7, Y), (X, Y))
za += [rohr([(x, Y, 0), (x * 1.06, Y, 0.9), (x, Y, 1.65)], [0.13, 0.1, 0.11], BARK2, 7) for x in (-0.7, 0.7)]
za.append(rohr([(-0.95, Y, 1.6), (0, Y, 1.74), (0.95, Y, 1.6)], [0.08, 0.1, 0.08], WM, 6))
out.append(join(za, "ForstZaun"))

fa = [cyl(0.42, 0.9, (0, 0, 0.45), WM, 10)]
for zz in (0.15, 0.75):
    fa.append(cyl(0.44, 0.07, (0, 0, zz), IRON, 10))
fa.append(cyl(0.38, 0.02, (0, 0, 0.86), WATER, 10))
out.append(join(fa, "ForstFass"))
ka = [cyl(0.12, 0.26, (0, 0, 0.13), SILVER, 8), cyl(0.025, 0.36, (0.2, 0, 0.24), SILVER, 6, rot=(0, 0.9, 0)),
      box((0.03, 0.03, 0.16), (-0.08, 0, 0.32), SILVER), box((0.14, 0.03, 0.03), (-0.02, 0, 0.4), SILVER),
      cyl(0.05, 0.03, (0.35, 0, 0.36), SILVER, 8, rot=(0, 0.9, 0))]
out.append(join(ka, "ForstKanne"))
pf = [box((0.05, 0.05, 0.5), (0, 0, 0.25), WD, taper=(0.5, 0.5)), box((0.32, 0.03, 0.18), (0, 0.03, 0.42), WL, 0.01)]
out.append(join(pf, "ForstPflock"))

export(os.path.join(M, "haus.glb"), out)
print("OK haus")
