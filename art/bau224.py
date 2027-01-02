# Update 224 "Bauen": Baumeister mit Bude, Sägebock und Baustelle, kleine Anfangs-Stände der Stationen, Zelte,
# Dorfleute, Richtkranz, Ortsschild und der Biber vom Bauamt.
# Blender: z oben, Vorderseite +Y (= Godot -Z). Aufruf: python art/bau224.py [Bilderordner]
from kit170 import *
SKIN = pm("Skin"); HELL = pm("SkinHell"); ROT = mat("StoffRot", (0.82, 0.26, 0.2)); GELB = mat("StoffGelb", (0.95, 0.76, 0.26)); GRUEN = mat("StoffGruen", (0.3, 0.55, 0.32))
BLAU = mat("StoffBlau", (0.24, 0.42, 0.68)); WEISS = mat("HemdWeiss", (0.94, 0.92, 0.85)); LILA = mat("StoffLila", (0.58, 0.4, 0.7)); SACK = mat("Sackleinen", (0.8, 0.69, 0.5)); PLANE = mat("StoffPlane", (0.9, 0.84, 0.68))
JEANS = mat("HoseBlau", (0.25, 0.35, 0.52)); BEIGE = mat("HoseBeige", (0.66, 0.55, 0.38)); BLECH = mat("TopfBlech", (0.58, 0.61, 0.65), 0.6, 0.4); DBLECH = mat("BlechDunkel", (0.3, 0.32, 0.36), 0.5, 0.5); ROST = mat("BlechRost", (0.66, 0.38, 0.22), 0.3, 0.7)
HELM = mat("LackHelm", (1.0, 0.78, 0.12), 0, 0.4); PAPIER = mat("Papier", (0.96, 0.92, 0.8)); BLAUP = mat("PapierBlau", (0.3, 0.5, 0.78)); ZOLL = mat("Zollstock", (0.95, 0.8, 0.35)); GLUT = mat("Glut", (1.0, 0.5, 0.15), emit=(1.0, 0.4, 0.1)); LICHT = mat("LichtWarm", (1.0, 0.82, 0.42), emit=(1.0, 0.7, 0.3))
SCHUH = mat("Stiefel", (0.32, 0.21, 0.13)); NAHT = mat("Naht", (0.32, 0.21, 0.13)); SCHWARZ = mat("HutSchwarz", (0.17, 0.15, 0.2)); STROH2 = mat("StrohDunkel", (0.82, 0.62, 0.28))
FELL = mat("BiberFell", (0.5, 0.31, 0.18)); FELL2 = mat("BiberBauch", (0.8, 0.62, 0.42)); SCHWANZ = mat("BiberLeder", (0.3, 0.21, 0.16)); ZAHN = pm("Tooth"); STEMPEL = mat("LackGruen", (0.3, 0.62, 0.3))


def fig(name, hose, hemd, haut, extra, arm_mat, g=1.0, form=None, schuh=SCHUH, rock=None, art="lang", **k):
    f = Figur(g, **(form or {}))
    beine(f, hose, schuh=schuh); rumpf(f, hemd, hose, rock=rock); arme(f, arm_mat, haut, art); kopf(f, haut, **k); extra(f)
    parts.extend(f.fertig({"Torso": name, "Head": name + "Kopf", "ArmL": name + "ArmL", "ArmR": name + "ArmR", "LegL": name + "BeinL", "LegR": name + "BeinR"}).values())


def brett(a, b, br, d, m):
    """Brett von a nach b (Mitten der Enden), br breit, d dick."""
    a, b = Vector(a), Vector(b); v = b - a
    o = box((br, d, v.length), (0, 0, 0), m, 0.012)
    o.matrix_world = Matrix.Translation((a + b) / 2) @ v.to_track_quat("Z", "Y").to_matrix().to_4x4()
    return o


def helm(f, m=HELM):
    f.add("Head", dreh([(0.3, 0.0), (0.315, 0.03), (0.3, 0.13), (0.24, 0.23), (0.13, 0.285), (0.0, 0.3)], m, 14, loc=(0, 0, H + 0.14)), dreh([(0.0, 0.0), (0.37, 0.0), (0.37, 0.03), (0.0, 0.035)], m, 14, loc=(0, 0.03, H + 0.14)))
    f.add("Head", box((0.07, 0.5, 0.05), (0, 0, H + 0.43), m, 0.02), scheibe_plak((0, 0.3, H + 0.27)))
def scheibe_plak(p): return cyl(0.065, 0.03, p, WEISS, 10, rot=(pi / 2 - 0.25, 0, 0))

# ================================================================ Baumeister: dicker Bauch, gelber Helm, Zwirbelbart, Werkzeuggürtel, Bleistift hinterm Ohr
def chef(f):
    f.add("Torso", schale(f, mat("WesteOrange", (0.95, 0.5, 0.16)), 0.66, 1.24, 0.03, bogen=(pi - 0.95, 2 * pi + 0.95), n=10))
    for x in (-0.3, 0.3): f.add("Torso", auf(f.rumpf_obj, x * 0.9, 0.95, (0.07, 0.03, 0.5), GELB, tiefe=0.02))
    f.add("Torso", schale(f, mat("LederGurt", (0.45, 0.26, 0.12)), 0.5, 0.6, 0.045))
    for x, m in ((-0.33, ROST), (0.33, BLECH)): f.add("Torso", box((0.13, 0.16, 0.2), (x * 1.05, 0.14, 0.46), mat("LederGurt", (0.45, 0.26, 0.12)), 0.02), box((0.03, 0.03, 0.22), (x * 1.05, 0.15, 0.6), m), box((0.03, 0.03, 0.18), (x * 1.05 - 0.04, 0.15, 0.58), WL))
    f.add("Torso", rohr([(-0.1, 0.33, 0.55), (-0.12, 0.38, 0.4), (0.06, 0.38, 0.36)], 0.018, ZOLL, 5))
    helm(f)
    f.add("Head", rohr([(0.33, -0.12, H + 0.06), (0.35, 0.2, H + 0.12)], 0.022, ROT, 6), cyl(0.022, 0.05, (0.353, 0.225, H + 0.125), ST, 6, rot=(-1.4, 0, 0), r2=0.002))
