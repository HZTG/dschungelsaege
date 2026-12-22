# Runde 149 "Vernachlässigtes": Bauteile (P0..P14), Zäune, Fabrik-Kleinteile, Hüttenmöbel, Posten-Fahne, Boss-Schmuck,
# Felsrahmen für Wasserfall und Lava, Edelsteine.  Blender (x,y,z) = Godot (x,z,-y).  -> models/welt149.glb
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
from bau_kit import dach, stell
from mathutils import Vector
reset()
D = os.path.dirname(__file__)
pi, sin, cos = math.pi, math.sin, math.cos
rnd = random.Random(149)


def glueh(name, rgb, k):
    m = mat(name, rgb, emit=rgb)
    m.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = k
    return m


H = mat("Holz", (0.74, 0.5, 0.28)); H2 = mat("Holz2", (0.64, 0.42, 0.23)); H3 = mat("Holz3", (0.82, 0.6, 0.36)); DK = mat("HolzDunkel", (0.44, 0.27, 0.15))
RI = mat("Rinde", (0.47, 0.31, 0.19)); RI2 = mat("Rinde2", (0.54, 0.37, 0.22)); ST_ = mat("Stirnholz", (0.88, 0.7, 0.45)); SEIL = mat("Seil", (0.82, 0.69, 0.43))
RO = mat("Dachrot", (0.82, 0.31, 0.2)); RO2 = mat("Dachrot2", (0.66, 0.22, 0.16)); GR = mat("Dachgruen", (0.3, 0.6, 0.34)); GR2 = mat("Dachgruen2", (0.22, 0.47, 0.28))
S1 = mat("Stein", (0.62, 0.61, 0.6)); S2 = mat("Stein2", (0.52, 0.51, 0.53)); S3 = mat("Stein3", (0.71, 0.68, 0.62)); MO = mat("Moos", (0.42, 0.6, 0.26))
LA = mat("Laub", (0.3, 0.62, 0.27)); LA2 = mat("Laub2", (0.42, 0.72, 0.3)); EI = mat("Eisen", (0.33, 0.34, 0.38), 0.6, 0.5); EI2 = mat("Eisen2", (0.55, 0.57, 0.62), 0.6, 0.4)
AU = mat("Gold", (1.0, 0.76, 0.2), 0.75, 0.3); AU2 = mat("GoldTief", (0.86, 0.58, 0.12), 0.75, 0.35); KU = mat("Kupfer", (0.85, 0.48, 0.28), 0.7, 0.35)
WA = mat("Water", (0.3, 0.65, 0.95)); RT = mat("StoffRot", (0.86, 0.25, 0.2)); GE = mat("StoffGelb", (0.98, 0.78, 0.25)); BL = mat("StoffBlau", (0.25, 0.55, 0.8)); WS = mat("StoffWeiss", (0.95, 0.92, 0.84))
TU = mat("StoffGruen", (0.24, 0.66, 0.34)); LI = mat("StoffLila", (0.52, 0.22, 0.64)); LI2 = mat("StoffLilaTief", (0.4, 0.15, 0.5)); TK = mat("StoffTuerkis", (0.25, 0.72, 0.66))
FL = glueh("Flamme", (1.0, 0.42, 0.06), 0.3); FL2 = glueh("FlammeHell", (1.0, 0.76, 0.2), 0.3); GL = glueh("GlutFeuer", (1.0, 0.36, 0.05), 0.25); LT = glueh("Licht", (1.0, 0.82, 0.45), 0.5)
FE = mat("Fels", (0.45, 0.42, 0.42)); FE2 = mat("FelsDunkel", (0.33, 0.3, 0.32)); SA = mat("Sand", (0.83, 0.7, 0.46)); GU = mat("Gummi", (0.2, 0.2, 0.23)); GA = mat("Gefahr", (0.96, 0.78, 0.16))
GLS = mat("Glas", (0.6, 0.85, 0.92)); W = mat("White", (1, 1, 1)); KRI = glueh("Kristall", (0.35, 0.72, 1.0), 0.1); RUN = glueh("Rune", (0.15, 0.85, 0.6), 0.2); NB = glueh("KristallNebel", (0.55, 0.62, 1.0), 0.1)
KO = mat("KokosHaar", (0.45, 0.29, 0.17)); BA = mat("BananeGelb", (1.0, 0.85, 0.2)); BAR = mat("Bart", (0.86, 0.84, 0.76)); PI = mat("PilzRot", (0.86, 0.22, 0.17))
out = {}


def keep(p, name):
    o = join(p, name); out[name] = o
    print("%-14s %5d Dreiecke" % (name, sum(len(q.vertices) - 2 for q in o.data.polygons)))


def stange(a, b, r, m, n=8, r2=None, enden=None):
    """Rundholz von a nach b; enden = Material der Schnittflächen"""
    a, b = Vector(a), Vector(b)
    d = b - a
    o = cyl(r, d.length, (0, 0, 0), m, n, r2=r2)
    if enden:
        o.data.materials.append(enden)
        for p in o.data.polygons:
            if len(p.vertices) == n and n > 4: p.material_index = 1
    q = d.to_track_quat('Z', 'Y')
    o.data.transform(q.to_matrix().to_4x4())
    o.location = (a + b) / 2
    return o


def brett(size, loc, m, bev=0.02, w=0.03):
    return box(size, loc, m, bev, rot=(0, 0, 0) if w == 0 else (rnd.uniform(-w, w) * 0.4, rnd.uniform(-w, w) * 0.4, rnd.uniform(-w, w) * 0.4))


def brocken(r, loc, m, sq=(1, 1, 0.8)):
    o = ico(r, (0, 0, 0), m, 1, sq)
    for v in o.data.vertices: v.co *= rnd.uniform(0.86, 1.14)
    o.location = loc
    o.rotation_euler = (0, 0, rnd.uniform(0, 6))
    return o


def zelt(b, z0, z1, m, m2, reihen=5, seiten=4, dick=0.16):
    """Pyramidendach aus Schindelreihen, jede Reihe steht unten über"""
    o = []
    for i in range(reihen):
        t0, t1 = i / reihen, (i + 1) / reihen
        r0, r1 = b * (1 - t0) + 0.12, b * (1 - t1) + 0.02
        o.append(cyl(r0, (z1 - z0) / reihen + dick * 0.5, (0, 0, z0 + (z1 - z0) * (t0 + t1) / 2), m if i % 2 == 0 else m2, seiten, rot=(0, 0, pi / seiten), r2=max(r1, 0.03)))
    o.append(ico(b * 0.07 + 0.06, (0, 0, z1 + 0.12), m2, 1))
    return o


def leiter(x, y0, y1, z0, z1, n, br=0.45):
    o = [stange((x + s * br, y0, z0), (x + s * br, y1, z1 + 0.35), 0.06, DK, 6) for s in (-1, 1)]
    for i in range(n):
        t = (i + 0.6) / n
        y, z = y0 + (y1 - y0) * t, z0 + (z1 - z0) * t
        o.append(stange((x - br - 0.06, y, z), (x + br + 0.06, y, z), 0.045, H3, 6))
    return o


# ---------------------------------------------------------------- Bauteile (Maße wie die Kollision in _build_piece)
p = [box((3.96, 3.8, 0.14), (0, 0, 0.08), DK)]
for i in range(8):
    p.append(box((0.47, 3.96 - rnd.random() * 0.06, 0.12), (-1.75 + i * 0.5, 0, 0.19 - (i % 3) * 0.004), (H, H2, H3, H2, H, H3, H, H2)[i], 0.02))
    for y in (-1.7, 1.7):
        p.append(cyl(0.035, 0.02, (-1.75 + i * 0.5, y, 0.255), EI, 6))
keep(p, "P0")


def pfosten2(h=3.3):
    o = []
    for x in (-2, 2):
        o += [stange((x, 0, 0), (x, 0, h), 0.25, RI, 9, 0.22, ST_), cyl(0.27, 0.1, (x, 0, 2.75), SEIL, 9), cyl(0.27, 0.1, (x, 0, 0.5), SEIL, 9)]
    return o


p = pfosten2()
for i in range(5):
    p.append(stange((-2, 0, 0.3 + i * 0.6), (2, 0, 0.3 + i * 0.6), 0.3 - 0.012 * (i % 2), (RI2, RI, RI2, RI, RI2)[i], 9))
