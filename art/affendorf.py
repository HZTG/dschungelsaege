# Update 163: das Affen-Dorf beim Affen-König (affendorf.gd), Quatsch-Sachen, Waschbär auf vier Pfoten (waschbaer.gd).
# Blender: z oben, vorn = +Y (Godot -Z). Alles ist mit Absicht krumm: Bretter liegen zwischen zwei Punkten und wackeln.
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
from figur_kit import auf, auge, glied, huelle, kugel, knolle, loft_z, loft_pfad, scheibe, pm
from mathutils import Matrix, Vector, Euler
reset()
random.seed(163)
D = os.path.dirname(__file__)
W1 = mat("WoodHell", (0.74, 0.53, 0.32)); W2 = mat("WoodMittel", (0.6, 0.4, 0.23)); W3 = mat("WoodDunkel", (0.44, 0.28, 0.16))
RI = mat("Bark", (0.42, 0.29, 0.19)); RI2 = mat("BarkHell", (0.53, 0.38, 0.25)); ST = mat("Stirnholz", (0.83, 0.65, 0.42))
SEIL = mat("Rope", (0.7, 0.58, 0.38)); BLATT = mat("Leaf", (0.33, 0.56, 0.24)); BLATT2 = mat("LeafHell", (0.5, 0.7, 0.3))
BAN = mat("Banane", (0.98, 0.83, 0.25)); BAN2 = mat("BananeStiel", (0.45, 0.32, 0.12)); STR = mat("Straw", (0.82, 0.68, 0.36))
MET = mat("Metal", (0.72, 0.74, 0.78), 0.4, 0.5); MET2 = mat("MetalDunkel", (0.45, 0.47, 0.52), 0.4, 0.5); GOLD = mat("Gold", (1.0, 0.78, 0.25), 0.6, 0.35)
ROT = mat("ClothRot", (0.78, 0.2, 0.16)); BLAU = mat("ClothBlau", (0.24, 0.42, 0.7)); WEISS = mat("ClothWeiss", (0.94, 0.92, 0.85)); GRUEN = mat("ClothGruen", (0.3, 0.55, 0.35))
LILA = mat("ClothLila", (0.52, 0.34, 0.62)); LED = mat("Leather", (0.42, 0.24, 0.12)); GUM = mat("Rubber", (0.85, 0.3, 0.2)); TON = mat("Brick", (0.78, 0.43, 0.28)); STE = mat("Stone", (0.56, 0.57, 0.6))
ERD = mat("Soil", (0.42, 0.3, 0.2)); PAP = mat("Paper", (0.95, 0.91, 0.8)); SCHW = mat("PupilSchwarz", (0.08, 0.07, 0.07)); GELB = mat("ClothGelb", (0.95, 0.76, 0.25))
HOLZ = [W1, W2, W1, W3]
out = []
r = random.uniform

def V(*a): return Vector(a)

def brett(a, b, w=0.24, d=0.07, m=None, dreh=0.0):
    """Brett von a nach b (w breit, d dick), dreh = Drehung um die Längsachse."""
    a, b = Vector(a), Vector(b)
    t = (b - a).normalized()
    ref = Vector((0, 0, 1)) if abs(t.z) < 0.9 else Vector((0, 1, 0))
    u = t.cross(ref).normalized(); v = u.cross(t).normalized()
    q = Matrix.Rotation(dreh, 3, t)
    u, v = q @ u, q @ v
    pts = [p + u * (sx * w / 2 * f) + v * (sy * d / 2) for p, f in ((a, r(0.9, 1.05)), (b, r(0.85, 1.05))) for sx in (-1, 1) for sy in (-1, 1)]
    return huelle(pts, m or random.choice(HOLZ))

def ast(a, b, r0=0.08, r1=None, m=RI, knick=0.06):
    a, b = Vector(a), Vector(b)
    mi = (a + b) / 2 + V(r(-knick, knick), r(-knick, knick), r(-knick, knick))
    return glied([a, mi, b], [r0, (r0 + (r1 or r0)) / 2, r1 or r0], m, 7)

def seilring(p, rad, achse=(0, 0, 1)):
    return cyl(rad, 0.1, p, SEIL, 8)

def banane(loc, rot=(0, 0, 0), s=1.0):
    pts = [(-0.16, 0.05), (-0.09, -0.03), (0.0, -0.055), (0.09, -0.03), (0.16, 0.06)]
    o = glied([(x * s, 0, z * s) for x, z in pts], [0.022 * s, 0.045 * s, 0.052 * s, 0.045 * s, 0.018 * s], BAN, 6)
    st = glied([(0.16 * s, 0, 0.06 * s), (0.2 * s, 0, 0.1 * s)], 0.016 * s, BAN2, 5)
    m = Matrix.Translation(Vector(loc)) @ Euler(rot).to_matrix().to_4x4()
    for x in (o, st): x.matrix_world = m @ x.matrix_world
    return [o, st]

def versetz(objs, loc=(0, 0, 0), rot=(0, 0, 0), s=1.0):
    m = Matrix.Translation(Vector(loc)) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Scale(s, 4)
    for o in objs: o.matrix_world = m @ o.matrix_world
    return objs

def blattbusch(c, rad, n=7):
    o = []
    for i in range(n):
        a = i / n * math.tau + r(-0.2, 0.2)
        d = V(math.cos(a), math.sin(a), r(0.1, 0.5)); q = V(-math.sin(a), math.cos(a), 0)
        c_ = Vector(c); sp = c_ + d * rad
        mi = c_ + d * rad * 0.55 + V(0, 0, rad * 0.25)
        o.append(huelle([c_, mi + q * rad * 0.22, mi - q * rad * 0.22, mi + V(0, 0, 0.05), sp - V(0, 0, rad * 0.3)], BLATT if i % 2 else BLATT2))
    return o

def nimm(o, name, origin=(0, 0, 0)):
    out.append(join(o, name, origin=origin))

def loeffel(l=0.4, m=MET):
    """Löffel, Stiel unten bei 0, Schale oben (Richtung z)"""
    return [glied([(0, 0, 0), (0, 0.01, l * 0.35), (0, 0, l * 0.68)], [l * 0.045, l * 0.03, l * 0.045], m, 5),
            knolle((0, 0.01, l * 0.84), l * 0.13, l * 0.05, l * 0.19, m, 8, 4)]

# ---------------------------------------------------------------- Löffelkrone (Platz wie die alte Krone: Radius 0.32)
k = [cyl(0.33, 0.1, (0, 0, 0.05), MET2, 12), cyl(0.345, 0.03, (0, 0, 0.09), GOLD, 12)]
for i in range(9):
    a = i / 9 * math.tau + 0.17
    s = [0.5, 0.36, 0.42][i % 3]
    k += versetz(loeffel(s, GOLD if i % 3 == 0 else MET), (math.sin(a) * 0.31, math.cos(a) * 0.31, 0.04), (-0.22 + r(-0.1, 0.1), r(-0.12, 0.12), -a))
