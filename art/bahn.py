# Update 172 Waldbahn: Dampflok, Tender, Personenwagen, Holzwagen, Gleis, Bahnsteig, Wasserturm, Baustellen-Schild (bahn.gd).
# Vorderseite = Blender +Y (Godot -Z), Ursprung am Boden in der Gleismitte. Schienen bei x +-0.55, Oberkante z 0.3.
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rund_kit import *
reset()
D = os.path.dirname(os.path.abspath(__file__))
WL = mat("WoodLight", (0.78, 0.56, 0.33)); WM = mat("WoodMid", (0.62, 0.41, 0.23)); WD = mat("WoodDark", (0.46, 0.3, 0.18))
RINDE = mat("BarkLog", (0.62, 0.43, 0.28)); STIRN = mat("StirnholzEnd", (0.9, 0.72, 0.45))
STEIN = mat("StoneLight", (0.68, 0.65, 0.59)); STEIND = mat("StoneDark", (0.46, 0.45, 0.45))
EISEN = mat("IronDark", (0.24, 0.24, 0.28), 0.4, 0.5); STAHL = mat("SteelRail", (0.66, 0.67, 0.7), 0.5, 0.4)
GOLD = mat("GoldKnauf", (1.0, 0.76, 0.24), 0.4, 0.4); KUPFER = mat("KupferRohr", (0.85, 0.47, 0.27), 0.4, 0.45)
LACK = mat("LackGruen", (0.16, 0.46, 0.3)); LACKD = mat("LackDunkel", (0.1, 0.31, 0.22)); ROT = mat("LackRot", (0.82, 0.22, 0.15)); CREME = mat("StoffCreme", (0.98, 0.92, 0.76))
TROT = mat("StoffRot", (0.86, 0.23, 0.18)); GELB = mat("StoffGelb", (1.0, 0.79, 0.22)); KOHLE = mat("Kohle", (0.13, 0.13, 0.15)); PAPIER = mat("Papier", (0.96, 0.9, 0.74))
LICHT = mat("Laternenlicht", (1.0, 0.85, 0.5), emit=(1.0, 0.75, 0.35)); GLUT = mat("Glut", (1.0, 0.45, 0.1), emit=(1.0, 0.36, 0.05)); DUNKEL = mat("Innen", (0.2, 0.14, 0.12))
P = {}


def fertig(teile, name, origin=(0, 0, 0)):
    o = farben_in_ecken(join(teile, name, origin))
    print("%-14s %5d Dreiecke, %d Stoffe" % (name, sum(len(p.vertices) - 2 for p in o.data.polygons), len(o.data.materials)))
    P[name] = o


def liegend(profil, z, m, n=14, x=0):
    """Drehkörper mit Achse nach vorn: profil = [(Radius, y)]"""
    return schale([[(x - cos(i / n * tau) * r, y, z + sin(i / n * tau) * r) for i in range(n)] for r, y in profil], m, unten=EISEN, oben=EISEN)


def quer(r, b, x, y, z, m, n=12): return cyl(r, b, (x, y, z), m, n, rot=(0, pi / 2, 0))


