# Update 121 Holzfäller-Haus und eigener Forst (C-Liste): jeder Spieler hat am Camp-Rand ein Grundstück.
# Haus in Stufen: HausBauplatz (Pflöcke+Schnur) -> HausZelt -> HausHuette -> HausBlock. Möbel: MoebelBett, MoebelOfen
# (+ OfenGlut leuchtet), MoebelAxtwand, MoebelTrophaeen, MoebelUmriss (Kreide-Rahmen für einen freien Platz).
# Hof: HausStapel (Holz-Gestell, Stämme legt der Code rein), HausSchild (Namensbrett).
# Forst: ForstBeet / ForstBeetNass, Bäume in Stufen ForstSetzling, ForstJung, ForstBaum, ForstAlt, ForstPracht, ForstStumpf,
# ForstZaun (ganzes Gatter mit Tor), ForstFass (Wasserfass), ForstKanne (Gießkanne), ForstPflock (Pflanz-Schildchen).
# Ursprung jedes Teils = Mitte am Boden, Vorderseite = Blender +Y (Godot -Z).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
M = os.path.join(os.path.dirname(__file__), "..", "models")
WL = mat("WoodLight", (0.74, 0.52, 0.31)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); WM = mat("WoodMid", (0.6, 0.4, 0.23))
LOG = mat("LogEnd", (0.85, 0.68, 0.42)); BARK = mat("Rinde", (0.4, 0.26, 0.14)); BARK2 = mat("RindeDunkel", (0.3, 0.19, 0.1))
ROOF = mat("RoofGreen", (0.32, 0.6, 0.3)); ROOF2 = mat("RoofGreenDark", (0.24, 0.45, 0.22)); SHING = mat("Schindel", (0.55, 0.33, 0.2))
CANV = mat("Zeltplane", (0.78, 0.66, 0.42)); CANV2 = mat("ZeltplaneDunkel", (0.6, 0.48, 0.3)); ROPE = mat("Rope", (0.8, 0.68, 0.45))
IRON = mat("IronDark", (0.3, 0.3, 0.33), 0.6, 0.5); STONE = mat("Stein", (0.55, 0.55, 0.52)); RED = mat("DeckeRot", (0.72, 0.22, 0.18))
WOOL = mat("Wolle", (0.9, 0.86, 0.74)); GLASS = mat("Fenster", (0.55, 0.75, 0.85), 0.2, 0.2); CHALK = mat("Kreide", (0.95, 0.95, 0.9))
GOLD = mat("Gold", (1.0, 0.78, 0.25), 0.8, 0.3); SILVER = mat("Silber", (0.78, 0.8, 0.84), 0.8, 0.3)
GLUT = mat("Glut", (1.0, 0.45, 0.1), emit=(1.0, 0.4, 0.05))
SOIL = mat("Erde", (0.36, 0.24, 0.14)); SOILW = mat("ErdeNass", (0.22, 0.14, 0.08)); LEAF = mat("Leaf", (0.3, 0.6, 0.25))
LEAF2 = mat("LeafDark", (0.2, 0.45, 0.18)); LEAFG = mat("LeafGold", (0.75, 0.72, 0.22)); WATER = mat("Wasser", (0.3, 0.55, 0.75), 0.1, 0.2)
out = []

# ---------------------------------------------------------------- Bauplatz: Pflöcke + Schnur, Holzbock
b = []
for x, y in ((-2.2, -2.2), (2.2, -2.2), (2.2, 2.2), (-2.2, 2.2)):
    b.append(box((0.1, 0.1, 0.5), (x, y, 0.25), WD, taper=(0.4, 0.4)))
for (a, c) in (((-2.2, -2.2), (2.2, -2.2)), ((2.2, -2.2), (2.2, 2.2)), ((2.2, 2.2), (-2.2, 2.2)), ((-2.2, 2.2), (-2.2, -2.2))):
    dx, dy = c[0] - a[0], c[1] - a[1]
    b.append(box((math.hypot(dx, dy), 0.025, 0.025), ((a[0] + c[0]) / 2, (a[1] + c[1]) / 2, 0.38), ROPE, rot=(0, 0, math.atan2(dy, dx))))
b += [box((0.9, 0.16, 0.14), (0.6, 0.6, 0.45), WM, 0.01)]
for x in (0.25, 0.95):
    b.append(box((0.08, 0.5, 0.08), (x, 0.6, 0.22), WD, rot=(0.5, 0, 0)))
    b.append(box((0.08, 0.5, 0.08), (x, 0.6, 0.22), WD, rot=(-0.5, 0, 0)))
