# Update 149: die kleinen Orte am Lagerfeuer-Platz, jeder mit eigener Form und Farbe (Radio, Post, Kartentisch, Tafeln, Truhe ...).
# Vorderseite = Blender +Y (Godot -Z), Ursprung am Boden; bewegliche Teile sind eigene Objekte (Ursprung = Drehpunkt).
# Aufruf: python art/platz.py [Vorschau-Ordner Name ...] -> models/platz.glb
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rund_kit import *
reset()
D = os.path.dirname(os.path.abspath(__file__))
WL = mat("WoodLight", (0.78, 0.56, 0.33)); WM = mat("WoodMid", (0.62, 0.41, 0.23)); WD = mat("WoodDark", (0.52, 0.35, 0.21)); RINDE = mat("BarkLog", (0.62, 0.43, 0.28)); STIRN = mat("StirnholzEnd", (0.9, 0.72, 0.45))
STEIN = mat("StoneLight", (0.72, 0.69, 0.62)); STEIND = mat("StoneDark", (0.46, 0.45, 0.45)); EISEN = mat("IronDark", (0.27, 0.27, 0.31)); GOLD = mat("GoldKnauf", (1.0, 0.76, 0.24)); KUPFER = mat("KupferRohr", (0.85, 0.47, 0.27))
PAPIER = mat("Papier", (0.96, 0.9, 0.74)); PAPIERD = mat("PapierRand", (0.82, 0.68, 0.44)); TINTE = mat("Tinte", (0.17, 0.14, 0.13)); WEISS = mat("Weiss", (0.97, 0.96, 0.92))
ROT = mat("StoffRot", (0.86, 0.23, 0.18)); ORANGE = mat("StoffOrange", (0.96, 0.52, 0.14)); GELB = mat("StoffGelb", (1.0, 0.79, 0.22)); CREME = mat("StoffCreme", (0.98, 0.92, 0.76)); GRUEN = mat("StoffGruen", (0.3, 0.64, 0.32)); BLAU = mat("StoffBlau", (0.2, 0.47, 0.8)); LILA = mat("StoffLila", (0.55, 0.31, 0.68)); TUERKIS = mat("StoffTuerkis", (0.13, 0.65, 0.64)); PINK = mat("StoffPink", (0.93, 0.42, 0.56))
HBLAU = mat("WoodBlau", (0.2, 0.44, 0.72)); HBLAUD = mat("WoodBlauDunkel", (0.13, 0.3, 0.52)); HLILA = mat("WoodNacht", (0.3, 0.25, 0.56)); HLILAD = mat("WoodNachtDunkel", (0.2, 0.16, 0.4)); HROT = mat("WoodRot", (0.8, 0.24, 0.18))
LAUB = mat("LeafGreen", (0.36, 0.64, 0.26)); LAUBD = mat("LeafDark", (0.22, 0.46, 0.22)); LICHT = mat("Laternenlicht", (1.0, 0.8, 0.42), emit=(1.0, 0.66, 0.28)); LEDER = mat("Leder", (0.64, 0.4, 0.22)); SEIL = mat("Strick", (0.82, 0.68, 0.44))
FLACH = (pi / 2, 0, 0)
P = {}


def fertig(teile, name, origin=(0, 0, 0)):
    o = farben_in_ecken(join(teile, name, origin))
    print("%-16s %5d Dreiecke, %d Stoffe" % (name, sum(len(p.vertices) - 2 for p in o.data.polygons), len(o.data.materials)))
    P[name] = o


