# Update 213 Schattentheater: Zelt mit Rahmen für die Leinwand, Vorhang, Lampe, Bank, Fußlicht.
# Blender: z oben, Vorderseite +Y (= Godot -Z). Leinwand 5.6 x 3.15 bei y = -1.4 (Godot z = 1.4), Unterkante 0.95. Aufruf: python art/schattenzelt.py [Bilderordner]
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
from wild_kit import dreh, rohr, kreis
from figur_kit import huelle, kugel, knolle, keil
from mathutils import Vector
reset()
pi = math.pi
WL = mat("WoodLight", (0.74, 0.52, 0.31)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); WM = mat("WoodMid", (0.6, 0.4, 0.23)); HOLZ = mat("Stirnholz", (0.82, 0.64, 0.4)); RINDE = mat("Bark", (0.42, 0.28, 0.17))
NACHT = mat("ZeltNacht", (0.24, 0.27, 0.52)); CREME = mat("ZeltCreme", (0.95, 0.88, 0.7)); ROT = mat("StoffRot", (0.78, 0.2, 0.2)); ROT2 = mat("StoffRotDunkel", (0.6, 0.13, 0.16)); GOLD = mat("Gold", (0.95, 0.74, 0.25), 0.4, 0.5)
BLECH = mat("TopfBlech", (0.55, 0.58, 0.62), 0.7, 0.4); LICHT = mat("LichtWarm", (1.0, 0.82, 0.42), emit=(1.0, 0.7, 0.3)); STEIN = mat("Stone", (0.6, 0.6, 0.57))
parts = []
Y0 = -1.4; Y1 = -5.4; X = 3.25; WAND = 4.35; FIRST = 6.3
o = []
# Rahmen
for s in (-1, 1):
    o += [cyl(0.2, 4.6, (s * X, Y0 + 0.05, 2.3), RINDE, 9, r2=0.17), cyl(0.21, 0.05, (s * X, Y0 + 0.05, 4.62), HOLZ, 9), knolle((s * X, Y0 + 0.08, 0.05), 0.36, 0.32, 0.18, STEIN, 8)]
    o += [cyl(0.13, 4.3, (s * X, Y1, 2.15), RINDE, 7), kreis(0.21, 0.035, (s * X, Y0 + 0.05, 1.05), CREME, 10, 5), kreis(0.2, 0.035, (s * X, Y0 + 0.05, 4.0), CREME, 10, 5)]
    o += [box((0.12, 0.16, 3.2), (s * 2.88, Y0 + 0.02, 2.5), WL, 0.015)]
o += [box((6.3, 0.26, 0.2), (0, Y0 + 0.05, 0.85), WL, 0.02), box((6.3, 0.22, 0.2), (0, Y0 + 0.03, 4.2), WL, 0.02)]
for i in range(9): o.append(box((0.66, 0.1, 0.78), (-2.72 + i * 0.68, Y0 + 0.02, 0.4), [WM, WD][i % 2], 0.015))
for i in range(5):  # goldene Sterne auf der Brüstung
    x = -2.3 + i * 1.15
    p = [(math.cos(a * pi / 5 + pi / 2) * (0.17 if a % 2 == 0 else 0.075), math.sin(a * pi / 5 + pi / 2) * (0.17 if a % 2 == 0 else 0.075)) for a in range(10)]
    o.append(prism(p, 0.04, (x, Y0 + 0.09, 0.42), GOLD, plane='XZ'))
# Seitenwände und Rückwand halb offen: Stoffbahnen mit Falten
def bahn(a, b, unten, oben, m, d=0.05):
    a, b = Vector(a), Vector(b); q = Vector((-(b - a).y, (b - a).x)).normalized() * d
    pts = [(*(a + q * k), z) for k in (0, 1) for z in (unten, oben)] + [(*(b + q * k), z) for k in (0, 1) for z in (unten, oben)]
    return huelle([Vector(p) for p in pts], m)
for s in (-1, 1):
    n = 8
    for i in range(n):
        y0 = Y0 - 0.15 + (Y1 - Y0 + 0.1) * i / n; y1 = Y0 - 0.15 + (Y1 - Y0 + 0.1) * (i + 1) / n
        o.append(bahn((s * (X + 0.07 * (i % 2)), y0), (s * (X + 0.07 * ((i + 1) % 2)), y1), 0.06, WAND, [NACHT, CREME][i % 2]))
    for i in range(2):  # hinten nur zwei Bahnen, in der Mitte geht man hinein
        x0 = X - i * 0.62; o.append(bahn((s * x0, Y1 + 0.05 * i), (s * (x0 - 0.62), Y1 + 0.05 * (1 - i)), 0.06, WAND, [CREME, NACHT][i]))
# Dach: Satteldach mit Streifen, vorn Überstand mit Zacken
n = 10; YV = Y0 + 0.75; YH = Y1 - 0.35
for s in (-1, 1):
    for i in range(n):
        y0 = YV + (YH - YV) * i / n; y1 = YV + (YH - YV) * (i + 1) / n; m = [NACHT, CREME][i % 2]
        k = [Vector((s * 3.85, y, WAND - 0.12 + e)) for y in (y0, y1) for e in (0, 0.05)] + [Vector((s * 2.0, y, WAND + 0.93 + e)) for y in (y0, y1) for e in (0, 0.05)]
        l = [Vector((s * 2.0, y, WAND + 0.93 + e)) for y in (y0, y1) for e in (0, 0.05)] + [Vector((0, y, FIRST + e)) for y in (y0, y1) for e in (0, 0.05)]
        o += [huelle(k, m), huelle(l, m)]
        o.append(prism([((y0 + y1) / 2 - 0.23, 0.0), ((y0 + y1) / 2 + 0.23, 0.0), ((y0 + y1) / 2, -0.3)], 0.04, (s * 3.85, 0, WAND - 0.1), m))
