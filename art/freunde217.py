# Runde 217 Mit Freunden -> models/freunde217.glb (tagwahl.gd, schlafplatz.gd, macher.gd, wochenende.gd, faulpelz.gd)
# Blender: z oben, vorne = +Y (Godot -Z). Bewegliche Teile haben ihren Ursprung am Gelenk. Vorschau: python art/freunde217.py Ordner
import sys, os
from math import pi, sin, cos
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
reset()
_box = box
def box(size, loc, m=None, bevel=0.0, seg=1, **k): return _box(size, loc, m, bevel if min(size) > 0.085 and max(size) > 0.9 else 0.0, 1, **k)   # Fasen nur, wo man sie sieht
M = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "models")
VOR = sys.argv[1] if len(sys.argv) > 1 else ""
out = []
def N(s, name, o=(0, 0, 0)): out.append(join(s, name, o))
WD = mat("WoodDark", (0.36, 0.2, 0.11)); WM = mat("WoodMid", (0.6, 0.39, 0.21)); WL = mat("WoodLight", (0.8, 0.59, 0.35))
RINDE = mat("Rinde", (0.43, 0.27, 0.15)); STIRN = mat("Stirnholz", (0.88, 0.69, 0.42)); INNEN = mat("HoehleDunkel", (0.1, 0.06, 0.04))
BLATT = mat("Blatt", (0.32, 0.62, 0.22)); MOOS = mat("Moos", (0.4, 0.6, 0.24)); PAP = mat("Papier", (0.96, 0.92, 0.8)); SEIL = mat("Strick", (0.8, 0.66, 0.42))
ROT = mat("StoffRot", (0.86, 0.25, 0.2)); BLAU = mat("StoffBlau", (0.22, 0.5, 0.85)); GELB = mat("StoffGelb", (0.97, 0.78, 0.2)); CREME = mat("StoffCreme", (0.95, 0.9, 0.76))
EISEN = mat("Metal", (0.5, 0.52, 0.56), 0.6, 0.4); GOLD = mat("Gold", (0.95, 0.75, 0.25), 0.5, 0.35); SCHW = mat("AugeSchwarz", (0.05, 0.05, 0.07))
def pfosten(x, y, h, r=0.08): return [cyl(r, h, (x, y, h / 2), WD, 7), cyl(r * 1.25, 0.06, (x, y, h + 0.03), WL, 7)]

# ================================ Abreißkalender: Brett mit Dach, oben sitzt der Affe
s = pfosten(-0.95, 0, 2.05, 0.09) + pfosten(0.95, 0, 2.05, 0.09)
s += [box((1.9, 0.09, 1.5), (0, 0, 1.25), WM, 0.02), box((1.72, 0.05, 1.3), (0, 0.055, 1.25), WL, 0.01), box((2.3, 0.62, 0.09), (0, 0, 2.1), WD, 0.02)]
s += [box((1.16, 0.09, 0.98), (0, 0.09, 1.2), PAP, 0.012), box((1.2, 0.12, 0.1), (0, 0.1, 1.72), ROT, 0.02)]
for k in range(4): s.append(cyl(0.035, 0.14, (-0.42 + k * 0.28, 0.12, 1.79), EISEN, 8, (pi / 2, 0, 0)))
for q in (-1, 1): s += [box((0.1, 0.5, 0.1), (q * 0.95, 0.0, 0.06), WD, 0.01), box((0.07, 0.07, 0.6), (q * 0.7, 0, 1.88), WL, rot=(0, q * 0.8, 0))]
s += [box((0.5, 0.36, 0.1), (0.62, 0.42, 0.05), PAP, 0.01, rot=(0, 0, 0.4)), ico(0.11, (-0.6, 0.45, 0.1), PAP, 1), ico(0.09, (-0.36, 0.62, 0.08), PAP, 1), ico(0.08, (0.2, 0.55, 0.07), PAP, 1)]
N(s, "KalBrett")
N([box((1.1, 0.02, 0.92), (0, 0, -0.46), PAP, 0.004)], "KalBlatt")
N([ico(0.16, (0, 0, 0), PAP, 1, (1, 0.85, 0.95))], "KalKnuell")