# ================================================================ Radio: rundes Kirchen-Radio mit großem Trichter auf einem Baumstumpf (Boxen pumpen: Mitte (±0.27, 0.24, 0.98))
r = [drehkoerper(0, 0, [(0.72, 0.0), (0.56, 0.2), (0.52, 0.66)], RINDE, 10), cyl(0.54, 0.08, (0, 0, 0.7), STIRN, 10), cyl(0.34, 0.09, (0, 0, 0.7), WM, 10), cyl(0.26, 0.1, (0, 0, 0.7), STIRN, 10)]
for i in range(5): w = i * tau / 5 + 0.3; r.append(rohr([(cos(w) * 0.42, sin(w) * 0.42, 0.3), (cos(w) * 0.72, sin(w) * 0.72, 0.1), (cos(w) * 0.92, sin(w) * 0.92, 0.0)], [0.16, 0.12, 0.04], RINDE, 6))
fertig(r, "Stumpf")
um = [(-0.55, 0.75), (0.55, 0.75), (0.55, 1.3)] + [(cos(pi * i / 8) * 0.55, 1.3 + sin(pi * i / 8) * 0.45) for i in range(1, 8)] + [(-0.55, 1.3)]
r = [prism(um, 0.42, (0, 0, 0), HROT, 0.04, plane='XZ'), prism([(x * 0.86, 1.22 + (z - 1.22) * 0.86) for x, z in um], 0.05, (0, 0.21, 0), CREME, plane='XZ')]
r += [cyl(0.2, 0.04, (0, 0.245, 1.42), GOLD, 14, rot=FLACH), cyl(0.165, 0.05, (0, 0.247, 1.42), LICHT, 14, rot=FLACH), box((0.02, 0.06, 0.14), (0.04, 0.25, 1.47), TINTE, rot=(0, 0.5, 0)), box((0.94, 0.03, 0.03), (0, 0.24, 1.2), GOLD), cyl(0.05, 0.08, (0.4, 0.24, 1.32), GOLD, 8, rot=FLACH), cyl(0.05, 0.08, (-0.4, 0.24, 1.32), GOLD, 8, rot=FLACH)]
r += [rohr([(0, -0.05, 1.7), (0, -0.12, 2.0), (0.02, -0.02, 2.2), (0.04, 0.2, 2.32), (0.06, 0.45, 2.42), (0.07, 0.6, 2.47), (0.075, 0.66, 2.49)], [0.05, 0.06, 0.09, 0.17, 0.32, 0.52, 0.6], lambda k, i: GOLD if (i % 2) else ORANGE, 12, zu=False)]
r += [rohr([(0.35, -0.1, 1.6), (0.55, -0.16, 2.2)], 0.02, EISEN, 5), ico(0.045, (0.55, -0.16, 2.22), ROT)]
fertig(r, "Radio")
for s, nm in ((-1, "RadioBoxL"), (1, "RadioBoxR")): fertig([cyl(0.18, 0.05, (0.27 * s, 0.24, 0.98), TINTE, 12, rot=FLACH), cyl(0.13, 0.06, (0.27 * s, 0.245, 0.98), HROT, 12, rot=FLACH), cyl(0.06, 0.08, (0.27 * s, 0.25, 0.98), GOLD, 10, rot=FLACH)], nm, (0.27 * s, 0.24, 0.98))

# ================================================================ Post: großer gelber Briefkasten mit Tukan obendrauf und Riesen-Brief
def tonne(b, h0, h1, y0, y1, m): return prism([(-b, h0), (b, h0), (b, h1)] + [(cos(pi * i / 8) * b, h1 + sin(pi * i / 8) * b) for i in range(1, 8)] + [(-b, h1)], y1 - y0, (0, (y0 + y1) / 2, 0), m, 0.03, plane='XZ')
r = [rohr([(0, 0, 0), (0.03, 0, 0.5), (0, 0, 0.9)], [0.13, 0.09, 0.1], WM, 7), cyl(0.3, 0.12, (0, 0, 0.06), STEIN, 8, r2=0.2), tonne(0.38, 0.86, 1.22, -0.36, 0.34, GELB), tonne(0.41, 0.84, 1.22, 0.3, 0.38, ORANGE), tonne(0.41, 0.84, 1.22, -0.38, -0.3, ORANGE)]
r += [box((0.46, 0.04, 0.08), (0, 0.39, 1.36), TINTE, 0.01), box((0.5, 0.03, 0.34), (0, 0.39, 1.08), WEISS, 0.01), prism([(-0.25, 1.24), (0.25, 1.24), (0, 1.05)], 0.02, (0, 0.415, 0), PAPIERD, plane='XZ'), cyl(0.055, 0.04, (0, 0.425, 1.06), ROT, 8, rot=FLACH)]
r += [cyl(0.03, 0.5, (0.46, -0.05, 1.32), EISEN, 5), box((0.04, 0.3, 0.2), (0.46, 0.08, 1.5), ROT, 0.02), rohr([(0.1, 0.0, 1.58), (0.1, 0.0, 1.66)], 0.02, ORANGE, 4)]
SCHW = mat("FederSchwarz", (0.1, 0.1, 0.14))
r += [kugel(0, -0.05, 1.78, 0.17, SCHW, 9, 5, 1.3), kugel(0, 0.06, 1.8, 0.12, WEISS, 8, 5, 1.1), kugel(0, 0.0, 1.98, 0.14, SCHW, 9, 5), rohr([(0, 0.1, 1.99), (0, 0.26, 2.02), (0, 0.42, 1.97), (0, 0.5, 1.88)], [0.07, 0.085, 0.07, 0.02], lambda k, i: ROT if k == 2 else ORANGE, 7), prism([(-0.36, 1.62), (-0.14, 1.72), (-0.16, 1.86)], 0.14, (0, 0, 0), SCHW, plane='YZ')]
for s in (-1, 1): r += [cyl(0.05, 0.03, (s * 0.125, 0.05, 2.0), BLAU, 7, rot=(0, pi / 2, 0)), cyl(0.025, 0.045, (s * 0.128, 0.05, 2.0), TINTE, 6, rot=(0, pi / 2, 0)), kugel(s * 0.15, -0.08, 1.78, 0.1, SCHW, 7, 4, 1.4, tief=1.3)]
fertig(r, "Briefkasten")

