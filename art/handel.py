# Update 149: Viertel "handel", jedes Gebäude mit eigener Form, eigener Farbe und eigenem Wahrzeichen (Adrian: "nicht jedes Gebäude soll gleich aussehen").
# Vorderseite = Blender +Y (Godot -Z), Ursprung am Boden. Aufruf: python art/handel.py [Vorschau-Ordner Name Name ...] -> models/handel.glb
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rund_kit import *
import bau_kit as bk
reset()
D = os.path.dirname(os.path.abspath(__file__))
WL = mat("WoodLight", (0.78, 0.56, 0.33)); WM = mat("WoodMid", (0.62, 0.41, 0.23)); WD = mat("WoodDark", (0.4, 0.25, 0.14))
RINDE = mat("BarkLog", (0.47, 0.31, 0.19)); STIRN = mat("StirnholzEnd", (0.9, 0.72, 0.45))
STEIN = mat("StoneLight", (0.72, 0.69, 0.62)); STEIND = mat("StoneDark", (0.46, 0.45, 0.45)); LEHM = mat("LehmOfen", (0.85, 0.58, 0.36)); LEHMD = mat("LehmDunkel", (0.66, 0.4, 0.24))
EISEN = mat("IronDark", (0.27, 0.27, 0.31), 0.4, 0.5); GOLD = mat("GoldKnauf", (1.0, 0.76, 0.24), 0.4, 0.4); KUPFER = mat("KupferRohr", (0.85, 0.47, 0.27), 0.4, 0.45)
PAPIER = mat("Papier", (0.96, 0.9, 0.74)); TINTE = mat("Tinte", (0.17, 0.14, 0.13))
CREME = mat("StoffCreme", (0.98, 0.92, 0.76)); ROT = mat("StoffRot", (0.86, 0.23, 0.18)); ORANGE = mat("StoffOrange", (0.96, 0.52, 0.14)); GELB = mat("StoffGelb", (1.0, 0.79, 0.22))
GRUEN = mat("StoffGruen", (0.3, 0.64, 0.32)); BLAU = mat("StoffBlau", (0.2, 0.47, 0.8)); LILA = mat("StoffLila", (0.55, 0.31, 0.68)); TUERKIS = mat("StoffTuerkis", (0.13, 0.65, 0.64)); PINK = mat("StoffPink", (0.93, 0.42, 0.56))
LEDER = mat("Leder", (0.5, 0.28, 0.14)); LEDERH = mat("LederHell", (0.72, 0.43, 0.2)); DUNKEL = mat("Innen", (0.24, 0.16, 0.12))
LICHT = mat("Laternenlicht", (1.0, 0.8, 0.42), emit=(1.0, 0.66, 0.28)); GLUT = mat("Glut", (1.0, 0.45, 0.1), emit=(1.0, 0.36, 0.05))
LAUB = mat("LeafGreen", (0.36, 0.64, 0.26)); LAUBD = mat("LeafDark", (0.22, 0.46, 0.22)); SEIL = mat("Strick", (0.82, 0.68, 0.44))
BUNT = [ROT, GELB, TUERKIS, ORANGE, BLAU, PINK]
P = {}


def fertig(teile, name, origin=(0, 0, 0)):
    o = farben_in_ecken(join(teile, name, origin))
    print("%-16s %5d Dreiecke, %d Stoffe" % (name, sum(len(p.vertices) - 2 for p in o.data.polygons), len(o.data.materials)))
    P[name] = o


def fass(x, y, z, r, h, m=WM):
    return [drehkoerper(x, y, [(r * 0.86, z), (r, z + h * 0.3), (r, z + h * 0.7), (r * 0.86, z + h)], m, 10, oben=WL),
            cyl(r * 1.0, 0.06, (x, y, z + h * 0.2), EISEN, 10), cyl(r * 1.0, 0.06, (x, y, z + h * 0.8), EISEN, 10)]


# ================================================================ Markthalle 22.8 x 6.4 (hallen.gd): Basar mit vier bunten Zeltkuppeln
W, T, H = 22.8, 6.4, 4.0
X, Y = W / 2, T / 2
BUCHT = [(-8.9, 3.0, (ORANGE, CREME)), (-4.2, 4.0, (GRUEN, GELB)), (1.5, 5.0, (ROT, CREME)), (7.8, 5.2, (BLAU, CREME))]
STOFF_WAND = [ORANGE, GRUEN, ROT, BLAU]
HOEHE = [3.4, 3.0, 4.4, 3.5]
FLIESE = mat("StoneFliese", (0.8, 0.66, 0.5)); FLIESE2 = mat("StoneFlieseRot", (0.7, 0.44, 0.32))
r = [box((W, T, 0.07), (0, 0, 0.035), STEIND)]
for i in range(15):
    for k in range(4):
        r.append(box((W / 15 - 0.06, T / 4 - 0.06, 0.05), (-X + W / 15 * (i + 0.5), -Y + T / 4 * (k + 0.5), 0.075), FLIESE if (i + k) % 2 else FLIESE2))
