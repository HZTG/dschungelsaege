# Gäste-Hütte (gasthuette.gd): runde Stube aus Bohlen, das Dach ist eine Schlafmütze mit Bommel. Dazu Tür, Licht hinter den Fenstern,
# zwei Ausbauten, das Z zum Schnarchen, das Säckchen auf der Stufe und die fünf Gäste vom Lagerfeuer (campleben159.py) zum Laufen.
# Vorderseite +Y (Godot -Z), Ursprung = Mitte am Boden. Aufruf: gasthuette.py [/ordner für Probebilder]
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
from figur_kit import *
from wild_kit import dreh, rohr
from math import pi, sin, cos
from mathutils import Vector
reset()
D = os.path.dirname(os.path.abspath(__file__)); M = os.path.join(D, "..", "models")
teile = {}
def neu(o, name, origin=(0, 0, 0), g=1.0):  # g: die Hütte ist 1,2-fach, damit die Gäste durch die Tür passen
    t = teile[name] = join(o, name, origin); t.data.transform(Matrix.Scale(g, 4)); t.location = Vector(origin) * g

# ---- Die Gäste: dieselben Zeilen wie am Lagerfeuer, nur mit Beinen zum Laufen
def figur(name, hose, hemd, haut, extra, arm_mat, g=1.0, form=None, **k):
    f = Figur(g, **(form or {}))
    beine(f, hose, schuh=STIEFEL); rumpf(f, hemd, hose); arme(f, arm_mat, haut, "lang"); kopf(f, haut, **k); extra(f)
    for o in f.fertig({a: name + b for a, b in (("Torso", "Rumpf"), ("Head", "Kopf"), ("ArmL", "ArmL"), ("ArmR", "ArmR"), ("LegL", "BeinL"), ("LegR", "BeinR"))}).values(): teile[o.name] = o
SKIN = pm("Skin"); SKIN2 = pm("SkinDunkel"); BLK = mat("BrillenMetall", (0.2, 0.18, 0.16), 0.6, 0.4); GOLD = pm("Gold")
WL = mat("WoodLight", (0.74, 0.52, 0.31)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); WM = mat("WoodMid", (0.6, 0.4, 0.23))
STIEFEL = mat("Stiefel", (0.3, 0.2, 0.12)); WEISS = mat("HemdWeiss", (0.93, 0.91, 0.84))
VORN = (0.35, pi - 0.35)
quelle = open(os.path.join(D, "campleben159.py")).read()
quelle = quelle[quelle.index("BLAU = mat("):quelle.index('parts.append(join([rohr([(-0.75, 0, 0.27)')]
gast = figur
exec(quelle)

# ---- Die Hütte
STEIN = [mat("Stone", (0.62, 0.61, 0.57)), mat("StoneDunkel", (0.5, 0.49, 0.47))]
MB = mat("ClothMuetzeBlau", (0.27, 0.42, 0.72)); MC = mat("ClothMuetzeCreme", (0.95, 0.9, 0.76)); ROTT = mat("ClothRot", (0.82, 0.3, 0.24))
GLAS = mat("GlasDunkel", (0.2, 0.27, 0.36)); GLUT = mat("WindowGlow", (1.0, 0.85, 0.5), emit=(0.6, 0.4, 0.1)); EIS = mat("MetalDunkel", (0.27, 0.26, 0.28), 0.4, 0.5)
STIRN = mat("Stirnholz", (0.82, 0.64, 0.4)); BLATT = mat("Leaf", (0.36, 0.62, 0.28)); BODEN = 0.24; R = 1.5; HOCH = 1.86
def rund(w, r=R): return (r * cos(w), r * sin(w))
def z_form(b, h, s): return [(-b, h), (b, h), (b, h - s), (-b + s * 1.4, -h + s), (b, -h + s), (b, -h), (-b, -h), (-b, -h + s), (b - s * 1.4, h - s), (-b, h - s)]