fig("Bm", JEANS, mat("HemdKaro", (0.72, 0.24, 0.2)), SKIN, chef, mat("HemdKaro", (0.72, 0.24, 0.2)), 1.04, dict(bauch=0.17, brust=0.34, taille=0.36, huefte=0.31, arm=1.15), art="gekrempelt", haar=pm("HairGrau"), haarstil="kurz",
    bart=pm("HairGrau"), bartstil="zwirbel", blick="freundlich", mund="laecheln", wangen=True, nase=1.35)
P([rohr([(0, 0, -0.16), (0, 0, 0.36)], [0.024, 0.02], WL, 7), box((0.11, 0.3, 0.12), (0, 0.02, 0.38), BLECH, 0.02), box((0.07, 0.1, 0.07), (0, -0.16, 0.39), BLECH, 0.02, rot=(0.3, 0, 0))], "BmHammer")
P([rohr([(-0.32, 0, 0), (0.32, 0, 0)], 0.055, BLAUP, 9), rohr([(-0.05, 0, 0), (0.05, 0, 0)], 0.062, ROT, 9)], "BmRolle")

# ================================================================ Die Bude: 4.4 breit, 3.0 tief, offen nach vorn (+Y), Flickendach, Werkzeugwand, Planregal
o = []
for x in (-2.05, 2.05):
    o += [rohr([(x, 1.25, 0), (x, 1.25, 2.75)], [0.11, 0.09], RI, 8), rohr([(x, -1.3, 0), (x, -1.3, 2.15)], [0.11, 0.09], RI, 8)]
r_ = random.Random(5)
for i in range(13):  # Rückwand aus krummen Brettern
    h = 1.95 + r_.uniform(-0.12, 0.12); o.append(box((0.31, 0.06, h), (-1.92 + i * 0.32, -1.3 + r_.uniform(-0.02, 0.02), h / 2 + 0.05), (WL, WM, WD)[i % 3], 0.012, rot=(0, r_.uniform(-0.03, 0.03), 0)))
for s in (-1, 1):
    for i in range(4): o.append(box((0.06, 2.35 - 0.1 * i, 0.24), (s * 2.02, -0.1, 0.2 + i * 0.27), (WM, WL, WD)[(i + s) % 3], 0.012, rot=(r_.uniform(-0.02, 0.02), 0, 0)))
n = math.atan2(0.62, 2.9)
for i in range(8):  # Pultdach aus geflickten Blechen und Brettern
    o.append(box((0.6, 3.35, 0.07), (-2.1 + i * 0.6, 0.0, 2.52 + 0.035 * (i % 2)), (ROST, BLECH, F["Rot"], WL, BLECH, F["Blau"], ROST, WM)[i], 0.01, rot=(n + r_.uniform(-0.015, 0.015), 0, 0)))
for x, y, m in ((-1.3, 0.5, GELB), (0.9, -0.4, PLANE), (1.6, 0.8, GRUEN)):
    o.append(box((0.62, 0.55, 0.03), (x, y, 2.62 + y * 0.21), m, 0.01, rot=(n, 0, r_.uniform(-0.3, 0.3))))
    for sx in (-1, 1): o.append(cyl(0.03, 0.05, (x + sx * 0.22, y, 2.65 + y * 0.21), DBLECH, 6))
o += [box((3.1, 0.1, 0.52), (0, 1.52, 2.72), WL, 0.03, rot=(-0.06, 0.02, 0)), box((3.22, 0.07, 0.62), (0, 1.49, 2.72), WD, 0.03, rot=(-0.06, 0.02, 0))]  # Schildbrett
# Werkbank hinten links, darüber die Werkzeugwand
o += [box((1.9, 0.62, 0.09), (-0.9, -0.92, 0.88), WL, 0.02)] + [box((0.1, 0.1, 0.86), (x, y, 0.43), WD) for x in (-1.75, -0.05) for y in (-1.15, -0.7)]
for x, hl in ((-1.6, 0.5), (-1.35, 0.42), (-1.1, 0.46)): o += [rohr([(x, -1.22, 1.3), (x, -1.22, 1.3 + hl)], 0.02, WL, 6), box((0.2, 0.07, 0.08), (x, -1.21, 1.3 + hl), BLECH, 0.012)]
o += [prism([(-0.75, 1.72), (0.0, 1.6), (0.0, 1.48), (-0.75, 1.4)], 0.03, (0, -1.22, 0), BLECH, plane='XZ'), box((0.18, 0.06, 0.28), (-0.82, -1.22, 1.56), ROT, 0.03)]
o += [dreh([(0, 0), (0.09, 0), (0.1, 0.16), (0.085, 0.16), (0.08, 0.02), (0, 0.02)], ROT, 9, loc=(-0.3, -0.95, 0.93)), box((0.34, 0.22, 0.14), (-1.2, -0.9, 1.0), F["Blau"], 0.02), box((0.5, 0.36, 0.01), (-0.72, -0.85, 0.935), BLAUP, rot=(0, 0, 0.2))]
# Hängematte rechts hinten: hier wohnt er, daneben Laterne, Stiefel und Kaffeekanne
o += [rohr([(0.25, -1.1, 1.35), (0.6, -0.95, 0.85), (1.1, -0.85, 0.66), (1.6, -0.85, 0.85), (1.98, -0.9, 1.35)], [0.03, 0.2, 0.27, 0.2, 0.03], mat("StoffStreif", (0.35, 0.62, 0.62)), 10, platt=0.55), knolle((0.72, -0.9, 0.95), 0.2, 0.15, 0.1, WEISS, 9)]
o += [box((0.12, 0.25, 0.3), (1.75, 0.3, 0.15), SCHUH, 0.03), box((0.12, 0.25, 0.3), (1.58, 0.34, 0.15), SCHUH, 0.03, rot=(0, 0, 0.2))]
for x in (-1.5, 1.5): o += [cyl(0.012, 0.3, (x, 1.3, 2.42), DBLECH, 5), cyl(0.1, 0.05, (x, 1.3, 2.28), DBLECH, 8), cyl(0.075, 0.16, (x, 1.3, 2.17), LICHT, 8), cyl(0.1, 0.04, (x, 1.3, 2.07), DBLECH, 8)]
P(o, "BudeHaus")
# Plan-Tisch: hierauf steht das Modell von dem, was als Nächstes kommt
P([box((1.5, 1.0, 0.07), (0, 0, 0.86), WL, 0.02), box((1.3, 0.8, 0.012), (0, 0, 0.902), BLAUP), box((1.05, 0.02, 0.006), (0, 0.24, 0.91), PAPIER), box((0.02, 0.6, 0.006), (-0.4, 0, 0.91), PAPIER)]
  + [brett((x, y, 0), (-x * 0.55, y, 0.84), 0.08, 0.06, WD) for x in (-0.6, 0.6) for y in (-0.38, 0.38)] + [rohr([(0.55, -0.3, 0.96), (0.62, 0.3, 0.96)], 0.05, PAPIER, 8), cyl(0.05, 0.1, (-0.62, 0.35, 0.95), ROT, 8)], "BudeTisch")