px = [-X + 0.2] + [((a[0] + a[1] / 2) + (b[0] - b[1] / 2)) / 2 for a, b in zip(BUCHT, BUCHT[1:])] + [X - 0.2]
for k, (x, b, farben) in enumerate(BUCHT):
    x0, x1 = px[k], px[k + 1]
    mx, hb = (x0 + x1) / 2, (x1 - x0) / 2
    r += zelt(mx, 0, H + 0.1, hb + (0.1 if 0 < k < 3 else 0.12), Y + 0.35, HOEHE[k], farben, 24, form=ZWIEBEL)
    r += fahne(mx, 0, H + HOEHE[k] - 0.05, 1.1, farben[0], WD, GOLD)
    r.append(kugel(mx, 0, H + HOEHE[k] + 0.12, 0.2, GOLD, 8, 4))
    # Rückwand: Vorhang mit Falten in der Farbe des Zelts
    n = max(6, round(hb * 2 / 0.42)); v, f, fm = [], [], []
    for i in range(n + 1):
        xx = x0 + (x1 - x0) * i / n
        v += [(xx, -Y + (0.1 if i % 2 else 0.26), 0.1), (xx, -Y + (0.12 if i % 2 else 0.22), 3.55)]
        if i: q = i * 2; f.append((q, q - 2, q - 1, q + 1)); fm.append(farben[0] if (i // 2) % 2 else farben[1])
    r.append(netz(v, f, fm))
    # Lampions quer unter der Kuppel
    for s in (-0.5, 0.5):
        r += [kugel(mx + s * hb, -0.6, 3.75, 0.2, LICHT, 8, 4, 1.15), cyl(0.012, 0.5, (mx + s * hb, -0.6, 4.2), EISEN, 4)]
for x in px:  # gedrechselte Pfosten mit Farbringen
    for y, d in ((Y - 0.25, 0.17), (-Y + 0.3, 0.12)):
        r += [cyl(d, H, (x, y, H / 2), WL, 8), cyl(d * 1.6, 0.32, (x, y, 0.16), STEIN, 8, r2=d * 1.3)]
        if y > 0:
            r += [cyl(d * 1.25, 0.16, (x, y, z), ROT if z < 2 else GOLD, 8) for z in (0.9, 1.25, 2.4)]
    r.append(box((0.18, T - 0.5, 0.2), (x, 0, H - 0.02), WD, 0.02))
for s in (-1, 1):  # Seitenwände hinten halb zu: Stoffbahnen mit Holzstange
    m2 = STOFF_WAND[0 if s < 0 else 3]
    for i in range(6):
        l = T * 0.62 / 6
        r.append(box((0.08 + 0.04 * (i % 2), l, 3.1), (s * (X - 0.12), -Y + l * (i + 0.5) + 0.1, 1.65), CREME if i % 2 else m2))
    r.append(rohr([(s * (X - 0.12), -Y + 0.1, 3.25), (s * (X - 0.12), -Y + T * 0.62 + 0.15, 3.25)], 0.07, WD, 6))
r += [box((W + 0.1, 0.26, 0.28), (0, Y - 0.25, H + 0.02), WD, 0.03), box((W + 0.1, 0.22, 0.24), (0, -Y + 0.3, H + 0.02), WD, 0.02)]
# großes Schild vor den Kuppeln (hallen.gd VOR 0.85), geschweifter Rahmen, oben drauf der Riesen-Obstkorb
SY = Y + 0.55
for s in (-1, 1):
    r += [rohr([(s * 3.3, Y - 0.2, H), (s * 3.3, Y + 0.3, H + 0.45), (s * 3.3, SY - 0.05, H + 1.0), (s * 3.3, SY - 0.05, H + 2.2)], 0.11, WD, 6)]
r += [prism([(-4.0, -0.62), (4.0, -0.62), (4.25, 0.0), (4.0, 0.62), (-4.0, 0.62), (-4.25, 0.0)], 0.14, (0, SY + 0.02, H + 1.75), ROT, plane='XZ'),
      box((7.6, 0.08, 1.06), (0, SY + 0.08, H + 1.75), PAPIER, 0.02)]
for s in (-1, 1): r.append(cyl(0.34, 0.2, (s * 4.15, SY + 0.03, H + 1.75), GOLD, 10, rot=(pi / 2, 0, 0)))
KZ = H + 2.38
r += [drehkoerper(0, SY, [(0.9, KZ), (1.25, KZ + 0.55), (1.32, KZ + 0.6)], mat("KorbHell", (0.8, 0.6, 0.32)), 12, tief=0.42, unten=WD), drehkoerper(0, SY, [(1.36, KZ + 0.5), (1.36, KZ + 0.64)], WM, 12, tief=0.46, oben=WD)]
r += [kugel(-0.75, SY + 0.05, KZ + 0.85, 0.42, ROT, 9, 5), cyl(0.03, 0.25, (-0.75, SY + 0.05, KZ + 1.33), WD, 5), kugel(0.72, SY + 0.05, KZ + 0.82, 0.4, ORANGE, 9, 5), kugel(0.35, SY + 0.2, KZ + 0.72, 0.24, LILA, 8, 4), kugel(-0.25, SY + 0.22, KZ + 0.7, 0.24, GRUEN, 8, 4),
      drehkoerper(0, SY - 0.05, [(0.2, KZ + 0.5), (0.4, KZ + 0.75), (0.42, KZ + 1.1), (0.24, KZ + 1.5)], lambda k, i: GELB if (k + i) % 2 else ORANGE, 8)]
for i in range(9): r.append(blatt((0, SY - 0.05, KZ + 1.42), (cos(i * 2.4), sin(i * 2.4), 1.8 - i * 0.12), 0.75, 0.2, LAUB, 0.35, 2))
r.append(blatt((-0.75, SY + 0.05, KZ + 1.3), (1, 0.3, 0.8), 0.4, 0.2, LAUB, 0.3, 2))
r.append(rohr([(1.15, SY + 0.05, KZ + 0.6), (1.45, SY + 0.1, KZ + 0.85), (1.5, SY + 0.12, KZ + 1.2), (1.38, SY + 0.12, KZ + 1.5)], [0.08, 0.17, 0.15, 0.05], GELB, 6))
for x, b, fb in BUCHT:  # Namensbrett je Bucht (Maße wie art/hallen.py)
    bb = min(b + 0.5, 3.6)
    for s in (-1, 1): r.append(cyl(0.025, 0.35, (x + s * (bb / 2 - 0.25), Y - 0.25, H - 0.2), EISEN, 5))
    r += [box((bb + 0.14, 0.1, 0.92), (x, Y - 0.25, H - 0.78), fb[0], 0.03), box((bb, 0.14, 0.78), (x, Y - 0.25, H - 0.78), PAPIER, 0.01)]
for x in px[1:-1]: r += bk.laterne(x, Y - 0.12, 2.0, EISEN, LICHT, 0.4)
fertig(r, "Markthalle")

# ================================================================ Rucksack-Laden: ein Riesen-Rucksack, durch die Vordertasche geht man hinein
# Boden x -3.3..3.3, y -2.8..2.8 (Kollision und Ausbau-Platz bleiben), Theke wie bisher bei (0.3, 0.6)
SACK = mat("StoffSack", (0.9, 0.42, 0.13)); SACKD = mat("StoffSackDunkel", (0.72, 0.29, 0.09)); FUTTER = mat("StoffFutter", (0.96, 0.8, 0.5))
s = [drehkoerper(0, 0, [(3.3, 0.0), (3.3, 0.22)], WM, 20, oben=WL, eck=6, tief=0.85)]
def sackring(z, f, vor=0.0):
    pts = [(-1.55, 2.4), (-2.45, 2.3), (-2.95, 1.75), (-3.05, 0.6), (-3.05, -0.8), (-2.85, -2.0), (-2.2, -2.5), (-0.8, -2.62), (0.8, -2.62), (2.2, -2.5), (2.85, -2.0), (3.05, -0.8), (3.05, 0.6), (2.95, 1.75), (2.45, 2.3), (1.55, 2.4)]
    return [(x * f, y * f + vor, z) for x, y in pts]
ZR = [(0.22, 0.9), (0.7, 0.98), (1.7, 1.02), (2.7, 1.02), (3.6, 1.0), (4.5, 0.93), (5.2, 0.78)]
s.append(schale([sackring(z, f) for z, f in ZR], lambda k, i: None if i == 15 and k < 4 else (SACKD if k == 0 else SACK), oben=DUNKEL))
s.append(schale([sackring(z, f * 0.965) for z, f in ZR[:5]], lambda k, i: None if i == 15 else FUTTER))
# Vorderwand mit rundem Eingang, dicke Lederwulst rundherum
s += torwand(1.62, 0.22, 3.62, 1.35, 1.75, 2.38, 0.16, SACK)
s.append(rohr([(-1.42, 2.52, 0.22), (-1.42, 2.52, 1.0)] + bogenpfad(0, 2.52, 1.75, 1.42, pi, 0, 10) + [(1.42, 2.52, 1.0), (1.42, 2.52, 0.22)], 0.14, LEDERH, 7))
for i in range(13):  # weiße Naht um den Eingang
    w = pi * i / 12; s.append(box((0.2, 0.05, 0.07), (cos(w) * 1.72, 2.5, 1.75 + sin(w) * 1.72), CREME, rot=(0, -w + pi / 2, 0)))
# Deckelklappe: Lederhaube, fällt vorn mit Spitze über
s.append(schale([[(x * f, y * f + v, z) for x, y, _ in kreis(0, 0, 0, 3.0, 2.6, 20, 3.5, pi / 20)] for z, f, v in ((4.35, 1.0, 0.12), (4.75, 1.04, 0.12), (5.3, 0.97, 0.1), (5.75, 0.8, 0.05), (6.0, 0.5, 0.0))], LEDER, unten=LEDER, oben=LEDER))
s += [prism([(-2.0, 0.55), (-1.9, 0.0), (0.0, -0.42), (1.9, 0.0), (2.0, 0.55)], 0.2, (0, 2.72, 4.05), LEDER, plane='XZ')]
for v in (-1, 1):  # Riemen mit Goldschnallen
    s += [box((0.34, 0.12, 1.5), (v * 1.95, 2.72, 3.5), LEDERH, 0.03), box((0.56, 0.12, 0.5), (v * 1.95, 2.8, 3.25), GOLD, 0.05), box((0.3, 0.14, 0.24), (v * 1.95, 2.82, 3.25), LEDERH)]
    # Seitentaschen mit Klappe, Trinkflasche und Seil
    s += [drehkoerper(v * 3.2, -0.3, [(0.4, 0.5), (0.52, 0.8), (0.54, 1.9), (0.46, 2.15)], SACKD, 12, tief=1.7, eck=3, unten=SACKD, oben=LEDER), drehkoerper(v * 3.2, -0.3, [(0.58, 1.8), (0.58, 2.1), (0.4, 2.35)], LEDER, 12, tief=1.7, eck=3, unten=LEDER, oben=LEDER),
          box((0.1, 0.28, 0.4), (v * 3.78, -0.3, 1.8), GOLD, 0.03)]
    # Schultergurte hinten
    s.append(rohr([(v * 1.3, -2.55, 4.6), (v * 1.45, -3.15, 3.8), (v * 1.5, -3.2, 2.2), (v * 1.6, -2.75, 0.8)], 0.2, LEDERH, 6))
s.append(rohr(bogenpfad(0, -0.4, 5.95, 0.6, 0, pi, 8, 0.8), 0.11, LEDERH, 6))  # Tragegriff
# Schlafrolle oben drauf: rot-creme mit Schnecke an den Enden
RZ, RY = 6.45, 0.75
s.append(rohr([(-2.6 + i * 0.4, RY, RZ) for i in range(14)], 0.62, lambda k, i: TUERKIS if (k // 2) % 2 else CREME, 12))
for v in (-1, 1):
    for q, m in ((0.5, TUERKIS), (0.36, CREME), (0.2, TUERKIS)): s.append(cyl(q, 0.06 + (0.5 - q) * 0.1, (v * 2.62, RY, RZ), m, 12, rot=(0, pi / 2, 0)))
    s += [cyl(0.67, 0.22, (v * 1.4, RY, RZ), LEDERH, 12, rot=(0, pi / 2, 0)), box((0.3, 0.12, 0.3), (v * 1.4, RY + 0.68, RZ), GOLD, 0.04)]
# innen: Regal mit Rucksäcken in drei Größen, Lampe
def pack(x, y, z, k, m):
    return [kugel(x, y, z + 0.36 * k, 0.34 * k, m, 8, 4, 1.1, 3.0, 0.75), kugel(x, y + 0.2 * k, z + 0.24 * k, 0.2 * k, m, 8, 4, 0.9, 3.0, 0.6),
            drehkoerper(x, y, [(0.36 * k, z + 0.52 * k), (0.33 * k, z + 0.7 * k), (0.15 * k, z + 0.78 * k)], LEDER, 8, tief=0.8, oben=LEDER), cyl(0.09 * k, 0.6 * k, (x, y, z + 0.84 * k), ROT, 8, rot=(0, pi / 2, 0)), box((0.08 * k, 0.05, 0.1 * k), (x, y + 0.29 * k, z + 0.5 * k), GOLD)]
s += [box((4.4, 0.6, 0.08), (0, -2.0, 1.0), WL, 0.01), box((4.4, 0.6, 0.08), (0, -2.0, 1.95), WL, 0.01)] + [box((0.1, 0.6, 2.0), (v * 2.2, -2.0, 1.2), WD) for v in (-1, 1)]
for i, (m, k) in enumerate([(GRUEN, 0.8), (BLAU, 0.85), (GELB, 0.8), (PINK, 0.85)]): s += pack(-1.65 + i * 1.1, -1.95, 1.04, k, m)
for i, (m, k) in enumerate([(BLAU, 1.0), (LILA, 1.0), (GRUEN, 1.0)]): s += pack(-1.4 + i * 1.4, -1.95, 1.99, k, m)
s += [kugel(-0.6, 0.6, 3.1, 0.26, LICHT, 8, 4), cyl(0.02, 1.0, (-0.6, 0.6, 3.8), EISEN, 4)]
# Theke: runde Truhe aus Leder, Seilrollen, Waage
s += [box((2.2, 0.8, 0.95), (0.3, 0.6, 0.72), LEDERH, 0.12), box((2.4, 0.95, 0.09), (0.3, 0.6, 1.22), WL, 0.03)] + [box((0.16, 0.86, 0.95), (0.3 + v * 0.75, 0.6, 0.73), LEDER, 0.02) for v in (-1, 1)]
s += [box((0.3, 0.06, 0.26), (0.3, 1.02, 0.95), GOLD, 0.03)] + [cyl(0.18, 0.14, (-0.4 + i * 0.4, 0.6, 1.34), SEIL, 10) for i in range(3)] + [cyl(0.14, 0.08, (1.0, 0.55, 1.3), EISEN, 8), cyl(0.03, 0.4, (1.0, 0.55, 1.5), EISEN, 6), box((0.6, 0.05, 0.03), (1.0, 0.55, 1.7), GOLD)]
# Namensbrett vorn auf der Klappe (Schrift: hallen.gd), Kisten und Seil draußen rechts
s += [box((3.5, 0.12, 0.72), (0, 2.88, 4.5), LEDERH, 0.04), box((3.3, 0.12, 0.54), (0, 2.92, 4.5), PAPIER, 0.02)]
s += [box((0.8, 0.8, 0.7), (3.75, 1.75, 0.35), WL, 0.05), box((0.55, 0.55, 0.5), (3.7, 1.7, 0.95), WM, 0.05, rot=(0, 0, 0.4)), cyl(0.36, 0.18, (3.95, 0.85, 0.09), SEIL, 12), cyl(0.26, 0.14, (3.95, 0.85, 0.25), SEIL, 12)]
fertig(s, "RucksackLaden")

# ================================================================ Auktion: runde rote Bühne mit Vorhang und Riesen-Hammer (Auktionator steht bei (0, -0.25, 1.22))
r = [drehkoerper(0, -0.05, [(2.15, 0.0), (2.15, 0.12), (2.05, 0.16), (2.05, 1.02), (2.18, 1.08), (2.18, 1.2)], lambda k, i: GOLD if k in (0, 1, 4) else (ROT if i % 2 else mat("StoffWeinrot", (0.62, 0.13, 0.16))), 24, eck=3.2, tief=0.54, oben=WL)]
for i in range(7): r.append(cyl(0.09, 0.05, (-1.5 + i * 0.5, 1.09 if abs(i - 3) < 2 else 1.04, 0.62), GOLD, 8, rot=(pi / 2, 0, 0)))
for s in (-1, 1):  # Säulen und geraffter Vorhang
    r += [cyl(0.1, 1.9, (s * 1.85, -0.75, 2.15), GOLD, 8), kugel(s * 1.85, -0.75, 3.2, 0.17, GOLD, 8, 4)]
    v, f, fm = [], [], []
    for k in range(7):
        x = s * (1.8 - k * 0.27); y = -0.8 + (0.1 if k % 2 else -0.02)
        v += [(x, y, 3.05), (s * (1.75 - k * 0.1), y + 0.05, 2.0), (s * (1.8 - k * 0.16), y, 1.22)]
        if k:
            q = k * 3; m = LILA if k % 2 else mat("StoffLilaHell", (0.68, 0.42, 0.8))
            f += [(q, q - 3, q - 2, q + 1), (q + 1, q - 2, q - 1, q + 2)]; fm += [m, m]
    r += [netz(v, f, fm), rohr([(s * 1.85, -0.72, 2.05), (s * 1.4, -0.62, 1.98), (s * 1.1, -0.7, 2.05)], 0.05, GOLD, 5)]
r += [rohr([(-1.9, -0.75, 3.06), (1.9, -0.75, 3.06)], 0.06, GOLD, 6)]
for k in range(6):  # Schabracke in Bögen
    a, b = -1.8 + k * 0.6, -1.2 + k * 0.6
    r.append(prism([(a, 3.05), (a + 0.08, 2.82), ((a + b) / 2, 2.72), (b - 0.08, 2.82), (b, 3.05)], 0.06, (0, -0.62, 0), GELB if k % 2 else ROT, plane='XZ'))
# Gebots-Tafel an zwei Stäben vorn (Schrift: spiel.gd bei z 2.55)
for s in (-1, 1): r.append(cyl(0.05, 1.7, (s * 1.35, 0.98, 1.95), GOLD, 6))
r += [box((2.86, 0.08, 0.56), (0, 1.02, 2.55), LILA, 0.03), box((2.7, 0.08, 0.44), (0, 1.05, 2.55), TINTE, 0.02)]
# Riesen-Hammer lehnt links an der Bühne
hx, hy = -1.95, 0.55
r += [rohr([(hx + 0.75, hy - 0.1, 1.2), (hx - 0.05, hy, 2.55)], 0.09, WL, 7), cyl(0.36, 0.5, (hx - 0.1, hy, 2.62), WM, 10, rot=(0, -1.03 + pi / 2, 0)), cyl(0.36, 0.5, (hx - 0.1, hy, 2.62), WM, 10, rot=(0, -1.03 + pi / 2, 0))]
fertig(r[:-1] + [cyl(0.4, 0.14, (hx - 0.1 + v * 0.3 * cos(0.54), hy, 2.62 + v * 0.3 * sin(0.54)), GOLD, 10, rot=(0, pi / 2 - 0.54, 0)) for v in (-1, 1)], "Auktion")

# ================================================================ Bertas Brot: Lehm-Kuppelofen, darüber ein Riesen-Brot als Dach (Berta steht bei y -0.85)
KRUSTE = mat("BrotKruste", (0.83, 0.5, 0.2)); KRUME = mat("BrotHell", (0.98, 0.83, 0.52)); KRUSTD = mat("BrotDunkel", (0.62, 0.33, 0.13))
r = [drehkoerper(0, 0, [(0.98, 0.0), (1.02, 0.1), (0.94, 0.16), (0.94, 0.84)], lambda k, i: WD if k == 0 else (ORANGE if (i // 2) % 2 else CREME), 24, eck=5, tief=0.42, oben=WL),
     drehkoerper(0, 0, [(1.06, 0.86), (1.08, 0.9), (1.06, 0.96)], WL, 24, eck=5, tief=0.44, unten=WL, oben=WL)]
# Brezel als Wahrzeichen vorn auf der Theke
bz = [(-0.02, 0.16), (-0.2, 0.02), (-0.3, -0.14), (-0.24, -0.3), (-0.06, -0.26), (0.02, -0.08), (0.1, 0.08), (0.22, 0.2)]
for s in (-1, 1): r.append(rohr([(s * x * 1.15, 0.47, 0.5 + z) for x, z in bz], [0.045, 0.06, 0.07, 0.07, 0.065, 0.055, 0.05, 0.04], KRUSTE, 6))
for s in (-1, 1): r += [cyl(0.055, 1.6, (s * 0.98, -0.32, 1.6), WL, 7), cyl(0.085, 0.1, (s * 0.98, -0.32, 1.0), GOLD, 7)]
BZ = 2.62  # Riesen-Brot
r.append(schale([[(-1.5 + 3.0 * t + 0.0, q[0] * (0.2 + 0.8 * sin(pi * (0.06 + t * 0.88)) ** 0.5), BZ + q[1] * (0.25 + 0.75 * sin(pi * (0.06 + t * 0.88)) ** 0.5)) for q in [(0.78 * cos(w / 10 * tau), 0.42 * sin(w / 10 * tau)) for w in range(10)]] for t in [i / 9 for i in range(10)]],
                 lambda k, i: KRUSTD if 5 <= i <= 9 else KRUSTE, unten=KRUSTE, oben=KRUSTE))
for k in range(4):  # Schnitte im Brot
    x = -0.9 + k * 0.6; r.append(rohr([(x - 0.14, 0.5, BZ + 0.22), (x, 0.1, BZ + 0.36), (x + 0.14, -0.4, BZ + 0.3)], [0.05, 0.11, 0.05], KRUME, 5))
# Lehmofen hinten mit Glut und Schornstein
OX, OY = 0.2, -2.45
r += [drehkoerper(OX, OY, [(1.25, 0.1), (1.25, 0.55), (1.32, 0.62)], lambda k, i: STEIN if (i + k) % 2 else STEIND, 14, oben=STEIN), drehkoerper(OX, OY, [(1.2, 0.62), (1.22, 1.1), (1.05, 1.6), (0.7, 2.0), (0.3, 2.16)], LEHM, 14, oben=LEHM),
      cyl(0.24, 1.0, (OX, OY - 0.1, 2.5), LEHMD, 9, r2=0.2), cyl(0.28, 0.14, (OX, OY - 0.1, 3.0), LEHMD, 9)]
r += [prism([(cos(w) * 0.42, max(0, sin(w)) * 0.55) for w in [pi * i / 8 for i in range(9)]], 0.1, (OX, OY + 1.2, 0.72), GLUT, plane='XZ'),
      rohr([(OX - 0.5, OY + 1.24, 0.68)] + [(OX + cos(w) * 0.5, OY + 1.24, 0.75 + sin(w) * 0.6) for w in [pi * (1 - i / 8) for i in range(9)]] + [(OX + 0.5, OY + 1.24, 0.68)], 0.1, LEHMD, 6)]
# Brotschieber und Mehlsäcke
r += [cyl(0.03, 2.0, (1.35, -1.5, 1.1), WL, 5, rot=(0.12, 0, 0)), box((0.4, 0.05, 0.5), (1.35, -1.62, 2.25), WL, 0.05, rot=(0.12, 0, 0))]
for x, y, m in ((-1.35, -1.3, CREME), (-1.55, -1.85, CREME)): r += [drehkoerper(x, y, [(0.22, 0.1), (0.32, 0.3), (0.3, 0.6), (0.12, 0.78), (0.2, 0.9)], m, 9, oben=m)]
fertig(r, "Brotstand")

# ================================================================ Affen-Stand: Riesen-Banane als Dach, Theke aus Bambus
BAN = mat("BananeGelb", (1.0, 0.82, 0.14)); BANS = mat("BananeSpitze", (0.4, 0.28, 0.12)); BANH = mat("BananeGruen", (0.72, 0.78, 0.2)); BAMB = mat("BambusHell", (0.68, 0.8, 0.34)); BAMBD = mat("BambusDunkel", (0.42, 0.58, 0.22))
FELL = mat("AffeBraun", (0.5, 0.3, 0.17)); GES = mat("AffeHell", (0.94, 0.75, 0.52))
r = [box((2.8, 0.9, 0.08), (0, 0, 0.96), WL, 0.03), rohr([(-1.42, 0.45, 0.95), (1.42, 0.45, 0.95)], 0.075, BAMBD, 7), rohr([(-1.42, 0.45, 0.2), (1.42, 0.45, 0.2)], 0.06, BAMBD, 7)]
for i in range(15): r.append(cyl(0.085, 0.86, (-1.3 + i * 0.186, 0.38, 0.46), BAMB if i % 2 else BAMBD, 6))
for x in (-1.32, 1.32): r += [box((0.1, 0.75, 0.9), (x, -0.02, 0.45), WM)]
# Affengesicht vorn an der Theke
r += [cyl(0.34, 0.08, (0, 0.49, 0.56), FELL, 12, rot=(pi / 2, 0, 0)), cyl(0.24, 0.05, (0, 0.54, 0.5), GES, 10, rot=(pi / 2, 0, 0))]
for s in (-1, 1):
    r += [cyl(0.14, 0.07, (s * 0.36, 0.48, 0.6), FELL, 8, rot=(pi / 2, 0, 0)), cyl(0.08, 0.05, (s * 0.36, 0.51, 0.6), GES, 8, rot=(pi / 2, 0, 0)), cyl(0.1, 0.06, (s * 0.1, 0.545, 0.64), GES, 8, rot=(pi / 2, 0, 0)), cyl(0.045, 0.04, (s * 0.1, 0.58, 0.64), TINTE, 6, rot=(pi / 2, 0, 0))]
    r += [box((0.03, 0.02, 0.05), (s * 0.03, 0.57, 0.52), TINTE), rohr([(s * 0.13, 0.572, 0.46), (0, 0.572, 0.4)], 0.018, TINTE, 4)]
    # Bambus-Pfosten mit Ringen, Palmblätter
    r.append(cyl(0.1, 2.75, (s * 1.45, -0.4, 1.38), BAMB, 7))
    r += [cyl(0.12, 0.06, (s * 1.45, -0.4, z), BAMBD, 7) for z in (0.5, 1.2, 1.9)]
    r += [blatt((s * 1.45, -0.35, 2.5), (s * a, b, 0.5), l, 0.42, LAUB if k % 2 else LAUBD, 0.55) for k, (a, b, l) in enumerate(((1, 0.5, 0.95), (0.1, 1, 0.9), (0.9, -0.7, 0.9), (-0.7, 0.8, 0.8)))]
wb = [pi - 0.22 - i * (pi - 0.44) / 12 for i in range(13)]
rad = [0.1, 0.2, 0.3, 0.37, 0.41, 0.43, 0.44, 0.43, 0.41, 0.37, 0.3, 0.2, 0.1]
r.append(rohr([(cos(w) * 2.0, -0.1, 1.72 + sin(w) * 1.5) for w in wb], rad, lambda k, i: BANH if k in (0, 11) else (BAN if i != 3 else mat("BananeKante", (0.93, 0.7, 0.08))), 5))
r += [rohr([(cos(wb[0]) * 2.0, -0.1, 1.72 + sin(wb[0]) * 1.5), (-1.98, -0.1, 1.78)], [0.11, 0.07], BANS, 6), rohr([(cos(wb[-1]) * 2.0, -0.1, 1.72 + sin(wb[-1]) * 1.5), (2.0, -0.1, 1.68)], [0.11, 0.13], BANS, 6)]
# Schild hängt an Seilen unter der Banane (Schrift: affen.gd)
r += [box((2.3, 0.08, 0.5), (0, 0.3, 2.35), BAMBD, 0.03), box((2.16, 0.08, 0.38), (0, 0.33, 2.35), PAPIER, 0.01)] + [cyl(0.025, 0.5, (s * 0.85, 0.25, 2.75), SEIL, 5) for s in (-1, 1)]
r += [rohr([(-1.45, -0.4, 1.7), (1.45, -0.4, 1.7)], 0.05, BAMBD, 6)]
# Bananen-Kiste neben der Theke
r += [box((0.62, 0.52, 0.36), (1.75, 0.2, 0.18), WM, 0.04), box((0.66, 0.56, 0.07), (1.75, 0.2, 0.3), WD, 0.01)]
for k in range(5):
    w = k * 1.25; r.append(rohr([(1.75 + cos(w) * 0.2, 0.2 + sin(w) * 0.16, 0.36), (1.75 + cos(w) * 0.13, 0.2 + sin(w) * 0.1, 0.52), (1.75 + cos(w) * 0.02, 0.2, 0.6)], [0.04, 0.06, 0.03], BAN, 5))
fertig(r, "AffenStand")

# ================================================================ Holzpreise: lila Rahmen, Baumscheiben-Krone, Pfeil hoch und runter, Münzstapel (Tafelfläche y 0.09, z 0.9..2.8)
TAFEL = mat("Tafelgruen", (0.13, 0.27, 0.22)); LILAH = mat("WoodLila", (0.53, 0.33, 0.68)); LILAD = mat("WoodLilaDunkel", (0.38, 0.22, 0.52))
r = [box((3.3, 0.1, 2.12), (0, 0, 1.85), LILAD, 0.02), box((3.0, 0.04, 1.9), (0, 0.07, 1.85), TAFEL)]
for s in (-1, 1):
    r += [rohr([(s * 1.68, 0, 0), (s * 1.68, 0, 3.2)], [0.15, 0.13], lambda k, i: LILAH, 8), cyl(0.24, 0.2, (s * 1.68, 0, 0.1), STEIN, 8, r2=0.18)] + [cyl(0.18, 0.08, (s * 1.68, 0, z), GOLD, 8) for z in (0.75, 1.85, 2.95)]
    r.append(kugel(s * 1.68, 0, 3.33, 0.2, GOLD, 8, 4))
r += [box((3.2, 0.24, 0.08), (0, 0.16, 0.82), LILAH, 0.02), box((3.2, 0.14, 0.12), (0, 0.06, 2.86), LILAH, 0.02)] + [box((0.14, 0.04, 0.04), (x, 0.18, 0.88), CREME, rot=(0, 0, i * 0.4)) for i, x in enumerate((-0.9, -0.6, 0.7))]
r += [prism([(-1.2, 2.96), (1.2, 2.96), (1.2, 3.34), (-1.2, 3.34)], 0.1, (0, 0.02, 0), LILAH, plane='XZ'), box((2.16, 0.05, 0.34), (0, 0.065, 3.15), PAPIER, 0.01)]
r += [cyl(0.5, 0.18, (0, -0.02, 3.78), RINDE, 14, rot=(pi / 2, 0, 0)), cyl(0.44, 0.2, (0, -0.02, 3.78), STIRN, 14, rot=(pi / 2, 0, 0)), cyl(0.27, 0.215, (0, -0.02, 3.78), WM, 12, rot=(pi / 2, 0, 0)), cyl(0.21, 0.23, (0, -0.02, 3.78), STIRN, 12, rot=(pi / 2, 0, 0))]
for s, m in ((1, GRUEN), (-1, ROT)):  # Pfeile neben der Krone
    r += [prism([(0.9 * s, 3.62 + 0.28 * s), (0.9 * s - 0.28, 3.62 - 0.02 * s), (0.9 * s + 0.28, 3.62 - 0.02 * s)][::s], 0.12, (0, 0, 0.05), m, plane='XZ'), box((0.22, 0.12, 0.3), (0.9 * s, 0, 3.65 - 0.14 * s), m)]
for x, y, n in ((1.25, 0.42, 4), (1.0, 0.55, 2)):
    r += [cyl(0.15, 0.07, (x + 0.01 * (i % 2), y, 0.05 + i * 0.08), GOLD, 10) for i in range(n)]
for i in range(3): r.append(cyl(0.13, 0.7, (-1.1 + (i - 1) * 0.27 * (i < 2), 0.5, 0.14 + (0.22 if i == 2 else 0)), RINDE, 8, rot=(pi / 2, 0, 0)))
fertig(r, "KursTafel")

# ================================================================ Karawanen-Markt: vier Wüsten-Stände, jeder mit eigenem Dach (karawane.gd klappt StandDach auf)
# Gestell: Theke z 1.0, Vorderkante y 0.72 (Preis-Schrift), Dach-Ursprung (0, -0.3, 2.45)
ST = [(ORANGE, CREME), (LILA, GELB), (TUERKIS, CREME), (ROT, GOLD)]
for n, (A, B) in enumerate(ST):
    r = []
    if n == 0: r = [drehkoerper(0, 0.2, [(1.2, 0.0), (1.12, 0.85)], lambda k, i: A if (i // 2) % 2 else B, 20, eck=5, tief=0.42)]
    elif n == 1: r = [rohr([(-1.15, 0.2, 0.42), (1.15, 0.2, 0.42)], 0.42, lambda k, i: A, 10)] + [cyl(0.44, 0.1, (x, 0.2, 0.42), GOLD, 10, rot=(0, pi / 2, 0)) for x in (-0.7, 0.7)]
    elif n == 2: r = [box((2.3, 0.9, 0.42), (0, 0.2, 0.21), WM, 0.05), box((2.1, 0.8, 0.42), (0, 0.2, 0.62), WL, 0.05)] + [box((0.6, 0.03, 0.5), (x, 0.66, 0.65), A if x else B) for x in (-0.65, 0.0, 0.65)]
    else: r = [fass_ for x in (-0.85, 0, 0.85) for fass_ in fass(x, 0.2, 0.0, 0.4, 0.85, WM)]
    r += [box((2.4, 1.0, 0.1), (0, 0.2, 0.95), WL, 0.04), box((1.5, 0.06, 0.4), (0, 0.69, 0.5), WL, 0.02)]
    for x in (-1.1, 1.1): r += [rohr([(x, -0.3, 0), (x, -0.3, 2.42)], 0.07, B if n == 3 else WD, 7), rohr([(x, -0.3, 1.8), (x, 0.0, 2.2), (x, 0.4, 2.38)], 0.04, WD, 5), kugel(x, -0.3, 2.45, 0.1, GOLD, 7, 4)]
    fertig(r, "StandGestell%d" % n)
    if n == 0: r = zelt(0, 0.55, 0.0, 1.35, 0.85, 1.15, (A, B), 20) + [kugel(0, 0.55, 1.2, 0.12, GOLD, 7, 4)]
    elif n == 1: r = zelt(0, 0.55, 0.0, 1.35, 0.85, 1.7, (A, A, B), 18, 1, SPITZ) + fahne(0, 0.55, 1.6, 0.6, B, WD, GOLD, 0.5)
    elif n == 2:
        a = [pi * i / 10 for i in range(11)]
        r = [schale([[(-1.35 + 2.7 * k / 9, 0.55 + cos(w) * q, sin(w) * q * 0.75) for w, q in [(x, 0.85) for x in a] + [(x, 0.79) for x in reversed(a)]] for k in range(10)], lambda k, i: A if k % 2 else B, unten=A, oben=A)]
        r += wimpelkette((-1.35, 1.42, 0.0), (1.35, 1.42, 0.0), 0.05, BUNT, 9, 0.18)
    else: r = [schale([kreis(0, 0.55, z, q * 1.4, q * 0.95, 16, 2.4) for q, z in ((1.0, 0.0), (0.7, 0.35), (0.35, 0.58), (0.04, 0.68))], lambda k, i: A if (i // 2) % 2 else CREME)] + [kugel(0, 0.55, 0.72, 0.1, GOLD, 7, 4)] + [kugel(cos(w) * 1.4, 0.55 + sin(w) * 0.95, -0.06, 0.06, GOLD, 5, 3) for w in [i * tau / 8 for i in range(8)]]
    fertig(r, "StandDach%d" % n)
r = [rohr([(-1.95, 0.1 + d, z), (-1.35, 0.1 + d, z)], 0.17, m, 9) for d, z, m in ((-0.18, 0.17, ROT), (0.18, 0.17, TUERKIS), (0, 0.47, GELB))]
fertig(r + [box((1.0, 0.62, 0.05), (0, -0.62, 0.03), ROT, 0.01), box((0.8, 0.42, 0.06), (0, -0.62, 0.03), GELB, 0.01), box((0.4, 0.2, 0.07), (0, -0.62, 0.03), BLAU, 0.01)] + fass(1.6, 0.2, 0, 0.3, 0.7), "StandKisten0")
def krug(x, y, k, m, m2): return [drehkoerper(x, y, [(0.14 * k, 0), (0.3 * k, 0.3 * k), (0.28 * k, 0.55 * k), (0.12 * k, 0.75 * k), (0.17 * k, 0.88 * k)], lambda a, i: m2 if a == 1 else m, 9, oben=TINTE)]
fertig(krug(-1.6, 0.1, 1.0, LEHM, TUERKIS) + krug(-1.75, 0.6, 0.6, LEHMD, CREME) + krug(1.6, 0.2, 0.85, TUERKIS, GELB) + krug(1.75, -0.25, 0.6, LEHM, ROT) + [box((1.0, 0.62, 0.05), (0, -0.62, 0.03), LILA, 0.01), box((0.7, 0.36, 0.06), (0, -0.62, 0.03), GELB, 0.01)], "StandKisten1")
r = [box((1.0, 0.62, 0.05), (0, -0.62, 0.03), TUERKIS, 0.01), box((0.7, 0.36, 0.06), (0, -0.62, 0.03), CREME, 0.01)]
for x, y, m in ((-1.6, 0.1, ORANGE), (-1.7, 0.62, GRUEN), (1.6, 0.0, PINK), (1.65, 0.55, GELB)): r += [drehkoerper(x, y, [(0.2, 0), (0.28, 0.15), (0.25, 0.42), (0.29, 0.5)], CREME, 9), cyl(0.25, 0.22, (x, y, 0.5), m, 9, r2=0.03)]
fertig(r, "StandKisten2")
r = [cyl(0.16, 1.0, (-1.6 + dx, 0.1, z), RINDE, 8, rot=(pi / 2, 0, 0)) for dx, z in ((-0.17, 0.17), (0.17, 0.17), (0, 0.45))] + [cyl(0.13, 1.02, (-1.6 + dx, 0.1, z), STIRN, 8, rot=(pi / 2, 0, 0)) for dx, z in ((-0.17, 0.17), (0.17, 0.17), (0, 0.45))]
fertig(r + [cyl(0.2, 0.26, (1.55, 0.2, 0.13), EISEN, 9), cyl(0.14, 0.2, (1.55, 0.2, 0.36), EISEN, 9), kugel(1.55, 0.2, 0.5, 0.07, EISEN, 6, 4), cyl(0.13, 0.18, (1.8, -0.15, 0.09), GOLD, 9)], "StandKisten3")
# ================================================================ Holzhof: Palisade aus Rundholz, Tor aus Riesenstämmen mit Baumscheibe und Äxten (holzhof.gd: Sägeblatt, Zeiger, Hebel, Kollision)
MOOS = mat("RoofMoos", (0.34, 0.6, 0.26)); MOOSD = mat("RoofMoosDunkel", (0.24, 0.45, 0.22)); SPAN = mat("LehmSpan", (0.9, 0.73, 0.46)); STAHL = mat("IronHell", (0.76, 0.78, 0.82))
HXX, HYY = 4.1, 3.1
rnd = random.Random(5)
r = [drehkoerper(0, 0, [(HXX + 0.12, 0.0), (HXX + 0.08, 0.05)], SPAN, 20, oben=SPAN, eck=12, tief=(HYY + 0.1) / (HXX + 0.1))]
def palisade(a, b):
    n = round(math.dist(a, b) / 0.36)
    for i in range(n + 1):
        x, y = a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n
        h = 0.98 + 0.34 * abs(sin(i * 1.7)) * rnd.uniform(0.6, 1)
        r.append(schale([kreis(x, y, z, q, None, 6, dreh=i) for q, z in ((0.17, 0), (0.16, h), (0.02, h + 0.24))], lambda k, i: STIRN if k == 1 else RINDE))
    for z in (0.42, 0.82): r.append(rohr([(*a, z), (*b, z)], 0.055, SEIL, 5))
palisade((-HXX, -HYY), (HXX, -HYY)); palisade((-HXX, -HYY + 0.36), (-HXX, HYY)); palisade((HXX, -HYY + 0.36), (HXX, HYY)); palisade((-HXX + 0.36, HYY), (-2.1, HYY)); palisade((2.1, HYY), (HXX - 0.36, HYY))
for s in (-1, 1):  # Torstämme mit Wurzelanlauf, Moos und Astgabel
    r += [rohr([(s * 1.78, HYY, 0), (s * 1.76, HYY, 0.35), (s * 1.75, HYY, 2.2), (s * 1.75, HYY, 3.7)], [0.36, 0.25, 0.22, 0.2], RINDE, 8), rohr([(s * 1.8, HYY, 2.35), (s * 2.25, HYY + 0.05, 2.75), (s * 2.35, HYY + 0.05, 3.1)], [0.1, 0.08, 0.05], RINDE, 6)]
    r += [cyl(0.2, 0.05, (s * 1.75, HYY, 3.72), STIRN, 8), kugel(s * 1.78, HYY, 2.55, 0.29, MOOS, 7, 4, 0.5)]
r.append(rohr([(-2.6, HYY, 3.36), (-1, HYY, 3.42), (1, HYY, 3.42), (2.6, HYY, 3.36)], [0.24, 0.27, 0.27, 0.24], RINDE, 9))
for s in (-1, 1): r += [cyl(0.21, 0.04, (s * 2.61, HYY, 3.36), STIRN, 9, rot=(0, pi / 2, 0)), cyl(0.12, 0.05, (s * 2.62, HYY, 3.36), WM, 9, rot=(0, pi / 2, 0))]
for x, q in ((-1.6, 0.34), (-1.1, 0.25), (1.25, 0.3), (1.75, 0.24)): r.append(kugel(x, HYY, 3.62, q, MOOS if q > 0.26 else MOOSD, 7, 4, 0.45))
r += [cyl(0.035, 0.45, (s * 1.2, HYY + 0.12, 3.2), SEIL, 5) for s in (-1, 1)] + [box((2.96, 0.12, 0.76), (0, HYY + 0.12, 2.82), RINDE, 0.05), box((2.72, 0.05, 0.56), (0, HYY + 0.2, 2.82), PAPIER, 0.01)]
AZ = 4.35  # Riesen-Baumscheibe, dahinter zwei gekreuzte Äxte
for q, d, m in ((0.86, 0.3, RINDE), (0.76, 0.34, STIRN), (0.55, 0.36, WM), (0.48, 0.38, STIRN), (0.27, 0.4, WM), (0.2, 0.42, STIRN)): r.append(cyl(q, d, (0, HYY + 0.02, AZ), m, 16, rot=(pi / 2, 0, 0)))
for s in (-1, 1):
    r += [rohr([(-s * 0.85, HYY - 0.16 - 0.06 * s, AZ - 0.72), (s * 1.0, HYY - 0.16 - 0.06 * s, AZ + 0.95)], 0.065, WL, 6)]
    ax = prism([(-0.16, -0.12), (0.16, -0.16), (0.5, -0.36), (0.56, 0.0), (0.5, 0.36), (0.16, 0.16), (-0.16, 0.12)], 0.11, (0, 0, 0), STAHL, plane='XZ', sharp={2, 3, 4})
    ax.scale = (s, 1, 1); bpy.context.view_layer.objects.active = ax; ax.select_set(True); bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if s < 0: ax.data.flip_normals()
    bk.stell([ax], (0, 0, 0)); ax.matrix_world = Matrix.Translation((s * 0.88, HYY - 0.16 - 0.06 * s, AZ + 0.84)) @ Matrix.Rotation(s * 0.3, 4, 'Y'); r.append(ax)
# Stapel-Böcke hinten links
for x in (-3.35, -1.35):
    r.append(rohr([(x, -2.85, 0.14), (x, -0.65, 0.14)], 0.13, WM, 7))
    for y in (-2.8, -0.7): r += [cyl(0.075, 1.35, (x, y, 0.68), WL, 7), ico(0.1, (x, y, 1.38), ROT, 1)]
# Säge-Tisch hinten rechts unter einem halbrunden Moosdach
SX, SY = 2.5, -1.9
r += [box((2.6, 1.0, 0.12), (SX, SY, 0.9), WL, 0.03), rohr([(SX - 1.1, SY - 0.35, 0.0), (SX - 0.9, SY, 0.84), (SX - 1.1, SY + 0.35, 0.0)], 0.07, WD, 6), rohr([(SX + 1.1, SY - 0.35, 0.0), (SX + 0.9, SY, 0.84), (SX + 1.1, SY + 0.35, 0.0)], 0.07, WD, 6),
      kugel(SX, SY - 0.42, 1.12, 0.32, ORANGE, 9, 4, 0.75), box((0.42, 0.28, 0.32), (SX + 0.6, SY + 0.2, 0.62), EISEN, 0.05), drehkoerper(SX - 0.2, SY - 0.8, [(0.5, 0.03), (0.34, 0.25), (0.08, 0.5)], SPAN, 9, oben=SPAN)]
a = [pi * i / 8 for i in range(9)]
r.append(schale([[(SX + cos(w) * q, SY - 1.0 + 1.75 * k / 5, 2.25 + sin(w) * q * 0.55) for w, q in [(x, 1.5 + 0.03 * (k % 2)) for x in a] + [(x, 1.38) for x in reversed(a)]] for k in range(6)], lambda k, i: MOOS if (i + k) % 3 else MOOSD, unten=WL, oben=WL))
for s in (-1, 1): r += [rohr([(SX + s * 1.38, SY - 0.85, 0), (SX + s * 1.38, SY - 0.85, 2.35)], 0.09, RINDE, 7), rohr([(SX + s * 1.38, SY - 0.8, 1.5), (SX + s * 1.38, SY + 0.5, 2.28)], 0.06, WM, 6)]
# Waage vorn rechts mit großem Zifferblatt in Gelb
WX, WY = 2.4, 1.0
r += [cyl(0.95, 0.12, (WX, WY, 0.1), EISEN, 14), cyl(0.86, 0.06, (WX, WY, 0.18), WL, 14), cyl(0.3, 0.07, (WX, WY, 0.19), ORANGE, 10), rohr([(WX + 1.1, WY, 0), (WX + 1.1, WY, 1.9)], [0.13, 0.09], GELB, 8), cyl(0.2, 0.1, (WX + 1.1, WY, 0.05), EISEN, 8)]
r += [cyl(0.5, 0.1, (WX + 1.1, WY + 0.1, 1.85), GELB, 18, rot=(pi / 2, 0, 0)), cyl(0.42, 0.04, (WX + 1.1, WY + 0.16, 1.85), PAPIER, 18, rot=(pi / 2, 0, 0))]
for i in range(7):
    w = math.radians(-120 + i * 40); r.append(box((0.03, 0.02, 0.09), (WX + 1.1 + sin(w) * 0.33, WY + 0.19, 1.85 + cos(w) * 0.33), ROT if i == 6 else EISEN, rot=(0, w, 0)))
# Tafel vorn links: oben rund, mit Moosbogen
TX, TY = -2.7, 1.3
r += [rohr([(TX + s * 0.98, TY, 0), (TX + s * 0.98, TY, 2.45)], 0.1, RINDE, 7) for s in (-1, 1)]
r += [box((2.0, 0.1, 1.45), (TX, TY, 1.75), WD, 0.03), box((1.86, 0.04, 1.31), (TX, TY + 0.06, 1.75), PAPIER, 0.01), rohr([(TX - 1.2, TY, 2.4), (TX - 0.7, TY, 2.68), (TX, TY, 2.8), (TX + 0.7, TY, 2.68), (TX + 1.2, TY, 2.4)], [0.12, 0.19, 0.22, 0.19, 0.12], lambda k, i: MOOS if i % 2 else MOOSD, 8)]
# Hebel-Sockel
PX, PY = -1.0, 2.2
r += [cyl(0.32, 0.72, (PX, PY, 0.36), RINDE, 9, r2=0.27), cyl(0.33, 0.09, (PX, PY, 0.76), EISEN, 9), box((0.09, 0.34, 0.32), (PX - 0.32, PY, 0.95), GRUEN, 0.03), box((0.09, 0.34, 0.32), (PX + 0.32, PY, 0.95), BLAU, 0.03)]
fertig(r, "Holzhof")

# ================================================================ Zeitung: Riesen-Zeitung als Rolldach, Ecksäulen aus Druckbuchstaben (Presse, Theke, Titelseite wie zeitung.gd)
PETROL = mat("WoodPetrol", (0.16, 0.5, 0.55)); PETROLD = mat("WoodPetrolDunkel", (0.11, 0.36, 0.42)); GRAU = mat("PapierGrau", (0.62, 0.6, 0.55))
r = [box((5.0, 3.0, 0.14), (0, 0, 0.07), WL, 0.04)]
for i in range(10): r.append(box((0.455, 0.14, 2.75), (-2.07 + i * 0.46, -1.35, 1.5), PETROL if i % 2 else PETROLD, 0.02))
def letter(x, y, z, b, k, m):  # Setzkasten-Würfel mit Buchstabe
    o = [box((b, b, b), (x, y, z), m, 0.03)]
    T = {"T": [(0, 0.2, 0.52, 0.14, 0), (0, -0.07, 0.15, 0.42, 0)], "I": [(0, 0, 0.15, 0.56, 0)], "Z": [(0, 0.21, 0.52, 0.13, 0), (0, -0.21, 0.52, 0.13, 0), (0, 0, 0.14, 0.5, 0.75)], "E": [(-0.17, 0, 0.14, 0.56, 0), (0.05, 0.21, 0.36, 0.13, 0), (0.03, 0, 0.3, 0.12, 0), (0.05, -0.21, 0.36, 0.13, 0)],
         "U": [(-0.19, 0.03, 0.14, 0.5, 0), (0.19, 0.03, 0.14, 0.5, 0), (0, -0.21, 0.46, 0.14, 0)], "N": [(-0.2, 0, 0.13, 0.56, 0), (0.2, 0, 0.13, 0.56, 0), (0, 0, 0.13, 0.58, -0.65)], "G": [(-0.19, 0, 0.14, 0.5, 0), (0.02, 0.21, 0.44, 0.13, 0), (0.02, -0.21, 0.44, 0.13, 0), (0.2, -0.1, 0.13, 0.26, 0), (0.12, 0, 0.2, 0.11, 0)]}[k]
    for a, c, w, h, q in T: o.append(box((w * b, 0.03, h * b), (x - a * b, y + b / 2 + (0.004 if q else 0), z + c * b), TINTE if m in (CREME, GELB) else CREME, rot=(0, -q, 0)))
    return o
for s in (-1, 1):
    for i, k in enumerate("GNUTIEZ"): r += letter(s * 2.3 + 0.02 * (-1) ** i, 1.25, 0.14 + 0.182 + i * 0.365, 0.36, k, [CREME, ROT, GELB, PETROL, CREME, ORANGE, BLAU][i if s > 0 else 6 - i])
    r.append(cyl(0.12, 2.7, (s * 2.3, -1.35, 1.45), PETROLD, 7))
r += [box((4.9, 0.18, 0.18), (0, 1.25, 2.8), PETROLD, 0.03), box((4.9, 0.18, 0.18), (0, -1.35, 2.85), PETROLD, 0.03)]
# Zeitungs-Dach: Bogen längs, an beiden Seiten aufgerollt
pr = [(-2.35, 3.0), (-2.62, 2.78), (-2.9, 2.86), (-2.95, 3.12), (-2.72, 3.26), (-2.3, 3.22), (-1.7, 3.62), (-0.9, 4.0), (0, 4.14), (0.9, 4.0), (1.7, 3.62), (2.3, 3.22), (2.72, 3.26), (2.95, 3.12), (2.9, 2.86), (2.62, 2.78), (2.35, 3.0)]
v = [(x, y, z) for x, z in pr for y in (-1.75, 1.62)]; n = len(pr)
o = netz(v, [(i * 2, i * 2 + 2, i * 2 + 3, i * 2 + 1) for i in range(n - 1)], [PAPIER] * (n - 1)); sm = o.modifiers.new("s", "SOLIDIFY"); sm.thickness = 0.09; sm.offset = 0
bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier="s"); r.append(o)
def aufdach(x, y, b, t, m, d=0.03):  # flaches Stück auf dem Dachbogen
    for (x0, z0), (x1, z1) in zip(pr[5:12], pr[6:12]):
        if x0 <= x <= x1:
            f = (x - x0) / (x1 - x0); w = math.atan2(z1 - z0, x1 - x0)
            return box((b, t, d), (x - sin(w) * 0.05, y, z0 + (z1 - z0) * f + cos(w) * 0.05), m, 0, rot=(0, -w, 0))
for x in (-2.0, -1.3, -0.45, 0.45, 1.3, 2.0): r.append(aufdach(x, -1.25, 0.6, 0.32, TINTE))  # Kopfzeile
for x in (-2.0, -1.3): r += [aufdach(x, y, 0.55, 0.09, GRAU) for y in (-0.8, -0.5, -0.2, 0.1, 0.4, 0.7, 1.0)]
for x in (1.3, 2.0): r += [aufdach(x, y, 0.55, 0.09, GRAU) for y in (0.1, 0.4, 0.7, 1.0)]
r += [aufdach(-0.45, 0.1, 0.84, 1.3, PETROL), aufdach(0.45, 0.1, 0.84, 1.3, PETROL), aufdach(1.65, -0.5, 0.5, 0.5, ROT), aufdach(-0.45, 0.25, 0.3, 0.8, GRUEN, 0.05), aufdach(0.4, -0.1, 0.36, 0.36, GELB, 0.05)]
r += [prism([(-2.25, 2.88), (2.25, 2.88), (1.7, 3.5), (0.9, 3.88), (0, 4.02), (-0.9, 3.88), (-1.7, 3.5)], 0.1, (0, y, 0), PETROL, plane='XZ') for y in (1.2, -1.4)]
r += [box((2.96, 0.1, 0.5), (0, 1.37, 3.2), ROT, 0.03), box((2.78, 0.05, 0.38), (0, 1.43, 3.2), PAPIER, 0.01), cyl(0.3, 0.12, (0, 1.32, 3.7), GOLD, 12, rot=(pi / 2, 0, 0)), cyl(0.24, 0.14, (0, 1.32, 3.7), PAPIER, 12, rot=(pi / 2, 0, 0)), box((0.035, 0.05, 0.19), (0.05, 1.38, 3.76), TINTE, rot=(0, 0.6, 0)), box((0.035, 0.052, 0.13), (-0.045, 1.38, 3.73), TINTE, rot=(0, -1.0, 0))]
# Druckerpresse (x = 1.35): Platte und Rad sind eigene Teile
r += [box((1.5, 1.0, 0.75), (1.35, -0.45, 0.52), ROT, 0.06), box((1.2, 0.8, 0.05), (1.35, -0.45, 0.91), EISEN)] + [rohr([(x, -0.45, 0.5), (x, -0.45, 2.3)], 0.11, GOLD, 8) for x in (0.7, 2.0)] + [box((1.62, 0.36, 0.28), (1.35, -0.45, 2.24), ROT, 0.08), box((1.2, 0.2, 0.1), (1.35, -0.45, 1.72), EISEN, 0.02)]
r += fass(0.28, -0.95, 0.14, 0.2, 0.36) + [cyl(0.13, 0.22, (0.28, -0.95, 0.6), TINTE, 8)]
# Theke als liegende Zeitungsrolle, Zeitungsstapel darauf
r += [box((1.7, 0.6, 0.95), (-1.3, 0.75, 0.61), CREME, 0.1), box((1.85, 0.75, 0.08), (-1.3, 0.75, 1.12), PETROLD, 0.02)] + [box((0.06, 0.62, 0.97), (-1.3 + s * 0.6, 0.75, 0.61), ROT) for s in (-1, 1)] + [box((0.9, 0.02, 0.05), (-1.3, 1.055, 0.85 - i * 0.14), GRAU) for i in range(5)]
for i in range(3): r += [box((0.4, 0.3, 0.14 + i * 0.05), (-1.85 + i * 0.52, 0.72, 1.23 + i * 0.025), PAPIER, 0.01), box((0.3, 0.03, 0.03), (-1.85 + i * 0.52, 0.72, 1.31 + i * 0.05), TINTE)]
r += [box((2.0, 0.1, 1.78), (-1.05, -1.16, 1.75), ROT, 0.03), box((1.84, 0.04, 1.64), (-1.05, -1.09, 1.75), PAPIER)]
fertig(r, "ZeitungsHaus")

# ================================================================ Badehaus: Dampfbad mit türkisen Kuppeln, weißen Säulen und Rundbögen (badehaus.gd: Dusche x -1.2, Zuber x 1.3, Rauch bei (-1.95, -1.1, 4.1))
PUTZ = mat("StonePutz", (0.95, 0.91, 0.83)); KACHEL = mat("StoneKachel", (0.16, 0.62, 0.68)); KACHELD = mat("StoneKachelDunkel", (0.1, 0.44, 0.55)); KACHELH = mat("StoneKachelHell", (0.55, 0.85, 0.84)); NASS = mat("Badewasser", (0.35, 0.78, 0.9)); SCHAUM = mat("Schaum", (0.97, 0.98, 1.0))
r = [box((5.0, 3.6, 0.13), (0, 0, 0.065), PUTZ, 0.03)]
for i in range(8):
    for k in range(6):
        if (i + k) % 2: r.append(box((0.6, 0.57, 0.035), (-2.13 + i * 0.608, -1.45 + k * 0.58, 0.143), KACHELH))
r += [box((4.8, 0.26, 2.62), (0, -1.62, 1.44), PUTZ, 0.03), box((0.26, 2.3, 2.62), (-2.33, -0.55, 1.44), PUTZ, 0.03)]
for i in range(12): r.append(box((0.39, 0.03, 0.39), (-2.0 + i * 0.4, -1.48, 0.36 + 0.4 * (i % 2)), KACHEL if i % 3 else KACHELD, 0.01))
def saeule(x, y): return [cyl(0.12, 2.0, (x, y, 1.2), PUTZ, 9), cyl(0.19, 0.22, (x, y, 0.27), KACHEL, 9, r2=0.15), cyl(0.13, 0.2, (x, y, 2.18), GOLD, 9, r2=0.2)]
for x, y in ((-2.35, 1.55), (0.15, 1.55), (2.35, 1.55), (2.35, -1.55)): r += saeule(x, y)
for x0, x1 in ((-2.35, 0.15), (0.15, 2.35)):  # flache Bögen zwischen den Säulen
    m, h = (x0 + x1) / 2, (x1 - x0) / 2; n = 8; q = h - 0.1
    for i in range(n):
        a, b = pi * i / n, pi * (i + 1) / n
        r.append(prism([(m + cos(a) * q, 2.2 + sin(a) * 0.3), (m + cos(a) * h if i else m + h, 2.62), (m + cos(b) * h, 2.62), (m + cos(b) * q, 2.2 + sin(b) * 0.3)], 0.24, (0, 1.55, 0), PUTZ, plane='XZ'))
r += [box((5.2, 3.8, 0.26), (0, 0, 2.86), PUTZ, 0.05), box((5.3, 3.9, 0.08), (0, 0, 2.74), KACHELD, 0.02)]
for i in range(9):
    r.append(prism([(-0.17, 0), (0.17, 0), (0, 0.2)], 0.04, (-2.28 + i * 0.57, 1.9, 2.8), KACHEL, plane='XZ'))
def dom(x, y, a, h, st=3):
    o = [drehkoerper(x, y, [(a * 1.06, 2.97), (a * 1.06, 3.12), (a, 3.16), (a, 3.3)], lambda k, i: GOLD if k == 1 else PUTZ, 20),
         drehkoerper(x, y, [(a * s, 3.3 + t * h) for s, t in ((1.0, 0), (1.05, 0.14), (1.0, 0.32), (0.86, 0.5), (0.62, 0.68), (0.34, 0.82), (0.12, 0.92), (0.04, 1.0))], lambda k, i: KACHELH if k == 1 else (KACHEL if (i // 2) % 2 else KACHELD), 20)]
    return o + [kugel(x, y, 3.3 + h + 0.1, 0.13, GOLD, 8, 4), cyl(0.05, 0.4, (x, y, 3.3 + h + 0.3), GOLD, 6, r2=0.0)]
r += dom(0.75, -0.1, 1.55, 1.75) + dom(-1.6, 0.85, 0.65, 0.85)
for k in range(5):  # leuchtende Bullaugen in der großen Kuppel
    w = pi / 2 + (k - 2) * 0.62; r.append(cyl(0.2, 0.14, (0.75 + cos(w) * 1.6, -0.1 + sin(w) * 1.6, 3.66), GOLD, 8, rot=(pi / 2, 0, w - pi / 2))); r.append(cyl(0.14, 0.16, (0.75 + cos(w) * 1.61, -0.1 + sin(w) * 1.61, 3.66), LICHT, 8, rot=(pi / 2, 0, w - pi / 2)))
# Dusche: halbhohe Kachelwand, Kupferkessel oben, Brause
r += [box((0.2, 2.4, 1.36), (0.12, -0.3, 0.84), PUTZ, 0.04), box((0.24, 2.44, 0.1), (0.12, -0.3, 1.5), KACHEL, 0.03), drehkoerper(-1.2, -1.0, [(0.3, 1.98), (0.42, 2.1), (0.42, 2.5), (0.3, 2.66)], KUPFER, 10, unten=KUPFER, oben=KUPFER), cyl(0.44, 0.05, (-1.2, -1.0, 2.3), GOLD, 10)]
r += [cyl(0.05, 0.75, (-1.2, -0.62, 2.2), GOLD, 6, (pi / 2, 0, 0)), cyl(0.05, 0.24, (-1.2, -0.27, 2.12), GOLD, 6), cyl(0.2, 0.14, (-1.2, -0.27, 1.94), GOLD, 9, r2=0.06), cyl(0.03, 2.2, (-1.15, 0.92, 2.2), GOLD, 6, (0, pi / 2, 0)), box((1.5, 1.4, 0.035), (-1.2, -0.3, 0.175), KACHEL, 0.01)]
# Ofen mit Kessel hinten links, Schornstein mit Hut
r += [drehkoerper(-1.95, -1.1, [(0.36, 0.13), (0.38, 0.5), (0.3, 0.86)], STEIND, 8, oben=STEIND), box((0.28, 0.08, 0.26), (-1.95, -0.76, 0.42), GLUT, 0.04), drehkoerper(-1.95, -1.1, [(0.2, 0.86), (0.3, 1.0), (0.3, 1.3), (0.12, 1.5)], KUPFER, 9), cyl(0.09, 2.6, (-1.95, -1.1, 2.7), KUPFER, 8), cyl(0.15, 0.12, (-1.95, -1.1, 3.98), KACHELD, 8)]
# Zuber mit Schaum, Tritt
r += [drehkoerper(1.3, -0.2, [(0.82, 0.16), (0.98, 0.35), (1.0, 0.72), (0.92, 0.88), (0.82, 0.88)], lambda k, i: GOLD if k == 2 else (KACHEL if i % 2 else KACHELD), 16), cyl(0.86, 0.04, (1.3, -0.2, 0.86), NASS, 16)]
for i in range(9):
    a = i * 0.72; r.append(ico(0.09 + 0.05 * (i % 3), (1.3 + cos(a) * 0.62, -0.2 + sin(a) * 0.62, 0.92), SCHAUM, 1, (1, 1, 0.6)))
r += [box((0.6, 0.34, 0.22), (1.3, 1.0, 0.26), PUTZ, 0.05), box((0.5, 0.3, 0.1), (1.3, 0.72, 0.43), KACHEL, 0.02)]
# Bank mit Handtüchern, Bademantel (Seifen liegen bei x 1.12..1.64, z 0.74)
r += [box((1.0, 0.4, 0.1), (0.95, -1.28, 0.59), KACHELH, 0.03), box((0.12, 0.34, 0.42), (0.58, -1.28, 0.35), PUTZ, 0.03), box((0.12, 0.34, 0.42), (1.32, -1.28, 0.35), PUTZ, 0.03)]
for i, m in enumerate((PINK, CREME, GELB)): r.append(rohr([(0.58, -1.32 + 0.0, 0.74 + i * 0.15), (0.92, -1.32, 0.74 + i * 0.15)], 0.085, m, 7))
r += [box((0.36, 0.1, 0.72), (1.9, -1.42, 1.35), PINK, 0.05), box((0.12, 0.09, 0.45), (1.68, -1.42, 1.45), PINK, 0.04), box((0.12, 0.09, 0.45), (2.12, -1.42, 1.45), PINK, 0.04)]
r += [box((1.96, 0.12, 0.5), (0, 1.68, 2.62), GOLD, 0.05), box((1.78, 0.05, 0.36), (0, 1.735, 2.62), PAPIER, 0.01)]
fertig(r, "Badehaus")

# ================================================================ Leuchtturm: geschwungener Fuß, rot-weiße Spirale, türkise Haube (leuchtturm.gd LAMPE z 13.8, Tür, Tank)
prof = [(1.72, 1.2), (1.6, 1.9), (1.5, 2.8), (1.38, 3.9), (1.27, 5.0), (1.18, 6.1), (1.11, 7.2), (1.06, 8.3), (1.02, 9.4), (1.0, 10.5), (1.02, 11.5), (1.12, 12.4)]
r = [schale([kreis(0, 0, z, q, None, 16, dreh=k * tau / 16 * 0.85) for k, (q, z) in enumerate(prof)], lambda k, i: ROT if (i // 4) % 2 else CREME)]
for k in range(3):  # Klippe aus Felsen
    n = 9 - k * 2
    for i in range(n):
        w = i / n * tau + k; q = 1.75 - k * 0.12
        if k < 3 and abs(math.atan2(sin(w - pi / 2), cos(w - pi / 2))) < 0.5: continue
        r.append(ico(0.55 - k * 0.08, (cos(w) * q, sin(w) * q, 0.3 + k * 0.42), STEIND if (i + k) % 3 else STEIN, 1, (1, 1, 0.85)))
r += [cyl(1.85, 1.2, (0, 0, 0.6), STEIND, 12, r2=1.72), cyl(1.74, 0.14, (0, 0, 1.24), CREME, 14)]
z = 12.5
r += [drehkoerper(0, 0, [(1.12, z - 0.15), (1.7, z + 0.02), (1.76, z + 0.1), (1.76, z + 0.18)], KACHELD, 14, oben=WL)]
for i in range(12): w = i * pi / 6; r.append(cyl(0.045, 0.85, (cos(w) * 1.62, sin(w) * 1.62, z + 0.58), CREME, 5))
for q in (0.62, 1.0): r.append(schale([kreis(0, 0, z + q + d, e, None, 14) for d, e in ((-0.05, 1.62), (0, 1.68), (0.05, 1.62), (0, 1.57), (-0.05, 1.62))], CREME))
r += [cyl(0.85, 0.45, (0, 0, z + 0.4), KACHELD, 10)] + [cyl(0.05, 1.5, (cos(i * pi / 3 + 0.2) * 0.82, sin(i * pi / 3 + 0.2) * 0.82, z + 1.35), EISEN, 6) for i in range(6)]
r += [drehkoerper(0, 0, [(1.0, z + 2.06), (1.22, z + 2.12), (1.18, z + 2.25), (1.08, z + 2.6), (0.8, z + 2.95), (0.42, z + 3.2), (0.12, z + 3.4), (0.05, z + 3.7)], lambda k, i: GOLD if k == 1 else (KACHEL if i % 2 else KACHELD), 14, unten=KACHELD), ico(0.2, (0, 0, z + 3.75), GOLD, 1), cyl(0.03, 0.7, (0, 0, z + 4.1), GOLD, 5)]
r += [rohr([(-0.46, 1.62, 1.2), (-0.46, 1.62, 2.4)] + bogenpfad(0, 1.62, 2.4, 0.46, pi, 0, 6) + [(0.46, 1.62, 1.2)], 0.11, STEIN, 6), box((0.8, 0.14, 1.3), (0, 1.62, 1.85), PETROL, 0.02), cyl(0.4, 0.14, (0, 1.62, 2.42), PETROL, 12, rot=(pi / 2, 0, 0)), ico(0.06, (0.26, 1.73, 1.85), GOLD), cyl(0.14, 0.06, (0, 1.69, 2.45), LICHT, 8, rot=(pi / 2, 0, 0))]
r += [box((1.3 + 0.12 * i, 0.8 + 0.4 * i, h), (0, 2.0 + 0.1 * i, zz), STEIN, 0.05) for i, (h, zz) in enumerate(((0.3, 1.05), (0.3, 0.75), (0.55, 0.3)))]
r += [box((1.9, 0.14, 0.44), (0, 1.55, 3.05), PETROLD, 0.04), box((0.12, 0.3, 0.12), (0.6, 1.4, 3.05), PETROLD), box((0.12, 0.3, 0.12), (-0.6, 1.4, 3.05), PETROLD)]
for zz, rr in ((4.9, 1.28), (7.8, 1.08), (10.7, 1.0)): r += [cyl(0.36, 0.2, (0, rr - 0.02, zz), GOLD, 10, rot=(pi / 2, 0, 0)), cyl(0.27, 0.1, (0, rr + 0.06, zz), LICHT, 10, rot=(pi / 2, 0, 0))]
r += fass(1.45, 1.75, 0.0, 0.42, 0.95) + [cyl(0.34, 0.03, (1.45, 1.75, 0.96), TINTE, 10), rohr([(1.3, 1.6, 0.9), (1.25, 1.45, 1.3), (1.1, 1.3, 1.6)], 0.05, KUPFER, 6)]
fertig(r, "Leuchtturm")

# ================================================================ Luftschiff-Hafen: runde Plattform mit Zielscheibe, Leuchtpoller, Ankermast mit Fesselballon (Schiff schwebt ab Höhe 7)
r = [drehkoerper(0, 0, [(3.35, 0.0), (3.4, 0.22), (3.3, 0.3)], STEIND, 24, oben=WL)]
for q, h, m in ((3.0, 0.312, BLAU), (2.5, 0.324, CREME), (2.0, 0.336, BLAU), (1.45, 0.348, CREME)): r.append(schale([kreis(0, 0, h, q, None, 24), kreis(0, 0, h, 0.02, None, 24)], m))
r += [box((0.34, 1.9, 0.03), (s * 0.55, 0, 0.352), ORANGE) for s in (-1, 1)] + [box((0.9, 0.34, 0.03), (0, 0, 0.352), ORANGE)]
for k in range(4):
    w = k * tau / 4 + tau / 8; x, y = cos(w) * 3.05, sin(w) * 3.05
    r += [rohr([(x, y, 0.25), (x, y, 1.05)], [0.16, 0.1], GELB, 8), cyl(0.2, 0.08, (x, y, 1.08), EISEN, 8), kugel(x, y, 1.28, 0.19, mat("LampeRot", (1.0, 0.35, 0.25), emit=(1.0, 0.22, 0.12)), 8, 4), cyl(0.12, 0.05, (x, y, 1.5), EISEN, 8)]
r += wimpelkette((2.16, -2.16, 1.0), (2.16, 2.16, 1.0), 0.25, BUNT, 9, 0.2, SEIL) + wimpelkette((-2.16, 2.16, 1.0), (-2.16, -2.16, 1.0), 0.25, BUNT, 9, 0.2, SEIL)
# Mast hinten: drei Beine, Ausguck-Korb, Windsack
MX, MY = 1.0, -2.75
for k in range(3): w = k * tau / 3 + 0.5; r.append(rohr([(MX + cos(w) * 0.45, MY + sin(w) * 0.42, 0.25), (MX + cos(w) * 0.12, MY + sin(w) * 0.12, 5.2)], [0.09, 0.06], ROT, 6))
for z_ in (1.3, 2.5, 3.6): r.append(schale([kreis(MX, MY, z_ + d, 0.45 - z_ * 0.065, None, 3, dreh=0.5) for d in (-0.05, 0.05)], CREME))
r += [drehkoerper(MX, MY, [(0.2, 5.0), (0.42, 5.2), (0.46, 5.55)], WM, 10, oben=WD), cyl(0.05, 1.2, (MX, MY, 6.0), EISEN, 6), kugel(MX, MY, 6.62, 0.12, GOLD, 7, 4)]
r += [box((0.62, 0.4, 0.5), (-1.0, -2.75, 0.55), WL, 0.06), box((0.4, 0.4, 0.36), (-1.55, -2.55, 0.48), LEDERH, 0.06), cyl(0.05, 0.42, (-1.55, -2.55, 0.68), LEDER, 6, rot=(0, pi / 2, 0))]
fertig(r, "HafenPad")
fertig([rohr([(0.0, 0, 0), (0.45, 0, -0.02), (0.9, 0, -0.08), (1.35, 0, -0.18)], [0.2, 0.17, 0.13, 0.09], lambda k, i: ORANGE if k % 2 == 0 else CREME, 9, zu=False), schale([kreis(0, 0, z_, 0.06, None, 6) for z_ in (-0.1, 0.1)], EISEN)], "HafenWindsack")
# Fesselballon: Ursprung am Seilfuß (hallen.gd lässt ihn schweben)
b = [drehkoerper(0, 0, [(0.22, 2.75), (0.55, 3.2), (0.85, 3.75), (0.92, 4.2), (0.75, 4.65), (0.4, 4.95), (0.05, 5.05)], lambda k, i: GOLD if k == 0 else BUNT[(i // 2) % 6], 12), cyl(0.012, 2.1, (0, 0, 1.05), SEIL, 4), drehkoerper(0, 0, [(0.2, 2.1), (0.28, 2.4)], mat("KorbHell", (0.8, 0.6, 0.32)), 8, unten=WM), cyl(0.3, 0.06, (0, 0, 2.42), WM, 8)]
b += [cyl(0.012, 0.42, (sx * 0.2, sy * 0.2, 2.62), SEIL, 4) for sx in (-1, 1) for sy in (-1, 1)] + [kugel(cos(k * 1.57) * 0.3, sin(k * 1.57) * 0.3, 2.25, 0.08, STIRN, 6, 3) for k in range(4)]
fertig(b, "HafenBallon")

# ================================================================ Waschbach: geschwungener Bach mit Findlingen, Steg, Waschzuber mit Seifenschaum, Wäscheleine dahinter (Wasser 8.6 x 1.5 bleibt)
WASSER = mat("WaterBlue", (0.35, 0.7, 0.9)); UFER = mat("LehmUfer", (0.8, 0.68, 0.46))
def band(y, h, a, m, lang):  # welliger Streifen entlang x
    p = [(-lang + 2 * lang * i / 14) for i in range(15)]
    v = [(x, y(x) + s * a(x), h) for x in p for s in (-1, 1)]
    return netz(v, [(i * 2, i * 2 + 2, i * 2 + 3, i * 2 + 1) for i in range(14)], [m] * 14)
wy = lambda x: 0.22 * sin(x * 0.9)
r = [band(wy, 0.035, lambda x: 1.22 * (1 - (abs(x) / 4.75) ** 6) ** 0.5 + 0.02, UFER, 4.6), band(wy, 0.08, lambda x: 0.8 * (1 - (abs(x) / 4.5) ** 6) ** 0.5 + 0.02, WASSER, 4.35)]
rnd = random.Random(3)
for i in range(16):
    x = -4.2 + (i // 2) * 1.2 + rnd.uniform(-0.2, 0.2); s = 1 if i % 2 else -1
    if abs(x) < 1.35: continue
    r.append(ico(rnd.uniform(0.2, 0.42), (x, wy(x) + s * 1.0, 0.08), STEIN if i % 3 else STEIND, 1, (1.2, 1.0, 0.65)))
    if i % 3 == 0: r += [cyl(0.03, 0.75, (x + 0.3 + d, wy(x) + s * 0.95, 0.4), LAUBD, 4) for d in (0, 0.12)] + [cyl(0.055, 0.22, (x + 0.3, wy(x) + s * 0.95, 0.75), LEDER, 6)]
for i in range(5): r.append(box((0.42, 2.7, 0.08), (-0.92 + i * 0.46, 0, 0.31 + 0.012 * (i % 2)), ROT if i % 2 else CREME, 0.02))  # Steg
for x in (-1.1, 1.1): r += [cyl(0.1, 0.62, (x, y, 0.28), WD, 7) for y in (-1.25, 1.25)] + [kugel(x, y, 0.62, 0.12, GOLD, 7, 4) for y in (-1.25, 1.25)]
# Zuber mit Waschbrett
r += [drehkoerper(2.35, 1.1, [(0.36, 0.04), (0.46, 0.4), (0.46, 0.46)], lambda k, i: TUERKIS if i % 2 else WL, 12), cyl(0.43, 0.04, (2.35, 1.1, 0.4), SCHAUM, 10)] + [ico(q, (2.35 + x, 1.1 + y, 0.46), SCHAUM, 1) for x, y, q in ((0.1, 0.1, 0.18), (-0.18, 0.05, 0.15), (0.05, -0.18, 0.14), (0.3, 0.2, 0.1))]
wb_ = [box((0.42, 0.06, 0.85), (0, 0, 0.42), WL, 0.02), box((0.32, 0.08, 0.5), (0, 0.0, 0.42), EISEN, 0.01)] + [box((0.32, 0.11, 0.035), (0, 0, 0.22 + i * 0.1), PAPIER) for i in range(5)]
for o in wb_: o.matrix_world = Matrix.Translation((2.35, 0.95, 0.2)) @ Matrix.Rotation(0.35, 4, 'X') @ o.matrix_world
r += wb_
# Wäscheleine hinten
LY = -1.38
for x in (-4.1, 0.0, 4.1): r += [rohr([(x, LY, 0), (x, LY, 2.1)], [0.09, 0.06], WM, 6), cyl(0.05, 0.6, (x, LY, 2.05), WM, 6, rot=(pi / 2, 0, 0)), kugel(x, LY, 2.16, 0.09, GOLD, 6, 4)]
def tuch(x, z, form, m): return prism([(x + a, z + c) for a, c in form], 0.04, (0, LY, 0), m, plane='XZ')
HEMD = [(-0.16, -0.62), (0.16, -0.62), (0.18, 0.0), (-0.18, 0.0)]
for s in (-1, 1):
    r.append(rohr([(0, LY, 2.02), (s * 1.0, LY, 1.92), (s * 2.05, LY, 1.88), (s * 3.1, LY, 1.92), (s * 4.1, LY, 2.02)], 0.018, SEIL, 4))
for x, m, k in ((-3.5, ROT, 0), (-2.75, CREME, 1), (-2.0, BLAU, 2), (-1.2, GELB, 0), (-0.55, PINK, 3), (0.6, GRUEN, 2), (1.3, ORANGE, 0), (2.1, CREME, 1), (2.9, LILA, 0), (3.55, TUERKIS, 3)):
    if k == 0: r += [tuch(x, 1.9, HEMD, m), tuch(x, 1.9, [(-0.36, -0.3), (-0.2, -0.36), (-0.17, 0.0), (-0.2, 0.0)], m), tuch(x, 1.9, [(0.2, -0.36), (0.36, -0.3), (0.2, 0.0), (0.17, 0.0)], m)]
    elif k == 1: r += [tuch(x, 1.88, [(-0.32, -0.75), (0.32, -0.75), (0.32, 0.0), (-0.32, 0.0)], m)] + [box((0.6, 0.05, 0.07), (x, LY, 1.3 + q * 0.2), TUERKIS) for q in (0, 1)]
    elif k == 2: r += [tuch(x, 1.9, [(-0.2, -0.2), (0.2, -0.2), (0.18, 0.0), (-0.18, 0.0)], m), tuch(x, 1.9, [(-0.22, -0.72), (-0.05, -0.72), (0.0, -0.2), (-0.2, -0.2)], m), tuch(x, 1.9, [(0.05, -0.72), (0.22, -0.72), (0.2, -0.2), (0.0, -0.2)], m)]
    else: r += [tuch(x + d, 1.92, [(-0.07, -0.42), (0.16, -0.42), (0.16, -0.28), (0.07, -0.26), (0.07, 0.0), (-0.07, 0.0)], m) for d in (-0.14, 0.14)]
fertig(r, "Waschbach")

# ================================================================ Wunder-Garten: Blütenbogen als Eingang (der Garten selbst bleibt, art/wunder.py)
r = [rohr([(-1.35, 3.05, 0), (-1.38, 3.05, 1.3)] + bogenpfad(0, 3.05, 1.5, 1.38, pi - 0.05, 0.05, 9, 1.05) + [(1.38, 3.05, 1.3), (1.35, 3.05, 0)], 0.1, WM, 6)]
for i in range(19):
    w = -0.55 + i * (pi + 1.1) / 18; q = 1.42
    x, z_ = (cos(w) * q, 1.5 + sin(w) * q * 1.05) if 0 <= w <= pi else ((1.4 if w < 0 else -1.4), 1.5 - (abs(w) if w < 0 else w - pi) * 2.2)
    r.append(kugel(x, 3.05 + 0.07 * (-1) ** i, z_, 0.24 + 0.05 * (i % 3), LAUB if i % 2 else LAUBD, 6, 3))
    m = [PINK, GELB, LILA, CREME, ORANGE][i % 5]
    for d in (-1, 1): r += [cyl(0.14, 0.06, (x + 0.08 * d, 3.05 + d * 0.27, z_ + 0.05 * d), m, 5, rot=(pi / 2, 0, 0)), cyl(0.055, 0.1, (x + 0.08 * d, 3.05 + d * 0.27, z_ + 0.05 * d), GELB if m != GELB else ORANGE, 5, rot=(pi / 2, 0, 0))]
stern = []
for i in range(10): w = pi / 2 + i * pi / 5; stern.append((cos(w) * (0.42 if i % 2 == 0 else 0.19), 3.3 + sin(w) * (0.42 if i % 2 == 0 else 0.19)))
r += [prism([(0, 3.3), stern[i], stern[(i + 1) % 10]], 0.16, (0, 3.05, 0), GOLD, plane='XZ') for i in range(10)]
fertig(r, "WunderTor")

# ================================================================ Affen-Flohmarkt: Tisch aus Kram, darüber ein schiefer Riesen-Flickenschirm (flohmarkt.gd STAND, Auslage z 0.86)
r = [box((3.0, 0.22, 0.06), (0, -0.36 + i * 0.24, 0.8), WL if i % 2 else WM, 0.02) for i in range(4)]
r += fass(-1.15, 0.0, 0, 0.34, 0.77) + [box((0.62, 0.5, 0.36), (1.15, 0, 0.18), LEDERH, 0.06), box((0.56, 0.46, 0.38), (1.18, 0, 0.56), TUERKIS, 0.06), box((0.1, 0.52, 0.38), (1.15, 0, 0.18), GOLD, 0.02)]
FL = [ROT, GELB, BLAU, GRUEN, LILA, CREME]
for i in range(6):
    h = 0.42 + 0.08 * (i % 3); r += [box((0.38, 0.05, h), (-0.95 + i * 0.38, 0.5, 0.835 - h / 2), FL[i], 0.02), box((0.38, 0.58, 0.02), (-0.95 + i * 0.38, 0.22, 0.845), FL[i]), box((0.14, 0.02, 0.14), (-0.95 + i * 0.38, 0.535, 0.62), FL[(i + 2) % 6], rot=(0, 0.5, 0))]
r += [box((1.86, 0.06, 0.5), (0, 0.69, 0.24), WD, 0.04), box((1.72, 0.05, 0.38), (0, 0.725, 0.24), PAPIER, 0.01)] + [box((0.08, 0.25, 0.08), (s * 0.75, 0.56, 0.24), WD) for s in (-1, 1)]
u = [rohr([(-1.6, -0.75, 0), (-0.75, -0.72, 1.7), (-0.35, -0.25, 2.75)], [0.09, 0.075, 0.06], RINDE, 7)]
sch = [schale([kreis(0, 0, z_, q * 2.0, q * 1.45, 16) for q, z_ in ((1.0, 0.0), (0.82, 0.24), (0.55, 0.47), (0.28, 0.6), (0.03, 0.68))], lambda k, i: FL[(i // 2 + (k == 1) * 2 + (k == 2) * 5) % 6]), kugel(0, 0, 0.74, 0.13, GOLD, 7, 4)]
for i in range(16):
    w = (i + 0.5) / 16 * tau; r_ = [(cos(w + d) * 2.0, sin(w + d) * 1.45, 0) for d in (-0.19, 0.19)]
    sch.append(netz([r_[0], (cos(w) * 2.0, sin(w) * 1.45, -0.26), r_[1]], [(0, 1, 2)], [FL[(i // 2 + 3) % 6]]))
for o in sch: o.matrix_world = Matrix.Translation((-0.05, 0.02, 2.35)) @ Matrix.Rotation(0.1, 4, 'Y') @ Matrix.Rotation(-0.1, 4, 'X') @ o.matrix_world
r += u + sch + [cyl(0.06, 2.45, (1.55, -0.72, 1.22), RINDE, 7)]
# ein alter Wecker, Stiefel mit Blume
r += [cyl(0.17, 0.09, (-1.62, 0.35, 0.2), ROT, 10, rot=(pi / 2, 0, 0)), cyl(0.13, 0.11, (-1.62, 0.35, 0.2), CREME, 10, rot=(pi / 2, 0, 0)), box((0.02, 0.13, 0.1), (-1.62, 0.35, 0.23), TINTE)] + [ico(0.06, (-1.62 + s * 0.1, 0.35, 0.38), GOLD) for s in (-1, 1)]
fertig(r, "FlohStand")
r = [prism([(-1.02, 0), (1.02, 0), (1.05, 1.2), (0.98, 2.3), (-0.98, 2.3), (-1.05, 1.2)], 0.05, (0, -0.16, 0), TUERKIS, plane='XZ')] + [rohr([(s * 0.99, 0, 0), (s * 1.03, 0, 1.2), (s * 0.98, 0, 2.3)], 0.09, KACHELD, 6) for s in (-1, 1)] + [box((1.92, 0.34, 0.05), (0, 0, z_), WL, 0.01) for z_ in (0.3, 0.92, 1.54)]
r += [rohr([(-1.2, 0, 2.28), (-0.6, 0, 2.36), (0, 0, 2.4), (0.6, 0, 2.36), (1.2, 0, 2.28)], [0.1, 0.14, 0.15, 0.14, 0.1], GELB, 7), prism([(-0.72, 0.0), (0.72, 0.0), (0.66, 0.36), (-0.66, 0.36)], 0.06, (0, 0.12, 2.35), PAPIER, plane='XZ'), box((1.5, 0.04, 0.42), (0, 0.075, 2.53), PINK, 0.03)]
fertig(r, "KramRegal")

# ================================================================ Holz-Laster: runde Haube, bauchiges Fahrerhaus, Kotflügel (laster.gd: Räder, Sitz, Ladung, Kollision wie bisher)
LACK = mat("LackOrange", (0.95, 0.47, 0.13)); LACK2 = mat("LackCreme", (0.99, 0.9, 0.68)); LACKD = mat("LackDunkel", (0.75, 0.3, 0.09)); SCHEIN = mat("Scheinwerfer", (1.0, 0.95, 0.7), emit=(1.0, 0.9, 0.6)); RUECK = mat("RuecklichtRot", (0.8, 0.12, 0.1), emit=(0.7, 0.05, 0.03))
r = [box((1.7, 7.5, 0.3), (0, 0.1, 0.78), EISEN, 0.06)]
for i in range(6): r.append(box((0.42, 4.5, 0.14), (-1.05 + i * 0.42, -1.55, 1.01), WL if i % 2 else WM, 0.03))
for s in (-1, 1):
    r.append(box((0.12, 4.6, 0.3), (s * 1.27, -1.55, 1.12), LACK, 0.05))
    r += [rohr([(s * 1.27, y, 1.1), (s * 1.3, y, 2.45)], [0.08, 0.06], WD, 6) for y in (-3.6, -2.3, -1.0, 0.3)] + [ico(0.1, (s * 1.3, y, 2.5), GELB, 1) for y in (-3.6, -2.3, -1.0, 0.3)]
r.append(prism([(-1.34, 1.1), (1.34, 1.1), (1.34, 2.2), (0.9, 2.65), (-0.9, 2.65), (-1.34, 2.2)], 0.12, (0, 0.78, 0), LACKD, plane='XZ'))
r += [cyl(0.5, 0.06, (0, 0.7, 1.95), STIRN, 14, rot=(pi / 2, 0, 0)), cyl(0.36, 0.08, (0, 0.7, 1.95), WM, 12, rot=(pi / 2, 0, 0)), cyl(0.28, 0.1, (0, 0.7, 1.95), STIRN, 12, rot=(pi / 2, 0, 0))]
C0, C1 = 1.05, 3.0; CM = (C0 + C1) / 2
r.append(box((2.5, C1 - C0, 0.1), (0, CM, 0.98), EISEN))
for s in (-1, 1):  # Türen, unten bauchig
    r.append(prism([(C0, 1.02), (C1, 1.02), (C1, 1.95), (C1 - 0.12, 2.07), (C0 + 0.12, 2.07), (C0, 1.95)], 0.12, (s * 1.28, 0, 0), LACK, plane='YZ'))
    r += [box((0.04, C1 - C0 - 0.1, 0.16), (s * 1.35, CM, 1.45), LACK2, 0.01), box((0.06, 0.34, 0.07), (s * 1.38, CM - 0.4, 1.85), GOLD, 0.02), rohr([(s * 1.3, C1 + 0.02, 1.95), (s * 1.24, C1 - 0.2, 3.0), (s * 1.14, C1 - 0.34, 3.5)], 0.065, LACK2, 6), rohr([(s * 1.3, C0 + 0.02, 1.95), (s * 1.27, C0 + 0.06, 3.0), (s * 1.14, C0 + 0.12, 3.5)], 0.065, LACK2, 6), kugel(s * 1.52, C1 + 0.05, 2.35, 0.13, EISEN, 7, 4, 1.3), box((0.24, 0.04, 0.04), (s * 1.4, C1 + 0.03, 2.3), EISEN)]
r += [box((2.6, 0.12, 2.42), (0, C0, 2.2), LACK, 0.05), box((1.1, 0.14, 0.6), (0, C0, 2.8), LACK2, 0.06), box((2.6, 0.12, 0.95), (0, C1, 1.45), LACK, 0.03), box((2.4, 0.5, 0.2), (0, C1 - 0.3, 1.98), EISEN, 0.05)]
r.append(schale([kreis(0, CM - 0.05, z_, a * 1.42, a * 1.2, 20, 4.5) for a, z_ in ((0.96, 3.48), (1.0, 3.55), (0.96, 3.68), (0.8, 3.8), (0.4, 3.87))], lambda k, i: LACK if k == 0 else LACK2, unten=LACK2, oben=LACK2))
r += [cyl(0.12, 0.16, (x, C1 + 0.0, 3.92), SCHEIN, 9, rot=(pi / 2, 0, 0)) for x in (-0.5, 0, 0.5)] + [cyl(0.15, 0.12, (x, C1 - 0.05, 3.92), EISEN, 9, rot=(pi / 2, 0, 0)) for x in (-0.5, 0, 0.5)]
for x in (-0.55, 0.55): r += [box((0.85, 0.55, 0.18), (x, C0 + 0.45, 1.5), LEDER, 0.06), box((0.85, 0.16, 0.8), (x, C0 + 0.15, 1.9), LEDER, 0.06)]
r += [cyl(0.05, 0.5, (-0.55, C1 - 0.4, 2.1), EISEN, 6, rot=(0.6, 0, 0)), cyl(0.26, 0.06, (-0.55, C1 - 0.55, 2.3), EISEN, 12, rot=(0.6, 0, 0))]
def haube(y, a, h): return [(-a, y, 1.0), (-a, y, h - 0.42), (-a * 0.88, y, h - 0.15), (-a * 0.5, y, h), (a * 0.5, y, h), (a * 0.88, y, h - 0.15), (a, y, h - 0.42), (a, y, 1.0)]
r.append(schale([haube(y, a, h) for y, a, h in ((3.0, 0.98, 2.06), (3.4, 0.98, 2.08), (3.8, 0.94, 2.0), (4.02, 0.85, 1.86))], lambda k, i: LACK2 if i == 3 else LACK, unten=LACK, oben=EISEN))
r += [box((0.1, 0.08, 0.72), (-0.6 + i * 0.2, 4.05, 1.4), LACK2, 0.02) for i in range(7)] + [cyl(0.13, 0.1, (0, 4.08, 1.72), GOLD, 8, rot=(pi / 2, 0, 0))]
for s in (-1, 1):
    r += [kugel(s * 0.98, 3.92, 1.72, 0.25, LACK, 9, 5), cyl(0.2, 0.1, (s * 0.98, 4.12, 1.72), SCHEIN, 10, rot=(pi / 2, 0, 0)), box((0.24, 0.06, 0.16), (s * 1.0, -3.82, 1.0), RUECK, 0.02)]
    for y0, y1 in ((3.35, 3.35), (1.8 * -1 - 0.0, -2.9)):  # runde Kotflügel über den Rädern
        a = [(y0 + cos(w) * 0.76, 0.6 + sin(w) * 0.74) for w in [i * pi / 2 / 5 for i in range(6)]] + [(y1 + cos(w) * 0.76, 0.6 + sin(w) * 0.74) for w in [pi / 2 + i * pi / 2 / 5 for i in range(6)]]
        a = [p for k, p in enumerate(a) if k == 0 or math.dist(p, a[k - 1]) > 0.01]
        i0 = [(y, z_ - 0.0) for y, z_ in [((y0 + y1) / 2 + (p[0] - (y0 + y1) / 2) * 0.93, 0.6 + (p[1] - 0.6) * 0.9) for p in a]]
        for (p, q, p2, q2) in zip(a, a[1:], i0, i0[1:]): r.append(prism([p2, p, q, q2], 0.46, (s * 1.24, 0, 0), LACKD if y0 < 0 else LACK, plane='YZ'))
r += [rohr([(-1.35, 4.05, 0.78), (-1.0, 4.2, 0.78), (1.0, 4.2, 0.78), (1.35, 4.05, 0.78)], 0.15, EISEN, 8), box((2.4, 0.18, 0.2), (0, -3.88, 0.8), EISEN, 0.05)]
r += [rohr([(1.12, 0.9, 1.1), (1.12, 0.9, 3.7), (1.12, 0.75, 3.95)], [0.09, 0.09, 0.11], KUPFER, 8), cyl(0.3, 1.0, (-1.15, 0.45, 0.72), KUPFER, 10, rot=(pi / 2, 0, 0))]
fertig(r, "Laster")
fertig([cyl(0.55, 0.36, (0, 0, 0), mat("Gummi", (0.14, 0.14, 0.15)), 14, rot=(0, pi / 2, 0)), cyl(0.46, 0.42, (0, 0, 0), mat("Gummi", (0.14, 0.14, 0.15)), 14, rot=(0, pi / 2, 0)), cyl(0.33, 0.44, (0, 0, 0), LACK2, 10, rot=(0, pi / 2, 0)), cyl(0.12, 0.5, (0, 0, 0), GOLD, 8, rot=(0, pi / 2, 0))] + [box((0.46, 0.07, 0.07), (0, sin(i * tau / 5) * 0.22, cos(i * tau / 5) * 0.22), LACK) for i in range(5)], "LasterRad")
# Parkplatz: Boden-Balken links und rechts, hinten ein Prellbock mit Zapfsäule daneben (steht fest, auch wenn der Laster weg ist)
r = [rohr([(s * 1.72, -3.9, 0.1), (s * 1.72, 3.6, 0.1)], 0.13, lambda k, i: GELB, 7) for s in (-1, 1)] + [cyl(0.137, 0.5, (s * 1.72, -3.2 + k * 1.3, 0.1), TINTE, 7, rot=(pi / 2, 0, 0)) for s in (-1, 1) for k in range(6)]
fertig(r, "LasterPlatz")
export(os.path.join(D, "..", "models", "handel.glb"), list(P.values()))
if len(sys.argv) > 2:  # Vorschau
    for n in (sys.argv[2:] if sys.argv[2] != "alle" else P):
        render_icon(os.path.join(sys.argv[1], n + ".png"), [P[k] for k in n.split("+")], 520, cam_dir=(0.6, 1.6, 0.42))
print("OK handel")