# ================================================================ Lok (Länge 4.6, Führerstand hinten offen)
r = [box((1.5, 4.3, 0.26), (0, 0, 0.92), EISEN, 0.05), box((1.96, 0.24, 0.42), (0, 2.18, 0.86), ROT, 0.07)]
r += [liegend([(0.72, -0.55), (0.72, 0.1), (0.72, 1.45)], 1.72, lambda k, i: LACK), liegend([(0.77, 1.4), (0.8, 1.55), (0.8, 2.0), (0.7, 2.12)], 1.72, EISEN)]
r += [liegend([(0.755, y - 0.05), (0.77, y), (0.755, y + 0.05)], 1.72, GOLD) for y in (-0.45, 0.35, 1.05)]
r += [liegend([(0.52, 2.1), (0.5, 2.17), (0.12, 2.22)], 1.72, LACKD), cyl(0.07, 0.1, (0, 2.24, 1.72), GOLD, 8, rot=(pi / 2, 0, 0))]
# Schornstein mit dicker Haube, Dom, Glocke, Laterne
r += [drehkoerper(0, 1.62, [(0.3, 2.4), (0.24, 2.56), (0.22, 2.95), (0.46, 3.3), (0.52, 3.42), (0.4, 3.56), (0.34, 3.6)], lambda k, i: ROT if k in (2, 3) else EISEN, 12, oben=DUNKEL)]
r += [drehkoerper(0, 0.62, [(0.38, 2.34), (0.34, 2.5), (0.34, 2.66), (0.24, 2.84), (0.05, 2.92)], KUPFER, 12)]
r += [rohr([(-0.2, -0.1, 2.36), (-0.2, -0.1, 2.75), (0.2, -0.1, 2.75), (0.2, -0.1, 2.36)], 0.04, EISEN, 6), drehkoerper(0, -0.1, [(0.17, 2.44), (0.13, 2.54), (0.1, 2.66), (0.03, 2.72)], GOLD, 10)]
r += [box((0.42, 0.34, 0.1), (0, 2.02, 2.5), EISEN, 0.02), box((0.36, 0.34, 0.38), (0, 2.02, 2.74), ROT, 0.06), cyl(0.15, 0.08, (0, 2.22, 2.74), LICHT, 10, rot=(pi / 2, 0, 0)), box((0.44, 0.42, 0.06), (0, 2.02, 2.96), GOLD, 0.02)]
# Zylinder, Trittbrett, Rohre
for s in (-1, 1):
    r += [cyl(0.25, 0.62, (s * 0.9, 1.55, 0.72), LACKD, 10, rot=(pi / 2, 0, 0)), cyl(0.27, 0.08, (s * 0.9, 1.88, 0.72), GOLD, 10, rot=(pi / 2, 0, 0))]
    r += [box((0.36, 2.5, 0.08), (s * 0.95, 0.15, 1.2), WD, 0.02), rohr([(s * 0.72, -0.5, 2.0), (s * 0.78, 0.6, 2.02), (s * 0.78, 1.5, 1.95)], 0.045, KUPFER, 6)]
    r += [rohr([(s * 0.8, -1.95, 0.8), (s * 0.95, -1.95, 0.45)], 0.05, EISEN, 5), box((0.34, 0.5, 0.06), (s * 0.98, -1.6, 0.5), WD, 0.02)]
# Schienenräumer
for i in range(7):
    x = -0.75 + i * 0.25; r.append(rohr([(x, 2.3, 0.78), (x * 0.8, 2.78 - abs(x) * 0.35, 0.34)], 0.055, GOLD if i % 2 else ROT, 5))
r.append(rohr([(-0.62, 2.5, 0.34), (0, 2.8, 0.34), (0.62, 2.5, 0.34)], 0.06, EISEN, 5))
# Führerstand: Boden 1.05, Dach 3.2, hinten offen
r += [box((1.9, 1.5, 0.1), (0, -1.4, 1.08), WM, 0.02), box((1.9, 0.12, 0.85), (0, -0.66, 1.5), LACK, 0.03)]
for s in (-1, 1):
    r += [box((0.1, 1.45, 0.75), (s * 0.95, -1.38, 1.48), LACK, 0.04), box((0.13, 1.3, 0.09), (s * 0.97, -1.38, 1.88), GOLD, 0.02), box((0.04, 0.8, 0.3), (s * 1.01, -1.38, 1.5), CREME, 0.02)]
    r += [box((0.1, 0.12, 2.2), (s * 0.93, y, 2.15), LACKD, 0.02) for y in (-0.68, -2.06)]
    r.append(box((0.62, 0.08, 0.55), (s * 0.6, -0.66, 2.9), LACK, 0.02))
