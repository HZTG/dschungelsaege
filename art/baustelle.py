# Update 149: Baustellen im Camp (baustellen.gd). Absperrung, Bautafel, Gerüst, Start-Sägebock, Baumeister-Sachen
# und die Anbauten, mit denen eine Station bei jedem Ausbau größer wird (je Station eigene Bauart und Farbe).
import os, sys, math, random
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D)
from lib import *
from bau_kit import *
from math import pi, sin, cos

reset()
HOLZ = mat("BsHolz", (0.62, 0.42, 0.24)); DUNKEL = mat("BsDunkel", (0.38, 0.24, 0.13)); HELL = mat("BsHell", (0.84, 0.66, 0.42))
PAPIER = mat("BsPapier", (0.96, 0.9, 0.76)); ROT = mat("BsRot", (0.83, 0.22, 0.17)); WEISS = mat("BsWeiss", (0.95, 0.93, 0.88))
SEIL = mat("BsSeil", (0.82, 0.68, 0.42)); EISEN = mat("BsEisen", (0.4, 0.42, 0.46)); GELB = mat("BsGelb", (0.97, 0.76, 0.15))
GOLD = mat("BsGold", (1.0, 0.78, 0.25), metal=0.3); GLUT = mat("BsGlut", (1.0, 0.72, 0.3), emit=(1.0, 0.6, 0.2)); GRUEN = mat("BsGruen", (0.3, 0.55, 0.28))
FELS = mat("BsFels", (0.5, 0.5, 0.54))
out = {}

def fertig(name, o):
    out[name] = join(o, name)

# Pflock mit Seilwicklung und rotem Kopf
fertig("Pflock", [cyl(0.09, 1.05, (0, 0, 0.5), HOLZ, 7, r2=0.075), cyl(0.1, 0.16, (0, 0, 1.05), ROT, 7, r2=0.06), cyl(0.12, 0.12, (0, 0, 0.78), SEIL, 7)])
# Seil, 1 m lang entlang X, mit Wimpeln
o = [cyl(0.03, 1.0, (0, 0, 0), SEIL, 5, rot=(0, pi / 2, 0))]
o.append(prism([(-0.13, 0.0), (0.13, 0.0), (0.0, -0.28)], 0.03, (0, 0, 0), ROT, plane="XZ"))
fertig("Seil", o)
# Update 159 (Adrian: "Bauplätze schöner"): Balken vom Grundriss (1 m entlang X) und eine Ecke mit Sandhaufen, Schaufel, Brettern und Kübelpflanze
fertig("Grundbalken", [box((1.02, 0.24, 0.16), (0, 0, 0.08), HELL, 0.03), box((0.06, 0.28, 0.2), (0.42, 0, 0.09), DUNKEL, 0.02)])
SAND = mat("SandBau", (0.95, 0.82, 0.54)); SAND2 = mat("SandBauTief", (0.84, 0.68, 0.42))
o = [cyl(0.95, 0.42, (-0.5, 0, 0.21), SAND2, 9, r2=0.62), cyl(0.62, 0.4, (-0.45, 0.05, 0.6), SAND, 8, r2=0.08), cyl(0.04, 1.35, (-0.1, 0.35, 1.0), DUNKEL, 6, rot=(0.25, 0.3, 0)), box((0.3, 0.05, 0.36), (-0.32, 0.18, 0.42), EISEN, 0.03, rot=(0.25, 0.3, 0)), box((0.26, 0.07, 0.07), (0.1, 0.52, 1.66), ROT, 0.02, rot=(0.25, 0.3, 0))]
for l in range(3):
    for i in range(3): o.append(box((0.24, 1.7 - 0.1 * ((i + l) % 3), 0.09), (0.85 + i * 0.27, 0, 0.12 + l * 0.11), HELL if (i + l) % 2 else HOLZ, 0.015))
o += [cyl(0.2, 0.34, (0.95, 0.35, 0.58), GELB, 10, r2=0.23), cyl(0.2, 0.03, (0.95, 0.35, 0.74), SAND, 10)]
fertig("BauEcke", o)
# Bautafel: zwei krumme Pfosten, Papier-Bauplan, kleines Dach, Hammer oben
o = [cyl(0.09, 2.5, (-1.25, 0, 1.25), DUNKEL, 7, r2=0.075), cyl(0.09, 2.5, (1.25, 0, 1.25), DUNKEL, 7, r2=0.075)]
for i, z in enumerate((1.05, 1.42, 1.79, 2.16)):
    o.append(box((2.5 + (i % 2) * 0.12, 0.09, 0.355), (0.02 * (-1) ** i, 0.03, z), HOLZ if i % 2 else HELL, 0.02))
