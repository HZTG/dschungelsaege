# Update 216 Tiere und Freunde -> models/tiere216.glb (tier216.gd und seine Orte)
# Otter, Tukan, Gürteltier, Schnecken mit Rennbahn, Otter-Rutsche, Tukan-Post, Affen-Weitwurf, Wackelturm, Säge für zwei, Kapi-Karren, Schnurrbart, Blödelhut
# Blender: z oben, vorne = +Y (Godot -Z). Bewegliche Teile haben ihren Ursprung am Gelenk. Vorschau: python art/tiere216.py Ordner
import sys, os
from math import pi, sin, cos, radians
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
reset()
M = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "models")
VOR = sys.argv[1] if len(sys.argv) > 1 else ""
out = []
def N(s, name, o=(0, 0, 0)): out.append(join(s, name, o))
SCHW = mat("AugeSchwarz", (0.05, 0.05, 0.07)); WEISS = mat("AugeWeiss", (0.97, 0.97, 0.94))
WD = mat("WoodDark", (0.36, 0.2, 0.11)); WM = mat("WoodMid", (0.6, 0.39, 0.21)); WL = mat("WoodLight", (0.8, 0.59, 0.35))
RINDE = mat("Rinde", (0.43, 0.27, 0.15)); STIRN = mat("Stirnholz", (0.88, 0.69, 0.42)); RING = mat("StirnholzRing", (0.7, 0.48, 0.26))
STEIN = mat("Stone", (0.55, 0.55, 0.52)); STEIN2 = mat("StoneHell", (0.68, 0.67, 0.62)); MOOS = mat("Moos", (0.4, 0.6, 0.24)); BLATT = mat("Blatt", (0.32, 0.62, 0.22))
ROT = mat("StoffRot", (0.86, 0.25, 0.2)); BLAU = mat("StoffBlau", (0.22, 0.5, 0.85)); GELB = mat("StoffGelb", (0.97, 0.78, 0.2)); GRUEN = mat("StoffGruen", (0.35, 0.72, 0.3)); LILA = mat("StoffLila", (0.6, 0.35, 0.8))
GOLD = mat("Gold", (0.95, 0.75, 0.25), 0.5, 0.35); EISEN = mat("Metal", (0.5, 0.52, 0.56), 0.6, 0.4); SAEGE = mat("SaegeStahl", (0.76, 0.79, 0.82), 0.6, 0.3)
SEIL = mat("Strick", (0.8, 0.66, 0.42)); PAP = mat("Papier", (0.96, 0.92, 0.8)); TAFEL = mat("TafelDunkel", (0.2, 0.15, 0.12))
def auge(x, y, z, r, d=0.0):
    """großes rundes Auge nach vorn, mit Glanzpunkt"""
    return [ico(r, (x, y, z), WEISS, 2, (0.95, 0.6, 1.05)), ico(r * 0.66, (x - d, y + r * 0.36, z), SCHW, 2, (0.95, 0.55, 1.05)), ico(r * 0.2, (x - d + r * 0.2, y + r * 0.7, z + r * 0.28), WEISS, 1)]
def pfosten(x, y, h, r=0.08): return [cyl(r, h, (x, y, h / 2), WD, 7), cyl(r * 1.25, 0.06, (x, y, h + 0.03), WL, 7)]

# ================================================================ Otter (steht aufrecht, 0.85 m)
OB = mat("OtterFell", (0.5, 0.31, 0.19)); OH = mat("OtterFellHell", (0.9, 0.76, 0.56)); OD = mat("OtterFellDunkel", (0.36, 0.21, 0.13)); NASE = mat("OtterNase", (0.13, 0.09, 0.09)); ROSA = mat("OtterBacke", (0.95, 0.6, 0.52))
s = [ico(0.2, (0, 0, 0.24), OB, 2, (1.05, 0.95, 1.15)), ico(0.17, (0, 0, 0.44), OB, 2, (0.95, 0.9, 1.2)), ico(0.16, (0, 0.075, 0.27), OH, 2, (0.9, 0.85, 1.35))]
for q in (-1, 1): s += [ico(0.085, (q * 0.11, 0.1, 0.05), OD, 2, (0.9, 1.7, 0.6))] + [ico(0.026, (q * 0.11 + d, 0.23, 0.045), OD, 1) for d in (-0.04, 0, 0.04)]
N(s, "OtterK")
s = [ico(0.215, (0, 0.02, 0.72), OB, 2, (1.12, 1.0, 0.9)), ico(0.13, (0, 0.17, 0.66), OH, 2, (1.25, 0.85, 0.75)), ico(0.045, (0, 0.285, 0.7), NASE, 2, (1.25, 0.7, 0.85)), box((0.012, 0.02, 0.05), (0, 0.281, 0.655), NASE)]
for q in (-1, 1):
    s += auge(q * 0.095, 0.185, 0.78, 0.062, q * 0.012) + [ico(0.055, (q * 0.2, -0.01, 0.87), OB, 1, (0.7, 0.6, 1)), ico(0.035, (q * 0.2, 0.02, 0.87), ROSA, 1, (0.7, 0.5, 1)), ico(0.035, (q * 0.185, 0.17, 0.68), ROSA, 1, (0.9, 0.5, 0.7))]
    for k in (-0.18, 0.05, 0.28): s.append(box((0.15, 0.007, 0.007), (q * 0.2, 0.2, 0.655 + k * 0.1), WEISS, rot=(0, -q * k, q * 0.35)))