r.append(schale([[(x, y, z + (0.0 if t == 0 else 0.12)) for x, z in [(-1.16, 3.14), (-0.8, 3.36), (-0.3, 3.46), (0.3, 3.46), (0.8, 3.36), (1.16, 3.14)][::1]] + [(x, y, z + (0.0 if t == 0 else 0.12) - 0.1) for x, z in [(1.16, 3.14), (0.0, 3.4), (-1.16, 3.14)]] for t, y in ((0, -2.35), (0, -0.4))], ROT, unten=ROT, oben=ROT))
# Feuerbüchse, Hebel, Uhren
r += [box((0.8, 0.14, 0.7), (0, -0.78, 1.5), EISEN, 0.04), cyl(0.2, 0.06, (0, -0.86, 1.46), GLUT, 10, rot=(pi / 2, 0, 0)), rohr([(-0.6, -0.95, 1.12), (-0.6, -1.05, 1.85)], 0.04, STAHL, 6), ico(0.08, (-0.6, -1.06, 1.9), ROT, 1)]
r += [cyl(0.12, 0.06, (x, -0.76, 2.1), PAPIER, 9, rot=(pi / 2, 0, 0)) for x in (-0.3, 0.05, 0.35)] + [cyl(0.15, 0.04, (x, -0.74, 2.1), GOLD, 9, rot=(pi / 2, 0, 0)) for x in (-0.3, 0.05, 0.35)]
fertig(r, "Lok")


def rad(rr, name, sp, farbe):
    t = [quer(rr, 0.1, 0, 0, 0, EISEN, 16), quer(rr * 0.82, 0.13, 0, 0, 0, farbe, 14), quer(rr * 0.62, 0.15, 0, 0, 0, DUNKEL, 12), quer(rr * 0.22, 0.2, 0, 0, 0, GOLD, 8)]
    t += [box((0.17, rr * 1.4, rr * 0.18), (0, 0, 0), farbe, rot=(i * pi / sp, 0, 0)) for i in range(sp)]
    fertig(t, name)


rad(0.5, "LokRad", 3, ROT)
rad(0.36, "WagenRad", 2, WM)
# Kuppelstange: Zapfen bei y +-0.62, kreist mit dem Rad mit
fertig([box((0.09, 1.36, 0.12), (0, 0, 0), STAHL, 0.03)] + [quer(0.1, 0.16, 0, y, 0, GOLD, 8) for y in (-0.62, 0.62)], "Stange")

# ================================================================ Tender (2.8 lang): vorn stehen die Heizer, hinten liegt die Kohle
def gestell(l, m=EISEN):
    return [box((1.45, l, 0.2), (0, 0, 0.82), m, 0.04)] + [cyl(0.09, 0.4, (0, s * (l / 2 + 0.14), 0.78), STAHL, 7, rot=(pi / 2, 0, 0)) for s in (-1, 1)]


r = gestell(2.8) + [box((1.8, 2.8, 0.1), (0, 0, 0.98), WM, 0.02)]
r += [box((1.8, 0.1, 0.85), (0, -1.36, 1.42), LACK, 0.03), box((1.8, 0.1, 0.5), (0, 0.05, 1.26), LACK, 0.03)] + [box((0.1, 1.5, 0.85), (s * 0.9, -0.65, 1.42), LACK, 0.03) for s in (-1, 1)] + [box((0.13, 1.52, 0.09), (s * 0.91, -0.65, 1.87), GOLD, 0.02) for s in (-1, 1)] + [box((1.9, 0.13, 0.09), (0, -1.37, 1.87), GOLD, 0.02)]
r += [rohr([(s * 0.86, 0.1, 1.0), (s * 0.88, 0.1, 1.85), (s * 0.88, 1.25, 1.85), (s * 0.86, 1.25, 1.0)], 0.05, GOLD, 6) for s in (-1, 1)]
rnd = random.Random(5)
for i in range(46):
    x, y = rnd.uniform(-0.72, 0.72), rnd.uniform(-1.2, -0.12); h = 1.45 + 0.5 * (1 - abs(x) / 0.9) * (1 - abs(y + 0.66) / 0.8)
    r.append(ico(rnd.uniform(0.15, 0.26), (x, y, h), KOHLE, 1, (1, rnd.uniform(0.7, 1.1), 0.8)))
fertig(r, "Tender")

