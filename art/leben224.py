# Update 224 Camp-Leben: Holzhändlerin Hanne, die Lichterkinder Mia und Tom mit Zündstab, Kassentruhe, Winkeblume, beleidigte Blume,
# Taubenkleckse, Badeblätter, Zuckerschüssel, Bürste. Blender: z oben, Vorderseite +Y (= Godot -Z). Aufruf: python art/leben224.py [Bilderordner]
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
from figur_kit import *
from wild_kit import dreh, rohr, blatt, dreiecke
from mathutils import Vector
reset()
M = os.path.join(os.path.dirname(__file__), "..", "models")
pi = math.pi
GOLD = pm("Gold"); PUP = pm("Pupil"); AUGW = pm("EyeWhite")
WL = mat("WoodLight", (0.74, 0.52, 0.31)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); WM = mat("WoodMid", (0.6, 0.4, 0.23))
ROT = mat("StoffRot", (0.8, 0.24, 0.17)); GELB = mat("StoffGelb", (0.93, 0.74, 0.25)); GRUEN = mat("StoffGruen", (0.28, 0.5, 0.3)); BLAU = mat("StoffBlau", (0.18, 0.32, 0.58))
WEISS = mat("HemdWeiss", (0.93, 0.91, 0.84)); STIEFEL = mat("Stiefel", (0.3, 0.2, 0.12)); EISEN = mat("MetalDunkel", (0.27, 0.28, 0.33), 0.5, 0.5)
LAUB = mat("LeafGruen", (0.33, 0.6, 0.24)); LAUB2 = mat("LeafHell", (0.5, 0.72, 0.28)); HERBST = mat("LeafHerbst", (0.85, 0.5, 0.16))
ROSA = mat("WesteRosa", (0.9, 0.42, 0.55)); ROSA2 = mat("RosaTief", (0.72, 0.24, 0.42)); SONNE = mat("StoffSonne", (1.0, 0.78, 0.2)); KERN = mat("BluetenKern", (0.5, 0.3, 0.14))
LICHT = mat("LichtWarm", (1.0, 0.82, 0.42), emit=(1.0, 0.7, 0.3)); KLECKS = mat("KlecksWeiss", (0.94, 0.94, 0.9)); KLECKS2 = mat("KlecksGrau", (0.62, 0.64, 0.58))
parts = []


def fig(name, hose, hemd, haut, extra, arm_mat, g=1.0, form=None, schuh=STIEFEL, rock=None, art="lang", **k):
    f = Figur(g, **(form or {}))
    beine(f, hose, schuh=schuh); rumpf(f, hemd, hose, rock=rock); arme(f, arm_mat, haut, art); kopf(f, haut, **k); extra(f)
    parts.extend(f.fertig({"Torso": name, "Head": name + "Kopf", "ArmL": name + "ArmL", "ArmR": name + "ArmR", "LegL": name + "BeinL", "LegR": name + "BeinR"}).values())


# ---- Holzhändlerin Hanne: kräftig, Lederschürze, Zollstock, Lupe an der Kette, grüner Hut mit Holzscheibe
LEDER = mat("LederSchuerze", (0.55, 0.33, 0.17))
def hanne(f):
    f.add("Torso", schale(f, LEDER, 0.5, 1.12, 0.03, bogen=(0.35, pi - 0.35), n=9), keil((0.34, 0.03, 0.05), (0, 0.33, 0.78), WD, (1, 1)))
    f.add("Torso", box((0.06, 0.05, 0.26), (0.17, 0.36, 0.84), GELB, 0.008, rot=(0.1, 0, 0.1)), box((0.064, 0.02, 0.02), (0.168, 0.385, 0.9), ROT, rot=(0.1, 0, 0.1)))
    f.add("Torso", rohr([(-0.2, 0.25, 1.1), (-0.12, 0.34, 0.98), (-0.13, 0.37, 0.9)], [0.01, 0.01, 0.01], GOLD, 5))
    for a in hut(0.34, 0.21, 0.17, GRUEN, GELB): f.add("Head", a)
    f.add("Head", dreh([(0.0, 0.03), (0.085, 0.03), (0.095, 0.0), (0.0, -0.01)], WL, 10, loc=(0.16, 0.16, H + 0.28), rot=(-1.25, 0, -0.6)))
