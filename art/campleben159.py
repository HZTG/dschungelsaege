# Update 159 Camp-Leben: Gäste am Feuer, der feine Herr, Wach-Gans, Baby-Tapir, Schildkröte mit Garten,
# Lieblings-Stuhl, Klatsch-Brett, Instrumenten-Ständer, Aufnahme-Trichter, Opas Garten, Jahreszeiten-Schmuck.
# Blender: z oben, Vorderseite +Y (= Godot -Z).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
from figur_kit import *
from wild_kit import dreh, rohr
from mathutils import Vector
reset()
M = os.path.join(os.path.dirname(__file__), "..", "models")
pi = math.pi
SKIN = pm("Skin"); SKIN2 = pm("SkinDunkel"); BLK = mat("BrillenMetall", (0.2, 0.18, 0.16), 0.6, 0.4)
WL = mat("WoodLight", (0.74, 0.52, 0.31)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); WM = mat("WoodMid", (0.6, 0.4, 0.23))
STIEFEL = mat("Stiefel", (0.3, 0.2, 0.12)); WEISS = mat("HemdWeiss", (0.93, 0.91, 0.84)); GOLD = pm("Gold")
ERDE = mat("Erde", (0.34, 0.22, 0.13)); STEIN = mat("Stone", (0.6, 0.6, 0.57)); LAUB = mat("LeafGruen", (0.33, 0.6, 0.24)); LAUB2 = mat("LeafHell", (0.5, 0.72, 0.28))
AUGW = pm("EyeWhite"); PUP = pm("Pupil")
parts = []


def figur(name, hose, hemd, haut, extra, arm_mat, g=1.0, form=None, schuh=STIEFEL, **k):
    f = Figur(g, **(form or {}))
    beine(f, hose, schuh=schuh); rumpf(f, hemd, hose); arme(f, arm_mat, haut, "lang"); kopf(f, haut, **k); extra(f)
    t = f.fertig({"Torso": name, "Head": name + "Kopf", "ArmL": name + "ArmL", "ArmR": name + "ArmR"})
    parts.extend(t.values())


# ---- Der feine Herr aus der Stadt: Frack, Monokel, Zwirbelbart, Zylinder (eigenes Teil, fliegt weg)
FRACK = mat("Frack", (0.22, 0.2, 0.34)); GRAU = mat("HoseGrau", (0.62, 0.6, 0.62)); ROSA = mat("WesteRosa", (0.86, 0.45, 0.5)); LACK = mat("LackLeder", (0.12, 0.1, 0.1))
ZYL = mat("HutSchwarz", (0.17, 0.15, 0.22)); BAND = mat("HutBand", (0.86, 0.45, 0.5))
def herr(f):
    f.add("Torso", schale(f, ROSA, 0.62, 1.22, 0.018, bogen=(0.9, pi - 0.9), n=5), schale(f, FRACK, 0.56, 1.2, 0.03, bogen=(pi - 0.75, 2 * pi + 0.75), n=8))
    f.add("Torso", *knoepfe(f, GOLD, (0.72, 0.84, 0.96), gr=0.03))
    for s in (-1, 1):  # Frackschöße
        f.add("Torso", keil((0.16, 0.05, 0.42), (0.1 * s, -0.2, 0.42), FRACK, (0.45, 1.0)))
        f.add("Torso", keil((0.1, 0.05, 0.08), (0.06 * s, 0.2, 1.25), BAND, (0.4, 1.0), rot=(0, s * 1.4, 0)))
    ring = [Vector((0.1 + 0.07 * math.cos(w), 0.245, H + 0.045 + 0.078 * math.sin(w))) for w in [2 * pi * i / 12 for i in range(13)]]
    f.add("Head", *[glied(ring[i:i + 2], 0.012, GOLD, 5) for i in range(12)])
    f.add("Head", glied([Vector((0.17, 0.24, H + 0.02)), Vector((0.2, 0.2, H - 0.12)), Vector((0.15, 0.2, H - 0.25))], 0.006, GOLD, 4))
figur("Herr", GRAU, WEISS, pm("SkinHell"), herr, FRACK, 1.0, dict(schulter=0.29, brust=0.28, taille=0.23, huefte=0.24, bauch=0.05), schuh=LACK,
      haar=pm("HairSchwarz"), haarstil="seitenscheitel", bart=pm("HairSchwarz"), bartstil="zwirbel", blick="stolz", mund="keiner", wangen=True)
hu = [o for o in hut(0.33, 0.21, 0.36, ZYL, BAND, z0=0.0, oben=1.08)]
for o in hu: o.data.transform(Matrix.Scale(KOPF, 4))
parts.append(join(hu, "HerrHut"))
parts.append(join([cyl(0.018, 0.85, (0, 0, 0.42), LACK, 7), kugel((0, 0, 0.87), 0.04, GOLD)], "HerrStock"))

