# Museum (Update 149): sandgelber Tempel mit türkiser Kuppel, auf dem Vordach steht ein riesiges Langhals-Skelett.
# Innenraum, Öffnungen und Maße wie in museum.gd (12 x 9,7 m, Eingang vorn in der Mitte). Front +Y = Godot -Z.
# Objekte: Museum, Vitrine, VitrineGlas, MuseumRegal, MuseumPult.
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from spass_kit import *
reset()
from bau_kit import bogen, laterne
D = os.path.dirname(os.path.abspath(__file__))
ST = mat("PutzSand", (1.0, 0.86, 0.56)); STD = mat("PutzTerra", (0.93, 0.56, 0.34)); STU = mat("PutzWeiss", (1.0, 0.95, 0.82)); KU = mat("DomKupfer", (0.26, 0.86, 0.8)); KUD = mat("DomKupferDark", (0.14, 0.6, 0.62))
GOLD = mat("PutzGold", (1.0, 0.76, 0.2)); ROT = mat("ClothRed", (0.88, 0.22, 0.24)); FEN = mat("WindowGlow", (1.0, 0.85, 0.5), emit=(0.6, 0.4, 0.1)); BODEN = mat("StoneFloor", (0.95, 0.78, 0.6)); BODEN2 = mat("StoneFloor2", (0.5, 0.78, 0.76))
KNOCH = mat("PutzKnochen", (1.0, 0.97, 0.86)); MET = mat("Metal", (0.36, 0.34, 0.4), 0.3, 0.5); GLOW = mat("LampGlow", (1.0, 0.8, 0.4), emit=(1.0, 0.7, 0.3)); DUNKEL = mat("LackSchwarz", (0.14, 0.1, 0.12))
WD = mat("WoodDark", (0.5, 0.26, 0.16)); WM = mat("WoodMid", (0.78, 0.48, 0.28)); WL = mat("WoodLight", (0.96, 0.72, 0.44)); TUCH = mat("TuchPetrol", (0.16, 0.5, 0.56)); PAP = mat("PaperCream", (0.98, 0.92, 0.76))


def ammonit(r, loc, flach=False, n=26, dick=1.0):
    """Schnecken-Spirale aus einem dicker werdenden Rohr, r = Radius"""
    pf = []; ra = []
    for k in range(n):
        w = k * 0.52; q = r * (0.08 + 0.74 * (k / (n - 1)) ** 1.25)
        a, b = cos(w) * q, sin(w) * q
        pf.append((loc[0] + a, loc[1] + b, loc[2]) if flach else (loc[0] + a, loc[1], loc[2] + b)); ra.append(r * (0.05 + 0.2 * k / n) * (1.0 if k % 2 else 0.86) * dick)
    return rohr(pf, ra, KNOCH, 5)


def knochen(a, b, r):
    a, b = Vector(a), Vector(b)
    return rohr([a, a.lerp(b, 0.14), a.lerp(b, 0.5), a.lerp(b, 0.86), b], [r * 1.5, r * 1.25, r * 0.75, r * 1.2, r * 1.5], KNOCH, 5)


# ---------------------------------------------------------------- Boden mit Schnecken-Mosaik, Wände, Bogenfenster
o = [box((11.4, 9.7, 0.06), (0, 0.15, 0.03), BODEN), form(kreis(2.3, n=20), 0.012, (0, 0.6, 0.062), BODEN2, 'XY'), form(kreis(2.0, n=20), 0.012, (0, 0.6, 0.066), STU, 'XY')]
sp = [((0.1 + 0.075 * k) * cos(k * 0.45), 0.6 + (0.1 + 0.075 * k) * sin(k * 0.45)) for k in range(24)]
for k in range(23):  # Schnecke als flaches Band
    a, b = Vector((*sp[k], 0)), Vector((*sp[k + 1], 0)); q = (b - a).cross(Vector((0, 0, 1))).normalized() * (0.05 + 0.008 * k)
    q0 = q * 0.94; o.append(netz([a - q0 + Vector((0, 0, 0.076)), a + q0 + Vector((0, 0, 0.076)), b + q + Vector((0, 0, 0.076)), b - q + Vector((0, 0, 0.076))], [(0, 1, 2, 3)], [STD]))
    if o[-1].data.polygons[0].normal.z < 0: o[-1].data.flip_normals()
