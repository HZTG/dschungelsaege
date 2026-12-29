# Runde 215: vierzehn lustige Kleidungsstücke für die eigene Figur (models/kleid215.glb), gleiche Regeln wie art/figur218.py:
# Name "<Teil>_<Gelenk>", F1/F2 = wählbare Farben, Schichten auf denselben Rumpf-Ringen. Aufruf: kleid215.py [icons] [/pfad/für/vorschau]
import ast
import os
import sys
D0 = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, D0)
P = 0.036; SRC = open(os.path.join(D0, "figur218.py"), encoding="utf-8").read()
exec(SRC[:SRC.index("# ================================================================ Haut")])
for n_ in ast.parse(SRC).body:   # die Schnittmuster von dort
    if isinstance(n_, ast.FunctionDef) and n_.name in ("rock_oben", "kragen", "aermel", "buendchen", "bund", "hosenbein", "saum", "umhang", "mantel", "arm_haut", "bein_haut"):
        exec(ast.get_source_segment(SRC, n_))
from lib import render_icon
D = f.f["arm"]
R0 = f.rumpf_obj = ziel(0.0); R1 = ziel(0.014); R2 = ziel(0.004); P = 0.036; RJ = ziel(P)
BW = 0.118 * min(B, 1.2)
OFFEN = lambda a: (pi / 2 + a, pi / 2 + 2 * pi - a)
c_, s_ = math.cos, math.sin
WURST = mat("WurstBraun", (0.62, 0.25, 0.12)); ORANGE = mat("SchnabelOrange", (1.0, 0.55, 0.1)); KNO = mat("KnochenWeiss", (0.95, 0.92, 0.82))
FEUER = mat("FeuerGelb", (1.0, 0.75, 0.15)); FEUER2 = mat("FeuerRot", (0.98, 0.35, 0.1)); STAHL = mat("EisenBlech", (0.66, 0.7, 0.75), metal=0.5)


def feder(p, aussen, runter, b, m):
    """Eine Feder: Wurzel p, zeigt nach aussen und runter"""
    a = Vector(aussen).normalized(); q = a.cross(Vector((0, 0, 1))).normalized()
    return huelle([p + q * b + a * 0.0, p - q * b, p + q * b * 0.9 + a * 0.03 - Vector((0, 0, runter * 0.6)), p - q * b * 0.9 + a * 0.03 - Vector((0, 0, runter * 0.6)), p + a * 0.035 - Vector((0, 0, runter)), p + Vector((0, 0, 0.02)) - a * 0.01], m)


# ---------------------------------------------------------------- Oberteile
# 9 Hühnerpulli: Federreihen, Flügel an den Ärmeln, Schwanzfedern
o = [*rock_oben(F1F, 0.57, 0.012, None, 0.62), kragen(F1F, 0.02, 1.36)]
for j, (z, nn) in enumerate(((0.66, 11), (0.82, 11), (0.98, 11), (1.13, 10))):
    r = rumpf_bei(f, z, z + 0.02, 0.014)[0]
    for i in range(nn):
        a = 2 * pi * (i + 0.5 * (j % 2)) / nn
        o.append(feder(Vector((r[1] * c_(a), (r[2] if s_(a) > 0 else r[3]) * s_(a), z)), (c_(a), s_(a), 0), 0.1, 0.055, F2F if j == 0 else F1F))
for i in (-1, 0, 1):
    o.append(huelle([Vector((i * 0.05 + a * 0.035, y, z)) for a in (-1, 1) for y, z in ((-0.2, 0.62), (-0.23, 0.7))] + [Vector((i * 0.13 + a * 0.045, -0.42, 0.86 - abs(i) * 0.04)) for a in (-1, 1)] + [Vector((i * 0.15, -0.46, 0.93 - abs(i) * 0.05))], F2F))
teil("Ob9", "Torso", *o)


def fluegel(s):
    l = [aermel(s, F1F, 0.672, 1.05)]
    for i in range(5):
        z = 1.02 - i * 0.075
        l.append(huelle([A(s, 0.07, y, z + dz) for y in (-0.05, 0.05) for dz in (0.0, 0.06)] + [A(s, 0.1, -0.06, z - 0.02), A(s, 0.12, -0.13 - 0.012 * i, z - 0.07), A(s, 0.09, -0.12, z - 0.02)], F2F if i > 2 else F1F))
    return l