# Grafik: niedriger Lattenzaun ums Grundstück (vorne Tor-Lücke), Baugrund-Schild, Bretterstapel, Erdhaufen
F = 2.5
for s in (-1, 1):
    for k in range(7):
        t = -F + k * (2 * F / 6)
        b.append(box((0.12, 0.12, 0.8), (s * F, t, 0.4), WD, taper=(0.7, 0.7)))   # Seiten
        if s > 0: b.append(box((0.12, 0.12, 0.8), (t, -F, 0.4), WD, taper=(0.7, 0.7)))     # hinten, nur einmal
        if abs(t) > 0.8:
            b.append(box((0.12, 0.12, 0.8), (t, F, 0.4), WD, taper=(0.7, 0.7)))  # vorne, Mitte frei
    for z in (0.32, 0.62):
        b.append(box((0.06, 2 * F, 0.1), (s * F, 0, z), WM))
        if s > 0: b.append(box((2 * F, 0.06, 0.1), (0, -F, z), WM))
        b.append(box((F - 0.8, 0.06, 0.1), (s * (F + 0.8) / 2, F, z), WM))
b += [box((0.12, 0.12, 1.7), (1.7, F + 0.15, 0.85), WD),                 # Schild-Pfosten
      box((1.2, 0.08, 0.7), (1.7, F + 0.22, 1.45), mat("SchildWeiss", (0.92, 0.9, 0.84)), 0.01),
      box((1.2, 0.09, 0.14), (1.7, F + 0.22, 1.66), RED), box((1.2, 0.09, 0.14), (1.7, F + 0.22, 1.24), RED),
      box((0.5, 0.09, 0.08), (1.7, F + 0.23, 1.45), WD)]
for k in range(4):  # Bretterstapel hinten links
    b.append(box((1.6, 0.22, 0.08), (-1.3, -1.6 + (k % 2) * 0.05, 0.05 + k * 0.09), WL if k % 2 else WM))
for x, y, r in ((1.4, -1.3, 0.45), (1.9, -0.7, 0.3)):  # Erdhaufen
    b.append(cyl(r, r * 0.7, (x, y, r * 0.35), SOIL, 6, r2=r * 0.35))
# Update 145: aufgeräumter Baugrund statt nackter Wiese: Sandboden, Fundament-Ecken, Stämme, Werkzeugfass, Wimpel
SAND = mat("ErdePlatz", (0.85, 0.66, 0.44)); FUND = mat("Feldstein", (0.6, 0.59, 0.55)); STIRN = mat("Stirnholz", (0.86, 0.68, 0.43))
b.append(prism([(math.cos(i / 22 * math.tau) * 2.2 * (abs(math.cos(i / 22 * math.tau)) ** 6 + abs(math.sin(i / 22 * math.tau)) ** 6) ** (-1 / 6) * (0.96 + 0.04 * math.sin(i * 2.3)),
                 math.sin(i / 22 * math.tau) * 2.2 * (abs(math.cos(i / 22 * math.tau)) ** 6 + abs(math.sin(i / 22 * math.tau)) ** 6) ** (-1 / 6) * (0.96 + 0.04 * math.cos(i * 1.7))) for i in range(22)], 0.03, (0, 0, 0.015), SAND, plane="XY"))
for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):      # Fundament-Ecken aus Feldstein, zeigen schon die Größe der Hütte
    for i in range(4):
        dx, dy = (i * 0.24, 0) if i < 3 else (0, 0.26)
        b.append(ico(0.15 + 0.02 * (i % 2), (sx * (1.75 - dx) - 0.0, sy * (1.05 - dy) + 0.75 * 0, 0.1), FUND, 1, (1.1, 0.9, 0.8)))
for i, (y, z) in enumerate(((0.05, 0.14), (0.32, 0.14), (-0.22, 0.14), (0.18, 0.37), (-0.09, 0.37))):   # Stammstapel links
    b.append(cyl(0.13, 1.5, (-0.85, y, z), WD, 7, (0, math.pi / 2, 0))); b.append(cyl(0.105, 1.52, (-0.85, y, z), STIRN, 7, (0, math.pi / 2, 0)))