# ================================================================ Kartentisch: runder Tisch auf Wurzelstock, Zonen als Hügel-Insel, Kompassrose und Fernrohr (Schrift bei z 0.96 vorn)
SEE = mat("StoffSee", (0.24, 0.6, 0.78)); HU = [mat("LeafWiese", (0.5, 0.74, 0.34)), mat("LeafWald", (0.33, 0.6, 0.28)), mat("LeafTief", (0.22, 0.46, 0.27)), mat("LehmBerg", (0.62, 0.5, 0.36)), STEIN]
r = [rohr([(0, 0, 0), (0, 0, 0.35), (0, 0, 0.92)], [0.5, 0.3, 0.5], RINDE, 9)]
for i in range(6): w = i * tau / 6 + 0.5; r.append(rohr([(cos(w) * 0.3, sin(w) * 0.3, 0.35), (cos(w) * 0.62, sin(w) * 0.62, 0.12), (cos(w) * 0.95, sin(w) * 0.95, 0.0)], [0.16, 0.12, 0.04], RINDE, 6))
r += [drehkoerper(0, 0, [(1.24, 0.88), (1.34, 0.93), (1.34, 1.03), (1.24, 1.06)], lambda k, i: WM if k != 1 else (HBLAU if i % 2 else HBLAUD), 24, unten=WD, oben=SEE)]
r += [box((1.1, 0.1, 0.24), (0, 1.3, 0.96), WL, 0.02), box((1.0, 0.06, 0.18), (0, 1.33, 0.96), PAPIER, 0.01)]
rnd = random.Random(2)
for i in range(5):
    rr = 1.12 - i * 0.2; zz = 1.055 + i * 0.05
    r.append(schale([[(cos(w / 16 * tau) * q * (1 + 0.05 * sin(w * 2.1 + i)), sin(w / 16 * tau) * q * (1 + 0.05 * sin(w * 2.1 + i)), h) for w in range(16)] for q, h in ((rr, zz - 0.02), (rr - 0.05, zz + 0.05))], HU[i], oben=HU[i]))
for i in range(12):
    w = i * tau / 12 + 0.2; q = 0.98 if i % 2 else 0.78; r.append(cyl(0.06, 0.16, (cos(w) * q, sin(w) * q, 1.18 + (0.05 if i % 2 == 0 else 0)), LAUBD if i % 3 else LAUB, 5, r2=0.0))
r += [cyl(0.12, 0.08, (0, 0, 1.31), WL, 8), prism([(-0.13, 0), (0.13, 0), (0, 0.14)], 0.16, (0, 0, 1.35), ROT, plane='XZ'), cyl(0.018, 0.34, (0.1, 0, 1.5), WD, 5), netz([(0.1, 0, 1.66), (0.1, 0, 1.52), (0.32, 0.03, 1.59)], [(0, 1, 2)], [ROT])]
fertig(r, "Kartentisch")