p.append(box((3.9, 0.3, 2.7), (0, 0, 1.4), DK))  # Lehm zwischen den Stämmen, sonst schaut man durch
for x, z in ((-1.1, 1.2), (0.7, 2.4), (1.2, 0.62)):  # Moos in den Fugen
    p += [ico(0.16, (x, s * 0.24, z), MO, 1, (1.7, 0.4, 0.6)) for s in (-1, 1)]
keep(p, "P1")

p = pfosten2()
for z, m in ((0.3, RI2), (0.9, RI)):
    p.append(stange((-2, 0, z), (2, 0, z), 0.3, m, 9))
p.append(stange((-2, 0, 2.62), (2, 0, 2.62), 0.38, RI2, 9))
for x in (-1.5, 1.5):
    for z in (1.45, 1.96):
        p.append(stange((x - 0.5, 0, z), (x + 0.5, 0, z), 0.26, RI if z < 1.5 else RI2, 9))
p += [box((3.9, 0.3, 1.0), (0, 0, 0.65), DK), box((3.9, 0.3, 0.3), (0, 0, 2.3), DK)] + [box((0.95, 0.3, 1.1), (x, 0, 1.7), DK) for x in (-1.5, 1.5)]
p += [box((2.2, 0.5, 0.12), (0, 0, 1.2), H3, 0.02), box((2.2, 0.46, 0.12), (0, 0, 2.24), H3, 0.02), box((0.1, 0.12, 1.0), (0, 0, 1.72), H3), box((2.0, 0.1, 0.09), (0, 0, 1.72), H3)]
for x in (-1.03, 1.03):
    p.append(box((0.12, 0.46, 1.0), (x, 0, 1.72), H3, 0.02))
for x in (-1.32, 1.32):  # Läden
    p.append(box((0.5, 0.08, 1.0), (x, 0.3, 1.72), TU, 0.02))
    p += [box((0.5, 0.05, 0.08), (x, 0.35, 1.72 + k), WS) for k in (-0.3, 0.3)]
p.append(box((1.9, 0.3, 0.24), (0, 0.38, 1.0), DK, 0.02))
for i in range(6):
    p += [ico(0.15, (-0.78 + i * 0.31, 0.4, 1.17), LA, 1), ico(0.09, (-0.78 + i * 0.31, 0.46, 1.3), (RT, GE, WS)[i % 3], 1)]
keep(p, "P2")

p = []
for x in (-1.9, 1.9):
    for y in (-1.9, 1.9):
        hh = 3.42 + y * 0.25
        p += [stange((x, y, 0), (x, y, hh), 0.16, RI, 8, 0.14), cyl(0.24, 0.16, (x, y, 0.08), S2, 8)]
        p.append(stange((x, y, hh - 0.75), (x - 0.6 * (1 if x > 0 else -1), y, hh - 0.08), 0.07, DK, 6))
for y in (-1.9, 1.9):
    p.append(stange((-2.2, y, 3.38 + y * 0.25), (2.2, y, 3.38 + y * 0.25), 0.11, DK, 7))
r = [box((4.5, 4.5, 0.08), (0, 0, -0.06), DK)]
for i in range(9):
    y = -2.1 + i * 0.52
    r.append(box((4.7, 0.62, 0.1), (0, y, 0.03), RO if i % 2 else RO2, 0.03, rot=(-0.1, 0, 0)))
    for k in range(3):
        r.append(box((rnd.uniform(0.5, 0.9), 0.63, 0.14), (rnd.uniform(-1.9, 1.9), y, 0.035), RO2 if i % 2 else RO, 0.02, rot=(-0.1, 0, 0)))
import mathutils
kipp = mathutils.Matrix.Translation((0, 0, 3.52)) @ mathutils.Matrix.Rotation(0.25, 4, 'X')
for o in r:
    o.matrix_world = kipp @ o.matrix_basis
p += r
keep(p, "P3")

p = []
for x in (-1.9, 0.0, 1.9):
    p += [stange((x, 0, 0), (x, 0, 1.25), 0.13, RI, 8), cyl(0.13, 0.22, (x, 0, 1.36), ST_, 8, r2=0.02), cyl(0.15, 0.09, (x, 0, 1.0), SEIL, 8), cyl(0.15, 0.09, (x, 0, 0.45), SEIL, 8)]
for z, s in ((0.45, 1), (1.0, -1)):
    p += [stange((-2, 0.1, z - 0.03 * s), (0.05, 0.1, z + 0.03 * s), 0.08, RI2, 7, None, ST_), stange((-0.05, 0.12, z + 0.03 * s), (2, 0.12, z - 0.02 * s), 0.08, RI2, 7, None, ST_)]
for x in (-1.75, 0.2, 1.65):
    for k in range(4):
        p.append(box((0.03, 0.03, 0.3), (x + k * 0.05, 0.16, 0.12), LA2, rot=(rnd.uniform(-0.4, 0.4), rnd.uniform(-0.5, 0.5), 0), taper=(0.2, 0.2)))
keep(p, "P4")

p = [box((2.2, 0.56, 0.14), (0, 0.0, 0.51), H3, 0.04), box((2.1, 0.5, 0.12), (0, 0.0, 0.4), RI, 0.05)]  # halber Stamm, Lehne hinten (Godot +z)
for z, m in ((0.86, H), (1.1, H3)):
    p.append(box((2.2, 0.08, 0.2), (0, -0.3 - (z - 0.86) * 0.3, z), m, 0.03, rot=(0.2, 0, 0)))
for x in (-0.85, 0.85):
    p += [stange((x, 0.2, 0), (x, 0.12, 0.45), 0.1, RI, 7), stange((x, -0.24, 0), (x, -0.26, 0.5), 0.1, RI, 7), stange((x, -0.24, 0.45), (x, -0.44, 1.25), 0.06, DK, 6)]
p.append(box((0.5, 0.42, 0.1), (0.72, 0.03, 0.62), RT, 0.04))  # Kissen
keep(p, "P5")

p = [box((0.42, 1.24, 0.12), (-0.67 + i * 0.445, 0, 0.92), (H, H3, H2, H3)[i], 0.03) for i in range(4)]
p += [box((1.6, 0.12, 0.1), (0, y, 0.82), DK) for y in (-0.4, 0.4)]
for s in (-1, 1):  # Kreuzbeine
    p += [stange((s * 0.7, -0.5, 0), (s * 0.7, 0.42, 0.84), 0.075, RI, 7), stange((s * 0.7, 0.5, 0), (s * 0.7, -0.42, 0.84), 0.075, RI, 7)]
p.append(stange((-0.75, 0, 0.42), (0.75, 0, 0.42), 0.055, DK, 6))
p += [cyl(0.09, 0.17, (0.45, 0.18, 1.07), H2, 8, r2=0.1), cyl(0.075, 0.03, (0.45, 0.18, 1.16), WS, 8), cyl(0.24, 0.05, (-0.25, 0.05, 1.0), WS, 10, r2=0.28),
      ico(0.1, (-0.32, 0.05, 1.1), PI, 1), ico(0.1, (-0.16, 0.1, 1.1), GE, 1), ico(0.09, (-0.22, -0.06, 1.1), LA2, 1)]
keep(p, "P6")

p = [stange((0, 0, 0), (0, 0, 1.62), 0.085, RI, 8, 0.075), cyl(0.2, 0.22, (0, 0, 0.1), S2, 7, r2=0.14), cyl(0.12, 0.3, (0, 0, 1.5), SEIL, 8, r2=0.13)]
p.append(cyl(0.1, 0.24, (0, 0, 1.76), EI, 8, r2=0.2))
for k in range(6):
    a = k * pi / 3
    p.append(stange((cos(a) * 0.17, sin(a) * 0.17, 1.8), (cos(a) * 0.22, sin(a) * 0.22, 2.02), 0.022, EI, 5))
p += [cyl(0.17, 0.08, (0, 0, 1.88), GL, 8), cyl(0.15, 0.5, (0, 0, 2.12), FL, 7, r2=0.01), cyl(0.09, 0.32, (0.09, 0.03, 2.03), FL2, 6, r2=0.01), cyl(0.08, 0.28, (-0.08, -0.05, 2.0), FL2, 6, r2=0.01)]
keep(p, "P7")

