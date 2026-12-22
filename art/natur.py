# Natur-Ecke (Bonsai-Bank, Buchpult), Bonsai-Teile, Wiesenblumen, Morgenrot-Holz und die 25 Zonen-Leute.
# Blender: z oben, Vorderseite +Y (= Godot -Z). Figuren: Ursprung zwischen den Füßen, Arm: Ursprung an der Schulter.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
M = os.path.join(os.path.dirname(__file__), "..", "models")
WL = mat("WoodLight", (0.74, 0.52, 0.31)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); WM = mat("WoodMid", (0.6, 0.4, 0.23))
DACH = mat("Schindel", (0.62, 0.28, 0.2)); EISEN = mat("Eisen", (0.35, 0.35, 0.38), 0.6, 0.5); PAP = mat("Papier", (0.96, 0.91, 0.76))
BLK = mat("Pupille", (0.08, 0.06, 0.05)); BOOT = mat("Stiefel", (0.3, 0.2, 0.12)); MOOS = mat("Moos", (0.32, 0.5, 0.22))
parts = []

# ---------------------------------------------------------------- Bonsai-Bank mit Laube (Breite 5.2)
p = []
for x in (-2.55, 0, 2.55):
    for y in (-0.5, 0.42):
        p.append(box((0.14, 0.14, 0.72), (x, y, 0.36), WD, 0.01))
p += [box((5.3, 1.1, 0.1), (0, 0, 0.77), WL, 0.02), box((5.1, 0.08, 0.16), (0, 0.4, 0.62), WM), box((5.1, 0.8, 0.05), (0, -0.05, 0.22), WM)]
for x in (-2.75, 2.75):
    p.append(box((0.18, 0.18, 2.9), (x, -0.75, 1.45), WD, 0.02))
    p.append(box((0.12, 0.9, 0.12), (x, -0.42, 2.6), WD, 0.0, rot=(0.55, 0, 0)))
for i in range(9):  # Rankgitter hinten
    p.append(box((0.06, 0.05, 1.75), (-2.4 + i * 0.6, -0.75, 1.75), WM))
for z in (0.95, 1.5, 2.05, 2.6):
    p.append(box((5.4, 0.04, 0.07), (0, -0.7, z), WM))
p += [box((5.9, 1.7, 0.09), (0, -0.25, 2.98), DACH, 0.0, rot=(-0.16, 0, 0)), box((6.0, 0.1, 0.12), (0, 0.6, 2.85), WD)]
import random
random.seed(4)
for i in range(22):  # Efeu am Gitter
    p.append(ico(random.uniform(0.1, 0.2), (random.choice((-1, 1)) * random.uniform(1.5, 2.6), -0.66, random.uniform(0.9, 2.7)), MOOS, 1, (1, 0.45, 1)))
parts.append(join(p, "BonsaiBank"))

# Gießkanne und Schere liegen auf der Bank
KAN = mat("Kupferkanne", (0.8, 0.48, 0.28), 0.5, 0.5)
parts.append(join([cyl(0.13, 0.2, (0, 0, 0.1), KAN, 8, r2=0.1), cyl(0.02, 0.3, (0.2, 0, 0.17), KAN, 6, rot=(0, 0.9, 0)), cyl(0.05, 0.03, (0.32, 0, 0.27), KAN, 8, rot=(0, 0.9, 0)),
                   box((0.03, 0.03, 0.2), (-0.17, 0, 0.16), KAN), box((0.12, 0.03, 0.03), (-0.12, 0, 0.26), KAN)], "BonsaiKanne"))
parts.append(join([box((0.03, 0.26, 0.02), (0.02, 0.1, 0), EISEN, rot=(0, 0, 0.12)), box((0.03, 0.26, 0.02), (-0.02, 0.1, 0), EISEN, rot=(0, 0, -0.12)),
                   box((0.05, 0.14, 0.025), (0.05, -0.08, 0), DACH, rot=(0, 0, -0.35)), box((0.05, 0.14, 0.025), (-0.05, -0.08, 0), DACH, rot=(0, 0, 0.35))], "BonsaiSchere"))