o.append(box((2.22, 0.02, 1.22), (0, 0.09, 1.6), PAPIER))
o += dach(2.9, [(0.42, 2.42), (0.0, 2.72)], ROT, mat("BsRot2", (0.68, 0.16, 0.13)), DUNKEL, dick=0.07, reihe=0.3, seed=4)
o += [cyl(0.05, 0.7, (0, 0.3, 2.95), HELL, 6, rot=(0, 0.6, 0)), box((0.42, 0.18, 0.2), (0.21, 0.3, 3.24), EISEN, 0.03, rot=(0, 0.6, 0))]
fertig("Bautafel", o)
# Gerüst-Feld 2,4 breit, 2,1 hoch, 0,9 tief: runde Stangen, Bohlen, Strebe, Seilknoten
o = []
for x in (-1.2, 1.2):
    for y in (-0.4, 0.4):
        o.append(cyl(0.065, 2.25, (x, y, 1.1), HOLZ, 6))
        o.append(cyl(0.1, 0.12, (x, y, 2.0), SEIL, 6))
    o.append(cyl(0.05, 1.1, (x, 0, 1.95), DUNKEL, 6, rot=(pi / 2, 0, 0)))
for i, y in enumerate((-0.27, 0.0, 0.27)):
    o.append(box((2.7 - 0.12 * (i % 2), 0.25, 0.07), (0.03 * i, y, 2.05 + 0.01 * i), HELL if i % 2 else HOLZ, 0.015))
o.append(cyl(0.045, 3.1, (0, 0.44, 1.05), DUNKEL, 6, rot=(0, math.atan2(2.4, 1.9), 0)))
o.append(cyl(0.045, 2.7, (0, 0.44, 2.75 - 1.9), DUNKEL, 6, rot=(0, pi / 2, 0)))
fertig("Geruest", o)
o = [cyl(0.045, 2.5, (s * 0.24, 0, 1.2), HOLZ, 6) for s in (-1, 1)] + [cyl(0.035, 0.52, (0, 0, 0.25 + i * 0.32), HELL, 6, rot=(0, pi / 2, 0)) for i in range(7)]
fertig("Leiter", o)
# Baumaterial: Bretterstapel, Stämme, Eimer, Säge
rnd = random.Random(3); o = []
for l in range(4):
    for i in range(4):
        o.append(box((2.1 - rnd.uniform(0, 0.2), 0.26, 0.09), (rnd.uniform(-0.06, 0.06), -0.42 + i * 0.28, 0.16 + l * 0.11), rnd.choice((HELL, HOLZ)), 0.012, rot=(0, 0, rnd.uniform(-0.03, 0.03))))
o += [cyl(0.09, 1.2, (s * 0.7, 0, 0.06), DUNKEL, 6, rot=(pi / 2, 0, 0)) for s in (-1, 1)]
for i in range(3):
    o.append(cyl(0.17, 1.9, (0.0, 0.85 + (i % 2) * 0.32 if i < 2 else 1.02, 0.17 if i < 2 else 0.45), DUNKEL, 8, rot=(0, pi / 2, 0)))
    o.append(cyl(0.13, 1.92, (0.0, 0.85 + (i % 2) * 0.32 if i < 2 else 1.02, 0.17 if i < 2 else 0.45), HELL, 8, rot=(0, pi / 2, 0)))
o += [cyl(0.16, 0.3, (1.35, 0.1, 0.15), EISEN, 9, r2=0.2), cyl(0.17, 0.03, (1.35, 0.1, 0.28), FELS, 9)]
fertig("Baumaterial", o)
# Start-Sägebock: hier verkauft man, solange die Sägemühle noch nicht steht
o = []
for x in (-0.75, 0.75):
    for s in (-1, 1):
        o.append(cyl(0.07, 1.5, (x, s * 0.02, 0.62), DUNKEL, 6, rot=(s * 0.62, 0, 0)))