N(s, "OtterKopf", (0, 0, 0.56))
for n, q in (("OtterArmL", -1), ("OtterArmR", 1)):
    N([ico(0.055, (q * 0.17, 0.02, 0.44), OB, 2, (0.9, 0.95, 2.2)), ico(0.05, (q * 0.18, 0.05, 0.32), OD, 2, (1, 1.15, 0.9))], n, (q * 0.15, 0, 0.52))
N([ico(0.09, (0, -0.26, 0.09), OB, 2, (1.0, 2.6, 0.55)), ico(0.055, (0, -0.52, 0.09), OD, 2, (1.0, 2.0, 0.6))], "OtterSchwanz", (0, -0.13, 0.12))

# ================================================================ Tukan mit riesigem Schnabel (0.8 m)
TS = mat("FederSchwarz", (0.12, 0.13, 0.2)); TW = mat("FederWeiss", (0.97, 0.95, 0.85)); SO = mat("SchnabelOrange", (1.0, 0.56, 0.1)); SG = mat("SchnabelGelb", (1.0, 0.82, 0.2)); SR = mat("SchnabelRot", (0.9, 0.24, 0.15)); TBL = mat("AugeBlau", (0.25, 0.65, 0.95)); FUSS = mat("Fuss", (0.35, 0.5, 0.7))
s = [ico(0.2, (0, -0.02, 0.33), TS, 2, (0.95, 1.05, 1.25)), ico(0.15, (0, 0.1, 0.42), TW, 2, (0.95, 0.75, 1.0)), box((0.18, 0.34, 0.035), (0, -0.28, 0.17), TS, 0.01, rot=(0.5, 0, 0), taper=(1, 1)), box((0.13, 0.08, 0.04), (0, -0.16, 0.2), ROT)]
for q in (-1, 1): s += [cyl(0.018, 0.12, (q * 0.07, 0.02, 0.06), FUSS, 6), box((0.03, 0.13, 0.025), (q * 0.07, 0.07, 0.012), FUSS), box((0.03, 0.1, 0.025), (q * 0.1, 0.06, 0.013), FUSS, rot=(0, 0, -q * 0.5))]
N(s, "TukanK")
s = [ico(0.165, (0, 0.02, 0.62), TS, 2), ico(0.1, (0, 0.11, 0.55), TW, 2, (1.1, 0.7, 0.8))]
# der Schnabel: größer als der ganze Kopf, oben orange, unten gelb, rote Spitze
def seg(y, z, w, h, l, m, rx): return box((w, l, h), (0, y, z), m, 0.025, rot=(rx, 0, 0))
s += [seg(0.24, 0.685, 0.17, 0.15, 0.2, SO, 0.0), seg(0.42, 0.68, 0.16, 0.145, 0.22, SO, -0.12), seg(0.59, 0.64, 0.135, 0.12, 0.2, SO, -0.3), seg(0.72, 0.575, 0.1, 0.095, 0.15, SR, -0.6), seg(0.785, 0.5, 0.06, 0.07, 0.09, SCHW, -1.0),
      box((0.05, 0.42, 0.03), (0, 0.36, 0.762), SG, 0.008, rot=(-0.05, 0, 0))]