# ================================================================ Team-Brett: blaues Wappenschild mit Seilrand, Fähnchen und Paddeln (Zettel x -0.93.. in 0.62-Schritten, z 1.6; Titel z 2.25)
form = [(-1.42, 0.92), (1.42, 0.92), (1.42, 2.3)] + [(cos(pi * i / 8) * 1.42, 2.3 + sin(pi * i / 8) * 0.5) for i in range(1, 8)] + [(-1.42, 2.3)]
r = [prism(form, 0.12, (0, 0, 0), HBLAU, 0.02, plane='XZ')] + [cyl(0.12, 2.5, (s * 1.2, -0.12, 1.25), HBLAUD, 7) for s in (-1, 1)]
r.append(rohr([(x, 0.03, z) for x, z in form] + [(form[0][0], 0.03, form[0][1])], 0.055, SEIL, 6))
for i in range(4):
    x = -0.93 + i * 0.62; m = (ROT, GELB, GRUEN, LILA)[i]
    r += [prism([(x - 0.29, 2.03), (x - 0.29, 1.1), (x, 0.98), (x + 0.29, 1.1), (x + 0.29, 2.03)][::-1], 0.03, (0, 0.065, 0), m, plane='XZ'), box((0.5, 0.03, 0.8), (x, 0.08, 1.58), PAPIER, 0.0), ico(0.04, (x, 0.1, 1.99), GOLD)]
r += [box((2.05, 0.05, 0.36), (0, 0.07, 2.27), PAPIER, 0.02)]
r += [prism([(0, 2.98), *[(cos(pi / 2 + i * pi / 5) * (0.24 if i % 2 == 0 else 0.11), 2.98 + sin(pi / 2 + i * pi / 5) * (0.24 if i % 2 == 0 else 0.11)) for i in (k, k + 1)]], 0.12, (0, 0, 0), GOLD, plane='XZ') for k in range(10)]
for s in (-1, 1): r += [rohr([(s * 1.35, -0.1, 0.35), (s * 0.55, -0.1, 3.0)], 0.04, WL, 6), prism([(-0.13, -0.3), (0.13, -0.3), (0.16, 0.1), (0, 0.26), (-0.16, 0.1)], 0.06, (0, 0, 0), ORANGE, plane='XZ')]; r[-1].matrix_world = Matrix.Translation((s * 0.5, -0.1, 3.12)) @ Matrix.Rotation(-s * 0.3, 4, 'Y')
fertig(r, "TeamBrett")

# ================================================================ Lesepult: dickes Buch auf einem Pilz-Hocker, Riesen-Feder im Tintenfass
r = [drehkoerper(0, 0, [(0.36, 0.0), (0.24, 0.12), (0.18, 0.5), (0.2, 0.95), (0.3, 1.08)], lambda k, i: WM if i % 2 else WL, 10, unten=WD, oben=WD)] + [rohr([(cos(w) * 0.2, sin(w) * 0.2, 0.2), (cos(w) * 0.42, sin(w) * 0.42, 0.03)], [0.09, 0.04], WD, 5) for w in (0.7, 2.3, 3.9, 5.5)]
buch = [box((0.94, 0.64, 0.06), (0, 0, -0.02), LILA, 0.02), box((0.05, 0.66, 0.08), (0, 0, -0.02), GOLD, 0.01)]
for s in (-1, 1):
    a = [(0.0, 0.02), (0.1, 0.09), (0.24, 0.1), (0.43, 0.05), (0.43, 0.0), (0.0, 0.0)]
    buch.append(prism([(s * x, z) for x, z in a][::(-1 if s > 0 else 1)], 0.56, (0, 0, 0), PAPIER, plane='XZ'))
buch += [box((0.04, 0.12, 0.012), (0.2, -0.33, 0.05), ROT)]
for o in buch: o.matrix_world = Matrix.Translation((0, 0, 1.14)) @ Matrix.Rotation(-0.35, 4, 'X') @ o.matrix_world
r += buch
r += [drehkoerper(0.42, -0.3, [(0.1, 0.98), (0.14, 1.05), (0.13, 1.18), (0.07, 1.24), (0.08, 1.28)], TINTE, 8, unten=TINTE), rohr([(0.2, -0.1, 0.98), (0.42, -0.3, 1.0)], 0.05, WD, 5)]
r += [rohr([(0.42, -0.3, 1.2), (0.5, -0.36, 1.6), (0.64, -0.4, 2.05)], 0.02, WEISS, 4), netz([(0.46, -0.33, 1.42), (0.62, -0.38, 1.5), (0.8, -0.4, 1.85), (0.74, -0.42, 2.2), (0.5, -0.38, 1.95), (0.42, -0.34, 1.65)], [(0, 1, 2, 3, 4, 5)], [TUERKIS])]
fertig(r, "Lesepult")