b += [cyl(0.2, 0.5, (1.9, 1.75, 0.25), WM, 9), cyl(0.21, 0.05, (1.9, 1.75, 0.14), WD, 9), cyl(0.21, 0.05, (1.9, 1.75, 0.4), WD, 9), cyl(0.17, 0.02, (1.9, 1.75, 0.5), WD, 9)]
b += [cyl(0.025, 1.1, (1.85, 1.72, 0.8), WL, 5, (0.12, -0.1, 0)), cyl(0.025, 1.0, (1.97, 1.78, 0.75), WL, 5, (-0.1, 0.14, 0)), box((0.2, 0.03, 0.26), (1.91, 1.79, 1.33), FUND, 0.01, rot=(0.12, -0.1, 0))]
for k in range(9):                                       # Wimpelkette am hinteren Zaun
    b.append(box((0.32, 0.02, 0.3), (-2.0 + k * 0.5, -F + 0.075, 0.6 - 0.1 * math.sin(k / 8 * math.pi)), (RED, WL, mat("WimpelBlau", (0.3, 0.52, 0.72)))[k % 3], taper=(1.0, 0.05), rot=(math.pi, 0, 0)))
out.append(join(b, "HausBauplatz"))

# ---------------------------------------------------------------- Zelt: A-Plane, vorne offen, Bodenplane
z = [box((2.9, 3.0, 0.04), (0, 0, 0.02), CANV2)]
H, W, D = 2.1, 1.45, 1.5
for s in (-1, 1):
    ang = math.atan2(H, W)
    ln = math.hypot(H, W)
    z.append(box((ln, 2 * D, 0.05), (s * W / 2, 0, H / 2), CANV, 0.01, rot=(0, -s * ang, 0)))
z.append(prism([(-W, 0), (W, 0), (0, H)], 0.05, (0, -D, 0), CANV2, plane='XZ'))  # Rückwand
z.append(cyl(0.05, 2 * D + 0.5, (0, 0, H + 0.03), WD, 6, rot=(math.pi / 2, 0, 0)))
for y in (-D - 0.2, D + 0.2):
    z.append(box((0.08, 0.08, H + 0.1), (0, y, (H + 0.1) / 2), WD))
for s in (-1, 1):  # Abspann-Leinen und Heringe
    for y in (-1.0, 1.0):
        z.append(box((0.9, 0.02, 0.02), (s * (W + 0.35), y, 0.3), ROPE, rot=(0, s * 0.62, 0)))
        z.append(box((0.06, 0.06, 0.25), (s * (W + 0.75), y, 0.06), WD))
# Klappe vorne links eingerollt
z.append(cyl(0.1, 1.3, (-0.6, D + 0.02, 1.15), CANV2, 8, rot=(0, -0.95, 0)))
out.append(join(z, "HausZelt"))

# ---------------------------------------------------------------- Hütte: Bretterwände, Tür-Öffnung vorne, Satteldach
HU = []
R, T, WH = 2.0, 0.15, 2.4
HU.append(box((2 * R, 2 * R, 0.12), (0, 0, 0.06), WL, 0.01))
for i in range(7):  # Bodenbretter-Fugen
    HU.append(box((0.03, 2 * R - 0.1, 0.01), (-R + 0.5 + i * 0.5, 0, 0.125), WD))
def wand(x0, x1, y, door=None, win=None, axis='x'):
    """Bretterwand von x0..x1 (oder y bei axis='y'), mit Tür-Lücke door=(a,b,h) und Fenster win=(a,b,z0,z1)."""
    parts = []
    n = int(round((x1 - x0) / 0.28))
    for i in range(n):
        a = x0 + (i + 0.5) * (x1 - x0) / n
        segs = [(0.12, WH)]
        if door and door[0] < a < door[1]:
            segs = [(door[2], WH)]
        if win and win[0] < a < win[1]:
            segs = [(s0, s1) for s0, s1 in [(0.12, win[2]), (win[3], WH)] for _ in [0]]
        for s0, s1 in segs:
            w = (x1 - x0) / n - 0.02
            m = WM if i % 2 else WL
            if axis == 'x':
                parts.append(box((w, T, s1 - s0), (a, y, (s0 + s1) / 2), m, 0.01))
            else:
                parts.append(box((T, w, s1 - s0), (y, a, (s0 + s1) / 2), m, 0.01))
    return parts
HU += wand(-R, R, -R + T / 2)                                   # Rückwand
HU += wand(-R, R, R - T / 2, door=(-0.6, 0.6, 2.1))             # Front mit Tür
HU += wand(-R + T, R - T, -R + T / 2, win=(-0.5, 0.5, 1.1, 1.8), axis='y')   # links
HU += wand(-R + T, R - T, R - T / 2, win=(-0.5, 0.5, 1.1, 1.8), axis='y')    # rechts
for x in (-R + 0.08, R - 0.08):  # Eckpfosten
    for y in (-R + 0.08, R - 0.08):
        HU.append(box((0.18, 0.18, WH), (x, y, WH / 2), WD, 0.02))