# ================================================================ Personenwagen (4.2 lang): zwei Doppelbänke, gestreiftes Dach, offen
r = gestell(4.2, WD) + [box((1.95, 4.2, 0.1), (0, 0, 0.98), WL, 0.02)]
for s in (-1, 1):
    r += [box((0.09, 4.1, 0.45), (s * 0.95, 0, 1.24), ROT, 0.03), box((0.12, 4.2, 0.08), (s * 0.96, 0, 1.5), GOLD, 0.02)] + [cyl(0.055, 2.2, (s * 0.92, y, 2.1), WD, 6) for y in (-2.0, 0.0, 2.0)]
for y0 in (-1.45, 0.45):
    r += [box((1.66, 0.55, 0.12), (0, y0, 1.42), WM, 0.04), box((1.66, 0.1, 0.62), (0, y0 - 0.32, 1.78), WM, 0.04), box((1.5, 0.45, 0.34), (0, y0, 1.2), WD)]
b = 12; dach = []
for k in range(b):
    y0, y1 = -2.35 + 4.7 * k / b, -2.35 + 4.7 * (k + 1) / b
    dach.append(schale([[(x, y, z) for x, z in [(-1.22, 3.1), (-0.85, 3.34), (0, 3.48), (0.85, 3.34), (1.22, 3.1)]] + [(x, y, z) for x, z in [(1.2, 3.02), (0, 3.38), (-1.2, 3.02)]] for y in (y0, y1)], CREME if k % 2 else TROT, unten=TROT, oben=TROT))
r += dach + wimpelkette((-1.2, -2.3, 3.05), (-1.2, 2.3, 3.05), 0.12, [GELB, LACK, TROT], 10, 0.2) + wimpelkette((1.2, 2.3, 3.05), (1.2, -2.3, 3.05), 0.12, [GELB, LACK, TROT], 10, 0.2)
fertig(r, "Personenwagen")

# ================================================================ Holzwagen (4.4 lang), Stämme legt bahn.gd darauf
r = gestell(4.4, WD) + [box((0.44, 4.4, 0.12), (-0.72 + i * 0.48, 0, 0.98), WL if i % 2 else WM, 0.03) for i in range(4)]
for s in (-1, 1):
    r += [box((0.1, 4.4, 0.2), (s * 0.95, 0, 1.08), LACK, 0.03)] + [rohr([(s * 0.95, y, 0.95), (s * 0.99, y, 2.25)], [0.08, 0.06], WD, 6) for y in (-1.9, -0.65, 0.65, 1.9)] + [ico(0.09, (s * 0.99, y, 2.3), GOLD, 1) for y in (-1.9, -0.65, 0.65, 1.9)]
r += [cyl(0.13, 0.08, (s * 0.6, -2.24, 1.05), mat("RuecklichtRot", (0.8, 0.12, 0.1), emit=(0.7, 0.05, 0.03)), 8, rot=(pi / 2, 0, 0)) for s in (-1, 1)]
fertig(r, "Holzwagen")

# ================================================================ Gleis, je 1 m: Schotter mit Schwelle, dazu das Schienenpaar
rnd = random.Random(3)
r = [box((2.0, 0.26, 0.17), (0, 0, 0.13), WM, 0.03), box((0.16, 0.2, 0.05), (-0.55, 0, 0.215), EISEN), box((0.16, 0.2, 0.05), (0.55, 0, 0.215), EISEN)]
r += [ico(rnd.uniform(0.09, 0.17), (rnd.uniform(-0.98, 0.98), rnd.choice((-1, 1)) * rnd.uniform(0.2, 0.46), 0.02), rnd.choice((STEIN, STEIND)), 1, (1.2, 1, 0.6)) for _ in range(13)]
fertig(r, "Schwelle")
fertig([box((0.09, 1.08, 0.08), (s * 0.55, 0, 0.28), STAHL) for s in (-1, 1)] + [box((0.05, 1.08, 0.08), (s * 0.55, 0, 0.23), EISEN) for s in (-1, 1)], "Schiene")
fertig([box((2.6 if abs(x) > 0.6 else 0.86, 0.3, 0.14), (0, y, 0.2), WL if i % 2 else WM, 0.02) for i, y in enumerate((-0.33, 0.0, 0.33)) for x in (0,)] + [box((0.62, 1.0, 0.14), (s * 0.97, 0, 0.17), WM, 0.03, taper=(0.8, 1)) for s in (-1, 1)], "Uebergang")
r = [rohr([(-0.62, 0, 0), (-0.62, 0, 1.0)], 0.11, WD, 7), rohr([(0.62, 0, 0), (0.62, 0, 1.0)], 0.11, WD, 7), rohr([(-0.95, 0, 0.9), (0.95, 0, 0.9)], 0.14, ROT, 7)] + [cyl(0.145, 0.22, (x, 0, 0.9), CREME, 7, rot=(0, pi / 2, 0)) for x in (-0.55, 0, 0.55)]
fertig(r, "Prellbock")