# ---- Fünf Gäste (sitzen auf dem Gast-Stamm, Beine werden im Modell gebeugt)
def gast(name, hose, hemd, haut, extra, arm_mat, g=1.0, form=None, **k):
    f = Figur(g, **(form or {}))
    beine(f, hose, schuh=STIEFEL, sitzend=True); rumpf(f, hemd, hose); arme(f, arm_mat, haut, "lang"); kopf(f, haut, **k); extra(f)
    t = f.fertig({"Torso": name, "Head": name + "Kopf", "ArmL": name + "ArmL", "ArmR": name + "ArmR"})
    parts.extend(t.values())
BLAU = mat("StoffBlau", (0.18, 0.32, 0.58)); ROT = mat("StoffRot", (0.8, 0.24, 0.17)); GELB = mat("StoffGelb", (0.93, 0.74, 0.25)); GRUEN = mat("StoffGruen", (0.28, 0.5, 0.3)); LILA = mat("StoffLila", (0.55, 0.36, 0.66))
BRAUN = mat("StoffBraun", (0.48, 0.32, 0.22))
def kapi(f):
    f.add("Head", *hut(0.3, 0.24, 0.12, BLAU, GOLD, krempe=0.04, oben=1.15), auf(f.kopf_obj, 0, H + 0.23, (0.07, 0.05, 0.07), GOLD, y0=None))
    f.add("Torso", *knoepfe(f, GOLD, (0.75, 0.9, 1.05), 0.09), *knoepfe(f, GOLD, (0.75, 0.9, 1.05), -0.09))
gast("GastKlara", WEISS, BLAU, SKIN2, kapi, BLAU, 1.0, dict(busen=0.04, taille=0.26, huefte=0.29), haar=pm("HairSchwarz"), haarstil="zopf", blick="stolz", mund="grinsen", frau=True)
def koch(f):
    f.add("Torso", schale(f, WEISS, 0.5, 1.12, 0.022, bogen=VORN, n=6))
    f.add("Head", loft_z([(H + 0.15, 0.25, 0.24, 0.25, 0), (H + 0.3, 0.25, 0.24, 0.25, 0)], WEISS, 12), knolle((0, 0, H + 0.4), 0.33, 0.32, 0.16, WEISS, 10))
gast("GastKuno", BRAUN, ROT, SKIN, koch, ROT, 1.05, dict(bauch=0.14, brust=0.36, taille=0.36, huefte=0.32, schulter=0.35), haar=pm("HairRot"), haarstil="glatze", bart=pm("HairRot"), bartstil="schnauzer", blick="freundlich", mund="keiner", wangen=True)
def gitti(f):
    f.add("Head", *muetze(GELB, ROT, WEISS))
    f.add("Torso", loft_pfad([(Vector((-0.3, 0.12, 1.2)), 0.035, 0.035), (Vector((0, 0.27, 0.92)), 0.035, 0.035), (Vector((0.28, 0.12, 0.66)), 0.035, 0.035)], WL, 6))
gast("GastGitti", BRAUN, GRUEN, pm("SkinWarm"), gitti, GRUEN, 0.97, dict(schulter=0.3, taille=0.26, busen=0.03), haar=pm("HairBlond"), haarstil="lang", blick="freundlich", mund="grinsen", frau=True, wangen=True)
def forscher(f):
    f.add("Head", *hut(0.38, 0.24, 0.17, mat("StrohHut", (0.85, 0.72, 0.42)), ROT, oben=0.85), *brille(mat("Glas", (0.75, 0.88, 0.95)), BLK, f.kopf_obj))
    f.add("Torso", schale(f, mat("WesteBeige", (0.72, 0.6, 0.4)), 0.58, 1.2, 0.022, bogen=(pi - 1.1, 2 * pi + 1.1), n=8))
gast("GastFred", mat("HoseBeige", (0.7, 0.6, 0.42)), WEISS, SKIN, forscher, WEISS, 1.02, dict(schulter=0.27, brust=0.26, taille=0.22, huefte=0.23), haar=pm("HairGrau"), haarstil="strubbel", bart=pm("HairGrau"), bartstil="kinn", blick="schlau", mund="laecheln", alt=True)
def oma(f):
    f.add("Torso", schale(f, LILA, 0.86, 1.24, 0.05, n=10))
    f.add("Head", *brille(mat("Glas", (0.75, 0.88, 0.95)), GOLD, f.kopf_obj))