p = [box((3.98, 0.44, 2.85), (0, 0, 1.45), S2)]
for row in range(4):
    x = -2.0
    while x < 1.98:
        b = min(rnd.uniform(0.6, 1.15), 2.0 - x)
        if 2.0 - (x + b) < 0.35: b = 2.0 - x
        for s in (-1, 1):
            p.append(box((b - 0.05, 0.2, 0.68), (x + b / 2, s * 0.21, 0.37 + row * 0.75), rnd.choice((S1, S2, S3, S1)), 0.07, rot=(rnd.uniform(-0.03, 0.03), 0, 0)))
        x += b
x = -2.0
while x < 1.95:
    b = min(rnd.uniform(0.5, 0.8), 2.0 - x)
    p.append(box((b - 0.03, 0.72, 0.2), (x + b / 2, 0, 2.96 + rnd.uniform(-0.02, 0.03)), rnd.choice((S1, S3)), 0.05))
    x += b
p += [ico(0.2, (x, s * 0.3, z), MO, 1, (1.6, 0.35, 0.7)) for x, z, s in ((-1.5, 0.15, 1), (0.9, 0.2, 1), (1.3, 1.5, 1), (-0.6, 2.95, 1), (-0.8, 0.2, -1), (1.1, 2.2, -1))]
keep(p, "P9")

p = []
for x in (-1.6, 1.6):
    for y in (-1.6, 1.6):
        p += [stange((x * 1.08, y * 1.08, 0), (x, y, 6.5), 0.19, RI, 8, 0.15), cyl(0.34, 0.2, (x * 1.08, y * 1.08, 0.1), S2, 8)]
for s in (-1, 1):
    p += [stange((-1.66, s * 1.66, 0.9), (1.62, s * 1.62, 3.9), 0.09, DK, 6), stange((s * 1.66, -1.66, 0.9), (s * 1.62, 1.62, 3.9), 0.09, DK, 6), stange((s * 1.66, 1.66, 0.9), (s * 1.62, -1.62, 3.9), 0.09, DK, 6)]
    p += [stange((-1.95, s * 1.6, 4.3), (1.95, s * 1.6, 4.3), 0.13, RI2, 7, None, ST_)]
for i in range(8):
    p.append(box((0.46, 3.8, 0.14), (-1.66 + i * 0.474, 0, 4.52), (H, H2, H3)[i % 3], 0.02))
for s in (-1, 1):
    p += [stange((-1.9, s * 1.8, 5.35), (1.9, s * 1.8, 5.35), 0.07, H3, 6), stange((s * 1.8, -1.9, 5.35), (s * 1.8, 1.9, 5.35), 0.07, H3, 6)]
    for k in range(7):
        q = -1.62 + k * 0.54
        p.append(box((0.3, 0.06, 0.72), (s * 1.8, q, 4.95), H2 if k % 2 else H, 0.02, rot=(0, 0, pi / 2)))
        if s > 0 or abs(q) > 0.5:  # hinten an der Leiter offen
            p.append(box((0.3, 0.06, 0.72), (q, s * 1.8, 4.95), H if k % 2 else H2, 0.02))
p += zelt(2.9, 6.4, 8.2, RO, RO2, 5)
p += leiter(0, -2.15, -1.95, 0.0, 4.55, 9)
p += [stange((0, 0, 8.2), (0, 0, 9.3), 0.05, DK, 6), box((0.7, 0.04, 0.42), (0.37, 0, 9.05), GE, 0.0)]
p += [box((0.26, 0.26, 0.34), (1.25, 1.55, 5.9), LT, 0.04), box((0.34, 0.34, 0.07), (1.25, 1.55, 6.1), EI)]
keep(p, "P10")

p = [brocken(0.32, (cos(a) * 0.3, sin(a) * 0.3, 0.12), (S1, S2, S3)[k % 3]) for k, a in enumerate([i * 1.257 for i in range(5)])]
p += [stange((0, 0, 0), (0, 0, 5.0), 0.085, H3, 8, 0.06), ico(0.14, (0, 0, 5.08), AU, 1), cyl(0.1, 0.08, (0, 0, 3.75), SEIL, 8), cyl(0.1, 0.08, (0, 0, 4.8), SEIL, 8)]
N = 8
for i in range(N):  # wehendes Tuch mit zwei Zipfeln
    x0, x1 = 0.08 + 1.7 * i / N, 0.08 + 1.7 * (i + 1) / N
    y0, y1 = 0.14 * sin(x0 * 4.2) * x0, 0.14 * sin(x1 * 4.2) * x1
    e = 0.0 if i < N - 2 else 0.12 * (i - N + 3)
    for zt, m in ((4.52, TU), (4.02, TU)):
        q = box((x1 - x0 + 0.02, 0.05, 0.52), ((x0 + x1) / 2, (y0 + y1) / 2, zt + (e if zt > 4.2 else -e) * 0.6), m, rot=(0, 0, math.atan2(y1 - y0, x1 - x0)))
        p.append(q)
for s in (-1, 1):  # gelbe Axt auf dem Tuch
    p += [box((0.08, 0.03, 0.62), (0.78, s * 0.05 - 0.005, 4.27), GE, rot=(0, 0.5, 0)), box((0.34, 0.035, 0.24), (0.93, s * 0.052 - 0.005, 4.5), GE, rot=(0, 0.5, 0))]
keep(p, "P11")

p = []
for row in range(3):
    for i in range(12):
        a = (i + 0.5 * (row % 2)) * pi / 6
        p.append(box((0.76, 0.4, 0.3), (cos(a) * 1.3, sin(a) * 1.3, 0.17 + row * 0.29), (S1, S2, S3)[(i + row * 2) % 3], 0.06, rot=(0, 0, a + pi / 2)))
for i in range(10):
    a = i * pi / 5
    p.append(box((0.9, 0.52, 0.14), (cos(a) * 1.28, sin(a) * 1.28, 0.95), S3 if i % 2 else S1, 0.05, rot=(0, 0, a + pi / 2)))
p.append(cyl(1.12, 0.06, (0, 0, 0.78), WA, 14))
for x in (-1.3, 1.3):
    p += [stange((x, 0, 0.9), (x, 0, 2.7), 0.13, RI, 8, 0.11)]
p += [stange((-1.5, 0, 2.05), (1.55, 0, 2.05), 0.09, H3, 8), stange((-0.3, 0, 2.05), (0.3, 0, 2.05), 0.16, SEIL, 8), stange((1.55, 0, 2.05), (1.55, 0, 1.7), 0.04, EI, 6), stange((1.55, 0, 1.7), (1.8, 0, 1.7), 0.05, H, 6)]
p += [stange((0, 0.12, 2.0), (0, 0.12, 1.5), 0.03, SEIL, 5), cyl(0.2, 0.32, (0, 0.12, 1.32), H2, 9, r2=0.24), cyl(0.225, 0.05, (0, 0.12, 1.26), EI, 9), cyl(0.245, 0.05, (0, 0.12, 1.42), EI, 9)]
p += dach(3.2, [(1.25, 2.55), (0.0, 3.4)], RO, RO2, DK, 0.12, 0.42, 5)
keep(p, "P12")

p = [stange((0, 0, 0), (0.05, 0.03, 2.4), 0.95, RI, 10, 0.72), stange((0.05, 0.03, 2.4), (0, 0, 5.0), 0.72, RI, 10, 0.66)]
for k in range(6):
    a = k * 1.047 + 0.3
    p.append(stange((cos(a) * 1.75, sin(a) * 1.75, -0.1), (cos(a) * 0.45, sin(a) * 0.45, 1.1), 0.16, RI2, 6, 0.3))
for a in (0.785, 2.356, 3.927, 5.498):
    p.append(stange((cos(a) * 0.5, sin(a) * 0.5, 3.4), (cos(a) * 2.7, sin(a) * 2.7, 4.85), 0.17, RI, 7, 0.13))
for i in range(10):
    p.append(box((0.49, 5.0, 0.16), (-2.25 + i * 0.5, 0, 5.07), (H, H2, H3)[i % 3], 0.02))