# Sägebock mit halb durchgesägtem Stamm, Säge steckt als eigenes Teil
o = []
for x in (-0.45, 0.45): o += [brett((x, -0.34, 0), (x, 0.26, 0.98), 0.09, 0.07, WM), brett((x, 0.34, 0), (x, -0.26, 0.98), 0.09, 0.07, WM)]
o += [brett((-0.45, 0, 0.38), (0.45, 0, 0.38), 0.07, 0.06, WD), rohr([(-0.95, 0, 0.82), (0.06, 0, 0.82)], 0.15, RI, 10), rohr([(0.1, 0, 0.82), (0.9, 0, 0.8)], 0.15, RI, 10), cyl(0.145, 0.02, (-0.96, 0, 0.82), ST, 10, rot=(0, pi / 2, 0)), cyl(0.145, 0.02, (0.91, 0, 0.8), ST, 10, rot=(0, pi / 2, 0)), cyl(0.1, 0.06, (0.08, 0, 0.77), ST, 8, rot=(0, pi / 2, 0))]
o += [knolle((0.08, 0.1, 0.02), 0.34, 0.26, 0.07, STROH, 9)]
P(o, "BudeBock")
P([prism([(-0.5, 0.0), (0.45, 0.02), (0.45, 0.1), (-0.5, 0.2)], 0.018, (0, 0, 0), BLECH), box((0.05, 0.2, 0.2), (0, -0.58, 0.12), ROT, 0.03)], "BudeSaege")
# Seine Probe-Baustelle: jeden Tag ein Stück weiter, am Ende "Das war Absicht"
def boden(): return [box((1.9, 1.7, 0.1), (0, 0, 0.05), STEIN, 0.03)]
def pfosten(h=1.3): return [box((0.11, 0.11, h), (x, y, 0.1 + h / 2), WM, 0.01) for x in (-0.75, 0.75) for y in (-0.65, 0.65)]
def rahmen(): return [box((1.65, 0.1, 0.1), (0, y, 1.42), WL, 0.01) for y in (-0.65, 0.65)] + [box((0.1, 1.4, 0.1), (x, 0, 1.42), WL, 0.01) for x in (-0.75, 0.75)] + [brett((-0.7, -0.65, 0.15), (0.0, -0.65, 1.38), 0.08, 0.05, WL)]
def waende(): return [box((0.235, 0.05, 1.2), (-0.7 + i * 0.235, -0.68, 0.72), (WL, WM, ST)[i % 3], 0.008) for i in range(7)] + [box((0.05, 1.3, 0.22), (s * 0.79, 0, 0.25 + i * 0.235), (WM, WL, ST)[(i + s) % 3], 0.008) for s in (-1, 1) for i in range(5 if s < 0 else 3)]
def sparren(): return [brett((x, s * 0.85, 1.38), (x, 0, 2.05), 0.07, 0.07, WL) for x in (-0.75, -0.25, 0.25, 0.75) for s in (-1, 1)] + [box((1.75, 0.08, 0.08), (0, 0, 2.05), WM)]
def deck(s): return [box((1.95, 0.27, 0.05), (0, s * (0.16 + i * 0.24), 1.98 - i * 0.19), (F["Rot"], ROST)[i % 2], 0.01, rot=(-s * 0.67, 0, 0)) for i in range(4)]
P(boden() + pfosten(0.9) + [box((0.235, 0.05, 0.9), (1.3, -0.4 + i * 0.1, 0.04 + i * 0.05), (WL, WM)[i % 2], rot=(pi / 2, 0, 1.3)) for i in range(4)], "BudeWerk0")
P(boden() + pfosten() + rahmen() + waende()[:5], "BudeWerk1")
P(boden() + pfosten() + rahmen() + waende() + sparren(), "BudeWerk2")
P(boden() + pfosten() + rahmen() + waende() + sparren() + deck(1) + deck(-1)[:3] + [box((0.5, 0.05, 0.95), (0.05, 0.66, 0.6), F["Blau"], 0.02, rot=(0, 0.06, 0)), kugel((0.2, 0.7, 0.6), 0.035, GOLD)], "BudeWerk3")
r_ = random.Random(3)
P(boden() + [box((0.11, 0.11, 1.0), (-0.75, 0.65, 0.58), WM, rot=(0, -0.25, 0))] + [brett((r_.uniform(-0.9, 0.9), r_.uniform(-0.8, 0.8), 0.15 + i * 0.045), (r_.uniform(-0.9, 0.9), r_.uniform(-0.8, 0.8), 0.25 + i * 0.05), 0.2, 0.05, (WL, WM, ST, F["Rot"], ROST)[i % 5]) for i in range(13)]
  + [box((0.5, 0.05, 0.95), (0.3, 0.2, 0.85), F["Blau"], 0.02, rot=(-1.1, 0.3, 0.5))], "BudeWerk4")