fig("Hanne", BLAU, ROT, pm("SkinWarm"), hanne, ROT, 1.04, dict(bauch=0.12, brust=0.34, taille=0.33, huefte=0.33, busen=0.05, arm=1.1), art="gekrempelt",
    haar=pm("HairRot"), haarstil="zopf", blick="freundlich", mund="grinsen", wangen=True, frau=True, breit=1.06)


# ---- Sägemüller Otto: dünn, riesiger grauer Schnauzer, Schiebermütze, Hosenträger, Bleistift hinterm Ohr
def otto(f):
    f.add("Torso", *traeger(f, LEDER)); f.add("Torso", box((0.05, 0.03, 0.2), (-0.17, 0.27, 0.98), GELB, 0.006, rot=(0.05, 0, 0.1)))
    f.add("Head", dreh([(0.0, H + 0.13), (0.29, H + 0.12), (0.33, H + 0.19), (0.27, H + 0.28), (0.0, H + 0.31)], BLAU, 11), keil((0.34, 0.2, 0.03), (0, 0.3, H + 0.15), BLAU, (0.8, 0.9), rot=(-0.15, 0, 0)))
    f.add("Head", rohr([(0.26, -0.1, H + 0.05), (0.25, 0.2, H + 0.1)], [0.016, 0.014], GELB, 5))
fig("Otto", mat("HoseBeige", (0.7, 0.6, 0.42)), WEISS, pm("SkinHell"), otto, WEISS, 1.06, dict(schulter=0.28, brust=0.27, taille=0.24, huefte=0.23), art="gekrempelt", haar=pm("HairGrau"), haarstil="kurz",
    bart=pm("HairGrau"), bartstil="zwirbel", blick="schlau", mund="laecheln", alt=True, nase=1.5)


# ---- Lichterkinder: klein, dicke Schals, Zipfelmützen
def kind(stoff, rand):
    def e(f):
        f.add("Torso", loft_z([(1.17, 0.2, 0.19, 0.18, 0), (1.25, 0.22, 0.21, 0.2, 0), (1.33, 0.18, 0.18, 0.17, 0)], rand, 11), keil((0.12, 0.05, 0.34), (0.12, 0.24, 1.02), rand, (0.9, 1), rot=(0.12, 0, -0.05)))
        f.add("Head", dreh([(0.0, H + 0.13), (0.285, H + 0.13), (0.3, H + 0.17), (0.285, H + 0.22), (0.0, H + 0.23)], rand, 12))
        f.add("Head", rohr([(0, 0, H + 0.2), (0, -0.02, H + 0.36), (-0.08, -0.05, H + 0.48), (-0.22, -0.06, H + 0.46)], [0.265, 0.2, 0.12, 0.04], stoff, 10), kugel((-0.25, -0.06, H + 0.41), 0.07, rand))
    return e
fig("Mia", mat("HoseBeige", (0.7, 0.6, 0.42)), ROT, pm("SkinHell"), kind(ROT, GELB), ROT, 0.74, dict(bauch=0.06, brust=0.3, taille=0.3, huefte=0.27), haar=pm("HairBlond"), haarstil="zopf", blick="freundlich", mund="grinsen", wangen=True, frau=True, jung=1.0)
fig("Tom", BLAU, GRUEN, pm("SkinDunkel"), kind(BLAU, WEISS), GRUEN, 0.78, dict(bauch=0.06, brust=0.3, taille=0.29, huefte=0.26), haar=pm("HairSchwarz"), haarstil="kurz", blick="freundlich", mund="laecheln", wangen=True, jung=1.0)
# Zündstab: Ursprung = Faust, der Stab zeigt nach vorn oben, an der Spitze ein Flämmchen
parts.append(join([rohr([(0, -0.3, -0.2), (0, 0.75, 0.95)], [0.022, 0.018], WD, 6), rohr([(0, 0.73, 0.93), (0, 0.79, 0.99)], [0.035, 0.03], EISEN, 7),
                   loft_pfad([(Vector((0, 0.79, 0.99)), 0.03, 0.03), (Vector((0, 0.81, 1.07)), 0.055, 0.055), (Vector((0, 0.81, 1.2)), 0.008, 0.008)], LICHT, 7)], "Zuendstab"))