for x in (-0.68, 0.68):  # Türrahmen
    HU.append(box((0.14, 0.24, 2.15), (x, R - T / 2, 1.07), WD, 0.02))
HU.append(box((1.5, 0.24, 0.16), (0, R - T / 2, 2.18), WD, 0.02))
for s in (-1, 1):
    for y in (-0.55, 0.55):
        HU.append(box((T + 0.06, 0.1, 0.1), (s * (R - T / 2), y, 1.45), WD))  # Fensterrahmen
    HU.append(box((T + 0.06, 1.2, 0.1), (s * (R - T / 2), 0, 1.05), WD))
    HU.append(box((T + 0.06, 1.2, 0.1), (s * (R - T / 2), 0, 1.85), WD))
RH = 1.1
for s in (-1, 1):
    ang = math.atan2(RH, R + 0.35)
    HU.append(box((math.hypot(RH, R + 0.35) + 0.1, 2 * R + 0.6, 0.1), (s * (R + 0.35) / 2, 0, WH + RH / 2), ROOF if s > 0 else ROOF2, 0.01, rot=(0, -s * ang, 0)))
for y in (-R + T / 2, R - T / 2):
    HU.append(prism([(-R, 0), (R, 0), (0, RH - 0.05)], T, (0, y, WH), WM, plane='XZ'))
HU.append(cyl(0.08, 2 * R + 0.7, (0, 0, WH + RH + 0.02), WD, 6, rot=(math.pi / 2, 0, 0)))
HU.append(box((1.6, 0.5, 0.12), (0, R + 0.3, 0.06), WD, 0.02))  # Stufe
out.append(join(HU, "HausHuette"))

# ---------------------------------------------------------------- Blockhaus: liegende Stämme mit gekreuzten Ecken, Fenster, Kamin
BL = []
R, LR, WH = 2.3, 0.14, 2.6
BL.append(box((2 * R, 2 * R, 0.15), (0, 0, 0.075), WL, 0.01))
for i in range(8):
    BL.append(box((0.03, 2 * R - 0.2, 0.01), (-R + 0.55 + i * 0.5, 0, 0.155), WD))
rows = int((WH - 0.15) / (2 * LR * 0.92))
for k in range(rows):
    zc = 0.15 + LR + k * 2 * LR * 0.92
    m = BARK if k % 2 else BARK2
    for y in (-R + LR, R - LR):  # vorne / hinten (entlang x)
        door = y > 0 and zc < 2.15
        if door:
            for a, c in ((-R - 0.25, -0.62), (0.62, R + 0.25)):
                BL.append(cyl(LR, c - a, ((a + c) / 2, y, zc), m, 7, rot=(0, math.pi / 2, 0)))
        else:
            BL.append(cyl(LR, 2 * R + 0.5, (0, y, zc), m, 7, rot=(0, math.pi / 2, 0)))
    for x in (-R + LR, R - LR):  # Seiten (entlang y), Fenster in der Mitte
        win = 1.0 < zc < 1.9
        if win:
            for a, c in ((-R - 0.25, -0.55), (0.55, R + 0.25)):
                BL.append(cyl(LR * 0.97, c - a, (x, (a + c) / 2, zc + LR * 0.92), m, 7, rot=(math.pi / 2, 0, 0)))
        else:
            BL.append(cyl(LR * 0.97, 2 * R + 0.5, (x, 0, zc + LR * 0.92), m, 7, rot=(math.pi / 2, 0, 0)))
for s in (-1, 1):  # Fenster: Rahmen + Scheibe + Kreuz
    x = s * (R - LR)
    BL.append(box((0.06, 1.05, 0.85), (x, 0, 1.5), GLASS))
    BL.append(box((0.32, 1.2, 0.1), (x, 0, 1.0), WD, 0.01))
    BL.append(box((0.32, 1.2, 0.1), (x, 0, 2.0), WD, 0.01))
    BL.append(box((0.1, 0.06, 0.85), (x + s * 0.05, 0, 1.5), WD))
    BL.append(box((0.1, 1.05, 0.06), (x + s * 0.05, 0, 1.5), WD))
for x in (-0.68, 0.68):
    BL.append(box((0.16, 0.36, 2.2), (x, R - LR, 1.1), WD, 0.02))
BL.append(box((1.55, 0.36, 0.18), (0, R - LR, 2.22), WD, 0.02))
RH = 1.5
for y in (-R + LR, R - LR):
    BL.append(prism([(-R, 0), (R, 0), (0, RH - 0.05)], 2 * LR, (0, y, WH), BARK, plane='XZ'))