o += [cyl(0.24, 2.5, (0, 0, 1.12), DUNKEL, 9, rot=(0, pi / 2, 0)), cyl(0.2, 2.53, (0, 0, 1.12), HELL, 9, rot=(0, pi / 2, 0))]
o += [box((0.03, 1.5, 0.22), (0.35, 0.1, 1.38), EISEN, rot=(0.12, 0, 0)), cyl(0.05, 0.5, (0.35, 0.92, 1.5), ROT, 6), cyl(0.05, 0.5, (0.35, -0.72, 1.32), ROT, 6)]
for x, y in ((2.0, 0.7), (3.7, 0.7), (2.0, -0.7), (3.7, -0.7)):  # kleiner Kassenstand mit Stoffdach
    o.append(cyl(0.06, 2.2 if y < 0 else 1.95, (x, y, 1.1 if y < 0 else 0.97), HOLZ, 6))
for i in range(7):
    o.append(box((0.29, 1.95, 0.05), (1.98 + i * 0.29, 0.06, 2.1), ROT if i % 2 == 0 else WEISS, rot=(-0.16, 0, 0)))
    o.append(prism([(-0.14, 0), (0.14, 0), (0, -0.2)], 0.04, (1.98 + i * 0.29, 1.02, 1.94), ROT if i % 2 == 0 else WEISS, plane="XZ"))
o += [box((1.9, 0.5, 0.1), (2.85, 0.62, 0.98), HELL, 0.03), box((1.75, 0.08, 0.85), (2.85, 0.8, 0.5), HOLZ, 0.02), box((0.5, 0.34, 0.26), (2.45, 0.6, 1.16), GRUEN, 0.03),
      box((0.52, 0.36, 0.05), (2.45, 0.6, 1.3), GOLD, 0.01)] + [cyl(0.09, 0.03, (3.2 + 0.05 * i, 0.62, 1.05 + 0.032 * i), GOLD, 9) for i in range(5)]
for i, (x, y) in enumerate(((-1.7, -0.5), (-1.9, 0.2), (-1.55, 0.75))):
    o += [cyl(0.24, 0.42, (x, y, 0.21), DUNKEL, 9), cyl(0.2, 0.44, (x, y, 0.21), HELL, 9)]
fertig("Saegebock", o)
# Hammer (Griff am Ursprung, Kopf oben) und Bauhelm
fertig("Hammer", [cyl(0.035, 0.6, (0, 0, 0.18), HELL, 6), box((0.13, 0.32, 0.14), (0, 0, 0.5), EISEN, 0.02), box((0.15, 0.1, 0.16), (0, 0.16, 0.5), EISEN, 0.01)])
fertig("Bauhelm", [ico(0.33, (0, 0, 0.02), GELB, 2, scale=(1, 1.08, 0.72)), cyl(0.38, 0.05, (0, 0.05, -0.02), GELB, 12), box((0.09, 0.66, 0.08), (0, 0, 0.23), GELB, 0.03), box((0.2, 0.03, 0.14), (0, 0.33, 0.1), ROT, 0.01)])

# ---------------------------------------------------------------- Anbauten: Stufe 2 Dach, 3 Stockwerk, 4 Turm, 5 Krone
def kegeldach(r, z, h, m, m2, n=8, x=0, y=0):
    o = [cyl(r, h * 0.42, (x, y, z + h * 0.2), m, n, r2=r * 0.56), cyl(r * 0.62, h * 0.62, (x, y, z + h * 0.68), m2, n, r2=0.05), cyl(r * 1.06, 0.12, (x, y, z), m2, n)]
    return o

def kuppel(r, z, m, m2, x=0, y=0):
    return [ico(r, (x, y, z), m, 2, scale=(1, 1, 0.85)), cyl(r * 1.08, 0.16, (x, y, z), m2, 12), cyl(0.09, 0.5, (x, y, z + r * 0.95), m2, 6)]

def tonne(l, r, z, m, m2, x=0, y=0):
    o = []
    for i in range(7):
        w = pi * (i + 0.5) / 7
        o.append(box((l, r * 0.5, 0.12), (x, y + cos(w) * r, z + sin(w) * r * 0.8), m if i % 2 else m2, 0.02, rot=(math.atan2(cos(w) * 0.8, -sin(w)) , 0, 0)))
    for s in (-1, 1):
        o.append(prism([(cos(pi * k / 8) * r * 0.94, sin(pi * k / 8) * r * 0.76) for k in range(9)], 0.12, (x + s * l * 0.46, y, z), m2))
    return o