gast("GastOma", BRAUN, ROT, pm("SkinHell"), oma, ROT, 0.86, dict(ruecken=0.05, busen=0.05, taille=0.3, huefte=0.31, bauch=0.04), haar=pm("HairWeiss"), haarstil="dutt", blick="freundlich", mund="laecheln", frau=True, alt=True, wangen=True)
parts.append(join([rohr([(-0.75, 0, 0.27), (0, 0.02, 0.28), (0.75, 0, 0.27)], [0.27, 0.25, 0.28], mat("Bark", (0.42, 0.28, 0.17)), 9),
                   cyl(0.235, 0.02, (-0.755, 0, 0.27), mat("Stirnholz", (0.82, 0.64, 0.4)), 9, rot=(0, pi / 2, 0)), cyl(0.245, 0.02, (0.755, 0, 0.27), mat("Stirnholz", (0.82, 0.64, 0.4)), 9, rot=(0, pi / 2, 0))], "GastStamm"))

# ---- Wach-Gans Gerda mit Kochtopf-Helm
FED = mat("FederWeiss", (0.96, 0.95, 0.9)); FED2 = mat("FederGrau", (0.78, 0.78, 0.76)); SCHN = mat("SchnabelOrange", (0.96, 0.55, 0.13)); TOPF = mat("TopfBlech", (0.55, 0.58, 0.62), 0.7, 0.4)
parts.append(join([knolle((0, 0.0, 0.62), 0.29, 0.42, 0.27, FED, 12, 6, 0.46), keil((0.3, 0.3, 0.12), (0, -0.5, 0.74), FED2, (0.5, 0.6), rot=(0.6, 0, 0)), knolle((0, 0.2, 0.55), 0.21, 0.24, 0.2, FED, 10),
                   loft_z([(0.8, 0.13, 0.13, 0.13, 0.3), (0.86, 0.13, 0.13, 0.13, 0.31)], ROT, 10)], "Gans"))
hals = rohr([(0, 0, 0), (0, 0.06, 0.2), (0, 0.04, 0.42), (0, 0.06, 0.58)], [0.14, 0.095, 0.08, 0.09], FED, 9)
gk = [hals, knolle((0, 0.1, 0.66), 0.125, 0.17, 0.125, FED, 10), keil((0.12, 0.24, 0.07), (0, 0.31, 0.63), SCHN, (1, 1), rot=(-0.1, 0, 0)), keil((0.09, 0.1, 0.05), (0, 0.42, 0.61), SCHN, (0.8, 0.9))]
for s in (-1, 1):
    gk += [kugel((0.095 * s, 0.19, 0.7), 0.042, AUGW), kugel((0.112 * s, 0.215, 0.7), 0.024, PUP), box((0.085, 0.03, 0.022), (0.085 * s, 0.215, 0.755), PUP, rot=(0, s * 0.45, 0))]
gk += [dreh([(0.175, 0.0), (0.18, 0.02), (0.165, 0.035), (0.155, 0.17), (0.1, 0.2), (0.0, 0.205)], TOPF, 12, loc=(0, 0.07, 0.75), rot=(0.12, 0, 0)), rohr([(0.16, 0.06, 0.85), (0.33, 0.04, 0.87), (0.45, 0.03, 0.88)], [0.022, 0.018, 0.024], mat("Griff", (0.35, 0.2, 0.12)), 6)]
parts.append(join(gk, "GansKopf"))
for s, n in ((-1, "L"), (1, "R")):
    parts.append(join([knolle((0.03 * s, -0.14, -0.02), 0.05, 0.3, 0.17, FED2, 8, 5), keil((0.05, 0.2, 0.1), (0.03 * s, -0.42, 0.0), FED2, (1, 0.5), rot=(0.3, 0, 0))], "GansFluegel" + n))
    parts.append(join([cyl(0.03, 0.34, (0, 0, -0.2), SCHN, 6), keil((0.2, 0.24, 0.04), (0, 0.06, -0.38), SCHN, (1, 1)), keil((0.07, 0.08, 0.03), (0, 0.2, -0.385), SCHN, (1, 1))], "GansBein" + n))
parts.append(join([box((1.5, 1.2, 0.08), (0, 0, 0.04), WD, 0.02), box((1.36, 1.06, 0.7), (0, -0.02, 0.43), WL, 0.02), cyl(0.33, 0.05, (0, 0.52, 0.42), mat("PupilSchatten", (0.12, 0.08, 0.05)), 12, rot=(pi / 2, 0, 0)), box((0.66, 0.05, 0.36), (0, 0.52, 0.24), mat("PupilSchatten", (0.12, 0.08, 0.05))),
                   box((0.95, 1.4, 0.07), (-0.4, 0, 1.0), ROT, 0.01, rot=(0, -0.65, 0)), box((0.95, 1.4, 0.07), (0.4, 0, 1.0), ROT, 0.01, rot=(0, 0.65, 0)), prism([(-0.68, 0.78), (0.68, 0.78), (0, 1.25)], 1.0, (0, -0.02, 0), WL, plane='XZ'),
                   box((0.8, 0.06, 0.22), (0, 0.62, 0.95), WM, 0.02), knolle((0.62, 0.72, 0.1), 0.14, 0.14, 0.08, TOPF, 8)], "GansHaus"))