for q in (-1, 1): s += [cyl(0.075, 0.03, (q * 0.135, 0.09, 0.665), TBL, 10, (0, pi / 2, 0))] + [ico(0.046, (q * 0.155, 0.1, 0.665), WEISS, 2, (0.5, 1, 1)), ico(0.03, (q * 0.172, 0.11, 0.665), SCHW, 2, (0.5, 1, 1)), ico(0.01, (q * 0.186, 0.12, 0.678), WEISS, 1)]
for d in (-0.5, 0, 0.5): s.append(box((0.025, 0.05, 0.11), (d * 0.09, -0.06, 0.79), TS, rot=(0.5, d * 0.7, 0), taper=(0.4, 0.4)))
N(s, "TukanKopf", (0, 0, 0.55))
N([seg(0.23, 0.595, 0.145, 0.055, 0.2, SG, -0.02), seg(0.41, 0.585, 0.13, 0.05, 0.2, SG, -0.12), seg(0.57, 0.55, 0.1, 0.045, 0.18, SG, -0.3)], "TukanUnter", (0, 0.14, 0.6))
for n, q in (("TukanFluegelL", -1), ("TukanFluegelR", 1)):
    N([ico(0.13, (q * 0.2, -0.05, 0.35), TS, 2, (0.35, 1.0, 1.45)), box((0.035, 0.13, 0.12), (q * 0.215, -0.12, 0.17), BLAU, 0.01, rot=(0.3, 0, 0))], n, (q * 0.17, -0.02, 0.5))
N([cyl(0.125, 0.09, (0, -0.01, 0.8), BLAU, 10, r2=0.14), box((0.17, 0.11, 0.02), (0, 0.13, 0.765), SCHW, 0.005), box((0.06, 0.012, 0.045), (0, 0.128, 0.805), GOLD)], "TukanMuetze", (0, 0, 0.55))
N([box((0.13, 0.24, 0.19), (0.25, 0.02, 0.24), mat("Leder", (0.6, 0.36, 0.18)), 0.02), box((0.015, 0.25, 0.09), (0.32, 0.02, 0.29), mat("LederDunkel", (0.42, 0.24, 0.12))), box((0.02, 0.05, 0.04), (0.332, 0.02, 0.25), GOLD), box((0.09, 0.16, 0.05), (0.25, 0.02, 0.35), PAP)], "TukanTasche")
N([box((0.34, 0.03, 0.22), (0, 0, 0), PAP, 0.006), box((0.2, 0.012, 0.012), (-0.07, 0.018, 0.035), WM, rot=(0, 0.55, 0)), box((0.2, 0.012, 0.012), (0.07, 0.018, 0.035), WM, rot=(0, -0.55, 0)), cyl(0.035, 0.02, (0, 0.02, -0.01), ROT, 9, (pi / 2, 0, 0))], "TukanBrief")

# ================================================================ Gürteltier (0.75 m) und seine Kugel
GP = mat("PanzerSand", (0.79, 0.6, 0.42)); GD = mat("PanzerBraun", (0.6, 0.41, 0.28)); GH = mat("HautRosa", (0.95, 0.72, 0.62)); GK = mat("Huf", (0.93, 0.87, 0.75))
s = [ico(0.17, (0, 0, 0.17), GH, 2, (1.0, 1.6, 0.8))]
for i, (y, r) in enumerate(((-0.24, 0.185), (-0.14, 0.225), (-0.04, 0.242), (0.06, 0.235), (0.16, 0.205))):
    s.append(cyl(r, 0.105, (0, y, 0.19), GP if i % 2 == 0 else GD, 12, (pi / 2, 0, 0), r2=r * 0.96))
s += [ico(0.16, (0, -0.28, 0.2), GP, 2, (1, 0.75, 1)), ico(0.15, (0, 0.2, 0.21), GP, 2, (1.1, 0.5, 1))]
N(s, "GuertelK")
s = [ico(0.13, (0, 0.33, 0.22), GH, 2, (1, 1.1, 0.95)), ico(0.115, (0, 0.31, 0.27), GP, 2, (1.0, 1.05, 0.75)), cyl(0.07, 0.16, (0, 0.47, 0.18), GH, 9, (-pi / 2 - 0.15, 0, 0), r2=0.04), ico(0.036, (0, 0.555, 0.175), NASE, 2)]
for q in (-1, 1): s += auge(q * 0.075, 0.42, 0.26, 0.043, q * 0.008) + [ico(0.06, (q * 0.09, 0.25, 0.39), GH, 2, (0.6, 0.35, 1.5)), ico(0.028, (q * 0.1, 0.42, 0.185), ROSA, 1, (1, 0.6, 0.8))]
N(s, "GuertelKopf", (0, 0.22, 0.22))
N([cyl(0.045, 0.13, (0, 0, -0.06), GH, 7), ico(0.05, (0, 0.02, -0.115), GK, 1, (1, 1.3, 0.5))], "GuertelBein")
N([cyl(0.05, 0.3, (0, -0.46, 0.13), GD, 7, (pi / 2 + 0.25, 0, 0), r2=0.012)], "GuertelSchwanz", (0, -0.34, 0.17))
s = [ico(0.235, (0, 0, 0), GP, 3)]
for i in range(7):
    w = i * pi / 7; s.append(cyl(0.243, 0.035, (0, 0, 0), GD, 16, (0, pi / 2, 0)) if i == 0 else box((0.05, 0.02, 0.05), (0.12 * cos(w * 2), 0.21 * cos(w), 0.21 * sin(w)), GD, 0.005, rot=(w, 0, 0)))