# ================================================================ Ritz-Tafel: Riesen-Baumscheibe auf Wurzeln (12 Plaketten x ±1.32, z 1.25..2.25 auf y 0.08; Kopf-Schild z 2.72)
def scheibe(q, m, y1): return prism([(cos(i / 22 * tau) * 2.05 * q * (1 + 0.02 * sin(i * 2.3)), 1.82 + sin(i / 22 * tau) * 1.42 * q) for i in range(22)], 0.2 + y1 * 2, (0, 0, 0), m, plane='XZ')
r = [scheibe(1.0, RINDE, -0.04), scheibe(0.94, STIRN, -0.025), scheibe(0.8, WL, -0.02), scheibe(0.765, STIRN, -0.0175), scheibe(0.55, WL, -0.015), scheibe(0.52, STIRN, -0.0125)]
for s in (-1, 1): r += [rohr([(s * 0.9, -0.0, 0.75), (s * 1.25, 0.0, 0.3), (s * 1.75, 0.08, 0.0)], [0.22, 0.18, 0.08], RINDE, 7), rohr([(s * 1.0, 0.0, 0.6), (s * 1.0, -0.2, 0.2), (s * 0.95, -0.45, 0.0)], [0.16, 0.12, 0.05], RINDE, 6)]
r += [kugel(-1.5, 0.02, 2.88, 0.26, LAUB, 7, 4, 0.5), kugel(-1.15, 0.02, 3.08, 0.2, LAUBD, 7, 4, 0.5), rohr([(1.5, 0, 2.7), (1.8, 0, 3.0), (1.95, 0, 3.3)], [0.09, 0.07, 0.04], RINDE, 6)] + [blatt((1.93, 0, 3.25), d, 0.4, 0.22, m, 0.3, 2) for d, m in (((1, 0.4, 0.5), LAUB), ((-0.6, 0.5, 0.9), LAUBD), ((0.2, -0.5, 1), LAUB))]
r += [box((1.8, 0.05, 0.44), (0, 0.095, 2.72), WD, 0.03), box((1.62, 0.05, 0.32), (0, 0.115, 2.72), PAPIER, 0.01), prism([(0, 3.18), (-0.24, 3.42), (-0.2, 3.58), (-0.08, 3.6), (0, 3.5), (0.08, 3.6), (0.2, 3.58), (0.24, 3.42)][::-1], 0.16, (0, 0, 0), ROT, plane='XZ')]
fertig(r, "RitzTafel")

# ================================================================ Schaukasten (Nacht-Sammlung): Nachtblau mit Zwiebeldach, Mond und Sternen (Innenmaße, Glas und Fächer wie bisher)
r = []
for x in (-0.75, 0.75):
    for y in (-0.3, 0.3): r += [rohr([(x, y, 0), (x, y, 0.25), (x, y, 0.8)], [0.05, 0.085, 0.06], HLILAD, 7), ico(0.08, (x, y, 0.07), GOLD)]