k.append(kugel((0, 0.35, 0.09), 0.06, ROT))
nimm(k, "LoeffelKrone")

# ---------------------------------------------------------------- Baumhaus: alter Baum, Trümmer, vier Bauteile
k = [glied([(0, 0, -0.1), (0.1, 0.05, 1.2), (-0.12, 0, 2.5), (0.05, -0.05, 3.6), (0.3, -0.1, 4.9)], [0.62, 0.5, 0.45, 0.36, 0.2], RI, 10),
     ast((-0.05, 0, 2.7), (-1.7, 0.4, 3.9), 0.24, 0.09), ast((0.05, 0, 3.4), (1.5, -0.7, 4.6), 0.2, 0.07), ast((-1.1, 0.25, 3.4), (-1.5, -0.6, 4.6), 0.11, 0.05)]
for i in range(5):
    a = i / 5 * math.tau + 0.4
    k.append(glied([(math.cos(a) * 0.35, math.sin(a) * 0.35, 0.5), (math.cos(a) * 0.75, math.sin(a) * 0.75, 0.12), (math.cos(a) * 1.1, math.sin(a) * 1.1, -0.06)], [0.2, 0.17, 0.07], RI2, 6))
for c, s in (((-1.75, 0.4, 4.0), 1.1), ((1.6, -0.75, 4.7), 1.0), ((0.3, -0.1, 5.0), 1.35), ((-1.5, -0.65, 4.7), 0.9)):
    k += blattbusch(c, s, 8)
nimm(k, "BaumhausBaum")
k = []
for i in range(11):  # Trümmer: Bretter kreuz und quer unterm Baum
    a = r(0, math.tau); p = V(r(-1.3, 1.3), 1.4 + r(-0.5, 0.6), 0.08 + i * 0.05)
    k.append(brett(p - V(math.cos(a), math.sin(a), r(-0.1, 0.1)) * 0.7, p + V(math.cos(a), math.sin(a), r(-0.1, 0.25)) * 0.7, 0.26))
k += [brett((-1.2, 1.9, 0), (-0.75, 1.6, 1.15), 0.24), cyl(0.2, 0.3, (0.9, 2.0, 0.4), MET, 9, rot=(1.2, 0.3, 0), r2=0.24)]
nimm(k, "BaumhausKaputt")
P = 2.35  # Höhe der Plattform
k = [brett((-1.5, y, P + r(-0.05, 0.05)), (1.55, y + r(-0.06, 0.06), P + 0.12 + r(-0.05, 0.05)), 0.33, 0.09) for y in (-1.15, -0.78, -0.41, 0.41, 0.78, 1.15, 1.5)]
k += [ast((-1.2, 1.3, P - 0.06), (-0.25, 0.25, 0.9), 0.09), ast((1.25, 1.35, P + 0.02), (0.3, 0.25, 0.95), 0.09), ast((-1.2, -1.0, P - 0.06), (-0.25, -0.2, 1.0), 0.08), ast((1.2, -1.0, P), (0.3, -0.2, 1.0), 0.08),
      ast((-1.45, -1.2, P - 0.1), (-1.35, 1.6, P - 0.08), 0.08), ast((1.4, -1.2, P), (1.35, 1.6, P), 0.08)]
nimm(k, "BaumhausTeil0")  # Boden
k = []
for i in range(6):  # Leiter
    z = 0.3 + i * 0.4
    k.append(brett((-0.38 + r(-0.06, 0.06), 2.35 - z * 0.24, z + r(-0.06, 0.06)), (0.4 + r(-0.06, 0.06), 2.35 - z * 0.24, z + r(-0.06, 0.06)), 0.12, 0.05))
k += [ast((-0.32, 2.42, -0.05), (-0.36, 1.66, P + 0.5), 0.055), ast((0.34, 2.42, -0.05), (0.3, 1.66, P + 0.45), 0.055)]
nimm(k, "BaumhausTeil1")
k = []
for i in range(8):  # Wände: hinten und Seiten, jedes Brett anders lang
    x = -1.3 + i * 0.37
    k.append(brett((x, -1.2, P + 0.1), (x + r(-0.1, 0.1), -1.18, P + 1.35 + r(-0.15, 0.2)), 0.35, 0.06, dreh=0))
for s in (-1, 1):
    for i in range(5):
        y = -1.0 + i * 0.36
        if s == 1 and i == 2: continue  # krummes Fenster
        k.append(brett((s * 1.42, y, P + 0.1), (s * 1.46 + r(-0.05, 0.05), y + r(-0.08, 0.08), P + 1.25 + r(-0.1, 0.25)), 0.34, 0.06, dreh=math.pi / 2))
nimm(k, "BaumhausTeil2")
k = []
for s in (-1, 1):  # Dach aus Bananenblättern, schief
    for i in range(6):
        y = -1.45 + i * 0.5
        o = V(0.12, y, P + 2.15 + 0.03 * i); u = V(s * 1.95, y + r(-0.1, 0.1), P + 1.18 + r(-0.08, 0.08)); q = V(0, 0.34, 0)
        k.append(huelle([o + q * 0.7, o - q * 0.7, (o + u) / 2 + q + V(0, 0, 0.14), (o + u) / 2 - q + V(0, 0, 0.14), u, (o + u) / 2], BLATT if i % 2 else BLATT2))
k += [ast((0.12, -1.6, P + 2.12), (0.14, 1.6, P + 2.28), 0.07), ast((-1.3, 1.25, P), (-1.35, 1.3, P + 1.3), 0.07), ast((1.3, 1.25, P), (1.38, 1.3, P + 1.35), 0.07),
      ast((0.14, 1.5, P + 2.2), (0.3, 1.55, P + 3.0), 0.04), huelle([(0.29, 1.55, P + 2.98), (0.24, 1.55, P + 2.55), (0.95, 1.62, P + 2.72), (0.6, 1.5, P + 2.8)], ROT)]
nimm(k, "BaumhausTeil3")

