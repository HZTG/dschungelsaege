# Update 69 Haende & Look: Huete (Ursprung = Kopf-Oberseite, Front +Y), Bart-Verlaengerungen (Material "Beard"),
# Handschuh (Material "Glove", Godot faerbt), Papier-Karte zum Halten. Icons hut_N.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")
BLK = mat("HutSchwarz", (0.12, 0.11, 0.12)); RIB = mat("BandRot", (0.75, 0.15, 0.15)); LEA = mat("LederBraun", (0.55, 0.35, 0.18))
LEA2 = mat("LederDunkel", (0.35, 0.22, 0.12)); WHITE = mat("Weiss", (0.96, 0.96, 0.94)); GOLD = mat("Gold", (0.95, 0.75, 0.25), 0.9, 0.3)
BAN = mat("Banane", (0.98, 0.85, 0.25)); BANT = mat("BananeSpitze", (0.4, 0.3, 0.12)); PRED = mat("PilzRot", (0.85, 0.15, 0.15))
IRON = mat("Eisen", (0.62, 0.64, 0.68), 0.8, 0.35); HORN = mat("Horn", (0.95, 0.9, 0.78)); STRAW = mat("Stroh", (0.9, 0.78, 0.42))
C1 = mat("Rot", (0.9, 0.25, 0.2)); C2 = mat("Gelb", (0.98, 0.82, 0.3)); C3 = mat("Blau", (0.25, 0.5, 0.9)); C4 = mat("Gruen", (0.3, 0.7, 0.35))
PINK = mat("Pink", (1.0, 0.55, 0.75)); LEAF = mat("Blatt", (0.3, 0.6, 0.25)); BEARD = mat("Beard", (0.42, 0.18, 0.06))
GLOVE = mat("Glove", (0.9, 0.9, 0.9)); PAPER = mat("Papier", (0.93, 0.86, 0.68)); INK = mat("Tinte", (0.45, 0.3, 0.18))

huete = []
def hut(objs, name):
    huete.append(join(objs, name))

# Runde 222: Hüte in Kopfform. Der Rand (Unterseite) liegt immer auf z = RAND und ist zu, figurbau.gd drückt Haut und Haare darunter.
# Ursprung wie bisher = Kopf-Oberseite. RX, RF, RB = Kopf mit Haaren am Rand: Breite, vorn, hinten.
from figur_kit import loft_z, loft_pfad, huelle, kugel, glied, keil, _obj
import bpy, bmesh
RAND, RX, RF, RB = -0.06, 0.252, 0.236, 0.252
pi, sin, cos = math.pi, math.sin, math.cos
HAAR = mat("Haar", (0.42, 0.18, 0.06)); HAAR2 = mat("Haar2", (0.55, 0.26, 0.09))
F1S = mat("F1Strick", (0.8, 0.12, 0.1)); F2S = mat("F2Strick", (0.95, 0.93, 0.88)); F2W = mat("F2Fell", (0.95, 0.93, 0.88))
STRAW2 = mat("StrohDunkel", (0.78, 0.62, 0.28)); BLK2 = mat("HutGrau", (0.24, 0.22, 0.25)); CREME = mat("Creme", (0.97, 0.9, 0.74)); BAND = mat("BananeDunkel", (0.86, 0.66, 0.14))
LEAF2 = mat("BlattHell", (0.5, 0.75, 0.3))