# ---- Kassentruhe (offen 1.1 breit): Kiste, Deckel am Scharnier, Münzberg
o = [box((1.1, 0.05, 0.5), (0, 0.325, 0.27), WL, 0.01), box((1.1, 0.05, 0.5), (0, -0.325, 0.27), WM, 0.01), box((1.0, 0.62, 0.06), (0, 0, 0.05), WD)]
o += [box((0.05, 0.62, 0.5), (s * 0.525, 0, 0.27), WM, 0.01) for s in (-1, 1)]
o += [box((0.07, 0.72, 0.53), (s * 0.34, 0, 0.27), EISEN, 0.006) for s in (-1, 1)] + [dreh([(0.0, 0.03), (0.1, 0.02), (0.11, 0.0), (0.0, 0.0)], GOLD, 12, loc=(0, 0.35, 0.3), rot=(-pi / 2, 0, 0))]
for s in (-1, 1): o.append(box((0.62, 0.66, 0.02), (0, 0, 0.085), WD))
# innen hohl lassen: die Eisenbänder laufen nur außen
parts.append(join(o[:5] + [box((0.07, 0.02, 0.53), (s * 0.34, t * 0.36, 0.27), EISEN) for s in (-1, 1) for t in (-1, 1)] + [o[7]], "Kasse"))
parts.append(join([dreh([(0.0, 0.0), (0.36, 0.0), (0.33, 0.12), (0.2, 0.22), (0.0, 0.26)], WM, 4, rot=(0, 0, 0))], "KasseWeg"))
dk = [box((1.12, 0.72, 0.07), (0, 0.36, 0.03), WM, 0.02), box((1.0, 0.5, 0.07), (0, 0.36, 0.09), WL, 0.02)] + [box((0.08, 0.74, 0.02), (s * 0.34, 0.36, 0.135), EISEN) for s in (-1, 1)]
parts.append(join(dk, "KasseDeckel"))  # Ursprung = Scharnier hinten
import random
random.seed(5)
berg = [huelle([Vector((a * 0.46, b * 0.27, 0)) for a in (-1, 1) for b in (-1, 1)] + [Vector((a * 0.24, b * 0.13, 0.16)) for a in (-1, 1) for b in (-1, 1)] + [Vector((0, 0, 0.22))], GOLD)]
for i in range(26):
    a = random.uniform(0, 2 * pi); r = random.uniform(0, 1)
    berg.append(cyl(0.06, 0.018, (math.cos(a) * r * 0.42, math.sin(a) * r * 0.24, 0.23 * (1 - r * 0.85)), GOLD, 9, rot=(random.uniform(-0.6, 0.6), random.uniform(-0.6, 0.6), 0)))
parts.append(join(berg, "KasseBerg"))
parts.append(join([dreh([(0.0, 0.016), (0.07, 0.016), (0.085, 0.01), (0.085, -0.01), (0.07, -0.016), (0.0, -0.016)], GOLD, 12)], "Taler224"))

# ---- Winkeblume: Topf-los, Stiel mit Sonnenkopf, zwei Blattarme einzeln (Ursprung am Stiel)
def gesicht(z, y, beleidigt):
    o = []
    for s in (-1, 1):
        o += [kugel((s * 0.075, y, z + 0.03), 0.042, AUGW, 1, 0.5, 1.15), kugel((s * 0.075, y + 0.018, z + (0.045 if beleidigt else 0.03)), 0.022, PUP, 1, 0.5, 1.2)]
        o.append(box((0.1, 0.02, 0.022), (s * 0.08, y + 0.012, z + 0.085), KERN if not beleidigt else ROSA2, rot=(0, (-0.45 if beleidigt else -0.15) * s, 0)))
    bogen = [(x, y + 0.005, z - 0.07 + (x * x * 7 if not beleidigt else -x * x * 7 + 0.02)) for x in (-0.06, -0.03, 0, 0.03, 0.06)]
    o.append(rohr(bogen, [0.012] * 5, PUP, 5))
    return o
def bluete(r, m, n, z, y=0.0, lagen=1, breit=0.12):
    o = []
    for l in range(lagen):
        for i in range(n):
            a = 2 * pi * (i + 0.5 * l) / n
            c, s = math.cos(a), math.sin(a)
            q = [Vector((c * r * 0.45 - s * breit * k, y - 0.02 - 0.03 * l, z + s * r * 0.45 + c * breit * k)) for k in (-0.6, 0.6)]
            q += [Vector((c * r * 0.85 - s * breit * k, y - 0.01 - 0.05 * l, z + s * r * 0.85 + c * breit * k)) for k in (-1, 1)] + [Vector((c * r * 1.12, y + 0.02 - 0.05 * l, z + s * r * 1.12))]
            q += [p + Vector((0, -0.025, 0)) for p in q]
            o.append(huelle(q, m[l % len(m)]))
    return o