# ---------------------------------------------------------------- Versteck: hohler Riesenstumpf, vorn offen (innen 5 m breit)
def hoehle_r(a): return 3.0 + 0.22 * math.sin(a * 5) + 0.12 * math.sin(a * 11 + 1)
k = []
von, bis = math.radians(128), math.radians(412)  # offen nach vorn (+Y = 90 Grad)
n = 26
for i in range(n):
    a0 = von + (bis - von) * i / n; a1 = von + (bis - von) * (i + 1.02) / n
    h = 3.3 + 0.7 * math.sin(i * 1.7) * 0.5 + (0.55 if i % 5 == 0 else 0)
    if i in (0, n - 1): h *= 0.82
    pts = []
    for a in (a0, a1):
        c, s = math.cos(a), math.sin(a); ra = hoehle_r(a)
        pts += [V(c * (ra + 0.75), s * (ra + 0.75) * 0.86, -0.1), V(c * (ra - 0.3), s * (ra - 0.3) * 0.86, -0.1), V(c * (ra + 0.2), s * (ra + 0.2) * 0.86, h), V(c * (ra - 0.22), s * (ra - 0.22) * 0.86, h - 0.12)]
    k.append(huelle(pts, RI if i % 2 else RI2))
for a in (140, 165, 220, 260, 300, 345, 395):  # Wurzeln
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a)) * 0.86
    k.append(glied([(c * 3.2, s * 3.2, 0.8), (c * 4.0, s * 4.0, 0.2), (c * 4.7, s * 4.7, -0.1)], [0.42, 0.3, 0.1], RI, 7))
k.append(huelle([V(math.cos(i / 14 * math.tau) * 3.1, math.sin(i / 14 * math.tau) * 2.6, z) for i in range(14) for z in (-0.05, 0.06)], ERD))
nimm(k, "Versteck")
k = [ast((-3.0, 0.9, 3.2), (3.1, 0.6, 3.45), 0.14), ast((-3.0, -0.9, 3.3), (3.0, -1.1, 3.4), 0.13), ast((-1.1, 1.7, 3.35), (-0.9, -2.3, 3.6), 0.1), ast((1.2, 1.6, 3.4), (1.0, -2.3, 3.6), 0.1)]
for i in range(16):  # Blätterdach mit Loch
    a = i / 16 * math.tau
    p = V(math.cos(a) * 2.0, math.sin(a) * 1.5 - 0.3, 3.62 + 0.08 * (i % 3)); q = V(math.cos(a), math.sin(a) * 0.8, 0); s = V(-math.sin(a), math.cos(a), 0)
    k.append(huelle([p - q * 1.2 + V(0, 0, 0.3), p + s * 0.5 + V(0, 0, 0.12), p - s * 0.5 + V(0, 0, 0.12), p + q * 1.5 - V(0, 0, 0.3), p], BLATT if i % 2 else BLATT2))
nimm(k, "VersteckDach")

def stiefel(m=GUM):
    return [loft_z([(0.0, 0.1, 0.24, 0.12, 0.0), (0.12, 0.09, 0.2, 0.12, 0.0), (0.18, 0.09, 0.11, 0.11, -0.02), (0.44, 0.11, 0.12, 0.12, -0.02)], m, 9), cyl(0.09, 0.02, (0, -0.02, 0.445), SCHW, 9)]
def uhr():
    return [cyl(0.24, 0.1, (0, 0, 0.26), ROT, 12, rot=(math.pi / 2, 0, 0)), cyl(0.19, 0.02, (0, 0.055, 0.26), PAP, 12, rot=(math.pi / 2, 0, 0)), box((0.03, 0.015, 0.14), (0, 0.07, 0.31), SCHW), box((0.1, 0.015, 0.03), (0.04, 0.07, 0.26), SCHW),
            kugel((-0.13, 0, 0.5), 0.09, GOLD), kugel((0.13, 0, 0.5), 0.09, GOLD), box((0.05, 0.05, 0.1), (-0.12, 0, 0.03), MET), box((0.05, 0.05, 0.1), (0.12, 0, 0.03), MET)]
def schirm():
    o = [cyl(0.018, 1.1, (0, 0, 0.55), LED, 6)]
    for i in range(8):
        a, b = i / 8 * math.tau, (i + 1) / 8 * math.tau
        o.append(huelle([(0, 0, 1.12), (math.cos(a) * 0.55, math.sin(a) * 0.55, 0.82), (math.cos(b) * 0.55, math.sin(b) * 0.55, 0.82), (0, 0, 1.0)], BLAU if i % 2 else GELB))
    return o
def topf():
    return [cyl(0.24, 0.26, (0, 0, 0.13), MET2, 10, r2=0.27), cyl(0.22, 0.02, (0, 0, 0.262), SCHW, 10), box((0.12, 0.05, 0.04), (0.32, 0, 0.2), MET2), box((0.12, 0.05, 0.04), (-0.32, 0, 0.2), MET2)]
def saege():
    zz = [(-0.6, 0.0)] + [(-0.6 + i * 0.06 + 0.03 * (i % 2), -0.05 if i % 2 else 0.0) for i in range(1, 20)] + [(0.58, 0.0), (0.6, 0.2), (-0.6, 0.12)]
    return [prism(zz, 0.03, (0, 0, 0.1), MET, plane='XZ'), box((0.1, 0.06, 0.34), (-0.66, 0, 0.14), W3), box((0.1, 0.06, 0.34), (0.66, 0, 0.18), W3)]