# ---------------------------------------------------------------- Bonsai-Teile (Material "Ton..." / "Laub..." färbt das Spiel um)
TON = mat("Ton", (0.62, 0.32, 0.22)); ERDE = mat("Erde", (0.28, 0.18, 0.11)); LAUBT = mat("LaubTint", (1, 1, 1)); RINDET = mat("RindeTint", (0.45, 0.31, 0.2))
def schale(name, form):
    o = []
    if form == 0:  # eckig
        o += [box((0.72, 0.5, 0.2), (0, 0, 0.15), TON, 0.02, taper=(1.12, 1.12)), box((0.84, 0.6, 0.05), (0, 0, 0.27), TON, 0.01)]
        o += [box((0.12, 0.12, 0.06), (sx * 0.26, sy * 0.16, 0.03), TON) for sx in (-1, 1) for sy in (-1, 1)]
    elif form == 1:  # rund
        o += [cyl(0.28, 0.2, (0, 0, 0.14), TON, 10, r2=0.38), cyl(0.41, 0.05, (0, 0, 0.26), TON, 10), cyl(0.2, 0.05, (0, 0, 0.025), TON, 8)]
    else:  # hoch
        o += [cyl(0.2, 0.34, (0, 0, 0.2), TON, 6, r2=0.3), cyl(0.33, 0.05, (0, 0, 0.385), TON, 6), box((0.4, 0.4, 0.05), (0, 0, 0.025), TON)]
    top = 0.41 if form == 2 else 0.29
    r = 0.27 if form == 2 else 0.33
    o += [cyl(r, 0.05, (0, 0, top), ERDE, 8), ico(0.12, (r * 0.5, 0.1, top + 0.01), MOOS, 1, (1, 1, 0.4)), ico(0.09, (-r * 0.55, 0.12, top + 0.01), MOOS, 1, (1, 1, 0.45))]
    parts.append(join(o, name))
for i in range(3): schale("BonsaiSchale%d" % i, i)
parts.append(join([cyl(1.0, 1.0, (0, 0, 0.5), RINDET, 7, r2=0.8)], "BonsaiStamm"))
o = [ico(0.5, (0, 0, 0), LAUBT, 1, (1, 0.9, 0.42))]
for a in range(5):
    o.append(ico(0.27, (math.cos(a * 1.257) * 0.36, math.sin(a * 1.257) * 0.33, 0.03 + 0.04 * (a % 2)), LAUBT, 1, (1, 1, 0.62)))
parts.append(join(o, "BonsaiLaub"))
o = []
for a in range(7):  # Kiefer: spitze Nadelpolster
    o.append(cyl(0.2, 0.34, (math.cos(a * 1.047) * (0.32 if a < 6 else 0), math.sin(a * 1.047) * (0.3 if a < 6 else 0), 0.05 if a < 6 else 0.12), LAUBT, 6, r2=0.02))
parts.append(join(o, "BonsaiNadel"))

# ---------------------------------------------------------------- Buchpult: schräges Pult mit offenem Buch (Einband färbt das Spiel um)
EIN = mat("EinbandTint", (1, 1, 1)); PAP2 = mat("PapierDunkel", (0.86, 0.78, 0.6)); BANDL = mat("Lesebandtuch", (0.85, 0.3, 0.2))
p = [box((0.6, 0.5, 0.1), (0, 0, 0.05), WD, 0.02), box((0.2, 0.18, 0.85), (0, 0, 0.5), WM, 0.02), box((0.34, 0.3, 0.08), (0, 0, 0.9), WD)]
parts.append(join(p + [box((1.06, 0.74, 0.07), (0, 0.02, 1.02), WL, 0.01, rot=(-0.35, 0, 0)), box((1.06, 0.06, 0.09), (0, 0.36, 0.93), WD, 0.0, rot=(-0.35, 0, 0))], "BuchPult"))
# Buch liegt flach, Ursprung Mitte unten; das Spiel kippt es
o = [box((0.94, 0.62, 0.03), (0, 0, 0.015), EIN), box((0.05, 0.62, 0.045), (0, 0, 0.022), EIN)]
for s in (-1, 1):
    o += [box((0.42, 0.55, 0.05), (0.22 * s, 0, 0.055), PAP2, rot=(0, 0.05 * s, 0)), box((0.415, 0.54, 0.012), (0.22 * s, 0, 0.085), PAP, rot=(0, 0.05 * s, 0))]