p += [stange((-2.5, y, 4.9), (2.5, y, 4.9), 0.1, DK, 6, None, ST_) for y in (-1.8, 1.8)]
for s in (-1, 1):  # Geländer
    p += [stange((s * 2.4, -2.4, 5.95), (s * 2.4, 2.4, 5.95), 0.05, SEIL, 6), stange((-2.4, 2.4, 5.95), (2.4, 2.4, 5.95), 0.05, SEIL, 6)]
    p.append(stange((s * 2.4, -2.4, 5.95), (s * 0.6, -2.4, 5.95), 0.05, SEIL, 6))
    p += [stange((s * 2.4, y, 5.1), (s * 2.4, y, 6.05), 0.07, RI2, 6) for y in (-2.4, -0.8, 0.8, 2.4)] + [stange((s * 0.6, -2.4, 5.1), (s * 0.6, -2.4, 6.05), 0.07, RI2, 6)]
for i in range(8):  # Hüttenwände
    q = -1.4 + i * 0.4
    m = (H, H3, H2)[i % 3]
    p += [box((0.38, 0.14, 2.4), (q, 1.55, 6.35), m, 0.02), box((0.14, 0.38, 2.4), (1.55, q, 6.35), m, 0.02), box((0.14, 0.38, 2.4), (-1.55, q, 6.35), m, 0.02), box((0.38, 0.14, 2.4), (q, -1.53, 6.35), m, 0.02)]
for x in (-1.58, 1.58):
    p += [stange((x, y, 5.1), (x, y, 7.6), 0.13, RI, 7) for y in (-1.56, 1.56)]
p += [box((0.95, 0.1, 1.55), (0, -1.62, 5.95), DK, 0.02), box((1.15, 0.14, 0.14), (0, -1.63, 6.78), H3, 0.02), ico(0.06, (0.33, -1.7, 5.9), AU, 1)]
for s in (-1, 1):
    p += [box((0.05, 0.8, 0.7), (s * 1.63, 0, 6.4), LT), box((0.1, 0.95, 0.1), (s * 1.65, 0, 6.8), H3), box((0.14, 1.0, 0.1), (s * 1.67, 0, 6.0), H3), box((0.1, 0.08, 0.7), (s * 1.65, 0, 6.4), H3)]
p += zelt(3.0, 7.45, 9.5, GR, GR2, 6)
p += leiter(0, -2.95, -2.6, 0.0, 5.1, 10)
for k, (x, y, z, rr) in enumerate(((1.9, 1.7, 9.0, 1.35), (-2.0, 1.6, 9.2, 1.4), (0.2, 2.1, 10.2, 1.5), (-1.3, -1.5, 10.4, 1.1), (1.7, -1.3, 10.1, 1.15), (0, 0.2, 11.0, 1.3), (2.6, 0.2, 7.9, 0.75), (-2.7, -0.2, 8.0, 0.8))):
    p.append(brocken(rr, (x, y, z), LA if k % 2 else LA2, (1, 1, 0.72)))
for a, b in (((1.2, 1.2, 5.0), (1.8, 1.7, 8.6)), ((-1.3, 1.2, 5.0), (-1.9, 1.7, 8.8)), ((0, 1.7, 5.0), (0.1, 2.05, 9.4))):
    p.append(stange((a[0] * 1.45, a[1] * 1.45, a[2]), b, 0.2, RI, 7, 0.13))
keep(p, "P13")

p = [box((1.6, 1.6, 0.35), (0, 0, 0.18), S2, 0.06), box((1.35, 1.35, 0.6), (0, 0, 0.6), S1, 0.06, taper=(0.92, 0.92)), box((1.45, 1.45, 0.16), (0, 0, 0.94), S3, 0.05),
     box((0.8, 0.05, 0.3), (0, 0.67, 0.6), AU2, 0.02)]
for s in (-1, 1):  # Holzfäller: Stiefel, Beine, Latzhose, Hemd, Bart, Mütze, Axt über der Schulter
    p += [box((0.3, 0.46, 0.22), (s * 0.24, 0.05, 1.13), AU2, 0.06), cyl(0.17, 0.6, (s * 0.22, 0, 1.5), AU, 8, r2=0.2), box((0.09, 0.06, 0.6), (s * 0.2, 0.36, 2.25), AU2)]
p += [cyl(0.44, 0.35, (0, 0, 1.85), AU2, 10, r2=0.47), cyl(0.47, 0.75, (0, 0, 2.3), AU, 10, r2=0.38), box((0.4, 0.05, 0.36), (0, 0.43, 2.12), AU2, 0.02),
      ico(0.33, (0, 0.02, 2.95), AU, 2), ico(0.27, (0, 0.2, 2.74), AU2, 1, (1.0, 0.7, 1.1)), ico(0.07, (0, 0.36, 2.97), AU, 1), cyl(0.36, 0.1, (0, 0, 3.12), AU2, 10), cyl(0.33, 0.26, (0, -0.01, 3.27), AU, 10, r2=0.24), ico(0.09, (0, 0, 3.44), AU2, 1)]
p += [box((0.09, 0.04, 0.09), (s * 0.13, 0.32, 3.01), DK) for s in (-1, 1)]
p += [stange((-0.42, 0, 2.55), (-0.62, 0.12, 2.1), 0.13, AU, 7, 0.11), stange((-0.62, 0.12, 2.1), (-0.42, 0.42, 1.95), 0.11, AU, 7, 0.09), ico(0.13, (-0.4, 0.44, 1.95), AU2, 1)]
p += [stange((0.42, 0, 2.55), (0.68, 0.14, 2.15), 0.13, AU, 7, 0.11), stange((0.68, 0.14, 2.15), (0.6, 0.38, 2.45), 0.11, AU, 7, 0.09), ico(0.13, (0.58, 0.38, 2.5), AU2, 1)]
p += [stange((0.6, 0.62, 2.25), (0.5, -0.55, 3.0), 0.05, AU2, 7), prism([(-0.72, 2.75), (-0.38, 2.75), (-0.3, 3.35), (-0.8, 3.35)], 0.1, (0.5, 0.02, 0), AU, 0.02)]
keep(p, "P14")

# ---------------------------------------------------------------- Zäune: 2 m lange Stücke, Mitte im Ursprung, längs X
p = []
for x in (-0.95,):
    p += [stange((x, 0, -0.1), (x, 0, 1.45), 0.13, RI, 8, 0.11), cyl(0.13, 0.2, (x, 0, 1.54), ST_, 8, r2=0.03), cyl(0.15, 0.09, (x, 0, 1.1), SEIL, 8)]
p += [stange((-1.0, 0.09, 0.5), (1.02, 0.09, 0.56), 0.075, RI2, 7, None, ST_), stange((-1.02, 0.09, 1.12), (1.0, 0.09, 1.06), 0.075, RI2, 7, None, ST_)]
for i in range(5):
    z = 1.18 + rnd.uniform(-0.1, 0.12)
    p += [box((0.24, 0.07, z), (-0.62 + i * 0.34, -0.03, z / 2 + 0.04), (H, H3, H2)[i % 3], 0.02, rot=(0, rnd.uniform(-0.03, 0.03), 0)), cyl(0.12, 0.13, (-0.62 + i * 0.34, -0.03, z + 0.08), (H, H3, H2)[i % 3], 4, rot=(0, 0, pi / 4), r2=0.02)]
keep(p, "ZaunHain")
p = [box((0.16, 0.16, 1.55), (-0.95, 0, 0.75), GA, 0.03), cyl(0.12, 0.08, (-0.95, 0, 1.56), EI, 8), box((0.32, 0.32, 0.14), (-0.95, 0, 0.07), S2, 0.03), box((1.9, 0.07, 0.09), (0.05, 0, 1.36), EI2), box((1.9, 0.07, 0.09), (0.05, 0, 0.22), EI2)]
for i in range(9):  # Drahtgitter schräg
    for s in (-1, 1):
        p.append(box((0.025, 0.02, 1.25), (-0.76 + i * 0.2, 0.01 * s, 0.79), EI, rot=(0, s * 0.42, 0)))
for i in range(4):  # Warnstreifen
    p.append(box((0.24, 0.05, 0.26), (-0.42 + i * 0.27, 0.045, 0.86), GU if i % 2 else GA, 0.01))
keep(p, "ZaunFabrik")