o += [box((12.0, 0.3, 4.2), (0, -4.85, 2.1), ST), box((12.2, 0.5, 0.6), (0, -4.88, 0.3), STD, 0.06), box((11.4, 0.1, 0.5), (0, -4.66, 0.3), STD)]
for s in (-1, 1):
    o += [box((0.3, 9.7, 4.2), (s * 5.85, 0.15, 2.1), ST), box((0.46, 9.82, 0.6), (s * 5.9, 0.15, 0.3), STD, 0.06), form(schildform(3.3, 0.6), 0.04, (s * 5.68, -0.2, 2.75), WD, 'YZ')]
    for y in (-2.6, 0.2, 3.0):
        o += bogenfenster(1.15, 2.1, STU, FEN, (s * 6.02, y, 2.2), -s * pi / 2)
    for y in (-4.7, 4.8):  # runde Eckpfeiler mit Kugel
        o += [dreh([(0.52, 0), (0.52, 0.6), (0.4, 0.75), (0.4, 3.9), (0.55, 4.2)], [ST, STU], 8, (s * 5.9, y, 0), phase=pi / 8, boden=False)]
for x in (-3.6, 3.6):
    o += bogenfenster(1.15, 2.1, STU, FEN, (x, -5.02, 2.2), pi)
o += [form(kreis(1.25, n=16), 0.1, (0, -5.04, 2.45), GOLD), form(kreis(1.1, n=16), 0.14, (0, -5.05, 2.45), TUCH), ammonit(1.02, (0, -5.14, 2.45), n=20, dick=0.7)]
o.append(form(schildform(3.6, 0.6), 0.05, (0, -4.68, 3.5), WD))
# Säulen: bauchig mit Schnecken-Kapitell
for x in (-4.5, -2.2, 2.2, 4.5):
    o += [dreh([(0.5, 0.0), (0.5, 0.3), (0.36, 0.42), (0.4, 1.5), (0.3, 3.2), (0.52, 3.42), (0.52, 3.58)], lambda r, k: STD if r < 2 or r > 3 else (ST if k % 2 else STU), 10, (x, 4.6, 0), deckel=False, boden=False)]
o += [box((11.6, 0.8, 0.66), (0, 4.6, 3.88), ST), box((12.7, 10.6, 0.3), (0, 0.2, 4.35), STD, 0.07), box((12.95, 10.9, 0.13), (0, 0.2, 4.56), STU, 0.04)]
o += [form(schildform(4.3, 0.74), 0.1, (0, 5.02, 3.92), GOLD), form(schildform(4.2, 0.6), 0.14, (0, 5.03, 3.92), WD)]
for k in range(-5, 6):  # Brüstung auf dem Dach
    for y in ((-4.95,)): o.append(dreh([(0.14, 0), (0.2, 0.25), (0.1, 0.55)], STU, 6, (k * 1.13, y, 4.62), boden=False))
o.append(box((12.2, 0.3, 0.14), (0, -4.95, 5.2), STD, 0.03))
o.append(kasten([(0.0, 4.6), (0.25, 4.95), (1.0, 5.25), (2.4, 5.4)], 12.0, 7.4, [KU, KU, KUD], (0, -0.95, 0), 24, 10))  # geschwungenes Kupferdach
# ---------------------------------------------------------------- Kuppel auf Trommel mit Rippen und Laterne
o += [dreh([(3.5, 0), (3.5, 0.35), (2.85, 0.5), (2.75, 1.9), (3.1, 2.05), (3.1, 2.3)], lambda r, k: STD if r in (0, 1, 3, 4) else ST, 16, (0, -0.9, 4.55), boden=False)]
for k in range(8):
    w = (k + 0.5) * pi / 4
    o += schieb([form(kreis(0.36, 0.5, 8), 0.12, (0, 2.72, 5.85), FEN), form(kreis(0.5, 0.64, 8), 0.08, (0, 2.72, 5.85), STU)], (0, -0.9, 0), (0, 0, w))
kr = [(2.95, 6.8), (2.88, 7.6), (2.45, 8.55), (1.65, 9.3), (0.7, 9.7)]
o.append(dreh(kr, [KU, KU, KU, KUD], 16, (0, -0.9, 0), boden=False))
for k in range(8):
    w = k * pi / 4
    o.append(rohr([(cos(w) * r * 1.01, -0.9 + sin(w) * r * 1.01, z) for r, z in kr], 0.1, GOLD, 4))