haufen = [(0, 0, 0)]
k = [knolle((0, 0, 0.05), 0.75, 0.6, 0.42, SEIL, 10, 4)]
k += versetz(stiefel(), (-0.45, 0.35, 0.2), (0.3, 0.7, 0.4)) + versetz(uhr(), (0.3, 0.42, 0.28), (-0.25, 0.3, -0.2)) + versetz(topf(), (0.0, -0.05, 0.42), (0.35, -0.2, 0))
for i in range(6): k += versetz(loeffel(0.42, MET if i % 2 else GOLD), (r(-0.6, 0.6), r(-0.1, 0.5), 0.3), (r(-1, 1), r(-1.2, 1.2), r(0, 3)))
nimm(k, "Beute0")
k = versetz(schirm(), (-0.15, -0.45, 0.2), (0.45, 0.35, 0)) + versetz(saege(), (0.55, -0.2, 0.62), (0.2, 0.75, 0.5)) + versetz(stiefel(BLAU), (0.8, 0.35, 0.0), (0, 0, -0.9))
k += [ast((-0.9, -0.3, 0.12), (0.2, 0.55, 0.16), 0.12, m=RI2), ast((-0.95, 0.1, 0.12), (0.3, -0.55, 0.32), 0.12, m=RI)]
nimm(k, "Beute1")
k = [box((0.8, 0.5, 0.5), (0.95, -0.55, 0.25), W2, 0.02, rot=(0, 0, 0.3)), cyl(0.09, 0.06, (0.8, -0.27, 0.3), MET, 8, rot=(math.pi / 2, 0, 0.3))]  # Kommode mit offener Schublade
k += versetz([box((0.7, 0.4, 0.18), (0, 0, 0), W1), box((0.6, 0.3, 0.06), (0, 0, 0.09), ROT)], (1.05, -0.15, 0.36), (0, 0, 0.3))
k += versetz([cyl(0.05, 1.3, (0, 0, 0.65), W3, 6), cyl(0.3, 0.34, (0, 0, 1.4), GELB, 9, r2=0.17), cyl(0.2, 0.05, (0, 0, 0.02), W3, 8)], (-0.95, -0.5, 0), (0.1, 0.18, 0))
k += versetz(uhr(), (0.95, -0.6, 0.52), (0, 0, 0.6), 0.8)
nimm(k, "Beute2")
k = []  # Unordnung am Boden
for i in range(9): k += banane((r(-1.8, 1.8), r(-0.6, 0.9), 0.07), (math.pi / 2 + r(-0.3, 0.3), 0, r(0, 6)), 1.0)
k += versetz([cyl(0.2, 0.34, (0, 0, 0.17), MET, 10, r2=0.25), cyl(0.22, 0.02, (0, 0, 0.342), MET2, 10)], (1.5, 0.7, 0.24), (0, 1.5, 0.4))
k += [huelle([(-1.7, 0.2, 0.05), (-0.9, 0.5, 0.05), (-1.0, -0.4, 0.05), (-1.6, -0.5, 0.05), (-1.35, 0.0, 0.16)], LILA), huelle([(0.5, 0.9, 0.05), (0.9, 0.95, 0.05), (0.8, 0.6, 0.05), (0.7, 0.8, 0.13)], WEISS)]
nimm(k, "Unordnung")
# Kinderstube: Wiege (wippt, Ursprung unten Mitte) und Leine mit Windeln und Socken
k = [prism([(-0.42, 0.42), (-0.3, 0.12), (0, 0.02), (0.3, 0.12), (0.42, 0.42), (0.34, 0.46), (0.25, 0.2), (0, 0.1), (-0.25, 0.2), (-0.34, 0.46)], 0.06, (x, 0, 0), W3) for x in (-0.36, 0.36)]
k += [brett((-0.5, y, z), (0.5, y, z), 0.2, 0.04, m) for y, z, m in ((-0.38, 0.42, W1), (-0.3, 0.24, W2), (-0.12, 0.12, W1), (0.12, 0.12, W2), (0.3, 0.24, W1), (0.38, 0.42, W2))]
k += [huelle([(-0.42, -0.28, 0.26), (-0.42, 0.28, 0.26), (0.42, 0.28, 0.26), (0.42, -0.28, 0.26), (0.3, 0, 0.42), (-0.3, 0, 0.4)], WEISS), huelle([(-0.05, -0.3, 0.33), (-0.05, 0.3, 0.33), (0.44, 0.3, 0.33), (0.44, -0.3, 0.33), (0.1, 0, 0.52), (0.4, 0, 0.48)], GELB)]
nimm(k, "Wiege")
k = [ast((-1.3, 0, 0), (-1.38, 0, 1.75), 0.05), ast((1.3, 0, 0), (1.4, 0, 1.85), 0.05), glied([(-1.38, 0, 1.7), (-0.5, 0, 1.5), (0.5, 0, 1.52), (1.4, 0, 1.8)], 0.02, SEIL, 5)]
for i, x in enumerate((-0.95, -0.5, -0.05, 0.4, 0.85)):
    z = 1.5 + 0.1 * abs(x); m = [WEISS, ROT, WEISS, BLAU, GELB][i]
    if i % 2: k.append(prism([(x - 0.08, z), (x + 0.08, z), (x + 0.08, z - 0.25), (x + 0.22, z - 0.32), (x + 0.2, z - 0.42), (x - 0.08, z - 0.4)], 0.05, m=m, plane='XZ'))
    else: k.append(huelle([(x - 0.19, 0.02, z + 0.02), (x + 0.19, 0.02, z + 0.02), (x + 0.15, 0.03, z - 0.4), (x - 0.15, -0.02, z - 0.42), (x, 0.06, z - 0.2)], m))
nimm(k, "Leine")

# ---------------------------------------------------------------- Theater
k = []
for i in range(9):
    y = -1.3 + i * 0.34
    k.append(brett((-2.5 + r(-0.12, 0.08), y, 0.42 + r(-0.015, 0.015)), (2.5 + r(-0.08, 0.12), y, 0.44 + r(-0.015, 0.015)), 0.32, 0.08, HOLZ[i % 3]))
for x in (-2.2, 0, 2.2):
    for y in (-1.1, 1.2): k.append(cyl(0.16, 0.4, (x, y, 0.2), RI, 7))
k += [ast((-2.6, 1.15, 0), (-2.5, 1.1, 3.2), 0.1), ast((2.6, 1.15, 0), (2.45, 1.1, 3.35), 0.1), ast((-2.75, 1.1, 3.05), (2.7, 1.1, 3.3), 0.09), ast((-2.5, -1.4, 0), (-2.4, -1.4, 3.0), 0.09), ast((2.5, -1.4, 0), (2.5, -1.4, 3.1), 0.09), ast((-2.6, -1.4, 2.85), (2.65, -1.4, 3.05), 0.08)]
for i in range(11):  # bemalte Rückwand
    x = -2.3 + i * 0.46
    k.append(brett((x, -1.45, 0.4), (x + r(-0.06, 0.06), -1.45, 2.75 + r(-0.12, 0.12)), 0.45, 0.05, BLAU if i % 2 else mat("PlankHimmel", (0.45, 0.68, 0.85)), dreh=0))
k += [cyl(0.36, 0.04, (1.5, -1.38, 2.2), GELB, 12, rot=(math.pi / 2, 0, 0)), huelle([(-2.3, -1.4, 0.45), (2.3, -1.4, 0.45), (2.3, -1.4, 0.8), (0.9, -1.4, 1.1), (-0.4, -1.4, 0.95), (-1.4, -1.4, 1.2), (-2.3, -1.4, 0.9), (-2.3, -1.35, 0.45), (2.3, -1.35, 0.45), (2.3, -1.35, 0.8), (0.9, -1.35, 1.1), (-0.4, -1.35, 0.95), (-1.4, -1.35, 1.2), (-2.3, -1.35, 0.9)], BLATT)]
k.append(brett((-1.1, 1.14, 3.42), (1.15, 1.16, 3.56), 0.5, 0.06, W1, dreh=math.pi / 2))
for i in range(4): k += banane((-1.6 + i * 1.07, 1.2, 3.05), (0, r(-0.4, 0.4), 0), 1.2)
nimm(k, "Buehne")
for s, nm in ((-1, "VorhangL"), (1, "VorhangR")):  # Falten-Vorhang, Ursprung außen oben: scale.x zieht ihn auf
    pts = []
    k = []
    for i in range(7):
        x0, x1 = s * (2.42 - i * 0.345), s * (2.42 - (i + 1) * 0.345); y = 0.08 if i % 2 else -0.05
        k.append(huelle([(x0, 1.05, 3.05), (x1, 1.05, 3.05), ((x0 + x1) / 2, 1.05 + y, 3.05), (x0, 1.05 + y * 0.4, 0.5 + r(0, 0.08)), (x1, 1.05 + y * 0.4, 0.5 + r(0, 0.08)), ((x0 + x1) / 2, 1.08 + y * 1.6, 0.47), ((x0 + x1) / 2, 1.0, 0.5)], ROT if i % 2 else mat("ClothWeinrot", (0.62, 0.13, 0.13))))
    nimm(k, nm, (s * 2.42, 1.05, 3.05))