o = [cyl(1.52, BODEN, (0, 0, BODEN / 2), WM, 16)]
for k in range(15):  # Steinkranz, vorn frei für die Stufe
    w = pi / 2 + 0.42 + (2 * pi - 0.84) * k / 14
    o.append(box((0.6 - 0.05 * (k % 3), 0.3, 0.27 + 0.05 * (k % 2)), (*rund(w, 1.6), 0.13), STEIN[k % 3 == 1], 0.06, rot=(0.05 * (k % 2), 0, w + pi / 2)))
N = 13
for k in range(N):  # Bohlen rundherum, vorn eine Lücke für die Tür
    w = pi / 2 + 0.314 + (2 * pi - 0.628) * (k + 0.5) / N
    o.append(box((0.68, 0.15, HOCH), (*rund(w), BODEN + HOCH / 2), (WL, WM, WL, WL)[k % 4], 0.03, rot=(0, 0, w + pi / 2)))
o.append(box((1.0, 0.15, 0.3), (0, 1.46, BODEN + HOCH - 0.15), WL, 0.03))
for z in (0.46, 1.98):  # zwei Reifen halten die Bohlen
    for k in range(N):
        w = pi / 2 + 0.314 + (2 * pi - 0.628) * (k + 0.5) / N
        o.append(box((0.74, 0.05, 0.11), (*rund(w, 1.595), z), WD, 0.015, rot=(0, 0, w + pi / 2)))
for s in (-1, 1): o.append(rohr([(s * 0.5, 1.5, BODEN), (s * 0.51, 1.53, 1.2), (s * 0.5, 1.5, 1.95)], [0.1, 0.085, 0.095], WD, 6))  # Türpfosten
o.append(rohr([(-0.72, 1.55, 1.86), (0, 1.58, 1.93), (0.72, 1.55, 1.86)], [0.09, 0.11, 0.09], WD, 6))
FEN = [pi / 2 + 0.314 + (2 * pi - 0.628) * (k + 0.5) / N for k in (1, N - 2, 6)]
for w in FEN:  # Bullaugen
    for rr, tief, m in ((0.31, 0.12, WD), (0.23, 0.15, GLAS)):
        o.append(cyl(rr, tief, (*rund(w, 1.57), 1.28), m, 10, rot=(pi / 2, 0, w + pi / 2)))
    for q in (0, pi / 2): o.append(box((0.46, 0.03, 0.045), (*rund(w, 1.655), 1.28), WD, rot=(0, q, w + pi / 2)))
muetze_ab = len(o)
# Schlafmütze: jede Reihe steht unten etwas über, die Spitze kippt zur Seite
pfad = [(0, 0, 2.02), (0, 0, 2.4), (0.02, 0, 2.78), (0.08, 0, 3.14), (0.22, 0, 3.47), (0.46, 0, 3.73), (0.78, 0.02, 3.86), (1.12, 0.05, 3.82), (1.4, 0.08, 3.6)]
rad = [1.98, 1.72, 1.4, 1.08, 0.79, 0.55, 0.38, 0.27, 0.17]
o.append(cyl(1.86, 0.16, (0, 0, 2.04), WD, 16, r2=1.7))
rnd = [Vector(p) for p in pfad]
for k in range(8):
    a, b = rnd[k], rnd[k + 1]
    o.append(rohr([tuple(a - (b - a) * 0.12), tuple(b)], [rad[k] * 1.05, rad[k + 1] * 0.97], (MB, MC)[k % 2], 16 if k < 4 else 11))
for k in range(20):  # wulstiger Rand der Mütze
    w = 2 * pi * k / 20
    o.append(knolle((*rund(w, 1.95), 1.97 + 0.02 * (k % 2)), 0.3, 0.19, 0.15, MC, 7, 3))
o += [knolle((1.5, 0.09, 3.38), 0.25, 0.25, 0.25, ROTT, 9, 5)]
# Flicken auf der Mütze
o.append(box((0.42, 0.05, 0.36), (0.3, 1.5, 2.58), ROTT, 0.02, rot=(0.72, 0.15, -0.2)))
muetze_bis = len(o)
# Ofenrohr hinten links, daraus kommen nachts die Z
o += [cyl(0.13, 1.9, (-1.12, -0.75, 2.75), EIS, 8), cyl(0.17, 0.08, (-1.12, -0.75, 3.55), EIS, 8), cyl(0.26, 0.14, (-1.12, -0.75, 3.82), EIS, 8, r2=0.05)]
# Stufen: zwei Baumscheiben
for y, r, h in ((1.98, 0.5, 0.14), (2.5, 0.36, 0.07)):
    o += [cyl(r, h, (0, y, h / 2), WD, 11), cyl(r * 0.86, h + 0.02, (0, y, h / 2), STIRN, 11)]