# ---- Baby-Tapir Tupfi (gerettetes Tier)
TAP = mat("FellBraun", (0.42, 0.28, 0.2)); TUP = mat("FellCreme", (0.93, 0.84, 0.66))
tb = [knolle((0, 0, 0.45), 0.24, 0.42, 0.24, TAP, 12, 6, 0.42), kugel((0, -0.42, 0.5), 0.06, TAP)]
for s in (-1, 1):
    for i, (y, z) in enumerate(((-0.26, 0.55), (-0.08, 0.6), (0.1, 0.58), (-0.18, 0.4), (0.02, 0.42), (0.2, 0.42))):
        rx = 0.235 * math.sqrt(max(0.05, 1 - (y / 0.44) ** 2 - ((z - 0.45) / 0.25) ** 2))
        tb.append(kugel((s * rx, y, z), 0.05, TUP, 0.5, 1.5, 0.75))
parts.append(join(tb, "Tapir"))
tk = [knolle((0, 0.1, 0.05), 0.17, 0.24, 0.17, TAP, 12, 6), rohr([(0, 0.28, 0.02), (0, 0.4, -0.01), (0, 0.47, -0.09)], [0.105, 0.08, 0.055], TAP, 8), kugel((0, 0.485, -0.12), 0.045, mat("Nase", (0.3, 0.17, 0.14)))]
for s in (-1, 1):
    tk += [kugel((s * 0.125, 0.23, 0.1), 0.05, AUGW), kugel((s * 0.145, 0.255, 0.1), 0.034, PUP), kugel((s * 0.13, -0.02, 0.2), 0.075, TAP, 0.7, 0.5, 1.2), kugel((s * 0.137, 0.01, 0.205), 0.045, TUP, 0.6, 0.4, 1.2)]
parts.append(join(tk, "TapirKopf"))
parts.append(join([cyl(0.075, 0.3, (0, 0, -0.14), TAP, 8, r2=0.085), cyl(0.082, 0.06, (0, 0.01, -0.27), mat("Huf", (0.25, 0.17, 0.13)), 8)], "TapirBein"))
parts.append(join([dreh([(0.62, 0.0), (0.66, 0.1), (0.6, 0.24), (0.5, 0.22), (0.46, 0.12), (0.0, 0.1)], mat("Stroh", (0.88, 0.74, 0.38)), 14), box((0.7, 0.45, 0.06), (0.05, -0.05, 0.14), mat("DeckeRot", (0.75, 0.3, 0.25)), 0.02, rot=(0, 0, 0.3)), dreh([(0.17, 0), (0.2, 0.12), (0.15, 0.12), (0.13, 0.05), (0, 0.05)], WM, 10, loc=(0.85, 0.45, 0))], "TapirNest"))

# ---- Schildkröte mit Garten auf dem Panzer (1,9 m lang)
SK = mat("HautGruen", (0.5, 0.62, 0.32)); PZ = mat("PanzerHolz", (0.5, 0.36, 0.2)); PZ2 = mat("PanzerHell", (0.72, 0.56, 0.3)); MOOS = mat("Moos", (0.38, 0.6, 0.24))
sc = [dreh([(0.78, 0.36), (0.92, 0.44), (0.88, 0.52), (0.8, 0.7), (0.62, 0.92), (0.45, 1.0)], PZ, 14), dreh([(0.6, 0.94), (0.52, 1.03), (0.0, 1.05)], ERDE, 12), dreh([(0.0, 0.3), (0.78, 0.36)], PZ2, 14), dreh([(0.62, 0.9), (0.64, 0.98), (0.55, 1.05), (0.5, 0.98)], MOOS, 14)]
for i in range(7):
    a = i / 7 * 2 * pi + 0.2
    sc.append(kugel((0.79 * math.cos(a), 0.79 * math.sin(a), 0.72), 0.17, PZ2, 1, 1, 0.8))
sc.append(rohr([(0, -0.8, 0.42), (0, -1.05, 0.34)], [0.09, 0.03], SK, 7))
sch = join(sc, "Kroete"); sch.data.transform(Matrix.Diagonal((0.95, 1.12, 1, 1))); parts.append(sch)
kk = [rohr([(0, 0, 0), (0, 0.22, 0.08), (0, 0.36, 0.18)], [0.17, 0.15, 0.15], SK, 9), knolle((0, 0.5, 0.26), 0.21, 0.26, 0.19, SK, 12, 6)]
for s in (-1, 1):
    kk += [kugel((s * 0.16, 0.6, 0.34), 0.068, AUGW), kugel((s * 0.185, 0.635, 0.34), 0.044, PUP), glied([Vector((s * 0.12, 0.68, 0.17)), Vector((0, 0.755, 0.15))], 0.014, pm("Mouth"), 5), box((0.11, 0.09, 0.035), (s * 0.16, 0.59, 0.405), SK, 0.01, rot=(0, s * 0.25, 0))]