def pappe(pts, m, m2=W2):  # Pappaufsteller auf einem Klotz
    return [prism(pts, 0.05, (0, 0, 0), m, plane='XZ')]
k = pappe([(-0.14, 0), (0.14, 0), (0.1, 1.0), (-0.1, 1.0)], W3) + pappe([(-0.6, 0.85), (0.6, 0.8), (0.3, 1.25), (0.48, 1.22), (0.2, 1.62), (0.02, 2.0), (-0.22, 1.6), (-0.46, 1.25), (-0.28, 1.28)], BLATT) + [auf(box((0.5, 0.3, 0.02), (0, 0, 0.01), W2), 0, 0, (0.01, 0.01, 0.01), W2)]
nimm(k, "PappBaum")
k = pappe([(-0.42, 0.3), (0.42, 0.3), (0.5, 0.75), (0.28, 1.3), (-0.3, 1.32), (-0.52, 0.8)], RI2) + [scheibe(k_ := box((1.2, 0.04, 1.5), (0, 0.0, 0.8), None), x, 1.0, 0.18, 0.2, WEISS) for x in (-0.17, 0.17)]
bpy.data.objects.remove(k_, do_unlink=True)
k += [box((0.07, 0.04, 0.09), (-0.15, 0.05, 0.99), SCHW), box((0.07, 0.04, 0.09), (0.19, 0.05, 0.99), SCHW), box((0.34, 0.04, 0.07), (0, 0.04, 0.68), SCHW, rot=(0, 0.1, 0)), box((0.3, 0.05, 0.05), (-0.2, 0.05, 1.18), SCHW, rot=(0, 0.35, 0)), box((0.3, 0.05, 0.05), (0.2, 0.05, 1.18), SCHW, rot=(0, -0.35, 0)), brett((-0.3, -0.03, 0), (-0.3, -0.03, 0.5), 0.1, 0.05), brett((0.3, -0.03, 0), (0.3, -0.03, 0.5), 0.1, 0.05)]
nimm(k, "PappBoss")
k = [ast((0, 0, -0.45), (0, 0, 0.45), 0.035, m=RI2)] + banane((0, 0.1, 0.42), (0.0, 0.0, math.pi / 2), 1.5)
nimm(k, "BananenAxt")
k = [knolle((0, 0, 0.24), 0.26, 0.22, 0.26, SEIL, 9, 5), cyl(0.09, 0.12, (0, 0, 0.52), SEIL, 7, r2=0.14), cyl(0.12, 0.02, (0, 0.215, 0.26), GOLD, 10, rot=(math.pi / 2, 0, 0))]
nimm(k, "GeldSack")
k = [huelle([(-0.38, 0, 0), (0, 0, 0.17), (0.28, 0, 0.05), (0, 0, -0.16), (0, 0.06, 0), (0, -0.06, 0)], BLAU), huelle([(0.24, 0, 0), (0.5, 0, 0.18), (0.42, 0, 0), (0.5, 0, -0.18), (0.3, 0.03, 0)], BLAU), kugel((-0.24, 0.05, 0.05), 0.03, SCHW), kugel((-0.24, -0.05, 0.05), 0.03, SCHW)]
nimm(k, "PappFisch")
k = [ast((0, 0, 0), (0.05, 0, 1.5), 0.05), ast((0.05, 0, 1.45), (0.4, 0, 1.52), 0.035), topf()[0]]
k[2].matrix_world = Matrix.Translation((0.38, 0, 1.38)) @ Matrix.Rotation(math.pi, 4, 'X') @ Matrix.Scale(0.8, 4) @ k[2].matrix_world
k += [glied([(0.38, 0, 1.5), (0.38, 0, 1.3)], 0.012, SEIL, 5)] + versetz(loeffel(0.3), (0.38, 0, 1.05), (math.pi, 0, 0))[0:0] + [glied([(0.38, 0, 1.3), (0.38, 0, 1.08)], 0.015, SEIL, 5), kugel((0.38, 0, 1.05), 0.05, GOLD)]
nimm(k, "Glocke")
k = [cyl(0.24, 0.36, (0, 0, 0.18), RI, 8), cyl(0.2, 0.02, (0, 0, 0.365), ST, 8)]
nimm(k, "Hocker")

# ---------------------------------------------------------------- Das schiefe Affen-Camp: sechs Bauten nach dem Vorbild der Spieler
k = [cyl(0.2, 0.12, (math.cos(a) * 0.72, math.sin(a) * 0.72, 0.06), STE, 6, rot=(r(-0.2, 0.2), r(-0.2, 0.2), a)) for a in [i / 9 * math.tau for i in range(9)]]
for i in range(9): a = i / 9 * math.tau; k += banane((math.cos(a) * 0.2, math.sin(a) * 0.2, 0.24 + 0.03 * (i % 2)), (0, -1.1, a + math.pi), 1.5)  # Lagerfeuer aus Bananen
nimm(k, "Lager0")
k = [ast((-1.0, 0.45, 0), (-1.12, 0.5, 2.0), 0.07), ast((1.0, 0.45, 0), (1.05, 0.5, 1.7), 0.07), ast((-1.0, -0.6, 0), (-0.95, -0.65, 2.3), 0.07), ast((1.05, -0.6, 0), (1.15, -0.6, 2.0), 0.07)]
k += [brett((-1.2, 0.5 - i * 0.3, 0.95 + r(-0.03, 0.03)), (1.2, 0.5 - i * 0.3, 0.78 + r(-0.03, 0.03)), 0.28, 0.06) for i in range(3)] + [brett((-0.95 + i * 0.38, 0.52, 0.05), (-0.98 + i * 0.4, 0.55, 0.88), 0.34, 0.05, dreh=0) for i in range(6)]
for i in range(6):  # gestreiftes Dach
    x = -1.35 + i * 0.47; z = 2.2 - i * 0.055
    k.append(huelle([(x, -0.85, z + 0.25), (x + 0.45, -0.85, z + 0.2), (x, 0.95, z - 0.25), (x + 0.45, 0.95, z - 0.3), (x + 0.2, 0, z + 0.12), (x + 0.22, 1.0, z - 0.45)], ROT if i % 2 else WEISS))
