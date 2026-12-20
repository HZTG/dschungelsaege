# Holz-Industrie (C-Liste Funktions-Check): Teile für die sichtbare Fabrik-Kette und die wachsende Sägemühle.
# Godot (x,y,z) = Blender (x,-z,y)... genauer: Godot z = -Blender y, Godot y = Blender z. Vorderseite = Blender +Y.
# Fabrik-Ware (Ursprung Mitte unten, lange Achse = Blender y = Godot z): IndStamm, IndBrett, IndTrocken, IndSpaene,
# IndPellet, IndStuhl. Fabrik-Teile: IndGestell (Trocken-Gestell, 4 Böden), IndAmpel (Mast + Kasten, Linsen setzt Godot),
# IndWagen (Sägewagen mit Klemmen), IndKlopfer (Pfosten + Amboss-Klotz), IndArm (Hammer-Arm, dreht um seine Achse),
# IndHocker (leerer Helfer-Platz mit Schild). Mühle (Ursprung = Stationspunkt wie art/saegewerk.py): MuRampe
# (Einzug-Kette vom Stammhaufen aufs Band), MuHaube (große Schutzhaube ab Stufe 3), MuLager2 (Lager + Rinne + Becken
# fürs zweite Wasserrad ab Stufe 4), MuBrett (ein Brett, kommt hinten raus).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
WL = mat("WoodLight", (0.74, 0.52, 0.31)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); WM = mat("WoodMid", (0.6, 0.4, 0.23))
BARK = mat("Rinde", (0.38, 0.24, 0.13)); LOG = mat("LogEnd", (0.85, 0.68, 0.42)); PLANK = mat("Plank", (0.85, 0.66, 0.42))
DRY = mat("PlankDry", (0.62, 0.42, 0.22)); ROPE = mat("Rope", (0.8, 0.68, 0.45)); SACK = mat("Sack", (0.72, 0.62, 0.42))
MET = mat("Metal", (0.55, 0.57, 0.6), 0.7, 0.4); METD = mat("MetalDark", (0.32, 0.33, 0.36), 0.7, 0.4)
YEL = mat("Hazard", (0.95, 0.8, 0.15)); BLK = mat("Hazard2", (0.12, 0.12, 0.13)); RED = mat("SteelRed", (0.78, 0.32, 0.2), 0.5, 0.5)
STONE = mat("Stone", (0.55, 0.55, 0.58)); WATER = mat("Water", (0.3, 0.6, 0.85), 0.0, 0.1); CLOTH = mat("ClothRed", (0.85, 0.3, 0.25))
out = []

# ---------------------------------------------------------------- Ware auf den Bändern
s = [cyl(0.17, 0.8, (0, 0, 0.17), BARK, 8, rot=(math.pi / 2, 0, 0))]
s += [cyl(0.15, 0.02, (0, y, 0.17), LOG, 8, rot=(math.pi / 2, 0, 0)) for y in (-0.405, 0.405)]
s.append(box((0.08, 0.18, 0.06), (0.1, 0.1, 0.33), BARK))
out.append(join(s, "IndStamm"))
out.append(join([box((0.3, 0.7, 0.06), (0, 0, 0.03), PLANK, 0.01), box((0.3, 0.02, 0.061), (0, 0.2, 0.03), WM)], "IndBrett"))
out.append(join([box((0.32, 0.7, 0.06), (0, 0, 0.03), DRY, 0.01), box((0.3, 0.68, 0.06), (0, 0, 0.09), DRY, 0.01),
                 box((0.34, 0.04, 0.14), (0, 0.22, 0.07), ROPE), box((0.34, 0.04, 0.14), (0, -0.22, 0.07), ROPE)], "IndTrocken"))
out.append(join([cyl(0.24, 0.14, (0, 0, 0.07), PLANK, 7, r2=0.08), ico(0.07, (0.08, 0.05, 0.15), LOG), ico(0.06, (-0.07, -0.06, 0.13), WL)], "IndSpaene"))
out.append(join([box((0.32, 0.26, 0.3), (0, 0, 0.15), SACK, 0.04), box((0.12, 0.1, 0.1), (0, 0, 0.34), SACK, 0.02),
                 box((0.14, 0.12, 0.03), (0, 0, 0.3), ROPE)], "IndPellet"))
c = [box((0.46, 0.46, 0.06), (0, 0, 0.45), WL, 0.01)]
for x in (-0.19, 0.19):
    for y in (-0.19, 0.19):
        c.append(box((0.06, 0.06, 0.45 if y < 0 else 0.9), (x, y, 0.225 if y < 0 else 0.45), WD))
c += [box((0.42, 0.04, 0.1), (0, 0.19, 0.82), WL), box((0.42, 0.04, 0.1), (0, 0.19, 0.64), WL)]
out.append(join(c, "IndStuhl"))

# ---------------------------------------------------------------- Fabrik-Teile
g = []
for x in (-1.05, 1.05):
    for y in (-0.3, 0.3):
        g.append(box((0.1, 0.1, 2.3), (x, y, 1.15), WD, 0.01))
for k in range(4):
    zz = 0.35 + k * 0.55
    for y in (-0.3, 0.3):
        g.append(box((2.2, 0.06, 0.06), (0, y, zz), WM))
    for i in range(6):
        g.append(box((0.05, 0.62, 0.03), (-0.9 + i * 0.36, 0, zz + 0.04), WL))