seiten("Ob9", "Arm", fluegel)
# 10 Knochenhemd
rip = []
for i, (z, w) in enumerate(((1.1, 0.13), (1.02, 0.15), (0.94, 0.145), (0.86, 0.11))):
    for s in (-1, 1):
        rip += [auf(R0, s * (0.045 + w * 0.3), z, (w * 0.62, 0.022, 0.032), F2, rot=0.18 * s, tiefe=0.0), auf(R0, s * (0.045 + w * 0.88), z - 0.02, (w * 0.62, 0.022, 0.03), F2, rot=0.5 * s, tiefe=0.0)]
teil("Ob10", "Torso", *rock_oben(F1), loft_z([(1.25, 0.175, 0.16, 0.14, 0), (1.3, 0.17, 0.155, 0.13, 0)], F1, 10), auf(R0, 0, 0.94, (0.04, 0.03, 0.44), F2, tiefe=0.0), *rip,
     *[auf(R0, 0, z, (0.075, 0.03, 0.04), F2, tiefe=0.0, von=-1) for z in (0.72, 0.8, 0.88, 0.96, 1.04, 1.12)], *[auf(R0, s * 0.075, 0.68, (0.1, 0.026, 0.06), F2, rot=0.4 * s, tiefe=0.0) for s in (-1, 1)])


def knochen(s):
    x = 0.1
    return [aermel(s, F1, 0.672), *[glied([A(s, x + dx, 0.012, a), A(s, x + dx, 0.012, b)], 0.018, F2, 5) for a, b, dx in ((1.04, 0.9, -0.012), (0.83, 0.71, 0.0))],
            *[kugel(A(s, x + dx, 0.012 + y, z), 0.024, F2) for z, dx in ((1.04, -0.012), (0.9, -0.012), (0.83, 0.0), (0.71, 0.0)) for y in (-0.016, 0.016)]]


seiten("Ob10", "Arm", knochen)
# 11 Muskeln zum Anziehen: aus Schaumstoff, mit Reißverschluss hinten
R9 = ziel(0.02)
o = [loft_z(rumpf_bei(f, 0.6, 1.32, 0.012), F1L, 10), loft_z([(1.27, 0.15, 0.135, 0.12, 0), (1.33, 0.128, 0.118, 0.1, 0)], HAUT, 10)]
o += [knolle((s * 0.105, 0.225, 1.07), 0.105, 0.055, 0.08, F1L, 8, 4) for s in (-1, 1)] + [knolle((s * 0.055, 0.242, z), 0.05, 0.035, 0.04, F1L, 7, 3) for s in (-1, 1) for z in (0.93, 0.845, 0.76)]
o += [kugel((s * 0.13, 0.272, 1.045), 0.014, F2L) for s in (-1, 1)] + [schale(f, F2L, 0.57, 0.64, 0.024), auf(R9, 0, 0.94, (0.02, 0.02, 0.56), F2L, von=-1), auf(R9, 0, 1.2, (0.045, 0.03, 0.045), GOLD, von=-1)]
teil("Ob11", "Torso", *o)
seiten("Ob11", "Arm", lambda s: [aermel(s, F1L, 0.672, 1.02), knolle(A(s, 0.0, 0.0, 1.05), 0.115 * D, 0.115 * D, 0.08, F1L, 8, 4), knolle(A(s, 0.012, 0.035, 0.93), 0.105 * D, 0.1 * D, 0.085, F1L, 8, 4), knolle(A(s, 0.014, 0.01, 0.775), 0.098 * D, 0.1 * D, 0.07, F1L, 8, 4), buendchen(s, F2L, 0.66, 1.0, 0.03, 0.092)])