for s in (-1, 1):
    ang = math.atan2(RH, R + 0.45)
    for i in range(5):  # Schindel-Reihen
        t = (i + 0.5) / 5
        BL.append(box((math.hypot(RH, R + 0.45) / 5 + 0.08, 2 * R + 0.9, 0.09),
                      (s * (R + 0.45) * (1 - t), 0, WH + RH * t + 0.05), SHING if i % 2 else WD, 0.01, rot=(0, -s * ang, 0)))
BL.append(cyl(0.1, 2 * R + 1.0, (0, 0, WH + RH + 0.08), WD, 6, rot=(math.pi / 2, 0, 0)))
# Kamin hinten rechts aus Stein
BL.append(box((0.6, 0.6, 1.4), (1.2, -1.2, WH + 1.0), STONE, 0.04))
BL.append(box((0.7, 0.7, 0.14), (1.2, -1.2, WH + 1.72), STONE, 0.02))
# Veranda mit Stufe und Geländer-Pfosten
BL.append(box((3.0, 1.0, 0.15), (0, R + 0.55, 0.075), WM, 0.02))
for x in (-1.4, 1.4):
    BL.append(box((0.16, 0.16, 1.0), (x, R + 0.95, 0.55), WD, 0.02))
    BL.append(box((0.08, 0.9, 0.08), (x, R + 0.5, 0.95), WD))
out.append(join(BL, "HausBlock"))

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
st = [box((2.0, 1.1, 0.12), (0, 0, 0.12), WD, 0.02)]
for x in (-0.9, 0.9):
    for y in (-0.5, 0.5):
        st.append(box((0.12, 0.12, 1.2), (x, y, 0.6), WD, 0.02, taper=(0.8, 0.8)))
st.append(box((0.1, 1.1, 0.1), (-0.9, 0, 1.15), WM))
st.append(box((0.1, 1.1, 0.1), (0.9, 0, 1.15), WM))
out.append(join(st, "HausStapel"))

sc = [box((0.14, 0.14, 1.6), (x, 0, 0.8), WD, 0.02) for x in (-0.75, 0.75)]
sc.append(box((1.8, 0.08, 0.6), (0, 0.04, 1.3), WL, 0.02))
sc.append(box((2.0, 0.3, 0.07), (0, 0.04, 1.66), ROOF, 0.01))
out.append(join(sc, "HausSchild"))

# ---------------------------------------------------------------- Forst
def beet(name, m):
    p = [box((1.6, 1.6, 0.1), (0, 0, 0.05), m, 0.03)]
    for (sx, sy, x, y) in ((1.8, 0.1, 0, -0.85), (1.8, 0.1, 0, 0.85), (0.1, 1.6, -0.85, 0), (0.1, 1.6, 0.85, 0)):
        p.append(box((sx, sy, 0.16), (x, y, 0.08), WD, 0.01))
    for i in range(5):
        p.append(ico(0.07, (-0.5 + i * 0.27, 0.35 * (1 if i % 2 else -1), 0.1), m, 1, (1, 1, 0.5)))
    return join(p, name)
out.append(beet("ForstBeet", SOIL))
out.append(beet("ForstBeetNass", SOILW))

def krone(cx, cy, cz, r, m, n=1):
    return [ico(r, (cx, cy, cz), m, 1, (1, 1, 0.85))]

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
def zaun(a, c):
    dx, dy = c[0] - a[0], c[1] - a[1]
    l = math.hypot(dx, dy)
    n = max(1, round(l / 1.3))
    for i in range(n + 1):
        t = i / n
        za.append(box((0.14, 0.14, 0.95), (a[0] + dx * t, a[1] + dy * t, 0.47), WD, 0.02, taper=(0.7, 0.7)))
    ang = math.atan2(dy, dx)
    for zz in (0.35, 0.72):
        za.append(box((l, 0.06, 0.1), ((a[0] + c[0]) / 2, (a[1] + c[1]) / 2, zz), WL if zz < 0.5 else WM, 0.01, rot=(0, 0, ang)))
zaun((-X, -Y), (X, -Y)); zaun((-X, -Y), (-X, Y)); zaun((X, -Y), (X, Y))
zaun((-X, Y), (-0.7, Y)); zaun((0.7, Y), (X, Y))
for x in (-0.7, 0.7):
    za.append(box((0.2, 0.2, 1.6), (x, Y, 0.8), WD, 0.02))
za.append(box((1.7, 0.16, 0.16), (0, Y, 1.62), WM, 0.02))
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