# Laterne am Pfosten
o += [rohr([(0.72, 1.36, 1.72), (0.8, 1.66, 1.78), (0.8, 1.74, 1.7)], 0.025, EIS, 5), dreh([(0.11, 1.6), (0.03, 1.7)], EIS, 6, (0.8, 1.74, 0)), dreh([(0.09, 1.34), (0.1, 1.38)], EIS, 6, (0.8, 1.74, 0)), dreh([(0.07, 1.38), (0.085, 1.6)], GLAS, 6, (0.8, 1.74, 0))]
# Bett in der Stube, zu sehen, wenn die Tür offen steht
o += [box((1.5, 0.8, 0.28), (0, -0.85, BODEN + 0.14), WD, 0.03), box((1.42, 0.74, 0.16), (0, -0.85, BODEN + 0.34), WEISS, 0.05), box((0.95, 0.78, 0.14), (-0.22, -0.85, BODEN + 0.42), ROTT, 0.05), box((0.36, 0.56, 0.14), (0.48, -0.85, BODEN + 0.47), MC, 0.06)]
neu(o[muetze_ab:muetze_bis], "GastMuetze", (0, 0, 1.97), 1.2)
neu(o[:muetze_ab] + o[muetze_bis:], "GastHuette", g=1.2)

glut = [cyl(0.225, 0.16, (*rund(w, 1.57), 1.28), GLUT, 10, rot=(pi / 2, 0, w + pi / 2)) for w in FEN] + [dreh([(0.075, 1.38), (0.09, 1.6)], GLUT, 6, (0.8, 1.74, 0))]
neu(glut, "GastLicht", g=1.2)
# Tür, Angel links (Ursprung unten an der Angel)
o = [box((0.21, 0.07, 1.58), (-0.42 + 0.105 + 0.21 * k, 1.46, BODEN + 0.8), (ROTT, mat("ClothRotDunkel", (0.7, 0.24, 0.2)))[k % 2], 0.012) for k in range(4)]
o += [box((0.8, 0.05, 0.1), (0, 1.505, z), WD, 0.01) for z in (0.55, 1.5)] + [kugel((0.3, 1.54, 1.0), 0.045, GOLD)]
o += [prism([(0.16 * cos(a), 0.16 * sin(a)) for a in [0.9 + (2 * pi - 1.8) * i / 9 for i in range(10)]] + [(0.08 + 0.115 * cos(a), 0.115 * sin(a)) for a in [2 * pi - 1.15 - (2 * pi - 2.3) * i / 9 for i in range(10)]], 0.05, (0, 1.51, 1.24), GOLD, plane='XZ')]
neu(o, "GastTuer", (-0.42, 1.46, 0), 1.2)

# ---- Ausbau 1: Blumen unter den vorderen Fenstern und ein Kübel. Ausbau 2: Bänkchen mit Kissen und Wimpel an der Bommel
BL = [mat("BluetePink", (0.95, 0.45, 0.6)), mat("BlueteGelb", (1.0, 0.8, 0.25)), mat("BlueteWeiss", (0.97, 0.95, 0.9))]
o = []
for w in FEN[:2]:
    c, s = cos(w), sin(w)
    o.append(box((0.62, 0.2, 0.16), (*rund(w, 1.74), 0.86), WD, 0.02, rot=(0, 0, w + pi / 2)))
    for k in range(5):
        t = (k - 2) * 0.12; p = (1.74 * c - s * t, 1.74 * s + c * t)
        o += [knolle((*p, 0.96), 0.1, 0.1, 0.08, BLATT, 6, 3), knolle((*p, 1.05 + 0.03 * (k % 2)), 0.055, 0.055, 0.05, BL[k % 3], 6, 3)]