parts.append(join([rohr([(0, 0, 0), (0.03, 0, 0.3), (-0.02, 0, 0.62), (0, 0.02, 0.84)], [0.045, 0.04, 0.035, 0.035], LAUB, 7)] + [huelle([Vector((math.cos(a) * 0.15, math.sin(a) * 0.15, 0)) for a in (0, 1, 2, 3, 4, 5)] + [Vector((0, 0, 0.07))], KERN)], "WinkeStiel"))
parts.append(join(bluete(0.3, [SONNE, GELB], 11, 0.06, 0.02, 2, 0.1) + [kugel((0, 0.03, 0.06), 0.17, KERN, 1, 0.4, 1)] + gesicht(0.06, 0.095, False), "WinkeKopf"))
parts.append(join([blatt((0, 0, 0), (1, 0.1, 0.25), 0.42, 0.17, LAUB2, 0.15)], "WinkeArm"))
# ---- Beleidigte Blume: Kopf hoch getragen, zugekniffene Lippen, Blätter verschränkt
parts.append(join([rohr([(0, 0, 0), (-0.04, 0, 0.26), (0.03, 0, 0.5), (0, 0, 0.7)], [0.05, 0.042, 0.036, 0.036], LAUB, 7), blatt((0.02, 0.02, 0.46), (-0.75, 0.6, 0.05), 0.3, 0.13, LAUB2, 0.1), blatt((-0.02, 0.02, 0.42), (0.75, 0.62, 0.05), 0.3, 0.13, LAUB2, 0.1),
                   huelle([Vector((math.cos(a) * 0.15, math.sin(a) * 0.15, 0)) for a in (0, 1, 2, 3, 4, 5)] + [Vector((0, 0, 0.07))], KERN)], "ZickeStiel"))
parts.append(join(bluete(0.27, [ROSA, ROSA2], 8, 0.08, 0.02, 2, 0.13) + [kugel((0, 0.03, 0.08), 0.165, mat("RosaHell", (0.98, 0.72, 0.74)), 1, 0.45, 1)] + gesicht(0.08, 0.1, True), "ZickeKopf"))

# ---- Taubenkleckse: 0 flach mit Spritzern, 1 läuft herunter (an der Wand, Vorderseite +Y)
def fladen(r, m, x=0.0, y=0.0, h=0.03, sd=0):
    random.seed(sd)
    rr = [r * random.uniform(0.75, 1.15) for _ in range(9)]
    p = [Vector((x + math.cos(2 * pi * i / 9) * q, y + math.sin(2 * pi * i / 9) * q, 0)) for i, q in enumerate(rr)]
    return huelle(p + [Vector((x + (v.x - x) * 0.6, y + (v.y - y) * 0.6, h)) for v in p], m)
parts.append(join([fladen(0.16, KLECKS, sd=1), fladen(0.07, KLECKS2, 0.02, 0.01, 0.05, 2), fladen(0.05, KLECKS, 0.2, 0.06, 0.02, 3), fladen(0.04, KLECKS, -0.17, -0.1, 0.02, 4)], "Klecks0"))
lauf = [huelle([Vector((x + a * b, y, z)) for a in (-1, 1) for (b, z) in ((0.05, 0), (0.045, -l * 0.7), (0.06, -l))for y in (0, 0.02)] , KLECKS) for x, l in ((-0.1, 0.22), (0.0, 0.4), (0.09, 0.28))]
parts.append(join(lauf + [huelle([Vector((a * 0.17, y, z)) for a in (-1, 1) for y, z in ((0, 0.03), (0.025, 0.02), (0.025, -0.07), (0, -0.09))], KLECKS), huelle([Vector((a * 0.05, y, z)) for a in (-1, 1) for y, z in ((0, 0.01), (0.04, 0), (0.04, -0.05), (0, -0.07))], KLECKS2)], "Klecks1"))