X0, X1, YV, YH = -3.15, 1.95, 1.05, -1.2      # Fläche des Ausbau-Platzes (Vorderseite +Y)
MX, B = (X0 + X1) / 2, X1 - X0

def pfosten(art, m, m2):
    o = []
    for x in (X0, X1):
        for y in (YV, YH):
            if art == "stein":
                o += [box((0.36, 0.36, 3.3), (x, y, 1.65), m, 0.05), box((0.48, 0.48, 0.3), (x, y, 0.15), m2, 0.04), box((0.46, 0.46, 0.18), (x, y, 3.2), m2, 0.04)]
            elif art == "rund":
                o += [cyl(0.17, 3.3, (x, y, 1.65), m, 9, r2=0.14), cyl(0.24, 0.24, (x, y, 0.12), m2, 9), cyl(0.22, 0.16, (x, y, 3.2), m2, 9)]
            else:
                o += [box((0.22, 0.22, 3.3), (x, y, 1.65), m, 0.03), box((0.62, 0.1, 0.12), (x + (0.28 if x < MX else -0.28), y, 2.9), m2, rot=(0, 0.8 if x < MX else -0.8, 0))]
    for y in (YV, YH):
        o.append(box((B + 0.5, 0.2, 0.24), (MX, y, 3.32), m2, 0.03))
    for x in (X0, X1):
        o.append(box((0.2, YV - YH + 0.4, 0.2), (x, (YV + YH) / 2, 3.34), m2, 0.03))
    return o