# ================================================================ Bahnsteig: rechts vom Gleis (x 1.3 bis 3.7), 11 m lang, Dach in der Mitte
X0, X1 = 1.3, 3.7; XM = (X0 + X1) / 2
r = [box((X1 - X0, 11.0, 0.34), (XM, 0, 0.17), STEIND, 0.05)] + [box((X1 - X0 + 0.12, 0.66, 0.12), (XM, -5.15 + i * 0.735, 0.4), WL if i % 2 else WM, 0.03) for i in range(15)]
r += [box((0.7, 0.7, 0.22), (XM, s * 5.85, 0.11), STEIND, 0.04) for s in (-1, 1)]
for y in (-2.4, 0, 2.4): r += [rohr([(3.3, y, 0.4), (3.3, y, 2.9)], 0.11, WD, 7), rohr([(3.3, y, 2.1), (2.5, y, 2.85)], 0.07, WM, 6), rohr([(1.8, y, 2.95), (3.5, y, 2.95)], 0.09, WD, 6)]
for k in range(10):
    y0, y1 = -3.1 + 6.2 * k / 10, -3.1 + 6.2 * (k + 1) / 10
    r.append(schale([[(1.35, y, 2.88), (1.9, y, 3.16), (2.6, y, 3.3), (3.3, y, 3.22), (3.85, y, 2.98), (3.83, y, 2.86), (2.6, y, 3.16), (1.37, y, 2.76)] for y in (y1, y0)], CREME if k % 2 else LACK, unten=LACK, oben=LACK))
r += [box((0.5, 2.0, 0.1), (3.2, -1.2, 0.86), WM, 0.03), box((0.09, 2.0, 0.55), (3.47, -1.2, 1.2), WM, 0.03)] + [box((0.4, 0.12, 0.42), (3.2, -1.2 + s * 0.8, 0.64), WD) for s in (-1, 1)]
r += [drehkoerper(3.2, 1.3, [(0.3, 0.46), (0.36, 0.7), (0.36, 0.95), (0.3, 1.15)], WM, 10, oben=KOHLE)] + [ico(0.15, (3.2 + dx, 1.3 + dy, 1.2), KOHLE, 1) for dx, dy in ((0.1, 0.05), (-0.12, 0.08), (0.02, -0.13))]
fertig(r, "Bahnsteig")
# Glocke zum Rufen, eigener Ursprung am Fuß
r = [rohr([(0, 0, 0), (0, 0, 2.0), (0, 0.12, 2.25), (0, 0.42, 2.32)], 0.08, WD, 7), box((0.3, 0.3, 0.12), (0, 0, 0.06), EISEN, 0.03)]
fertig(r, "GlockenPfahl")
fertig([drehkoerper(0, 0, [(0.24, -0.46), (0.2, -0.36), (0.15, -0.16), (0.05, -0.05)], GOLD, 12), ico(0.06, (0, 0, -0.48), EISEN, 1), rohr([(0, 0, -0.48), (0, 0, -0.95)], 0.02, CREME, 4), ico(0.06, (0, 0, -0.97), TROT, 1)], "Glocke")
# Namensschild am Bahnsteig (Vorderseite +Y)
r = [rohr([(s * 1.0, 0, 0), (s * 1.0, 0, 2.5)], 0.08, WD, 7) for s in (-1, 1)] + [box((2.5, 0.1, 0.8), (0, 0.02, 2.0), LACK, 0.05), box((2.3, 0.12, 0.62), (0, 0.02, 2.0), CREME, 0.03)] + [ico(0.12, (s * 1.0, 0, 2.58), GOLD, 1) for s in (-1, 1)]
fertig(r, "Namensschild")