parts.append(join(kk, "KroeteKopf"))
parts.append(join([rohr([(0, 0, 0.0), (0.05, 0.03, -0.16), (0.07, 0.06, -0.36)], [0.17, 0.15, 0.18], SK, 9)] + [kugel((0.02 + 0.07 * i, 0.22, -0.34), 0.035, PZ2) for i in range(3)], "KroeteBein"))
BLUM = [mat("Bluete%d" % i, c) for i, c in enumerate(((0.95, 0.35, 0.4), (1.0, 0.8, 0.25), (0.7, 0.5, 0.95), (0.98, 0.95, 0.9)))]
def blume(x, y, z, m, h=0.16, r=0.05):
    return [cyl(0.012, h, (x, y, z + h / 2), LAUB, 5), kugel((x, y, z + h + 0.01), r, m, 1, 1, 0.55), kugel((x, y, z + h + 0.03), r * 0.45, BLUM[1] if m != BLUM[1] else WD)]
def stufe(n):
    o = []
    for i in range(9):  # Keimlinge
        a = i / 9 * 2 * pi; r = 0.38 if i % 2 else 0.25
        o.append(kugel((r * math.cos(a), r * math.sin(a), 1.08), 0.05 + 0.012 * n, LAUB2 if i % 2 else LAUB, 1.2, 1, 0.9))
    if n >= 2:
        for i in range(7):
            a = i / 7 * 2 * pi + 0.3; o += blume(0.42 * math.cos(a), 0.44 * math.sin(a), 1.02, BLUM[i % 4], 0.14 + 0.05 * (i % 3), 0.06)
    if n >= 3:
        o += [rohr([(0, 0, 1.0), (0.03, 0.02, 1.3), (-0.03, 0.03, 1.62)], [0.07, 0.05, 0.035], mat("Bark", (0.42, 0.28, 0.17)), 7), kugel((-0.03, 0.03, 1.8), 0.3, LAUB, 1, 1, 0.8), kugel((0.17, 0.08, 1.66), 0.19, LAUB2, 1, 1, 0.8), kugel((-0.22, 0.0, 1.64), 0.18, LAUB, 1, 1, 0.8)]
    if n >= 4:
        for x, y, z in ((-0.12, 0.28, 1.72), (0.2, 0.2, 1.58), (0.1, -0.24, 1.82), (-0.26, -0.1, 1.55), (0.02, 0.31, 1.88)):
            o.append(kugel((x, y, z), 0.055, ROT))
        o += [box((0.2, 0.18, 0.16), (0.27, -0.2, 1.12), WL, 0.01), prism([(-0.15, 0), (0.15, 0), (0, 0.13)], 0.22, (0.27, -0.2, 1.2), ROT, plane='XZ'), box((0.06, 0.02, 0.1), (0.27, -0.105, 1.1), WD)]
    return o
for n in range(1, 5):
    parts.append(join(stufe(n), "KroeteGarten%d" % n))

# ---- Lieblings-Stuhl: Astlehne, Karo-Kissen
st = [dreh([(0.33, 0.4), (0.36, 0.44), (0.34, 0.5), (0, 0.5)], WL, 12), dreh([(0.3, 0.5), (0.32, 0.55), (0.27, 0.6), (0, 0.6)], mat("KissenStoff", (0.8, 0.3, 0.25)), 12)]
for x, y in ((-0.22, 0.22), (0.22, 0.22), (-0.24, -0.22), (0.24, -0.22)):
    st.append(rohr([(x * 1.25, y * 1.25, 0), (x, y, 0.42)], [0.045, 0.05], WD, 7))
for i in range(5):
    x = -0.26 + 0.13 * i; z = 1.25 - 0.55 * (x * 1.4) ** 2
    st.append(rohr([(x, -0.27, 0.48), (x * 1.12, -0.36, z)], [0.03, 0.026], WD, 6))
st += [rohr([(-0.38, -0.33, 1.0), (-0.18, -0.37, 1.18), (0, -0.38, 1.23), (0.18, -0.37, 1.18), (0.38, -0.33, 1.0)], 0.055, WM, 8), box((0.46, 0.04, 0.16), (0, -0.4, 0.86), WL, 0.02)]
parts.append(join(st, "Stuhl"))