# ---------------------------------------------------------------- Hosen
# 8 Tutu: drei Lagen Tüll, Strumpfhose darunter
def tuell(z, r, wo, m, n=20, k=0.05):
    pts = []
    bm = bmesh.new()
    innen = [bm.verts.new((0.27 * c_(2 * pi * i / n), 0.215 * s_(2 * pi * i / n), z + 0.02)) for i in range(n)]
    aussen = [bm.verts.new((r * (1 + 0.07 * (i % 2)) * c_(2 * pi * i / n), r * 0.9 * (1 + 0.07 * (i % 2)) * s_(2 * pi * i / n), z + wo + (k if i % 2 else 0))) for i in range(n)]
    for i in range(n):
        q = (innen[i], innen[(i + 1) % n], aussen[(i + 1) % n], aussen[i])
        bm.faces.new(q)
    g = bmesh.ops.duplicate(bm, geom=list(bm.verts) + list(bm.faces))   # auch von unten zu sehen
    unten_ = [e for e in g["geom"] if isinstance(e, bmesh.types.BMFace)]
    for v in [e for e in g["geom"] if isinstance(e, bmesh.types.BMVert)]:
        v.co.z -= 0.008
    bmesh.ops.reverse_faces(bm, faces=unten_)
    from figur_kit import _obj
    ob = _obj(bm, m)
    return ob


teil("Ho8", "Torso", bund(F2, 0.006), schale(f, F1, 0.54, 0.62, 0.02), tuell(0.555, 0.5, 0.005, F1), tuell(0.54, 0.47, -0.05, F1L), tuell(0.525, 0.43, -0.1, F2), *[auf(R1, s * 0.05, 0.585, (0.085, 0.05, 0.06), F2L, rot=0.5 * s) for s in (-1, 1)])
seiten("Ho8", "Leg", lambda s: [hosenbein(s, F2, 0.17, 0.97)])
# 9 Lange Unterhose zu kurz: Herzchen-Unterhose
teil("Ho9", "Torso", bund(F1, 0.01), schale(f, F2, 0.575, 0.625, 0.02), auf(R2, 0.0, 0.52, (0.02, 0.03, 0.09), F2), auf(R1, 0.0, 0.6, (0.05, 0.03, 0.05), GOLD))
seiten("Ho9", "Leg", lambda s: [hosenbein(s, F1, 0.4, 1.12, 0.138), saum(s, F2, 0.39, 0.025, 0.146)])


# ---------------------------------------------------------------- Schuhe
def s8(s):   # Entenfüße
    x = f.huefte(s)
    pf = [Vector((x + a * BW * 0.7, -0.12, z)) for a in (-1, 1) for z in (0.0, 0.07)] + [Vector((x + a * BW * 0.6, 0.06, 0.11)) for a in (-1, 1)]
    o = [huelle(pf + [Vector((x + a * BW * 0.8, 0.1, 0.0)) for a in (-1, 1)], F1L), saum(s, F1L, 0.09, 0.09, 0.075)]
    for k in (-1, 0, 1):   # drei Zehen, dazwischen Schwimmhaut
        sp = Vector((x + k * BW * 1.15, 0.33 - abs(k) * 0.05, 0.0))
        o.append(huelle([Vector((x + a * 0.045, 0.02, z)) for a in (-1, 1) for z in (0.0, 0.1)] + [sp + Vector((a * 0.038, 0, z)) for a in (-1, 1) for z in (0.0, 0.035)] + [sp + Vector((0, 0.045, 0.012))], F1L))
    o.append(huelle([Vector((x + a * BW * 1.15, 0.26, z)) for a in (-1, 1) for z in (0.0, 0.018)] + [Vector((x + a * 0.05, 0.0, z)) for a in (-1, 1) for z in (0.0, 0.05)] + [Vector((x, 0.31, z)) for z in (0.0, 0.018)], F2L))
    return o


def s9(s):   # Bärentatzen
    x = f.huefte(s)
    o = [knolle((x, 0.05, 0.075), BW * 1.3, 0.2, 0.09, F1F, 10, 4, 0.18), saum(s, F1F, 0.13, 0.08, 0.112), huelle([Vector((x + a * BW * 1.1, b, z)) for a in (-1, 1) for b in (-0.12, 0.2) for z in (0, 0.02)], F2F)]
    for k in range(4):
        px = x + (k - 1.5) * 0.068; py = 0.215 - abs(k - 1.5) * 0.028
        o.append(kugel((px, py, 0.07), 0.048, F1F, 1, 1, 1.05))
        o.append(huelle([Vector((px + a * 0.014, py + 0.03, z)) for a in (-1, 1) for z in (0.055, 0.09)] + [Vector((px, py + 0.1, 0.035))], KNO))
    return o