o.append(box((0.03, 0.2, 0.008), (0.03, 0.36, 0.05), BANDL))
parts.append(join(o, "AlbumBuch"))

# ---------------------------------------------------------------- Wiesenblumen: billige Büschel. UV sagt dem Shader, was Blüte ist (Materialname)
GR = mat("Halm", (0.36, 0.58, 0.22)); BL = mat("Bluete", (1, 1, 1)); MI = mat("BlueteMitte", (1.0, 0.8, 0.2))
def dreieck(pts, m):
    me = bpy.data.meshes.new("d"); o = bpy.data.objects.new("d", me); bpy.context.scene.collection.objects.link(o)
    me.from_pydata([v for v in pts], [], [tuple(range(i, i + 3)) for i in range(0, len(pts), 3)]); me.update()
    return __import__("lib")._finish(o, m)
def halm(x, y, h, b, dx=0.0, dy=0.0):
    return [(x - b, y, 0), (x + b, y, 0), (x + dx, y + dy, h)]
def bluete_flach(x, y, z, r, n=5, kipp=0.25):  # Margerite / Mohn: flacher Fächer, nach vorn gekippt
    out = []
    for k in range(n):
        a, b = k * math.tau / n, (k + 1) * math.tau / n
        out += [(x, y, z - r * 0.25), (x + math.cos(a) * r, y + math.sin(a) * r, z + math.sin(a) * r * kipp), (x + math.cos(b) * r, y + math.sin(b) * r, z + math.sin(b) * r * kipp)]
    return out
def buschel(name, art):
    random.seed(len(name) * 7 + art)
    g, b, m = [], [], []
    for i in range(6 if art < 2 else 7):
        a = i * 2.4; rr = 0.12 + 0.3 * math.sqrt(i / 6.0)
        x, y = math.cos(a) * rr, math.sin(a) * rr
        h = random.uniform(0.32, 0.62) * (1.0 if art < 2 else 1.1)
        g += halm(x, y, h, 0.016)
        g += [(x, y - 0.016, 0), (x, y + 0.016, 0), (x, y, h)]
        if art == 0:    # Margerite
            b += bluete_flach(x, y, h + 0.02, 0.13, 6); m += bluete_flach(x, y, h + 0.055, 0.045, 3, 0.0)
        elif art == 1:  # Tulpe: Kelch aus vier Dreiecken
            for k in range(4):
                c, d = k * math.tau / 4, (k + 1) * math.tau / 4
                b += [(x, y, h - 0.04), (x + math.cos(c) * 0.09, y + math.sin(c) * 0.09, h + 0.15), (x + math.cos(d) * 0.09, y + math.sin(d) * 0.09, h + 0.09)]
        else:           # Lavendel: schmale Rispe
            for k in range(3):
                z = h - 0.16 + k * 0.1; r = 0.055 - k * 0.012
                b += [(x - r, y - r, z), (x + r, y, z), (x, y, z + 0.15), (x + r, y, z), (x - r, y + r, z), (x, y, z + 0.15)]
    for i in range(7):  # Gras dazwischen
        a = i * 0.9; g += halm(math.cos(a) * 0.3, math.sin(a) * 0.3, random.uniform(0.2, 0.42), 0.03, math.cos(a) * 0.1, math.sin(a) * 0.1)
    objs = [dreieck(g, GR), dreieck(b, BL)] + ([dreieck(m, MI)] if m else [])
    parts.append(join(objs, name))
for i in range(3): buschel("Wiese%d" % i, i)

# ---------------------------------------------------------------- Morgenrot-Holz (Scheit) und kleine Quest-Dinge
MR = mat("Glut", (1.0, 0.52, 0.42), emit=(1.0, 0.42, 0.3)); MR2 = mat("Stirnholz", (1.0, 0.78, 0.6))
holz = join([cyl(0.2, 0.9, (0, 0, 0.2), mat("RindeMorgen", (0.6, 0.3, 0.3)), 8, rot=(0, math.pi / 2, 0)), cyl(0.17, 0.92, (0, 0, 0.2), MR2, 8, rot=(0, math.pi / 2, 0)),
             box((0.6, 0.05, 0.04), (0, 0.12, 0.36), MR, rot=(0.5, 0, 0)), box((0.4, 0.05, 0.04), (0.1, -0.1, 0.37), MR, rot=(-0.4, 0, 0))], "MorgenHolz")