o += [dreh([(0.75, 9.65), (0.75, 9.8), (0.5, 9.85), (0.5, 10.4), (0.8, 10.45), (0.35, 10.9), (0.05, 11.4)], lambda r, k: FEN if r == 2 else GOLD, 8, (0, -0.9, 0)), ico(0.18, (0, -0.9, 11.45), GOLD)]
# ---------------------------------------------------------------- Langhals-Skelett auf dem Vordach (steht vor der Kuppel)
yy, z0 = 3.85, 4.62
wirbel = [(6.3, 5.9), (5.6, 5.75), (4.8, 6.0), (4.0, 6.5), (3.1, 6.95), (2.1, 7.15), (1.1, 7.1), (0.1, 6.9), (-0.8, 6.95), (-1.6, 7.35), (-2.3, 7.95), (-2.75, 8.65), (-3.05, 9.35), (-3.45, 9.9), (-4.0, 10.1)]
fein = []
for (a, b) in zip(wirbel, wirbel[1:]): fein += [a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)]
fein.append(wirbel[-1])
def dicke(i): return (0.1 + 0.17 * min(1, i / 9)) if i < 17 else 0.27 - 0.011 * (i - 17)
o.append(rohr([(x, yy + 0.5 * sin(x * 0.5 - 0.6) * (x > 3), z) for x, z in fein], [dicke(i) * (1.25 if i % 2 else 0.7) for i in range(len(fein))], KNOCH, 5))
for i, x in enumerate((2.6, 1.95, 1.3, 0.65, 0.0)):  # Rippen
    g = (0.75, 0.95, 1.0, 0.92, 0.72)[i]
    for s in (-1, 1):
        o.append(rohr([(x, yy, 7.05), (x - 0.05, yy + s * 0.55 * g, 6.95), (x - 0.12, yy + s * 0.66 * g, 6.4), (x - 0.2, yy + s * 0.25 * g, 6.95 - 1.15 * g)], [0.1, 0.1, 0.09, 0.06], KNOCH, 4))
for x, knie in ((3.0, 0.25), (-0.35, -0.2)):  # Beine
    for s in (-1, 1):
        k = knie * (1 if s > 0 else -0.6)
        o += [knochen((x, yy + s * 0.3, 6.85), (x + k, yy + s * 0.5, 5.7), 0.13), knochen((x + k, yy + s * 0.5, 5.7), (x + k * 0.4, yy + s * 0.5, 4.75), 0.11), box((0.5, 0.34, 0.16), (x + k * 0.4 - 0.1, yy + s * 0.5, z0 + 0.08), KNOCH, taper=(0.7, 0.8))]
sch = [dreh([(0.2, -0.75), (0.34, -0.6), (0.3, -0.25), (0.42, 0.1), (0.38, 0.4), (0.15, 0.55)], KNOCH, 8, (0, 0, 0), 0.8, 1.0)]
sch = schieb(sch, (0, 0, 0), (0, pi / 2, 0)) + [box((0.95, 0.42, 0.12), (-0.28, 0, -0.42), KNOCH, 0.03, rot=(0, -0.18, 0))]
sch += [fleck(0.13, (0.1, s * 0.415, 0.1), (0, s, 0), DUNKEL, 8) for s in (-1, 1)] + [ico(0.13, (0.1, s * 0.33, 0.1), DUNKEL, 1) for s in (-1, 1)] + [box((0.06, 0.06, 0.12), (-0.68 + k * 0.14, s * 0.16, -0.28), KNOCH) for k in range(4) for s in (-1, 1)]
o += schieb(sch, (-4.35, yy, 9.95), (0, 0.15, 0.25), 1.25)
# Banner und Laternen
for s in (-1, 1):
    x = s * 3.35
    o += [rohr([(x - 0.7, 5.08, 3.35), (x + 0.7, 5.08, 3.35)], 0.05, GOLD, 5), form([(-0.55, 0.0), (0.55, 0.0), (0.55, -1.5), (0, -1.95), (-0.55, -1.5)], 0.05, (x, 5.08, 3.32), ROT if s < 0 else TUCH), form(kreis(0.38, n=12), 0.07, (x, 5.1, 2.6), GOLD), ammonit(0.33, (x, 5.14, 2.6), n=12, dick=0.7)]
    o += laterne(s * 1.55, 5.05, 2.95, MET, GLOW, 0.35)