# ================================================================ Kleine Anfangs-Stände: Plane auf krummen Stangen, das Nötigste darunter
def plane(b, t, h, hv, m, m2, streifen=6, zacken=True):
    """Gespannte Plane, hinten h, vorn hv, mit Streifen und durchhängender Mitte."""
    bm = bmesh.new(); nx, ny = streifen * 2, 4; v = []
    for j in range(ny + 1):
        for i in range(nx + 1):
            u, w = i / nx, j / ny
            v.append(bm.verts.new(((u - 0.5) * b, (w - 0.5) * t, h + (hv - h) * w - 0.2 * sin(pi * w) * (0.5 + 0.5 * sin(pi * u)) + (0.05 if i % 2 else 0))))
    os_ = []
    f1, f2 = [], []
    for j in range(ny):
        for i in range(nx):
            (f1 if (i // 2) % 2 else f2).append(bm.faces.new([v[j * (nx + 1) + i], v[j * (nx + 1) + i + 1], v[(j + 1) * (nx + 1) + i + 1], v[(j + 1) * (nx + 1) + i]]))
    for f in f1: f.material_index = 1
    unten = bmesh.ops.duplicate(bm, geom=bm.faces[:])["geom"]
    bmesh.ops.reverse_faces(bm, faces=[g for g in unten if isinstance(g, bmesh.types.BMFace)])
    bmesh.ops.translate(bm, verts=[g for g in unten if isinstance(g, bmesh.types.BMVert)], vec=(0, 0, -0.03))
    o = __import__("figur_kit")._obj(bm, m); o.data.materials.append(m2); os_.append(o)
    if zacken: os_ += [prism([(-0.5 * b + (i + 0.02) * b / streifen, 0.0), (-0.5 * b + (i + 0.98) * b / streifen, 0.0), (-0.5 * b + (i + 0.5) * b / streifen, -0.28)], 0.03, (0, t / 2, hv + 0.02), (m, m2)[i % 2], plane='XZ') for i in range(streifen)]
    return os_
def stangen(b, t, h, hv, r=0.07):
    o = [rohr([(x * 1.03, y * 1.02, 0), (x, y, z + 0.18)], [r, r * 0.85], RI, 7) for x in (-b / 2 + 0.1, b / 2 - 0.1) for y, z in ((-t / 2 + 0.1, h), (t / 2 - 0.1, hv))]
    for s in (-1, 1): o += [rohr([(s * (b / 2 - 0.1), t / 2 - 0.1, hv), (s * (b / 2 + 0.5), t / 2 + 0.35, 0.03)], 0.014, SEIL, 5), box((0.06, 0.06, 0.24), (s * (b / 2 + 0.5), t / 2 + 0.35, 0.1), WM)]
    return o
P(plane(5.0, 3.6, 2.5, 3.0, ROT, PLANE) + stangen(5.0, 3.6, 2.5, 3.0), "StandPlaneRot")   # Schmiede
P(plane(5.4, 4.2, 2.9, 3.4, GELB, PLANE, 7) + stangen(5.4, 4.2, 2.9, 3.4, 0.09), "StandPlaneGelb")  # Garage
P(plane(4.0, 3.4, 2.5, 3.0, GRUEN, PLANE, 5) + stangen(4.0, 3.4, 2.5, 3.0), "StandPlaneGruen")  # Sägewerk
P([brett((-0.5, 0, 0), (-0.5, 0, 1.5), 0.1, 0.1, WD), brett((0.5, 0, 0), (0.5, 0, 1.5), 0.1, 0.1, WD), box((1.5, 0.07, 0.5), (0, 0.06, 1.35), WL, 0.02, rot=(0, 0.04, 0))], "StandSchild")
# kleine Handsäge-Anlage: Bock, Sägeblatt mit Kurbel, ein Stapel
P([box((2.3, 0.9, 0.12), (0, 0, 0.8), WL, 0.02)] + [brett((x, y, 0), (x, y * 0.8, 0.78), 0.12, 0.1, WD) for x in (-1.0, 1.0) for y in (-0.38, 0.38)] + [rohr([(-1.4, 0.18, 1.02), (1.3, 0.18, 1.02)], 0.17, RI, 10), cyl(0.165, 0.02, (-1.41, 0.18, 1.02), ST, 10, rot=(0, pi / 2, 0)), cyl(0.165, 0.02, (1.31, 0.18, 1.02), ST, 10, rot=(0, pi / 2, 0)),
  rohr([(0, -0.95, 0.95), (0, 0.0, 0.95)], 0.05, DBLECH, 7), box((0.05, 0.05, 0.4), (0, -0.95, 1.12), DBLECH), rohr([(0, -0.95, 1.3), (0, -1.2, 1.3)], 0.045, ROT, 7), knolle((0.2, 0.55, 0.05), 0.7, 0.4, 0.14, STROH, 10)], "StandSaege")
P([dreh([(0.0, -0.02), (0.55, -0.02), (0.55, 0.02), (0.0, 0.02)], BLECH, 20, rot=(pi / 2, 0, 0))] + [box((0.1, 0.035, 0.1), (0.57 * cos(a), 0, 0.57 * sin(a)), BLECH, rot=(0, -a + 0.6, 0)) for a in [tau * i / 16 for i in range(16)]] + [cyl(0.12, 0.09, (0, 0, 0), ROT, 10, rot=(pi / 2, 0, 0))], "StandBlatt")
# Ausrüstungs-Kisten für die kleinen Stände: Werkzeugkiste, Fass, Brettstapel
P([box((0.7, 0.42, 0.36), (0, 0, 0.2), ROT, 0.03), box((0.74, 0.46, 0.05), (0, 0, 0.4), DBLECH, 0.01), rohr([(-0.2, 0, 0.42), (-0.2, 0, 0.53), (0.2, 0, 0.53), (0.2, 0, 0.42)], 0.02, DBLECH, 5), dreh([(0.24, 0), (0.28, 0.3), (0.24, 0.62), (0, 0.62)], WM, 10, loc=(0.85, -0.1, 0)), dreh([(0.285, 0.14), (0.3, 0.14), (0.3, 0.2), (0.285, 0.2)], DBLECH, 10, loc=(0.85, -0.1, 0))]
  + [box((1.3, 0.2, 0.07), (-0.2, -0.55 + 0.02 * i, 0.05 + i * 0.08), (WL, WM, ST)[i % 3], 0.008, rot=(0, 0, 0.05 * (i % 2))) for i in range(4)], "StandKram")

# ================================================================ Zelte auf den freien Bauplätzen
def firstzelt(b, l, h, m, m2, n=5):
    o = []
    for s in (-1, 1):
        for i in range(n):
            y0, y1 = -l / 2 + i * l / n, -l / 2 + (i + 1) * l / n
            o.append(huelle([Vector((0, y, h)) for y in (y0, y1)] + [Vector((s * b / 2, y, 0.05)) for y in (y0, y1)] + [Vector((s * b * 0.28, y, h * 0.42 - 0.04)) for y in (y0, y1)] + [Vector((s * 0.05, y, h - 0.06)) for y in (y0, y1)], (m, m2)[i % 2]))
    o.append(huelle([Vector((-b / 2 + 0.06, -l / 2 + 0.03, 0.05)), Vector((b / 2 - 0.06, -l / 2 + 0.03, 0.05)), Vector((0, -l / 2 + 0.03, h - 0.05)), Vector((0, -l / 2 + 0.07, h - 0.05))], m2))
    for s in (-1, 1): o.append(huelle([Vector((s * b / 2, l / 2, 0.03)), Vector((s * 0.02, l / 2, h)), Vector((s * b * 0.3, l / 2 + 0.3, 0.03)), Vector((s * b * 0.42, l / 2 + 0.18, 0.5))], m))  # aufgeschlagener Eingang
    for y in (-l / 2, l / 2): o.append(rohr([(0, y, 0), (0, y, h + 0.15)], 0.045, RI, 6))
    for s in (-1, 1):
        for y in (-l / 2 + 0.2, l / 2 - 0.2): o += [rohr([(s * b * 0.48, y, 0.12), (s * (b / 2 + 0.45), y * 1.1, 0.03)], 0.012, SEIL, 4), box((0.05, 0.05, 0.2), (s * (b / 2 + 0.45), y * 1.1, 0.08), WM)]
    return o
P(firstzelt(2.5, 2.9, 1.75, PLANE, GELB) + [box((1.0, 1.9, 0.12), (0, -0.2, 0.08), BLAU, 0.05), knolle((0, -1.0, 0.22), 0.32, 0.2, 0.1, WEISS, 9)], "Zelt1")
P(firstzelt(2.3, 2.6, 1.6, GRUEN, mat("StoffGruenHell", (0.45, 0.68, 0.4)), 4) + [box((0.9, 1.7, 0.12), (0, -0.2, 0.08), ROT, 0.05)], "Zelt2")
o = [dreh([(1.35, 0.03), (1.3, 0.7), (0.7, 1.6), (0.06, 2.5), (0.0, 2.5)], mat("StoffBlauHell", (0.5, 0.66, 0.84)), 14, luecke=lambda a, z: abs(((a - pi / 2 + pi) % tau) - pi) < 0.3 and z < 1.3), dreh([(1.325, 0.66), (1.37, 0.66), (1.37, 0.78), (1.3, 0.78)], WEISS, 14), rohr([(0, 0, 2.45), (0, 0, 2.95)], 0.03, WD, 6), prism([(0, 2.92), (0.5, 2.78), (0, 2.64)], 0.02, (0, 0, 0), ROT, plane='XZ'), cyl(1.25, 0.05, (0, 0, 0.03), STROH, 14)]
P(o, "Zelt3")
# Vor dem Zelt: Feuerstelle mit Topf, Wäscheleine, Baumstumpf
o = [kugel((0.42 * cos(a), 0.42 * sin(a), 0.07), 0.12, STEIN if i % 2 else STEIN2) for i, a in enumerate([tau * k / 9 for k in range(9)])] + [rohr([(0.3 * cos(a), 0.3 * sin(a), 0.05), (-0.05 * cos(a), -0.05 * sin(a), 0.22)], 0.05, RID, 6) for a in (0.3, 2.4, 4.4)]
o += [rohr([(0.55 * cos(a), 0.55 * sin(a), 0), (0, 0, 1.25)], 0.03, RI, 5) for a in (0.9, 3.0, 5.1)] + [cyl(0.01, 0.5, (0, 0, 0.95), DBLECH, 4), dreh([(0, 0), (0.16, 0.02), (0.2, 0.16), (0.17, 0.24), (0.15, 0.2), (0, 0.18)], DBLECH, 11, loc=(0, 0, 0.48)), cyl(0.13, 0.03, (0, 0, 0.18), GLUT, 9)]
P(o, "ZeltFeuer")
P([rohr([(x, 0, 0), (x * 1.03, 0, 1.6)], 0.045, RI, 6) for x in (-1.3, 1.3)] + [rohr([(-1.33, 0, 1.55), (-0.5, 0, 1.43), (0.5, 0, 1.43), (1.33, 0, 1.55)], 0.012, SEIL, 4), huelle([Vector((x, y, z)) for x, z in ((-0.85, 1.45), (-0.3, 1.43), (-0.35, 0.85), (-0.8, 0.86)) for y in (-0.02, 0.02)], ROT)]
  + [huelle([Vector((x, y, z)) for x, z in ((0.05 + s * 0.13, 1.42), (0.05 + s * 0.02, 1.42), (0.06 + s * 0.2, 0.75), (0.06 + s * 0.06, 0.74)) for y in (-0.02, 0.02)], JEANS) for s in (-1, 1)] + [huelle([Vector((x, y, z)) for x, z in ((0.6, 1.44), (0.78, 1.45), (0.78, 1.12), (0.9, 1.06), (0.9, 1.0), (0.62, 1.0)) for y in (-0.025, 0.025)], GELB)], "ZeltLeine")

# ================================================================ Dorfleute, ziehen nach und nach ein
def korb(f): f.add("Torso", dreh([(0, 0), (0.15, 0), (0.2, 0.2), (0.17, 0.2), (0.13, 0.03), (0, 0.03)], STROH2, 10, loc=(0.0, 0.36, 0.72)), *[kugel((x, 0.36 + y, 0.95), 0.07, m) for x, y, m in ((-0.08, 0.03, ROT), (0.07, 0.05, GRUEN), (0.0, -0.07, GELB))])
def baecker(f):
    f.add("Torso", schale(f, WEISS, 0.5, 1.12, 0.03, bogen=VORN)); f.add("Head", *[knolle((0.13 * cos(a), 0.13 * sin(a), H + 0.42), 0.15, 0.15, 0.14, WEISS, 9) for a in (0.5, 2.1, 3.7, 5.3)], dreh([(0.25, H + 0.17), (0.25, H + 0.34), (0, H + 0.34)], WEISS, 12))
def strohhut(f):
    korb(f)
    for a in hut(0.42, 0.22, 0.16, STROH, ROT): f.add("Head", a)
def muetzchen(f):
    f.add("Torso", schale(f, GELB, 1.08, 1.28, 0.05)); [f.add("Head", a) for a in muetze(BLAU, WEISS, GELB)]
def schlapphut(f):
    f.add("Torso", *traeger(f, WD)); [f.add("Head", a) for a in hut(0.34, 0.22, 0.2, GRUEN, WD)]
def tuch(f): f.add("Torso", schale(f, LILA, 1.0, 1.27, 0.05), schale(f, WEISS, 0.48, 0.9, 0.05, bogen=VORN))
def latz(f):
    f.add("Torso", schale(f, JEANS, 0.58, 1.02, 0.025, bogen=VORN), *traeger(f, JEANS)); helm(f, F["Weiss"])
fig("Dorf1", LILA, ROT, SKIN, strohhut, ROT, 0.97, dict(busen=0.05, huefte=0.3), rock=ROT, haar=pm("HairBlond"), haarstil="zopf", blick="freundlich", mund="laecheln", frau=True, wangen=True)
fig("Dorf2", BEIGE, mat("HemdHellblau", (0.55, 0.72, 0.82)), HELL, baecker, mat("HemdHellblau", (0.55, 0.72, 0.82)), 1.02, dict(bauch=0.13, taille=0.33), art="gekrempelt", haar=pm("HairSchwarz"), haarstil="kurz", bart=pm("HairSchwarz"), bartstil="schnauzer", blick="freundlich", mund="grinsen", wangen=True)
fig("Dorf3", JEANS, GELB, SKIN, muetzchen, GELB, 0.68, dict(schulter=0.28, arm=0.95), haar=pm("HairBlond"), haarstil="strubbel", blick="freundlich", mund="grinsen", wangen=True, jung=1.0, augen=1.15)
fig("Dorf4", BEIGE, GRUEN, mat("SkinDunkel", (0.55, 0.36, 0.24)), schlapphut, GRUEN, 1.05, dict(schulter=0.3, bauch=0.02), haar=pm("HairSchwarz"), haarstil="kurz", bart=pm("HairSchwarz"), bartstil="kurz", blick="stolz", mund="laecheln")
fig("Dorf5", LILA, BLAU, HELL, tuch, BLAU, 0.94, dict(ruecken=0.05, huefte=0.3), rock=BLAU, haar=pm("HairWeiss"), haarstil="dutt", blick="freundlich", mund="laecheln", frau=True, alt=True)
fig("Dorf6", JEANS, mat("HemdOrange", (0.93, 0.6, 0.28)), mat("SkinMittel", (0.78, 0.55, 0.38)), latz, mat("HemdOrange", (0.93, 0.6, 0.28)), 1.0, dict(busen=0.04, huefte=0.29), art="gekrempelt", haar=mat("HairRot", (0.75, 0.33, 0.14)), haarstil="lang", blick="schlau", mund="grinsen", frau=True, wangen=True)

# ================================================================ Richtfest: Kranz am Mast, Fass-Tisch, Krug, Scherben
o = [rohr([(0, 0, 0), (0, 0, 2.3)], [0.06, 0.045], WL, 7), cyl(0.07, 0.07, (0, 0, 2.33), GOLD, 8)]
r_ = random.Random(8)
for i in range(22):
    a = tau * i / 22; c = Vector((0.52 * cos(a), 0.52 * sin(a), 1.32))
    o.append(knolle(c, 0.13, 0.13, 0.11, (LAUB, mat("LeafHell", (0.5, 0.74, 0.3)), mat("LeafTief", (0.22, 0.46, 0.2)))[i % 3], 7, 4))
    if i % 4 == 0: o.append(kugel(c * 1.0 + Vector((cos(a) * 0.12, sin(a) * 0.12, 0.04)), 0.06, (ROT, GELB, WEISS)[(i // 4) % 3]))
for i in range(4):
    a = pi / 4 + i * pi / 2; o.append(rohr([(0.5 * cos(a), 0.5 * sin(a), 1.38), (0.3 * cos(a), 0.3 * sin(a), 1.75), (0, 0, 2.05)], 0.04, LAUB, 6))
for i in range(8):  # lange bunte Bänder
    a = tau * (i + 0.5) / 8; p = [(0.52 * cos(a) * (1 + 0.1 * k), 0.52 * sin(a) * (1 + 0.1 * k) + 0.05 * sin(k * 1.7 + i), 1.25 - 0.19 * k) for k in range(5)]
    o += [brett(p[k], p[k + 1], 0.11, 0.015, (ROT, GELB, BLAU, WEISS)[i % 4]) for k in range(4)]
P(o, "RichtKranz")
def krug(x, y, z, a=0.0): return [dreh([(0, 0), (0.085, 0), (0.095, 0.05), (0.085, 0.2), (0, 0.2)], WM, 9, loc=(x, y, z)), dreh([(0.095, 0.03), (0.1, 0.03), (0.1, 0.055), (0.095, 0.055)], DBLECH, 9, loc=(x, y, z)), knolle((x, y, z + 0.21), 0.085, 0.085, 0.05, WEISS, 8, 4), rohr([(x + 0.09 * cos(a), y + 0.09 * sin(a), z + 0.16), (x + 0.16 * cos(a), y + 0.16 * sin(a), z + 0.13), (x + 0.16 * cos(a), y + 0.16 * sin(a), z + 0.07), (x + 0.09 * cos(a), y + 0.09 * sin(a), z + 0.05)], 0.018, WM, 5)]
P(krug(0, 0, -0.1, -pi / 2), "RichtKrug")
def fass(x, y): return [dreh([(0.24, 0), (0.33, 0.25), (0.34, 0.45), (0.33, 0.62), (0.25, 0.88), (0, 0.88)], WM, 12, loc=(x, y, 0))] + [dreh([(r, z), (r + 0.02, z), (r + 0.02, z + 0.06), (r, z + 0.06)], DBLECH, 12, loc=(x, y, 0)) for r, z in ((0.3, 0.14), (0.325, 0.64))]
o = fass(-0.95, 0) + fass(0.95, 0) + [box((2.9, 0.75, 0.08), (0, 0, 0.93), WL, 0.02), box((2.5, 0.79, 0.02), (0, 0, 0.98), PLANE), box((0.3, 0.8, 0.022), (0, 0, 0.982), ROT)]
for x, y, a in ((-1.2, 0.15, 1), (-0.8, -0.2, 3), (0.35, 0.2, 0.5), (1.15, -0.1, 2)): o += krug(x, y, 0.99, a)
o += [knolle((0.75, 0.05, 1.07), 0.24, 0.13, 0.11, mat("Brot", (0.78, 0.5, 0.24)), 9), dreh([(0, 0), (0.22, 0.02), (0.25, 0.05), (0, 0.04)], BLECH, 12, loc=(-0.25, 0.05, 0.99)), *[rohr([(-0.4 + i * 0.1, -0.08, 1.07), (-0.33 + i * 0.1, 0.05, 1.1), (-0.36 + i * 0.1, 0.17, 1.07)], 0.035, mat("Wurst", (0.72, 0.32, 0.22)), 6) for i in range(3)]]
o += [dreh([(0, 0), (0.2, 0), (0.26, 0.22), (0.26, 0.34), (0.2, 0.56), (0, 0.56)], WD, 11, loc=(0, 0, 0)), ]
P(o, "RichtTisch")
P([huelle([Vector((cos(a) * r + dx, sin(a) * r + dy, z)) for a, r, z in ((0, 0.07, 0.01), (2, 0.06, 0.01), (4, 0.07, 0.01), (1, 0.05, 0.05))], m) for dx, dy, m in ((0, 0, WM), (0.15, 0.08, WD), (-0.12, 0.12, WM), (0.05, -0.15, WEISS), (-0.15, -0.06, WM))], "RichtScherben")

# ================================================================ Ortsschild am Tor: Name und Einwohner, wächst mit dem Dorf
P([rohr([(x, 0, 0), (x, 0, 2.35)], [0.11, 0.09], RI, 8) for x in (-1.35, 1.35)] + [dreh([(0.1, 0), (0, 0.13)], ST, 8, loc=(x, 0, 2.35)) for x in (-1.35, 1.35)] + [box((2.9, 0.1, 0.72), (0, 0.07, 1.82), WL, 0.03), box((3.0, 0.07, 0.82), (0, 0.03, 1.82), WD, 0.03), box((1.9, 0.08, 0.34), (0, 0.07, 1.16), PAPIER, 0.02), box((2.0, 0.06, 0.42), (0, 0.04, 1.16), WD, 0.02)]
  + [cyl(0.012, 0.12, (x, 0.05, 1.4), DBLECH, 4) for x in (-0.7, 0.7)] + [knolle((x, 0.15, 0.1), 0.28, 0.2, 0.16, LAUB, 8) for x in (-1.3, -0.9, 1.25)] + [kugel((x, 0.3, 0.26), 0.06, m) for x, m in ((-1.4, ROT), (-1.05, GELB), (1.2, WEISS), (1.38, ROT))], "OrtsSchild")

# ================================================================ Biber vom Bauamt: steht aufrecht, Helm, Weste, Brille, Plattschwanz
def biber():
    n = "AmtBiber"
    P([dreh([(0.0, 0.16), (0.24, 0.2), (0.36, 0.36), (0.37, 0.55), (0.3, 0.8), (0.2, 0.98), (0.0, 1.02)], FELL, 14), knolle((0, 0.15, 0.52), 0.26, 0.24, 0.3, FELL2, 11), dreh([(0.375, 0.5), (0.385, 0.52), (0.33, 0.8), (0.23, 0.96), (0.2, 0.96)], mat("WesteOrange", (0.95, 0.5, 0.16)), 14, luecke=lambda a, z: abs(((a - pi / 2 + pi) % tau) - pi) < 0.5),
       dreh([(0.378, 0.62), (0.392, 0.62), (0.375, 0.68), (0.36, 0.68)], GELB, 14, luecke=lambda a, z: abs(((a - pi / 2 + pi) % tau) - pi) < 0.5), box((0.08, 0.03, 0.2), (0, 0.36, 0.78), ROT, 0.01, rot=(0.25, 0, 0))], n)
    K = (0, 0.02, 0.98)
    o = [knolle((0, 0.05, 1.2), 0.28, 0.26, 0.25, FELL, 12), knolle((0, 0.27, 1.12), 0.17, 0.14, 0.12, FELL2, 10), kugel((0, 0.4, 1.19), 0.06, SCHWARZ, 1.2, 0.8, 0.8), box((0.055, 0.03, 0.12), (-0.032, 0.38, 1.0), ZAHN, 0.008), box((0.055, 0.03, 0.12), (0.032, 0.38, 1.0), ZAHN, 0.008)]
    for s in (-1, 1):
        o += [kugel((s * 0.25, -0.02, 1.38), 0.075, FELL), kugel((s * 0.115, 0.27, 1.27), 0.062, AUGW), kugel((s * 0.11, 0.32, 1.27), 0.034, PUP), kreis(0.085, 0.014, (s * 0.115, 0.335, 1.27), SCHWARZ, 14, 5), rohr([(s * 0.2, 0.33, 1.28), (s * 0.28, 0.02, 1.3)], 0.012, SCHWARZ, 4)]
        o += [rohr([(s * 0.1, 0.38, 1.12 - 0.02 * i), (s * 0.34, 0.36, 1.14 - 0.06 * i)], 0.006, SCHWARZ, 3) for i in range(2)]
    o += [box((0.07, 0.03, 0.02), (0, 0.37, 1.29), SCHWARZ), dreh([(0.24, 0), (0.25, 0.03), (0.22, 0.13), (0.12, 0.2), (0, 0.22)], F["Weiss"], 13, loc=(0, 0.0, 1.37)), dreh([(0, 0), (0.3, 0), (0.3, 0.025), (0, 0.03)], F["Weiss"], 13, loc=(0, 0.03, 1.37)), cyl(0.05, 0.02, (0, 0.235, 1.46), STEMPEL, 9, rot=(pi / 2 - 0.35, 0, 0))]
    parts.append(join(o, n + "Kopf", K))
    for s, nm in ((-1, "ArmL"), (1, "ArmR")): parts.append(join([rohr([(s * 0.24, 0.02, 0.86), (s * 0.36, 0.05, 0.7), (s * 0.36, 0.12, 0.52)], [0.09, 0.085, 0.075], FELL, 8), knolle((s * 0.36, 0.13, 0.47), 0.085, 0.085, 0.08, SCHWANZ, 8)], n + nm, (s * 0.25, 0.02, 0.84)))
    for s, nm in ((-1, "BeinL"), (1, "BeinR")): parts.append(join([knolle((s * 0.19, 0.0, 0.24), 0.14, 0.15, 0.16, FELL, 9), knolle((s * 0.2, 0.12, 0.05), 0.12, 0.2, 0.05, SCHWANZ, 9)], n + nm, (s * 0.18, 0, 0.3)))
    o = [knolle((0, -0.72, 0.1), 0.2, 0.38, 0.045, SCHWANZ, 12), rohr([(0, -0.25, 0.28), (0, -0.45, 0.13)], [0.12, 0.09], FELL, 8)] + [box((0.3 - abs(i) * 0.03, 0.012, 0.012), (0, -0.72 + i * 0.1, 0.145), RID) for i in range(-2, 3)]
    parts.append(join(o, n + "Schwanz", (0, -0.3, 0.2)))
biber()
P([box((0.36, 0.03, 0.46), (0, 0, 0.1), WD, 0.01), box((0.3, 0.012, 0.38), (0, 0.02, 0.08), PAPIER), box((0.12, 0.03, 0.05), (0, 0.03, 0.31), BLECH, 0.01)] + [box((0.2, 0.006, 0.014), (-0.02, 0.028, 0.2 - 0.07 * i), DUNKEL) for i in range(4)], "AmtBrett")
# Zollstock: ein Glied, 0.5 lang, Gelenk im Ursprung (wird im Spiel aneinandergehängt)
P([box((0.06, 0.018, 0.52), (0, 0, 0.25), ZOLL, 0.006), cyl(0.028, 0.03, (0, 0, 0.0), DBLECH, 8, rot=(pi / 2, 0, 0))] + [box((0.03 if i % 5 else 0.045, 0.02, 0.008), (0.014, 0, 0.05 * i + 0.02), DUNKEL) for i in range(10)], "AmtZoll")
P([cyl(0.26, 0.04, (0, 0, 0), STEMPEL, 18, rot=(pi / 2, 0, 0)), kreis(0.235, 0.014, (0, 0.022, 0), WEISS, 20, 5), prism([(-0.13, 0.0), (-0.05, -0.1), (0.14, 0.12), (0.1, 0.15), (-0.05, -0.03), (-0.1, 0.03)], 0.03, (0, 0.03, 0), WEISS, plane='XZ')], "AmtPlakette")
P([cyl(0.09, 0.05, (0, 0, -0.06), DBLECH, 10), dreh([(0.09, -0.035), (0.03, 0.02), (0.03, 0.08), (0.055, 0.13), (0.0, 0.17)], ROT, 9)], "AmtStempel")


# ================================================================ Schmiede auf Stufe 1: nur Esse, Amboss, Wasserfass und Schleifstein aus dem großen Haus (art/stationen2.py)
def werk():
    vorher = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "models", "stationen2.glb"))
    neu = [o for o in bpy.data.objects if o not in vorher]; haus = next(o for o in neu if o.name.split(".")[0] == "Schmiede")
    for o in list(neu):
        if o is not haus: bpy.data.objects.remove(o)
    import bmesh
    bm = bmesh.new(); bm.from_mesh(haus.data); bm.transform(haus.matrix_world); haus.matrix_world.identity()
    PLATZ = (((1.8, 3.8), (-0.7, 1.22), (0.28, 1.34)), ((1.9, 3.45), (-3.32, -2.38), (0.25, 1.52)), ((3.42, 4.38), (-2.9, -1.9), (0.25, 1.25)), ((-4.92, -4.18), (-1.45, -0.55), (0.05, 1.1)))
    # glTF trennt Ecken nach Farbe und Normale: zum Zählen der Inseln zusammenkleben
    ort = {}; eltern = {}
    def wurzel(k):
        while eltern[k] != k: k = eltern[k]
        return k
    key = lambda v: (round(v.co.x, 3), round(v.co.y, 3), round(v.co.z, 3))
    for v in bm.verts: eltern.setdefault(key(v), key(v)); ort.setdefault(key(v), v.co.copy())
    for e in bm.edges:
        a, b = wurzel(key(e.verts[0])), wurzel(key(e.verts[1]))
        if a != b: eltern[a] = b
    inseln = {}
    for k in ort: inseln.setdefault(wurzel(k), []).append(ort[k])
    gut = set()
    for w, ps in inseln.items():
        lo = [min(p[i] for p in ps) for i in range(3)]; hi = [max(p[i] for p in ps) for i in range(3)]
        if any(all(lo[i] >= b[i][0] and hi[i] <= b[i][1] for i in range(3)) for b in PLATZ): gut.add(w)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if wurzel(key(v)) not in gut], context="VERTS")
    bm.to_mesh(haus.data); bm.free(); haus.name = "SchmiedeWerk"
    podest = [box((0.56, 4.5, 0.28), (1.72 + 0.58 * i, -1.05 + (0.06 if i % 2 else -0.05), 0.14), (WD, WM, ST)[i % 3], 0.03) for i in range(6)]  # Bretterboden, auf dem alles steht
    parts.append(join(podest, "SchmiedeBoden")); parts.append(haus)
werk()

def mensch(n): return [(n, 0, 0, 0)] + [(n + t, 0, 0, 0) for t in ("Kopf", "ArmL", "ArmR", "BeinL", "BeinR")]
fertig("bau224", {"bm": [("Bm", 0, 0, 0), ("BmKopf", 0, 0, 1.56)], "bude": [("BudeHaus", 0, 0, 0), ("BudeTisch", 0.9, 0.6, 0)], "werk": [("BudeWerk%d" % i, i * 2.6, 0, 0) for i in range(5)], "bock": [("BudeBock", 0, 0, 0), ("BudeSaege", 0.08, 0, 0.9)]})