# ---- Klatsch-Brett mit Dach und Zetteln
PAP = mat("PapierHell", (0.95, 0.9, 0.76)); kb = [rohr([(s * 1.05, 0, 0), (s * 1.02, 0, 1.2), (s * 1.0, 0, 2.35)], [0.09, 0.075, 0.07], WD, 7) for s in (-1, 1)]
kb += [box((1.96, 0.09, 1.3), (0, 0, 1.38), WM, 0.02), box((2.06, 0.13, 0.1), (0, 0, 0.72), WD, 0.02), box((2.06, 0.13, 0.1), (0, 0, 2.05), WD, 0.02)]
kb += [box((2.5, 0.55, 0.07), (0, 0.18, 2.44), mat("DachRot", (0.72, 0.28, 0.18)), 0.02, rot=(-0.45, 0, 0)), box((2.5, 0.45, 0.07), (0, -0.22, 2.44), mat("DachRot", (0.72, 0.28, 0.18)), 0.02, rot=(0.45, 0, 0))]
for i, (x, z, r) in enumerate(((-0.62, 1.62, 0.05), (0.0, 1.58, -0.04), (0.62, 1.64, 0.06), (-0.62, 1.05, -0.05), (0.02, 1.02, 0.04), (0.62, 1.06, -0.03))):
    kb += [box((0.54, 0.02, 0.48), (x, 0.055 + 0.002 * i, z), PAP, rot=(0, r, 0)), kugel((x, 0.075, z + 0.19), 0.03, [ROT, GELB, BLAU][i % 3])]
kb += [box((0.03, 0.03, 0.3), (1.22, 0.05, 1.75), WD), dreh([(0.13, 0), (0.1, 0.12), (0.05, 0.17), (0, 0.18)], mat("Messing", (0.85, 0.62, 0.25), 0.6, 0.4), 10, loc=(1.22, 0.05, 1.44))]
parts.append(join(kb, "KlatschBrett"))

# ---- Instrumenten-Ständer (Haken für 5) und Aufnahme-Trichter auf einem Baumstumpf
sr = [rohr([(s * 1.25, 0, 0), (s * 1.2, 0, 1.75)], [0.09, 0.07], WD, 7) for s in (-1, 1)] + [rohr([(-1.4, 0, 1.7), (0, 0, 1.76), (1.4, 0, 1.7)], 0.07, WM, 7), rohr([(-1.25, 0.05, 0.42), (1.25, 0.05, 0.42)], 0.055, WM, 7), box((2.5, 0.5, 0.08), (0, 0.12, 0.3), WL, 0.02)]
sr += [rohr([(x, 0.04, 1.7), (x, 0.17, 1.62), (x, 0.2, 1.7)], 0.02, TOPF, 5) for x in (-0.95, -0.35, 0.3, 0.95)]
parts.append(join(sr, "InstrStaender"))
MESS = mat("Messing", (0.85, 0.62, 0.25), 0.6, 0.4)
tr = [cyl(0.42, 0.62, (0, 0, 0.31), mat("Bark", (0.42, 0.28, 0.17)), 11, r2=0.36), cyl(0.35, 0.03, (0, 0, 0.63), mat("Stirnholz", (0.82, 0.64, 0.4)), 11), box((0.46, 0.42, 0.2), (0, -0.03, 0.75), WM, 0.02), cyl(0.17, 0.03, (0, -0.02, 0.87), LACK, 14), cyl(0.05, 0.035, (0, -0.02, 0.875), ROT, 10)]
tr += [rohr([(0.15, -0.16, 0.86), (0.17, -0.22, 1.05), (0.1, -0.16, 1.2), (0, 0.0, 1.27)], [0.03, 0.035, 0.05, 0.075], MESS, 8), dreh([(0.075, 0), (0.12, 0.12), (0.22, 0.26), (0.38, 0.36), (0.4, 0.38), (0.36, 0.36), (0.18, 0.24), (0.0, 0.1)], MESS, 14, loc=(0, 0, 1.27), rot=(-1.15, 0, 0)), rohr([(0.23, -0.03, 0.75), (0.34, -0.03, 0.75), (0.34, 0.06, 0.75)], 0.017, TOPF, 5)]
parts.append(join(tr, "Trichter"))

# ---- Opas Garten: Beet mit Steinrand und Terrassen, winziger Zaun, Schild, winzige Gießkanne
ga = [box((5.0, 2.9, 0.14), (0, 0, 0.07), ERDE, 0.03), box((3.6, 1.75, 0.16), (0, -0.4, 0.2), ERDE, 0.04), box((2.2, 0.8, 0.16), (0, -0.75, 0.34), ERDE, 0.04)]
rs = __import__("random").Random(5)
def rand(w, t, y0, z, n):
    o = []
    for i in range(n):
        u = i / n * 2 * (w + t)
        x, y = (u - w / 2, t / 2) if u < w else ((w / 2, t / 2 - (u - w)) if u < w + t else ((w / 2 - (u - w - t), -t / 2) if u < 2 * w + t else (-w / 2, -t / 2 + (u - 2 * w - t))))
        r = rs.uniform(0.1, 0.15); o.append(kugel((x, y + y0, z), r, STEIN, 1.15, 1.0, 0.75))
    return o