for x, r in ((-0.1, 0.222), (0.1, 0.222), (-0.17, 0.172), (0.17, 0.172)): s.append(cyl(r, 0.03, (x, 0, 0), GD, 14, (0, pi / 2, 0)))
s += [ico(0.05, (0, 0.225, 0.03), GH, 1), ico(0.02, (0.03, 0.268, 0.03), NASE, 1)]
N(s, "GuertelKugel")

# ================================================================ Rennschnecken und ihre Bahn
SK = mat("SchneckeHaut", (0.95, 0.8, 0.55)); SK2 = mat("SchneckeHautDunkel", (0.85, 0.62, 0.38))
N([ico(0.13, (0, 0.02, 0.07), SK, 2, (0.95, 2.6, 0.55)), box((0.25, 0.68, 0.03), (0, 0, 0.018), SK2, 0.012), ico(0.13, (0, 0.27, 0.16), SK, 2, (0.95, 0.9, 1.15)), box((0.07, 0.012, 0.016), (0, 0.385, 0.13), SCHW, 0.004), ico(0.03, (-0.075, 0.36, 0.15), ROSA, 1), ico(0.03, (0.075, 0.36, 0.15), ROSA, 1)], "SchneckeK")
s = []
for q in (-1, 1): s += [cyl(0.02, 0.2, (q * 0.065, 0.29, 0.35), SK, 6, (-0.15, q * 0.2, 0))] + auge(q * 0.088, 0.31, 0.47, 0.06, q * 0.012)
N(s, "SchneckeAugen", (0, 0.27, 0.26))
for i, (a, b) in enumerate(((ROT, GELB), (BLAU, WEISS), (GRUEN, GELB), (LILA, mat("StoffRosa", (0.98, 0.65, 0.8))))):
    s = [cyl(0.2, 0.17, (0, -0.05, 0.27), a, 14, (0, pi / 2, 0), bevel=0.03)]
    for q in (-1, 1):  # Schneckenlinie aus kleinen Klötzen
        for k in range(13):
            w = k * 0.72; r = 0.155 - k * 0.0112; s.append(box((0.025, 0.062, 0.036), (q * 0.09, -0.05 + r * cos(w), 0.27 + r * sin(w)), b, 0.004, rot=(w + pi / 2, 0, 0)))
    N(s, "SchneckenHaus%d" % i)
L = 6.4  # Laufstrecke von x = -3.2 bis 3.2 (Godot: Start links, Ziel rechts)
s = [box((7.4, 2.7, 0.16), (0, 0, 0.08), WM, 0.02)]
for i in range(4): s.append(box((7.3, 0.56, 0.03), (0, -0.93 + i * 0.62, 0.172), (mat("SandHell", (0.9, 0.8, 0.56)), mat("SandDunkel", (0.83, 0.71, 0.47)))[i % 2]))
for i in range(5): s.append(box((7.4, 0.055, 0.1), (0, -1.24 + i * 0.62, 0.21), WL, 0.01))
for x in (-2.75, 2.75):
    for i in range(8):
        for j in range(2): s.append(box((0.12, 0.3, 0.012), (x + j * 0.12, -1.08 + i * 0.31, 0.19), WEISS if (i + j) % 2 else SCHW))
for i in range(5): s += [box((0.03, 2.4, 0.006), (-1.9 + i * 0.95, 0, 0.189), WL)]
N(s, "SchneckenBahn")
s = pfosten(0, -1.45, 1.75, 0.07) + pfosten(0, 1.45, 1.75, 0.07) + [box((0.1, 3.1, 0.42), (0, 0, 1.55), WM, 0.02), box((0.12, 2.9, 0.3), (0, 0, 1.55), TAFEL)]
for i in range(9): s.append(box((0.03, 0.2, 0.2), (0, -1.2 + i * 0.3, 1.24), (ROT, GELB, BLAU, GRUEN)[i % 4], rot=(pi / 4, 0, 0)))
N(s, "SchneckenTor")
s = []
for k in range(3): s += [box((3.6, 0.42, 0.09), (0, -k * 0.42, 0.3 + k * 0.26), WL, 0.015), box((3.5, 0.06, 0.26 + k * 0.26), (0, -k * 0.42 + 0.16, 0.13 + k * 0.13), WD)]
N(s, "SchneckenTribuene")
N([box((0.09, 0.05, 0.05), (0, 0, 0), GRUEN, 0.01), box((0.16, 0.12, 0.02), (0, 0.1, 0), BLATT, 0.005, taper=(1, 1)), box((0.1, 0.1, 0.02), (0.02, 0.2, 0.01), MOOS, 0.005)], "SalatBlatt")