o += [rohr([(0, YV + 0.1, FIRST + 0.05), (0, YH - 0.1, FIRST + 0.05)], [0.08, 0.08], WD, 6)]
# Giebel vorn: dunkelblauer Himmel mit Mond und Sternen
for yy in (Y0 + 0.02, Y1 + 0.02):
    o.append(prism([(-3.3, 4.28), (3.3, 4.28), (1.95, 5.2), (0, 6.2), (-1.95, 5.2)], 0.06, (0, yy, 0), NACHT, plane='XZ'))
mond = [(0.36 * math.cos(a), 0.36 * math.sin(a)) for a in [pi / 2 + k * pi / 8 for k in range(9)]] + [(0.36 * 0.42 * math.cos(a), 0.36 * math.sin(a)) for a in [3 * pi / 2 - k * pi / 8 for k in range(1, 8)]]
o.append(prism(mond, 0.05, (0.08, Y0 + 0.1, 5.62), GOLD, plane='XZ'))
for x, z, g in ((-1.5, 5.12, 0.13), (1.5, 5.12, 0.13), (-0.75, 5.5, 0.1), (0.8, 5.55, 0.1), (2.3, 4.72, 0.09), (-2.3, 4.72, 0.09)):
    p = [(math.cos(a * pi / 5 + pi / 2) * (g if a % 2 == 0 else g * .45), math.sin(a * pi / 5 + pi / 2) * (g if a % 2 == 0 else g * .45)) for a in range(10)]
    o.append(prism(p, 0.05, (x, Y0 + 0.08, z), GOLD, plane='XZ'))
o += [box((3.3, 0.09, 0.5), (0, Y0 + 0.2, 4.78), WL, 0.03), box((3.46, 0.06, 0.62), (0, Y0 + 0.16, 4.78), WD, 0.03)]
# Teppich hinten im Zelt
o += [box((5.6, 3.6, 0.03), (0, -3.5, 0.015), ROT), box((5.9, 3.8, 0.02), (0, -3.5, 0.01), GOLD)]
# Fähnchen auf dem First
o += [rohr([(0, YV, FIRST), (0, YV, FIRST + 0.8)], [0.03, 0.02], WD, 5), prism([(0, 0.0), (0, 0.36), (-0.6, 0.18)], 0.03, (0, YV, FIRST + 0.42), ROT)]
parts.append(join(o, "ThZelt"))
# Vorhang, eine Hälfte: Ursprung an der Stange außen, hängt nach +X (Godot auch +X)
o = []
for i in range(9):
    x0 = i * 0.32; o.append(huelle([Vector((x0 + dx, y, z)) for dx, y in ((0, 0), (0.16, 0.09), (0.32, 0), (0.16, -0.04)) for z in (0, -3.2)], [ROT, ROT2][i % 2]))
o.append(box((2.88, 0.12, 0.1), (1.44, 0.03, -3.12), GOLD))
parts.append(join(o, "ThVorhang"))
# Lampe auf Ständer: Hohlspiegel, schaut nach +Y zur Leinwand (Ursprung am Boden)
o = [cyl(0.035, 1.75, (0, 0, 0.9), BLECH, 7)] + [rohr([(0, 0, 0.35), (0.42 * math.cos(a), 0.42 * math.sin(a), 0.03)], [0.03, 0.025], BLECH, 5) for a in (pi / 2, pi * 7 / 6, pi * 11 / 6)]
o += [dreh([(0.0, -0.3), (0.1, -0.3), (0.24, -0.16), (0.33, 0.06), (0.36, 0.06), (0.26, -0.2), (0.12, -0.35), (0.0, -0.35)], GOLD, 12, loc=(0, 0, 1.95), rot=(-pi / 2, 0, 0)), kugel((0, 0.0, 1.95), 0.17, LICHT), box((0.06, 0.3, 0.06), (0, 0, 1.68), BLECH)]
parts.append(join(o, "ThLampe"))
# Bank: halber Stamm auf Klötzen, 3 m
o = [cyl(0.24, 3.1, (0, 0, 0.3), RINDE, 10, rot=(0, pi / 2, 0)), box((3.05, 0.42, 0.06), (0, 0, 0.5), HOLZ, 0.02)] + [cyl(0.25, 0.03, (s * 1.56, 0, 0.3), HOLZ, 10, rot=(0, pi / 2, 0)) for s in (-1, 1)] + [box((0.3, 0.46, 0.16), (s * 1.0, 0, 0.08), WD, 0.02) for s in (-1, 1)]
parts.append(join(o, "ThBank"))
# Fußlicht: Schale mit Glut-Kugel
parts.append(join([dreh([(0, 0), (0.12, 0), (0.17, 0.12), (0.15, 0.12), (0.1, 0.03), (0, 0.03)], BLECH, 9), kugel((0, 0, 0.12), 0.1, LICHT)], "ThLicht"))
export(os.path.join(os.path.dirname(__file__), "..", "models", "schattenzelt.glb"), parts)
if len(sys.argv) > 1 and sys.argv[-1].startswith("/"):
    d = {p.name: p for p in parts}
    render_icon(sys.argv[-1] + "/th_vorn.png", [d["ThZelt"]], 500, cam_dir=(0.55, 1.7, 0.4))
    render_icon(sys.argv[-1] + "/th_hinten.png", [d["ThZelt"]], 400, cam_dir=(0.8, -1.7, 0.5))
    for n in ("ThVorhang", "ThLampe", "ThBank", "ThLicht"): render_icon(sys.argv[-1] + "/th_%s.png" % n, [d[n]], 250, cam_dir=(0.8, 1.7, 0.6))