for i in range(5): k += banane((-0.8 + i * 0.36, 0.2, 1.02 - i * 0.02), (1.3, 0, r(0, 3)), 1.2)
nimm(k, "Lager1")  # Laden, der nur Bananen verkauft
k = [ast((-1.1, 0, 0), (-1.05, 0, 1.6), 0.1), ast((0.9, 0, 0), (1.0, 0, 1.5), 0.1), brett((-1.8, -0.1, 0.75), (1.7, -0.05, 0.9), 0.7, 0.1, W1), ast((-1.5, 0.3, 0), (-1.45, 0.25, 0.75), 0.08), ast((1.4, 0.3, 0), (1.4, 0.25, 0.85), 0.08), ast((-1.5, -0.4, 0), (-1.45, -0.35, 0.75), 0.08), ast((1.4, -0.4, 0), (1.4, -0.35, 0.85), 0.08), ast((0.2, -0.05, 1.02), (1.9, 0, 1.12), 0.17, m=RI2)]
nimm(k, "Lager2")  # Säge ohne Zähne
k = [cyl(0.55, 0.05, (0, 0, 0), ST, 14, rot=(math.pi / 2, 0, 0)), cyl(0.12, 0.12, (0, 0, 0), W3, 8, rot=(math.pi / 2, 0, 0))] + [kugel((math.cos(a) * 0.55, 0, math.sin(a) * 0.55), 0.09, W2, 1, 0.5, 1) for a in [i / 12 * math.tau for i in range(12)]]
nimm(k, "LagerRad")
k = []  # Aussichtsturm, 1,9 m hoch und sehr stolz
for x, y in ((-0.7, -0.6), (0.7, -0.6), (-0.7, 0.6), (0.7, 0.6)): k.append(ast((x * 1.25, y * 1.25, 0), (x + 0.3, y, 2.5 + x * 0.12), 0.08))
k += [brett((-0.65, -0.65 + i * 0.32, 1.85), (1.25, -0.65 + i * 0.32, 2.05), 0.31, 0.06) for i in range(5)] + [ast((-0.85, 0.72, 0.4), (0.95, 0.65, 1.7), 0.05), ast((0.9, 0.72, 0.4), (-0.45, 0.62, 1.7), 0.05)]
k += [ast((-0.45, 0.65, 2.4), (1.05, 0.62, 2.6), 0.05), ast((-0.45, -0.65, 2.4), (1.05, -0.62, 2.6), 0.05)] + [brett((-0.3, 1.0, 0.3 + i * 0.35), (0.35, 0.92, 0.33 + i * 0.35 + r(-0.05, 0.05)), 0.1, 0.05) for i in range(5)] + [ast((-0.25, 1.05, 0), (-0.05, 0.75, 1.95), 0.045), ast((0.3, 1.05, 0), (0.5, 0.75, 2.0), 0.045)]
k += versetz([cyl(0.07, 0.6, (0, 0, 0), LED, 7, r2=0.1)], (0.35, 0.75, 2.75), (math.pi / 2 + 0.1, 0, 0.2))
nimm(k, "Lager3")
k = [glied([(0, 0, 0), (0.1, 0, 0.9), (-0.05, 0, 1.8), (0.12, 0, 2.7)], [0.75, 0.62, 0.5, 0.36], W2, 9), huelle([(-0.5, -0.45, 2.62), (0.7, -0.45, 2.7), (0.7, 0.45, 2.7), (-0.5, 0.45, 2.62), (0.15, 0, 3.45)], STR), box((0.45, 0.06, 0.85), (0.02, 0.68, 0.42), W3, rot=(0.1, 0.12, 0)), ast((0.08, 0.2, 2.35), (0.1, 0.72, 2.38), 0.06)]
for i in range(6): k.append(brett((-0.55 + r(0, 0.1), 0.55, 0.9 + i * 0.28), (0.5, 0.5, 0.92 + i * 0.28 + r(-0.08, 0.08)), 0.1, 0.05, W1)) if i in (1, 4) else None
nimm([x for x in k if x], "Lager4")  # Windmühle
k = [kugel((0, 0.02, 0), 0.12, W3)]
for i in range(4):
    a = i * math.pi / 2; c, s = math.cos(a), math.sin(a)
    k += [ast((0, 0, 0), (c * 1.3, 0, s * 1.3), 0.035, knick=0.03), huelle([(c * 0.35, 0.03, s * 0.35), (c * 1.4, 0.0, s * 1.4), (c * 0.9 - s * 0.36, 0.05, s * 0.9 + c * 0.36), (c * 0.5 - s * 0.24, -0.02, s * 0.5 + c * 0.24), (c * 0.8, 0.06, s * 0.8)], BLATT if i % 2 else BLATT2)]
nimm(k, "LagerFluegel")
k = [cyl(0.9, 0.35, (0, 0, 0.17), STE, 9, r2=0.75)]  # Denkmal: ein Affe hat euch nachgebaut (Strichmann aus Ästen mit Mütze)
k += [ast((-0.18, 0, 0.35), (-0.08, 0, 1.1), 0.08), ast((0.2, 0, 0.35), (0.06, 0, 1.1), 0.08), ast((0, 0, 1.05), (0, 0, 1.75), 0.14), ast((0, 0, 1.6), (-0.6, 0.1, 1.95), 0.06), ast((0, 0, 1.6), (0.55, 0.2, 1.3), 0.06), knolle((0, 0.02, 2.05), 0.26, 0.24, 0.26, ST, 9, 5), cyl(0.27, 0.2, (0, 0, 2.27), ROT, 9, r2=0.16), kugel((0, 0, 2.42), 0.08, WEISS),
      kugel((-0.09, 0.24, 2.08), 0.04, SCHW), kugel((0.1, 0.24, 2.1), 0.05, SCHW), huelle([(-0.2, 0.16, 1.98), (0.2, 0.16, 1.98), (0.12, 0.2, 1.68), (-0.1, 0.2, 1.72), (0, 0.27, 1.9)], STR), ast((-0.62, 0.1, 1.5), (-0.6, 0.1, 2.5), 0.035)] + versetz(banane((0, 0, 0), (0, 0, 0), 1.6), (-0.6, 0.1, 2.5), (0, 0, 0.2))