def bauen(st, f, wand, pf, holz2, dachart, turmart, krone):
    fa = mat("An" + st, f); fb = mat("An" + st + "2", tuple(c * 0.74 for c in f)); wa = mat("Wa" + st, wand); wb = mat("Wb" + st, tuple(c * 0.7 for c in wand))
    ym = (YV + YH) / 2
    # Stufe 2: Dach über dem Platz
    o = pfosten(pf, wb if pf == "stein" else DUNKEL, holz2)
    if dachart == "sattel":
        o += stell(dach(B + 0.8, [(1.65, 3.3), (0.0, 4.35)], fa, fb, holz2, dick=0.12, reihe=0.5, seed=len(st)), (MX, ym, 0))
    elif dachart == "tonne":
        o += tonne(B + 0.6, 1.4, 3.4, fa, fb, MX, ym)
    elif dachart == "stoff":
        n = 11
        for i in range(n):
            x = X0 - 0.2 + (B + 0.4) * (i + 0.5) / n
            for s in (-1, 1):
                o.append(box(((B + 0.4) / n, 1.62, 0.07), (x, ym + s * 0.76, 3.78), fa if i % 2 else WEISS, rot=(-s * 0.5, 0, 0)))
            o.append(cyl((B + 0.4) / n * 0.5, 0.08, (x, ym + 1.47, 3.36), fa if i % 2 else WEISS, 8, rot=(pi / 2, 0, 0)))
    else:  # flach mit Zinnen
        o.append(box((B + 0.7, YV - YH + 0.7, 0.24), (MX, ym, 3.5), fa, 0.04))
        for i in range(8):
            for y in (YV + 0.25, YH - 0.25):
                o.append(box((0.38, 0.2, 0.34), (X0 - 0.15 + i * (B + 0.3) / 7, y, 3.78), fb, 0.04))
    fertig("An_%s2" % st, o)
    # Stufe 3: Stockwerk obendrauf
    z0, z1, bx, by = 3.5, 5.55, 3.5, 1.85
    o = [box((bx, by, z1 - z0), (MX, ym, (z0 + z1) / 2), wa, 0.04)]
    if pf == "stein":
        rnd = random.Random(len(st))
        for i in range(16):
            o.append(box((rnd.uniform(0.35, 0.6), 0.08, 0.2), (MX + rnd.uniform(-0.45, 0.45) * bx, ym + by / 2 + 0.02, rnd.uniform(z0 + 0.95, z1 - 0.1)), wb, 0.02))
    else:
        for x in (-0.5, -0.17, 0.17, 0.5):
            o.append(box((0.14, by + 0.1, z1 - z0), (MX + x * bx, ym, (z0 + z1) / 2), holz2, 0.02))
    o += [box((bx + 0.3, by + 0.3, 0.18), (MX, ym, z), holz2, 0.03) for z in (z0 + 0.7, z1)]
    for x in (-0.33, 0.0, 0.33):
        o += stell(fenster(0.52, 0.72, holz2, GLUT, laden=fa if dachart != "flach" else None), (MX + x * bx, ym + by / 2 + 0.04, 4.85))
    if dachart == "sattel":
        o += stell(dach(bx + 0.7, [(1.35, 5.5), (0.75, 6.0), (0.0, 7.0)], fa, fb, holz2, dick=0.12, reihe=0.45, seed=7), (MX, ym, 0)) + stell([giebel([(1.35, 5.5), (0.75, 6.0), (0.0, 7.0)], s * bx * 0.49, wa) for s in (-1, 1)], (MX, ym, 0))
    elif dachart == "tonne":
        o += tonne(bx + 0.4, 1.12, 5.6, fa, fb, MX, ym)
    elif dachart == "stoff":
        o += [cyl(1.95, 1.9, (MX, ym, 6.55), fa, 8, r2=0.12), cyl(2.0, 0.14, (MX, ym, 5.62), WEISS, 8)]
        o[-2].scale = (1.1, 0.72, 1); o[-1].scale = (1.1, 0.72, 1)
    else:
        o.append(box((bx + 0.5, by + 0.5, 0.2), (MX, ym, 5.7), fa, 0.04))
        o += [box((0.36, 0.2, 0.36), (MX - bx / 2 + i * bx / 5, ym + s * (by / 2 + 0.12), 5.95), fb, 0.04) for i in range(6) for s in (-1, 1)]
    fertig("An_%s3" % st, o)
    # Stufe 4: Turm, bei jeder Station ein anderer
    tx, o = MX + 1.0, []
    if turmart == "schlot":
        o += [cyl(0.72, 5.0, (tx, ym, 7.0), wa, 8, r2=0.5)] + [cyl(0.7 - 0.05 * i, 0.18, (tx, ym, 6.6 + i * 0.9), fb, 8) for i in range(4)] + [cyl(0.4, 0.25, (tx, ym, 9.5), GLUT, 8), cyl(0.62, 0.35, (tx, ym, 9.3), fa, 8)]
        o += [box((0.14, 0.1, 0.8), (tx + cos(w) * 0.6, ym + sin(w) * 0.6, 7.6), GLUT, rot=(0, 0, w + pi / 2)) for w in (0.6, pi / 2, 2.5)]
    elif turmart == "muehle":
        o += [cyl(0.95, 3.2, (tx, ym, 7.1), wa, 8, r2=0.7)] + kegeldach(0.95, 8.7, 1.1, fa, fb, 8, tx, ym) + [cyl(0.12, 0.5, (tx, ym + 0.95, 8.1), EISEN, 8, rot=(pi / 2, 0, 0))]
        for i in range(4):
            w = pi / 4 + i * pi / 2
            o += [box((0.1, 0.07, 1.9), (tx + sin(w) * 0.95, ym + 1.15, 8.1 + cos(w) * 0.95), DUNKEL, rot=(0, w, 0)), box((0.42, 0.04, 1.35), (tx + sin(w) * 1.15 + cos(w) * 0.24, ym + 1.17, 8.1 + cos(w) * 1.15 - sin(w) * 0.24), WEISS, rot=(0, w, 0))]
    elif turmart == "glocke":
        o += [box((1.3, 1.3, 1.9), (tx, ym, 6.7), wa, 0.04)] + [box((0.16, 0.16, 1.3), (tx + a * 0.5, ym + b * 0.5, 8.2), holz2, 0.02) for a in (-1, 1) for b in (-1, 1)] + [cyl(0.42, 0.55, (tx, ym, 8.25), GOLD, 10, r2=0.18), ico(0.09, (tx, ym, 7.93), EISEN)]
        o += kegeldach(1.05, 8.85, 1.2, fa, fb, 4, tx, ym)
    elif turmart == "kuppel":
        o += [cyl(0.95, 1.9, (tx, ym, 6.7), wa, 10), cyl(1.05, 0.16, (tx, ym, 7.65), holz2, 10)] + [box((0.24, 0.08, 0.8), (tx + cos(w) * 0.92, ym + sin(w) * 0.92, 6.95), GLUT, rot=(0, 0, w + pi / 2)) for w in (0.7, pi / 2, 2.4)] + kuppel(0.98, 7.75, fa, fb, tx, ym)
    elif turmart == "ausguck":
        o += [cyl(0.11, 3.4, (tx + a * 0.5, ym + b * 0.5, 7.3), DUNKEL, 6, rot=(b * 0.06, -a * 0.06, 0)) for a in (-1, 1) for b in (-1, 1)] + [cyl(1.0, 0.16, (tx, ym, 8.4), holz2, 8), cyl(1.0, 0.1, (tx, ym, 9.0), HOLZ, 8)]
        o += [cyl(0.05, 1.5, (tx + cos(w) * 0.85, ym + sin(w) * 0.85, 9.0), DUNKEL, 5) for w in (0.4, 2.0, 3.5, 5.1)] + kegeldach(1.15, 9.75, 0.9, fa, fb, 8, tx, ym)
        o.pop(5)
    elif turmart == "schmal":
        o += [box((1.05, 1.05, 3.4), (tx, ym, 7.2), wa, 0.04, taper=(0.85, 0.85)), box((1.2, 1.2, 0.18), (tx, ym, 8.2), holz2, 0.03), cyl(0.36, 0.1, (tx, ym + 0.5, 7.7), WEISS, 12, rot=(pi / 2, 0, 0)), box((0.05, 0.05, 0.26), (tx, ym + 0.57, 7.8), DUNKEL), box((0.2, 0.05, 0.05), (tx + 0.08, ym + 0.57, 7.7), DUNKEL)]
        o += kegeldach(0.86, 8.95, 1.7, fa, fb, 4, tx, ym)
    else:  # treppe: drei Stufen wie ein Siegerpodest
        for i, (r, h) in enumerate(((1.0, 1.0), (0.74, 1.0), (0.48, 1.0))):
            o += [box((r * 2, r * 1.7, h), (tx, ym, 6.25 + i * 1.0), wa if i % 2 == 0 else fa, 0.05), box((r * 2 + 0.14, r * 1.7 + 0.14, 0.14), (tx, ym, 6.75 + i * 1.0), GOLD, 0.02)]
    fertig("An_%s4" % st, o)
    # Stufe 5: goldene Krone der Station und Fahnen am Dach
    h = {"schlot": 9.7, "muehle": 9.8, "glocke": 10.1, "kuppel": 9.0, "ausguck": 10.7, "schmal": 10.6, "treppe": 8.8}[turmart]
    o = []
    if krone == "amboss":
        o += [box((1.0, 0.3, 0.22), (tx, ym, h + 0.75), GOLD, 0.04), box((0.36, 0.26, 0.4), (tx, ym, h + 0.5), GOLD, 0.03), box((0.7, 0.34, 0.18), (tx, ym, h + 0.25), GOLD, 0.03), cyl(0.05, 0.6, (tx, ym, h), DUNKEL, 6)]
    elif krone == "blatt":
        o += [cyl(0.5, 0.07, (tx, ym, h + 0.7), GOLD, 14, rot=(pi / 2, 0, 0)), cyl(0.05, 0.6, (tx, ym, h), DUNKEL, 6)] + [box((0.16, 0.07, 0.16), (tx + cos(k * pi / 5) * 0.52, ym, h + 0.7 + sin(k * pi / 5) * 0.52), GOLD, rot=(0, -k * pi / 5 + 0.5, 0)) for k in range(10)]
    elif krone == "beutel":
        o += [ico(0.46, (tx, ym, h + 0.55), GOLD, 2, scale=(1, 0.75, 1.05)), box((0.6, 0.12, 0.3), (tx, ym + 0.32, h + 0.42), fb, 0.04), cyl(0.16, 0.16, (tx, ym, h + 1.05), fa, 8), cyl(0.05, 0.4, (tx, ym, h), DUNKEL, 6)]
    elif krone == "zahnrad":
        o += [cyl(0.42, 0.14, (tx, ym, h + 0.65), GOLD, 12, rot=(pi / 2, 0, 0)), cyl(0.16, 0.18, (tx, ym, h + 0.65), fb, 8, rot=(pi / 2, 0, 0)), cyl(0.05, 0.5, (tx, ym, h), DUNKEL, 6)] + [box((0.17, 0.14, 0.17), (tx + cos(k * pi / 4) * 0.47, ym, h + 0.65 + sin(k * pi / 4) * 0.47), GOLD, rot=(0, -k * pi / 4, 0)) for k in range(8)]
    elif krone == "hammer":
        o += [cyl(0.06, 1.0, (tx, ym, h + 0.4), DUNKEL, 6), box((0.85, 0.34, 0.36), (tx, ym, h + 0.95), GOLD, 0.05)]
    elif krone == "pfote":
        o += [ico(0.3, (tx, ym, h + 0.5), GOLD, 1, scale=(1.1, 0.5, 0.9)), cyl(0.05, 0.5, (tx, ym, h), DUNKEL, 6)] + [ico(0.12, (tx + a, ym, h + b), GOLD, 1, scale=(1, 0.6, 1.2)) for a, b in ((-0.34, 0.78), (-0.12, 0.93), (0.12, 0.93), (0.34, 0.78))]
    else:
        o += [cyl(0.2, 0.75, (tx, ym, h + 0.65), GOLD, 10, r2=0.46), cyl(0.07, 0.3, (tx, ym, h + 0.2), GOLD, 8), cyl(0.26, 0.1, (tx, ym, h + 0.03), GOLD, 10)] + [bogen(0.13, 0.2, 0.08, (tx + s * 0.42, ym, h + 0.7), GOLD, 7, von=(-pi / 2 if s > 0 else pi / 2), bis=(pi / 2 if s > 0 else 3 * pi / 2)) for s in (-1, 1)]
    for x in (X0 - 0.1, X1 + 0.1):  # Fahnen an den vorderen Pfosten
        o += [cyl(0.035, 1.5, (x, YV + 0.35, 4.1), DUNKEL, 5), prism([(0.03, 0.72), (0.75, 0.5), (0.03, 0.2)], 0.04, (x, YV + 0.35, 4.05), fa, plane="XZ"), ico(0.07, (x, YV + 0.35, 4.88), GOLD)]
    fertig("An_%s5" % st, o)