parts.append(holz)
parts.append(join([ico(0.34, (0, 0, 0.0), mat("Erdhaufen", (0.38, 0.26, 0.16)), 1, (1, 1, 0.35))], "Erdhaufen"))
BLAU = mat("StoffBlau", (0.25, 0.42, 0.75)); GELB = mat("StoffGelb", (0.95, 0.78, 0.25)); ROT = mat("StoffRot", (0.85, 0.25, 0.2)); WEI = mat("StoffWeiss", (0.93, 0.91, 0.85)); GRN = mat("StoffGruen", (0.3, 0.55, 0.28))
parts.append(join([cyl(0.04, 1.7, (0, 0, 0.85), WD, 6), box((0.03, 0.62, 0.4), (0, 0.33, 1.48), ROT), box((0.035, 0.62, 0.1), (0, 0.33, 1.48), WEI)], "Rennfahne"))
parts.append(join([box((0.5, 0.36, 0.3), (0, 0, 0.17), WL, 0.02), box((0.54, 0.4, 0.05), (0, 0, 0.33), WD), box((0.08, 0.4, 0.31), (0, 0, 0.18), GELB), box((0.3, 0.03, 0.04), (0, 0, 0.42), WD)], "Kistchen"))
parts.append(join([box((0.34, 0.03, 0.44), (0, 0, 0.03), PAP, rot=(math.pi / 2, 0, 0.3)), box((0.2, 0.012, 0.03), (0, 0.1, 0.05), BLK, rot=(math.pi / 2, 0, 0.3)), box((0.24, 0.012, 0.02), (0.02, 0, 0.05), BLK, rot=(math.pi / 2, 0, 0.3))], "Zettel"))
parts.append(join([cyl(0.05, 1.0, (0, 0, 0.5), WD, 6), box((0.34, 0.3, 0.3), (0, 0, 1.15), WL, 0.01), box((0.5, 0.44, 0.05), (0, 0, 1.33), DACH), cyl(0.06, 0.03, (0, 0.155, 1.17), BLK, 8, rot=(math.pi / 2, 0, 0))], "Vogelhaus"))
parts.append(join([cyl(0.05, 1.1, (0, 0, 0.55), WD, 6), box((0.8, 0.05, 0.36), (0, 0.04, 1.05), WL, 0.01, rot=(0, 0.04, 0)), box((0.5, 0.02, 0.05), (0, 0.075, 1.1), BLK), box((0.36, 0.02, 0.05), (-0.05, 0.075, 1.0), BLK)], "Hinweisschild"))
parts.append(join([cyl(0.04, 0.9, (0, 0, 0.45), WD, 6), box((0.2, 0.2, 0.26), (0, 0, 1.0), mat("Lampenglas", (1.0, 0.85, 0.45), emit=(1.0, 0.7, 0.25))), box((0.26, 0.26, 0.05), (0, 0, 1.16), EISEN), box((0.24, 0.24, 0.04), (0, 0, 0.86), EISEN)], "Laternchen"))
parts.append(join([box((0.36, 0.36, 0.1), (0, 0, 0.05), BLAU, 0.04), box((0.42, 0.14, 0.05), (0, 0.2, 0.04), BLAU, 0.02)], "Muetze"))
parts.append(join([ico(0.16, (0, 0, 0.16), WEI, 1, (0.85, 0.85, 1.15)), cyl(0.3, 0.12, (0, 0, 0.05), mat("StrohNest", (0.75, 0.6, 0.3)), 9, r2=0.34), ico(0.14, (0.14, 0.08, 0.15), WEI, 1, (0.85, 0.85, 1.15))], "Nest"))
parts.append(join([box((0.4, 0.05, 0.14), (0, 0, 0.1), mat("MessingFloete", (0.9, 0.72, 0.3), 0.6, 0.4)), cyl(0.05, 0.42, (0, 0.03, 0.12), mat("Kupferrohr", (0.8, 0.45, 0.25), 0.6, 0.4), 6, rot=(0, math.pi / 2, 0))], "Mundharmonika"))
parts.append(join([ico(0.2, (0, 0, 0.12), mat("SteinGrau", (0.6, 0.62, 0.62)), 1, (1.2, 1, 0.6)), box((0.16, 0.015, 0.03), (0, 0.1, 0.21), mat("RuneSchrift", (0.4, 0.9, 0.95), emit=(0.3, 0.8, 0.9)), rot=(0.9, 0, 0))], "Runenstein"))
parts.append(join([cyl(0.2, 0.05, (0, 0, 0.1), mat("Trommelfell", (0.93, 0.86, 0.68)), 8), cyl(0.18, 0.28, (0, 0, -0.04 + 0.14), ROT, 8, r2=0.2), cyl(0.21, 0.04, (0, 0, 0.23), WD, 8)], "Trommel"))
LAM = mat("Lamawolle", (0.9, 0.84, 0.74))
parts.append(join([box((0.34, 0.6, 0.34), (0, 0, 0.5), LAM, 0.05), box((0.16, 0.18, 0.5), (0, 0.32, 0.8), LAM, 0.03, rot=(-0.2, 0, 0)), box((0.2, 0.32, 0.2), (0, 0.46, 1.05), LAM, 0.03)]
                  + [box((0.09, 0.09, 0.36), (sx * 0.11, sy * 0.2, 0.18), LAM) for sx in (-1, 1) for sy in (-1, 1)]
                  + [box((0.05, 0.05, 0.12), (sx * 0.07, 0.4, 1.2), LAM) for sx in (-1, 1)] + [box((0.03, 0.02, 0.04), (sx * 0.07, 0.625, 1.08), BLK) for sx in (-1, 1)] + [box((0.36, 0.3, 0.06), (0, 0, 0.69), ROT)], "Laemmchen"))