# ================================================================ Otter-Rutsche. Bahn wie otterbach.gd bahn(): u 0..1 in Godot (x, y, z)
def bahn(u):
    x = -5.2 + 7.6 * u; y = 3.9 - 3.45 * (u ** 1.15) + 0.32 * sin(u * 3 * pi) * (1 - u); z = 0.55 * sin(u * 2 * pi)
    return x, y, z
s = []
for i in range(20):  # Rinne aus Brettern
    a, b = bahn(i / 20), bahn((i + 1) / 20); m = [(p + q) / 2 for p, q in zip(a, b)]
    lx, ly, lz = b[0] - a[0], b[1] - a[1], b[2] - a[2]; l = (lx * lx + ly * ly + lz * lz) ** 0.5
    import math
    ry = -math.atan2(ly, (lx * lx + lz * lz) ** 0.5); rz = math.atan2(-lz, lx); rot = (0, ry, rz)
    q = Matrix.Rotation(rz, 4, 'Z') @ Matrix.Rotation(ry, 4, 'Y')
    for dy, dz, w, h, mt in ((0, -0.09, 1.0, 0.07, WL if i % 2 else WM), (0.54, 0.1, 0.09, 0.42, RINDE), (-0.54, 0.1, 0.09, 0.42, RINDE)):
        v = q @ Vector((0, dy, dz)); s.append(box((l * 1.04, w, h), (m[0] + v.x, -m[2] + v.y, m[1] + v.z), mt, 0.012, rot=rot))
    if i % 4 == 2:
        for d in (-0.45, 0.45): s.append(cyl(0.07, m[1] - 0.12, (m[0], -m[2] + d, (m[1] - 0.12) / 2), RINDE, 7))
        s.append(cyl(0.05, 1.15, (m[0], -m[2], m[1] - 0.19), RINDE, 6, (pi / 2, 0, 0)))
# Turm aus Stöcken mit Plattform, Leiter hinten (-x), Fahne
for x in (-6.55, -5.25):
    for y in (-0.72, 0.72): s.append(cyl(0.1, 3.75, (x, y, 1.87), RINDE, 8))
s.append(box((1.6, 1.75, 0.12), (-5.95, 0, 3.72), WL, 0.02))
for y in (-0.72, 0.72):
    s += [cyl(0.05, 1.3, (-5.9, y, 4.35), WD, 6, (0, pi / 2, 0)), cyl(0.06, 0.8, (-6.55, y, 4.1), WD, 6), cyl(0.045, 3.6, (-5.9, y, 1.9), WD, 6, (0, 0.33, 0)), cyl(0.045, 3.6, (-5.9, y, 1.9), WD, 6, (0, -0.33, 0))]
for y in (-0.3, 0.3): s.append(cyl(0.055, 4.2, (-6.98, y, 1.98), WD, 6, (0, 0.21, 0)))
for k in range(9): s.append(cyl(0.035, 0.7, (-7.37 + k * 0.088, 0, 0.35 + k * 0.41), WL, 6, (pi / 2, 0, 0)))
s += [cyl(0.04, 2.0, (-6.55, -0.72, 5.1), WD, 6), box((0.02, 0.7, 0.42), (-6.55, -0.35, 5.8), BLAU)]
for x, y in ((-6.6, 0.75), (-5.3, -0.75), (-6.0, 0.8)): s += [ico(0.3, (x, y, 0.1), MOOS, 1, (1, 1, 0.5))]
N(s, "OtterRutsche")
# Bachbett: Teich und Lauf, Steine am Rand (Wasser macht das Spiel), Tore aus Fels an beiden Enden (Godot z = -7.6 und 7.6)
s = []
import random; random.seed(216)
def ufer(z):  # halbe Breite bei Godot-z
    return 1.35 + 1.75 * max(0.0, 1 - (z / 3.6) ** 2)
i = 0
z = -7.4
while z < 7.5:
    for q in (-1, 1):
        if q < 0 and abs(z) < 0.95: continue  # hier kommt die Rutsche an
        b = ufer(z) + 0.14; r = random.uniform(0.24, 0.36)
        s.append(ico(r, (3.6 + q * b, -z, r * 0.25), random.choice((STEIN, STEIN2, STEIN)), 1, (random.uniform(0.9, 1.2), random.uniform(0.9, 1.3), 0.7)))
        if random.random() < 0.22: s.append(ico(r * 0.7, (3.6 + q * (b + 0.1), -z + 0.2, r * 0.6), MOOS, 1, (1, 1, 0.5)))
    z += 0.52