# ---- Kleinkram
parts.append(join([blatt((-0.14, 0, 0.0), (1, 0, 0.04), 0.3, 0.14, HERBST, 0.05)], "BadBlatt0"))
parts.append(join([blatt((-0.12, 0, 0.0), (1, 0, 0.04), 0.26, 0.15, LAUB, 0.05)], "BadBlatt1"))
parts.append(join([dreh([(0.0, 0.0), (0.08, 0.0), (0.15, 0.07), (0.165, 0.13), (0.14, 0.13), (0.0, 0.1)], mat("Keramik", (0.35, 0.55, 0.72)), 12), dreh([(0.13, 0.12), (0.07, 0.19), (0.0, 0.21)], WEISS, 10)], "Zucker"))
parts.append(join([box((0.08, 0.3, 0.05), (0, 0, 0.06), WL, 0.012), box((0.07, 0.28, 0.07), (0, 0, 0.0), GELB), rohr([(0, -0.14, 0.07), (0, -0.4, 0.14)], [0.022, 0.018], WL, 6)], "Buerste"))
# ---- Bettdecke: gewölbt über Bauch und Beinen, oben umgeschlagen. Ursprung = Matratze, Kopf bei Blender -Y
def decke():
    o = []
    for i in range(6):
        y0, y1 = 0.86 - i * 0.18, 0.86 - (i + 1) * 0.18
        h0, h1 = [0.16, 0.34, 0.31, 0.33, 0.36, 0.38, 0.37][i:i + 2]
        o.append(huelle([Vector((x * 0.46, y, z)) for y, h in ((y0, h0), (y1, h1)) for x, z in ((-1, -0.12), (-1, h * 0.45), (-0.6, h * 0.92), (0, h), (0.6, h * 0.92), (1, h * 0.45), (1, -0.12))], ROT))
    return o
parts.append(join(decke(), "Bettdecke"))
# ---- Umkleide am Kleiderschrank: Stange im Halbkreis (Ursprung = Mitte des Bogens), Vorhang in schmalen Bahnen (Ursprung oben)
R = 1.35
parts.append(join([rohr([(math.cos(a * pi / 12) * R, math.sin(a * pi / 12) * R, 0) for a in range(13)], [0.03] * 13, GOLD, 7)]
                  + [kugel((s * R, 0, 0), 0.06, GOLD, 1) for s in (-1, 1)] + [rohr([(s * R, 0, 0), (s * 1.18, -0.12, 0), (s * 1.12, -0.3, 0)], [0.03] * 3, GOLD, 6) for s in (-1, 1)], "VorhangStange"))
def bahn(a, b):
    o = []
    for i, m in enumerate((a, b, a, b)):
        x0 = -0.19 + i * 0.095
        y = 0.045 * (1 if i % 2 else -1)
        o.append(huelle([Vector((x0 + dx, yy, z)) for z in (-0.03, -2.12) for dx, yy in ((0, -y), (0.095, y), (0, -y - 0.025), (0.095, y - 0.025))], m))
    return o + [dreh([(0.035, 0.03), (0.05, 0.0), (0.035, -0.03)], GOLD, 8)]
parts.append(join(bahn(ROT, mat("VorhangTief", (0.62, 0.14, 0.14))), "VorhangBahn"))
# ---- Was beim Umziehen herausfliegt (Ursprung Mitte, liegt flach)
parts.append(join([box((0.42, 0.5, 0.06), (0, 0, 0), BLAU, 0.02), box((0.2, 0.18, 0.055), (-0.28, 0.14, 0), BLAU, 0.02, rot=(0, 0, 0.5)), box((0.2, 0.18, 0.055), (0.28, 0.14, 0), BLAU, 0.02, rot=(0, 0, -0.5)),
                   box((0.43, 0.06, 0.064), (0, 0.06, 0), WEISS), box((0.43, 0.06, 0.064), (0, -0.1, 0), WEISS)], "WurfHemd"))