def s10(s):   # Clownschuhe
    x = f.huefte(s); bw = BW
    o = [huelle([Vector((x + a * bw * 0.8, b, z)) for a in (-1, 1) for b, z in ((-0.12, 0.04), (0.1, 0.04), (0.07, 0.17), (-0.1, 0.19))], F2L), knolle((x + s * 0.03, 0.28, 0.095), bw * 1.35, 0.17, 0.085, F1L, 10, 4),
         huelle([Vector((x + a * bw * 0.8, 0.02, z)) for a in (-1, 1) for z in (0.04, 0.12)] + [Vector((x + s * 0.03 + a * bw, 0.26, z)) for a in (-1, 1) for z in (0.04, 0.13)], F1L)]
    o.append(huelle([Vector((x + a * bw * 0.9, -0.135, z)) for a in (-1, 1) for z in (0, 0.045)] + [Vector((x + s * 0.03 + a * bw * 1.4, y, z)) for a in (-1, 1) for y in (0.2, 0.33) for z in (0, 0.045)] + [Vector((x + s * 0.03 + a * bw * 0.7, 0.46, z)) for a in (-1, 1) for z in (0, 0.045)], WEISS))
    o += [box((0.1, 0.022, 0.018), (x + s * 0.008, y, 0.165 - (y - 0.05) * 0.25), WEISS, rot=(0, 0, 0.3)) for y in (0.05, 0.1, 0.15)] + [kugel((x + s * 0.03, 0.42, 0.13), 0.036, F2L)]
    return o + [saum(s, F2L, 0.18, 0.05, 0.105)]


for i, fn in ((8, s8), (9, s9), (10, s10)):
    seiten("Sc%d" % i, "Leg", fn)

# ---------------------------------------------------------------- Jacke: Schwimmring mit Entenkopf
def ring(z, rx, ry, r, m, m2, n=16, k=7):
    l = []
    for i in range(n):
        rs = []
        for a in (2 * pi * i / n, 2 * pi * (i + 1) / n):
            rs.append([Vector(((rx + r * c_(b)) * c_(a), (ry + r * c_(b)) * s_(a), z + r * 0.95 * s_(b))) for b in [2 * pi * q / k for q in range(k)]])
        l.append(_loft(rs, m2 if i % 4 == 0 else m))
    return l


teil("Ja8", "Torso", *ring(0.6, 0.345, 0.33, 0.085, F1L, F2L), glied([(0, 0.4, 0.64), (0, 0.47, 0.74), (0, 0.46, 0.84)], 0.065, F1L, 8), kugel((0, 0.48, 0.9), 0.092, F1L),
     huelle([Vector((a * 0.045, 0.55, z)) for a in (-1, 1) for z in (0.87, 0.905)] + [Vector((a * 0.04, 0.65, 0.878)) for a in (-1, 1)], ORANGE), *[kugel((s * 0.052, 0.545, 0.94), 0.022, WEISS) for s in (-1, 1)], *[kugel((s * 0.056, 0.563, 0.942), 0.012, PUP) for s in (-1, 1)],
     huelle([Vector((a * 0.05, -0.4, 0.63)) for a in (-1, 1)] + [Vector((a * 0.03, -0.44, 0.7)) for a in (-1, 1)] + [Vector((0, -0.52, 0.76)), Vector((0, -0.4, 0.7))], F1L))


# ---------------------------------------------------------------- Rücken
def gurte(m):
    return [auf(R1, s * 0.17, z, (0.06, 0.03, 0.12), m, von=v) for s in (-1, 1) for v in (1, -1) for z in (0.88, 0.98, 1.08, 1.17)] + [box((0.06, 0.24, 0.03), (s * 0.17, 0, 1.25), m) for s in (-1, 1)]