# ================================ Schlafplatz: dicker Baum, vier Pfosten, vier Hängematten
s = [cyl(0.62, 3.6, (0, 0, 1.8), RINDE, 9, r2=0.4)]
for k in range(5): s.append(cyl(0.2, 1.0, (0.62 * cos(k * 1.257 + 0.3), 0.62 * sin(k * 1.257 + 0.3), 0.2), RINDE, 6, (0.9 * sin(k * 1.257 + 0.3), -0.9 * cos(k * 1.257 + 0.3), 0), r2=0.08))
for x, y, z, r in ((0, 0, 4.2, 1.35), (1.0, 0.4, 3.9, 0.95), (-1.0, 0.3, 3.95, 1.0), (0.2, -1.0, 3.9, 0.95), (-0.2, 0.9, 4.0, 0.85)): s.append(ico(r, (x, y, z), BLATT, 1, (1, 1, 0.72)))
s.append(cyl(0.58, 0.09, (0, 0, 1.45), SEIL, 10))
for k in range(4):
    w = pi / 4 + k * pi / 2; x, y = 2.55 * cos(w), 2.55 * sin(w)
    s += [cyl(0.1, 1.9, (x, y, 0.95), WD, 7), cyl(0.13, 0.07, (x, y, 1.93), WL, 7), cyl(0.12, 0.09, (x, y, 1.45), SEIL, 8), ico(0.13, (x, y, 2.04), (ROT, BLAU, GELB, BLATT)[k], 1)]
N(s, "SchlafBaum")
def matte(m1, m2, name):
    s = []
    for i in range(8):   # von Kopf bis Fuß, in der Mitte durchgehängt
        y = -0.84 + i * 0.24; z = -0.42 * cos(y / 0.96 * pi / 2) ** 0.7
        for q in (-1, 0, 1): s.append(box((0.28, 0.25, 0.05), (q * 0.26, y, z + 0.1 * abs(q)), m1 if i % 2 == 0 else m2, 0.01, rot=(0, -0.42 * q, 0)))
    for e in (-1, 1): s += [box((0.72, 0.06, 0.06), (0, e * 0.97, 0.04), WL, 0.01)] + [cyl(0.014, 0.3, (q * 0.15, e * 1.1, 0.045), SEIL, 5, (pi / 2, 0, e * q * -0.9)) for q in (-1, 1)]
    s.append(box((0.42, 0.24, 0.13), (0, 0.72, -0.14), CREME, 0.05, 2, rot=(0.55, 0, 0)))
    N(s, name)
matte(ROT, CREME, "MatteRot")
N([cyl(0.2, 0.09, (0, 0, 0), CREME, 10), cyl(0.19, 0.34, (0, -0.05, 0.19), BLAU, 9, (-0.35, 0, 0), r2=0.05), cyl(0.05, 0.22, (0, -0.19, 0.4), BLAU, 7, (-1.5, 0, 0), r2=0.03), ico(0.07, (0, -0.32, 0.38), CREME, 1)], "Nachtmuetze")
N([box((0.62, 0.04, 0.44), (0, 0, 0), WL, 0.02), cyl(0.03, 0.7, (0, -0.02, -0.5), WD, 6)], "EulenSchild")