# ---------------------------------------------------------------- Zonen-Leute: 25 eigene Figuren
def far(n, c): return mat(n + "%02x%02x%02x" % tuple(int(v * 255) for v in c), c)
HAUT = [(0.95, 0.78, 0.62), (0.86, 0.64, 0.46), (0.66, 0.46, 0.32), (0.45, 0.3, 0.2)]
W = (0.92, 0.9, 0.84)
from figur_kit import *
from figur_kit import _schaedel
from mathutils import Vector
FRAUEN = {3, 5, 7, 8, 11, 13, 14, 19, 21, 24}
MIENEN = [("freundlich", "laecheln"), ("stolz", "stolz"), ("schlau", "schief"), ("freundlich", "grinsen")]


def zone_hut(hut, C, nr):
    """Kopfbedeckungen als Lofts und Hüllen (Oberkopf bei H + 0.24)."""
    if hut == "stroh":
        return hut_(0.36, 0.2, 0.18, C, oben=0.85)
    if hut == "kappe":
        return [loft_z([(H + 0.14, 0.25, 0.25, 0.25, -0.01), (H + 0.24, 0.24, 0.23, 0.24, -0.02), (H + 0.29, 0.14, 0.13, 0.14, -0.02)], C, 10),
                huelle([Vector((a * w, y, z)) for a in (-1, 1) for (w, y) in ((0.17, 0.18), (0.14, 0.36)) for z in (H + 0.14, H + 0.165)], C)]
    if hut == "muetze":
        return muetze(C, C, far("Stoff", W))
    if hut == "tuch":
        return [loft_z([(H + 0.12, 0.242, 0.232, 0.245, 0.0), (H + 0.2, 0.228, 0.218, 0.238, -0.01), (H + 0.265, 0.13, 0.12, 0.14, -0.02)], C, 12),
                kugel((0, -0.24, H + 0.1), 0.06, C, 1.2, 0.8, 0.9)]
    if hut == "zylinder":
        return hut_(0.3, 0.17, 0.34, C, band=far("Stoff", (0.8, 0.2, 0.2)), oben=1.08)
    if hut == "spitz":
        return [loft_z([(H + 0.17, 0.33, 0.33, 0.33, 0.0), (H + 0.2, 0.32, 0.32, 0.32, 0.0)], C, 10),
                loft_z([(H + 0.18, 0.21, 0.21, 0.21, 0.0), (H + 0.45, 0.11, 0.11, 0.11, -0.04), (H + 0.68, 0.015, 0.015, 0.015, -0.1)], C, 8)]
    if hut == "helm":
        return [loft_z([(H + 0.15, 0.27, 0.27, 0.27, 0.0), (H + 0.28, 0.26, 0.25, 0.26, -0.01), (H + 0.38, 0.17, 0.16, 0.17, -0.01)], C, 10),
                loft_z([(H + 0.14, 0.3, 0.3, 0.3, 0.0), (H + 0.17, 0.3, 0.3, 0.3, 0.0)], C, 10),
                cyl(0.06, 0.06, (0, 0.28, H + 0.25), mat("Lampenglas", (1.0, 0.85, 0.45)), 8, rot=(math.pi / 2, 0, 0))]
    if hut == "kapuze":  # Kapuze: Hülle um Hinterkopf und Seiten, Gesicht frei, Zipfel hinten
        pts = [p for p in (Vector((v.x * 1.18, v.y * 1.15 - 0.02, v.z + 0.02)) for v in _schaedel(1.0, H - 0.25, 1.0)) if p.y < 0.12]
        return [huelle(pts + [Vector((0, -0.2, H + 0.34)), Vector((0, -0.28, H - 0.3))], C)]
    if hut == "blume":
        return [kugel((0.12 + 0.05 * math.cos(w), 0.08, H + 0.22 + 0.05 * math.sin(w)), 0.035, C, 1, 0.5, 1) for w in (0, 1.26, 2.51, 3.77, 5.03)] + [
            kugel((0.12, 0.1, H + 0.22), 0.025, far("Stoff", (1.0, 0.85, 0.3)))]
    if hut == "krone":
        o = [loft_z([(H + 0.17, 0.2, 0.2, 0.2, 0.0), (H + 0.26, 0.2, 0.2, 0.2, 0.0)], C, 10)]
        for w in (0.4, 1.65, 2.9, 4.15, 5.4):
            c = Vector((0.18 * math.cos(w), 0.18 * math.sin(w), H + 0.26))
            o.append(huelle([c + Vector((0.04 * math.sin(w), -0.04 * math.cos(w), 0)), c - Vector((0.04 * math.sin(w), -0.04 * math.cos(w), 0)), c + Vector((0, 0, 0.1))], C))
        return o
    return []


