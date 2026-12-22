# Camp-Deko (Überarbeitung Bereich D): Dinge vor der Tür, die erzählen, was dort passiert, dazu Wegrand, Hühner, Fahne, Lichterkette.
# Blick nach +Y (Blender) = Vorderseite, Ursprung = Boden-Mitte. Wenige gemeinsame Materialien, je Ding ein Mesh.
import sys, os, random
from math import pi, sin, cos
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
from figur_kit import huelle, glied, kugel, loft_pfad, auf
from mathutils import Vector
D = os.path.dirname(__file__)
HOLZ = mat("WoodMid", (0.62, 0.41, 0.23)); HELL = mat("WoodLight", (0.8, 0.6, 0.36)); DUNK = mat("WoodDark", (0.38, 0.24, 0.13))
BAUM = mat("BarkLog", (0.45, 0.29, 0.17)); STIRN = mat("StirnholzEnd", (0.88, 0.7, 0.44)); EISEN = mat("MetalIron", (0.36, 0.38, 0.42), 0.6, 0.5)
STEIN = mat("StoneGrey", (0.62, 0.6, 0.56)); STEIND = mat("StoneDark", (0.46, 0.45, 0.44)); LAUB = mat("LeafGreen", (0.35, 0.6, 0.27)); LAUBD = mat("LeafDark", (0.24, 0.46, 0.2))
ERDE = mat("Erde", (0.36, 0.25, 0.16)); ROT = mat("ClothRed", (0.8, 0.22, 0.17)); WEISS = mat("ClothWhite", (0.95, 0.92, 0.84)); SACK = mat("SackTuch", (0.76, 0.64, 0.44))
STROH = mat("Stroh", (0.9, 0.74, 0.36)); WASSER = mat("Badewasser", (0.42, 0.7, 0.82)); GELB = mat("BlueteGelb", (1.0, 0.8, 0.22)); ROSA = mat("BlueteRosa", (0.95, 0.5, 0.62))
WEISSB = mat("BlueteWeiss", (0.98, 0.97, 0.92)); APFEL = mat("ApfelRot", (0.84, 0.18, 0.13)); KAROTTE = mat("KarotteOrange", (0.95, 0.52, 0.14)); DACH = mat("RoofRed", (0.68, 0.26, 0.18))
random.seed(11)
P = []


def fertig(objs, name):
    P.append(join(objs, name))


def stamm(x, y, z, r, l, achse="y", n=7):
    rot = (pi / 2, 0, 0) if achse == "y" else (0, pi / 2, 0)
    o = [cyl(r, l, (x, y, z), BAUM, n, rot)]
    for s in (-1, 1):
        d = (x, y + s * l / 2, z) if achse == "y" else (x + s * l / 2, y, z)
        o.append(cyl(r * 0.82, 0.03, d, STIRN, n, rot))
    return o


def fass(x, y, z, r, h, offen=False):
    o = [cyl(r, h * 0.5, (x, y, z + h * 0.25), HELL, 10, r2=r * 1.14), cyl(r * 1.14, h * 0.5, (x, y, z + h * 0.75), HELL, 10, r2=r)]
    o += [cyl(r * 1.1, 0.06, (x, y, z + h * k), EISEN, 10) for k in (0.2, 0.8)]
    o.append(cyl(r * 0.84, 0.03, (x, y, z + h + 0.005), DUNK if not offen else WASSER, 10))
    return o