ga += rand(5.0, 2.9, 0, 0.09, 66) + rand(3.6, 1.75, -0.4, 0.22, 48) + rand(2.2, 0.8, -0.75, 0.36, 28)
ga += [rohr([(-2.2, 1.62, 0), (-2.2, 1.62, 0.85)], 0.04, WD, 6), box((0.95, 0.06, 0.42), (-2.2, 1.66, 0.8), WL, 0.02, rot=(0, 0.06, 0)), dreh([(0.13, 0), (0.12, 0.22), (0.1, 0.24), (0, 0.24)], TOPF, 9, loc=(2.35, 1.05, 0.14)), rohr([(2.24, 1.05, 0.2), (2.05, 1.08, 0.36)], [0.03, 0.02], TOPF, 6)]
parts.append(join(ga, "OpaGarten"))
for i, (l1, l2, art) in enumerate((((0.33, 0.6, 0.24), (0.5, 0.72, 0.28), 0), ((0.2, 0.42, 0.24), (0.28, 0.52, 0.28), 1), ((0.93, 0.6, 0.72), (0.98, 0.78, 0.84), 0), ((0.9, 0.5, 0.18), (0.96, 0.7, 0.25), 0), ((0.45, 0.66, 0.24), (0.58, 0.76, 0.3), 2))):
    a, b = mat("LeafMini%d" % i, l1), mat("LeafMiniH%d" % i, l2); bk = mat("Bark", (0.42, 0.28, 0.17))
    if art == 0:
        o = [rohr([(0, 0, 0), (0.05, 0, 0.16), (-0.02, 0.02, 0.34)], [0.055, 0.04, 0.025], bk, 6), kugel((-0.03, 0.02, 0.45), 0.17, a, 1.2, 1.1, 0.75), kugel((0.13, 0.03, 0.36), 0.1, b, 1.2, 1, 0.7), kugel((-0.15, 0.0, 0.34), 0.09, b, 1.2, 1, 0.7)]
    elif art == 1:
        o = [cyl(0.04, 0.16, (0, 0, 0.08), bk, 6)] + [cyl(0.2 - 0.05 * k, 0.2, (0, 0, 0.22 + 0.13 * k), a if k % 2 == 0 else b, 7, r2=0.02) for k in range(3)]
    else:
        o = [rohr([(0, 0, 0), (0.04, 0, 0.25), (0.1, 0, 0.45)], [0.04, 0.032, 0.026], bk, 6)] + [keil((0.09, 0.3, 0.025), (0.1 + 0.13 * math.cos(q), 0.13 * math.sin(q), 0.46), a, (0.4, 1), rot=(-0.45, 0, q - pi / 2)) for q in [k * 2 * pi / 6 for k in range(6)]]
    parts.append(join(o, "MiniBaum%d" % i))

# ---- Jahreszeiten-Schmuck (je ein Kübel oder Haufen, Fläche höchstens 1,1 m)
kuebel = lambda: [dreh([(0.36, 0), (0.42, 0.34), (0.44, 0.38), (0.38, 0.38), (0.36, 0.3), (0, 0.32)], WM, 11), dreh([(0.4, 0.1), (0.415, 0.16)], TOPF, 11), dreh([(0.425, 0.26), (0.435, 0.32)], TOPF, 11)]
o = kuebel()
for i in range(9):
    a = i * 2.4; r = 0.09 * math.sqrt(i) * 1.05
    o += [cyl(0.014, 0.34, (r * math.cos(a), r * math.sin(a), 0.48), LAUB, 5), loft_z([(0.62 + 0.03 * (i % 3), 0.03, 0.03, 0.03, r * math.sin(a)), (0.68 + 0.03 * (i % 3), 0.065, 0.065, 0.065, r * math.sin(a)), (0.77 + 0.03 * (i % 3), 0.04, 0.04, 0.04, r * math.sin(a))], [BLUM[0], BLUM[1], BLUM[2]][i % 3], 6, x=r * math.cos(a)), keil((0.05, 0.02, 0.24), (r * math.cos(a) + 0.05, r * math.sin(a), 0.44), LAUB2, (0.4, 1), rot=(0, 0.35, 0))]
parts.append(join(o, "JahrFruehling"))
o = kuebel()
for i, (x, y, h) in enumerate(((-0.18, 0.0, 1.15), (0.04, -0.12, 1.45), (0.2, 0.08, 0.98))):
    o += [rohr([(x, y, 0.3), (x * 1.2, y, h)], [0.03, 0.022], LAUB, 6), cyl(0.2, 0.04, (x * 1.2, y + 0.06, h), mat("BlueteSonne", (1.0, 0.77, 0.15)), 14, rot=(-pi / 2 + 0.25, 0, 0)), cyl(0.1, 0.05, (x * 1.2, y + 0.085, h + 0.005), mat("SamenBraun", (0.35, 0.22, 0.12)), 10, rot=(-pi / 2 + 0.25, 0, 0)), keil((0.16, 0.28, 0.02), (x * 1.2 + 0.12, y + 0.05, h * 0.62), LAUB2, (0.4, 1), rot=(0.2, 0, -0.9)), keil((0.16, 0.28, 0.02), (x * 1.2 - 0.12, y + 0.05, h * 0.75), LAUB, (0.4, 1), rot=(0.2, 0, 0.9))]