for e in (-1, 1):
    for q in (-1, 1): s += [box((0.75, 0.9, 1.25), (3.6 + q * 1.6, e * 7.7, 0.6), STEIN, 0.12, taper=(0.8, 0.85)), ico(0.4, (3.6 + q * 1.9, e * 7.4, 0.2), STEIN2, 1)]
    s += [box((3.9, 1.0, 0.6), (3.6, e * 7.7, 1.4), STEIN2, 0.14, taper=(0.85, 0.8)), box((2.5, 0.06, 1.15), (3.6, e * 7.95, 0.55), SCHW), box((3.0, 0.9, 0.16), (3.6, e * 7.7, 1.74), MOOS, 0.05)]
    for k in range(5): s.append(box((0.14, 0.05, 0.5), (2.6 + k * 0.5, e * 7.17, 1.35 - 0.1 * (k % 2)), BLATT, rot=(e * -0.2, 0, 0), taper=(1, 1)))
N(s, "OtterBach")
s = [cyl(0.24, 1.7, (0, 0, 0), RINDE, 10, (0, pi / 2, 0))]
for q in (-1, 1): s += [cyl(0.215, 0.02, (q * 0.855, 0, 0), STIRN, 10, (0, pi / 2, 0)), cyl(0.12, 0.024, (q * 0.856, 0, 0), RING, 9, (0, pi / 2, 0)), cyl(0.08, 0.028, (q * 0.857, 0, 0), STIRN, 8, (0, pi / 2, 0))]
s += [cyl(0.05, 0.22, (0.4, 0.0, 0.28), RINDE, 6), box((0.12, 0.1, 0.02), (0.46, 0, 0.38), BLATT)]
N(s, "OtterStamm")

# ================================================================ Tukan-Post: Stange mit Dach, Korb mit Briefen
s = [cyl(0.16, 0.12, (0, 0, 0.06), STEIN, 8), cyl(0.085, 2.5, (0, 0, 1.25), RINDE, 8), cyl(0.045, 1.0, (0, 0.22, 1.35), WD, 7, (0, pi / 2, 0)), cyl(0.04, 0.3, (0, 0.1, 1.35), WD, 6, (pi / 2, 0, 0))]
for q in (-1, 1): s.append(box((0.62, 1.0, 0.06), (q * 0.26, 0.1, 2.56), mat("DachRot", (0.8, 0.3, 0.2)), 0.015, rot=(0, q * 0.55, 0)))
s += [box((0.72, 0.5, 0.42), (0, -0.34, 0.5), WM, 0.02), box((0.62, 0.4, 0.04), (0, -0.34, 0.72), SCHW), box((1.05, 0.05, 0.24), (0, 0.11, 0.92), TAFEL, 0.015)]
for k in range(5): s.append(box((0.26, 0.02, 0.2), (-0.2 + k * 0.1, -0.42 + 0.05 * (k % 3), 0.76), PAP, rot=(0.2 * (k % 3 - 1), 0.25 * (k % 2), 0)))
N(s, "TukanPost")

# ================================================================ Affen-Weitwurf: Tafel und Abwurf-Scheibe
s = pfosten(-1.55, 0, 2.75, 0.1) + pfosten(1.55, 0, 2.75, 0.1) + [box((3.1, 0.09, 1.75), (0, 0, 1.6), WM, 0.02), box((2.86, 0.1, 1.5), (0, 0.01, 1.6), TAFEL)]
for q in (-1, 1): s.append(box((3.7, 0.5, 0.07), (0, q * 0.2, 2.86), mat("DachGruen", (0.35, 0.6, 0.3)), 0.02, rot=(-q * 0.5, 0, 0)))
s += [ico(0.24, (0, 0.05, 3.2), GOLD, 2), box((0.75, 0.04, 0.28), (0.5, 0.0, 3.25), GOLD, 0.02, rot=(0, -0.35, 0), taper=(1, 1)), box((0.75, 0.04, 0.28), (-0.5, 0.0, 3.25), GOLD, 0.02, rot=(0, 0.35, 0), taper=(1, 1))]
N(s, "WurfTafel")
s = [cyl(1.15, 0.12, (0, 0, 0.06), STIRN, 16), cyl(1.2, 0.09, (0, 0, 0.045), RINDE, 16), cyl(0.85, 0.006, (0, 0, 0.123), RING, 16), cyl(0.8, 0.008, (0, 0, 0.124), STIRN, 16)]
for q in (-1, 1): s += [box((0.2, 0.42, 0.012), (q * 0.22, 0, 0.13), ROT, 0.004), box((0.22, 0.05, 0.012), (q * 0.12, 0.98, 0.128), ROT, rot=(0, 0, -q * 0.8))]
N(s, "WurfScheibe")
N([cyl(0.03, 1.0, (0, 0, 0.5), WL, 6), box((0.5, 0.02, 0.3), (0.26, 0, 0.83), ROT), ico(0.045, (0, 0, 1.02), GOLD, 1)], "WurfFahne")
N([ico(0.19, (0, 0, 0.02), ROT, 2, (1.05, 1.1, 0.75)), box((0.07, 0.34, 0.02), (0, 0, 0.165), WEISS, 0.004), box((0.3, 0.05, 0.07), (0, 0.19, 0.03), SCHW, 0.01)], "WurfHelm")