def krone(ringe, m, n=16, falte=None):
    """Kopfteil: ringe = [(z, Faktor der Kopfform)], falte(a, i) = Faktor je Ecke"""
    bm = bmesh.new(); vs = []
    for i, (z, k) in enumerate(ringe):
        r = []
        for j in range(n):
            a = 2 * pi * (j + 0.5) / n - pi / 2
            q = k * (falte(a, i) if falte else 1.0)
            r.append(bm.verts.new((RX * q * cos(a), (RF if sin(a) > 0 else RB) * q * sin(a), z)))
        vs.append(r)
    for a, b in zip(vs, vs[1:]):
        for j in range(n):
            bm.faces.new((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]))
    bm.faces.new(vs[0][::-1]); bm.faces.new(vs[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _obj(bm, m)


def krempe(m, form, n=20, d=0.034, unten=None):
    """Weiche Krempe mit rundem Rand. form(a) = (Breite über die Kopfform hinaus, wie hoch der Rand steht)"""
    bm = bmesh.new(); ringe = []
    for t, dz in ((0.0, 0.0), (0.55, 0.0), (0.93, 0.0), (1.0, 0.5), (0.93, 1.0), (0.55, 1.0), (0.0, 1.0)):
        r = []
        for j in range(n):
            a = 2 * pi * (j + 0.5) / n - pi / 2
            w, h = form(a)
            x, y = RX * 0.94 * cos(a), (RF if sin(a) > 0 else RB) * 0.94 * sin(a)
            r.append(bm.verts.new((x + (w + 0.015) * t * cos(a), y + (w + 0.015) * t * sin(a), RAND + h * t ** 2 + d * dz)))
        ringe.append(r)
    f1 = []
    for a, b in zip(ringe, ringe[1:]):
        f1 += [bm.faces.new((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j])) for j in range(n)]
    bm.faces.new(ringe[0][::-1]); bm.faces.new(ringe[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _obj(bm, m)


def reif(z, k, r, m, n=16, plus=0.0):
    """Runder Wulst um den Kopfteil"""
    return krone([(z - r, k), (z - r * 0.6, k + r * 3.0 + plus), (z + r * 0.6, k + r * 3.0 + plus), (z + r, k)], m, n)


def punkt(a, z, k, r, m, flach=0.45):
    """Flache Kugel außen auf der Kopfform"""
    x, y = RX * k * cos(a), (RF if sin(a) > 0 else RB) * k * sin(a)
    o = ico(r, (0, 0, 0), m, 1, (flach, 1, 1)); o.rotation_euler = (0, 0, a); o.location = (x, y, z)
    return o


# 0 Zylinder: leicht geschwungen, Rand seitlich hochgerollt
hut([krempe(BLK, lambda a: (0.13, 0.055 * cos(a) ** 2)), krone([(RAND, 1.0), (0.05, 0.96), (0.2, 0.94), (0.36, 1.03), (0.385, 1.0), (0.39, 0.9)], BLK),
     krone([(RAND + 0.03, 1.03), (0.035, 0.995), (0.045, 0.96)], RIB), krone([(0.386, 0.97), (0.394, 0.9)], BLK2)], "Hut0")
# 1 Cowboyhut: Kniff oben, Krempe an den Seiten hoch
o = krone([(RAND, 1.0), (0.06, 0.96), (0.15, 0.9), (0.2, 0.74), (0.205, 0.4)], LEA)
for v in o.data.vertices:
    if v.co.z > 0.1:
        v.co.z -= 0.075 * max(0.0, 1 - abs(v.co.x) / 0.11) * (1.0 if v.co.z > 0.18 else 0.4)
        v.co.x *= 1 - 0.18 * max(0.0, v.co.y / 0.2)
hut([o, krempe(LEA, lambda a: (0.21 - 0.02 * cos(a) ** 2, 0.17 * cos(a) ** 4 - 0.035 * sin(a) ** 2)), krone([(RAND + 0.03, 1.035), (0.02, 1.0), (0.028, 0.97)], LEA2),
     punkt(pi / 2, RAND + 0.055, 1.05, 0.034, GOLD, 0.5)], "Hut1")
# 2 Piratenhut: Krempe vorn und hinten hochgeschlagen, goldene Borte, Totenkopf
fl = lambda a: abs(sin(a)) ** 1.5
aus = lambda a: (0.03 + 0.12 * (1 - fl(a)))
hoch_ = lambda a: 0.07 + 0.2 * fl(a)
def klappe(m, dick, z0, z1, plus):
    bm = bmesh.new(); vs = []; n = 24
    for r, z in ((0.9, 0.0), (1.0, 0.0), (1.0, 1.0), (1.0 - dick, 1.0), (1.0 - dick, 0.25), (0.9, 0.25)):
        q = []
        for j in range(n):
            a = 2 * pi * (j + 0.5) / n - pi / 2
            w = aus(a) * (0.45 + 0.55 * z) + plus
            q.append(bm.verts.new((RX * cos(a) * r + w * cos(a) * 1.25 * (r - 0.0), (RF if sin(a) > 0 else RB) * sin(a) * r + w * sin(a) * r, RAND + (z0 + (z1 - z0) * z) * hoch_(a) if z1 != 1.0 or z else RAND)))
        vs.append(q)
    for i in range(len(vs)):
        a, b = vs[i], vs[(i + 1) % len(vs)]
        for j in range(n):
            bm.faces.new((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _obj(bm, m)
sy = RF + aus(pi / 2) * 0.8 + 0.012
hut([krone([(RAND, 1.0), (0.05, 0.96), (0.12, 0.8), (0.16, 0.45)], BLK), klappe(BLK, 0.1, 0.0, 1.0, 0.0), klappe(GOLD, 0.13, 0.9, 1.04, 0.012),
     ico(0.06, (0, sy, 0.055), WHITE, 1, (1, 0.45, 0.92)), box((0.062, 0.05, 0.04), (0, sy, 0.002), WHITE, 0.01), *[ico(0.017, (s * 0.024, sy + 0.022, 0.052), BLK, 1, (1, 0.7, 1.1)) for s in (-1, 1)],
     *[glied([(s * 0.09, sy - 0.02, -0.02), (-s * 0.09, sy - 0.02, 0.115)], 0.012, WHITE, 5) for s in (-1, 1)]], "Hut2")
# 3 Kochmütze: Band und bauschiger Stoff mit Falten
hut([krone([(RAND, 1.0), (RAND + 0.012, 1.04), (0.055, 1.03), (0.065, 0.95)], WHITE),
     krone([(0.04, 0.96), (0.12, 1.12), (0.21, 1.32), (0.29, 1.3), (0.34, 1.0), (0.355, 0.45)], CREME, 24, lambda a, i: 1.0 + (0.045 if i in (1, 2, 3, 4) else 0.0) * cos(a * 12 + pi))], "Hut3")
# 4 Bananenhut: ein Büschel, das über den Kopf hängt
o = [krone([(RAND, 1.0), (RAND + 0.015, 1.03), (0.03, 1.0), (0.1, 0.78), (0.14, 0.4)], BAND)]
for j in range(8):
    a = 2 * pi * (j + 0.5) / 8 - pi / 2
    P = lambda r, z: Vector((RX / 0.25 * r * cos(a), r * sin(a), z))
    o += [loft_pfad([(P(0.03, 0.2), 0.02, 0.02), (P(0.12, 0.175), 0.052, 0.045), (P(0.215, 0.1), 0.062, 0.052), (P(0.27, 0.0), 0.054, 0.046), (P(0.3, -0.055 - 0.02 * (j % 2)), 0.028, 0.026)], BAN, 6),
          loft_pfad([(P(0.299, -0.05 - 0.02 * (j % 2)), 0.024, 0.022), (P(0.312, -0.085 - 0.02 * (j % 2)), 0.014, 0.014)], BANT, 6)]
hut(o + [loft_pfad([(Vector((0, 0, 0.16)), 0.045, 0.045), (Vector((0, 0, 0.22)), 0.03, 0.03), (Vector((0.01, -0.02, 0.29)), 0.024, 0.024)], BANT, 7)], "Hut4")
# 5 Pilzhut: runder Schirm mit heller Unterseite
o = [krone([(RAND, 1.0), (RAND + 0.02, 1.35), (RAND + 0.045, 1.62)], CREME), krone([(RAND + 0.03, 1.6), (RAND + 0.06, 1.7), (0.05, 1.62), (0.13, 1.32), (0.2, 0.85), (0.225, 0.4)], PRED)]
for a, z, k, r in ((0.5, 0.05, 1.64, 0.062), (1.57, 0.13, 1.33, 0.07), (2.7, 0.06, 1.62, 0.055), (3.7, 0.1, 1.45, 0.066), (4.7, 0.04, 1.65, 0.06), (5.5, 0.12, 1.38, 0.062)):
    o.append(punkt(a, z, k, r, WHITE, 0.4))
hut(o + [ico(0.06, (0.03, -0.02, 0.222), WHITE, 1, (1, 1, 0.4))], "Hut5")
# 6 Wikingerhelm: Kuppel, Spangen, geschwungene Hörner
o = [krone([(RAND, 1.0), (0.04, 0.99), (0.11, 0.86), (0.165, 0.58), (0.19, 0.25)], IRON), krone([(RAND, 1.0), (RAND + 0.008, 1.07), (RAND + 0.055, 1.07), (RAND + 0.063, 1.0)], GOLD),
     loft_pfad([(Vector((0, RF * 1.03, -0.01)), 0.03, 0.012), (Vector((0, RF * 0.92, 0.1)), 0.03, 0.012), (Vector((0, RF * 0.6, 0.175)), 0.03, 0.012), (Vector((0, 0, 0.202)), 0.03, 0.012), (Vector((0, -RB * 0.6, 0.175)), 0.03, 0.012), (Vector((0, -RB * 0.92, 0.1)), 0.03, 0.012), (Vector((0, -RB * 1.03, -0.01)), 0.03, 0.012)], GOLD, 6, Vector((1, 0, 0))),
     *[punkt(pi / 2 + a, RAND + 0.032, 1.085, 0.016, IRON, 0.7) for a in (-1.1, -0.65, 0.65, 1.1)]]
for s in (-1, 1):
    o += [loft_pfad([(Vector((s * 0.2, 0, 0.03)), 0.062, 0.062), (Vector((s * 0.29, 0, 0.055)), 0.055, 0.055), (Vector((s * 0.37, 0, 0.13)), 0.042, 0.042), (Vector((s * 0.4, 0.01, 0.22)), 0.026, 0.026), (Vector((s * 0.385, 0.02, 0.3)), 0.008, 0.008)], HORN, 8),
          loft_pfad([(Vector((s * 0.215, 0, 0.032)), 0.074, 0.074), (Vector((s * 0.25, 0, 0.04)), 0.072, 0.072)], GOLD, 8)]
hut(o, "Hut6")
# 7 Strohhut: breite, wellige Krempe in zwei Tönen
hut([krempe(STRAW, lambda a: (0.24, 0.02 * sin(a * 3 + 0.5) - 0.02)), krempe(STRAW2, lambda a: (0.15, 0.011 * sin(a * 3 + 0.5) - 0.01), 20, 0.041), krone([(RAND, 1.0), (0.04, 0.96), (0.09, 0.86), (0.115, 0.6)], STRAW),
     krone([(RAND + 0.03, 1.03), (0.022, 0.995), (0.03, 0.96)], C4)], "Hut7")
# 8 Propellermütze: bunte Felder, kleiner Schirm
o = []
bm_ = [(RAND, 1.0), (0.02, 0.99), (0.08, 0.86), (0.13, 0.58), (0.15, 0.2)]
k0 = krone(bm_, C3, 16)
for m_ in (C1, C2, C4):
    k0.data.materials.append(m_)
for p_ in k0.data.polygons:
    c_ = p_.center
    p_.material_index = int(((math.atan2(c_.y, c_.x) + pi) / (pi / 4)) % 8) % 4 if abs(p_.normal.z) < 0.999 else 0
hut([k0, krone([(RAND, 1.0), (RAND + 0.006, 1.025), (RAND + 0.03, 1.025), (RAND + 0.036, 1.0)], C2),
     krempe(C1, lambda a: (0.13 * max(0.0, sin(a)) ** 0.7 - 0.01, -0.03 * max(0.0, sin(a))), 20, 0.022),
     cyl(0.03, 0.03, (0, 0, 0.16), C1, 8), cyl(0.014, 0.1, (0, 0, 0.21), IRON, 6), ico(0.026, (0, 0, 0.27), C1, 1),
     *[huelle([Vector((s * x, y * s + 0.0, 0.258 + dz + y * s * 0.25)) for x, y in ((0.0, -0.02), (0.0, 0.02), (0.12, -0.06), (0.12, 0.045), (0.22, -0.055), (0.24, 0.0), (0.21, 0.045)) for dz in (-0.009, 0.009)], (C2, C4)[(s + 1) // 2]) for s in (-1, 1)]], "Hut8")
# 9 Partyhut: Streifen, Fransen, Puschel
o = [cyl(0.195 - 0.045 * j, 0.1, (0, 0, 0.05 + 0.1 * j), (PINK, C2)[j % 2], 14, r2=0.15 - 0.045 * j) for j in range(4)]
o += [ico(0.034, (cos(a) * 0.19, sin(a) * 0.19, 0.004), (WHITE, C3)[j % 2], 1) for j, a in enumerate([2 * pi * j / 14 for j in range(14)])]
o += [ico(0.05 - 0.012 * abs(j), (0.035 * j, 0.02 * (-1) ** j, 0.425 - 0.012 * abs(j)), (C1, C2, C3, C4, PINK)[j + 2], 1) for j in (-2, -1, 0, 1, 2)]
hut(o, "Hut9")
# 10 Blumenkranz: geflochtene Ranke, Blüten mit Mitte, Blätter
o = []
for q in (0.0, pi):   # zwei Ranken umeinander, offen in der Mitte
    ps = [Vector((RX * cos(t) * (1 + 0.03 * sin(9 * t + q)), (RF if sin(t) > 0 else RB) * sin(t) * (1 + 0.03 * sin(9 * t + q)), -0.03 + 0.012 * cos(9 * t + q))) for t in [2 * pi * i / 36 for i in range(37)]]
    o.append(loft_pfad([(v, 0.016, 0.016) for v in ps], LEAF if q else LEAF2, 5, Vector((0, 0, 1))))
for j in range(12):
    a = 2 * pi * j / 12 + 0.26
    x, y = RX * 1.06 * cos(a), (RF if sin(a) > 0 else RB) * 1.06 * sin(a)
    n_ = Vector((cos(a), sin(a), 0.25)).normalized(); t_ = Vector((-sin(a), cos(a), 0)); u_ = n_.cross(t_)
    c_ = Vector((x, y, -0.03 + 0.012 * (-1) ** j))
    if j % 3 == 2:
        o += [huelle([c_ + t_ * (q * 0.075) + u_ * w for q, w in ((-1, 0.01), (1, 0.02))] + [c_ + n_ * 0.018, c_ + u_ * 0.035, c_ - u_ * 0.03], (LEAF2, LEAF)[j // 3 % 2])]
    else:
        gr = 0.062 if j % 3 == 0 else 0.048
        o += [ico(gr * 0.55, tuple(c_ + n_ * 0.012 + (t_ * cos(b) + u_ * sin(b)) * gr * 0.62), (PINK, WHITE, C1, C3)[(j - j // 3) % 4], 1, (1, 1, 1)) for b in [2 * pi * i / 5 for i in range(5)]]
        o.append(ico(gr * 0.42, tuple(c_ + n_ * 0.034), C2, 1))
hut(o, "Hut10")

# Wollmütze (F1 = gewählte Farbe): Rippen, dicker weicher Umschlag, Falten zum Nacken hin, Bommel
o = krone([(RAND, 1.0), (0.02, 1.04), (0.085, 1.0), (0.14, 0.84), (0.18, 0.6), (0.2, 0.36), (0.205, 0.12)], F1S, 32, lambda a, i: 1.0 + (0.022 if i < 5 else 0.012) * (-1) ** int(round((a + pi / 2) / (2 * pi) * 32 - 0.5)))
for v in o.data.vertices:   # sackt hinten weich zusammen
    q = max(0.0, (v.co.z - 0.05) / 0.16)
    v.co.y -= 0.055 * q * q
    v.co.z += 0.014 * sin(v.co.y * 34) * min(1.0, q)
um = krone([(RAND, 0.98), (RAND + 0.006, 1.07), (RAND + 0.028, 1.12), (RAND + 0.072, 1.12), (RAND + 0.094, 1.07), (RAND + 0.1, 0.98)], F2S, 32, lambda a, i: 1.0 + (0.012 if 0 < i < 5 else 0.0) * (-1) ** int(round((a + pi / 2) / (2 * pi) * 32 - 0.5)))
bo = [ico(0.07, (0, -0.06, 0.25), F2W, 1)] + [ico(0.036, tuple(Vector((0, -0.06, 0.25)) + Vector((sin(t) * cos(q), sin(t) * sin(q), cos(t))) * 0.052), F2W, 1) for t, n_ in ((0.5, 3), (1.35, 6)) for q in [2 * pi * i / n_ for i in range(n_)]]
wolle = join([o, um] + bo, "Muetze")


# Haare, die unter dem Hut hervorschauen (figurbau.gd wählt nach Frisur), im Hut-Raum, oben verdeckt der Rand sie
def strahl(a, z, plus=0.0):
    """Punkt am Kopf mit Haaren: Winkel (0 = vorn, + = rechts), Höhe im Hut-Raum"""
    s_, c_ = sin(a), cos(a)
    return Vector((0.24 * s_ + plus * s_, (0.226 if c_ > 0 else 0.24) * c_ + plus * c_, z))
def straehne(a0, a1, br, lang, m, plus=0.0):
    """Unten spitz: von Winkel a0 am Rand nach a1 unten"""
    return huelle([strahl(a0 + e * br, RAND + 0.02, p) for e in (-1, 1) for p in (-0.03, 0.004 + plus)] + [strahl((a0 + a1) / 2 + e * br * 0.75, RAND - lang * 0.55, p) for e in (-1, 1) for p in (-0.03, 0.016 + plus)]
                  + [strahl(a1, RAND - lang, 0.004), strahl(a1, RAND - lang * 0.9, -0.025)], m)
pony = []
kot = lambda m, l=0.1: [straehne(s * 1.32, s * 1.36, 0.13, l, m) for s in (-1, 1)]   # Koteletten
pony.append(join([straehne(a, a + d, 0.17, l, (HAAR, HAAR2)[i % 2], 0.004 * (i % 2)) for i, (a, d, l) in enumerate(((-0.72, -0.1, 0.06), (-0.42, 0.08, 0.075), (-0.12, -0.12, 0.062), (0.16, 0.1, 0.08), (0.45, -0.05, 0.06), (0.75, 0.12, 0.07)))] + kot(HAAR), "Pony1"))   # wuschelig
pony.append(join([straehne(a, a + 0.42, 0.2, l, (HAAR, HAAR2)[i % 2], 0.005 * i) for i, (a, l) in enumerate(((-0.62, 0.05), (-0.34, 0.062), (-0.04, 0.074), (0.26, 0.086)))] + kot(HAAR, 0.12), "Pony2"))   # zur Seite gekämmt
pony.append(join([kugel(tuple(strahl(a, RAND - 0.018 - 0.014 * (i % 2), 0.008)), 0.042 + 0.006 * (i % 2), (HAAR, HAAR2)[i % 2]) for i, a in enumerate([-1.45, -1.1, -0.76, -0.45, -0.15, 0.15, 0.45, 0.76, 1.1, 1.45])], "Pony3"))   # Locken
dutt = join([kugel((0, -0.275, RAND - 0.07), 0.078, HAAR, 1.05, 0.9, 0.95), kugel((0.012, -0.325, RAND - 0.06), 0.045, HAAR2, 1.1, 0.8, 0.9), reif(0, 0.2, 0.012, C1, 10)], "DuttTief")

# Bart-Verlaengerungen: haengen unter dem Kinn (Kopf-Ursprung = Hals; Kinn ca. z -0.63, y 0.24)
bart = []
for n in (1, 2, 3):
    o = []
    for k in range(n * 2):
        w = 0.24 - k * 0.025
        o.append(box((w, 0.13, 0.13), (0, 0.24 - k * 0.015, -0.7 - k * 0.11), BEARD, 0.03))
    o.append(box((0.08, 0.1, 0.1), (0, 0.2 - n * 0.03, -0.7 - n * 0.22 - 0.02), GOLD, 0.02))  # Bart-Perle
    bart.append(join(o, "Bart%d" % n))

hs = join([box((0.21, 0.23, 0.19), (0, 0, 0), GLOVE, 0.04), box((0.24, 0.26, 0.07), (0, 0, 0.12), GLOVE, 0.02),
           box((0.08, 0.09, 0.08), (0.07, 0.08, 0.03), GLOVE, 0.02)], "Handschuh")
karte = join([box((0.5, 0.02, 0.36), (0, 0, 0), PAPER), box((0.36, 0.025, 0.02), (0.02, 0, 0.05), INK), box((0.02, 0.025, 0.22), (-0.1, 0, -0.02), INK),
              box((0.04, 0.03, 0.04), (0.12, 0, -0.08), RIB)], "Karte")

allo = huete + bart + [hs, karte, wolle, dutt] + pony
export(os.path.join(M, "look.glb"), allo)
for o in allo:
    o.hide_set(True); o.hide_render = True
for i, h in enumerate(huete):
    h.hide_set(False); h.hide_render = False
    render_icon(os.path.join(I, "hut_%d.png" % i), [h], 96, cam_dir=(0.6, 1.8, 0.7))
    h.hide_set(True); h.hide_render = True