g += [box((2.3, 0.7, 0.08), (0, 0, 2.34), WD, 0.01), box((0.06, 0.06, 0.8), (-0.6, 0.3, 1.4), WD, rot=(0, 0.9, 0)),
      box((0.06, 0.06, 0.8), (0.6, 0.3, 1.4), WD, rot=(0, -0.9, 0))]
out.append(join(g, "IndGestell"))
a = [box((0.08, 0.08, 1.9), (0, 0, 0.95), METD), box((0.45, 0.45, 0.06), (0, 0, 0.03), METD, 0.02),
     box((0.3, 0.2, 0.62), (0, 0, 2.2), BLK, 0.02), box((0.34, 0.24, 0.05), (0, 0, 2.53), YEL)]
out.append(join(a, "IndAmpel"))
w = [box((1.0, 0.7, 0.08), (0, 0, 0.04), METD, 0.01)]
for x in (-0.42, 0.42):
    w += [box((0.08, 0.7, 0.3), (x, 0, 0.19), RED, 0.01), cyl(0.06, 0.08, (x, 0.36, 0.06), BLK, 8, rot=(math.pi / 2, 0, 0))]
out.append(join(w, "IndWagen"))
k = [box((0.18, 0.18, 1.7), (0, -0.3, 0.85), WD, 0.02), box((0.5, 0.5, 0.08), (0, -0.3, 0.04), METD, 0.02),
     box((0.55, 0.45, 0.6), (0, 0.32, 0.3), WM, 0.03), box((0.5, 0.4, 0.06), (0, 0.32, 0.63), MET)]
out.append(join(k, "IndKlopfer"))
h = [box((0.08, 0.7, 0.08), (0, 0.35, 0), WL), box((0.26, 0.2, 0.2), (0, 0.68, -0.06), METD, 0.02)]
out.append(join(h, "IndArm"))
s = [cyl(0.2, 0.06, (0, 0, 0.45), WL, 8)]
for i in range(3):
    an = i * math.tau / 3
    s.append(box((0.06, 0.06, 0.46), (math.cos(an) * 0.13, math.sin(an) * 0.13, 0.22), WD, rot=(-math.sin(an) * 0.2, math.cos(an) * 0.2, 0)))
s += [box((0.05, 0.05, 1.1), (0.32, 0, 0.55), WD), box((0.4, 0.04, 0.26), (0.32, -0.03, 1.0), mat("Sign", (0.93, 0.86, 0.68)), 0.01)]
out.append(join(s, "IndHocker"))

# ---------------------------------------------------------------- Sägemühle (Koordinaten wie art/saegewerk.py)
r = []
x0, x1, z0, z1 = -9.9, -6.25, 0.25, 1.02
L = math.hypot(x1 - x0, z1 - z0); ang = math.atan2(z1 - z0, x1 - x0)
for y in (-0.15, -1.05):
    r.append(box((L, 0.12, 0.14), ((x0 + x1) / 2, y, (z0 + z1) / 2), WD, 0.01, rot=(0, -ang, 0)))
for i in range(10):
    t = (i + 0.5) / 10
    r.append(box((0.08, 1.0, 0.05), (x0 + (x1 - x0) * t, -0.6, z0 + (z1 - z0) * t + 0.08), METD, rot=(0, -ang, 0)))
for x in (-9.0, -7.6, -6.5):
    zz = z0 + (z1 - z0) * (x - x0) / (x1 - x0)
    for y in (-0.15, -1.05):
        r.append(box((0.14, 0.14, zz), (x, y, zz / 2), WD))
r.append(box((0.4, 1.3, 0.12), (-10.05, -0.6, 0.12), WM, 0.02))
out.append(join(r, "MuRampe"))
hb = [box((3.5, 0.5, 0.12), (0, -0.6, 3.72), YEL, 0.03), box((0.12, 0.5, 1.0), (-1.72, -0.6, 3.25), YEL, 0.02),
      box((0.12, 0.5, 1.0), (1.72, -0.6, 3.25), YEL, 0.02)]
for i in range(5):
    hb.append(box((0.3, 0.52, 0.13), (-1.2 + i * 0.6, -0.6, 3.72), BLK))
hb.append(box((0.3, 0.3, 0.5), (0, -0.6, 3.95), METD))
out.append(join(hb, "MuHaube"))
l2 = []
for x in (7.3, 9.3):
    l2 += [box((0.3, 0.3, 2.2), (x, -4.0, 1.1), WD, 0.02), box((0.5, 0.5, 0.12), (x, -4.0, 0.06), STONE, 0.02)]
l2 += [box((1.2, 1.2, 0.3), (9.25, -4.0, 4.25), WM), box((1.2, 1.0, 0.08), (9.25, -4.0, 4.42), WATER),
       box((0.2, 0.2, 4.1), (9.7, -4.5, 2.05), WD), box((0.2, 0.2, 4.1), (9.7, -3.5, 2.05), WD),
       box((2.0, 2.2, 0.06), (10.2, -4.0, 0.05), WATER)]
out.append(join(l2, "MuLager2"))
out.append(join([box((1.3, 0.45, 0.1), (0, 0, 0.05), PLANK, 0.01), box((1.3, 0.04, 0.101), (0, 0.12, 0.05), WM)], "MuBrett"))

export(os.path.join(D, "..", "models", "industrie.glb"), out)
print("OK industrie", [o.name for o in out])