r += [box((1.74, 0.78, 0.1), (0, 0, 0.84), HLILA, 0.03), box((1.7, 0.75, 0.08), (0, 0, 1.94), HLILA, 0.02), box((1.7, 0.06, 1.1), (0, -0.35, 1.39), HLILAD), box((0.09, 0.76, 1.1), (-0.81, 0, 1.39), HLILA, 0.02), box((0.09, 0.76, 1.1), (0.81, 0, 1.39), HLILA, 0.02), box((1.56, 0.6, 0.05), (0, 0, 1.38), WL), box((1.5, 0.55, 0.04), (0, 0, 0.9), LAUBD)]
r += [box((1.5, 0.06, 0.22), (0, 0.38, 2.0), HLILAD, 0.02), box((1.36, 0.05, 0.17), (0, 0.4, 2.0), PAPIER, 0.0), schale([kreis(0, 0, 2.08 + t * 0.72, 0.98 * s, 0.52 * s, 16, 2 + 5 * max(0, s - 0.4)) for s, t in ((0.97, 0.0), (1.0, 0.05), (0.82, 0.25), (0.5, 0.48), (0.22, 0.72), (0.05, 1.0))], lambda k, i: HLILA if (i // 2) % 2 else HLILAD, unten=HLILAD)]
mond = [(cos(w) * 0.24, sin(w) * 0.24) for w in [0.9 + i * (tau - 1.8) / 10 for i in range(11)]]; innen = [(0.1 + cos(w) * 0.17, sin(w) * 0.17) for w in [1.15 + i * (tau - 2.3) / 10 for i in range(11)]]
for i in range(10): r.append(prism([innen[i], mond[i], mond[i + 1], innen[i + 1]][::-1], 0.08, (0, 0, 3.02), LICHT, plane='XZ'))
r += [ico(0.05, p, LICHT, 1) for p in ((-0.5, 0.38, 2.3), (0.45, 0.4, 2.28), (0.12, 0.36, 2.42), (-0.2, 0.44, 2.2))]
fertig(r, "Schaukasten")

# ================================================================ Tipps-Pult: Fliegenpilz-Schirm über dem Buch, Laterne rechts (Lesebrett z 1.12, Licht (0.58, -0.42, 1.55))
r = [drehkoerper(0, 0, [(0.42, 0.0), (0.3, 0.12), (0.12, 0.3), (0.1, 0.9), (0.2, 1.04)], WL, 9, oben=WD), box((0.74, 0.54, 0.05), (0, 0, 1.12), WM, 0.02, rot=(-0.35, 0, 0)), box((0.74, 0.04, 0.05), (0, 0.255, 1.06), WD, 0.01, rot=(-0.35, 0, 0))]
r += [rohr([(0, -0.55, 0), (0.02, -0.52, 0.6), (0, -0.46, 1.4), (0, -0.32, 2.05)], [0.19, 0.13, 0.11, 0.14], CREME, 9), schale([kreis(0, -0.2, 1.95 + h, q * 0.95, q * 0.75, 16) for q, h in ((0.2, 0.06), (0.95, 0.0), (1.02, 0.08), (0.92, 0.28), (0.66, 0.46), (0.34, 0.56), (0.05, 0.59))], lambda k, i: CREME if k == 0 else ROT)]
for a, q, k in ((1.2, 0.72, 0.13), (2.2, 0.62, 0.11), (0.3, 0.74, 0.1), (3.3, 0.7, 0.12), (4.6, 0.6, 0.12), (1.7, 0.28, 0.12), (5.6, 0.45, 0.1)):
    r.append(ico(k, (cos(a) * q * 0.95, -0.2 + sin(a) * q * 0.75, 1.95 + 0.59 * (1 - q * q) ** 0.5 + 0.02), WEISS, 1, (1, 1, 0.45)))
r += [rohr([(0.05, -0.48, 1.62), (0.35, -0.44, 1.78), (0.58, -0.42, 1.74)], 0.025, EISEN, 5), cyl(0.1, 0.18, (0.58, -0.42, 1.55), LICHT, 6), cyl(0.13, 0.08, (0.58, -0.42, 1.68), EISEN, 6, r2=0.03), cyl(0.12, 0.03, (0.58, -0.42, 1.45), EISEN, 6)]
fertig(r, "TbPult")

# ================================================================ Auftragsbrett: entrolltes Riesen-Pergament zwischen zwei Rollstäben, Zettel mit Siegel
r = [cyl(0.12, 3.0, (s * 1.22, -0.12, 1.5), WM, 7) for s in (-1, 1)] + [rohr([(-1.45, 0, z), (1.45, 0, z)], 0.17, PAPIERD, 9) for z in (0.95, 2.72)] + [kugel(s * 1.5, 0, z, 0.15, HROT, 8, 4) for s in (-1, 1) for z in (0.95, 2.72)] + [cyl(0.2, 0.06, (s * 1.4, 0, z), GOLD, 9, rot=(0, pi / 2, 0)) for s in (-1, 1) for z in (0.95, 2.72)]
v = [(x, y, z) for z, y in ((0.95, 0.16), (1.2, 0.07), (1.8, 0.05), (2.45, 0.07), (2.72, 0.16)) for x in (1.28, -1.28)]
r += [netz(v, [(i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2) for i in range(4)], [PAPIER] * 4), box((2.5, 0.06, 1.7), (0, -0.02, 1.83), PAPIERD)]
for i, (x, z, q, m) in enumerate(((-0.8, 2.1, 0.08, CREME), (0.0, 2.14, -0.05, GELB), (0.8, 2.08, 0.06, CREME), (-0.42, 1.45, -0.04, GELB), (0.45, 1.44, 0.07, CREME))):
    r += [box((0.54, 0.03, 0.58), (x, 0.1, z), m, 0, rot=(0, q, 0)), box((0.36, 0.035, 0.05), (x, 0.11, z + 0.14), TINTE), box((0.4, 0.035, 0.035), (x, 0.11, z + 0.03), TINTE), box((0.26, 0.035, 0.035), (x + 0.05, 0.11, z - 0.07), TINTE), cyl(0.08, 0.05, (x - 0.14, 0.12, z - 0.17), ROT, 9, rot=FLACH), ico(0.04, (x, 0.13, z + 0.26), GOLD)]
r += [prism([(-0.13, 3.42), (-0.08, 3.12), (0.08, 3.12), (0.13, 3.42)], 0.14, (0, 0, 0), HROT, plane='XZ'), kugel(0, 0, 3.0, 0.09, HROT, 7, 4), cyl(0.3, 0.1, (0, -0.06, 3.22), GOLD, 14, rot=FLACH), rohr([(1.22, -0.05, 2.95), (1.5, 0.1, 2.98)], 0.03, EISEN, 5), drehkoerper(1.5, 0.12, [(0.13, 2.68), (0.1, 2.76), (0.07, 2.9), (0.02, 2.94)], GOLD, 8)]
fertig(r, "Brett")

# ================================================================ Kreidetafel „Feierabend": Schiefertafel mit rundem Kopf, Lichterkette und Marshmallow-Spieß (Fläche wie bisher, 0.12 geneigt)
SCHIEFER = mat("Schiefertafel", (0.14, 0.18, 0.2))
def neig(o): o.matrix_world = Matrix.Translation((0, 0.2, 1.25)) @ Matrix.Rotation(0.12, 4, 'X') @ o.matrix_world; return o
kopf = [(-0.7, -0.52), (0.7, -0.52), (0.7, 0.42)] + [(cos(pi * i / 8) * 0.7, 0.42 + sin(pi * i / 8) * 0.34) for i in range(1, 8)] + [(-0.7, 0.42)]
r = [neig(prism(kopf, 0.08, (0, 0, 0), GRUEN, plane='XZ')), neig(prism([(x * 0.9, 0.02 + (z - 0.02) * 0.9) for x, z in kopf], 0.05, (0, 0.04, 0), SCHIEFER, plane='XZ'))]
r += [rohr([(s * 0.72, 0.38, 0), (s * 0.6, 0.18, 1.4)], 0.055, WD, 6) for s in (-1, 1)] + [rohr([(0, -0.62, 0), (0, 0.05, 1.7)], 0.05, WD, 6), box((1.3, 0.16, 0.05), (0, 0.34, 0.72), WL, 0.01), box((0.12, 0.04, 0.04), (0.3, 0.36, 0.77), WEISS), box((0.1, 0.04, 0.04), (0.12, 0.36, 0.77), PINK)]
fl = [((-0.34, 0.6), (-0.2, 0.36), (0.2, 0.36), (0.34, 0.6), (0.12, 0.56), (0, 0.86), (-0.12, 0.56))]
r += [cyl(0.17, 0.12, (0, 0.03, 2.16), ORANGE, 7, rot=FLACH), prism([(-0.17, 2.2), (0.17, 2.2), (0.02, 2.55)], 0.12, (0, 0.03, 0), ORANGE, plane='XZ'), prism([(-0.09, 2.12), (0.09, 2.12), (0.0, 2.36)], 0.16, (0, 0.03, 0), LICHT, plane='XZ')]
for i in range(9): w = pi * i / 8; r.append(neig(ico(0.05, (cos(w) * 0.72, 0.05, 0.42 + sin(w) * 0.36), LICHT if i % 2 else ROT, 1)))
fertig(r, "Kreidetafel")

# ================================================================ Erinnerungs-Truhe: Schatztruhe mit rundem Deckel (Scharnier (0, -0.38, 0.6))
TR = mat("WoodTruhe", (0.16, 0.5, 0.5)); TRD = mat("WoodTruheDunkel", (0.1, 0.36, 0.38))
r = [prism([(-0.52, 0.06), (0.52, 0.06), (0.6, 0.6), (-0.6, 0.6)], 0.74, (0, 0, 0), TR, 0.03, plane='XZ')] + [ico(0.1, (sx * 0.46, sy * 0.3, 0.07), GOLD) for sx in (-1, 1) for sy in (-1, 1)]
r += [box((1.24, 0.8, 0.08), (0, 0, 0.57), GOLD, 0.02), box((1.06, 0.02, 0.05), (0, 0.375, 0.32), TRD)] + [box((0.09, 0.79, 0.52), (s * 0.4, 0, 0.32), GOLD, 0.02, rot=(0, 0, 0)) for s in (-1, 1)] + [prism([(0, 0.18), (-0.13, 0.31), (-0.11, 0.41), (0, 0.38), (0.11, 0.41), (0.13, 0.31)][::-1], 0.06, (0, 0.38, 0), ROT, plane='XZ')]
fertig(r, "Truhe")
def deckel(x0, x1, q, m):
    p = [(cos(w) * 0.39 * q, 0.615 + sin(w) * 0.32 * q) for w in [pi * i / 8 for i in range(9)]]
    return prism(p, x1 - x0, ((x0 + x1) / 2, 0, 0), m, plane='YZ')
fertig([deckel(-0.6, 0.6, 1.0, TR)] + [deckel(s * 0.4 - 0.05, s * 0.4 + 0.05, 1.05, GOLD) for s in (-1, 1)] + [deckel(s * 0.6 - 0.04, s * 0.6 + 0.04, 1.03, TRD) for s in (-1, 1)] + [box((0.2, 0.05, 0.2), (0, 0.41, 0.62), GOLD, 0.02), cyl(0.04, 0.03, (0, 0.44, 0.62), TINTE, 6, rot=FLACH)], "TruheDeckel", (0, -0.38, 0.6))

# ================================================================ Enten-Sockel: kleiner Brunnen mit Wasserrand (10 Plätze r 0.51 auf z 1.06, goldene Ente z 1.3, Schild vorn y 0.59)
r = [drehkoerper(0, 0, [(0.66, 0.0), (0.66, 0.12), (0.52, 0.18), (0.46, 0.45), (0.47, 0.75), (0.58, 0.9), (0.66, 0.93), (0.67, 1.0)], lambda k, i: STEIND if k == 0 else (STEIN if k > 3 else (TUERKIS if (i // 2) % 2 else CREME)), 20, oben=STEIN), drehkoerper(0, 0, [(0.63, 1.0), (0.63, 1.05)], mat("StoffTeich", (0.35, 0.75, 0.9)), 20, oben=mat("StoffTeich", (0.35, 0.75, 0.9)))]
r += [drehkoerper(0, 0, [(0.34, 1.04), (0.27, 1.14), (0.27, 1.24), (0.34, 1.3)], STEIN, 12, oben=GOLD), box((1.14, 0.06, 0.7), (0, 0.565, 0.54), HBLAU, 0.02)]
# Halter: das flache Schild sitzt auf zwei Balken vor dem runden Bauch
r += [box((1.06, 0.2, 0.1), (0, 0.46, z_), WM, 0.02) for z_ in (0.27, 0.8)]
for i in range(10): w = i * tau / 10; r.append(cyl(0.12, 0.014, (sin(w) * 0.51, cos(w) * 0.51, 1.055), LAUB, 7))
fertig(r, "EntenSockel")

export(os.path.join(D, "..", "models", "platz.glb"), list(P.values()))
if len(sys.argv) > 2:
    for n in (sys.argv[2:] if sys.argv[2] != "alle" else P):
        render_icon(os.path.join(sys.argv[1], n + ".png"), [P[k] for k in n.split("+")], 520, cam_dir=(0.6, 1.6, 0.42))
print("OK platz")