# ================================================================ Wackelturm: runder Tisch aus einem Riesenstumpf, Turm-Stämme
s = [cyl(1.25, 0.5, (0, 0, 0.25), RINDE, 14), cyl(1.17, 0.03, (0, 0, 0.515), STIRN, 14), cyl(0.8, 0.034, (0, 0, 0.516), RING, 14), cyl(0.74, 0.038, (0, 0, 0.517), STIRN, 14)]
for k in range(6): w = k * pi / 3 + 0.3; s.append(ico(0.32, (1.15 * cos(w), 1.15 * sin(w), 0.08), RINDE, 1, (1.3, 0.8, 0.6)))
N(s, "WackelStumpf")
for i, m in enumerate((RINDE, mat("RindeHell", (0.68, 0.5, 0.33)), mat("RindeRot", (0.55, 0.28, 0.2)), mat("RindeGrau", (0.62, 0.6, 0.55)))):
    s = [cyl(0.15, 1.5, (0, 0, 0), m, 9, (0, pi / 2, 0))]
    for q in (-1, 1): s += [cyl(0.134, 0.02, (q * 0.755, 0, 0), STIRN, 9, (0, pi / 2, 0)), cyl(0.07, 0.024, (q * 0.756, 0, 0), RING, 8, (0, pi / 2, 0))]
    N(s, "WackelStamm%d" % i)
# Blödelhut: drei Zipfel mit Glöckchen, sitzt auf einem Kopf
s = [cyl(0.22, 0.1, (0, 0, 0.05), GELB, 12), cyl(0.2, 0.14, (0, 0, 0.14), LILA, 12, r2=0.15)]
for k, m in enumerate((ROT, GRUEN, BLAU)):
    w = k * 2 * pi / 3 + pi / 2; d = Vector((cos(w), sin(w), 0))
    p = [Vector((0, 0, 0.16)) + d * 0.05, Vector((0, 0, 0.36)) + d * 0.14, Vector((0, 0, 0.38)) + d * 0.3, Vector((0, 0, 0.24)) + d * 0.4]
    for j, r in enumerate((0.1, 0.075, 0.045)):
        v = p[j + 1] - p[j]; e = v.to_track_quat('Z', 'Y').to_euler(); s.append(cyl(r, v.length * 1.15, (p[j] + p[j + 1]) / 2, m, 7, tuple(e), r2=r * 0.7))
    s.append(ico(0.045, p[3] - Vector((0, 0, 0.03)), GOLD, 1))
N(s, "BloedelHut")