parts.append(join(o, "JahrSommer"))
HL = [mat("LaubHerbst%d" % i, c) for i, c in enumerate(((0.9, 0.42, 0.13), (0.95, 0.68, 0.2), (0.72, 0.25, 0.13)))]
KUR = mat("Kuerbis", (0.95, 0.5, 0.12))
o = [knolle((0, 0, 0.05), 0.56, 0.52, 0.3, HL[0], 11, 5)]
for i in range(34):
    a = i * 2.4; r = 0.56 * math.sqrt((i + 0.5) / 34); z = 0.05 + 0.31 * math.sqrt(max(0, 1 - (r / 0.6) ** 2))
    o.append(keil((0.15, 0.17, 0.02), (r * math.cos(a), r * math.sin(a), z), HL[i % 3], (0.4, 1), rot=(0.7 * math.sin(a), -0.7 * math.cos(a), a)))
parts.append(join(o, "JahrHerbst"))
o = [kugel((0.115 * math.cos(q), 0.115 * math.sin(q), 0.18), 0.17, KUR, 0.75, 0.75, 1) for q in [k * pi / 3 for k in range(6)]] + [rohr([(0, 0, 0.3), (0.03, 0.02, 0.44)], [0.035, 0.022], LAUB, 6)]
parts.append(join(o, "JahrKuerbis"))
SN = mat("Schnee", (0.95, 0.97, 1.0)); KO = mat("PupilKohle", (0.08, 0.07, 0.08))
o = [knolle((0, 0, 0.34), 0.42, 0.42, 0.38, SN, 12, 6), knolle((0, 0, 0.88), 0.3, 0.3, 0.28, SN, 12, 6), knolle((0, 0, 1.28), 0.22, 0.22, 0.21, SN, 12, 6), cyl(0.035, 0.24, (0, 0.32, 1.27), mat("Karotte", (0.97, 0.5, 0.1)), 7, rot=(-pi / 2, 0, 0), r2=0.004)]
o += [kugel((s * 0.08, 0.2, 1.36), 0.03, KO) for s in (-1, 1)] + [kugel((0, 0.3, 0.8 + 0.13 * i), 0.03, KO) for i in range(3)] + [kugel((0.045 * i, 0.215 - 0.008 * abs(i), 1.175 + 0.012 * i * i), 0.016, KO) for i in range(-2, 3)]
o += [loft_z([(1.05, 0.23, 0.23, 0.23, 0), (1.14, 0.22, 0.22, 0.22, 0)], ROT, 11), box((0.12, 0.04, 0.36), (0.13, 0.25, 0.92), ROT, 0.01, rot=(0.15, 0, 0)), rohr([(0.27, 0, 0.95), (0.55, 0.05, 1.15), (0.66, 0.02, 1.12)], [0.025, 0.018, 0.012], WD, 5), rohr([(-0.27, 0, 0.95), (-0.56, 0.05, 1.2), (-0.62, 0.02, 1.34)], [0.025, 0.018, 0.012], WD, 5)]
o += [dreh([(0.2, 0), (0.21, 0.03), (0.17, 0.05), (0.15, 0.2), (0, 0.21)], TOPF, 11, loc=(0, -0.01, 1.44), rot=(0.1, 0.12, 0))]
parts.append(join(o, "JahrWinter"))

export(os.path.join(M, "campleben159.glb"), parts)
if len(sys.argv) > 1 and sys.argv[-1].startswith("/"):
    aus = sys.argv[-1]
    for o in parts: o.location = (0, 0, 0) if False else o.location
    for n in ("Herr GastKlara GastKuno GastGitti GastFred GastOma Gans Tapir Kroete Stuhl KlatschBrett InstrStaender Trichter OpaGarten JahrFruehling JahrSommer JahrHerbst JahrKuerbis JahrWinter GansHaus TapirNest").split():
        zeig = [o for o in parts if o.name == n or (o.name.startswith(n) and n in ("Herr", "GastKlara", "GastKuno", "GastGitti", "GastFred", "GastOma") and not o.name.endswith(("Hut", "Stock")))]
        if n == "Kroete": zeig += [o for o in parts if o.name == "KroeteGarten4"]
        render_icon(os.path.join(aus, n + ".png"), zeig, 200, cam_dir=(0.9, 1.7, 0.7))
    for n in ("GansKopf", "TapirKopf", "KroeteKopf", "MiniBaum0", "MiniBaum1", "MiniBaum4", "HerrHut"):
        render_icon(os.path.join(aus, n + ".png"), [o for o in parts if o.name == n], 200, cam_dir=(0.9, 1.7, 0.7))