# 6 Schmetterlingsflügel
def fluegel2(punkte, m, y0, dick=0.016, k=1.0, dy=0.0, nach=0.35):
    """Umriss in x/z, die Spitzen zeigen nach hinten"""
    l = []
    for s in (-1, 1):
        cx = sum(p[0] for p in punkte) / len(punkte); cz = sum(p[1] for p in punkte) / len(punkte)
        q = [((x - cx) * k + cx, (z - cz) * k + cz) for x, z in punkte]
        l.append(huelle([Vector((s * x, y0 - abs(x) * nach + d, z)) for x, z in q for d in (dy, dy - dick)], m))
    return l


OB = [(0.05, 1.14), (0.2, 1.36), (0.42, 1.5), (0.6, 1.46), (0.63, 1.28), (0.5, 1.06), (0.25, 0.98), (0.05, 1.02)]
UN = [(0.05, 1.02), (0.22, 0.99), (0.42, 0.93), (0.5, 0.76), (0.42, 0.58), (0.3, 0.55), (0.16, 0.7), (0.05, 0.9)]
o = fluegel2(OB, F2L, -0.29) + fluegel2(UN, F2L, -0.285) + fluegel2(OB, F1, -0.29, 0.03, 0.82, 0.007) + fluegel2(UN, F1, -0.285, 0.03, 0.78, 0.007)
for s in (-1, 1):
    for x, z, r in ((0.45, 1.33, 0.07), (0.36, 0.76, 0.055), (0.27, 1.17, 0.04)):
        o.append(huelle([Vector((s * (x + r * c_(a)), -0.29 - (x + r * c_(a)) * 0.35 + d, z + r * s_(a))) for a in [i * pi / 4 for i in range(8)] for d in (0.014, -0.03)], F2L if r != 0.055 else GELB))
teil("Um6", "Torso", *o, knolle((0, -0.27, 1.02), 0.045, 0.05, 0.2, SCHWARZ, 7, 4), *gurte(F2L))
# 7 Haifischflosse
teil("Um7", "Torso", huelle([Vector((s * b, y, z)) for y, z, b in ((-0.2, 0.68, 0.08), (-0.2, 1.22, 0.07), (-0.42, 1.04, 0.045), (-0.56, 0.86, 0.022), (-0.66, 0.66, 0.008), (-0.6, 0.64, 0.01), (-0.4, 0.7, 0.05)) for s in (-1, 1)], F1L), auf(R1, 0, 0.94, (0.3, 0.06, 0.54), F2L, von=-1),
     *[box((0.19 - 0.02 * i, 0.03, 0.014), (0, -0.3, 0.84 + 0.055 * i), SCHWARZ, rot=(0.0, 0, 0)) for i in range(3)], *gurte(F2L))
# 8 Raketen-Rucksack aus Konservendosen
o = []
for s in (-1, 1):
    x = s * 0.115; y = -0.33
    o += [loft_z([(0.72, 0.085, 0.085, 0.085, y), (0.74, 0.1, 0.1, 0.1, y), (1.14, 0.1, 0.1, 0.1, y), (1.2, 0.075, 0.075, 0.075, y), (1.3, 0.012, 0.012, 0.012, y)], F1L, 10, None, x), loft_z([(0.64, 0.085, 0.085, 0.085, y), (0.72, 0.05, 0.05, 0.05, y)], STAHL, 10, None, x),
          loft_z([(0.86, 0.105, 0.105, 0.105, y), (0.96, 0.105, 0.105, 0.105, y)], F2L, 10, None, x), loft_z([(0.44, 0.006, 0.006, 0.006, y), (0.52, 0.05, 0.05, 0.05, y), (0.65, 0.062, 0.062, 0.062, y)], FEUER2, 7, None, x),
          loft_z([(0.52, 0.006, 0.006, 0.006, y), (0.57, 0.036, 0.036, 0.036, y - 0.03), (0.65, 0.05, 0.05, 0.05, y - 0.02)], FEUER, 7, None, x), huelle([Vector((x + s * q, y + d, z)) for q, z in ((0.08, 0.92), (0.08, 0.72), (0.19, 0.66), (0.19, 0.74)) for d in (-0.012, 0.012)], F2L)]