def kiste(x, y, z, bx, by, h, dreh=0.0, inhalt=None):
    o = [box((bx, by, h * 0.9), (x, y, z + h * 0.45), DUNK if inhalt else HOLZ, 0.015, rot=(0, 0, dreh))]
    c, s = cos(dreh), sin(dreh)
    for k in (0.12, 0.5, 0.88):
        o.append(box((bx + 0.05, by + 0.05, h * 0.26), (x, y, z + h * k), HELL if k == 0.5 else HOLZ, 0.012, rot=(0, 0, dreh)))
    if inhalt:
        for i in range(9):
            u, v = (i % 3 - 1) * bx * 0.28, (i // 3 - 1) * by * 0.28
            o.append(ico(min(bx, by) * 0.17, (x + c * u - s * v, y + s * u + c * v, z + h + random.uniform(0, 0.04)), inhalt, 1))
    return o


def rad(x, y, r, dick=0.09, achse="x"):
    rot = (0, pi / 2, 0) if achse == "x" else (pi / 2, 0, 0)
    o = [cyl(r, dick, (x, y, r), HOLZ, 12, rot), cyl(r * 0.8, dick + 0.02, (x, y, r), DUNK, 12, rot), cyl(r * 0.24, dick + 0.08, (x, y, r), EISEN, 8, rot)]
    for k in range(4):
        a = k * pi / 4
        o.append(box((dick + 0.03, 0.07, r * 1.7) if achse == "x" else (0.07, dick + 0.03, r * 1.7), (x, y, r), HELL, rot=(a, 0, 0) if achse == "x" else (0, a, 0)))
    return o


# ---- Brennholz unter kleinem Schleppdach
b = []
for i in range(5):
    for k in range(4):
        b += stamm(-0.68 + i * 0.33 + (0.08 if k % 2 else 0), random.uniform(-0.03, 0.03), 0.28 + k * 0.28, 0.15 + random.uniform(-0.02, 0.015), 0.8)
for x in (-1.0, 1.0):
    b += [box((0.12, 0.12, 1.9), (x, 0.42, 0.95), DUNK), box((0.12, 0.12, 1.6), (x, -0.42, 0.8), DUNK), box((0.1, 0.9, 0.1), (x, 0, 0.09), DUNK)]
b += [box((2.0, 0.1, 0.1), (0, y, 0.1), DUNK) for y in (-0.25, 0.25)]
for i in range(4):
    b.append(box((2.5, 0.4, 0.07), (0, -0.55 + i * 0.36, 1.66 + i * 0.105 + 0.03 * (i % 2)), DACH, 0.015, rot=(0.28, 0, 0)))
fertig(b, "Brennholz")

# ---- Kisten mit Äpfeln und Möhren
fertig(kiste(-0.38, 0, 0, 0.7, 0.6, 0.5, 0.1) + kiste(0.42, 0.06, 0, 0.66, 0.56, 0.42, -0.15, APFEL) + kiste(-0.36, 0, 0.5, 0.6, 0.52, 0.36, -0.2, KAROTTE), "Kisten")

# ---- Fässer, eins liegt und hat einen Zapfhahn
b = fass(-0.42, -0.05, 0, 0.36, 0.95) + fass(0.4, -0.16, 0, 0.33, 0.85)
b += [cyl(0.3, 0.42, (0.05, 0.62, 0.42), HELL, 10, (pi / 2, 0, 0)), cyl(0.31, 0.05, (0.05, 0.5, 0.42), EISEN, 10, (pi / 2, 0, 0)), cyl(0.31, 0.05, (0.05, 0.74, 0.42), EISEN, 10, (pi / 2, 0, 0)),
      cyl(0.25, 0.02, (0.05, 0.84, 0.42), DUNK, 10, (pi / 2, 0, 0)), cyl(0.03, 0.16, (0.05, 0.92, 0.3), EISEN, 6, (pi / 2, 0, 0)), box((0.7, 0.12, 0.14), (0.05, 0.62, 0.07), DUNK)]
b += [cyl(0.075, 0.16, (-0.42, -0.02, 1.05), STIRN, 7), cyl(0.08, 0.05, (-0.42, -0.02, 1.14), WEISSB, 7)]
fertig(b, "Faesser")


# ---- Blumenkübel: halbes Fass mit Büschen und Blüten
def bluete(x, y, z, m, r=0.075):
    return [cyl(r, 0.03, (x, y, z), m, 6, r2=r * 0.7), cyl(r * 0.4, 0.05, (x, y, z + 0.01), GELB if m != GELB else DUNK, 5)]


b = [cyl(0.4, 0.42, (0, 0, 0.21), HELL, 10, r2=0.46), cyl(0.445, 0.05, (0, 0, 0.12), EISEN, 10), cyl(0.475, 0.05, (0, 0, 0.36), EISEN, 10), cyl(0.41, 0.03, (0, 0, 0.42), ERDE, 10)]
for i in range(6):
    a = i * 1.05
    b.append(ico(0.17 + 0.04 * (i % 2), (cos(a) * 0.22, sin(a) * 0.22, 0.52), LAUB if i % 2 else LAUBD, 1, (1, 1, 0.8)))
b.append(ico(0.22, (0, 0, 0.62), LAUB, 1))
for i in range(9):
    a = i * 0.7 + 0.3; q = 0.12 + 0.2 * (i % 2)
    b += bluete(cos(a) * q, sin(a) * q, 0.72 + 0.1 * (1 - i % 2) + 0.02 * (i % 3), (ROSA, WEISSB, GELB)[i % 3])
fertig(b, "Kuebel")

# ---- Beet mit niedrigem Zaun
b = [box((2.3, 0.8, 0.14), (0, 0, 0.07), ERDE, 0.04)]
for i in range(8):
    x = -1.12 + i * 0.32
    for y in (-0.42, 0.42):
        b.append(box((0.07, 0.06, 0.4 + 0.05 * (i % 2)), (x, y, 0.2), HELL, rot=(0, random.uniform(-0.07, 0.07), 0)))
b += [box((2.36, 0.04, 0.06), (0, y, 0.3), HOLZ) for y in (-0.45, 0.45)] + [box((0.06, 0.86, 0.06), (x, 0, 0.3), HOLZ) for x in (-1.17, 1.17)]
for i in range(9):
    x, y = -0.95 + i * 0.24, (i % 3 - 1) * 0.2
    h = 0.32 + 0.13 * ((i * 7) % 3) / 2
    b += [ico(0.12, (x, y, 0.2), LAUBD if i % 2 else LAUB, 1, (1.1, 1.1, 0.8)), cyl(0.014, h, (x, y, 0.14 + h / 2), LAUBD, 4)] + bluete(x, y, 0.16 + h, (ROSA, GELB, WEISSB, ROT)[i % 4], 0.085)
fertig(b, "Beet")

# ---- Bank aus einem halben Stamm
b = [cyl(0.24, 1.9, (0, 0, 0.44), BAUM, 8, (0, pi / 2, 0)), box((1.86, 0.44, 0.06), (0, 0.0, 0.62), HELL, 0.02), box((1.9, 0.07, 0.3), (0, -0.27, 0.98), HOLZ, 0.03, rot=(0.12, 0, 0))]
b += [cyl(0.15, 0.4, (x, 0, 0.18), BAUM, 7) for x in (-0.62, 0.62)] + [box((0.09, 0.08, 0.62), (x, -0.25, 0.8), DUNK, rot=(0.12, 0, 0)) for x in (-0.7, 0.7)]
fertig(b, "Bank")

# ---- Bretterstapel mit Sägebock
b = [box((0.12, 0.9, 0.14), (x, -0.1, 0.07), DUNK) for x in (-0.8, 0.8)]
for k in range(5):
    for i in range(3):
        b.append(box((2.3 + random.uniform(-0.14, 0.14), 0.26, 0.085), (random.uniform(-0.05, 0.05), -0.4 + i * 0.3, 0.19 + k * 0.1), HELL if (i + k) % 3 else HOLZ, 0.008, rot=(0, 0, random.uniform(-0.03, 0.03))))
fertig(b, "Bretter")
b = []
for x in (-0.55, 0.55):
    b += [box((0.09, 0.1, 1.15), (x, 0, 0.52), HOLZ, rot=(s * 0.55, 0, 0)) for s in (-1, 1)]
b += [box((1.2, 0.08, 0.08), (0, 0, 0.32), DUNK)] + stamm(0, 0, 0.86, 0.17, 1.9, "x")
b += [box((0.04, 0.95, 0.16), (0.14, 0.02, 1.0), EISEN, rot=(0.0, 0, 0.05)), box((0.05, 0.1, 0.26), (0.12, 0.52, 1.06), DUNK), box((0.05, 0.1, 0.26), (0.16, -0.48, 1.06), DUNK)]
for i in range(5):
    b.append(cyl(0.16, 0.05, (0.16 + random.uniform(-0.25, 0.25), 0.45 + random.uniform(-0.1, 0.3), 0.03 + i * 0.035), STIRN, 7, (random.uniform(-0.15, 0.15), 0, 0)))
fertig(b, "Saegebock")

# ---- Handkarren mit Säcken
b = [box((1.1, 1.5, 0.1), (0, 0, 0.62), HOLZ, 0.02)] + [box((0.07, 1.5, 0.3), (x, 0, 0.8), HELL, 0.02) for x in (-0.55, 0.55)] + [box((1.1, 0.07, 0.3), (0, -0.74, 0.8), HELL, 0.02)]
b += rad(-0.68, -0.1, 0.45) + rad(0.68, -0.1, 0.45) + [cyl(0.05, 1.5, (0, -0.1, 0.45), DUNK, 6, (0, pi / 2, 0))]
b += [box((0.07, 1.1, 0.07), (x, 1.15, 0.52), DUNK, rot=(-0.12, 0, 0)) for x in (-0.36, 0.36)] + [cyl(0.035, 0.85, (0, 1.65, 0.46), DUNK, 6, (0, pi / 2, 0)), box((0.08, 0.08, 0.55), (0, 0.66, 0.28), DUNK)]
for x, y, z, r, k in ((-0.24, -0.35, 0.92, 0.27, 0.2), (0.25, -0.32, 0.92, 0.28, -0.3), (0.0, 0.25, 0.9, 0.27, 0.1), (0.02, -0.28, 1.28, 0.24, 0.4)):
    b.append(kugel((x, y, z), r, SACK, 1.05, 1.25, 0.92)); b.append(cyl(0.06, 0.12, (x + k * 0.2, y + 0.2, z + r * 0.85), SACK, 6, (-0.5, 0, 0), r2=0.1))
fertig(b, "Handkarren")

# ---- Schubkarre mit Erde und Spaten
b = rad(0, 0.75, 0.24, 0.08) + [box((0.06, 1.7, 0.07), (s * 0.27, -0.1, 0.42), HELL, rot=(0.1, 0, s * 0.1)) for s in (-1, 1)] + [box((0.07, 0.07, 0.42), (s * 0.3, -0.3, 0.2), DUNK) for s in (-1, 1)]
b.append(box((0.62, 0.8, 0.34), (0, 0.12, 0.62), HOLZ, 0.03, taper=(1.35, 1.3))); b.append(kugel((0, 0.12, 0.78), 0.42, ERDE, 1, 1.2, 0.5))
b += [cyl(0.03, 1.0, (0.12, 0.1, 1.2), HELL, 6, (0.25, 0.1, 0)), box((0.24, 0.04, 0.05), (0.17, -0.02, 1.69), HELL)] + [ico(0.1, (-0.2, 0.3, 0.98), LAUB, 1), ico(0.08, (-0.08, 0.4, 0.95), LAUBD, 1)]
fertig(b, "Schubkarre")

# ---- Heuballen und Wassertrog
b = [cyl(0.52, 0.9, (-0.35, 0, 0.5), STROH, 12, (0, pi / 2, 0)), cyl(0.53, 0.05, (-0.55, 0, 0.5), DUNK, 12, (0, pi / 2, 0)), cyl(0.53, 0.05, (-0.15, 0, 0.5), DUNK, 12, (0, pi / 2, 0)),
     box((0.8, 0.5, 0.42), (0.75, 0.1, 0.21), STROH, 0.04, rot=(0, 0, 0.3)), box((0.04, 0.53, 0.44), (0.62, 0.06, 0.215), DUNK, rot=(0, 0, 0.3)), box((0.04, 0.53, 0.44), (0.9, 0.15, 0.215), DUNK, rot=(0, 0, 0.3))]
for i in range(7):
    b.append(box((0.35, 0.03, 0.02), (random.uniform(-0.9, 1.1), 0.55 + random.uniform(0, 0.3), 0.012), STROH, rot=(0, 0, random.uniform(0, 3))))
fertig(b, "Heu")
b = [box((1.7, 0.62, 0.5), (0, 0, 0.28), HOLZ, 0.03, taper=(1.06, 1.12)), box((1.55, 0.5, 0.03), (0, 0, 0.525), WASSER)] + [box((0.07, 0.74, 0.58), (x, 0, 0.29), DUNK) for x in (-0.6, 0.6)]
b += [cyl(0.15, 0.3, (1.15, 0.12, 0.15), EISEN, 8, r2=0.19), cyl(0.16, 0.02, (1.15, 0.12, 0.29), WASSER, 8)]
fertig(b, "Trog")

# ---- Hühnerstall auf Stelzen mit Leiter
b = [box((0.09, 0.09, 0.6), (x, y, 0.3), DUNK) for x in (-0.65, 0.65) for y in (-0.45, 0.45)] + [box((1.5, 1.1, 0.08), (0, 0, 0.6), HOLZ), box((1.4, 1.0, 0.7), (0, 0, 0.98), HELL, 0.02)]
for z in (0.78, 0.98, 1.18):
    b.append(box((1.44, 1.04, 0.03), (0, 0, z), HOLZ))
b += [prism([(-0.5, 1.33), (0.5, 1.33), (0, 1.75)], 1.4, (0, 0, 0), HELL)] + [box((1.7, 0.76, 0.07), (0, s * 0.33, 1.56), DACH, 0.015, rot=(-s * 0.7, 0, 0)) for s in (-1, 1)]
b += [box((0.4, 0.04, 0.46), (-0.3, 0.52, 0.9), DUNK, 0.02), box((0.34, 0.03, 0.3), (0.32, 0.52, 1.0), DUNK), box((0.03, 0.05, 0.32), (0.32, 0.53, 1.0), HOLZ), box((0.36, 0.05, 0.03), (0.32, 0.53, 1.0), HOLZ)]
b.append(box((0.32, 1.0, 0.05), (-0.3, 0.94, 0.32), HOLZ, rot=(-0.62, 0, 0)))
b += [box((0.34, 0.04, 0.04), (-0.3, 0.6 + i * 0.17, 0.59 - i * 0.12), HELL) for i in range(5)]
b += [box((0.5, 0.3, 0.12), (0.55, 0.9, 0.06), DUNK, 0.02), box((0.42, 0.22, 0.03), (0.55, 0.9, 0.12), STROH)]
fertig(b, "Huehnerstall")

# ---- Huhn (Blick +Y): Körper, eigener Kopf zum Picken
HB = mat("FederBraun", (0.72, 0.42, 0.2)); HD = mat("FederDark", (0.45, 0.24, 0.12)); KAMM = mat("KammRot", (0.88, 0.16, 0.12)); SCHN = mat("SchnabelGelb", (0.98, 0.72, 0.2)); AUGE = mat("Auge", (0.06, 0.05, 0.05))
HW = mat("FederWeiss", (0.95, 0.92, 0.84)); HG = mat("FederGrau", (0.68, 0.66, 0.62))
for nm, m1, m2 in (("Huhn", HB, HD), ("HuhnWeiss", HW, HG)):
    b = [huelle([Vector(p) for p in ((0, 0.2, 0.36), (0.1, 0.12, 0.42), (-0.1, 0.12, 0.42), (0.15, 0, 0.32), (-0.15, 0, 0.32), (0.1, -0.02, 0.17), (-0.1, -0.02, 0.17), (0, 0.17, 0.23), (0.08, -0.18, 0.36), (-0.08, -0.18, 0.36), (0, -0.2, 0.28))], m1),
         huelle([Vector(p) for p in ((0.05, -0.14, 0.36), (-0.05, -0.14, 0.36), (0.05, -0.32, 0.54), (-0.05, -0.32, 0.54), (0, -0.36, 0.42), (0, -0.16, 0.28))], m2)]
    for s in (-1, 1):
        b.append(huelle([Vector((s * x, y, z)) for x, y, z in ((0.13, 0.1, 0.38), (0.17, 0.0, 0.3), (0.13, -0.18, 0.3), (0.14, 0.02, 0.23), (0.11, -0.08, 0.38))], m2))
        b += [cyl(0.014, 0.18, (s * 0.06, 0.0, 0.09), SCHN, 5), box((0.02, 0.11, 0.015), (s * 0.06, 0.03, 0.008), SCHN), box((0.09, 0.02, 0.015), (s * 0.06, 0.03, 0.008), SCHN)]
    fertig(b, nm)
    k = [loft_pfad([((0, 0.0, 0.0), 0.075, 0.075), ((0, 0.05, 0.12), 0.055, 0.055), ((0, 0.07, 0.2), 0.065, 0.07), ((0, 0.07, 0.26), 0.04, 0.045)], m1, 7),
         huelle([Vector(p) for p in ((0.02, 0.13, 0.22), (-0.02, 0.13, 0.22), (0, 0.12, 0.18), (0, 0.21, 0.19))], SCHN), box((0.02, 0.13, 0.07), (0, 0.06, 0.29), KAMM), box((0.03, 0.03, 0.06), (0, 0.13, 0.14), KAMM)]
    k += [box((0.012, 0.022, 0.026), (s * 0.06, 0.1, 0.215), AUGE) for s in (-1, 1)]
    P.append(join(k, nm + "Kopf"))

# ---- Angelzeug, Staffelei, Werkzeugkiste, Grillrost
b = [cyl(0.17, 0.32, (0.35, 0, 0.16), EISEN, 9, r2=0.21), cyl(0.18, 0.02, (0.35, 0, 0.3), WASSER, 9), huelle([Vector(p) for p in ((0.35, 0.05, 0.24), (0.35, -0.05, 0.24), (0.42, 0, 0.46), (0.3, 0, 0.5), (0.36, 0.03, 0.42))], STEIN)]
b += kiste(-0.35, 0, 0, 0.55, 0.4, 0.34, 0.2) + [box((0.09, 0.09, 1.0), (0, -0.25, 0.5), DUNK), box((0.7, 0.07, 0.07), (0, -0.25, 0.95), DUNK)]
for i in range(3):
    b.append(cyl(0.022, 2.5, (-0.22 + i * 0.22, -0.35, 1.2), HELL, 5, (0.13, 0.05 * (i - 1), 0), r2=0.008))
fertig(b, "Angelzeug")
b = [box((0.06, 0.06, 1.9), (s * 0.35, 0, 0.92), HOLZ, rot=(0.12, -s * 0.16, 0)) for s in (-1, 1)] + [box((0.06, 0.06, 1.8), (0, -0.4, 0.86), HOLZ, rot=(-0.3, 0, 0)), box((0.85, 0.12, 0.06), (0, 0.12, 0.72), DUNK)]
b += [box((0.95, 0.06, 0.8), (0, 0.06, 1.18), WEISS, 0.01, rot=(0.12, 0, 0)), box((0.8, 0.02, 0.22), (0, 0.115, 0.95), LAUB, rot=(0.12, 0, 0)), box((0.8, 0.02, 0.36), (0, 0.075, 1.27), WASSER, rot=(0.12, 0, 0)), box((0.12, 0.03, 0.4), (-0.15, 0.105, 1.15), BAUM, rot=(0.12, 0, 0)), box((0.34, 0.03, 0.24), (-0.15, 0.08, 1.35), LAUBD, rot=(0.12, 0, 0)), cyl(0.07, 0.03, (0.24, 0.075, 1.4), GELB, 8, (pi / 2 + 0.12, 0, 0))]
b += [cyl(0.1, 0.16, (0.75 + i * 0.05, 0.1 - i * 0.24, 0.08), (ROT, GELB, WASSER)[i], 8) for i in range(3)]
fertig(b, "Staffelei")
b = kiste(0, 0, 0, 0.85, 0.5, 0.36) + [box((0.06, 0.06, 0.3), (x, 0, 0.5), DUNK) for x in (-0.38, 0.38)] + [cyl(0.04, 0.86, (0, 0, 0.66), HELL, 6, (0, pi / 2, 0))]
b += [cyl(0.03, 0.6, (-0.2, 0.05, 0.5), HELL, 6, (0.25, 0.2, 0)), box((0.22, 0.09, 0.1), (-0.14, -0.02, 0.8), EISEN), box((0.05, 0.03, 0.5), (0.18, -0.05, 0.5), EISEN, rot=(-0.2, -0.2, 0))]
b += [cyl(0.24, 0.1, (0.75, 0.05, 0.05), EISEN, 10), cyl(0.09, 0.12, (0.75, 0.05, 0.06), DUNK, 8)]
fertig(b, "Werkzeugkiste")

# ---- Fahnenmast (Tuch kommt im Spiel dazu)
b = [cyl(0.09, 5.4, (0, 0, 2.7), HOLZ, 7, r2=0.05), kugel((0, 0, 5.45), 0.11, mat("GoldKugel", (1.0, 0.75, 0.25), 0.7, 0.35)), cyl(0.22, 0.3, (0, 0, 0.15), STEIN, 7, r2=0.16)]
fertig(b, "Mast")

# ---- Wegrand: Steine, niedriges Gras, kleine Blumen
for nm, ps in (("SteinA", ((0, 0, 0.26), (0.3, 0.16, 0.18))), ("SteinB", ((0, 0, 0.2), (-0.26, 0.1, 0.13), (0.1, -0.25, 0.11)))):
    b = []
    for i, (x, y, r) in enumerate(ps):
        pts = [Vector((x + cos(a * 1.05 + i) * r * random.uniform(0.8, 1.1), y + sin(a * 1.05 + i) * r * random.uniform(0.75, 1.0), z * r)) for a in range(6) for z in (0.0, 0.5)]
        pts += [Vector((x + cos(a * 2.1) * r * 0.55, y + sin(a * 2.1) * r * 0.5, r * random.uniform(0.75, 0.95))) for a in range(3)]
        b.append(huelle(pts, STEIN if i % 2 == 0 else STEIND))
    b.append(ico(0.09, (0.06, 0.08, ps[0][2] * 0.86), mat("MossGreen", (0.4, 0.58, 0.26)), 1, (1.5, 1.2, 0.4)))
    fertig(b, nm)


def halm(x, y, h, w, a, neig):
    me = bpy.data.meshes.new("h")
    dx, dy = cos(a) * w / 2, sin(a) * w / 2; nx, ny = -sin(a) * neig, cos(a) * neig
    me.from_pydata([(x - dx, y - dy, 0), (x + dx, y + dy, 0), (x + dx * 0.7 + nx * 0.4, y + dy * 0.7 + ny * 0.4, h * 0.6), (x - dx * 0.7 + nx * 0.4, y - dy * 0.7 + ny * 0.4, h * 0.6), (x + nx, y + ny, h)], [],
                   [(0, 1, 2, 3), (3, 2, 4), (3, 2, 1, 0), (4, 2, 3)])
    o = bpy.data.objects.new("h", me); bpy.context.scene.collection.objects.link(o)
    me.materials.append(TINT_G)
    return o


TINT_G = mat("TintGras", (0.46, 0.7, 0.27)); TINT_B = mat("TintBlueteWeiss", (0.98, 0.97, 0.93))
b = [halm(random.uniform(-0.3, 0.3), random.uniform(-0.3, 0.3), random.uniform(0.16, 0.36), 0.075, random.uniform(0, 6.3), random.uniform(0.05, 0.16)) for _ in range(13)]
fertig(b, "Randgras")
b = [halm(random.uniform(-0.2, 0.2), random.uniform(-0.2, 0.2), random.uniform(0.12, 0.22), 0.06, random.uniform(0, 6.3), 0.08) for _ in range(6)]
for x, y, h in ((-0.16, 0.08, 0.28), (0.1, 0.15, 0.34), (0.17, -0.1, 0.24), (-0.05, -0.16, 0.31), (0.0, 0.02, 0.38)):
    b += [cyl(0.01, h, (x, y, h / 2), LAUBD, 3), cyl(0.028, 0.04, (x, y, h + 0.012), GELB, 5)]
    for k in range(5):
        a = k * 2 * pi / 5 + x * 9
        b.append(box((0.055, 0.04, 0.014), (x + cos(a) * 0.046, y + sin(a) * 0.046, h), TINT_B, rot=(0, -0.25, a)))
fertig(b, "Randblume")

export(os.path.join(D, "..", "models", "campdeko.glb"), P)
print("OK", {o.name: len(o.data.polygons) for o in P})