o += [dreh([(0.18, 0), (0.24, 0.12), (0.22, 0.3), (0.25, 0.34)], mat("SteinTon", (0.8, 0.42, 0.26)), 10, (-1.0, 1.85, 0)), knolle((-1.0, 1.85, 0.42), 0.27, 0.27, 0.2, BLATT, 9, 4)]
o += [knolle((-1.0 + 0.2 * cos(a), 1.85 + 0.2 * sin(a), 0.52 + 0.06 * (i % 2)), 0.065, 0.065, 0.055, BL[i % 3], 6, 3) for i, a in enumerate([k * 1.05 for k in range(6)])] + [knolle((-1.0, 1.85, 0.64), 0.07, 0.07, 0.06, BL[1], 6, 3)]
neu(o, "GastExtra1", g=1.2)
o = [rohr([(1.0, 2.05, 0.36), (1.95, 1.6, 0.36)], 0.13, WM, 8), rohr([(1.14, 1.98, 0), (1.14, 1.98, 0.3)], 0.09, WD, 6), rohr([(1.8, 1.67, 0), (1.8, 1.67, 0.3)], 0.09, WD, 6), box((0.4, 0.3, 0.13), (1.62, 1.75, 0.54), MB, 0.05, rot=(0, 0, -0.44))]
schnur = [(1.98 * cos(a), 1.98 * sin(a), 1.84 - 0.1 * abs(sin(2.5 * (a - 0.55)))) for a in [0.55 + 2.05 * i / 15 for i in range(16)]]
o.append(rohr(schnur, 0.012, WEISS, 4))
for i in range(1, 15, 2):
    x, y, z = schnur[i]; a = 0.55 + 2.05 * i / 15
    w_ = prism([(-0.09, 0), (0.09, 0), (0, -0.2)], 0.015, (0, 0, 0), (ROTT, GELB, MB)[i // 2 % 3], plane='XZ'); w_.rotation_euler = (0, 0, a - pi / 2); w_.location = (x, y, z); o.append(w_)
neu(o, "GastExtra2", g=1.2)
neu([prism(z_form(0.17, 0.2, 0.09), 0.09, (0, 0, 0), mat("ClothMondblau", (0.72, 0.84, 1.0), emit=(0.18, 0.25, 0.4)), 0.012, plane='XZ')], "GastZ")
neu([knolle((0, 0, 0.12), 0.14, 0.13, 0.13, mat("ClothLeinen", (0.86, 0.75, 0.52)), 9, 5), dreh([(0.055, 0.2), (0.05, 0.24), (0.1, 0.3), (0.08, 0.31), (0, 0.27)], mat("ClothLeinen", (0.86, 0.75, 0.52)), 9), dreh([(0.062, 0.21), (0.062, 0.245)], ROTT, 9),
     box((0.12, 0.012, 0.09), (0.1, 0.14, 0.14), WEISS, rot=(0.15, 0.25, -0.3))], "GastGruss")
export(os.path.join(M, "gasthuette.glb"), list(teile.values()))
print("OK", {k: len(v.data.polygons) for k, v in teile.items()})
if sys.argv[-1].startswith("/"):
    h = [teile[n] for n in ("GastHuette", "GastMuetze", "GastTuer", "GastExtra1", "GastExtra2")]
    render_icon(sys.argv[-1] + "/a.png", h, 700, cam_dir=(0.55, 1.7, 0.5)); render_icon(sys.argv[-1] + "/b.png", h + [teile["GastLicht"]], 700, cam_dir=(-1.2, 1.2, 0.5))
    print({n: round(max((v.matrix_world @ Vector(c)).z for k, v in teile.items() if k.startswith(n) for c in v.bound_box), 2) for n in ("GastKlara", "GastKuno", "GastGitti", "GastFred", "GastOma")})
    for n in ("GastKlara", "GastKuno", "GastGitti", "GastFred", "GastOma", "GastZ", "GastGruss"): render_icon(sys.argv[-1] + "/%s.png" % n, [v for k, v in teile.items() if k.startswith(n)], 260, cam_dir=(0.5, 1.7, 0.4))