teil("Um8", "Torso", *o, box((0.16, 0.08, 0.3), (0, -0.27, 0.98), STAHL), kugel((0, -0.33, 1.04), 0.034, ROT), *gurte(F2L))

# ---------------------------------------------------------------- Hals
o = []
for i in range(9):   # Würstchenkette
    a = pi / 2 + 2 * pi * (i + 0.5) / 9
    zf = lambda a: 1.17 - 0.16 * max(0, s_(a)) + 0.06 * max(0, -s_(a))
    ps = []
    for q in (-0.27, -0.12, 0.12, 0.27):
        b = a + q; z = zf(b); r = rumpf_bei(f, min(z, 1.2), 1.31, 0.055)[0]
        ps.append((min(r[1], 0.3) * c_(b), (r[2] if s_(b) > 0 else r[3]) * s_(b), z - (0.018 if abs(q) < 0.2 else 0)))
    o.append(glied(ps, 0.036, WURST if i % 2 else F1L, 7)); o.append(kugel(ps[0], 0.018, F2L))
teil("Ha6", "Torso", *o)
kr = [(1.21, 0.03), (1.0, 0.045), (0.8, 0.055), (0.6, 0.062), (0.42, 0.068)]   # Krawatte bis zu den Knien
o = [loft_z([(1.225, 0.225, 0.2, 0.18, 0), (1.26, 0.21, 0.19, 0.17, 0)], WEISS, 10), huelle([Vector((a * w, y, z)) for a in (-1, 1) for w, z in ((0.05, 1.25), (0.032, 1.185)) for y in (0.22, 0.29)], F2)]
for (z1, w1), (z2, w2) in zip(kr, kr[1:]):
    y1 = 0.285 + (0.0 if z1 > 1.1 else 0.012); y2 = 0.3
    o.append(huelle([Vector((a * w1, y, z1)) for a in (-1, 1) for y in (y1 - 0.02, y1)] + [Vector((a * w2, y, z2)) for a in (-1, 1) for y in (y2 - 0.02, y2)], F1))
o.append(huelle([Vector((a * 0.068, y, 0.42)) for a in (-1, 1) for y in (0.28, 0.3)] + [Vector((0, y, 0.33)) for y in (0.28, 0.3)], F1))
o += [kugel((0.014 * (-1) ** i, 0.302, 1.1 - 0.13 * i), 0.024, F2, 1, 0.4, 1) for i in range(6)]
teil("Ha7", "Torso", *o)

for o in list(bpy.context.scene.objects):
    if o not in alle:
        weg(o)
export(os.path.join(D0, "..", "models", "kleid215.glb"), alle)
n = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in alle}
print("OK", len(alle), "Teile", sum(n.values()), "Dreiecke", {k: v for k, v in n.items() if v > 500})
if "icons" in sys.argv:
    gr = {}
    for o in alle:
        gr.setdefault(o.name.split("_")[0], []).append(o)
    LISTE = open(os.path.join(D0, "..", "lookliste.gd"), encoding="utf-8").read()
    import re
    bunt = {}
    for k in ("ob", "ho", "sc", "ja", "um", "hl"):   # Bilder in den Farben, die das Stück von allein hat
        zeile = LISTE[LISTE.index('"%s": [[' % k):]
        for i, m_ in enumerate(re.findall(r'Color[(.]([^)\]]*?)\)?, Color[(.]([^)\]]*?)\)?, \d+\]', zeile[:zeile.index("]],")+3])):
            bunt[{"hl": "Ha"}.get(k, k.capitalize()) + str(i)] = [tuple(float(x) for x in q.split(",")) if "," in q else (1, 1, 1) for q in m_]
    for k, l in gr.items():
        for m_ in bpy.data.materials:
            for q in (0, 1):
                if m_.name.startswith("F%d" % (q + 1)) and m_.use_nodes:
                    for nd in m_.node_tree.nodes:
                        if nd.type == "BSDF_PRINCIPLED":
                            nd.inputs["Base Color"].default_value = (*bunt[k][q], 1)
        hinten = k.startswith("Um")
        render_icon(os.path.join(D0, "..", "icons", "kl_%s.png" % k.lower()), l, 128, cam_dir=(0.6, -1.7 if hinten else 1.7, 0.5))