# ================================ der Baum mit "A. WAR HIER": hohler Stamm mit Klappe, innen ein winziges Büro
s = [cyl(0.95, 3.2, (0, 0, 1.6), RINDE, 10, r2=0.7), cyl(0.7, 0.05, (0, 0, 3.21), STIRN, 10)]
for k in range(6): s.append(cyl(0.24, 1.2, (0.9 * cos(k * 1.05 + 0.1), 0.9 * sin(k * 1.05 + 0.1), 0.22), RINDE, 6, (0.95 * sin(k * 1.05 + 0.1), -0.95 * cos(k * 1.05 + 0.1), 0), r2=0.08))
s += [box((0.78, 0.5, 0.86), (0, 0.62, 0.98), INNEN), box((0.92, 0.12, 0.09), (0, 0.9, 0.52), WL, 0.02), box((0.92, 0.12, 0.09), (0, 0.86, 1.45), WL, 0.02)]
for q in (-1, 1): s.append(box((0.09, 0.12, 0.9), (q * 0.42, 0.88, 0.98), WL, 0.02))
s += [cyl(0.16, 0.8, (0.55, -0.25, 2.7), RINDE, 6, (0.5, 0.95, 0), r2=0.07), ico(0.42, (1.0, -0.5, 3.0), BLATT, 1, (1, 1, 0.7)), ico(0.2, (-0.62, 0.3, 2.1), MOOS, 1, (1, 0.6, 1.2)), ico(0.16, (0.5, 0.45, 0.35), MOOS, 1)]
s += [box((0.98, 0.05, 0.62), (0, 0.84, 1.98), STIRN, 0.03)]   # blanke Stelle, da ist es eingeritzt
N(s, "MacherBaum")
N([box((0.76, 0.07, 0.84), (0.38, 0, 0), RINDE, 0.02), box((0.6, 0.03, 0.05), (0.38, 0.05, 0.24), WD), box((0.6, 0.03, 0.05), (0.38, 0.05, -0.24), WD), ico(0.05, (0.66, 0.06, 0), GOLD, 1)], "MacherTuer")
s = [box((0.5, 0.26, 0.05), (0, 0, 0.3), WL, 0.01)] + [box((0.05, 0.05, 0.3), (q * 0.2, 0, 0.14), WD) for q in (-1, 1)]
s += [box((0.26, 0.18, 0.09), (0, 0.0, 0.37), SCHW, 0.02), cyl(0.028, 0.32, (0, 0.05, 0.44), EISEN, 7, (0, pi / 2, 0)), box((0.2, 0.01, 0.2), (0, 0.06, 0.54), PAP, rot=(0.15, 0, 0)), cyl(0.045, 0.09, (0.2, -0.02, 0.37), ROT, 8)]
N(s, "MacherPult")

# ================================ Wochenend-Wiese: Tafel, langer Tisch, Körbe, Schlamm, Schaum, Bürste, Hühnerhaus
s = pfosten(-1.35, 0, 2.7, 0.1) + pfosten(1.35, 0, 2.7, 0.1) + [box((2.6, 0.1, 1.5), (0, 0, 1.75), WM, 0.02), box((2.4, 0.06, 1.3), (0, 0.06, 1.75), CREME, 0.02)]
for k in range(9): s.append(box((0.2, 0.03, 0.26), (-1.12 + k * 0.28, 0.0, 2.88 - 0.1 * sin(k / 8 * pi)), (ROT, GELB, BLAU)[k % 3], rot=(0, 0.78, 0)))
N(s, "WoTafel")
s = [box((6.4, 1.1, 0.1), (0, 0, 0.82), WM, 0.02), box((6.44, 0.5, 0.02), (0, 0, 0.885), ROT)]
for x in (-2.8, 0, 2.8):
    for q in (-1, 1): s.append(box((0.14, 0.1, 0.8), (x, q * 0.35, 0.4), WD, rot=(q * 0.12, 0, 0)))