nimm(k, "Lager5")
k = [ast((0, 0, -0.4), (0.02, 0, 0.4), 0.032, m=RI2), ast((0.02, 0, 0.3), (0.2, 0, 0.42), 0.022, m=RI2)]
nimm(k, "Stock")
k = [cyl(0.3, 0.55, (0, 0, 0.27), RI, 8, r2=0.26), cyl(0.24, 0.02, (0, 0, 0.55), ST, 8)] + [brett((x, 0.2, 0.56), (x + 0.1, 0.32, 0.6), 0.06, 0.02, ST) for x in (-0.1, 0.05)]
nimm(k, "Hackklotz")

# ---------------------------------------------------------------- acht Quatsch-Hüte (Unterkante z=0, Weite wie die Hüte aus look.py: Radius 0.2)
def hut(o, i): nimm(o, "Quatsch%d" % i)
hut([cyl(0.15, 0.2, (0, 0, 0.12), MET, 12, r2=0.0001), knolle((0, 0, 0.06), 0.27, 0.27, 0.2, MET, 12, 5), cyl(0.29, 0.03, (0, 0, 0.02), MET2, 12), box((0.1, 0.05, 0.03), (0.33, 0, 0.03), MET2), box((0.1, 0.05, 0.03), (-0.33, 0, 0.03), MET2)] + [kugel((math.cos(a) * 0.23, math.sin(a) * 0.23, 0.14), 0.025, SCHW) for a in [i / 8 * math.tau for i in range(8)]], 0)  # Nudelsieb
hut([cyl(0.26, 0.3, (0, 0, 0.15), TON, 10, r2=0.2), cyl(0.28, 0.06, (0, 0, 0.02), TON, 10), glied([(0, 0, 0.3), (0.03, 0, 0.5), (0.0, 0, 0.66)], 0.022, BLATT, 5)] + [kugel((math.cos(a) * 0.1, 0.0, 0.68 + math.sin(a) * 0.1), 0.06, GELB, 1, 0.5, 1) for a in [i / 6 * math.tau for i in range(6)]] + [kugel((0, 0.03, 0.68), 0.055, W3), huelle([(0.02, 0, 0.42), (0.2, 0.03, 0.5), (0.1, -0.05, 0.42), (0.12, 0.05, 0.55)], BLATT2)], 1)  # Blumentopf
hut(versetz(stiefel(), (0, -0.02, 0.0), (0, 0, 0), 1.15), 2)  # Gummistiefel
hut([cyl(0.28, 0.34, (0, 0, 0.17), MET, 11, r2=0.21), cyl(0.3, 0.04, (0, 0, 0.01), MET2, 11), glied([(0.29, 0, 0.03), (0.2, 0.3, -0.03), (-0.2, 0.3, -0.03), (-0.29, 0, 0.03)], 0.014, MET2, 5)], 3)  # Eimer
hut([cyl(0.32, 0.34, (0, 0, 0.14), GELB, 10, r2=0.15), cyl(0.33, 0.03, (0, 0, -0.02), ROT, 10), cyl(0.16, 0.03, (0, 0, 0.31), ROT, 10)] + [kugel((math.cos(a) * 0.32, math.sin(a) * 0.32, -0.06), 0.03, ROT) for a in [i / 10 * math.tau for i in range(10)]], 4)  # Lampenschirm
hut([box((0.34, 0.32, 0.3), (0, 0, 0.17), BLAU, 0.01), huelle([(-0.25, -0.24, 0.32), (0.25, -0.24, 0.32), (-0.25, 0.24, 0.32), (0.25, 0.24, 0.32), (0, -0.24, 0.55), (0, 0.24, 0.55)], ROT), cyl(0.07, 0.02, (0, 0.165, 0.2), SCHW, 10, rot=(math.pi / 2, 0, 0)), glied([(0, 0.16, 0.09), (0, 0.25, 0.09)], 0.015, W3, 5), kugel((0, 0.02, 0.62), 0.09, GELB, 1, 1.3, 1), huelle([(0.02, 0.13, 0.64), (-0.02, 0.13, 0.64), (0, 0.22, 0.62), (0, 0.13, 0.6)], GUM), cyl(0.21, 0.04, (0, 0, 0.0), W2, 9)], 5)  # Vogelhaus
hut([knolle((0, 0, 0.03), 0.24, 0.24, 0.2, GUM, 10, 5), cyl(0.25, 0.03, (0, 0, 0.01), mat("RubberDunkel", (0.6, 0.18, 0.12)), 10), cyl(0.028, 0.6, (0, 0, 0.5), W1, 6)], 6)  # Pömpel
hut([huelle([(-0.16, -0.36, 0.1), (0.16, -0.36, 0.1), (-0.2, 0.1, 0.03), (0.2, 0.1, 0.03), (0, 0.46, 0.12), (0, -0.1, 0.3), (0, 0.15, 0.28), (0, -0.42, 0.14)], BLAU), huelle([(0, -0.38, 0.14), (0.24, -0.62, 0.3), (-0.24, -0.62, 0.3), (0, -0.55, 0.12), (0, -0.44, 0.2)], BLAU), huelle([(0, -0.15, 0.27), (0, 0.14, 0.27), (0, -0.14, 0.45), (0.03, 0, 0.27)], GRUEN), kugel((0.12, 0.27, 0.2), 0.055, WEISS), kugel((-0.12, 0.27, 0.2), 0.055, WEISS), kugel((0.15, 0.3, 0.2), 0.03, SCHW), kugel((-0.15, 0.3, 0.2), 0.03, SCHW)], 7)  # Fisch
k = [ast((-1.45, 0, 0), (-1.5, 0, 1.75), 0.08), ast((1.45, 0, 0), (1.5, 0, 1.65), 0.08)]
for z in (0.62, 1.4): k.append(brett((-1.6, 0, z), (1.6, 0, z + 0.06), 0.42, 0.06, W1))
nimm(k, "QuatschRegal")

# ---------------------------------------------------------------- Waschbär auf vier Pfoten (0.75 m lang, wächst im Spiel)
FUR = mat("Fur", (0.55, 0.55, 0.58)); FURD = mat("FurDark", (0.22, 0.22, 0.25)); FURL = mat("FurLight", (0.9, 0.9, 0.88)); NOSE = mat("PupilNase", (0.06, 0.05, 0.05))
H = 0.42
k = [loft_pfad([(V(0, -0.36, H - 0.02), 0.07, 0.08), (V(0, -0.26, H), 0.18, 0.18), (V(0, -0.05, H + 0.02), 0.2, 0.2), (V(0, 0.16, H + 0.01), 0.165, 0.165), (V(0, 0.27, H + 0.04), 0.1, 0.11)], FUR, 10, vorn=V(0, 0, 1)),
     knolle((0, -0.03, H - 0.09), 0.14, 0.24, 0.1, FURL, 9, 4), cyl(0.125, 0.05, (0, 0.24, H + 0.03), ROT, 9, rot=(math.pi / 2 - 0.2, 0, 0)), huelle([(-0.09, 0.27, H - 0.02), (0.09, 0.27, H - 0.02), (0, 0.32, H - 0.16), (0, 0.25, H)], ROT)]