# ================================================================ Wasserturm am Camp
r = [rohr([(sx * 0.95, sy * 0.95, 0), (sx * 0.72, sy * 0.72, 2.5)], 0.11, WD, 7) for sx in (-1, 1) for sy in (-1, 1)] + [rohr([(sx * 0.9, -0.9, 0.5), (sx * 0.75, 0.75, 2.2)], 0.05, WM, 5) for sx in (-1, 1)]
r += [cyl(1.15, 0.14, (0, 0, 2.55), WM, 12), drehkoerper(0, 0, [(1.0, 2.6), (1.08, 3.1), (1.08, 3.7), (1.0, 4.2)], lambda k, i: WL if i % 2 else WM, 14)] + [drehkoerper(0, 0, [(1.1, z), (1.12, z + 0.05), (1.1, z + 0.1)], EISEN, 14) for z in (2.95, 3.8)]
r += [drehkoerper(0, 0, [(1.25, 4.16), (0.8, 4.6), (0.12, 5.05)], lambda k, i: ROT if i % 2 else CREME, 14), ico(0.16, (0, 0, 5.12), GOLD, 1), rohr([(0, 1.0, 2.85), (0, 1.5, 2.95), (0, 1.75, 2.7), (0, 1.75, 2.2)], 0.12, KUPFER, 8)]
fertig(r, "Wasserturm")

# ================================================================ Baustelle: Tafel (Vorderseite +Y) und Pflock mit rotem Band
r = [rohr([(s * 0.8, 0, 0), (s * 0.8, 0, 2.2)], 0.09, WD, 7) for s in (-1, 1)] + [box((2.1, 0.1, 1.05), (0, 0.04, 1.6), WL, 0.04), box((1.9, 0.12, 0.85), (0, 0.04, 1.6), PAPIER, 0.02), box((2.3, 0.4, 0.1), (0, 0.04, 2.24), ROT, 0.03)]
for s in (-1, 1): r += [rohr([(s * 0.3, 0.1, 2.35), (-s * 0.22, 0.1, 2.95)], 0.045, WM, 6), box((0.34, 0.16, 0.16), (-s * 0.24, 0.1, 2.98), EISEN, 0.03, rot=(0, -s * 0.7, 0))]
fertig(r, "BahnTafel")
fertig([rohr([(0, 0, 0), (0, 0, 0.85)], [0.08, 0.06], WL, 6), rohr([(0, 0, 0.6), (0, 0, 0.72)], 0.1, TROT, 7), netz([(0.05, 0, 0.72), (0.45, 0.05, 0.62), (0.05, 0, 0.5)], [(0, 1, 2)], [TROT])], "Pflock")
# Schaufel, Griff im Ursprung
fertig([rohr([(0, -0.1, 0), (0, 0.85, 0)], 0.03, WL, 5), box((0.26, 0.34, 0.04), (0, 1.0, 0), STAHL, 0.01), box((0.2, 0.05, 0.05), (0, -0.12, 0), WD), ico(0.12, (0, 1.0, 0.08), KOHLE, 1)], "Schaufel")
export(os.path.join(D, "..", "models", "bahn.glb"), list(P.values()))
if len(sys.argv) > 1:
    for n in ("Lok", "Tender", "Personenwagen", "Holzwagen", "Bahnsteig", "Wasserturm", "BahnTafel"):
        render_icon(os.path.join(sys.argv[1], n + ".png"), [P[n]], 420, cam_dir=(0.9, 1.4, 0.55) if n != "Bahnsteig" else (-1.4, 0.8, 0.5))
print("OK bahn")