# ---------------------------------------------------------------- Fabrik
p = [cyl(1.9, 0.1, (0, 0, 0.06), S2, 14), cyl(1.55, 0.06, (0, 0, 0.12), WA, 14)]
for i in range(14):
    a = i * pi / 7
    p.append(box((0.82, 0.42, 0.34), (cos(a) * 1.85, sin(a) * 1.85, 0.17), (S1, S2, S3)[i % 3], 0.07, rot=(0, 0, a + pi / 2)))
for s in (-1, 1):  # Lagerböcke links und rechts vom Rad (Achse längs X)
    p += [stange((s * 0.75, -1.3, 0.1), (s * 0.62, 0, 2.35), 0.13, RI, 7), stange((s * 0.75, 1.3, 0.1), (s * 0.62, 0, 2.35), 0.13, RI, 7), box((0.3, 0.42, 0.36), (s * 0.65, 0, 2.2), DK, 0.04), cyl(0.16, 0.1, (s * 0.83, 0, 2.2), EI, 8, rot=(0, pi / 2, 0))]
p += [box((0.95, 2.4, 0.1), (0, -2.35, 4.55), H2, 0.02, rot=(0.08, 0, 0))]  # Zulaufrinne hinten oben
p += [box((0.1, 2.4, 0.34), (s * 0.47, -2.35, 4.7), H3, 0.02, rot=(0.08, 0, 0)) for s in (-1, 1)] + [box((0.8, 2.3, 0.08), (0, -2.35, 4.66), WA, rot=(0.08, 0, 0))]
p += [stange((s * 0.5, -3.3, 0), (s * 0.42, -3.3, 4.5), 0.12, RI, 7) for s in (-1, 1)] + [stange((-0.5, -3.3, 0.8), (0.46, -3.3, 3.8), 0.07, DK, 6)]
p += [box((0.7, 0.1, 2.3), (0, -2.12, 1.2), WA), brocken(0.25, (-1.4, 1.5, 0.25), MO), brocken(0.2, (1.6, 1.2, 0.25), MO)]
keep(p, "KraftRad")
p = []
for s in (-1, 1):  # Rad: Achse längs Z (im Spiel um PI/2 gekippt)
    for i in range(12):
        a = i * pi / 6
        p.append(box((0.98, 0.26, 0.09), (cos(a) * 1.76, sin(a) * 1.76, s * 0.33), H if i % 2 else H2, 0.02, rot=(0, 0, a + pi / 2)))
    for i in range(3):
        p.append(box((3.4, 0.16, 0.08), (0, 0, s * 0.33), DK, 0.02, rot=(0, 0, i * pi / 3 + 0.26)))
for i in range(12):
    a = i * pi / 6 + 0.26
    p.append(box((0.5, 0.07, 0.62), (cos(a) * 1.82, sin(a) * 1.82, 0), H3, 0.01, rot=(0, 0, a + 0.25)))
p += [cyl(0.28, 0.9, (0, 0, 0), RI, 10), cyl(0.12, 1.5, (0, 0, 0), EI, 8), cyl(0.31, 0.1, (0, 0, 0.3), EI2, 10), cyl(0.31, 0.1, (0, 0, -0.3), EI2, 10)]
keep(p, "KraftRadDreh")
p = [box((4.4, 2.6, 0.3), (0, 0, 0.15), S2, 0.05)]
p += [cyl(1.05, 3.0, (0.3, 0, 1.5), KU, 16, rot=(0, pi / 2, 0)), cyl(1.05, 0.25, (-1.32, 0, 1.5), KU, 16, rot=(0, -pi / 2, 0), r2=0.85), cyl(1.05, 0.25, (1.92, 0, 1.5), KU, 16, rot=(0, pi / 2, 0), r2=0.85)]
for x in (-0.9, 0.3, 1.5):
    p.append(cyl(1.1, 0.14, (x, 0, 1.5), EI, 16, rot=(0, pi / 2, 0)))
    p += [ico(0.05, (x, cos(a) * 1.1, 1.5 + sin(a) * 1.1), AU, 1) for a in (-0.5, 0.0, 0.5, 1.0, 1.57, 2.1, 2.6, 3.14, 3.6)]
p += [box((0.35, 1.7, 0.7), (x, 0, 0.55), S1, 0.05) for x in (-0.6, 1.2)]
p += [cyl(0.3, 2.6, (1.2, 0, 3.6), EI, 12, r2=0.24), cyl(0.42, 0.3, (1.2, 0, 5.0), EI, 12, r2=0.3), cyl(0.34, 0.12, (1.2, 0, 2.65), AU, 12), cyl(0.3, 0.12, (1.2, 0, 4.0), AU, 12)]
p += [cyl(0.32, 0.4, (0.1, 0, 2.65), AU, 12), ico(0.32, (0.1, 0, 2.85), AU, 2, (1, 1, 0.7)), cyl(0.06, 0.4, (-0.65, 0, 2.7), AU, 8), cyl(0.12, 0.14, (-0.65, 0, 2.95), AU, 8, r2=0.05)]  # Dom und Pfeife
p += [cyl(0.42, 0.1, (2.08, 0, 1.25), EI, 10, rot=(0, pi / 2, 0)), cyl(0.3, 0.06, (2.13, 0, 1.25), GL, 10, rot=(0, pi / 2, 0))] + [box((0.05, 0.05, 0.62), (2.18, y, 1.25), EI) for y in (-0.15, 0.0, 0.15)]  # Feuerloch
for x in (-0.3, 0.75):  # Manometer
    p += [cyl(0.2, 0.08, (x, 1.12, 1.75), AU, 12, rot=(pi / 2, 0, 0)), cyl(0.16, 0.09, (x, 1.13, 1.75), WS, 12, rot=(pi / 2, 0, 0)), box((0.03, 0.03, 0.14), (x + 0.03, 1.19, 1.79), PI, rot=(0, 0.6, 0))]
p += [box((0.9, 0.7, 0.55), (-1.55, 0.95, 0.55), EI2, 0.05), stange((-1.55, 1.0, 0.8), (-1.75, 0.72, 1.5), 0.07, EI, 6), box((0.24, 0.24, 1.4), (-1.75, -0.5, 0.85), EI, 0.03), box((0.24, 0.24, 1.4), (-1.75, 0.5, 0.85), EI, 0.03)]
p += [brocken(rnd.uniform(0.14, 0.24), (2.75 + rnd.uniform(-0.4, 0.4), rnd.uniform(-0.7, 0.7), 0.12 + (k % 3) * 0.1), GU) for k in range(9)]  # Kohlehaufen
keep(p, "KraftDampf")
p = [cyl(0.16, 0.75, (0, 0, 0), EI2, 8)]  # Schwungrad, Achse Z
for i in range(14):
    a = i * pi / 7
    p.append(box((0.5, 0.2, 0.26), (cos(a) * 0.98, sin(a) * 0.98, 0), RT, 0.03, rot=(0, 0, a + pi / 2)))
p += [box((1.9, 0.11, 0.12), (0, 0, 0), AU2, 0.02, rot=(0, 0, i * pi / 3)) for i in range(3)] + [cyl(0.24, 0.34, (0, 0, 0), AU, 10)]
keep(p, "KraftDampfDreh")

p = [box((3.0, 3.0, 0.1), (0, 0, 0.09), SA, 0.03)]
for x in (-1.42, 1.42):
    for y in (-1.42, 1.42):
        p += [stange((x, y, 0), (x, y, 0.85), 0.07, H3, 6), cyl(0.09, 0.16, (x, y, 0.9), RT, 6)]
for s in (-1, 1):
    p += [box((2.8, 0.03, 0.07), (0, s * 1.42, 0.68), WS if s < 0 else RT), box((0.03, 2.8, 0.07), (s * 1.42, 0, 0.68), WS if s > 0 else RT)]