nimm(k, "WbKoerper", (0, 0, H))
K = V(0, 0.33, H + 0.13)
kopf = knolle(K, 0.2, 0.15, 0.155, FUR, 11, 5)
sn = huelle([K + V(a * 0.1, 0.08, 0.0) for a in (-1, 1)] + [K + V(a * 0.1, 0.09, -0.11) for a in (-1, 1)] + [K + V(a * 0.045, 0.22, -0.035) for a in (-1, 1)] + [K + V(a * 0.04, 0.21, -0.09) for a in (-1, 1)] + [K + V(0, 0.15, 0.03)], FURL)
k = [kopf, sn, kugel(K + V(0, 0.235, -0.045), 0.035, NOSE, 1.2, 0.8, 0.8)]
for s in (-1, 1):
    ma = scheibe(kopf, K.x + s * 0.085, K.z + 0.03, 0.14, 0.11, FURD, rot=0.35 * s)
    k += [ma, *auge(ma, K.x + s * 0.078, K.z + 0.035, 0.075, 0.085, -0.008 * s), huelle([K + V(s * 0.15, 0.06, 0.0), K + V(s * 0.15, 0.07, -0.1), K + V(s * 0.27, 0.0, -0.07), K + V(s * 0.17, -0.04, -0.03), K + V(s * 0.2, 0.0, -0.13)], FURL),
          huelle([K + V(s * (0.12 + 0.06 * math.cos(w)), d, 0.16 + 0.065 * math.sin(w)) for w in [i * math.pi / 4 for i in range(8)] for d in (-0.03, 0.02)], FURD), huelle([K + V(s * (0.12 + 0.035 * math.cos(w)), 0.032, 0.163 + 0.038 * math.sin(w)) for w in [i * math.pi / 3 for i in range(6)]] + [K + V(s * 0.12, 0.0, 0.16)], FURL)]
nimm(k, "WbKopf", (0, 0.24, H + 0.06))
for nm, x, y in (("WbBeinVL", -0.11, 0.17), ("WbBeinVR", 0.11, 0.17), ("WbBeinHL", -0.12, -0.2), ("WbBeinHR", 0.12, -0.2)):
    nimm([glied([(x, y, H - 0.04), (x * 1.08, y + 0.01, H - 0.2), (x * 1.08, y, 0.06)], [0.075, 0.055, 0.045], FURD, 7), huelle([(x * 1.08 + a * 0.05, y + b, c) for a in (-1, 1) for b, c in ((-0.045, 0.08), (-0.045, 0.0), (0.09, 0.0), (0.07, 0.06))], FURD)], nm, (x, y, H - 0.06))
pf = [V(0, -0.33, H), V(0, -0.45, H + 0.06), V(0, -0.57, H + 0.14), V(0, -0.67, H + 0.24), V(0, -0.74, H + 0.35), V(0, -0.77, H + 0.46)]; rr = [0.06, 0.1, 0.115, 0.11, 0.085, 0.025]
nimm([loft_pfad([(pf[i], rr[i], rr[i]), (pf[i + 1], rr[i + 1], rr[i + 1])], FURD if i % 2 else FUR, 9) for i in range(5)], "WbSchwanz", (0, -0.3, H))
# Waschwannen-Bass: Eimer, Besenstiel, eine Schnur
k = versetz([cyl(0.2, 0.24, (0, 0, 0.12), MET, 11, r2=0.15), cyl(0.21, 0.03, (0, 0, 0.02), MET2, 11)], (0, 0, 0)) + [ast((0.0, -0.17, 0.0), (0.0, -0.3, 1.1), 0.022, m=W1, knick=0.0), glied([(0, 0, 0.24), (0, -0.29, 1.06)], 0.007, PAP, 4)]
nimm(k, "WannenBass")
# Mülltonnen aus Holz, Deckel einzeln (klappert)
def tonne(x): return [cyl(0.34, 0.85, (x, 0, 0.43), W2, 10, r2=0.4), cyl(0.375, 0.06, (x, 0, 0.2), MET2, 10), cyl(0.405, 0.06, (x, 0, 0.7), MET2, 10), cyl(0.36, 0.02, (x, 0, 0.86), ERD, 10)]
k = tonne(0) + [banane((-0.1, 0.3, 0.9), (0.5, 0.2, 1.0))[0], huelle([(0.05, 0.0, 0.86), (0.25, 0.1, 0.86), (0.2, -0.15, 0.86), (0.18, 0, 1.05)], PAP)] + versetz(loeffel(0.35), (-0.05, -0.15, 0.8), (0.3, 0.4, 0))
nimm(k, "Tonne")
nimm([cyl(0.43, 0.06, (0, 0, 0.03), W3, 10), cyl(0.43, 0.04, (0, 0, 0.07), W1, 10, r2=0.3), box((0.22, 0.06, 0.06), (0, 0, 0.13), MET2)], "TonneDeckel")
# Babymützchen mit Schleife (Affenkopf-Raum wie die Hüte)
nimm([knolle((0, -0.03, 0.02), 0.31, 0.28, 0.22, WEISS, 10, 5), cyl(0.31, 0.05, (0, 0, 0.0), GELB, 11), huelle([(0, 0.27, 0.05), (0.16, 0.3, 0.14), (0.16, 0.3, -0.03), (0.02, 0.33, 0.05)], GELB), huelle([(0, 0.27, 0.05), (-0.16, 0.3, 0.14), (-0.16, 0.3, -0.03), (-0.02, 0.33, 0.05)], GELB)], "BabyMuetze")

export(os.path.join(D, "..", "models", "affendorf.glb"), out)
if "--bild" in sys.argv:  # Übersicht zum Anschauen
    x = 0.0; z = 0.0
    for o in out:
        w = max(o.dimensions.x, 1.0)
        if x + w > 30: x = 0; z -= 6.0
        o.location.x += x + w / 2; o.location.z += z; x += w + 0.7
    bpy.context.view_layer.update()
    render_icon(sys.argv[-1], out, 1900, cam_dir=(0.25, 1.6, 0.35))
print("OK", len(out), sum(len(o.data.polygons) for o in out))