for i in range(6): s += [cyl(0.2, 0.03, (-2.65 + i * 1.06, 0.12, 0.91), CREME, 10), cyl(0.06, 0.12, (-2.35 + i * 1.06, 0.3, 0.95), BLAU, 7), cyl(0.24, 0.45, (-2.65 + i * 1.06, -0.95, 0.225), STIRN, 8)]
N(s, "WoTisch")
N([cyl(0.46, 0.5, (0, 0, 0.27), WL, 10, r2=0.6), cyl(0.62, 0.07, (0, 0, 0.53), WD, 10), cyl(0.52, 0.02, (0, 0, 0.57), INNEN, 10)] + pfosten(0, -0.68, 1.5, 0.05), "WoKorb")
SM = mat("Schlamm", (0.33, 0.22, 0.13)); SH = mat("SchlammHell", (0.46, 0.32, 0.19)); SC = mat("Schaum", (0.95, 0.98, 1.0), 0, 0.35)
N([ico(0.4, (0, 0, 0), SM, 1, (1, 0.35, 0.85)), ico(0.24, (0.3, 0.02, 0.18), SM, 1, (1, 0.4, 1)), ico(0.2, (-0.3, 0.02, -0.16), SH, 1, (1, 0.45, 1)), ico(0.1, (0.1, 0.1, -0.36), SH, 1), ico(0.13, (-0.18, 0.08, 0.2), SH, 1, (1, 0.5, 1))], "WoSchlamm")
N([ico(r, (x, y, z), SC, 1) for r, x, y, z in ((0.3, 0, 0, 0), (0.22, 0.3, 0.05, 0.1), (0.2, -0.28, 0.02, -0.08), (0.16, 0.08, 0.1, 0.3), (0.13, -0.2, 0.12, 0.22), (0.1, 0.24, 0.15, -0.18))], "WoSchaum")
N([cyl(0.05, 1.3, (0, 0, 0.1), WL, 7), box((0.5, 0.2, 0.12), (0, 0.04, 0.78), ROT, 0.03)] + [box((0.07, 0.14, 0.14), (-0.18 + k * 0.12, 0.04, 0.9), CREME) for k in range(4)], "WoBuerste")
s = [box((2.0, 1.6, 1.2), (0, 0, 1.0), WM, 0.02), box((0.6, 0.06, 0.66), (0, 0.8, 0.85), INNEN), box((0.7, 1.0, 0.06), (0, 1.25, 0.28), WL, rot=(-0.52, 0, 0))]
for q in (-1, 1): s += [box((1.35, 2.0, 0.1), (q * 0.55, 0, 1.85), ROT, 0.02, rot=(0, q * 0.6, 0)), box((0.14, 0.14, 0.45), (q * 0.85, 0.6, 0.22), WD), box((0.14, 0.14, 0.45), (q * 0.85, -0.6, 0.22), WD), cyl(0.16, 0.04, (q * 0.65, 0.81, 1.15), CREME, 10, (pi / 2, 0, 0))]
N(s, "WoHuehnerhaus")

# ================================ wer herumsteht: Nest für den Kopf, Farbkleckse, Pinsel
s = [cyl(0.27, 0.12, (0, 0, 0.05), WM, 11, r2=0.33), cyl(0.22, 0.02, (0, 0, 0.115), INNEN, 10)]
for k in range(16): s.append(cyl(0.014, 0.34, (0.29 * cos(k * 0.393), 0.29 * sin(k * 0.393), 0.05 + 0.03 * (k % 3)), (WD, WL, SEIL)[k % 3], 5, (pi / 2 + 0.25 * sin(k * 2.1), 0, k * 0.393 + 0.35 * cos(k * 1.7))))
for x, y in ((0.07, 0.05), (-0.08, 0.03), (0.0, -0.08)): s.append(ico(0.065, (x, y, 0.15), mat("Eierschale", (0.72, 0.88, 0.92)), 1, (0.85, 0.85, 1.1)))
N(s, "FaulNest")
N([cyl(0.022, 0.42, (0, 0, 0), WL, 6), cyl(0.035, 0.08, (0, 0, 0.24), EISEN, 7), ico(0.055, (0, 0, 0.32), mat("Farbe", (0.95, 0.35, 0.55)), 1, (0.8, 0.8, 1.4))], "FaulPinsel")
export(os.path.join(M, "freunde217.glb"), out)
print("TEILE", len(out), sum(len(o.data.polygons) for o in out))
if VOR:
    os.makedirs(VOR, exist_ok=True)
    for o in out: render_icon(os.path.join(VOR, o.name + ".png"), [o], 220, (0.8, 1.6, 0.7))