museum = join(o, "Museum")

# ---------------------------------------------------------------- Einrichtung
v = [kasten([(0.05, 0), (0.0, 0.12), (0.12, 0.2), (0.09, 0.62), (0.0, 0.78), (0.0, 0.9)], 1.2, 6.0, lambda r, k: WD if r in (0, 1, 4) else WM, n=24, eck=12), kasten([(0.1, 0.9), (0.1, 0.915)], 1.2, 6.0, TUCH, n=24, eck=12)]
for s in (-1, 1):
    v += [box((0.04, 5.0, 0.3), (s * 0.565, 0, 0.42), WL)] + [rohr([(s * 0.52, t * 2.75, 0.9), (s * 0.52, t * 2.75, 1.45), (s * 0.4, t * 2.68, 1.66)], 0.04, GOLD, 5) for t in (-1, 1)]
v += [rohr([(0, -2.7, 1.68), (0, 2.7, 1.68)], 0.05, GOLD, 5)] + [dreh([(0.1, 0), (0.14, 0.12), (0.03, 0.28)], GOLD, 6, (0, t * 2.72, 1.64)) for t in (-1, 1)]
vitrine = join(v, "Vitrine")
glas = join([kasten([(0.06, 0.92), (0.06, 1.42), (0.18, 1.66)], 1.14, 5.86, KNOCH, n=24, eck=12)], "VitrineGlas")
# Regal an der Rückwand: z 0.94 und 2.14 sind die Böden, Fläche vorne bei y = 0.2 (Ursprung = Mitte unten)
r = []
for z in (0.94, 2.14):
    r += [box((7.6, 0.4, 0.08), (0, 0, z), WM, 0.02)]
    for x in (-3.4, -1.13, 1.13, 3.4): r.append(form([(0.18, z - 0.04), (-0.18, z - 0.04), (-0.18, z - 0.36), (-0.02, z - 0.28)], 0.1, (x, 0, 0), WD, 'YZ'))
for s in (-1, 1):
    r += [rohr([(s * 3.86, 0, 0.0), (s * 3.86, 0, 3.05)], 0.1, WD, 6), ico(0.15, (s * 3.86, 0, 3.12), GOLD)]
regal = join(r, "MuseumRegal")
p = [kasten([(0.0, 0), (0.0, 0.1), (0.14, 0.2), (0.1, 0.8), (0.0, 0.92), (0.0, 1.0)], 1.6, 0.7, lambda q, k: WD if q in (0, 1, 4) else WM, n=16, eck=5)]
p += [ammonit(0.26, (0, 0.33, 0.52), n=16, dick=0.7), form([(-0.3, -0.16), (0, -0.13), (0.3, -0.16), (0.3, 0.16), (0, 0.13), (-0.3, 0.16)], 0.05, (0.3, 0, 1.03), PAP, 'XY'), box((0.02, 0.3, 0.06), (0.3, 0, 1.04), ROT)]
p += [dreh([(0.12, 0), (0.04, 0.06), (0.04, 0.12)], GOLD, 7, (-0.45, 0, 1.0)), ico(0.17, (-0.45, 0, 1.3), TUCH, 1), rohr([(-0.45 + cos(a) * 0.21, 0, 1.3 + sin(a) * 0.21) for a in (-1.6, -0.8, 0, 0.8, 1.6)], 0.02, GOLD, 4)]
pult = join(p, "MuseumPult")
alle = [museum, vitrine, glas, regal, pult]
for x in alle: print("%-14s %5d Dreiecke" % (x.name, dreiecke(x)))
export(os.path.join(D, "..", "models", "museum.glb"), alle)
vorschau("Museum", [museum], ((0.5, 1.7, 0.35), (-0.9, -1.5, 0.7)), 600)
vorschau("MuseumMoebel", [vitrine, regal], ((0.9, 1.7, 0.6),))
vorschau("MuseumPult", [pult], ((0.5, 1.7, 0.6),))
print("OK")