bauen("schmiede", (0.72, 0.24, 0.16), (0.34, 0.33, 0.38), "stein", EISEN, "flach", "schlot", "amboss")
bauen("rucksack", (0.9, 0.55, 0.18), (0.95, 0.86, 0.68), "holz", HOLZ, "stoff", "kuppel", "beutel")
bauen("muehle", (0.3, 0.55, 0.3), (0.93, 0.88, 0.76), "holz", DUNKEL, "sattel", "muehle", "blatt")
bauen("garage", (0.2, 0.55, 0.62), (0.7, 0.36, 0.26), "rund", EISEN, "tonne", "ausguck", "zahnrad")
bauen("werkbank", (0.24, 0.4, 0.72), (0.88, 0.74, 0.5), "holz", HOLZ, "sattel", "schmal", "hammer")
bauen("huette", (0.62, 0.78, 0.25), (0.66, 0.45, 0.28), "rund", DUNKEL, "stoff", "glocke", "pfote")
bauen("trophaeen", (0.55, 0.3, 0.68), (0.94, 0.92, 0.95), "stein", GOLD, "tonne", "treppe", "pokal")
export(os.path.join(D, "..", "models", "baustelle.glb"), list(out.values()))
if "--bild" in sys.argv:
    i = 0
    for st in ("schmiede", "rucksack", "muehle", "garage", "werkbank", "huette", "trophaeen"):
        render_icon("/tmp/claude-0/bs_%s.png" % st, [out["An_%s%d" % (st, n)] for n in (2, 3, 4, 5)], 380, cam_dir=(0.9, 1.6, 0.5), lens=50)
    for k in ("Bautafel", "Geruest", "Saegebock", "Baumaterial", "Bauhelm"):
        render_icon("/tmp/claude-0/bs_%s.png" % k, [out[k]], 380, cam_dir=(0.9, 1.6, 0.6), lens=50)
print("ok", sum(len(o.data.polygons) for o in out.values()))