# ================================================================ Säge für zwei (2.6 m, Zähne unten), Kapi-Karren, Schnurrbart
s = [box((2.3, 0.022, 0.2), (0, 0, 0), SAEGE), box((1.9, 0.024, 0.06), (0, 0, 0.11), SAEGE, taper=(0.8, 1))]
for k in range(22): s.append(box((0.075, 0.018, 0.075), (-1.05 + k * 0.1, 0, -0.105), SAEGE, rot=(0, pi / 4, 0)))
for q in (-1, 1): s += [cyl(0.032, 0.46, (q * 1.2, 0, 0.14), WL, 8), cyl(0.042, 0.06, (q * 1.2, 0, 0.38), ROT, 8), box((0.14, 0.035, 0.16), (q * 1.12, 0, 0), EISEN, 0.01)]
N(s, "ZweiSaege")
s = [box((1.15, 1.5, 0.08), (0, 0, 0.52), WM, 0.02)]
for q in (-1, 1): s += [box((0.07, 1.5, 0.34), (q * 0.56, 0, 0.72), WL, 0.015), cyl(0.04, 1.75, (q * 0.42, 1.5, 0.6), WD, 7, (pi / 2 - 0.05, 0, 0))]
s += [box((1.1, 0.07, 0.34), (0, -0.74, 0.72), WL, 0.015), box((1.1, 0.07, 0.34), (0, 0.74, 0.72), WL, 0.015), cyl(0.045, 1.35, (0, -0.1, 0.4), EISEN, 7, (0, pi / 2, 0)), box((0.95, 0.12, 0.05), (0, 2.25, 0.68), mat("Leder", (0.6, 0.36, 0.18)), 0.015)]
for q in (-1, 1): s.append(box((0.24, 0.24, 0.05), (q * 0.45, -0.79, 0.78), (GELB, ROT)[(q + 1) // 2], 0.02))
N(s, "KapiKarren")
s = [cyl(0.4, 0.09, (0, 0, 0), WD, 12, (0, pi / 2, 0)), cyl(0.33, 0.1, (0, 0, 0), WL, 12, (0, pi / 2, 0)), cyl(0.09, 0.14, (0, 0, 0), EISEN, 8, (0, pi / 2, 0))]
for k in range(3): s.append(box((0.11, 0.06, 0.68), (0, 0, 0), WD, rot=(k * pi / 3, 0, 0)))
N(s, "KapiRad")
s = [ico(0.03, (0, 0.0, 0.0), SCHW, 1)]
for q in (-1, 1):
    for x, z, r in ((0.035, -0.004, 0.03), (0.075, -0.014, 0.027), (0.115, -0.012, 0.022), (0.148, 0.008, 0.018), (0.165, 0.036, 0.014), (0.155, 0.062, 0.011), (0.132, 0.066, 0.009)): s.append(ico(r, (q * x, -2.0 * x * x, z), SCHW, 1, (1.15, 0.6, 1)))
N(s, "SchnurrBart")
# ================================================================ Foto-Rätsel: kleine Tafel mit großer Lupe
s = pfosten(-0.9, 0, 2.3, 0.07) + pfosten(0.9, 0, 2.3, 0.07) + [box((1.84, 0.07, 1.72), (0, 0, 1.44), WM, 0.02), box((1.7, 0.09, 1.0), (0, 0.005, 1.42), WL, 0.01), box((1.1, 0.09, 0.24), (0, 0.005, 2.16), PAP, 0.02), box((1.5, 0.09, 0.2), (0, 0.005, 0.76), PAP, 0.02)]
for q in (-1, 1): s.append(box((2.1, 0.32, 0.05), (0, q * 0.13, 2.42), LILA, 0.015, rot=(-q * 0.5, 0, 0)))
s += [*[ico(0.042, (0.66 + 0.17 * cos(k * pi / 8), 0.07, 2.62 + 0.17 * sin(k * pi / 8)), GOLD, 1) for k in range(16)], cyl(0.15, 0.02, (0.66, 0.07, 2.62), mat("LupenGlas", (0.7, 0.9, 0.98)), 14, (pi / 2, 0, 0)), cyl(0.035, 0.3, (0.44, 0.07, 2.4), ROT, 7, (0, pi / 4, 0))]
N(s, "RaetselTafel")
export(os.path.join(M, "tiere216.glb"), out)
print("TEILE", len(out), sum(len(o.data.polygons) for o in out))
if VOR:
    os.makedirs(VOR, exist_ok=True)
    G = {"otter": ["OtterK", "OtterKopf", "OtterArmL", "OtterArmR", "OtterSchwanz"], "tukan": ["TukanK", "TukanKopf", "TukanUnter", "TukanFluegelL", "TukanFluegelR", "TukanMuetze", "TukanTasche"], "guertel": ["GuertelK", "GuertelKopf", "GuertelSchwanz"], "kugel": ["GuertelKugel"],
         "schnecke": ["SchneckeK", "SchneckeAugen", "SchneckenHaus0"], "bahn": ["SchneckenBahn"], "tor": ["SchneckenTor"], "tribuene": ["SchneckenTribuene"], "rutsche": ["OtterRutsche", "OtterBach"], "stamm": ["OtterStamm"], "post": ["TukanPost"], "tafel": ["WurfTafel"], "scheibe": ["WurfScheibe"], "helm": ["WurfHelm"], "stumpf": ["WackelStumpf"], "hut": ["BloedelHut"], "saege": ["ZweiSaege"], "karren": ["KapiKarren"], "bart": ["SchnurrBart"], "salat": ["SalatBlatt"], "raetsel": ["RaetselTafel"]}
    for k, v in G.items():
        render_icon(os.path.join(VOR, k + ".png"), [o for o in out if o.name in v], 300, (0.9, 1.6, 0.7))