hut_ = hut


def zone_figur(nr, haut, hemd, hose, hut, hutc, haar=None, extra=(), g=1.0, breit=1.0):
    """Zonen-Person auf dem Figuren-Baukasten; g = Größe, breit = Statur. Arm (rechts) eigenes Teil mit Ursprung Schulter."""
    Hm = far("Haut", HAUT[haut]); S = far("Stoff", hemd); J = far("Hose", hose); C = far("Hut", hutc)
    HA = far("Haar", haar) if haar else None
    frau = nr in FRAUEN
    rock = S if "rock" in extra else None
    b = breit
    f = Figur(0.82 * g, schulter=(0.28 if frau else 0.32) * b, brust=(0.29 if frau else 0.33) * b, taille=(0.24 if frau else 0.29) * b,
              huefte=(0.28 if frau else 0.27) * b, busen=0.05 if frau else 0.0, bauch=0.05 if b > 1.15 else 0.0, arm=0.95 * b ** 0.5)
    beine(f, J, kurz=Hm if rock else None)
    rumpf(f, S, J, rock=rock)
    arme(f, S, Hm, "gekrempelt" if nr % 2 else "lang")
    blick, mund = MIENEN[nr % 4]
    bedeckt = hut in ("muetze", "helm", "kapuze", "tuch", "kappe")
    stil = "zopf" if "zopf" in extra else ("muetze" if bedeckt else ("lang" if frau else "kurz"))
    bart = "voll" if "bart" in extra and g >= 1.05 else ("kurz" if "bart" in extra else ("schnauzer" if "schnauz" in extra else None))
    kopf(f, Hm, haar=HA, haarstil=stil, bart=HA or far("Haar", W), bartstil=bart, blick=blick, mund="keiner" if bart == "voll" else mund,
         frau=frau, wangen=frau, alt=haar == GRAU, jung=0.6 if nr in (3, 18) else 0.0)
    f.add("Head", *zone_hut(hut, C, nr))
    if "brille" in extra:
        f.add("Head", *brille(mat("Glas", (0.75, 0.88, 0.95)), BLK, f.kopf_obj))
    if "schal" in extra:
        T = far("Tuch", hutc)
        f.add("Torso", loft_z([(1.18, 0.2, 0.19, 0.17, 0.0), (1.3, 0.18, 0.17, 0.15, 0.0)], T, 10),
              keil((0.1, 0.04, 0.3), (0.1, 0.2, 1.06), T, (0.9, 1.0)))
    if "schuerze" in extra:
        f.add("Torso", schale(f, far("Schuerze", W), 0.4 if rock else 0.5, 1.08, 0.025, bogen=VORN, n=6))
    if "latz" in extra:
        f.add("Torso", schale(f, J, 0.6, 1.0, 0.02, bogen=VORN, n=6), *traeger(f, J, 0.13, 0.96, 1.24, 0.06))
    if "rucksack" in extra:
        f.add("Torso", loft_z([(0.75, 0.2, 0.08, 0.14, -0.3), (1.0, 0.22, 0.09, 0.16, -0.31), (1.2, 0.18, 0.08, 0.13, -0.3)], far("Leder", (0.5, 0.33, 0.18)), 8),
              loft_pfad([((-0.22, -0.3, 1.27), 0.08, 0.08), ((0.22, -0.3, 1.27), 0.08, 0.08)], far("Decke", hutc), 7))
    if "umhang" in extra:
        f.add("Torso", loft_z(rumpf_bei(f, 0.3, 1.26, 0.05), far("Tuch", hutc), 10, bogen=(math.pi + 0.25, 2 * math.pi - 0.25)))
    t = f.fertig({"Torso": "Zone%d" % nr, "ArmR": "Zone%dArm" % nr})
    parts.extend([t["Torso"], t["ArmR"]])