parts.append(join([box((0.34, 0.14, 0.07), (0, 0.24, 0), GRUEN, 0.02), box((0.15, 0.46, 0.065), (-0.1, -0.03, 0), GRUEN, 0.02, rot=(0, 0, 0.1)), box((0.15, 0.46, 0.065), (0.1, -0.03, 0), GRUEN, 0.02, rot=(0, 0, -0.1)), box((0.1, 0.1, 0.072), (-0.1, -0.08, 0), GELB)], "WurfHose"))
parts.append(join([box((0.13, 0.3, 0.06), (0, 0.08, 0), WEISS, 0.02), box((0.13, 0.13, 0.065), (0.06, -0.1, 0), ROT, 0.03), box((0.135, 0.05, 0.065), (0, 0.16, 0), ROT), box((0.135, 0.05, 0.065), (0, 0.05, 0), ROT)], "WurfSocke"))
parts.append(join([rohr([(-0.4, 0.06, 0), (-0.15, -0.06, 0.02), (0.15, 0.07, 0), (0.4, -0.05, 0.02)], [0.06] * 4, GELB, 6)] + [box((0.05, 0.02, 0.02), (s * 0.43, 0.06 * -s + dy, 0.01), ROT) for s in (-1, 1) for dy in (-0.04, 0, 0.04)], "WurfSchal"))
# ---- Tafel der Gästehütte: zwei Pfosten, Brett, kleines Dach, fünf Nägel für Sterne
parts.append(join([cyl(0.06, 1.95, (s * 0.72, 0, 0.97), WD, 8) for s in (-1, 1)] + [box((1.5, 0.07, 1.0), (0, 0, 1.25), WM, 0.02), box((1.36, 0.02, 0.86), (0, 0.04, 1.25), mat("PapierHell", (0.95, 0.9, 0.78)), 0.01),
                   box((1.8, 0.26, 0.06), (0, 0.06, 1.92), ROT, 0.015, rot=(-0.35, 0, 0)), box((1.8, 0.24, 0.06), (0, -0.14, 1.9), ROT, 0.015, rot=(0.35, 0, 0))], "GastTafel"))
def stern(m):
    a = [(math.sin(i * pi / 5) * (0.1 if i % 2 == 0 else 0.045), math.cos(i * pi / 5) * (0.1 if i % 2 == 0 else 0.045)) for i in range(10)]
    return [huelle([Vector((0, y, 0)) for y in (0, 0.03)] + [Vector((x * k, y, z * k)) for x, z in (a[i], a[(i + 1) % 10]) for k, y in ((1, 0), (0.9, 0.02))], m) for i in range(10)]
parts.append(join(stern(GOLD), "SternVoll"))
parts.append(join(stern(mat("SternGrau", (0.55, 0.52, 0.46))), "SternLeer"))
# ---- Torte und Krone für die Auftrags-Geschichten
parts.append(join([dreh([(0, 0), (0.26, 0), (0.26, 0.02), (0.22, 0.03), (0.22, 0.13), (0.0, 0.13)], WEISS, 14), dreh([(0.225, 0.1), (0.225, 0.14), (0.15, 0.15), (0.15, 0.24), (0.0, 0.24)], ROSA, 14)] + [kugel((math.cos(a * pi / 4) * 0.17, math.sin(a * pi / 4) * 0.17, 0.16), 0.03, ROT, 1) for a in range(8)], "Torte"))
parts.append(join([dreh([(0.1, 0), (0.11, 0.06), (0.095, 0.06), (0.085, 0)], GOLD, 10)] + [huelle([Vector((math.cos(a * 2 * pi / 5 + d) * 0.105, math.sin(a * 2 * pi / 5 + d) * 0.105, z)) for d, z in ((-0.35, 0.05), (0.35, 0.05), (0, 0.15))] + [Vector((math.cos(a * 2 * pi / 5) * 0.085, math.sin(a * 2 * pi / 5) * 0.085, 0.05))], GOLD) for a in range(5)], "Krone"))
for p in parts: dreiecke(p)
weg = [p for p in parts if p.name == "KasseWeg"]
parts = [p for p in parts if p.name != "KasseWeg"]
export(os.path.join(M, "leben224.glb"), parts)
if len(sys.argv) > 1:
    T = {p.name: p for p in parts}
    for n in ("Hanne", "Otto", "Mia", "Tom"): render_icon(sys.argv[-1] + "/%s.png" % n, [v for k, v in T.items() if k.startswith(n)], 320, cam_dir=(0.5, 1.7, 0.3))
    for n in ("Zuendstab", "Kasse", "KasseDeckel", "KasseBerg", "WinkeStiel", "WinkeKopf", "WinkeArm", "ZickeStiel", "ZickeKopf", "Klecks0", "Klecks1", "BadBlatt0", "Zucker", "Buerste", "Bettdecke", "VorhangStange", "VorhangBahn", "WurfHemd", "WurfHose", "WurfSocke", "WurfSchal", "GastTafel", "SternVoll", "SternLeer", "Torte", "Krone"):
        render_icon(sys.argv[-1] + "/%s.png" % n, [T[n]], 200, cam_dir=(0.5, 1.7, 0.7))