for k in range(5):
    p.append(box((1.7, 0.24, 0.09), (-0.2 + rnd.uniform(-0.08, 0.08), -0.8 + (k % 3) * 0.27, 0.2 + (k // 3) * 0.1), (H, H2, H3)[k % 3], 0.02, rot=(0, 0, rnd.uniform(-0.05, 0.05))))
for k in range(8):
    p.append(box((0.34, 0.18, 0.15), (0.75 + (k % 2) * 0.36, 0.55 + (k // 2 % 2) * 0.2, 0.22 + k // 4 * 0.16), (RO, RO2)[k % 3 == 0], 0.02))
p += [stange((-0.75, 0.65, 0.1), (-0.75, 0.65, 1.35), 0.06, DK, 6), box((1.0, 0.07, 0.62), (-0.75, 0.7, 1.25), GA, 0.03), box((0.09, 0.03, 0.42), (-0.88, 0.75, 1.24), DK, rot=(0, 0.7, 0)), box((0.28, 0.035, 0.14), (-0.74, 0.755, 1.37), EI, rot=(0, 0.7, 0))]  # Schild mit Hammer
p += [cyl(0.24, 0.3, (0.1, 1.0, 0.28), EI2, 9, r2=0.3), cyl(0.27, 0.04, (0.1, 1.0, 0.43), S3, 9)]
keep(p, "Bauplatz")

p = [box((0.92, 1.0, 0.06), (0, 0, 0.66), GU)]  # Förderband-Stück 1 m, längs Y, Oberkante 0.69
for s in (-1, 1):
    p += [box((0.09, 1.0, 0.24), (s * 0.5, 0, 0.62), GA, 0.0), box((0.1, 0.12, 0.52), (s * 0.48, 0, 0.27), EI, 0.0), box((0.22, 0.24, 0.06), (s * 0.48, 0, 0.03), EI)]
for y in (-0.33, 0.0, 0.33):
    p += [cyl(0.07, 0.94, (0, y, 0.56), EI2, 7, rot=(0, pi / 2, 0)), box((0.9, 0.05, 0.03), (0, y, 0.7), EI, 0.0)] + [cyl(0.05, 0.03, (s * 0.555, y, 0.62), EI2, 6, rot=(0, pi / 2, 0)) for s in (-1, 1)]
keep(p, "Band")


def stern(r, x, y, z, m, dick=0.05):
    o = []
    for k in range(5):
        a = pi / 2 + k * 2 * pi / 5
        q = [(cos(a) * r, sin(a) * r), (cos(a + pi / 5) * r * 0.45, sin(a + pi / 5) * r * 0.45), (0, 0), (cos(a - pi / 5) * r * 0.45, sin(a - pi / 5) * r * 0.45)]
        o.append(prism(q, dick, (x, y, z), m, plane='XZ'))
    return o


for n in range(1, 6):  # Stufen-Tafel an der Maschine
    p = [stange((0, 0, 0), (0, 0, 1.55), 0.05, EI, 6), box((0.24, 0.24, 0.06), (0, 0, 0.03), EI), box((1.32, 0.07, 0.34), (0, 0, 1.6), DK, 0.03), box((1.4, 0.05, 0.42), (0, -0.02, 1.6), GA, 0.03)]
    for k in range(5):
        p += stern(0.115, 0.5 - k * 0.25, 0.05, 1.59, AU if k < n else H2, 0.04)
    keep(p, "Sterne%d" % n)

# ---------------------------------------------------------------- Geheime Hütte (Boden-Oberkante = 0)
p = [box((0.8, 2.3, 0.2), (0, 0, 0.2), LI2, 0.05), box((0.24, 2.3, 0.85), (0.34, 0, 0.5), LI, 0.09)]
p += [box((0.66, 0.68, 0.2), (-0.05, -0.7 + k * 0.7, 0.4), LI, 0.07, 2) for k in range(3)] + [box((0.2, 0.66, 0.42), (0.2, -0.7 + k * 0.7, 0.7), LI, 0.07, 2, rot=(0, 0.18, 0)) for k in range(3)]
for s in (-1, 1):
    p += [box((0.84, 0.24, 0.5), (0, s * 1.2, 0.37), LI2, 0.07, 2), stange((-0.36, s * 1.2, 0.62), (0.36, s * 1.2, 0.62), 0.15, LI2, 8)] + [cyl(0.05, 0.12, (x, s * 1.15, 0.06), H3, 6) for x in (-0.33, 0.33)]
p += [box((0.16, 0.42, 0.42), (0.08, -0.85, 0.72), GE, 0.07, 2, rot=(0.3, 0.3, 0)), box((0.16, 0.42, 0.42), (0.08, 0.75, 0.7), TK, 0.07, 2, rot=(-0.4, 0.3, 0)), box((0.55, 0.5, 0.05), (-0.1, 0.15, 0.53), WS, 0.02, rot=(0, 0, 0.3))]
keep(p, "Sofa")
p = [cyl(r, 0.02 + i * 0.008, (0, 0, 0.012 + i * 0.004), m, 20) for i, (r, m) in enumerate(((1.4, mat("StoffOrange", (0.9, 0.45, 0.2))), (1.2, WS), (1.1, TK), (0.72, GE), (0.6, RT), (0.3, WS)))]
p += [box((0.14, 0.035, 0.015), (cos(a) * 1.44, sin(a) * 1.44, 0.01), WS, rot=(0, 0, a)) for a in [k * pi / 16 for k in range(32)]]
keep(p, "Teppich")
p = [stange((0, 0, 0.42), (0, 0, 0.52), 0.26, H3, 10, None, ST_)] + [stange((cos(a) * 0.22, sin(a) * 0.22, 0), (cos(a) * 0.13, sin(a) * 0.13, 0.44), 0.04, DK, 6) for a in (0.5, 2.6, 4.7)] + [cyl(0.14, 0.06, (0, 0, 0.55), EI2, 10, r2=0.12)]
keep(p, "Hocker")
p = [ico(0.25, (0, 0, 0), EI2, 2), cyl(0.06, 0.08, (0, 0, 0.26), AU, 8), stange((0, 0, 0.28), (0, 0, 0.75), 0.012, EI, 4)]
import bmesh
bm = bmesh.new(); bm.from_mesh(p[0].data)  # Spiegelplättchen
for m in (GLS, W, LI, TK): p[0].data.materials.append(m)
for i, f in enumerate(bm.faces): f.material_index = rnd.choice((0, 0, 1, 1, 2, 3, 4))
g = bmesh.ops.inset_individual(bm, faces=list(bm.faces), thickness=0.008)["faces"]
for f in g: f.material_index = 0
bm.to_mesh(p[0].data); bm.free()
keep(p, "Discokugel")

# ---------------------------------------------------------------- Posten der Fäller: Mast mit Steinen, Tuch extra (Farbe des Helfers)
p = [stange((0, 0, -0.1), (0, 0, 2.6), 0.075, RI, 8, 0.055), ico(0.1, (0, 0, 2.64), AU, 1), cyl(0.09, 0.07, (0, 0, 2.5), SEIL, 7), cyl(0.09, 0.07, (0, 0, 1.95), SEIL, 7)]
p += [brocken(0.2, (cos(a) * 0.2, sin(a) * 0.2, 0.08), (S1, S2, S3)[k % 3]) for k, a in enumerate((0.2, 1.5, 2.8, 4.0, 5.2))]
p += [stange((-0.32, 0.1, 0.0), (0.05, 0.12, 1.0), 0.035, H3, 6), prism([(0.02, 0.86), (0.3, 0.8), (0.3, 1.12), (0.02, 1.02)], 0.06, (0.05, 0, 0), EI2)]  # Axt lehnt dran
keep(p, "PostenMast")
p = []
for i in range(6):
    x0, x1 = 0.05 + i * 0.17, 0.05 + (i + 1) * 0.17
    y0, y1 = 0.12 * sin(x0 * 6) * x0, 0.12 * sin(x1 * 6) * x1
    o = box((0.18, 0.035, 0.6), ((x0 + x1) / 2, (y0 + y1) / 2, 2.22), W, rot=(0, 0, math.atan2(y1 - y0, x1 - x0)))
    for v in o.data.vertices: v.co.z *= 1 - (x0 + (v.co.x + 0.09)) / 1.3  # Wimpel läuft spitz zu
    p.append(o)
keep(p, "PostenTuch")

# ---------------------------------------------------------------- Boss-Schmuck (Stamm r 3.2 h 22, Krone um z 23 r 12, Gesicht bei y +3, z 8.8)
def rund(a, r, z): return (sin(a) * r, cos(a) * r, z)  # a = 0 ist vorn


def ast(a, r_, z, m):
    """Ast vom Stamm zu einem hängenden Büschel bei (a, r_, z)"""
    return [stange(rund(a, 2.4, z), rund(a, r_ * 0.75, z + 1.7), 0.42, m, 7, 0.3), stange(rund(a, r_ * 0.72, z + 1.65), rund(a, r_ + 0.05, z + 2.2), 0.3, m, 7, 0.2), stange(rund(a, r_, z + 2.2), rund(a, r_, z), 0.12, m, 6)]


p = []  # Opa Eiche: Bart, Brille, Pfeife, Schnurrbart
for k in range(9):
    a = -0.62 + k * 0.155
    L = 4.6 - abs(k - 4) * 0.55
    p.append(stange(rund(a, 3.35, 6.9), rund(a * 0.75, 3.75, 6.9 - L), 0.42, BAR, 6, 0.06))
p += [stange(rund(s * 0.04, 3.75, 7.25), rund(s * 0.5, 3.55, 7.0), 0.34, BAR, 7, 0.08) for s in (-1, 1)]
for s in (-1, 1):
    for i in range(10):
        a0, a1 = i * pi / 5, (i + 1) * pi / 5
        p.append(stange((s * 1.05 + cos(a0) * 0.95, 4.05, 8.85 + sin(a0) * 0.95), (s * 1.05 + cos(a1) * 0.95, 4.05, 8.85 + sin(a1) * 0.95), 0.11, AU, 5))
p += [stange((0.9, 3.7, 7.0), (2.3, 5.2, 6.6), 0.13, DK, 7), cyl(0.42, 0.95, (2.4, 5.3, 6.9), RI2, 9, r2=0.5), cyl(0.4, 0.1, (2.4, 5.3, 7.36), GL, 9)]
for k in range(6):
    a = k * pi / 3 + 0.5
    p += ast(a, 5.6, 13.0, RI)
    for w in (0, 2.1, 4.2):
        x, y, z = rund(a, 5.6, 12.5 - 0.25 * (w > 3)); x += cos(w) * 0.55; y += sin(w) * 0.55
        p += [ico(0.5, (x, y, z), H3, 1, (0.85, 0.85, 1.3)), cyl(0.5, 0.35, (x, y, z + 0.45), DK, 8, r2=0.3)]  # Eicheln
keep(p, "Boss0")
p = []  # Bananen-Riese: Stauden rund um die Krone, Bananenblätter-Schopf, Schärpe
for k in range(6):
    a = k * pi / 3 + 0.5
    c = Vector(rund(a, 6.0, 13.2))
    p += ast(a, 6.0, 13.2, RI)
    for i in range(9):
        w = i * 2 * pi / 5
        z = -(i // 5) * 1.1
        q = c + Vector((cos(w) * 0.35, sin(w) * 0.35, z))
        m = q + Vector((cos(w) * 0.75, sin(w) * 0.75, -0.55))
        e = m + Vector((cos(w) * 0.1, sin(w) * 0.1, 0.95))
        p += [stange(q, m, 0.2, BA, 6, 0.27), stange(m, e, 0.27, BA, 6, 0.06)]
p += [stange(rund(-1.3 + k * 0.26, 3.45, 3.0 + k * 0.42), rund(-1.3 + (k + 1) * 0.26, 3.45, 3.0 + (k + 1) * 0.42), 0.32, TU, 6) for k in range(10)]
keep(p, "Boss1")
p = []  # Kokos-Kanone: drei Bambus-Rohre vorn, Kokosnüsse
for s, z in ((-1, 12.6), (0, 13.6), (1, 12.6)):
    a = Vector((s * 1.9, 2.4, z)); b = Vector((s * 2.5, 6.6, z + 1.2)); d = (b - a).normalized()
    p += [stange(a, b, 0.62, H3, 10, 0.72), stange(b, b + d * 0.05, 0.52, GU, 10)] + [stange(a + d * t, a + d * (t + 0.22), 0.8, DK, 10) for t in (0.5, 2.1, 3.7)]
    p.append(ico(0.5, tuple(b + d * 0.12), KO, 1))
for k in range(12):
    a = k * 2.4
    p.append(ico(0.75, rund(a, 2.95 + (k % 3) * 0.25, 13.2 + (k % 4) * 0.75), KO, 1))
p += [ico(0.8, rund(a, 6.0, 0.5), KO, 1) for a in (0.5, 0.75, 0.62, -0.6, -0.8)]
keep(p, "Boss2")
p = []  # Kristall-Koloss: Schulterkristalle und Krone
for k in range(12):
    a = k * pi / 6 + 0.26
    L = 4.6 if k % 2 else 3.0
    c = Vector(rund(a, 3.0, 13.5 + (k % 2) * 1.2)); d = Vector(rund(a, 1.0, 0.75)).normalized()
    p.append(stange(c, c + d * L, 0.62, KRI, 6, 0.02))
for k in range(9):
    a = k * 0.7 + 0.35
    c = Vector(rund(a, 4.4, 0.0)); d = Vector(rund(a, 0.45, 1.0)).normalized()
    p.append(stange(c, c + d * (2.0 + (k % 3) * 0.9), 0.55, KRI, 6, 0.02))
p += [stange(rund(s * 0.5, 3.1, 10.2), rund(s * 0.62, 4.6, 11.8), 0.4, NB, 6, 0.02) for s in (-1, 1)]
keep(p, "Boss3")
p = [cyl(3.35, 0.9, (0, 0, 12.0), AU, 14, r2=3.45), cyl(3.5, 0.25, (0, 0, 11.6), AU2, 14), cyl(3.55, 0.25, (0, 0, 12.45), AU2, 14)]  # Goldener Ur-Baum: Krone um den Stamm, Kette
for k in range(9):
    a = k * 2 * pi / 9
    p += [stange(rund(a, 3.3, 12.4), rund(a, 3.95, 14.6), 0.62, AU, 5, 0.03), ico(0.3, rund(a, 3.98, 14.75), (PI, KRI, TU)[k % 3], 1), ico(0.3, rund(a + 0.35, 3.5, 12.03), (KRI, TU, PI)[k % 3], 1)]
for k in range(13):
    t = (k - 6) / 6
    p.append(ico(0.36, rund(t * 1.1, 3.75, 3.6 + t * t * 2.0), AU, 1, (1, 0.7, 1)))
p += [cyl(1.0, 0.25, (0, 3.95, 2.7), AU2, 12, rot=(pi / 2, 0, 0))] + stern(0.75, 0, 4.1, 2.7, AU, 0.2)
keep(p, "Boss4")
p = []  # Wächter: Steinrüstung, Geweih aus Ästen, Rune auf der Brust
for row in range(3):
    for k in range(9):
        a = (k + 0.5 * (row % 2)) * 2 * pi / 9
        if row == 2 and cos(a) > 0.6: continue
        p.append(box((2.2, 0.55, 1.9), rund(a, 3.55 + row * 0.05, 1.6 + row * 1.75), (S1, S2, S3)[(k + row) % 3], 0.14, rot=(-0.08, 0, -a)))
for s in (-1, 1):
    q = [Vector((s * 1.8, 2.2, 11.5)), Vector((s * 4.4, 3.4, 13.2)), Vector((s * 6.4, 3.8, 16.0)), Vector((s * 6.6, 4.0, 19.0))]
    p += [stange(u, v, 0.5 - i * 0.1, BAR, 7, 0.4 - i * 0.12) for i, (u, v) in enumerate(zip(q, q[1:]))]
    p += [stange(q[1], q[1] + Vector((s * 0.4, 0.8, 2.6)), 0.3, BAR, 6, 0.05), stange(q[2], q[2] + Vector((s * 1.9, 0.4, 1.4)), 0.24, BAR, 6, 0.04)]
    p.append(brocken(1.5, (s * 3.7, 0.3, 11.0), S2, (1, 1, 0.8)))
    p.append(ico(0.7, (s * 3.7, 0.3, 12.1), MO, 1, (1.6, 1.6, 0.5)))
p += [cyl(1.25, 0.35, (0, 3.95, 4.6), S3, 8, rot=(pi / 2, 0, 0))] + [box((0.24, 0.1, 1.5), (x, 4.16, 4.6 + z), RUN, rot=(0, w, 0)) for x, z, w in ((0, 0, 0), (0.33, 0.35, 0.8), (-0.33, 0.35, -0.8))]
keep(p, "Waechter")
p = []  # Nebel-Riese: Eiszapfen-Bart, Schulterkristalle, Nebelringe aus Splittern
for k in range(9):
    a = -0.7 + k * 0.175
    p.append(stange(rund(a, 3.4, 6.6), rund(a * 0.85, 3.7, 3.6 - 1.4 * cos(a * 2.2)), 0.42, NB if k % 2 else KRI, 6, 0.03))
for s in (-1, 1):
    for k in range(5):
        c = Vector((s * 2.9, 0.6 - k * 0.5, 11.0 + (k % 2) * 0.7)); d = Vector((s * (1.0 + k * 0.12), 0.5 - k * 0.3, 1.1)).normalized()
        p.append(stange(c, c + d * (4.2 - abs(k - 2) * 0.8), 0.6, NB if k % 2 else KRI, 6, 0.02))
for k in range(16):
    a = k * pi / 8
    p.append(ico(0.32 + 0.12 * (k % 3), rund(a, 5.4 + 0.5 * (k % 2), 1.4 + 0.7 * sin(a * 3)), NB, 0, (0.7, 0.7, 1.6)))
keep(p, "Nebelriese")

# ---------------------------------------------------------------- Mine: Rahmen für Wasserfall und Lava, Edelstein, Glut für die Esse
p = []  # Wasserfall: Fels links, rechts und oben, Becken-Rand; Mitte unten im Ursprung, Blick +Y, Wasser 3.4 x 11
for s in (-1, 1):
    for k in range(8):
        p.append(brocken(rnd.uniform(1.0, 1.5), (s * (2.45 + rnd.uniform(-0.1, 0.5)), rnd.uniform(-0.5, 0.2), 0.4 + k * 1.45), FE if k % 2 else FE2, (0.8, 0.8, 1.0)))
    p += [ico(0.5, (s * 1.75, 0.55, z), MO, 1, (1.1, 0.7, 0.4)) for z in (1.9, 4.6, 7.4)]
for x in (-1.9, -0.6, 0.7, 1.9):
    p.append(brocken(1.3, (x, -0.2, 11.6), FE2 if x > 0 else FE, (1.1, 1, 0.7)))
for k in range(13):
    a = -0.35 + k * (pi + 0.7) / 12
    p.append(brocken(rnd.uniform(0.45, 0.75), (cos(a) * 3.35, 2.0 + sin(a) * 3.3, 0.12), FE if k % 3 else FE2, (1, 1, 0.75)))
keep(p, "FallFels")
p = []  # Lava: Krustenrand (Radius 1)
for k in range(20):
    a = k * pi / 10 + rnd.uniform(-0.06, 0.06)
    p.append(brocken(rnd.uniform(0.13, 0.21), (cos(a) * 1.0, sin(a) * 1.0, 0.03), GU if k % 3 == 0 else FE2, (1, 1, 0.85)))
for k in range(6):  # Schollen in der Glut
    a = k * 1.05 + 0.4
    p.append(cyl(0.09 + 0.03 * (k % 3), 0.04, (cos(a) * (0.35 + 0.1 * (k % 4)), sin(a) * (0.35 + 0.1 * (k % 4)), 0.035), GU, 6, rot=(0, 0, a)))
keep(p, "LavaRand")
p = [cyl(0.3, 0.2, (0, 0, 0.13), W, 8, r2=0.19), cyl(0.02, 0.42, (0, 0, -0.18), W, 8, r2=0.3)]
keep(p, "Edelstein")

# ---------------------------------------------------------------- Geheime Lichtung: behauene Findlinge mit Runen, zwei Torbögen, Altar mit Kristallblüte
LK = glueh("KristallGruen", (0.2, 0.85, 0.6), 0.12)
p = []
for i in range(9):  # Trittplatten im Kreis, dazwischen wächst der Waldboden
    a = i * 2 * pi / 9
    for r_ in (1.55, 2.65):
        p.append(cyl(rnd.uniform(0.36, 0.52), 0.1, (cos(a + r_) * r_, sin(a + r_) * r_, 0.03), (S1, S3)[i % 2], 7, rot=(0, 0, rnd.random()), bevel=0.03))
steine = []
for i in range(8):
    a = i * pi / 4
    h_ = (2.9, 2.9, 2.0, 2.5, 2.9, 2.9, 2.3, 1.8)[i]
    x, y = cos(a) * 4.0, sin(a) * 4.0
    g = [box((1.05, 0.62, h_), (0, 0, h_ / 2 - 0.05), (S1, S2)[i % 2], 0.16, 2, taper=(0.72, 0.8)), brocken(0.42, (0.5, 0.25, 0.1), S2), brocken(0.32, (-0.5, -0.2, 0.08), S3), ico(0.34, (-0.1, 0.05, h_ - 0.08), MO, 1, (1.2, 0.8, 0.35)), ico(0.3, (0.3, -0.25, 0.3), MO, 1, (1, 0.6, 0.8))]
    for s in (-1, 1):  # Rune innen und außen eingelassen
        yy = s * 0.29
        g += [box((0.07, 0.05, 0.62), (0, yy, h_ * 0.55), RUN), box((0.07, 0.05, 0.34), (0.11, yy, h_ * 0.55 + (0.16 if i % 2 else -0.12)), RUN, rot=(0, 0.8, 0)), box((0.07, 0.05, 0.34), (-0.11, yy, h_ * 0.55 + (0.16 if i % 3 else -0.12)), RUN, rot=(0, -0.8, 0))]
    p += stell(g, (x, y, 0), a + pi / 2)
for i in (0, 4):  # Decksteine über je zwei hohen Steinen
    a = (i + 0.5) * pi / 4
    p += stell([box((4.0, 0.8, 0.5), (0, 0, 3.02), S3, 0.14, 2), ico(0.4, (0.8, 0.1, 3.28), MO, 1, (1.6, 0.9, 0.3)), ico(0.3, (-1.0, -0.1, 3.27), MO, 1, (1.4, 0.9, 0.3))], (cos(a) * 3.7, sin(a) * 3.7, 0), a + pi / 2)
p += [cyl(1.0, 0.24, (0, 0, 0.12), S2, 9, bevel=0.04), cyl(0.62, 0.5, (0, 0, 0.46), S1, 8, r2=0.5), cyl(0.85, 0.2, (0, 0, 0.78), S3, 9, r2=0.95, bevel=0.03), cyl(0.72, 0.06, (0, 0, 0.88), MO, 9)]
for k in range(7):
    a = k * 2 * pi / 6
    d = Vector((0, 0, 1)) if k == 6 else Vector((cos(a) * 0.55, sin(a) * 0.55, 1)).normalized()
    L = 1.15 if k == 6 else 0.62 + 0.12 * (k % 2)
    c = Vector((cos(a) * 0.16, sin(a) * 0.16, 0.85)) if k < 6 else Vector((0, 0, 0.85))
    p += [stange(c, c + d * L * 0.7, 0.1, LK, 6, 0.16), stange(c + d * L * 0.7, c + d * L, 0.16, LK, 6, 0.01)]
for i in range(30):  # Farn und Blumen
    a, r_ = rnd.uniform(0, 2 * pi), rnd.uniform(1.9, 4.7)
    x, y = cos(a) * r_, sin(a) * r_
    if i % 3 == 0:
        p += [box((0.12, 0.5, 0.03), (x + cos(w) * 0.2, y + sin(w) * 0.2, 0.2), LA if w < 3 else LA2, rot=(0.6, 0, w - pi / 2), taper=(1, 1)) for w in (0.3, 1.6, 2.8, 4.1, 5.2)]
    else:
        p += [stange((x, y, 0), (x, y, 0.34), 0.02, LA, 4), ico(0.1, (x, y, 0.37), (RT, GE, WS, LI)[i % 4], 1, (1, 1, 0.6)), ico(0.045, (x, y, 0.42), AU, 0)]
keep(p, "Steinkreis")

export(os.path.join(D, "..", "models", "welt149.glb"))
if "--bild" in sys.argv:  # Vorschau: python art/welt149.py --bild ZIEL NAME...
    k = sys.argv.index("--bild")
    for n in sys.argv[k + 2:]:
        render_icon(os.path.join(sys.argv[k + 1], n + ".png"), [out[n]], 360, cam_dir=(0.9, 1.5, 0.6))
print("OK")