BR = (0.42, 0.25, 0.12); GRAU = (0.78, 0.78, 0.76); SW = (0.12, 0.1, 0.1); ROTH = (0.75, 0.32, 0.12); BLO = (0.9, 0.75, 0.4)
F = [
 (1, (0.35, 0.6, 0.3), (0.45, 0.35, 0.22), "stroh", (0.88, 0.75, 0.42), SW, ("schnauz",), 0.95, 1.0),            # Bambusflechter Hiro
 (0, (0.7, 0.2, 0.18), (0.25, 0.35, 0.55), "muetze", (0.2, 0.42, 0.3), ROTH, ("bart", "latz"), 1.05, 1.15),        # Zapfensammler Knut
 (2, (0.55, 0.75, 0.4), (0.35, 0.3, 0.2), "blume", (1.0, 0.6, 0.7), SW, ("zopf", "rock"), 0.8, 0.9),               # Farn-Mädchen Fina
 (1, (0.9, 0.55, 0.2), (0.3, 0.3, 0.32), "kappe", (0.2, 0.2, 0.22), BR, ("latz",), 1.0, 1.1),                        # Gummimacher Gero
 (3, (0.95, 0.82, 0.3), (0.35, 0.5, 0.3), "tuch", (0.95, 0.45, 0.2), SW, ("schuerze", "rock"), 1.0, 1.15),          # Köchin Ama
 (2, (0.8, 0.62, 0.42), (0.5, 0.28, 0.18), "stroh", (0.62, 0.42, 0.22), GRAU, ("bart",), 1.05, 1.0),                # Bootsbauer Tamo
 (0, (0.55, 0.6, 0.68), (0.35, 0.38, 0.45), "kapuze", (0.42, 0.48, 0.56), GRAU, ("umhang",), 1.0, 0.95),             # Nebelwanderin Nele
 (1, (0.85, 0.5, 0.75), (0.45, 0.35, 0.5), "stroh", (0.95, 0.9, 0.75), BR, ("brille", "rock"), 0.95, 0.95),         # Botanikerin Odette
 (2, (0.55, 0.2, 0.15), (0.3, 0.22, 0.18), "zylinder", (0.2, 0.12, 0.12), SW, ("schnauz",), 1.1, 0.95),              # Geigenbauer Marlo
 (1, (0.4, 0.5, 0.32), (0.3, 0.35, 0.25), "kappe", (0.55, 0.5, 0.25), GRAU, ("bart", "rucksack"), 0.95, 1.2),       # Froschforscher Quirin
 (3, (0.25, 0.6, 0.35), (0.55, 0.42, 0.25), "tuch", (0.85, 0.3, 0.2), SW, ("rucksack",), 1.0, 0.9),                  # Kletterin Liana
 (0, (0.25, 0.25, 0.3), (0.2, 0.2, 0.22), "helm", (0.6, 0.62, 0.65), SW, ("bart",), 0.8, 1.25),                      # Steinmetz Ebbo
 (1, (0.75, 0.3, 0.25), (0.3, 0.28, 0.25), "stroh", (0.7, 0.65, 0.4), SW, ("schal", "rucksack"), 1.05, 0.95),       # Brückenwächterin Suri
 (0, (0.85, 0.42, 0.15), (0.45, 0.3, 0.2), "muetze", (0.7, 0.2, 0.12), ROTH, ("schal", "zopf"), 0.95, 1.0),         # Ahorn-Siederin Ronja
 (3, (0.3, 0.55, 0.65), (0.75, 0.68, 0.5), "stroh", (0.9, 0.82, 0.55), GRAU, ("bart",), 1.0, 1.05),                  # Krabbenfischer Jono
 (2, (0.85, 0.35, 0.15), (0.25, 0.2, 0.2), "helm", (0.85, 0.65, 0.2), SW, ("brille",), 1.0, 1.0),                    # Vulkanforscher Ignaz
 (0, (0.5, 0.5, 0.5), (0.35, 0.33, 0.33), "kapuze", (0.32, 0.3, 0.32), GRAU, ("umhang", "bart"), 1.05, 1.0),        # Köhler Asko
 (1, (0.4, 0.7, 0.85), (0.35, 0.42, 0.6), "helm", (0.35, 0.6, 0.85), BLO, ("latz",), 0.85, 1.1),                     # Kristallsucher Klirr
 (2, (0.35, 0.3, 0.6), (0.25, 0.22, 0.4), "spitz", (0.45, 0.35, 0.75), GRAU, ("umhang", "rock"), 0.95, 1.05),       # Pilzhexe Morcha
 (0, (0.85, 0.9, 0.9), (0.55, 0.62, 0.65), "kapuze", (0.8, 0.86, 0.88), BLO, ("schal",), 1.1, 0.9),                  # Wolkenhirte Loris
 (1, (1.0, 0.72, 0.82), (0.7, 0.35, 0.45), "blume", (1.0, 0.85, 0.9), SW, ("rock", "zopf"), 1.0, 0.9),               # Teemeisterin Sakiko
 (2, (0.92, 0.75, 0.25), (0.55, 0.38, 0.15), "krone", (1.0, 0.82, 0.25), GRAU, ("umhang", "schnauz"), 1.0, 1.25),   # Schatzmeister Aurel
 (3, (0.22, 0.26, 0.5), (0.15, 0.16, 0.3), "spitz", (0.2, 0.24, 0.55), GRAU, ("bart", "umhang"), 1.05, 0.95),        # Sterngucker Astor
 (0, (0.75, 0.85, 0.98), (0.5, 0.55, 0.75), "blume", (0.6, 0.95, 0.9), (0.7, 0.75, 0.95), ("rock", "schal"), 1.0, 0.9),  # Glasharfenspielerin Viola
 (3, (0.5, 0.35, 0.55), (0.35, 0.25, 0.35), "kapuze", (0.42, 0.28, 0.5), GRAU, ("bart", "umhang"), 0.9, 1.1),        # Uralte Hüterin/Hüter Oru
]
for i, f in enumerate(F):
    zone_figur(i + 1, f[0], f[1], f[2], f[3], f[4], f[5], f[6], f[7], f[8])

export(os.path.join(M, "natur.glb"))
if "--icon" in sys.argv:
    render_icon(os.path.join(M, "..", "icons", "item_morgenholz.png"), [holz], 128)
print("OK", len(parts), sum(len(o.data.polygons) for o in parts))
